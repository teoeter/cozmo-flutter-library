/// Color and light state helpers.
library;

const int _ledEncBlue = 0x001f;
const int _ledEncGreen = 0x03e0;
const int _ledEncRed = 0x7c00;

const int _ledEncBlueShift = 0;
const int _ledEncGreenShift = 5;
const int _ledEncRedShift = 10;

class Color {
  final String? name;
  final int _intColor;

  const Color({this.name, int intColor = 0}) : _intColor = intColor;

  Color.fromRgb(int r, int g, int b, {this.name})
      : _intColor = ((r & 0xFF) << 24) | ((g & 0xFF) << 16) | ((b & 0xFF) << 8) | 0xFF;

  int get intColor => _intColor;

  /// Encode to 5-5-5 RGB 16-bit LED format (same bit layout as Python).
  int toInt16() {
    final r = ((_intColor >> 24) & 0xFF) * 31 ~/ 255;
    final g = ((_intColor >> 16) & 0xFF) * 31 ~/ 255;
    final b = ((_intColor >> 8) & 0xFF) * 31 ~/ 255;
    return (r << _ledEncRedShift) | (g << _ledEncGreenShift) | (b << _ledEncBlueShift);
  }

  static Color fromInt16(int value) {
    final r = ((value & _ledEncRed) >> _ledEncRedShift) * 255 ~/ 31;
    final g = ((value & _ledEncGreen) >> _ledEncGreenShift) * 255 ~/ 31;
    final b = ((value & _ledEncBlue) >> _ledEncBlueShift) * 255 ~/ 31;
    return Color.fromRgb(r, g, b);
  }

  @override
  String toString() => 'Color(name=$name, intColor=0x${_intColor.toRadixString(16).padLeft(8, '0')})';
}

// Pre-defined colors matching pycozmo/lights.py
final Color green = Color.fromRgb(0, 255, 0, name: 'green');
final Color red = Color.fromRgb(255, 0, 0, name: 'red');
final Color blue = Color.fromRgb(0, 0, 255, name: 'blue');
final Color white = Color.fromRgb(255, 255, 255, name: 'white');
final Color off = Color(name: 'off');

/// Light state for Cozmo's backpack LEDs.
/// Matches pycozmo LightState struct (10 bytes: u16 u16 u8 u8 u8 u8 i16).
class LightState {
  final int onColor;
  final int offColor;
  final int onFrames;
  final int offFrames;
  final int transitionOnFrames;
  final int transitionOffFrames;
  final int offset;

  const LightState({
    this.onColor = 0,
    this.offColor = 0,
    this.onFrames = 0,
    this.offFrames = 0,
    this.transitionOnFrames = 0,
    this.transitionOffFrames = 0,
    this.offset = 0,
  });

  /// Solid colour: on for [onFrames] frames, never off.
  factory LightState.solid(int color, {int onFrames = 2}) =>
      LightState(onColor: color, offColor: 0, onFrames: onFrames, offFrames: 0);

  static const LightState off = LightState();
}

// Write/read helpers are in packets.dart to avoid circular imports.

// Pre-defined light states.
LightState get greenLight => LightState.solid(green.toInt16());
LightState get redLight => LightState.solid(red.toInt16());
LightState get blueLight => LightState.solid(blue.toInt16());
LightState get whiteLight => LightState.solid(white.toInt16());
LightState get offLight => const LightState();
