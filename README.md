# cozmonaut_link

A Flutter/Dart library for controlling the [Anki Cozmo](https://www.digitaldreamlabs.com/pages/cozmo) robot directly over Wi-Fi — no Python or Cozmo SDK required.

This is a faithful Dart port of [pycozmo](https://github.com/zayfod/pycozmo), implementing the full Cozmo binary protocol from scratch: UDP framing, Selective-Repeat ARQ, packet encoding/decoding, and an async event dispatcher.

Works on **Android**, **iOS**, **macOS**, **Linux**, and **Windows** — anywhere Flutter runs and UDP sockets are available.

---

## Features

- **Direct UDP connection** to Cozmo at `172.31.1.1:5551` (connect via the Cozmo Wi-Fi hotspot)
- **Selective-Repeat ARQ** sliding-window transport with 16-bit sequence space
- **Full packet codec** — binary little-endian encoding for all commands and events
- **Typed event dispatcher** — subscribe to specific event types with zero boilerplate
- **Drive** wheels, turn in place, follow multi-segment paths, go to pose
- **Move** head and lift to absolute angles/heights or drive them at speed
- **Backpack LEDs** — set all five LEDs independently with animated light states
- **Light cubes & charger** — discover, connect to, and control LED lights on accessories
- **Face display** — stream 128×32 1-bit bitmaps to Cozmo's OLED screen
- **Camera** — enable the colour camera stream and receive image chunks
- **Audio** — play 22 kHz 16-bit mono PCM audio on Cozmo's speaker
- **Animations** — trigger built-in animation IDs and receive completion events
- **IMU / robot state** — receive pose, wheel speeds, head angle, lift height, accelerometer, gyro, battery voltage, and cliff sensors at 30 Hz
- **Pure Dart** — no native plugins, no platform channels, runs on all targets

---

## Getting started

### Requirements

| Requirement | Version |
|---|---|
| Dart SDK | ≥ 3.11.4 |
| Flutter | ≥ 1.17.0 |
| Cozmo firmware | 2381+ (tested) |

### Network setup

1. Power on Cozmo and place it in the charger, or wake it by tapping.
2. On your device, join the **Cozmo_XXXXXX** Wi-Fi network broadcast by the robot (password printed on the underside).
3. Cozmo is always reachable at `172.31.1.1:5551`.

### iOS setup (required)

iOS 14+ requires two `Info.plist` keys before UDP on a local network will work. Add them to your app's `ios/Runner/Info.plist`:

```xml
<key>NSLocalNetworkUsageDescription</key>
<string>Cozmonaut needs local network access to communicate with your Cozmo robot over Wi-Fi.</string>
<key>NSBonjourServices</key>
<array>
    <string>_cozmo._udp</string>
</array>
```

Without these keys, iOS silently drops all UDP packets to the robot. The permission prompt appears the first time the app tries to connect.

**Wi-Fi attention prompt:** Because the Cozmo hotspot has no internet access, iOS will ask *"Use Without Internet?"* — the user must confirm this. There is no way to suppress it in code.

**Background note:** iOS suspends apps in the background and closes their UDP socket. The connection must be re-established when the app returns to the foreground.

A complete iOS example app with these keys already configured is in [`example_ios/`](example_ios/).

### Add the dependency

```yaml
dependencies:
  cozmonaut_link:
    path: ../cozmonaut_link   # adjust to your local path
```

Then run:

```sh
flutter pub get
```

---

## Usage

### Connect and disconnect

```dart
import 'package:cozmonaut_link/cozmonaut_link.dart';

final conn = CozmoConnection();

await conn.start();   // bind UDP socket
await conn.connect(); // handshake with robot
print('Connected!');

// ... send commands, subscribe to events ...

conn.disconnect();
await conn.stop();    // release socket
```

### Drive the wheels

```dart
// Drive forward at 150 mm/s.
conn.send(DriveWheelsCommand(lwheelSpeedMmps: 150, rwheelSpeedMmps: 150));

await Future<void>.delayed(const Duration(seconds: 2));

conn.send(StopAllMotorsCommand());
```

### Move head and lift

```dart
// Head all the way up, then down.
conn.send(SetHeadAngleCommand(angle: maxHeadAngle.radians));
await Future<void>.delayed(const Duration(seconds: 1));

conn.send(SetHeadAngleCommand(angle: minHeadAngle.radians));
await Future<void>.delayed(const Duration(seconds: 1));

// Lift to 50 % of its range.
final midLift = LiftPosition.fromRatio(0.5);
conn.send(SetLiftHeightCommand(height: midLift.heightMm));
```

### Backpack LEDs

```dart
// Turn all backpack LEDs red.
conn.send(LightStateCenterCommand(
  onColor: redLight.onColor,
  offColor: redLight.offColor,
  onFrames: redLight.onFrames,
  offFrames: redLight.offFrames,
  transitionOnFrames: redLight.transitionOnFrames,
  transitionOffFrames: redLight.transitionOffFrames,
  offset: redLight.offset,
));
```

Predefined `LightState` values: `redLight`, `greenLight`, `blueLight`, `whiteLight`, `offLight`.

### Subscribe to robot state events

```dart
conn.dispatcher.addHandler<EvtRobotStateUpdated>((evt) {
  final s = evt.state;
  print('Battery: ${s.batteryVoltage.toStringAsFixed(2)} V  '
        'Head: ${s.headAngleRad.toStringAsFixed(3)} rad');
});
```

### Wait for a one-shot event

```dart
Future<T> waitFor<T extends CozmoEvent>(CozmoConnection conn) {
  final c = Completer<T>();
  conn.dispatcher.addHandler<T>((e) {
    if (!c.isCompleted) c.complete(e);
  }, oneShot: true);
  return c.future;
}

// Example: wait for animation to finish.
conn.send(StartAnimationCommand(animId: 1));
await waitFor<EvtAnimationCompleted>(conn)
    .timeout(const Duration(seconds: 15));
```

### Light cube

```dart
// Wait for the cube to appear.
final cubeFound = Completer<ObjectAvailableEvent>();
conn.dispatcher.addHandler<EvtObjectAvailable>((evt) {
  if (evt.objectType == 1 /* Block_LIGHTCUBE1 */ && !cubeFound.isCompleted) {
    cubeFound.complete(evt.event);
  }
});

final cubeEvt = await cubeFound.future.timeout(const Duration(seconds: 30));

// Connect to it.
conn.send(ObjectConnectCommand(factoryId: cubeEvt.factoryId, connect: true));
final connState = await waitFor<EvtObjectConnected>(conn)
    .timeout(const Duration(seconds: 5));

// Set all four LEDs to red.
final ls = LightStateData.fromLightState(redLight);
conn.send(CubeIdCommand(objectId: connState.objectId));
conn.send(CubeLightsCommand([ls, ls, ls, ls]));
```

### Face display

```dart
// Send a 512-byte (128×32 pixels, 1 bpp) bitmap to the face screen.
// Bit layout: row-major, LSB = leftmost pixel in the byte.
final pixels = List<int>.filled(512, 0);
// ... fill pixels with your image data ...
conn.send(DisplayImageCommand(pixels));
```

### Drive a path

```dart
// Four sides of a 150 mm square, then return to heading 0°.
conn.send(AppendPathSegLineCommand(
    fromX: 0, fromY: 0, toX: 150, toY: 0,
    speedMmps: 100, accelMmps2: 20, decelMmps2: 20));
conn.send(AppendPathSegLineCommand(
    fromX: 150, fromY: 0, toX: 150, toY: 150,
    speedMmps: 100, accelMmps2: 20, decelMmps2: 20));
conn.send(AppendPathSegLineCommand(
    fromX: 150, fromY: 150, toX: 0, toY: 150,
    speedMmps: 100, accelMmps2: 20, decelMmps2: 20));
conn.send(AppendPathSegLineCommand(
    fromX: 0, fromY: 150, toX: 0, toY: 0,
    speedMmps: 100, accelMmps2: 20, decelMmps2: 20));
conn.send(AppendPathSegPointTurnCommand(
    x: 0, y: 0, angleRad: 0, angleToleranceRad: 0.01,
    speedMmps: 100, accelMmps2: 20, decelMmps2: 20));
conn.send(ExecutePathCommand(eventId: 1));
```

---

## API overview

### `CozmoConnection`

The main entry point. Manages the UDP socket, ARQ transport, and event dispatching.

| Method / property | Description |
|---|---|
| `start()` | Bind the UDP socket. |
| `connect({timeout})` | Perform the CONNECT handshake. |
| `send(Packet)` | Queue a command for reliable delivery. |
| `disconnect()` | Send FIN and mark as disconnected. |
| `stop()` | Release the socket. |
| `dispatcher` | The `EventDispatcher` for this connection. |
| `isConnected` | Whether the handshake has completed. |

### `EventDispatcher`

```dart
dispatcher.addHandler<T extends CozmoEvent>(void Function(T) handler, {bool oneShot});
dispatcher.removeHandler<T extends CozmoEvent>(void Function(T) handler);
dispatcher.dispatch<T extends CozmoEvent>(T event);
```

### Event types

| Event | Trigger |
|---|---|
| `EvtRobotFound` | CONNECT handshake completed |
| `EvtRobotReady` | Robot is fully initialised |
| `EvtRobotStateUpdated` | 30 Hz state packet received |
| `EvtRobotMovingChange` | Robot starts or stops moving |
| `EvtRobotPickedUpChange` | Robot is picked up or set down |
| `EvtRobotChargingChange` | Charging state changes |
| `EvtCliffDetectedChange` | Cliff sensor state changes |
| `EvtAnimationCompleted` | A started animation finishes |
| `EvtAudioCompleted` | An `OutputAudioCommand` finishes |
| `EvtObjectAvailable` | A cube or charger is detected nearby |
| `EvtObjectConnected` | Cube/charger connection state changes |

### Commands (selection)

| Command | Description |
|---|---|
| `DriveWheelsCommand` | Set left/right wheel speeds (mm/s) |
| `StopAllMotorsCommand` | Emergency stop all motors |
| `TurnInPlaceAtSpeedCommand` | Spin in place |
| `GoToPoseCommand` | Navigate to (x, y, heading) |
| `AppendPathSegLineCommand` | Add a straight segment to the path |
| `AppendPathSegPointTurnCommand` | Add a point-turn to the path |
| `ExecutePathCommand` | Start executing the queued path |
| `SetHeadAngleCommand` | Move head to an absolute angle (rad) |
| `MoveHeadCommand` | Drive head at a speed |
| `SetLiftHeightCommand` | Move lift to an absolute height (mm) |
| `MoveLiftCommand` | Drive lift at a speed |
| `LightStateCenterCommand` | Set backpack LED state |
| `ObjectConnectCommand` | Connect/disconnect a cube or charger |
| `CubeIdCommand` | Select active cube |
| `CubeLightsCommand` | Set four cube LED states |
| `DisplayImageCommand` | Send a 128×32 1-bpp face bitmap |
| `EnableCameraCommand` | Enable/disable camera stream |
| `EnableColorImagesCommand` | Enable colour mode |
| `OutputAudioCommand` | Play raw PCM audio samples |
| `StartAnimationCommand` | Play a built-in animation by ID |
| `SetRobotVolumeCommand` | Set speaker volume (0–65535) |

### Utility types

| Type | Description |
|---|---|
| `Angle` | Angle in radians; construct with `Angle.degrees(d)` or `Angle.radians(r)` |
| `Distance` | Distance in mm; construct with `Distance.mm(d)` or `Distance.inches(i)` |
| `Speed` | Speed in mm/s; construct with `Speed.mmps(s)` |
| `LiftPosition` | Lift position; construct with `fromHeight`, `fromRatio`, or `fromAngle` |
| `Pose` | 3-D robot pose with position, rotation, and origin tracking |
| `Color` | 5-5-5 RGB colour for LED encoding |
| `LightState` | Full LED animation state (on/off colors, frame counts) |

Robot limits are exposed as top-level constants: `minHeadAngle`, `maxHeadAngle`, `minLiftHeight`, `maxLiftHeight`, `maxWheelSpeed`, etc.

---

## Examples

All examples are in the [`example/`](example/) directory.

| File | What it demonstrates |
|---|---|
| [minimal.dart](example/minimal.dart) | Connect and keep alive |
| [backpack_lights.dart](example/backpack_lights.dart) | Cycle backpack LED colors |
| [events.dart](example/events.dart) | Subscribe to robot events |
| [imu.dart](example/imu.dart) | Print IMU / pose data at 30 Hz |
| [extremes.dart](example/extremes.dart) | Move head and lift to their limits |
| [go_to_pose.dart](example/go_to_pose.dart) | Navigate to a target pose |
| [path.dart](example/path.dart) | Drive a 150 mm square using path segments |
| [cube_lights.dart](example/cube_lights.dart) | Discover a light cube and cycle its LEDs |
| [charger_lights.dart](example/charger_lights.dart) | Discover the charger and cycle its LEDs |
| [audio.dart](example/audio.dart) | Play a WAV audio clip |
| [camera.dart](example/camera.dart) | Enable the camera stream |
| [display_image.dart](example/display_image.dart) | Show a bitmap on Cozmo's face |
| [display_lines.dart](example/display_lines.dart) | Animate bouncing lines on the face display |
| [anim.dart](example/anim.dart) | Play a built-in animation |
| [rc.dart](example/rc.dart) | Keyboard remote control (WASD + arrows) |
| [procedural_face.dart](example/procedural_face.dart) | Render a face bitmap and display it |
| [procedural_face_expressions.dart](example/procedural_face_expressions.dart) | Cycle through face expressions |

Run any example from the project root:

```sh
dart run example/minimal.dart
```

---

## Architecture

```
CozmoConnection
├── RawDatagramSocket  (UDP, port 5551)
├── SendWindow         (Selective-Repeat ARQ, window = 62)
├── ReceiveWindow      (reorder + dedup incoming packets)
├── Frame              (encode/decode 7-byte "COZ\x03RE\x01" frames)
├── Packet subclasses  (type-safe command & event codec)
└── EventDispatcher    (generic pub/sub, one-shot support)
```

The protocol uses **Selective-Repeat ARQ** with a 16-bit sequence number space (max seq = `0xFFFE`, OOB seq = `0xFFFF`). Each UDP datagram is a `Frame` carrying one or more `Packet` payloads. The robot sends `RobotState` events (id `0xF0`) at 30 Hz; the engine sends commands in the `0x00–0xAF` range.

---

## Relationship to pycozmo

This library is a line-for-line port of [pycozmo](https://github.com/zayfod/pycozmo) by Kaloyan Tenchov. All protocol constants, packet layouts, and ARQ parameters are derived from that project. The Python test suite was ported to Dart to validate the migration — all 140 unit tests pass.

Functionality that depends on Python-specific libraries (PIL image rendering, numpy, evdev) is documented in the corresponding example files with notes on how to substitute Flutter/Dart equivalents.

---

## License

See [LICENSE](LICENSE).
