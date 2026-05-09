/// UDP connection to the Cozmo robot.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'event.dart';
import 'frame.dart';
import 'packets.dart';
import 'protocol_declaration.dart';
import 'window.dart';
import 'exception.dart';

// ---------------------------------------------------------------------------
// CozmoConnection
// ---------------------------------------------------------------------------

/// Manages a UDP connection to the Cozmo robot (172.31.1.1:5551).
///
/// Mirrors the behaviour of pycozmo's Connection class:
/// - Sends frames with a sliding SendWindow (SelectiveRepeat ARQ).
/// - Receives frames, dispatches packets via [EventDispatcher].
/// - Handles CONNECT / DISCONNECT handshake.
class CozmoConnection {
  static const String defaultRobotHost = '172.31.1.1';
  static const int defaultRobotPort = 5551;
  static const int localPort = 5551;

  static const int _seqBits = 16;
  static const int _windowSize = 62;

  final String robotHost;
  final int robotPort;
  final EventDispatcher dispatcher;

  RawDatagramSocket? _socket;
  Timer? _sendTimer;
  StreamSubscription<RawSocketEvent>? _recvSub;
  Timer? _pollTimer;
  Timer? _retransmitTimer;

  final SendWindow _sendWindow = SendWindow(
    _seqBits,
    size: _windowSize,
    maxSeq: maxSeq,
  );
  final ReceiveWindow _recvWindow = ReceiveWindow(
    _seqBits,
    size: _windowSize,
    maxSeq: maxSeq,
  );

  int _lastAck = oobSeq;
  bool _connected = false;
  final _connectCompleter = Completer<void>();

  /// Timestamp of the last datagram received from the robot.
  /// Updated on every incoming UDP packet — use this for health checks.
  DateTime? lastHeardAt;

  CozmoConnection({
    this.robotHost = defaultRobotHost,
    this.robotPort = defaultRobotPort,
    EventDispatcher? dispatcher,
  }) : dispatcher = dispatcher ?? EventDispatcher();

  bool get isConnected => _connected;

  /// Bind the UDP socket and start the receive loop.
  /// Attempts to bind to the most appropriate interface for communicating
  /// with the robot.
  Future<void> start() async {
    try {
      print('[CozmoConnection.start] Binding UDP socket...');
      _socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      print('[CozmoConnection.start] Socket bound to 0.0.0.0:${_socket!.port}');
    } catch (e) {
      print('[CozmoConnection.start] Failed to bind socket: $e');
      rethrow;
    }

    _socket!.readEventsEnabled = true;
    _recvSub = _socket!.listen(_onSocketEvent);

    // Polling fallback: on macOS, RawDatagramSocket read events can be
    // unreliable. Poll receive() every 10ms as a safety net.
    _pollTimer = Timer.periodic(const Duration(milliseconds: 10), (_) {
      final sock = _socket;
      if (sock == null) return;
      Datagram? dg;
      while ((dg = sock.receive()) != null) {
        print('[CozmoConnection.poll] received ${dg!.data.length} bytes from ${dg.address}:${dg.port}');
        _handleDatagram(dg.data);
      }
    });

    // Retransmit unacked packets every 500ms (ARQ).
    _retransmitTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!_connected || _socket == null) return;
      if (_sendWindow.unackedCount > 0) _retransmitWindow();
    });

    print('[CozmoConnection.start] Socket ready for communication');
  }

  /// Stop the connection and release resources.
  Future<void> stop() async {
    _stopAnimLoop();
    _sendTimer?.cancel();
    _sendTimer = null;
    _pollTimer?.cancel();
    _pollTimer = null;
    _retransmitTimer?.cancel();
    _retransmitTimer = null;
    await _recvSub?.cancel();
    _socket?.close();
    _socket = null;
    _connected = false;
    _initialized = false;
  }

  /// Send the CONNECT packet and wait until the robot acknowledges.
  Future<void> connect({Duration timeout = const Duration(seconds: 30)}) async {
    if (_socket == null) throw const InvalidOperation('Call start() first.');
    _sendReset();
    // Resend RESET every 2s while waiting — robot needs time after boot.
    final retryTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!_connectCompleter.isCompleted) _sendReset();
    });
    try {
      return await _connectCompleter.future.timeout(
        timeout,
        onTimeout: () => throw const ConnectionTimeout('Robot did not respond.'),
      );
    } finally {
      retryTimer.cancel();
    }
  }

  /// Lightweight reachability probe: sends a RESET and waits for *any* reply
  /// from the robot (the CONNECT packet) without entering the connected state
  /// or sending a FIN on cleanup.  Use this for scanning — it leaves the
  /// robot ready for a subsequent full [connect] call.
  Future<void> probe({Duration timeout = const Duration(seconds: 4)}) async {
    if (_socket == null) throw const InvalidOperation('Call start() first.');
    _sendReset();
    return _connectCompleter.future.timeout(
      timeout,
      onTimeout: () => throw const ConnectionTimeout('Robot did not respond.'),
    );
  }

  /// Tear down the socket without sending a FIN frame.
  /// Use after [probe] so the robot doesn't consider the session closed.
  Future<void> stopQuietly() async {
    _sendTimer?.cancel();
    _sendTimer = null;
    _pollTimer?.cancel();
    _pollTimer = null;
    _retransmitTimer?.cancel();
    _retransmitTimer = null;
    await _recvSub?.cancel();
    _socket?.close();
    _socket = null;
    _connected = false;
    _initialized = false;
  }

  /// Send a FIN frame to disconnect gracefully.
  void disconnect() {
    _stopAnimLoop();
    if (_socket == null) {
      _connected = false;
      _initialized = false;
      return;
    }
    try {
      _sendFrame(
        Frame(
          type: FrameType.fin,
          firstSeq: oobSeq,
          seq: oobSeq,
          ack: _lastAck,
          pkts: [],
        ),
      );
    } catch (_) {
      // Ignore errors during disconnect
    }
    _connected = false;
    _initialized = false;
  }

  /// Queue a packet for reliable delivery.
  void send(Packet pkt) {
    if (!_connected) throw const InvalidOperation('Not connected.');
    try {
      _sendWindow.put(pkt);
    } on NoSpace {
      // Window full — flush what we have and retry once.
      _flushSendWindow();
      _sendWindow.put(pkt);
    }
    _flushSendWindow();
  }

  // -------------------------------------------------------------------------
  // Internal helpers
  // -------------------------------------------------------------------------

  void _sendReset() {
    // pycozmo sends Frame(RESET, first_seq=0, seq=0, ack=OOB_SEQ)
    // The robot only recognises this exact combination.
    _sendFrame(
      Frame(
        type: FrameType.reset,
        firstSeq: 0,
        seq: 0,
        ack: oobSeq,
        pkts: [],
      ),
    );
  }

  void _flushSendWindow() {
    final unsent = _sendWindow.getUnsent();
    if (unsent.isEmpty) return;
    final pkts = unsent.map((e) => e.$2 as Packet).toList();
    final firstSeq = unsent.first.$1;
    final lastSeq = unsent.last.$1;
    final frame = Frame(
      type: FrameType.engine,
      firstSeq: firstSeq,
      seq: lastSeq,
      ack: _lastAck,
      pkts: pkts,
    );
    _sendFrame(frame);
  }

  /// Retransmit all unacked packets (ARQ).
  void _retransmitWindow() {
    final all = _sendWindow.getAll();
    if (all.isEmpty) return;
    final pkts = all.map((e) => e.$2 as Packet).toList();
    final firstSeq = all.first.$1;
    final lastSeq = all.last.$1;
    _sendFrame(Frame(
      type: FrameType.engine,
      firstSeq: firstSeq,
      seq: lastSeq,
      ack: _lastAck,
      pkts: pkts,
    ));
  }

  void _sendFrame(Frame frame) {
    if (_socket == null) {
      throw const InvalidOperation(
        'Socket not initialized. Call start() first.',
      );
    }
    if (robotHost.isEmpty) {
      throw InvalidOperation('Robot host is empty.');
    }

    try {
      final bytes = frame.toBytes();
      final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
      print('[CozmoConnection._sendFrame] ${bytes.length}b type=${frame.type} pkts=${frame.pkts.map((p) => '${p.runtimeType}(id=${p.id?.toRadixString(16)})').join(',')} hex=$hex');

      final addr = InternetAddress(robotHost);
      _socket!.send(bytes, addr, robotPort);
    } on SocketException catch (e) {
      print('[CozmoConnection._sendFrame] SocketException: ${e.message}');
      print(
        '[CozmoConnection._sendFrame] OS Error: ${e.osError?.errorCode} - ${e.osError?.message}',
      );
      print(
        '[CozmoConnection._sendFrame] Socket state - Address: ${_socket?.address}, Port: ${_socket?.port}, Address type: ${_socket?.address.type}',
      );
      rethrow;
    } catch (e) {
      print('[CozmoConnection._sendFrame] Unexpected error: $e');
      throw InvalidOperation(
        'Failed to send frame to $robotHost:$robotPort - $e',
      );
    }
  }

  void _onSocketEvent(RawSocketEvent event) {
    print('[CozmoConnection._onSocketEvent] event=$event');
    if (event != RawSocketEvent.read) {
      // Re-enable reads after a write event
      _socket?.readEventsEnabled = true;
      return;
    }
    final datagram = _socket?.receive();
    if (datagram == null) {
      print('[CozmoConnection._onSocketEvent] datagram was null');
      _socket?.readEventsEnabled = true;
      return;
    }
    print('[CozmoConnection._onSocketEvent] received ${datagram.data.length} bytes from ${datagram.address}:${datagram.port}');
    _handleDatagram(datagram.data);
    // Re-enable reads for next packet
    _socket?.readEventsEnabled = true;
  }

  void _handleDatagram(Uint8List data) {
    lastHeardAt = DateTime.now();
    try {
      final frame = Frame.fromBytes(data);
      print('[CozmoConnection._handleDatagram] parsed frame type=${frame.type} pkts=${frame.pkts.length}');
      _processFrame(frame);
    } catch (e) {
      print('[CozmoConnection._handleDatagram] failed to parse frame: $e  data=${data.map((b) => b.toRadixString(16).padLeft(2,'0')).join(' ')}');
    }
  }

  void _processFrame(Frame frame) {
    // Acknowledge the peer's sequence.
    if (frame.seq != oobSeq) {
      _lastAck = frame.seq;
    }

    // Acknowledge our sent packets.
    print('[CozmoConnection._processFrame] frame.ack=${frame.ack} (oobSeq=$oobSeq) window.expected=${_sendWindow.expectedSeq} window.next=${_sendWindow.nextSeq}');
    if (frame.ack != oobSeq) {
      _sendWindow.acknowledge(frame.ack);
    }

    // If the robot is sending us robot-type frames, it has accepted our connection
    // even if we missed the CONNECT packet. Complete the handshake now.
    if (frame.type == FrameType.robot && !_connected) {
      print('[CozmoConnection] Got robot frame — treating as implicit CONNECT');
      _connected = true;
      if (!_connectCompleter.isCompleted) _connectCompleter.complete();
      dispatcher.dispatch(const EvtRobotFound());

      // Sync the receive window to the robot's current sequence so that
      // RobotStateEvent packets in this and subsequent frames are accepted
      // instead of being dropped as out-of-order.
      if (frame.firstSeq != oobSeq) {
        _recvWindow.expectedSeq = frame.firstSeq;
        _recvWindow.lastSeq = (frame.firstSeq + _recvWindow.size - 1) % _recvWindow.maxSeq;
        print('[CozmoConnection] Synced recvWindow to firstSeq=${frame.firstSeq}');
      }

      // Trigger init if we also missed FirmwareSignature/BodyInfo.
      if (!_initialized) {
        print('[CozmoConnection] Triggering deferred init after implicit connect...');
        _onFirmwareSignature();
        // _onBodyInfo will be called after FW ack — but robot may not resend BodyInfo.
        // Schedule it after a short delay to let Enable packets go out first.
        Future.delayed(const Duration(milliseconds: 300), () {
          if (_connected && !_initialized) _onBodyInfo();
        });
      }
    }

    for (final pkt in frame.pkts) {
      if (pkt.type == PacketType.connect) {
        _connected = true;
        if (!_connectCompleter.isCompleted) _connectCompleter.complete();
        dispatcher.dispatch(const EvtRobotFound());
      } else if (pkt is FirmwareSignatureEvent) {
        print('[CozmoConnection] FirmwareSignature: ${pkt.signature}');
        dispatcher.dispatch(EvtFirmwareSignature(pkt));
        _onFirmwareSignature();
      } else if (pkt is HardwareInfoEvent) {
        print('[CozmoConnection] HardwareInfo: serial=${pkt.serialNumberHead}');
        dispatcher.dispatch(EvtHardwareInfo(pkt));
      } else if (pkt is BodyInfoEvent) {
        print('[CozmoConnection] BodyInfo: serial=${pkt.serialNumber} hw=${pkt.bodyHwVersion} color=${pkt.bodyColor}');
        dispatcher.dispatch(EvtBodyInfo(pkt));
        _onBodyInfo();
      } else if (pkt is RobotStateEvent) {
        _recvWindow.put(pkt.seq, pkt);
        while (true) {
          final p = _recvWindow.get();
          if (p == null) break;
          dispatcher.dispatch(EvtRobotStateUpdated(p as RobotStateEvent));
        }
      } else if (pkt is AnimationEndedEvent) {
        dispatcher.dispatch(const EvtAnimationCompleted());
      } else if (pkt is ObjectAvailableEvent) {
        dispatcher.dispatch(EvtObjectAvailable(pkt));
      } else if (pkt is ObjectConnectionStateEvent) {
        dispatcher.dispatch(EvtObjectConnected(pkt));
      }
    }
  }

  // ── Initialization sequence (mirrors pycozmo client.py) ─────────────────

  bool _initialized = false;
  Timer? _animTimer;

  /// The blank screen image: 2 bytes `\x3f\x3f` (RLE-encoded empty).
  static final List<int> _blankImage = [0x3f, 0x3f];

  /// Whether the robot has completed its initialization sequence and is
  /// ready to accept motor/LED/display commands.
  bool get isInitialized => _initialized;

  /// Called when FirmwareSignature arrives → send Enable twice.
  void _onFirmwareSignature() {
    print('[CozmoConnection] Sending Enable x2...');
    final enable = EnableCommand();
    _sendWindow.put(enable);
    _sendWindow.put(enable);
    _flushSendWindow();
  }

  /// Called when BodyInfo arrives → send SetOrigin + SyncTime + start anim loop.
  void _onBodyInfo() {
    print('[CozmoConnection] Sending SetOrigin + SyncTime...');
    _sendWindow.put(SetOriginCommand());
    _sendWindow.put(SyncTimeCommand());
    _flushSendWindow();

    // Wait 500ms for motor calibration (matches pycozmo), then start anim loop
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!_connected) return;

      // Enable animation state events
      print('[CozmoConnection] Sending EnableAnimationState...');
      _sendWindow.put(EnableAnimationStateCommand());
      _flushSendWindow();

      // Start the 30 FPS animation loop (OutputSilence + DisplayImage each frame)
      _startAnimLoop();

      _initialized = true;
      print('[CozmoConnection] Robot initialized — animation loop running');
      dispatcher.dispatch(const EvtRobotReady());
    });
  }

  /// Starts the ~30 FPS animation loop that keeps the robot alive.
  /// Sends OutputSilence + DisplayImage(blank) every ~33ms.
  /// Skips a frame if the window has fewer than 4 free slots so that
  /// user commands always have room.
  void _startAnimLoop() {
    _animTimer?.cancel();
    print('[CozmoConnection] Starting 30 FPS animation loop...');
    _animTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      if (!_connected || _socket == null) {
        _animTimer?.cancel();
        _animTimer = null;
        return;
      }
      // Only send new anim packets if the robot is keeping up (≤4 unacked).
      final unacked = _sendWindow.unackedCount;
      if (unacked > 4) return;
      try {
        _sendWindow.put(OutputSilenceCommand());
        _sendWindow.put(DisplayImageCommand(_blankImage));
      } on NoSpace {
        // Window full — skip this frame.
      }
      _flushSendWindow();
    });
  }

  /// Stops the animation loop.
  void _stopAnimLoop() {
    _animTimer?.cancel();
    _animTimer = null;
  }
}
