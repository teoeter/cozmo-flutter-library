/// Tests for robot.dart — mirrors test_robot.py
library;

import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:cozmonaut_link/cozmonaut_link.dart';

void main() {
  // -------------------------------------------------------------------------
  // Robot constants
  // -------------------------------------------------------------------------
  group('RobotConstants', () {
    test('head angle range', () {
      expect(minHeadAngle.degrees, closeTo(-25.0, 1e-6));
      expect(maxHeadAngle.degrees, closeTo(44.5, 1e-6));
      expect(minHeadAngle < maxHeadAngle, isTrue);
    });

    test('lift height range', () {
      expect(minLiftHeight.mm, closeTo(32.0, 1e-6));
      expect(maxLiftHeight.mm, closeTo(92.0, 1e-6));
      expect(minLiftHeight.mm < maxLiftHeight.mm, isTrue);
    });

    test('lift arm geometry', () {
      expect(liftArmLength.mm, closeTo(66.0, 1e-6));
      expect(liftPivotHeight.mm, closeTo(45.0, 1e-6));
    });

    test('max wheel speed', () {
      expect(maxWheelSpeed.mmps, closeTo(200.0, 1e-6));
    });

    test('track width', () {
      expect(trackWidth.mm, closeTo(45.0, 1e-6));
    });

    test('frame rate', () {
      expect(frameRate, equals(30));
    });
  });

  // -------------------------------------------------------------------------
  // RobotStatusFlag
  // -------------------------------------------------------------------------
  group('RobotStatusFlag', () {
    test('flag values', () {
      expect(RobotStatusFlag.isMoving, equals(0x1));
      expect(RobotStatusFlag.isCarryingBlock, equals(0x2));
      expect(RobotStatusFlag.isPickingOrPlacing, equals(0x4));
      expect(RobotStatusFlag.isPickedUp, equals(0x8));
      expect(RobotStatusFlag.isFalling, equals(0x20));
      expect(RobotStatusFlag.isAnimating, equals(0x40));
      expect(RobotStatusFlag.isPathing, equals(0x80));
      expect(RobotStatusFlag.liftInPos, equals(0x100));
      expect(RobotStatusFlag.headInPos, equals(0x200));
      expect(RobotStatusFlag.isOnCharger, equals(0x1000));
      expect(RobotStatusFlag.isCharging, equals(0x2000));
      expect(RobotStatusFlag.cliffDetected, equals(0x4000));
      expect(RobotStatusFlag.areWheelsMoving, equals(0x8000));
    });

    test('all flags are powers of two', () {
      for (final f in RobotStatusFlag.names.keys) {
        expect(f > 0 && (f & (f - 1)) == 0, isTrue,
            reason: '0x${f.toRadixString(16)} is not a power of two');
      }
    });

    test('bitwise combination', () {
      final status =
          RobotStatusFlag.isMoving | RobotStatusFlag.isAnimating;
      expect(status & RobotStatusFlag.isMoving, isNonZero);
      expect(status & RobotStatusFlag.isAnimating, isNonZero);
      expect(status & RobotStatusFlag.isPickedUp, equals(0));
    });
  });

  // -------------------------------------------------------------------------
  // RobotOrientation
  // -------------------------------------------------------------------------
  group('RobotOrientation', () {
    test('enum values', () {
      expect(RobotOrientation.onThreads.value, equals(0));
      expect(RobotOrientation.onBack.value, equals(1));
      expect(RobotOrientation.onFace.value, equals(2));
      expect(RobotOrientation.onLeftSide.value, equals(3));
      expect(RobotOrientation.onRightSide.value, equals(4));
    });

    test('fromValue', () {
      expect(RobotOrientation.fromValue(2), equals(RobotOrientation.onFace));
    });
  });

  // -------------------------------------------------------------------------
  // LiftPosition
  // -------------------------------------------------------------------------
  group('LiftPosition', () {
    test('from height min', () {
      final lp = LiftPosition.fromHeight(minLiftHeight);
      expect(lp.height.mm, closeTo(minLiftHeight.mm, 1e-6));
    });

    test('from height max', () {
      final lp = LiftPosition.fromHeight(maxLiftHeight);
      expect(lp.height.mm, closeTo(maxLiftHeight.mm, 1e-6));
    });

    test('from ratio 0.0', () {
      final lp = LiftPosition.fromRatio(0.0);
      expect(lp.height.mm, closeTo(minLiftHeight.mm, 1e-6));
      expect(lp.ratio, closeTo(0.0, 1e-6));
    });

    test('from ratio 1.0', () {
      final lp = LiftPosition.fromRatio(1.0);
      expect(lp.height.mm, closeTo(maxLiftHeight.mm, 1e-6));
      expect(lp.ratio, closeTo(1.0, 1e-6));
    });

    test('from ratio 0.5', () {
      final lp = LiftPosition.fromRatio(0.5);
      final expected =
          minLiftHeight.mm + 0.5 * (maxLiftHeight.mm - minLiftHeight.mm);
      expect(lp.height.mm, closeTo(expected, 1e-6));
    });

    test('from angle zero', () {
      final lp = LiftPosition.fromAngle(Angle.radians(0));
      final expected = math.sin(0) * liftArmLength.mm + liftPivotHeight.mm;
      expect(lp.height.mm, closeTo(expected, 1e-6));
    });

    test('angle property is Angle', () {
      final lp = LiftPosition.fromRatio(0.5);
      expect(lp.angle, isA<Angle>());
    });

    test('ratio property', () {
      final lp = LiftPosition.fromHeight(Distance.mm(62.0));
      final expected = (62.0 - minLiftHeight.mm) /
          (maxLiftHeight.mm - minLiftHeight.mm);
      expect(lp.ratio, closeTo(expected, 1e-6));
    });
  });
}

/// Custom matcher for non-zero.
const isNonZero = _IsNonZero();

class _IsNonZero extends Matcher {
  const _IsNonZero();
  @override
  bool matches(dynamic item, Map matchState) => item != 0;
  @override
  Description describe(Description d) => d.add('non-zero');
}
