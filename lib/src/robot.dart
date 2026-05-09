/// Robot constants, status flags, and LiftPosition.
library;

import 'dart:math' as math;
import 'util.dart';

// ---------------------------------------------------------------------------
// Robot constants
// ---------------------------------------------------------------------------

final Angle minHeadAngle = Angle.degrees(-25.0);
final Angle maxHeadAngle = Angle.degrees(44.5);

final Distance minLiftHeight = Distance.mm(32.0);
final Distance maxLiftHeight = Distance.mm(92.0);

final Distance liftArmLength = Distance.mm(66.0);
final Distance liftPivotHeight = Distance.mm(45.0);

final Angle minLiftAngle = Angle.radians(
    math.asin((32.0 - 45.0) / 66.0));
final Angle maxLiftAngle = Angle.radians(
    math.asin((92.0 - 45.0) / 66.0));

final Speed maxWheelSpeed = Speed.mmps(200.0);
final Distance trackWidth = Distance.mm(45.0);

const int frameRate = 30;

// ---------------------------------------------------------------------------
// RobotStatusFlag
// ---------------------------------------------------------------------------

abstract final class RobotStatusFlag {
  static const int isMoving          = 0x00001;
  static const int isCarryingBlock   = 0x00002;
  static const int isPickingOrPlacing= 0x00004;
  static const int isPickedUp        = 0x00008;
  static const int isBodyAccMode     = 0x00010;
  static const int isFalling         = 0x00020;
  static const int isAnimating       = 0x00040;
  static const int isPathing         = 0x00080;
  static const int liftInPos         = 0x00100;
  static const int headInPos         = 0x00200;
  static const int isAnimBufferFull  = 0x00400;
  static const int isAnimatingIdle   = 0x00800;
  static const int isOnCharger       = 0x01000;
  static const int isCharging        = 0x02000;
  static const int cliffDetected     = 0x04000;
  static const int areWheelsMoving   = 0x08000;
  static const int isChargerOos      = 0x10000;

  static const Map<int, String> names = {
    isMoving:          'IS_MOVING',
    isCarryingBlock:   'IS_CARRYING_BLOCK',
    isPickingOrPlacing:'IS_PICKING_OR_PLACING',
    isPickedUp:        'IS_PICKED_UP',
    isBodyAccMode:     'IS_BODY_ACC_MODE',
    isFalling:         'IS_FALLING',
    isAnimating:       'IS_ANIMATING',
    isPathing:         'IS_PATHING',
    liftInPos:         'LIFT_IN_POS',
    headInPos:         'HEAD_IN_POS',
    isAnimBufferFull:  'IS_ANIM_BUFFER_FULL',
    isAnimatingIdle:   'IS_ANIMATING_IDLE',
    isOnCharger:       'IS_ON_CHARGER',
    isCharging:        'IS_CHARGING',
    cliffDetected:     'CLIFF_DETECTED',
    areWheelsMoving:   'ARE_WHEELS_MOVING',
    isChargerOos:      'IS_CHARGER_OOS',
  };
}

// ---------------------------------------------------------------------------
// RobotOrientation
// ---------------------------------------------------------------------------

enum RobotOrientation {
  onThreads(0),
  onBack(1),
  onFace(2),
  onLeftSide(3),
  onRightSide(4);

  final int value;
  const RobotOrientation(this.value);

  static RobotOrientation fromValue(int v) =>
      RobotOrientation.values.firstWhere((e) => e.value == v);
}

// ---------------------------------------------------------------------------
// LiftPosition
// ---------------------------------------------------------------------------

class LiftPosition {
  final Distance _height;

  LiftPosition.fromHeight(Distance height) : _height = height;

  LiftPosition.fromRatio(double ratio)
      : _height = Distance.mm(
            minLiftHeight.mm + ratio * (maxLiftHeight.mm - minLiftHeight.mm));

  LiftPosition.fromAngle(Angle angle)
      : _height = Distance.mm(
            math.sin(angle.radians) * liftArmLength.mm + liftPivotHeight.mm);

  Distance get height => _height;

  double get ratio =>
      (_height.mm - minLiftHeight.mm) / (maxLiftHeight.mm - minLiftHeight.mm);

  Angle get angle {
    final sinAngle = (_height.mm - liftPivotHeight.mm) / liftArmLength.mm;
    return Angle.radians(math.asin(sinAngle));
  }

  @override
  String toString() =>
      '<LiftPosition height=$_height ratio=${ratio.toStringAsFixed(3)} angle=$angle>';
}
