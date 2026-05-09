/// Test client that uses CozmoConnection to connect to the mock robot.
///
/// Run AFTER mock_robot.dart:
///   dart run tool/test_client.dart
library;

import 'package:cozmonaut_link/cozmonaut_link.dart';

void main() async {
  print('[TestClient] Connecting to real Cozmo at 172.31.1.1:5551...');

  final conn = CozmoConnection(robotHost: '172.31.1.1');

  try {
    await conn.start();
    print('[TestClient] Socket bound, sending RESET...');

    await conn.connect(timeout: const Duration(seconds: 5));
    print('[TestClient] ✓ Connected! isConnected=${conn.isConnected}');

    // Wait for the init sequence (FirmwareSignature → Enable x2 → BodyInfo →
    // SetOrigin + SyncTime + 500ms delay + EnableAnimationState + 30FPS anim loop)
    print('[TestClient] Waiting for robot init + wakeup sequence...');
    await Future.delayed(const Duration(seconds: 5));
    print('[TestClient] isInitialized=${conn.isInitialized}');

    if (conn.isInitialized) {
      // Let the animation loop run for a few seconds so the robot wakes up
      print('[TestClient] Animation loop running — robot should be waking up...');
      await Future.delayed(const Duration(seconds: 3));

      // Try a drive command
      print('[TestClient] Sending DriveWheels (50mm/s forward for 1s)...');
      conn.send(DriveWheelsCommand(lwheelSpeedMmps: 50, rwheelSpeedMmps: 50));
      await Future.delayed(const Duration(seconds: 1));
      conn.send(StopAllMotorsCommand());
      print('[TestClient] Stopped motors.');
    } else {
      print('[TestClient] Robot not initialized — init sequence may have failed.');
    }

    conn.disconnect();
    print('[TestClient] Disconnected cleanly.');
  } catch (e) {
    print('[TestClient] ✗ Error: $e');
  } finally {
    await conn.stop();
    print('[TestClient] Done.');
  }
}
