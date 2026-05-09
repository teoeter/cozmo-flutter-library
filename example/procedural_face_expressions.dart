/// Cycle through procedural face expressions on Cozmo's display.
///
/// Python equivalent: examples/procedural_face_expressions.py
///
/// The Python original interpolates between named expression objects rendered
/// via PIL.  In Dart/Flutter the rendering step belongs to the application
/// layer (e.g. Flutter's Canvas API or the `image` package).
///
/// This example demonstrates the display pipeline: generate bitmap frames at
/// [frameRate] FPS and stream them via [DisplayImageCommand].  Replace
/// [_renderExpression] with your own expression renderer.

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

const int frameRate = 30;

/// Symbolic expression names mirroring pycozmo.expressions.
const List<String> expressions = [
  'Anger',
  'Sadness',
  'Happiness',
  'Surprise',
  'Disgust',
  'Fear',
  'Pleading',
  'Vulnerability',
  'Despair',
  'Guilt',
  'Disappointment',
  'Embarrassment',
  'Horror',
  'Skepticism',
  'Annoyance',
  'Fury',
  'Suspicion',
  'Rejection',
  'Boredom',
  'Tiredness',
  'Asleep',
  'Confusion',
  'Amazement',
  'Excitement',
];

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

  final frameDuration =
      Duration(microseconds: (1000000 / frameRate).round());
  // Frames for transition (1/3 of a second) + 1 s hold.
  const transitionFrames = frameRate ~/ 3;
  const holdFrames = frameRate;

  for (final expression in expressions) {
    print(expression);

    // Transition from neutral → expression.
    for (int f = 0; f < transitionFrames; f++) {
      final t = f / transitionFrames;
      final pixels = _renderExpression(expression, t);
      conn.send(DisplayImageCommand(pixels));
      await Future<void>.delayed(frameDuration);
    }

    // Hold on expression.
    for (int f = 0; f < holdFrames; f++) {
      final pixels = _renderExpression(expression, 1.0);
      conn.send(DisplayImageCommand(pixels));
      await Future<void>.delayed(frameDuration);
    }

    // Transition back to neutral.
    for (int f = 0; f < transitionFrames; f++) {
      final t = 1.0 - f / transitionFrames;
      final pixels = _renderExpression(expression, t);
      conn.send(DisplayImageCommand(pixels));
      await Future<void>.delayed(frameDuration);
    }

    // Hold on neutral for 1 s.
    for (int f = 0; f < holdFrames; f++) {
      conn.send(DisplayImageCommand(_renderNeutral()));
      await Future<void>.delayed(frameDuration);
    }
  }

  conn.disconnect();
  await conn.stop();
  print('Done.');
}

/// Renders a 128×32 1-bit bitmap for [expression] at blend factor [t] (0→1).
///
/// Replace this stub with a real expression renderer in your application.
List<int> _renderExpression(String expression, double t) {
  final pixels = List<int>.filled(512, 0);

  // Placeholder: draw eye height as a proxy for expression intensity.
  final eyeH = (2 + t * 8).round().clamp(1, 10);
  final eyeY = 10 - (eyeH ~/ 2);
  _fillRect(pixels, 30, eyeY, 20, eyeH); // left eye
  _fillRect(pixels, 78, eyeY, 20, eyeH); // right eye

  // Mouth curve direction varies by expression group.
  final smile = expression == 'Happiness' ||
      expression == 'Excitement' ||
      expression == 'Amazement';
  final mouthY = smile ? 24 : 22;
  _fillRect(pixels, 40, mouthY, 48, 2);

  return pixels;
}

List<int> _renderNeutral() {
  final pixels = List<int>.filled(512, 0);
  _fillRect(pixels, 30, 10, 20, 6);
  _fillRect(pixels, 78, 10, 20, 6);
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
