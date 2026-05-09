/// Tests for event.dart (EventDispatcher).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:cozmonaut_link/cozmonaut_link.dart' as coz;

void main() {
  group('EventDispatcher', () {
    test('dispatch calls handler', () {
      final d = coz.EventDispatcher();
      var called = false;
      d.addHandler<coz.EvtRobotFound>((e) => called = true);
      d.dispatch(const coz.EvtRobotFound());
      expect(called, isTrue);
    });

    test('handler not called for different event type', () {
      final d = coz.EventDispatcher();
      var called = false;
      d.addHandler<coz.EvtRobotReady>((e) => called = true);
      d.dispatch(const coz.EvtRobotFound());
      expect(called, isFalse);
    });

    test('multiple handlers all called', () {
      final d = coz.EventDispatcher();
      var count = 0;
      d.addHandler<coz.EvtRobotFound>((e) => count++);
      d.addHandler<coz.EvtRobotFound>((e) => count++);
      d.dispatch(const coz.EvtRobotFound());
      expect(count, equals(2));
    });

    test('one-shot handler called once', () {
      final d = coz.EventDispatcher();
      var count = 0;
      d.addHandler<coz.EvtRobotFound>((e) => count++, oneShot: true);
      d.dispatch(const coz.EvtRobotFound());
      d.dispatch(const coz.EvtRobotFound());
      expect(count, equals(1));
    });

    test('removeHandler stops calls', () {
      final d = coz.EventDispatcher();
      var count = 0;
      void handler(coz.EvtRobotFound e) => count++;
      d.addHandler<coz.EvtRobotFound>(handler);
      d.dispatch(const coz.EvtRobotFound());
      d.removeHandler<coz.EvtRobotFound>(handler);
      d.dispatch(const coz.EvtRobotFound());
      expect(count, equals(1));
    });

    test('clearHandlers removes all for type', () {
      final d = coz.EventDispatcher();
      var count = 0;
      d.addHandler<coz.EvtRobotFound>((e) => count++);
      d.addHandler<coz.EvtRobotFound>((e) => count++);
      d.clearHandlers<coz.EvtRobotFound>();
      d.dispatch(const coz.EvtRobotFound());
      expect(count, equals(0));
    });

    test('clearAllHandlers removes all', () {
      final d = coz.EventDispatcher();
      var a = 0, b = 0;
      d.addHandler<coz.EvtRobotFound>((e) => a++);
      d.addHandler<coz.EvtRobotReady>((e) => b++);
      d.clearAllHandlers();
      d.dispatch(const coz.EvtRobotFound());
      d.dispatch(const coz.EvtRobotReady());
      expect(a, equals(0));
      expect(b, equals(0));
    });

    test('event data passes through', () {
      final d = coz.EventDispatcher();
      coz.EvtRobotMovingChange? received;
      d.addHandler<coz.EvtRobotMovingChange>((e) => received = e);
      d.dispatch(const coz.EvtRobotMovingChange(true));
      expect(received?.isMoving, isTrue);
    });
  });
}
