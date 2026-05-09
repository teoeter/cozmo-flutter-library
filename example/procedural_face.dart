/// Render a procedural face and display it on Cozmo's face screen.
///
/// Python equivalent: examples/procedural_face.py
///
/// The Python original uses PIL + numpy to render a 128×64 face image and
/// subsample it to 128×32 for the display.  In Dart/Flutter the rendering
/// step is handled by the application layer (e.g. using Flutter's Canvas API
/// or the `image` package).
///
/// This example shows how to send a pre-rendered 128×32 1-bit bitmap to
/// Cozmo's face display via [DisplayImageCommand].  Replace [_renderFace]
/// with your own rendering logic.

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

Future<void> main() async {
  final conn = CozmoConnection();

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected.');

  // Raise head to middle position.
  final midAngle = (maxHeadAngle.radians - minHeadAngle.radians) / 2.0;
  conn.send(SetHeadAngleCommand(angle: midAngle));
  await Future<void>.delayed(const Duration(seconds: 1));

  // Render the default procedural face and display it for 5 seconds.
  final pixels = _renderFace();
  conn.send(DisplayImageCommand(pixels));
  print('Face displayed.');

  await Future<void>.delayed(const Duration(seconds: 5));

  conn.disconnect();
  await conn.stop();
  print('Done.');
}

/// Returns a 512-byte 128×32 1-bit bitmap representing a neutral face.
///
/// Replace this stub with a real procedural face renderer in your application.
/// Row-major, LSB-first bit order: pixel (x,y) is bit (x%8) of byte (y*16 + x÷8).
List<int> _renderFace() {
  final pixels = List<int>.filled(512, 0);

  // Draw two simple "eye" rectangles as a placeholder.
  _fillRect(pixels, 30, 10, 20, 10); // left eye
  _fillRect(pixels, 78, 10, 20, 10); // right eye

  // Draw a simple "smile" arc approximation (horizontal line).
  _fillRect(pixels, 40, 24, 48, 2);

  return pixels;
}

void _fillRect(List<int> pixels, int x, int y, int w, int h) {
  for (int row = y; row < y + h; row++) {
    for (int col = x; col < x + w; col++) {
      if (col < 128 && row < 32) {
        pixels[row * 16 + col ~/ 8] |= (1 << (col % 8));
      }
    }
  }
}
