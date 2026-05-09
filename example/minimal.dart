/// Minimal example: connect to Cozmo and keep the connection alive.
///
/// Python equivalent: examples/minimal.py

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

Future<void> main() async {
  final conn = CozmoConnection();

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected. Press Ctrl-C to quit.');

  // Keep running until interrupted.
  await Future<void>.delayed(const Duration(hours: 1));

  conn.disconnect();
  await conn.stop();
}
