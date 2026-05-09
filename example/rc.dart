/// Remote-control Cozmo with keyboard input.
///
/// Python equivalent: examples/rc.py (Linux/evdev version).
///
/// This Dart version reads arrow keys and WASD from stdin (raw terminal mode).
/// Press Q or Ctrl-C to quit.
///
/// Controls:
///   W / ↑   — drive forward
///   S / ↓   — drive backward
///   A / ←   — turn left
///   D / →   — turn right
///   U       — lift up
///   J       — lift down
///   I       — head up
///   K       — head down
///   Q       — quit

import 'dart:async';
import 'dart:io';
import 'package:cozmonaut_link/cozmonaut_link.dart';

const double _maxSpeed = 200.0; // mm/s
const double _turnSpeed = 150.0; // mm/s differential
const double _liftSpeed = 0.5; // ratio/s
const double _headSpeed = 0.5; // rad/s

Future<void> main() async {
  final conn = CozmoConnection();

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected. Use WASD/arrows to drive, U/J for lift, I/K for head, Q to quit.');

  // Raise head slightly.
  final startAngle = minHeadAngle.radians +
      (maxHeadAngle.radians - minHeadAngle.radians) * 0.1;
  conn.send(SetHeadAngleCommand(angle: startAngle));
  await Future<void>.delayed(const Duration(milliseconds: 500));

  // Switch stdin to raw mode so we get keystrokes immediately.
  stdin.echoMode = false;
  stdin.lineMode = false;

  final done = Completer<void>();

  stdin.listen((bytes) {
    if (bytes.isEmpty) return;
    final key = bytes[0];
    final isEscape = key == 27 && bytes.length >= 3 &&
        bytes[1] == 91; // ESC [

    if (!done.isCompleted) {
      // Arrow keys: ESC [ A/B/C/D
      if (isEscape) {
        switch (bytes[2]) {
          case 65: // up
            conn.send(DriveWheelsCommand(
                lwheelSpeedMmps:_maxSpeed, rwheelSpeedMmps:_maxSpeed));
          case 66: // down
            conn.send(DriveWheelsCommand(
                lwheelSpeedMmps:-_maxSpeed, rwheelSpeedMmps:-_maxSpeed));
          case 67: // right
            conn.send(DriveWheelsCommand(
                lwheelSpeedMmps:_turnSpeed, rwheelSpeedMmps:-_turnSpeed));
          case 68: // left
            conn.send(DriveWheelsCommand(
                lwheelSpeedMmps:-_turnSpeed, rwheelSpeedMmps:_turnSpeed));
        }
      } else {
        switch (key) {
          case 119 || 87: // w/W
            conn.send(DriveWheelsCommand(
                lwheelSpeedMmps:_maxSpeed, rwheelSpeedMmps:_maxSpeed));
          case 115 || 83: // s/S
            conn.send(DriveWheelsCommand(
                lwheelSpeedMmps:-_maxSpeed, rwheelSpeedMmps:-_maxSpeed));
          case 97 || 65: // a/A
            conn.send(DriveWheelsCommand(
                lwheelSpeedMmps:-_turnSpeed, rwheelSpeedMmps:_turnSpeed));
          case 100 || 68: // d/D
            conn.send(DriveWheelsCommand(
                lwheelSpeedMmps:_turnSpeed, rwheelSpeedMmps:-_turnSpeed));
          case 32: // space — stop
            conn.send(StopAllMotorsCommand());
          case 117 || 85: // u/U — lift up
            conn.send(MoveLiftCommand(speed: _liftSpeed));
          case 106 || 74: // j/J — lift down
            conn.send(MoveLiftCommand(speed: -_liftSpeed));
          case 105 || 73: // i/I — head up
            conn.send(MoveHeadCommand(speed: _headSpeed));
          case 107 || 75: // k/K — head down
            conn.send(MoveHeadCommand(speed: -_headSpeed));
          case 113 || 81 || 3: // q/Q/Ctrl-C
            done.complete();
        }
      }
    }
  });

  await done.future;

  conn.send(StopAllMotorsCommand());
  await Future<void>.delayed(const Duration(milliseconds: 200));

  stdin.echoMode = true;
  stdin.lineMode = true;

  conn.disconnect();
  await conn.stop();
  print('\nDone.');
}
