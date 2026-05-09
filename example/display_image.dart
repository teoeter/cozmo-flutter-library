/// Load a 128×32 1-bit image and display it on Cozmo's face.
///
/// Python equivalent: examples/display_image.py
///
/// The image must be provided as 512 bytes of raw 1-bit pixel data
/// (128 × 32 / 8, row-major, LSB-first).  Conversion from PNG/BMP is left
/// to the application layer — use any image library available on your
/// platform.

import 'dart:async';
import 'dart:io';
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

  // Load a raw 512-byte 128×32 1-bit image.
  final imageFile = File('face.bin');
  if (!imageFile.existsSync()) {
    print('face.bin not found — using blank image.');
    // Send an all-black 128×32 image.
    conn.send(DisplayImageCommand(List<int>.filled(512, 0)));
  } else {
    final pixels = imageFile.readAsBytesSync().toList();
    conn.send(DisplayImageCommand(pixels));
    print('Image displayed.');
  }

  await Future<void>.delayed(const Duration(seconds: 5));

  conn.disconnect();
  await conn.stop();
  print('Done.');
}
