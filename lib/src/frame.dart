/// Cozmo protocol frame: encoding and decoding.
library;

import 'dart:typed_data';
import 'protocol_declaration.dart';
import 'protocol_utils.dart';
import 'packets.dart';

// ---------------------------------------------------------------------------
// Frame
// ---------------------------------------------------------------------------

class Frame {
  final FrameType type;
  final int firstSeq;
  final int seq;
  final int ack;
  final List<Packet> pkts;

  const Frame({
    required this.type,
    required this.firstSeq,
    required this.seq,
    required this.ack,
    required this.pkts,
  });

  // -------------------------------------------------------------------------
  // Encoding
  // -------------------------------------------------------------------------

  Uint8List toBytes() {
    final w = BinaryWriter();
    _toWriter(w);
    return w.dumps();
  }

  void _toWriter(BinaryWriter w) {
    w.writeBytes(Uint8List.fromList(frameId));
    w.writeUint8(type.value);
    w.writeUint16((firstSeq + 1) & 0xFFFF);
    w.writeUint16((seq + 1) & 0xFFFF);
    w.writeUint16((ack + 1) & 0xFFFF);

    if (type == FrameType.engine || type == FrameType.robot) {
      for (final pkt in pkts) {
        _encodePacket(pkt, w);
      }
    } else if (type == FrameType.ping) {
      assert(pkts.length == 1 && pkts[0] is PingPacket);
      pkts[0].toWriter(w);
    } else if (type == FrameType.engineAct) {
      assert(pkts.length == 1);
      final pkt = pkts[0];
      w.writeUint8(pkt.id ?? 0);
      pkt.toWriter(w);
    } else if (type == FrameType.reset || type == FrameType.fin) {
      assert(pkts.isEmpty);
    }
  }

  static void _encodePacket(Packet pkt, BinaryWriter w) {
    w.writeUint8(pkt.type.value);
    if (pkt.type == PacketType.command || pkt.type == PacketType.event) {
      w.writeUint16(pkt.byteLength + 1); // +1 for the id byte
      w.writeUint8(pkt.id ?? 0);
    } else {
      w.writeUint16(pkt.byteLength);
    }
    pkt.toWriter(w);
  }

  // -------------------------------------------------------------------------
  // Decoding
  // -------------------------------------------------------------------------

  static Frame fromBytes(Uint8List buffer) {
    final r = BinaryReader(buffer);
    return _fromReader(r);
  }

  static Frame _fromReader(BinaryReader r) {
    if (r.length < minFrameSize) throw ArgumentError('Frame too short.');

    // Verify frame ID.
    final id = r.readBytes(7);
    for (var i = 0; i < 7; i++) {
      if (id[i] != frameId[i]) throw ArgumentError('Invalid frame ID.');
    }

    final frameTypeVal = r.readUint8();
    final frameType = FrameType.fromValue(frameTypeVal);
    final firstSeq = (r.readUint16() - 1) & 0xFFFF;
    final seq = (r.readUint16() - 1) & 0xFFFF;
    final ack = (r.readUint16() - 1) & 0xFFFF;

    final pkts = <Packet>[];

    if (frameType == FrameType.engine || frameType == FrameType.robot) {
      var pktSeq = firstSeq;
      while (r.tell() < r.length) {
        final pktTypeVal = r.readUint8();
        final pktLen = r.readUint16();
        final expectedOffset = r.tell() + pktLen;
        // Clamp expected offset to buffer length to handle corrupt length fields.
        final safeOffset = expectedOffset.clamp(r.tell(), r.length);
        try {
          final pkt = _decodePacket(PacketType.fromValue(pktTypeVal), pktLen, r);
          // Seek to expected end in case packet was shorter/longer.
          if (r.tell() != safeOffset) r.seekSet(safeOffset);
          pkt.seq = pktSeq;
          pkt.ack = ack;
          if (!pkt.isOob()) pktSeq = (pktSeq + 1) & 0xFFFF;
          pkts.add(pkt);
        } catch (_) {
          // Ignore decode failures (version skew), skip to end of packet.
          if (r.tell() < safeOffset) r.seekSet(safeOffset);
        }
      }
    } else if (frameType == FrameType.ping) {
      final pkt = PingPacket.fromReader(r);
      pkts.add(pkt);
    } else if (frameType == FrameType.engineAct) {
      final pktLen = r.length - r.tell();
      try {
        final pkt = _decodePacket(PacketType.command, pktLen, r);
        pkt.seq = firstSeq;
        pkt.ack = ack;
        pkts.add(pkt);
      } catch (_) {
        // Ignore.
      }
    }
    // RESET and FIN frames carry no packets.

    return Frame(
        type: frameType,
        firstSeq: firstSeq,
        seq: seq,
        ack: ack,
        pkts: pkts);
  }

  static Packet _decodePacket(PacketType pktType, int pktLen, BinaryReader r) {
    if (pktType == PacketType.command || pktType == PacketType.event) {
      final pktId = r.readUint8();
      final factory = packetRegistry[pktId];
      if (factory != null) {
        return factory(r);
      } else if (pktType == PacketType.command) {
        final data = r.readBytes(pktLen - 1);
        return UnknownCommandPacket(pktId, data);
      } else {
        final data = r.readBytes(pktLen - 1);
        return UnknownEventPacket(pktId, data);
      }
    } else if (pktType == PacketType.ping) {
      return PingPacket.fromReader(r);
    } else if (pktType == PacketType.keyframe) {
      return KeyframePacket.fromReader(r, pktLen);
    } else if (pktType == PacketType.connect) {
      return ConnectPacket.fromReader(r);
    } else if (pktType == PacketType.disconnect) {
      return DisconnectPacket.fromReader(r);
    } else {
      throw ArgumentError('Unexpected packet type: $pktType');
    }
  }

  @override
  String toString() =>
      'Frame(type=$type, firstSeq=$firstSeq, seq=$seq, ack=$ack, pkts=${pkts.length})';
}
