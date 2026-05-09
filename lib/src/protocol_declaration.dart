/// Protocol-level enums, constants, and declarations.
library;

/// Frame type enumeration (matches pycozmo FrameType).
enum FrameType {
  reset(0x01),
  resetAck(0x02),
  fin(0x03),
  engineAct(0x04),
  engine(0x07),
  robot(0x09),
  ping(0x0b);

  final int value;
  const FrameType(this.value);

  static FrameType fromValue(int v) =>
      FrameType.values.firstWhere((e) => e.value == v,
          orElse: () => throw ArgumentError('Unknown FrameType: $v'));
}

/// Packet type enumeration (matches pycozmo PacketType).
enum PacketType {
  unknown(-1),
  connect(0x02),
  disconnect(0x03),
  command(0x04),
  event(0x05),
  keyframe(0x0a),
  ping(0x0b);

  final int value;
  const PacketType(this.value);

  static PacketType fromValue(int v) =>
      PacketType.values.firstWhere((e) => e.value == v,
          orElse: () => PacketType.unknown);
}

// Frame identification bytes.
final frameId = <int>[0x43, 0x4F, 0x5A, 0x03, 0x52, 0x45, 0x01]; // "COZ\x03RE\x01"

const int minFrameSize = 7 + 1 + 2 + 2 + 2; // frameId + type + 3 x uint16
const int maxFrameSize = 1051;
const int maxFramePayloadSize = maxFrameSize - minFrameSize;

const int firstRobotPacketId = 0xb0;
const int firmwareVersion = 2381;

/// Maximum normal sequence number (inclusive).
const int maxSeq = 0xfffe;

/// Out-of-band sequence number.
const int oobSeq = 0xffff;
