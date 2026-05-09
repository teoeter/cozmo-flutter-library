/// Cycle through backpack LED colors (red → green → blue → white → off).
///
/// Python equivalent: examples/backpack_lights.py

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

Future<void> main() async {
  final conn = CozmoConnection();

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected.');

  final lights = [redLight, greenLight, blueLight, whiteLight, offLight];

  for (final light in lights) {
    _setAllBackpackLights(conn, light);
    await Future<void>.delayed(const Duration(seconds: 2));
  }

  conn.disconnect();
  await conn.stop();
  print('Done.');
}

/// Send the same [light] state to all five backpack LEDs.
void _setAllBackpackLights(CozmoConnection conn, LightState light) {
  final pkt = LightStateCenterCommand(
    onColor: light.onColor,
    offColor: light.offColor,
    onFrames: light.onFrames,
    offFrames: light.offFrames,
    transitionOnFrames: light.transitionOnFrames,
    transitionOffFrames: light.transitionOffFrames,
    offset: light.offset,
  );
  conn.send(pkt);
}
