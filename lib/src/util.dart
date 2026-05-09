/// Utility classes: Angle, Distance, Speed, Vector3, Pose.
library;

import 'dart:math' as math;

// ---------------------------------------------------------------------------
// Angle
// ---------------------------------------------------------------------------

class Angle {
  final double _radians;

  const Angle.radians(this._radians);

  Angle.degrees(double degrees) : _radians = degrees * math.pi / 180.0;

  double get radians => _radians;
  double get degrees => _radians / math.pi * 180.0;

  Angle get absValue => Angle.radians(_radians.abs());

  Angle operator +(Angle other) => Angle.radians(_radians + other._radians);
  Angle operator -(Angle other) => Angle.radians(_radians - other._radians);
  Angle operator *(double factor) => Angle.radians(_radians * factor);
  Angle operator /(double divisor) => Angle.radians(_radians / divisor);

  bool operator <(Angle other) => _radians < other._radians;
  bool operator >(Angle other) => _radians > other._radians;
  bool operator <=(Angle other) => _radians <= other._radians;
  bool operator >=(Angle other) => _radians >= other._radians;

  @override
  bool operator ==(Object other) =>
      other is Angle && _radians == other._radians;

  @override
  int get hashCode => _radians.hashCode;

  @override
  String toString() =>
      '<Angle ${_radians.toStringAsFixed(4)} rad (${degrees.toStringAsFixed(2)} deg)>';
}

// ---------------------------------------------------------------------------
// Distance
// ---------------------------------------------------------------------------

class Distance {
  final double _mm;

  const Distance.mm(this._mm);

  Distance.inches(double inches) : _mm = inches * 25.4;

  double get mm => _mm;
  double get inches => _mm / 25.4;

  Distance operator +(Distance other) => Distance.mm(_mm + other._mm);
  Distance operator -(Distance other) => Distance.mm(_mm - other._mm);
  Distance operator *(double factor) => Distance.mm(_mm * factor);
  Distance operator /(double divisor) => Distance.mm(_mm / divisor);

  @override
  String toString() =>
      '<Distance ${_mm.toStringAsFixed(2)} mm (${inches.toStringAsFixed(4)} in)>';
}

// ---------------------------------------------------------------------------
// Speed
// ---------------------------------------------------------------------------

class Speed {
  final double _mmps;

  const Speed.mmps(this._mmps);

  double get mmps => _mmps;

  Speed operator +(Speed other) => Speed.mmps(_mmps + other._mmps);
  Speed operator -(Speed other) => Speed.mmps(_mmps - other._mmps);
  Speed operator *(double factor) => Speed.mmps(_mmps * factor);
  Speed operator /(double divisor) => Speed.mmps(_mmps / divisor);

  @override
  String toString() => '<Speed ${_mmps.toStringAsFixed(2)} mmps>';
}

// ---------------------------------------------------------------------------
// Vector3
// ---------------------------------------------------------------------------

class Vector3 {
  double _x, _y, _z;

  Vector3(this._x, this._y, this._z);

  double get x => _x;
  double get y => _y;
  double get z => _z;

  (double, double, double) get xyz => (_x, _y, _z);

  void setTo(Vector3 other) {
    _x = other._x;
    _y = other._y;
    _z = other._z;
  }

  Vector3 operator +(Vector3 other) => Vector3(_x + other._x, _y + other._y, _z + other._z);
  Vector3 operator -(Vector3 other) => Vector3(_x - other._x, _y - other._y, _z - other._z);

  @override
  String toString() =>
      '<Vector3 x: ${_x.toStringAsFixed(2)} y: ${_y.toStringAsFixed(2)} z: ${_z.toStringAsFixed(2)}>';
}

// ---------------------------------------------------------------------------
// Quaternion
// ---------------------------------------------------------------------------

class Quaternion {
  final double q0, q1, q2, q3;

  const Quaternion(this.q0, this.q1, this.q2, this.q3);

  /// Create from a Z-axis rotation angle.
  factory Quaternion.fromAngleZ(Angle angle) {
    final half = angle.radians / 2.0;
    return Quaternion(math.cos(half), 0.0, 0.0, math.sin(half));
  }

  /// Return the Z-axis angle from the quaternion.
  Angle get angleZ => Angle.radians(2.0 * math.atan2(q3, q0));

  Quaternion operator +(Quaternion other) =>
      Quaternion(q0 + other.q0, q1 + other.q1, q2 + other.q2, q3 + other.q3);

  @override
  String toString() => '<Quaternion q0=$q0 q1=$q1 q2=$q2 q3=$q3>';
}

// ---------------------------------------------------------------------------
// Pose
// ---------------------------------------------------------------------------

class Pose {
  final Vector3 position;
  final Quaternion rotation;
  int originId;
  bool isAccurate;

  Pose(
    double x,
    double y,
    double z, {
    double? q0,
    double? q1,
    double? q2,
    double? q3,
    Angle? angleZ,
    this.originId = -1,
    this.isAccurate = true,
  })  : position = Vector3(x, y, z),
        rotation = _buildRotation(q0, q1, q2, q3, angleZ);

  static Quaternion _buildRotation(
      double? q0, double? q1, double? q2, double? q3, Angle? angleZ) {
    if (angleZ != null) {
      return Quaternion.fromAngleZ(angleZ);
    }
    return Quaternion(q0 ?? 1.0, q1 ?? 0.0, q2 ?? 0.0, q3 ?? 0.0);
  }

  bool get isValid => originId >= 0;

  bool isComparable(Pose other) =>
      originId >= 0 && originId == other.originId;

  void invalidate() => originId = -1;

  @override
  String toString() =>
      '<Pose $position $rotation origin_id=$originId>';
}
