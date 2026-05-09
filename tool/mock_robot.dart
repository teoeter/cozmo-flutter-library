/// Mock Cozmo robot UDP server for testing the cozmonaut_link handshake.
///
/// Listens on 0.0.0.0:5551, implements the minimal RESET→ConnectPacket
/// handshake so CozmoConnection.connect() completes successfully.
///
/// Run with:  dart run tool/mock_robot.dart
library;

import 'dart:io';
import 'dart:typed_data';

// ── Protocol constants (mirrors protocol_declaration.dart) ─────────────────

final frameId = Uint8List.fromList([0x43, 0x4F, 0x5A, 0x03, 0x52, 0x45, 0x01]);

const int frameTypeReset = 0x01;
const int frameTypeResetAck = 0x02;
const int frameTypeEngine = 0x07;
const int frameTypeRobot = 0x09;

const int packetTypeConnect = 0x02;

const int oobSeq = 0xffff;

// ── Frame builder ───────────────────────────────────────────────────────────

Uint8List buildFrame({
  required int type,
  required int firstSeq,
  required int seq,
  required int ack,
  List<int> payload = const [],
}) {
  final buf = BytesBuilder();
  buf.add(frameId);
  buf.addByte(type);
  _writeUint16(buf, (firstSeq + 1) & 0xFFFF);
  _writeUint16(buf, (seq + 1) & 0xFFFF);
  _writeUint16(buf, (ack + 1) & 0xFFFF);
  buf.add(payload);
  return buf.toBytes();
}

void _writeUint16(BytesBuilder b, int v) {
  b.addByte(v & 0xFF);
  b.addByte((v >> 8) & 0xFF);
}

// ── Connect packet payload ──────────────────────────────────────────────────
//
// Packet type 0x02 (connect), length 0, no id byte.
// Inside a robot (0x09) frame it is encoded as:
//   [pktType:u8][pktLen:u16le][...body (0 bytes)...]
//
// See Frame._encodePacket: for non-command/event packets, no id byte is written.

List<int> connectPacketBytes() {
  final b = BytesBuilder();
  b.addByte(packetTypeConnect); // pktType
  _writeUint16(b, 0); // pktLen = 0 (ConnectPacket.byteLength == 0)
  return b.toBytes();
}

// ── Main ────────────────────────────────────────────────────────────────────

void main() async {
  final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 5551);
  print('[MockRobot] Listening on UDP 0.0.0.0:5551');
  print('[MockRobot] Waiting for RESET frame from client...');

  var robotSeq = 0;

  await for (final event in socket) {
    if (event != RawSocketEvent.read) continue;
    final dg = socket.receive();
    if (dg == null) continue;

    final data = dg.data;
    final from = dg.address;
    final port = dg.port;

    // Validate frame ID prefix
    if (data.length < 14) {
      print('[MockRobot] Packet too short (${data.length} bytes), ignoring');
      continue;
    }
    for (var i = 0; i < 7; i++) {
      if (data[i] != frameId[i]) {
        print('[MockRobot] Bad frame ID, ignoring');
        continue;
      }
    }

    final frameType = data[7];
    // Seq fields are +1 encoded, so actual = stored - 1
    final firstSeq = ((data[8] | (data[9] << 8)) - 1) & 0xFFFF;
    final seq = ((data[10] | (data[11] << 8)) - 1) & 0xFFFF;
    final ack = ((data[12] | (data[13] << 8)) - 1) & 0xFFFF;

    print(
      '[MockRobot] ← frame type=0x${frameType.toRadixString(16).padLeft(2, "0")} '
      'firstSeq=$firstSeq seq=$seq ack=$ack  from=$from:$port  len=${data.length}',
    );

    if (frameType == frameTypeReset) {
      // Respond with a robot frame containing a ConnectPacket
      final payload = connectPacketBytes();
      final response = buildFrame(
        type: frameTypeRobot,
        firstSeq: robotSeq,
        seq: robotSeq,
        ack: seq == oobSeq ? oobSeq : seq,
        payload: payload,
      );
      socket.send(response, from, port);
      robotSeq = (robotSeq + 1) & 0xFFFF;
      print('[MockRobot] → sent ConnectPacket response (robot frame, seq=$robotSeq)');
      print('[MockRobot] ✓ Handshake complete — client should now be connected');
    } else if (frameType == frameTypeEngine) {
      // Client is sending commands — just ACK them
      final response = buildFrame(
        type: frameTypeRobot,
        firstSeq: robotSeq,
        seq: robotSeq,
        ack: seq == oobSeq ? oobSeq : seq,
      );
      socket.send(response, from, port);
      robotSeq = (robotSeq + 1) & 0xFFFF;
      print('[MockRobot] → ACK\'d engine frame');
    } else {
      print('[MockRobot] Unhandled frame type, ignoring');
    }
  }
}
