/// Find Cozmo's charger and cycle its LED colors.
///
/// Python equivalent: examples/charger_lights.py

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

// ObjectType value for Charger_Basic (from pycozmo protocol_declaration).
const int _chargerBasic = 13;

Future<void> main() async {
  final conn = CozmoConnection();
  final chargerFound = Completer<ObjectAvailableEvent>();

  // Listen for charger discovery.
  conn.dispatcher.addHandler<EvtObjectAvailable>((evt) {
    if (evt.objectType == _chargerBasic && !chargerFound.isCompleted) {
      chargerFound.complete(evt.event);
    }
  });

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected. Waiting for charger...');

  final chargerEvt = await chargerFound.future
      .timeout(const Duration(seconds: 30));
  print('Charger with S/N 0x${chargerEvt.factoryId.toRadixString(16).padLeft(8, '0')} available.');

  // Connect to charger.
  conn.send(ObjectConnectCommand(factoryId: chargerEvt.factoryId, connect: true));
  final connState = await _waitForEvent<EvtObjectConnected>(conn)
      .timeout(const Duration(seconds: 5));
  final chargerId = connState.objectId;
  print('Charger connected - ID $chargerId.');

  final lights = [redLight, greenLight, blueLight, offLight];
  for (final light in lights) {
    final ls = LightStateData.fromLightState(light);
    conn.send(CubeIdCommand(objectId: chargerId));
    // Fourth slot stays off.
    conn.send(CubeLightsCommand([ls, ls, ls, LightStateData.fromLightState(offLight)]));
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
