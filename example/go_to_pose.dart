/// Drive Cozmo to a target pose relative to its current position.
///
/// Python equivalent: examples/go_to_pose.py

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

Future<void> main() async {
  final conn = CozmoConnection();

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected.');

  // Drive to (200 mm, 100 mm) relative to robot, facing 0°.
  conn.send(GoToPoseCommand(x: 200.0, y: 100.0, rad: 0.0));

  // Wait long enough for the move to complete.
  await Future<void>.delayed(const Duration(seconds: 10));

  conn.disconnect();
  await conn.stop();
  print('Done.');
}
