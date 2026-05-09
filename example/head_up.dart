/// Connect to Cozmo and send SetHeadAngle (head up, ~0.785 rad) 5 times.

import 'dart:async';
import 'dart:math' as math;
import 'package:cozmonaut_link/cozmonaut_link.dart';

Future<void> main() async {
  final conn = CozmoConnection();

  conn.dispatcher.addHandler<EvtRobotReady>((_) async {
    print('Robot ready — sending head-up 5x');
    for (var i = 0; i < 5; i++) {
      print('  sending head-up #${i + 1}');
      conn.send(SetHeadAngleCommand(
        angle: math.pi / 4, // ~45 degrees up
        maxSpeed: 2.0,
        accel: 5.0,
      ));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    print('Done. Disconnecting in 2s...');
    await Future<void>.delayed(const Duration(seconds: 2));
    conn.disconnect();
    await conn.stop();
  });

  print('Starting connection...');
  await conn.start();
  print('Connecting to Cozmo at 172.31.1.1:5551...');
  await conn.connect();
  print('Handshake complete — waiting for robot ready...');

  // Wait up to 15s for EvtRobotReady
  await Future<void>.delayed(const Duration(seconds: 15));
  print('Timed out waiting for robot ready.');
  conn.disconnect();
  await conn.stop();
}
