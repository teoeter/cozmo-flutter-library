/// Animate three bouncing dots connected by lines on Cozmo's face display.
///
/// Python equivalent: examples/display_lines.py
///
/// This example generates 1-bit bitmap frames in software using a simple
/// Bresenham line-drawing algorithm and streams them to Cozmo at ~30 FPS
/// via [DisplayImageCommand].

import 'dart:async';
import 'dart:math';
import 'package:cozmonaut_link/cozmonaut_link.dart';

const int _width = 128;
const int _height = 32;
const int _numDots = 3;
const int _dotSize = 1;
const int _maxSpeed = 2;
const int _frameRate = 30; // fps

class _Dot {
  int x, y, vx, vy;
  _Dot(this.x, this.y, this.vx, this.vy);
}

/// Draw a line from (x0,y0) to (x1,y1) onto [pixels] (128×32 1-bit bitmap,
/// row-major, bit 0 = leftmost pixel in the byte).
void _drawLine(List<int> pixels, int x0, int y0, int x1, int y1) {
  int dx = (x1 - x0).abs(), dy = (y1 - y0).abs();
  int sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
  int err = dx - dy;
  while (true) {
    if (x0 >= 0 && x0 < _width && y0 >= 0 && y0 < _height) {
      final byteIndex = y0 * (_width ~/ 8) + (x0 ~/ 8);
      final bitIndex = x0 % 8;
      pixels[byteIndex] |= (1 << bitIndex);
    }
    if (x0 == x1 && y0 == y1) break;
    final e2 = 2 * err;
    if (e2 > -dy) {
      err -= dy;
      x0 += sx;
    }
    if (e2 < dx) {
      err += dx;
      y0 += sy;
    }
  }
}

Future<void> main() async {
  final conn = CozmoConnection();
  final rng = Random();

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected.');

  // Raise head to middle position.
  final midAngle = (maxHeadAngle.radians - minHeadAngle.radians) / 2.0;
  conn.send(SetHeadAngleCommand(angle: midAngle));
  await Future<void>.delayed(const Duration(seconds: 1));

  // Create random bouncing dots.
  final dots = List.generate(_numDots, (_) {
    int vx = rng.nextInt(_maxSpeed * 2 + 1) - _maxSpeed;
    int vy = rng.nextInt(_maxSpeed * 2 + 1) - _maxSpeed;
    if (vx == 0) vx = 1;
    if (vy == 0) vy = 1;
    return _Dot(
      rng.nextInt(_width),
      rng.nextInt(_height),
      vx,
      vy,
    );
  });

  final frameDuration = Duration(microseconds: (1000000 / _frameRate).round());
  final stopwatch = Stopwatch()..start();
  const runDuration = Duration(seconds: 10);

  while (stopwatch.elapsed < runDuration) {
    final frameStart = stopwatch.elapsed;

    // Build blank 128×32 1-bit frame (512 bytes).
    final pixels = List<int>.filled(512, 0);

    // Draw lines between every pair of dots.
    for (int i = 0; i < dots.length; i++) {
      for (int j = i + 1; j < dots.length; j++) {
        _drawLine(pixels, dots[i].x, dots[i].y, dots[j].x, dots[j].y);
      }
    }

    conn.send(DisplayImageCommand(pixels));

    // Move dots and bounce off walls.
    for (final dot in dots) {
      dot.x += dot.vx;
      dot.y += dot.vy;
      if (dot.x <= _dotSize) {
        dot.x = _dotSize;
        dot.vx = dot.vx.abs();
      } else if (dot.x >= _width - _dotSize) {
        dot.x = _width - _dotSize;
        dot.vx = -dot.vx.abs();
      }
      if (dot.y <= _dotSize) {
        dot.y = _dotSize;
        dot.vy = dot.vy.abs();
      } else if (dot.y >= _height - _dotSize) {
        dot.y = _height - _dotSize;
        dot.vy = -dot.vy.abs();
      }
    }

    // Sleep for the remainder of the frame budget.
    final elapsed = stopwatch.elapsed - frameStart;
    final remaining = frameDuration - elapsed;
    if (remaining > Duration.zero) {
      await Future<void>.delayed(remaining);
    }
  }

  conn.disconnect();
  await conn.stop();
  print('Done.');
}
