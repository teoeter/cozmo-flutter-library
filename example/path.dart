/// Drive Cozmo along a square path using path segments.
///
/// Python equivalent: examples/path.py

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

const double _speed = 100.0;
const double _accel = 20.0;
const double _decel = 20.0;

Future<void> main() async {
  final conn = CozmoConnection();
  final done = Completer<void>();

  // Listen for path completion.
  conn.dispatcher.addHandler<EvtRobotStateUpdated>((evt) {
    // PathFollowingEvent is dispatched separately via the packet handler below.
  });

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected. Sending square path...');

  // Four sides of a 150 mm × 150 mm square.
  conn.send(AppendPathSegLineCommand(
      fromX: 0, fromY: 0, toX: 150, toY: 0,
      speedMmps: _speed, accelMmps2: _accel, decelMmps2: _decel));
  conn.send(AppendPathSegLineCommand(
      fromX: 150, fromY: 0, toX: 150, toY: 150,
      speedMmps: _speed, accelMmps2: _accel, decelMmps2: _decel));
  conn.send(AppendPathSegLineCommand(
      fromX: 150, fromY: 150, toX: 0, toY: 150,
      speedMmps: _speed, accelMmps2: _accel, decelMmps2: _decel));
  conn.send(AppendPathSegLineCommand(
      fromX: 0, fromY: 150, toX: 0, toY: 0,
      speedMmps: _speed, accelMmps2: _accel, decelMmps2: _decel));

  // Return to heading 0° at origin.
  conn.send(AppendPathSegPointTurnCommand(
      x: 0, y: 0,
      angleRad: Angle.degrees(0).radians,
      angleToleranceRad: 0.01,
      speedMmps: _speed, accelMmps2: _accel, decelMmps2: _decel));

  // Execute the path.
  conn.send(ExecutePathCommand(eventId: 1));

  // Wait up to 30 s for path to complete.
  await done.future.timeout(const Duration(seconds: 30), onTimeout: () {});

  conn.disconnect();
  await conn.stop();
  print('Done.');
}
