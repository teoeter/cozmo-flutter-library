/// Drive head and lift to their extreme positions.
///
/// Python equivalent: examples/extremes.py

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

Future<void> main() async {
  final conn = CozmoConnection();

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected.');

  // Head up.
  conn.send(SetHeadAngleCommand(angle: maxHeadAngle.radians));
  await Future<void>.delayed(const Duration(seconds: 1));

  // Head down.
  conn.send(SetHeadAngleCommand(angle: minHeadAngle.radians));
  await Future<void>.delayed(const Duration(seconds: 1));

  // Lift up.
  conn.send(SetLiftHeightCommand(height: maxLiftHeight.mm));
  await Future<void>.delayed(const Duration(seconds: 1));

  // Lift down.
  conn.send(SetLiftHeightCommand(height: minLiftHeight.mm));
  await Future<void>.delayed(const Duration(seconds: 1));

  conn.disconnect();
  await conn.stop();
  print('Done.');
}
