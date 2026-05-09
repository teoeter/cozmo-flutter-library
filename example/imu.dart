/// Print IMU data (pitch / roll orientation) from RobotState events.
///
/// Python equivalent: examples/imu.py

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

void onRobotState(EvtRobotStateUpdated evt) {
  final s = evt.state;

  // q3 is the sin(yaw/2); derive a rough roll from the quaternion.
  // The robot reports roll as the Z-axis quaternion component.
  final poseAngleRad = 2.0 * s.q3;   // approximate yaw/roll angle
  final posePitchRad = 2.0 * s.q1;   // approximate pitch angle

  String state;
  if (poseAngleRad < -0.4) {
    state = 'LS';
  } else if (poseAngleRad > 0.4) {
    state = 'RS';
  } else if (posePitchRad < -1.0) {
    state = 'F';
  } else if (posePitchRad > 1.0) {
    state = 'B';
  } else {
    state = '-';
  }

  print('${poseAngleRad.toStringAsFixed(2)}\t'
      '${posePitchRad.toStringAsFixed(3)}\t$state');
}

Future<void> main() async {
  final conn = CozmoConnection();
  conn.dispatcher.addHandler<EvtRobotStateUpdated>(onRobotState);

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected. Printing IMU data. Press Ctrl-C to quit.');

  await Future<void>.delayed(const Duration(hours: 1));

  conn.disconnect();
  await conn.stop();
}
