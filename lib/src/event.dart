/// Event dispatcher: pub/sub system for Cozmo events.
library;

import 'packets.dart';

// ---------------------------------------------------------------------------
// Event types
// ---------------------------------------------------------------------------

abstract class CozmoEvent {
  const CozmoEvent();
}

class EvtRobotFound extends CozmoEvent {
  const EvtRobotFound();
}

class EvtRobotReady extends CozmoEvent {
  const EvtRobotReady();
}

class EvtRobotStateUpdated extends CozmoEvent {
  final RobotStateEvent state;
  const EvtRobotStateUpdated(this.state);
}

class EvtRobotMovingChange extends CozmoEvent {
  final bool isMoving;
  const EvtRobotMovingChange(this.isMoving);
}

class EvtRobotPickedUpChange extends CozmoEvent {
  final bool isPickedUp;
  const EvtRobotPickedUpChange(this.isPickedUp);
}

class EvtRobotAnimatingChange extends CozmoEvent {
  final bool isAnimating;
  const EvtRobotAnimatingChange(this.isAnimating);
}

class EvtCliffDetectedChange extends CozmoEvent {
  final bool cliffDetected;
  const EvtCliffDetectedChange(this.cliffDetected);
}

class EvtRobotChargingChange extends CozmoEvent {
  final bool isCharging;
  const EvtRobotChargingChange(this.isCharging);
}

class EvtFirmwareSignature extends CozmoEvent {
  final FirmwareSignatureEvent event;
  String get signature => event.signature;
  const EvtFirmwareSignature(this.event);
}

class EvtHardwareInfo extends CozmoEvent {
  final HardwareInfoEvent event;
  const EvtHardwareInfo(this.event);
}

class EvtBodyInfo extends CozmoEvent {
  final BodyInfoEvent event;
  const EvtBodyInfo(this.event);
}

class EvtAnimationCompleted extends CozmoEvent {
  const EvtAnimationCompleted();
}

class EvtAudioCompleted extends CozmoEvent {
  const EvtAudioCompleted();
}

class EvtObjectAvailable extends CozmoEvent {
  final ObjectAvailableEvent event;
  int get factoryId => event.factoryId;
  int get objectType => event.objectType;
  const EvtObjectAvailable(this.event);
}

class EvtObjectConnected extends CozmoEvent {
  final ObjectConnectionStateEvent event;
  int get objectId => event.objectId;
  int get factoryId => event.factoryId;
  int get objectType => event.objectType;
  bool get connected => event.connected;
  const EvtObjectConnected(this.event);
}

// ---------------------------------------------------------------------------
// Handler entry — stores handler as the base type to avoid variance issues.
// ---------------------------------------------------------------------------

class _HandlerEntry {
  /// The original typed handler wrapped as a base-typed function.
  final void Function(CozmoEvent) invoke;

  /// Keep the original closure reference so removeHandler can identify it.
  final Object originalHandler;

  final bool oneShot;

  _HandlerEntry(this.invoke, this.originalHandler, {this.oneShot = false});
}

// ---------------------------------------------------------------------------
// Dispatcher
// ---------------------------------------------------------------------------

class EventDispatcher {
  final Map<Type, List<_HandlerEntry>> _handlers = {};

  void addHandler<T extends CozmoEvent>(
    void Function(T) handler, {
    bool oneShot = false,
  }) {
    // Wrap the typed handler into a CozmoEvent-typed closure.
    void invoker(CozmoEvent e) => handler(e as T);
    _handlers
        .putIfAbsent(T, () => [])
        .add(_HandlerEntry(invoker, handler, oneShot: oneShot));
  }

  void removeHandler<T extends CozmoEvent>(void Function(T) handler) {
    _handlers[T]?.removeWhere((e) => e.originalHandler == handler);
  }

  void dispatch<T extends CozmoEvent>(T event) {
    final list = _handlers[T];
    if (list == null) return;
    final toRemove = <_HandlerEntry>[];
    for (final entry in List.of(list)) {
      entry.invoke(event);
      if (entry.oneShot) toRemove.add(entry);
    }
    list.removeWhere(toRemove.contains);
  }

  void clearHandlers<T extends CozmoEvent>() => _handlers.remove(T);

  void clearAllHandlers() => _handlers.clear();
}
