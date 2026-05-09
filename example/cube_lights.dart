/// Find a Cozmo light-cube and cycle its LED colors.
///
/// Python equivalent: examples/cube_lights.py

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

// ObjectType value for Block_LIGHTCUBE1 (from pycozmo protocol_declaration).
const int _blockLightCube1 = 1;

Future<void> main() async {
  final conn = CozmoConnection();
  final cubeFound = Completer<ObjectAvailableEvent>();

  // Listen for cube discovery.
  conn.dispatcher.addHandler<EvtObjectAvailable>((evt) {
    if (evt.objectType == _blockLightCube1 && !cubeFound.isCompleted) {
      cubeFound.complete(evt.event);
    }
  });

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected. Waiting for cube...');

  final cubeEvt = await cubeFound.future
      .timeout(const Duration(seconds: 30));
  print('Cube with S/N 0x${cubeEvt.factoryId.toRadixString(16).padLeft(8, '0')} available.');

  // Connect to cube.
  conn.send(ObjectConnectCommand(factoryId: cubeEvt.factoryId, connect: true));
  final connState = await _waitForEvent<EvtObjectConnected>(conn)
      .timeout(const Duration(seconds: 5));
  final cubeId = connState.objectId;
  print('Cube connected - ID $cubeId.');

  final lights = [redLight, greenLight, blueLight, offLight];
  for (final light in lights) {
    final ls = LightStateData.fromLightState(light);
    conn.send(CubeIdCommand(objectId: cubeId));
    conn.send(CubeLightsCommand([ls, ls, ls, ls]));
    await Future<void>.delayed(const Duration(seconds: 2));
  }

  conn.disconnect();
  await conn.stop();
  print('Done.');
}

Future<T> _waitForEvent<T extends CozmoEvent>(CozmoConnection conn) {
  final c = Completer<T>();
  conn.dispatcher.addHandler<T>((e) {
    if (!c.isCompleted) c.complete(e);
  }, oneShot: true);
  return c.future;
}
