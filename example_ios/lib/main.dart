// Cozmonaut Link — iOS example app.
//
// Demonstrates connecting to a Cozmo robot over Wi-Fi and controlling it
// from a Flutter UI running on iPhone/iPad.
//
// Prerequisites:
//   1. Join the Cozmo_XXXXXX Wi-Fi network on your device.
//   2. When iOS asks about "No Internet Connection", tap "Use Without Internet".
//   3. Run this app — grant local network permission when prompted.

import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cozmonaut_link/cozmonaut_link.dart';

void main() => runApp(const CozmoApp());

class CozmoApp extends StatelessWidget {
  const CozmoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cozmonaut Link',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      home: const CozmoHomePage(),
    );
  }
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

enum _ConnState { disconnected, connecting, connected }

class CozmoHomePage extends StatefulWidget {
  const CozmoHomePage({super.key});

  @override
  State<CozmoHomePage> createState() => _CozmoHomePageState();
}

class _CozmoHomePageState extends State<CozmoHomePage> {
  final CozmoConnection _conn = CozmoConnection();
  _ConnState _connState = _ConnState.disconnected;
  String _log = '';

  // Robot state fields
  double _battery = 0;
  double _headAngle = 0;
  double _liftHeight = 0;
  double _lwheelMmps = 0;
  double _rwheelMmps = 0;

  @override
  void dispose() {
    _conn.disconnect();
    _conn.stop();
    super.dispose();
  }

  void _appendLog(String msg) {
    setState(() {
      final ts = DateTime.now().toIso8601String().substring(11, 23);
      _log = '[$ts] $msg\n$_log';
      if (_log.length > 4000) _log = _log.substring(0, 4000);
    });
  }

  Future<void> _connect() async {
    if (_connState != _ConnState.disconnected) return;
    setState(() => _connState = _ConnState.connecting);
    _appendLog('Starting…');
    try {
      await _conn.start();

      _conn.dispatcher.addHandler<EvtRobotFound>((_) {
        _appendLog('Robot found — handshake complete.');
        setState(() => _connState = _ConnState.connected);
      });

      _conn.dispatcher.addHandler<EvtRobotStateUpdated>((evt) {
        final s = evt.state;
        setState(() {
          _battery = s.batteryVoltage;
          _headAngle = s.headAngle;
          _liftHeight = LiftPosition.fromAngle(Angle.radians(s.liftAngle)).height.mm;
          _lwheelMmps = s.leftWheelSpeedMmps;
          _rwheelMmps = s.rightWheelSpeedMmps;
        });
      });

      _conn.dispatcher.addHandler<EvtCliffDetectedChange>((evt) {
        _appendLog('Cliff detected: ${evt.cliffDetected}');
      });

      _conn.dispatcher.addHandler<EvtRobotPickedUpChange>((evt) {
        _appendLog('Picked up: ${evt.isPickedUp}');
      });

      _conn.dispatcher.addHandler<EvtRobotChargingChange>((evt) {
        _appendLog('Charging: ${evt.isCharging}');
      });

      _appendLog('Connecting to ${CozmoConnection.defaultRobotHost}…');
      await _conn.connect(timeout: const Duration(seconds: 8));
      _appendLog('Connected!');

      // Send Enable packet to activate state stream.
      _conn.send(EnableCommand());
    } on ConnectionTimeout {
      _appendLog('Timed out. Is the device on the Cozmo Wi-Fi network?');
      await _conn.stop();
      setState(() => _connState = _ConnState.disconnected);
    } catch (e) {
      _appendLog('Error: $e');
      await _conn.stop();
      setState(() => _connState = _ConnState.disconnected);
    }
  }

  Future<void> _disconnect() async {
    _conn.disconnect();
    await _conn.stop();
    setState(() {
      _connState = _ConnState.disconnected;
      _battery = 0;
      _headAngle = 0;
      _liftHeight = 0;
      _lwheelMmps = 0;
      _rwheelMmps = 0;
    });
    _appendLog('Disconnected.');
  }

  void _driveForward() =>
      _conn.send(DriveWheelsCommand(lwheelSpeedMmps: 150, rwheelSpeedMmps: 150));

  void _driveBackward() =>
      _conn.send(DriveWheelsCommand(lwheelSpeedMmps: -150, rwheelSpeedMmps: -150));

  void _turnLeft() =>
      _conn.send(DriveWheelsCommand(lwheelSpeedMmps: -120, rwheelSpeedMmps: 120));

  void _turnRight() =>
      _conn.send(DriveWheelsCommand(lwheelSpeedMmps: 120, rwheelSpeedMmps: -120));

  void _stop() => _conn.send(StopAllMotorsCommand());

  void _headUp() => _conn.send(SetHeadAngleCommand(angle: maxHeadAngle.radians));
  void _headDown() => _conn.send(SetHeadAngleCommand(angle: minHeadAngle.radians));

  void _liftUp() => _conn.send(SetLiftHeightCommand(height: maxLiftHeight.mm));
  void _liftDown() => _conn.send(SetLiftHeightCommand(height: minLiftHeight.mm));

  void _cycleLights() {
    final lights = [redLight, greenLight, blueLight, whiteLight, offLight];
    int i = 0;
    Timer.periodic(const Duration(milliseconds: 600), (timer) {
      if (!_conn.isConnected || i >= lights.length) {
        timer.cancel();
        return;
      }
      final l = lights[i++];
      _conn.send(LightStateCenterCommand(
        onColor: l.onColor,
        offColor: l.offColor,
        onFrames: l.onFrames,
        offFrames: l.offFrames,
        transitionOnFrames: l.transitionOnFrames,
        transitionOffFrames: l.transitionOffFrames,
        offset: l.offset,
      ));
    });
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final connected = _connState == _ConnState.connected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cozmonaut Link'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Connection bar
            _ConnectionBar(
              state: _connState,
              onConnect: _connect,
              onDisconnect: _disconnect,
            ),

            // Robot state readout
            if (connected)
              _StateRow(
                battery: _battery,
                headAngle: _headAngle,
                liftHeight: _liftHeight,
                lwheelMmps: _lwheelMmps,
                rwheelMmps: _rwheelMmps,
              ),

            const Divider(),

            // Drive controls
            _DrivePanel(
              enabled: connected,
              onForward: _driveForward,
              onBackward: _driveBackward,
              onLeft: _turnLeft,
              onRight: _turnRight,
              onStop: _stop,
            ),

            const SizedBox(height: 8),

            // Head / lift / lights
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                smallButton('Head ↑', connected, _headUp),
                smallButton('Head ↓', connected, _headDown),
                smallButton('Lift ↑', connected, _liftUp),
                smallButton('Lift ↓', connected, _liftDown),
                smallButton('Lights', connected, _cycleLights),
              ],
            ),

            const Divider(),

            // Log
            Expanded(
              child: SingleChildScrollView(
                reverse: true,
                padding: const EdgeInsets.all(8),
                child: Text(
                  _log.isEmpty ? 'Tap Connect to start.' : _log,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _ConnectionBar extends StatelessWidget {
  final _ConnState state;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;

  const _ConnectionBar({
    required this.state,
    required this.onConnect,
    required this.onDisconnect,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(
            state == _ConnState.connected
                ? Icons.circle
                : state == _ConnState.connecting
                    ? Icons.hourglass_bottom
                    : Icons.circle_outlined,
            color: state == _ConnState.connected
                ? Colors.green
                : state == _ConnState.connecting
                    ? Colors.orange
                    : Colors.grey,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            switch (state) {
              _ConnState.connected => 'Connected to 172.31.1.1',
              _ConnState.connecting => 'Connecting…',
              _ConnState.disconnected => 'Disconnected',
            },
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          if (state == _ConnState.disconnected)
            FilledButton(onPressed: onConnect, child: const Text('Connect'))
          else if (state == _ConnState.connecting)
            const CupertinoActivityIndicator()
          else
            OutlinedButton(onPressed: onDisconnect, child: const Text('Disconnect')),
        ],
      ),
    );
  }
}

class _StateRow extends StatelessWidget {
  final double battery;
  final double headAngle;
  final double liftHeight;
  final double lwheelMmps;
  final double rwheelMmps;

  const _StateRow({
    required this.battery,
    required this.headAngle,
    required this.liftHeight,
    required this.lwheelMmps,
    required this.rwheelMmps,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _Stat('Battery', '${battery.toStringAsFixed(2)} V'),
          _Stat('Head', '${headAngle.toStringAsFixed(2)} r'),
          _Stat('Lift', '${liftHeight.toStringAsFixed(1)} mm'),
          _Stat('L wheel', lwheelMmps.toStringAsFixed(0)),
          _Stat('R wheel', rwheelMmps.toStringAsFixed(0)),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat(this.label, this.value);

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          Text(label,
              style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      );
}

class _DrivePanel extends StatelessWidget {
  final bool enabled;
  final VoidCallback onForward;
  final VoidCallback onBackward;
  final VoidCallback onLeft;
  final VoidCallback onRight;
  final VoidCallback onStop;

  const _DrivePanel({
    required this.enabled,
    required this.onForward,
    required this.onBackward,
    required this.onLeft,
    required this.onRight,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _DriveBtn(Icons.arrow_upward, enabled, onForward),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _DriveBtn(Icons.arrow_back, enabled, onLeft),
            const SizedBox(width: 4),
            _StopBtn(enabled, onStop),
            const SizedBox(width: 4),
            _DriveBtn(Icons.arrow_forward, enabled, onRight),
          ],
        ),
        _DriveBtn(Icons.arrow_downward, enabled, onBackward),
      ],
    );
  }
}

class _DriveBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;
  const _DriveBtn(this.icon, this.enabled, this.onPressed);

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) {
          if (enabled) onPressed();
        },
        child: Container(
          width: 64,
          height: 64,
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: enabled
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade300,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 32),
        ),
      );
}

class _StopBtn extends StatelessWidget {
  final bool enabled;
  final VoidCallback onPressed;
  const _StopBtn(this.enabled, this.onPressed);

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onPressed : null,
        child: Container(
          width: 64,
          height: 64,
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: enabled ? Colors.red : Colors.grey.shade300,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.stop, color: Colors.white, size: 32),
        ),
      );
}

Widget smallButton(String label, bool enabled, VoidCallback onPressed) =>
    ElevatedButton(
      onPressed: enabled ? onPressed : null,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        textStyle: const TextStyle(fontSize: 12),
      ),
      child: Text(label),
    );
