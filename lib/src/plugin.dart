/// Platform registration for cozmonaut_link.
///
/// This library is pure Dart (dart:io) and requires no native code on any
/// platform.  The [CozmonautLink.registerWith] method is called automatically
/// by the Flutter plugin system on all supported targets.
library;

class CozmonautLink {
  /// Called by the Flutter plugin system at startup.
  ///
  /// No registration work is needed — all functionality is implemented in
  /// pure Dart via [dart:io] UDP sockets.
  static void registerWith() {}
}
