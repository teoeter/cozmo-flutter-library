/// Tests for lights.dart — mirrors test_lights.py
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:cozmonaut_link/cozmonaut_link.dart';

void main() {
  group('Color', () {
    test('from rgb red channel', () {
      final c = Color.fromRgb(255, 0, 0);
      expect((c.intColor >> 24) & 0xFF, equals(255));
      expect((c.intColor >> 16) & 0xFF, equals(0));
      expect((c.intColor >> 8) & 0xFF, equals(0));
    });

    test('toInt16 red', () {
      final val = Color.fromRgb(255, 0, 0).toInt16();
      final r = (val & 0x7c00) >> 10;
      final g = (val & 0x03e0) >> 5;
      final b = val & 0x001f;
      expect(r, equals(31));
      expect(g, equals(0));
      expect(b, equals(0));
    });

    test('toInt16 green', () {
      final val = Color.fromRgb(0, 255, 0).toInt16();
      final r = (val & 0x7c00) >> 10;
      final g = (val & 0x03e0) >> 5;
      final b = val & 0x001f;
      expect(r, equals(0));
      expect(g, equals(31));
      expect(b, equals(0));
    });

    test('toInt16 blue', () {
      final val = Color.fromRgb(0, 0, 255).toInt16();
      expect(val & 0x001f, equals(31));
    });

    test('toInt16 white', () {
      final val = Color.fromRgb(255, 255, 255).toInt16();
      expect((val & 0x7c00) >> 10, equals(31));
      expect((val & 0x03e0) >> 5, equals(31));
      expect(val & 0x001f, equals(31));
    });

    test('toInt16 off (no color)', () {
      expect(Color().toInt16(), equals(0));
    });

    test('fromInt16 roundtrip', () {
      final original = Color.fromRgb(128, 64, 32);
      final restored = Color.fromInt16(original.toInt16());
      final origR = (original.intColor >> 24) & 0xFF;
      final origG = (original.intColor >> 16) & 0xFF;
      final origB = (original.intColor >> 8) & 0xFF;
      final restR = (restored.intColor >> 24) & 0xFF;
      final restG = (restored.intColor >> 16) & 0xFF;
      final restB = (restored.intColor >> 8) & 0xFF;
      expect((origR - restR).abs(), lessThanOrEqualTo(8));
      expect((origG - restG).abs(), lessThanOrEqualTo(8));
      expect((origB - restB).abs(), lessThanOrEqualTo(8));
    });

    test('predefined green', () {
      final val = green.toInt16();
      expect((val & 0x03e0) >> 5, equals(31));
      expect((val & 0x7c00) >> 10, equals(0));
      expect(val & 0x001f, equals(0));
    });

    test('predefined red', () {
      expect((red.toInt16() & 0x7c00) >> 10, equals(31));
    });

    test('predefined blue', () {
      expect(blue.toInt16() & 0x001f, equals(31));
    });

    test('predefined white', () {
      final val = white.toInt16();
      expect((val & 0x7c00) >> 10, equals(31));
      expect((val & 0x03e0) >> 5, equals(31));
      expect(val & 0x001f, equals(31));
    });

    test('predefined off', () {
      expect(off.toInt16(), equals(0));
    });

    test('name field', () {
      final c = Color(name: 'test');
      expect(c.name, equals('test'));
    });
  });
}
