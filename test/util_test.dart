/// Tests for util.dart — mirrors test_util.py
library;

import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:cozmonaut_link/cozmonaut_link.dart';

void main() {
  // -------------------------------------------------------------------------
  // Angle
  // -------------------------------------------------------------------------
  group('Angle', () {
    test('from degrees', () {
      final a = Angle.degrees(90);
      expect(a.radians, closeTo(math.pi / 2, 1e-10));
      expect(a.degrees, closeTo(90.0, 1e-10));
    });

    test('from radians', () {
      final a = Angle.radians(math.pi);
      expect(a.degrees, closeTo(180.0, 1e-10));
    });

    test('add', () {
      final a = Angle.degrees(30) + Angle.degrees(60);
      expect(a.degrees, closeTo(90.0, 1e-10));
    });

    test('sub', () {
      final a = Angle.degrees(90) - Angle.degrees(30);
      expect(a.degrees, closeTo(60.0, 1e-10));
    });

    test('mul', () {
      final a = Angle.degrees(45) * 2;
      expect(a.degrees, closeTo(90.0, 1e-10));
    });

    test('div', () {
      final a = Angle.degrees(90) / 2;
      expect(a.degrees, closeTo(45.0, 1e-10));
    });

    test('equality', () {
      expect(Angle.degrees(45), equals(Angle.degrees(45)));
      expect(Angle.degrees(45) == Angle.degrees(46), isFalse);
    });

    test('less than / greater than', () {
      expect(Angle.degrees(10) < Angle.degrees(20), isTrue);
      expect(Angle.degrees(20) > Angle.degrees(10), isTrue);
    });

    test('absValue', () {
      expect(Angle.degrees(-45).absValue.degrees, closeTo(45.0, 1e-10));
    });

    test('zero', () {
      final a = Angle.radians(0);
      expect(a.degrees, closeTo(0.0, 1e-10));
      expect(a.radians, closeTo(0.0, 1e-10));
    });
  });

  // -------------------------------------------------------------------------
  // Distance
  // -------------------------------------------------------------------------
  group('Distance', () {
    test('from mm', () {
      final d = Distance.mm(100);
      expect(d.mm, closeTo(100.0, 1e-10));
      expect(d.inches, closeTo(100.0 / 25.4, 1e-10));
    });

    test('from inches', () {
      final d = Distance.inches(1.0);
      expect(d.mm, closeTo(25.4, 1e-10));
    });

    test('add', () {
      expect((Distance.mm(50) + Distance.mm(50)).mm, closeTo(100.0, 1e-10));
    });

    test('sub', () {
      expect((Distance.mm(100) - Distance.mm(40)).mm, closeTo(60.0, 1e-10));
    });

    test('mul', () {
      expect((Distance.mm(10) * 3).mm, closeTo(30.0, 1e-10));
    });

    test('div', () {
      expect((Distance.mm(60) / 3).mm, closeTo(20.0, 1e-10));
    });

    test('zero', () {
      expect(Distance.mm(0).inches, closeTo(0.0, 1e-10));
    });
  });

  // -------------------------------------------------------------------------
  // Speed
  // -------------------------------------------------------------------------
  group('Speed', () {
    test('basic', () {
      expect(Speed.mmps(100).mmps, closeTo(100.0, 1e-10));
    });

    test('add', () {
      expect((Speed.mmps(50) + Speed.mmps(50)).mmps, closeTo(100.0, 1e-10));
    });

    test('sub', () {
      expect((Speed.mmps(100) - Speed.mmps(40)).mmps, closeTo(60.0, 1e-10));
    });

    test('mul', () {
      expect((Speed.mmps(10) * 2).mmps, closeTo(20.0, 1e-10));
    });

    test('div', () {
      expect((Speed.mmps(20) / 2).mmps, closeTo(10.0, 1e-10));
    });
  });

  // -------------------------------------------------------------------------
  // Vector3
  // -------------------------------------------------------------------------
  group('Vector3', () {
    test('basic', () {
      final v = Vector3(1, 2, 3);
      expect(v.x, closeTo(1.0, 1e-10));
      expect(v.y, closeTo(2.0, 1e-10));
      expect(v.z, closeTo(3.0, 1e-10));
    });

    test('xyz tuple', () {
      final v = Vector3(4, 5, 6);
      expect(v.xyz, equals((4.0, 5.0, 6.0)));
    });

    test('setTo', () {
      final v1 = Vector3(1, 2, 3);
      v1.setTo(Vector3(4, 5, 6));
      expect(v1.x, closeTo(4.0, 1e-10));
      expect(v1.y, closeTo(5.0, 1e-10));
      expect(v1.z, closeTo(6.0, 1e-10));
    });

    test('zero', () {
      final v = Vector3(0, 0, 0);
      expect(v.xyz, equals((0.0, 0.0, 0.0)));
    });
  });

  // -------------------------------------------------------------------------
  // Pose
  // -------------------------------------------------------------------------
  group('Pose', () {
    test('basic position and rotation', () {
      final p = Pose(10, 20, 0, angleZ: Angle.degrees(45));
      expect(p.position.x, closeTo(10.0, 1e-10));
      expect(p.position.y, closeTo(20.0, 1e-10));
      expect(p.position.z, closeTo(0.0, 1e-10));
      expect(p.rotation.angleZ.degrees, closeTo(45.0, 1e-3));
    });

    test('default originId is -1', () {
      final p = Pose(0, 0, 0, angleZ: Angle.radians(0));
      expect(p.originId, equals(-1));
    });

    test('isValid false for negative originId', () {
      final p = Pose(0, 0, 0, angleZ: Angle.radians(0), originId: -1);
      expect(p.isValid, isFalse);
    });

    test('isComparable same originId', () {
      final p1 = Pose(0, 0, 0, angleZ: Angle.radians(0), originId: 1);
      final p2 = Pose(5, 5, 0, angleZ: Angle.radians(0), originId: 1);
      expect(p1.isComparable(p2), isTrue);
    });

    test('not comparable different originId', () {
      final p1 = Pose(0, 0, 0, angleZ: Angle.radians(0), originId: 1);
      final p2 = Pose(0, 0, 0, angleZ: Angle.radians(0), originId: 2);
      expect(p1.isComparable(p2), isFalse);
    });

    test('position xyz', () {
      final p = Pose(1, 2, 3, angleZ: Angle.radians(0));
      expect(p.position.xyz, equals((1.0, 2.0, 3.0)));
    });
  });
}
