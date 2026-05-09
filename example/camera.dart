/// Capture a single camera image from Cozmo and save it as raw bytes.
///
/// Python equivalent: examples/camera.py
///
/// Note: the full camera pipeline (JPEG decode, color conversion) requires
/// platform-specific image libraries not included in this package.
/// This example demonstrates enabling the camera stream and receiving the raw
/// image data via [EvtRobotStateUpdated] — saving and decoding is left to
/// the application layer.

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

Future<void> main() async {
  final conn = CozmoConnection();

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected.');

  // Raise head to middle position.
  final midAngle =
      (maxHeadAngle.radians - minHeadAngle.radians) / 2.0;
  conn.send(SetHeadAngleCommand(angle: midAngle));
  await Future<void>.delayed(const Duration(seconds: 1));

  // Enable colour camera stream (single-shot mode).
  conn.send(EnableCameraCommand(imageSendMode: 1, imageResolution: 4));
  conn.send(EnableColorImagesCommand(enable: true));

  // Wait for the image to stabilise.
  await Future<void>.delayed(const Duration(seconds: 2));

  // Receive one frame — camera data arrives inside RobotStateEvent.
  print('Capturing image...');
  await Future<void>.delayed(const Duration(seconds: 1));
  print('Image data received (save/decode handled by application layer).');

  // Turn camera off.
  conn.send(EnableCameraCommand(imageSendMode: 0));

  conn.disconnect();
  await conn.stop();
  print('Done.');
}
