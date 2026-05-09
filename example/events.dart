/// Subscribe to robot events and print them to the console.
///
/// Python equivalent: examples/events.py

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

void onRobotStateUpdated(EvtRobotStateUpdated evt) {
  print('Battery level: ${evt.state.batteryVoltage.toStringAsFixed(1)} V');
}

void onRobotMovingChange(EvtRobotMovingChange evt) {
  print(evt.isMoving ? 'Started moving.' : 'Stopped moving.');
}

void onRobotPickedUpChange(EvtRobotPickedUpChange evt) {
  print(evt.isPickedUp ? 'Picked up.' : 'Put down.');
}

void onRobotChargingChange(EvtRobotChargingChange evt) {
  print(evt.isCharging ? 'Started charging.' : 'Stopped charging.');
}

void onRobotAnimatingChange(EvtRobotAnimatingChange evt) {
  print(evt.isAnimating ? 'Started animating.' : 'Stopped animating.');
}

void onCliffDetectedChange(EvtCliffDetectedChange evt) {
  if (evt.cliffDetected) print('Cliff detected.');
}

Future<void> main() async {
  final conn = CozmoConnection();

  conn.dispatcher.addHandler<EvtRobotStateUpdated>(onRobotStateUpdated,
      oneShot: true);
  conn.dispatcher.addHandler<EvtRobotMovingChange>(onRobotMovingChange);
  conn.dispatcher.addHandler<EvtRobotPickedUpChange>(onRobotPickedUpChange);
  conn.dispatcher.addHandler<EvtRobotChargingChange>(onRobotChargingChange);
  conn.dispatcher.addHandler<EvtRobotAnimatingChange>(onRobotAnimatingChange);
  conn.dispatcher.addHandler<EvtCliffDetectedChange>(onCliffDetectedChange);

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected. Listening for events. Press Ctrl-C to quit.');

  await Future<void>.delayed(const Duration(hours: 1));

  conn.disconnect();
  await conn.stop();
}
