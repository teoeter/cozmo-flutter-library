/// Play a built-in animation on Cozmo and wait for it to complete.
///
/// Python equivalent: examples/anim.py
///
/// Cozmo animations are identified by a numeric ID.  The ID below
/// (anim_id=1) corresponds to a wakeup animation on most firmware versions.
/// Consult the pycozmo animation tables for the full list.

import 'dart:async';
import 'package:cozmonaut_link/cozmonaut_link.dart';

Future<void> main() async {
  final conn = CozmoConnection();

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected.');

  await Future<void>.delayed(const Duration(seconds: 2));

  // Play animation ID 1 (anim_launch_wakeup_01 equivalent).
  print('Playing animation...');
  conn.send(StartAnimationCommand(animId: 1));

  // Wait for animation completion event.
  final done = Completer<void>();
  conn.dispatcher.addHandler<EvtAnimationCompleted>((_) {
    if (!done.isCompleted) done.complete();
  }, oneShot: true);

  await done.future.timeout(const Duration(seconds: 15), onTimeout: () {
    print('Animation timed out.');
  });

  print('Animation complete.');

  conn.disconnect();
  await conn.stop();
  print('Done.');
}
