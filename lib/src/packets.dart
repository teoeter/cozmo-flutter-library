/// Core protocol packet classes: base Packet, Connect, Disconnect, Ping,
/// Keyframe, and a representative set of Commands and Events.
library;

import 'dart:typed_data';
import 'lights.dart';
import 'protocol_declaration.dart';
import 'protocol_utils.dart';

// ---------------------------------------------------------------------------
// Abstract Packet base
// ---------------------------------------------------------------------------

abstract class Packet {
  final PacketType type;
  final int? id;

  /// Sequence number (OOB by default).
  int seq;

  /// Acknowledged sequence number (OOB by default).
  int ack;

  Packet(this.type, {this.id, this.seq = oobSeq, this.ack = oobSeq});

  bool isOob() => type.value >= PacketType.event.value;

  bool isFromRobot() {
    if (id != null) return id! >= firstRobotPacketId;
    return type == PacketType.connect ||
        (type == PacketType.ping && seq > 0);
  }

  bool isFromEngine() => !isFromRobot();

  int get byteLength;

  void toWriter(BinaryWriter writer);

  Uint8List toBytes() {
    final w = BinaryWriter();
    toWriter(w);
    return w.dumps();
  }
}

// ---------------------------------------------------------------------------
// Connect
// ---------------------------------------------------------------------------

class ConnectPacket extends Packet {
  ConnectPacket() : super(PacketType.connect);

  @override
  int get byteLength => 0;

  @override
  void toWriter(BinaryWriter writer) {}

  static ConnectPacket fromReader(BinaryReader reader) => ConnectPacket();
}

// ---------------------------------------------------------------------------
// Disconnect
// ---------------------------------------------------------------------------

class DisconnectPacket extends Packet {
  DisconnectPacket() : super(PacketType.disconnect, id: 0x03);

  @override
  int get byteLength => 0;

  @override
  void toWriter(BinaryWriter writer) {}

  static DisconnectPacket fromReader(BinaryReader reader) => DisconnectPacket();
}

// ---------------------------------------------------------------------------
// Ping
// ---------------------------------------------------------------------------

class PingPacket extends Packet {
  double timeSentMs;
  int counter;
  int last;
  int unknown;

  PingPacket({
    this.timeSentMs = 0.0,
    this.counter = 0,
    this.last = 0,
    this.unknown = 0,
  }) : super(PacketType.ping);

  @override
  int get byteLength => 8 + 4 + 4 + 1; // double + uint32 + uint32 + uint8

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeFloat64(timeSentMs);
    writer.writeUint32(counter);
    writer.writeUint32(last);
    writer.writeUint8(unknown);
  }

  static PingPacket fromReader(BinaryReader reader) => PingPacket(
        timeSentMs: reader.readFloat64(),
        counter: reader.readUint32(),
        last: reader.readUint32(),
        unknown: reader.readUint8(),
      );
}

// ---------------------------------------------------------------------------
// Keyframe
// ---------------------------------------------------------------------------

class KeyframePacket extends Packet {
  final Uint8List data;

  KeyframePacket(this.data) : super(PacketType.keyframe);

  @override
  int get byteLength => data.length;

  @override
  void toWriter(BinaryWriter writer) => writer.writeBytes(data);

  static KeyframePacket fromReader(BinaryReader reader, int length) =>
      KeyframePacket(reader.readBytes(length));
}

// ---------------------------------------------------------------------------
// Unknown packets (for forward compat)
// ---------------------------------------------------------------------------

class UnknownCommandPacket extends Packet {
  final Uint8List data;

  UnknownCommandPacket(int packetId, this.data)
      : super(PacketType.command, id: packetId);

  @override
  int get byteLength => data.length;

  @override
  void toWriter(BinaryWriter writer) => writer.writeBytes(data);
}

class UnknownEventPacket extends Packet {
  final Uint8List data;

  UnknownEventPacket(int packetId, this.data)
      : super(PacketType.event, id: packetId);

  @override
  int get byteLength => data.length;

  @override
  void toWriter(BinaryWriter writer) => writer.writeBytes(data);
}

// ---------------------------------------------------------------------------
// Command: Enable (id=0x25)
// ---------------------------------------------------------------------------

class EnableCommand extends Packet {
  static const int packetId = 0x25;

  EnableCommand() : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 0;

  @override
  void toWriter(BinaryWriter writer) {}

  static EnableCommand fromReader(BinaryReader reader) => EnableCommand();
}

// ---------------------------------------------------------------------------
// Command: DriveWheels (id=0x32)
// ---------------------------------------------------------------------------

class DriveWheelsCommand extends Packet {
  static const int packetId = 0x32;

  double lwheelSpeedMmps;
  double rwheelSpeedMmps;
  double lwheelAccMmps2;
  double rwheelAccMmps2;

  DriveWheelsCommand({
    this.lwheelSpeedMmps = 0.0,
    this.rwheelSpeedMmps = 0.0,
    this.lwheelAccMmps2 = 0.0,
    this.rwheelAccMmps2 = 0.0,
  }) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 16;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeFloat32(lwheelSpeedMmps);
    writer.writeFloat32(rwheelSpeedMmps);
    writer.writeFloat32(lwheelAccMmps2);
    writer.writeFloat32(rwheelAccMmps2);
  }

  static DriveWheelsCommand fromReader(BinaryReader reader) =>
      DriveWheelsCommand(
        lwheelSpeedMmps: reader.readFloat32(),
        rwheelSpeedMmps: reader.readFloat32(),
        lwheelAccMmps2: reader.readFloat32(),
        rwheelAccMmps2: reader.readFloat32(),
      );
}

// ---------------------------------------------------------------------------
// Command: StopAllMotors (id=0x3B)
// ---------------------------------------------------------------------------

class StopAllMotorsCommand extends Packet {
  static const int packetId = 0x3B;

  StopAllMotorsCommand() : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 0;

  @override
  void toWriter(BinaryWriter writer) {}

  static StopAllMotorsCommand fromReader(BinaryReader reader) =>
      StopAllMotorsCommand();
}

// ---------------------------------------------------------------------------
// Command: SetHeadAngle (id=0x37)
// ---------------------------------------------------------------------------

class SetHeadAngleCommand extends Packet {
  static const int packetId = 0x37;

  double angle;
  double maxSpeed;
  double accel;
  double duration;
  int actionId;

  SetHeadAngleCommand({
    this.angle = 0.0,
    this.maxSpeed = 15.0,
    this.accel = 20.0,
    this.duration = 0.0,
    this.actionId = 0,
  }) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 17; // 4 floats (16) + 1 uint8

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeFloat32(angle);
    writer.writeFloat32(maxSpeed);
    writer.writeFloat32(accel);
    writer.writeFloat32(duration);
    writer.writeUint8(actionId);
  }

  static SetHeadAngleCommand fromReader(BinaryReader reader) =>
      SetHeadAngleCommand(
        angle: reader.readFloat32(),
        maxSpeed: reader.readFloat32(),
        accel: reader.readFloat32(),
        duration: reader.readFloat32(),
        actionId: reader.readUint8(),
      );
}

// ---------------------------------------------------------------------------
// Command: SetRobotVolume (id=0x60)
// ---------------------------------------------------------------------------

class SetRobotVolumeCommand extends Packet {
  static const int packetId = 0x60;

  int level;

  SetRobotVolumeCommand({this.level = 0})
      : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 2;

  @override
  void toWriter(BinaryWriter writer) => writer.writeUint16(level);

  static SetRobotVolumeCommand fromReader(BinaryReader reader) =>
      SetRobotVolumeCommand(level: reader.readUint16());
}

// LightState write/read helpers (LightState defined in lights.dart).
void _writeLightState(BinaryWriter writer, LightState s) {
  writer.writeUint16(s.onColor);
  writer.writeUint16(s.offColor);
  writer.writeUint8(s.onFrames);
  writer.writeUint8(s.offFrames);
  writer.writeUint8(s.transitionOnFrames);
  writer.writeUint8(s.transitionOffFrames);
  writer.writeInt16(s.offset);
}

LightState _readLightState(BinaryReader reader) => LightState(
      onColor: reader.readUint16(),
      offColor: reader.readUint16(),
      onFrames: reader.readUint8(),
      offFrames: reader.readUint8(),
      transitionOnFrames: reader.readUint8(),
      transitionOffFrames: reader.readUint8(),
      offset: reader.readInt16(),
    );

// Command: LightStateCenter (id=0x03)
// Sets the 3 backpack LED channels (top, middle, bottom).
// Matches pycozmo LightStateCenter.
// ---------------------------------------------------------------------------

class LightStateCenterCommand extends Packet {
  static const int packetId = 0x03;

  // Top, middle, bottom LED states.
  final LightState top;
  final LightState middle;
  final LightState bottom;
  final int unknown; // uint8, always 0

  LightStateCenterCommand({
    this.top = LightState.off,
    this.middle = LightState.off,
    this.bottom = LightState.off,
    this.unknown = 0,
  }) : super(PacketType.command, id: packetId);

  /// Convenience: set all 3 channels to the same [state].
  factory LightStateCenterCommand.all(LightState state) =>
      LightStateCenterCommand(top: state, middle: state, bottom: state);

  /// Convenience: solid colour on all channels.
  factory LightStateCenterCommand.solidColor(int color) =>
      LightStateCenterCommand.all(LightState.solid(color));

  /// Turn off all backpack lights.
  factory LightStateCenterCommand.allOff() => LightStateCenterCommand();

  @override
  int get byteLength => 10 * 3 + 1; // 3 LightStates + uint8

  @override
  void toWriter(BinaryWriter writer) {
    _writeLightState(writer, top);
    _writeLightState(writer, middle);
    _writeLightState(writer, bottom);
    writer.writeUint8(unknown);
  }

  static LightStateCenterCommand fromReader(BinaryReader reader) =>
      LightStateCenterCommand(
        top: _readLightState(reader),
        middle: _readLightState(reader),
        bottom: _readLightState(reader),
        unknown: reader.readUint8(),
      );
}

// ---------------------------------------------------------------------------
// Event: RobotState (id=0xF0)
// ---------------------------------------------------------------------------

class RobotStateEvent extends Packet {
  static const int packetId = 0xF0;

  // Wire order matches pycozmo protocol_encoder.RobotState exactly.
  int timestamp;
  int poseFrameId;
  int poseOriginId;
  double poseX;
  double poseY;
  double poseZ;
  double poseAngle; // yaw in radians
  double posePitch;
  double leftWheelSpeedMmps;
  double rightWheelSpeedMmps;
  double headAngle; // radians
  double liftHeightMm;
  double accelX;
  double accelY;
  double accelZ;
  double gyroX;
  double gyroY;
  double gyroZ;
  double batteryVoltage;
  int status;
  int cliffDataFl;
  int cliffDataFr;
  int cliffDataBl;
  int cliffDataBr;
  int backpackTouchSensorRaw;
  int currentCamera;

  RobotStateEvent({
    this.timestamp = 0,
    this.poseFrameId = 0,
    this.poseOriginId = 0,
    this.poseX = 0.0,
    this.poseY = 0.0,
    this.poseZ = 0.0,
    this.poseAngle = 0.0,
    this.posePitch = 0.0,
    this.leftWheelSpeedMmps = 0.0,
    this.rightWheelSpeedMmps = 0.0,
    this.headAngle = 0.0,
    this.liftHeightMm = 0.0,
    this.accelX = 0.0,
    this.accelY = 0.0,
    this.accelZ = 0.0,
    this.gyroX = 0.0,
    this.gyroY = 0.0,
    this.gyroZ = 0.0,
    this.batteryVoltage = 0.0,
    this.status = 0,
    this.cliffDataFl = 0,
    this.cliffDataFr = 0,
    this.cliffDataBl = 0,
    this.cliffDataBr = 0,
    this.backpackTouchSensorRaw = 0,
    this.currentCamera = 0,
  }) : super(PacketType.event, id: packetId);

  @override
  // 3×u32 + 16×f32 + 1×u32 + 4×u16 + 1×u16 + 1×u8 = 12 + 64 + 4 + 8 + 2 + 1 = 91
  int get byteLength => 91;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeUint32(timestamp);
    writer.writeUint32(poseFrameId);
    writer.writeUint32(poseOriginId);
    writer.writeFloat32(poseX);
    writer.writeFloat32(poseY);
    writer.writeFloat32(poseZ);
    writer.writeFloat32(poseAngle);
    writer.writeFloat32(posePitch);
    writer.writeFloat32(leftWheelSpeedMmps);
    writer.writeFloat32(rightWheelSpeedMmps);
    writer.writeFloat32(headAngle);
    writer.writeFloat32(liftHeightMm);
    writer.writeFloat32(accelX);
    writer.writeFloat32(accelY);
    writer.writeFloat32(accelZ);
    writer.writeFloat32(gyroX);
    writer.writeFloat32(gyroY);
    writer.writeFloat32(gyroZ);
    writer.writeFloat32(batteryVoltage);
    writer.writeUint32(status);
    writer.writeUint16(cliffDataFl);
    writer.writeUint16(cliffDataFr);
    writer.writeUint16(cliffDataBl);
    writer.writeUint16(cliffDataBr);
    writer.writeUint16(backpackTouchSensorRaw);
    writer.writeUint8(currentCamera);
  }

  static RobotStateEvent fromReader(BinaryReader reader) => RobotStateEvent(
        timestamp: reader.readUint32(),
        poseFrameId: reader.readUint32(),
        poseOriginId: reader.readUint32(),
        poseX: reader.readFloat32(),
        poseY: reader.readFloat32(),
        poseZ: reader.readFloat32(),
        poseAngle: reader.readFloat32(),
        posePitch: reader.readFloat32(),
        leftWheelSpeedMmps: reader.readFloat32(),
        rightWheelSpeedMmps: reader.readFloat32(),
        headAngle: reader.readFloat32(),
        liftHeightMm: reader.readFloat32(),
        accelX: reader.readFloat32(),
        accelY: reader.readFloat32(),
        accelZ: reader.readFloat32(),
        gyroX: reader.readFloat32(),
        gyroY: reader.readFloat32(),
        gyroZ: reader.readFloat32(),
        batteryVoltage: reader.readFloat32(),
        status: reader.readUint32(),
        cliffDataFl: reader.readUint16(),
        cliffDataFr: reader.readUint16(),
        cliffDataBl: reader.readUint16(),
        cliffDataBr: reader.readUint16(),
        backpackTouchSensorRaw: reader.readUint16(),
        currentCamera: reader.readUint8(),
      );
}

// ---------------------------------------------------------------------------
// Command: SetLiftHeight (id=0x36)
// ---------------------------------------------------------------------------

class SetLiftHeightCommand extends Packet {
  static const int packetId = 0x36;

  double height; // mm (32–92)
  double maxSpeed;
  double accel;
  double duration;
  int actionId;

  SetLiftHeightCommand({
    this.height = 32.0,
    this.maxSpeed = 3.0,
    this.accel = 20.0,
    this.duration = 0.0,
    this.actionId = 0,
  }) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 17; // 4 floats + 1 uint8

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeFloat32(height);
    writer.writeFloat32(maxSpeed);
    writer.writeFloat32(accel);
    writer.writeFloat32(duration);
    writer.writeUint8(actionId);
  }

  static SetLiftHeightCommand fromReader(BinaryReader reader) =>
      SetLiftHeightCommand(
        height: reader.readFloat32(),
        maxSpeed: reader.readFloat32(),
        accel: reader.readFloat32(),
        duration: reader.readFloat32(),
        actionId: reader.readUint8(),
      );
}

// ---------------------------------------------------------------------------
// Command: MoveLift (id=0x35) — raw motor speed (-1.0 to 1.0)
// ---------------------------------------------------------------------------

class MoveLiftCommand extends Packet {
  static const int packetId = 0x35;

  double speed;

  MoveLiftCommand({this.speed = 0.0})
      : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 4;

  @override
  void toWriter(BinaryWriter writer) => writer.writeFloat32(speed);

  static MoveLiftCommand fromReader(BinaryReader reader) =>
      MoveLiftCommand(speed: reader.readFloat32());
}

// ---------------------------------------------------------------------------
// Command: MoveHead (id=0x6D) — raw motor speed (-1.0 to 1.0)
// ---------------------------------------------------------------------------

class MoveHeadCommand extends Packet {
  static const int packetId = 0x6D;

  double speed;

  MoveHeadCommand({this.speed = 0.0})
      : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 4;

  @override
  void toWriter(BinaryWriter writer) => writer.writeFloat32(speed);

  static MoveHeadCommand fromReader(BinaryReader reader) =>
      MoveHeadCommand(speed: reader.readFloat32());
}

// ---------------------------------------------------------------------------
// Command: SetOrigin (id=0x45)
// ---------------------------------------------------------------------------

class SetOriginCommand extends Packet {
  static const int packetId = 0x45;

  final int unknown0;
  final int poseFrameId;
  final int poseOriginId;
  final double poseX;
  final double poseY;
  final int unknown5;

  SetOriginCommand({
    this.unknown0 = 0,
    this.poseFrameId = 0,
    this.poseOriginId = 1,
    this.poseX = 0.0,
    this.poseY = 0.0,
    this.unknown5 = 0x80000000,
  }) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 24; // 4 x uint32 + 2 x float32

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeUint32(unknown0);
    writer.writeUint32(poseFrameId);
    writer.writeUint32(poseOriginId);
    writer.writeFloat32(poseX);
    writer.writeFloat32(poseY);
    writer.writeUint32(unknown5);
  }

  static SetOriginCommand fromReader(BinaryReader reader) {
    return SetOriginCommand(
      unknown0: reader.readUint32(),
      poseFrameId: reader.readUint32(),
      poseOriginId: reader.readUint32(),
      poseX: reader.readFloat32(),
      poseY: reader.readFloat32(),
      unknown5: reader.readUint32(),
    );
  }
}

// ---------------------------------------------------------------------------
// Command: GoToPose (id=0x0E)
// ---------------------------------------------------------------------------

class GoToPoseCommand extends Packet {
  static const int packetId = 0x0E;

  double x;
  double y;
  double rad;
  int motionProfileTag;

  GoToPoseCommand({
    this.x = 0.0,
    this.y = 0.0,
    this.rad = 0.0,
    this.motionProfileTag = 0,
  }) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 16;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeFloat32(x);
    writer.writeFloat32(y);
    writer.writeFloat32(rad);
    writer.writeUint32(motionProfileTag);
  }

  static GoToPoseCommand fromReader(BinaryReader reader) => GoToPoseCommand(
        x: reader.readFloat32(),
        y: reader.readFloat32(),
        rad: reader.readFloat32(),
        motionProfileTag: reader.readUint32(),
      );
}

// ---------------------------------------------------------------------------
// Command: AppendPathSegLine (id=0x09)
// ---------------------------------------------------------------------------

class AppendPathSegLineCommand extends Packet {
  static const int packetId = 0x09;

  double fromX;
  double fromY;
  double toX;
  double toY;
  double speedMmps;
  double accelMmps2;
  double decelMmps2;

  AppendPathSegLineCommand({
    this.fromX = 0.0,
    this.fromY = 0.0,
    this.toX = 0.0,
    this.toY = 0.0,
    this.speedMmps = 100.0,
    this.accelMmps2 = 200.0,
    this.decelMmps2 = 200.0,
  }) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 28;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeFloat32(fromX);
    writer.writeFloat32(fromY);
    writer.writeFloat32(toX);
    writer.writeFloat32(toY);
    writer.writeFloat32(speedMmps);
    writer.writeFloat32(accelMmps2);
    writer.writeFloat32(decelMmps2);
  }

  static AppendPathSegLineCommand fromReader(BinaryReader reader) =>
      AppendPathSegLineCommand(
        fromX: reader.readFloat32(),
        fromY: reader.readFloat32(),
        toX: reader.readFloat32(),
        toY: reader.readFloat32(),
        speedMmps: reader.readFloat32(),
        accelMmps2: reader.readFloat32(),
        decelMmps2: reader.readFloat32(),
      );
}

// ---------------------------------------------------------------------------
// Command: AppendPathSegPointTurn (id=0x0A)
// ---------------------------------------------------------------------------

class AppendPathSegPointTurnCommand extends Packet {
  static const int packetId = 0x0A;

  double x;
  double y;
  double angleRad;
  double angleToleranceRad;
  double speedMmps;
  double accelMmps2;
  double decelMmps2;

  AppendPathSegPointTurnCommand({
    this.x = 0.0,
    this.y = 0.0,
    this.angleRad = 0.0,
    this.angleToleranceRad = 0.01,
    this.speedMmps = 100.0,
    this.accelMmps2 = 200.0,
    this.decelMmps2 = 200.0,
  }) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 28;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeFloat32(x);
    writer.writeFloat32(y);
    writer.writeFloat32(angleRad);
    writer.writeFloat32(angleToleranceRad);
    writer.writeFloat32(speedMmps);
    writer.writeFloat32(accelMmps2);
    writer.writeFloat32(decelMmps2);
  }

  static AppendPathSegPointTurnCommand fromReader(BinaryReader reader) =>
      AppendPathSegPointTurnCommand(
        x: reader.readFloat32(),
        y: reader.readFloat32(),
        angleRad: reader.readFloat32(),
        angleToleranceRad: reader.readFloat32(),
        speedMmps: reader.readFloat32(),
        accelMmps2: reader.readFloat32(),
        decelMmps2: reader.readFloat32(),
      );
}

// ---------------------------------------------------------------------------
// Command: ExecutePath (id=0x0C)
// ---------------------------------------------------------------------------

class ExecutePathCommand extends Packet {
  static const int packetId = 0x0C;

  int eventId;

  ExecutePathCommand({this.eventId = 1})
      : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 4;

  @override
  void toWriter(BinaryWriter writer) => writer.writeUint32(eventId);

  static ExecutePathCommand fromReader(BinaryReader reader) =>
      ExecutePathCommand(eventId: reader.readUint32());
}

// ---------------------------------------------------------------------------
// Command: TurnInPlaceAtSpeed (id=0x33)
// ---------------------------------------------------------------------------

class TurnInPlaceAtSpeedCommand extends Packet {
  static const int packetId = 0x33;

  double wheelSpeedMmps;
  double wheelAccMmps2;
  double angleLimitRad;
  double toleranceRad;
  int isAbsolute;

  TurnInPlaceAtSpeedCommand({
    this.wheelSpeedMmps = 100.0,
    this.wheelAccMmps2 = 200.0,
    this.angleLimitRad = 0.0,
    this.toleranceRad = 0.02,
    this.isAbsolute = 0,
  }) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 17;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeFloat32(wheelSpeedMmps);
    writer.writeFloat32(wheelAccMmps2);
    writer.writeFloat32(angleLimitRad);
    writer.writeFloat32(toleranceRad);
    writer.writeUint8(isAbsolute);
  }

  static TurnInPlaceAtSpeedCommand fromReader(BinaryReader reader) =>
      TurnInPlaceAtSpeedCommand(
        wheelSpeedMmps: reader.readFloat32(),
        wheelAccMmps2: reader.readFloat32(),
        angleLimitRad: reader.readFloat32(),
        toleranceRad: reader.readFloat32(),
        isAbsolute: reader.readUint8(),
      );
}

// ---------------------------------------------------------------------------
// Command: OutputAudio (id=0x5B)
// ---------------------------------------------------------------------------

class OutputAudioCommand extends Packet {
  static const int packetId = 0x5B;

  final List<int> samples; // 744 u-law encoded samples per frame

  OutputAudioCommand(this.samples) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => samples.length;

  @override
  void toWriter(BinaryWriter writer) => writer.writeUint8Array(samples);

  static OutputAudioCommand fromReader(BinaryReader reader, int length) =>
      OutputAudioCommand(reader.readBytes(length).toList());
}

// ---------------------------------------------------------------------------
// Command: EnableCamera (id=0x4C)
// ---------------------------------------------------------------------------

/// image_send_mode: 0=off, 1=single shot, 2=stream; image_resolution: 4=320×240
class EnableCameraCommand extends Packet {
  static const int packetId = 0x4C;

  int imageSendMode;
  int imageResolution;

  EnableCameraCommand({this.imageSendMode = 1, this.imageResolution = 4})
      : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 2;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeUint8(imageSendMode);
    writer.writeUint8(imageResolution);
  }

  static EnableCameraCommand fromReader(BinaryReader reader) =>
      EnableCameraCommand(
        imageSendMode: reader.readUint8(),
        imageResolution: reader.readUint8(),
      );
}

// ---------------------------------------------------------------------------
// Command: EnableColorImages (id=0x66)
// ---------------------------------------------------------------------------

class EnableColorImagesCommand extends Packet {
  static const int packetId = 0x66;

  bool enable;

  EnableColorImagesCommand({this.enable = true})
      : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 1;

  @override
  void toWriter(BinaryWriter writer) => writer.writeUint8(enable ? 1 : 0);

  static EnableColorImagesCommand fromReader(BinaryReader reader) =>
      EnableColorImagesCommand(enable: reader.readUint8() != 0);
}

// ---------------------------------------------------------------------------
// Command: DisplayImage (id=0x97)
// ---------------------------------------------------------------------------

/// Sends a 128×32 1-bit image to Cozmo's face display.
/// [pixels] must be 512 bytes (128 × 32 / 8) in row-major, LSB-first order.
class DisplayImageCommand extends Packet {
  static const int packetId = 0x97;

  final List<int> pixels;

  DisplayImageCommand(this.pixels) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 2 + pixels.length; // uint16 length prefix + data

  @override
  void toWriter(BinaryWriter writer) => writer.writeVarrayUint16(pixels);

  static DisplayImageCommand fromReader(BinaryReader reader, int length) =>
      DisplayImageCommand(reader.readBytes(length).toList());
}

// ---------------------------------------------------------------------------
// Command: StartAnimation (id=0x9B)
// ---------------------------------------------------------------------------

class StartAnimationCommand extends Packet {
  static const int packetId = 0x9B;

  int animId;

  StartAnimationCommand({this.animId = 0})
      : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 1;

  @override
  void toWriter(BinaryWriter writer) => writer.writeUint8(animId);

  static StartAnimationCommand fromReader(BinaryReader reader) =>
      StartAnimationCommand(animId: reader.readUint8());
}

// ---------------------------------------------------------------------------
// Command: EndAnimation (id=0x9A)
// ---------------------------------------------------------------------------

class EndAnimationCommand extends Packet {
  static const int packetId = 0x9A;

  EndAnimationCommand() : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 0;

  @override
  void toWriter(BinaryWriter writer) {}

  static EndAnimationCommand fromReader(BinaryReader reader) =>
      EndAnimationCommand();
}

// ---------------------------------------------------------------------------
// Command: ObjectConnect (id=0x05)
// ---------------------------------------------------------------------------

class ObjectConnectCommand extends Packet {
  static const int packetId = 0x05;

  int factoryId;
  bool connect;

  ObjectConnectCommand({this.factoryId = 0, this.connect = true})
      : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 5;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeUint32(factoryId);
    writer.writeUint8(connect ? 1 : 0);
  }

  static ObjectConnectCommand fromReader(BinaryReader reader) =>
      ObjectConnectCommand(
        factoryId: reader.readUint32(),
        connect: reader.readUint8() != 0,
      );
}

// ---------------------------------------------------------------------------
// Command: CubeId (select cube) (id=0x10)
// ---------------------------------------------------------------------------

class CubeIdCommand extends Packet {
  static const int packetId = 0x10;

  int objectId;

  CubeIdCommand({this.objectId = 0}) : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 1;

  @override
  void toWriter(BinaryWriter writer) => writer.writeUint8(objectId);

  static CubeIdCommand fromReader(BinaryReader reader) =>
      CubeIdCommand(objectId: reader.readUint8());
}

// ---------------------------------------------------------------------------
// Command: CubeLights (id=0x33) — 4 light states
// ---------------------------------------------------------------------------

class CubeLightsCommand extends Packet {
  static const int packetId = 0x33;

  final List<LightStateData> states; // exactly 4

  CubeLightsCommand(this.states)
      : assert(states.length == 4),
        super(PacketType.command, id: packetId);

  @override
  int get byteLength => 4 * 10; // 4 × LightState (10 bytes each)

  @override
  void toWriter(BinaryWriter writer) {
    for (final s in states) {
      writer.writeUint16(s.onColor);
      writer.writeUint16(s.offColor);
      writer.writeUint8(s.onFrames);
      writer.writeUint8(s.offFrames);
      writer.writeUint8(s.transitionOnFrames);
      writer.writeUint8(s.transitionOffFrames);
      writer.writeInt16(s.offset);
    }
  }
}

/// Plain data class for a single light slot used by [CubeLightsCommand].
class LightStateData {
  final int onColor;
  final int offColor;
  final int onFrames;
  final int offFrames;
  final int transitionOnFrames;
  final int transitionOffFrames;
  final int offset;

  const LightStateData({
    this.onColor = 0,
    this.offColor = 0,
    this.onFrames = 0,
    this.offFrames = 0,
    this.transitionOnFrames = 0,
    this.transitionOffFrames = 0,
    this.offset = 0,
  });

  /// Construct from a [LightState].
  factory LightStateData.fromLightState(LightState ls) => LightStateData(
        onColor: ls.onColor,
        offColor: ls.offColor,
        onFrames: ls.onFrames,
        offFrames: ls.offFrames,
        transitionOnFrames: ls.transitionOnFrames,
        transitionOffFrames: ls.transitionOffFrames,
        offset: ls.offset,
      );
}

// ---------------------------------------------------------------------------
// Event: PathFollowingEvent (id=0xC2)
// ---------------------------------------------------------------------------

enum PathEventType {
  pathStarted(0),
  pathInterrupted(1),
  pathCompleted(2);

  final int value;
  const PathEventType(this.value);

  static PathEventType fromValue(int v) =>
      PathEventType.values.firstWhere((e) => e.value == v,
          orElse: () => PathEventType.pathInterrupted);
}

class PathFollowingEvent extends Packet {
  static const int packetId = 0xC2;

  PathEventType eventType;

  PathFollowingEvent({this.eventType = PathEventType.pathStarted})
      : super(PacketType.event, id: packetId);

  @override
  int get byteLength => 1;

  @override
  void toWriter(BinaryWriter writer) => writer.writeUint8(eventType.value);

  static PathFollowingEvent fromReader(BinaryReader reader) =>
      PathFollowingEvent(
          eventType: PathEventType.fromValue(reader.readUint8()));
}

// ---------------------------------------------------------------------------
// Event: AnimationEnded (id=0xCB)
// ---------------------------------------------------------------------------

class AnimationEndedEvent extends Packet {
  static const int packetId = 0xCB;

  int animId;

  AnimationEndedEvent({this.animId = 0})
      : super(PacketType.event, id: packetId);

  @override
  int get byteLength => 1;

  @override
  void toWriter(BinaryWriter writer) => writer.writeUint8(animId);

  static AnimationEndedEvent fromReader(BinaryReader reader) =>
      AnimationEndedEvent(animId: reader.readUint8());
}

// ---------------------------------------------------------------------------
// Event: ObjectAvailable (id=0xF3)
// ---------------------------------------------------------------------------

class ObjectAvailableEvent extends Packet {
  static const int packetId = 0xF3;

  int factoryId;
  int objectType; // raw int; see protocol_declaration for ObjectType enum
  int rssi;

  ObjectAvailableEvent({this.factoryId = 0, this.objectType = 0, this.rssi = 0})
      : super(PacketType.event, id: packetId);

  @override
  int get byteLength => 9;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeUint32(factoryId);
    writer.writeInt32(objectType);
    writer.writeInt8(rssi);
  }

  static ObjectAvailableEvent fromReader(BinaryReader reader) =>
      ObjectAvailableEvent(
        factoryId: reader.readUint32(),
        objectType: reader.readInt32(),
        rssi: reader.readInt8(),
      );
}

// ---------------------------------------------------------------------------
// Event: ObjectConnectionState (id=0xD0)
// ---------------------------------------------------------------------------

class ObjectConnectionStateEvent extends Packet {
  static const int packetId = 0xD0;

  int objectId;
  int factoryId;
  int objectType;
  bool connected;

  ObjectConnectionStateEvent({
    this.objectId = 0,
    this.factoryId = 0,
    this.objectType = 0,
    this.connected = false,
  }) : super(PacketType.event, id: packetId);

  @override
  int get byteLength => 10;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeUint8(objectId);
    writer.writeUint32(factoryId);
    writer.writeUint32(objectType);
    writer.writeUint8(connected ? 1 : 0);
  }

  static ObjectConnectionStateEvent fromReader(BinaryReader reader) =>
      ObjectConnectionStateEvent(
        objectId: reader.readUint8(),
        factoryId: reader.readUint32(),
        objectType: reader.readUint32(),
        connected: reader.readUint8() != 0,
      );
}

// ---------------------------------------------------------------------------
// Event: FirmwareSignature (id=0xEE) — robot sends after Connect
// ---------------------------------------------------------------------------

class FirmwareSignatureEvent extends Packet {
  static const int packetId = 0xEE;

  final String signature;

  FirmwareSignatureEvent({this.signature = ''})
      : super(PacketType.event, id: packetId);

  @override
  int get byteLength => 2 + signature.length;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeUint16(signature.length);
    for (final c in signature.codeUnits) {
      writer.writeUint8(c);
    }
  }

  static FirmwareSignatureEvent fromReader(BinaryReader reader) {
    // The signature is a variable-length string; read remaining bytes.
    final remaining = reader.length - reader.tell();
    if (remaining <= 0) return FirmwareSignatureEvent();
    final bytes = reader.readBytes(remaining);
    // Try to decode as UTF-8 string, skip leading length if present.
    try {
      return FirmwareSignatureEvent(signature: String.fromCharCodes(bytes));
    } catch (_) {
      return FirmwareSignatureEvent();
    }
  }
}

// ---------------------------------------------------------------------------
// Event: HardwareInfo (id=0xC9) — robot sends after Connect
// ---------------------------------------------------------------------------

class HardwareInfoEvent extends Packet {
  static const int packetId = 0xC9;

  final int serialNumberHead;

  HardwareInfoEvent({this.serialNumberHead = 0})
      : super(PacketType.event, id: packetId);

  @override
  int get byteLength => 4;

  @override
  void toWriter(BinaryWriter writer) {
    writer.writeUint32(serialNumberHead);
  }

  static HardwareInfoEvent fromReader(BinaryReader reader) {
    final remaining = reader.length - reader.tell();
    if (remaining < 4) return HardwareInfoEvent();
    return HardwareInfoEvent(serialNumberHead: reader.readUint32());
  }
}

// ---------------------------------------------------------------------------
// Event: BodyInfo (id=0xED) — robot sends after Enable
// ---------------------------------------------------------------------------

class BodyInfoEvent extends Packet {
  static const int packetId = 0xED;

  final int serialNumber;
  final int bodyHwVersion;
  final int bodyColor;

  BodyInfoEvent({
    this.serialNumber = 0,
    this.bodyHwVersion = 0,
    this.bodyColor = 0,
  }) : super(PacketType.event, id: packetId);

  @override
  int get byteLength => 12;

  @override
  void toWriter(BinaryWriter writer) {
    writer
      ..writeUint32(serialNumber)
      ..writeUint32(bodyHwVersion)
      ..writeInt32(bodyColor);
  }

  static BodyInfoEvent fromReader(BinaryReader reader) {
    final remaining = reader.length - reader.tell();
    if (remaining < 12) return BodyInfoEvent();
    return BodyInfoEvent(
      serialNumber: reader.readUint32(),
      bodyHwVersion: reader.readUint32(),
      bodyColor: reader.readInt32(),
    );
  }
}

// ---------------------------------------------------------------------------
// Command: EnableAnimationState (id=0x9F) — enables AnimationState events
// ---------------------------------------------------------------------------

class EnableAnimationStateCommand extends Packet {
  static const int packetId = 0x9F;

  EnableAnimationStateCommand() : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 0;

  @override
  void toWriter(BinaryWriter writer) {}

  static EnableAnimationStateCommand fromReader(BinaryReader reader) =>
      EnableAnimationStateCommand();
}

// ---------------------------------------------------------------------------
// Command: OutputSilence (id=0x8F) — silence frame for audio stream
// ---------------------------------------------------------------------------

class OutputSilenceCommand extends Packet {
  static const int packetId = 0x8F;

  OutputSilenceCommand() : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 0;

  @override
  void toWriter(BinaryWriter writer) {}

  static OutputSilenceCommand fromReader(BinaryReader reader) =>
      OutputSilenceCommand();
}

// ---------------------------------------------------------------------------
// Command: SyncTime (id=0x4B) — enables RobotState event streaming
// ---------------------------------------------------------------------------

class SyncTimeCommand extends Packet {
  static const int packetId = 0x4B;

  final int timestamp;
  final int unknown;

  SyncTimeCommand({this.timestamp = 0, this.unknown = 0})
      : super(PacketType.command, id: packetId);

  @override
  int get byteLength => 8;

  @override
  void toWriter(BinaryWriter writer) {
    writer
      ..writeUint32(timestamp)
      ..writeUint32(unknown);
  }

  static SyncTimeCommand fromReader(BinaryReader reader) {
    return SyncTimeCommand(
      timestamp: reader.readUint32(),
      unknown: reader.readUint32(),
    );
  }
}

// ---------------------------------------------------------------------------
// Packet registry: id → fromReader factory
// ---------------------------------------------------------------------------

typedef PacketFromReader = Packet Function(BinaryReader reader);

final Map<int, PacketFromReader> packetRegistry = {
  EnableCommand.packetId: (r) => EnableCommand.fromReader(r),
  DriveWheelsCommand.packetId: (r) => DriveWheelsCommand.fromReader(r),
  StopAllMotorsCommand.packetId: (r) => StopAllMotorsCommand.fromReader(r),
  SetHeadAngleCommand.packetId: (r) => SetHeadAngleCommand.fromReader(r),
  SetLiftHeightCommand.packetId: (r) => SetLiftHeightCommand.fromReader(r),
  MoveLiftCommand.packetId: (r) => MoveLiftCommand.fromReader(r),
  MoveHeadCommand.packetId: (r) => MoveHeadCommand.fromReader(r),
  SetOriginCommand.packetId: (r) => SetOriginCommand.fromReader(r),
  GoToPoseCommand.packetId: (r) => GoToPoseCommand.fromReader(r),
  AppendPathSegLineCommand.packetId: (r) => AppendPathSegLineCommand.fromReader(r),
  AppendPathSegPointTurnCommand.packetId: (r) => AppendPathSegPointTurnCommand.fromReader(r),
  ExecutePathCommand.packetId: (r) => ExecutePathCommand.fromReader(r),
  TurnInPlaceAtSpeedCommand.packetId: (r) => TurnInPlaceAtSpeedCommand.fromReader(r),
  SetRobotVolumeCommand.packetId: (r) => SetRobotVolumeCommand.fromReader(r),
  LightStateCenterCommand.packetId: (r) => LightStateCenterCommand.fromReader(r),
  EnableCameraCommand.packetId: (r) => EnableCameraCommand.fromReader(r),
  EnableColorImagesCommand.packetId: (r) => EnableColorImagesCommand.fromReader(r),
  StartAnimationCommand.packetId: (r) => StartAnimationCommand.fromReader(r),
  EndAnimationCommand.packetId: (r) => EndAnimationCommand.fromReader(r),
  ObjectConnectCommand.packetId: (r) => ObjectConnectCommand.fromReader(r),
  CubeIdCommand.packetId: (r) => CubeIdCommand.fromReader(r),
  RobotStateEvent.packetId: (r) => RobotStateEvent.fromReader(r),
  PathFollowingEvent.packetId: (r) => PathFollowingEvent.fromReader(r),
  AnimationEndedEvent.packetId: (r) => AnimationEndedEvent.fromReader(r),
  ObjectAvailableEvent.packetId: (r) => ObjectAvailableEvent.fromReader(r),
  ObjectConnectionStateEvent.packetId: (r) => ObjectConnectionStateEvent.fromReader(r),
  FirmwareSignatureEvent.packetId: (r) => FirmwareSignatureEvent.fromReader(r),
  HardwareInfoEvent.packetId: (r) => HardwareInfoEvent.fromReader(r),
  BodyInfoEvent.packetId: (r) => BodyInfoEvent.fromReader(r),
  SyncTimeCommand.packetId: (r) => SyncTimeCommand.fromReader(r),
  EnableAnimationStateCommand.packetId: (r) => EnableAnimationStateCommand.fromReader(r),
  OutputSilenceCommand.packetId: (r) => OutputSilenceCommand.fromReader(r),
};
