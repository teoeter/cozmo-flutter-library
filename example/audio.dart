/// Play a WAV audio clip on Cozmo.
///
/// Python equivalent: examples/audio.py
///
/// Note: Cozmo expects 22 kHz, 16-bit, mono PCM data.
/// Load the WAV, extract raw PCM samples, and send them via [OutputAudioCommand].

import 'dart:async';
import 'dart:io';
import 'package:cozmonaut_link/cozmonaut_link.dart';

Future<void> main() async {
  final conn = CozmoConnection();

  await conn.start();
  print('Connecting to Cozmo...');
  await conn.connect();
  print('Connected.');

  // Set volume to ~75%.
  conn.send(SetRobotVolumeCommand(level: 50000));

  // Load raw 16-bit PCM from a WAV file (skip 44-byte header).
  final wav = File('hello.wav');
  if (!wav.existsSync()) {
    print('hello.wav not found — skipping audio playback.');
  } else {
    final bytes = wav.readAsBytesSync();
    // Strip the standard 44-byte WAV header.
    const wavHeaderSize = 44;
    final pcm = bytes.sublist(wavHeaderSize);

    // Wait for audio completion event.
    final done = Completer<void>();
    conn.dispatcher.addHandler<EvtAudioCompleted>((_) {
      if (!done.isCompleted) done.complete();
    }, oneShot: true);

    conn.send(OutputAudioCommand(pcm.toList()));

    await done.future.timeout(const Duration(seconds: 10), onTimeout: () {});
    print('Audio complete.');
  }

  conn.disconnect();
  await conn.stop();
  print('Done.');
}
