/// Tests for protocol_utils.dart — mirrors test_protocol_utils.py
library;

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:cozmonaut_link/cozmonaut_link.dart';

void main() {
  // -------------------------------------------------------------------------
  // BinaryWriter
  // -------------------------------------------------------------------------
  group('BinaryWriter', () {
    test('write uint8', () {
      final w = BinaryWriter();
      w.writeUint8(0x42);
      expect(w.dumps(), equals(Uint8List.fromList([0x42])));
    });

    test('write uint16 little-endian', () {
      final w = BinaryWriter();
      w.writeUint16(0x0102);
      expect(w.dumps(), equals(Uint8List.fromList([0x02, 0x01])));
    });

    test('write uint32 little-endian', () {
      final w = BinaryWriter();
      w.writeUint32(0x01020304);
      expect(w.dumps(),
          equals(Uint8List.fromList([0x04, 0x03, 0x02, 0x01])));
    });

    test('write bytes', () {
      final w = BinaryWriter();
      w.writeBytes(Uint8List.fromList([0xDE, 0xAD, 0xBE, 0xEF]));
      expect(w.dumps(),
          equals(Uint8List.fromList([0xDE, 0xAD, 0xBE, 0xEF])));
    });

    test('write uint8 array', () {
      final w = BinaryWriter();
      w.writeUint8Array([1, 2, 3]);
      expect(w.dumps(), equals(Uint8List.fromList([1, 2, 3])));
    });

    test('write varray uint8', () {
      final w = BinaryWriter();
      w.writeVarrayUint8([10, 20, 30]);
      // length byte (3) + data
      expect(w.dumps(),
          equals(Uint8List.fromList([3, 10, 20, 30])));
    });

    test('write string uint8-length', () {
      final w = BinaryWriter();
      w.writeStringUint8('hi');
      expect(w.dumps(),
          equals(Uint8List.fromList([2, 0x68, 0x69]))); // 2, 'h', 'i'
    });

    test('clear', () {
      final w = BinaryWriter();
      w.writeUint8(0xFF);
      w.clear();
      expect(w.dumps(), equals(Uint8List(0)));
    });
  });

  // -------------------------------------------------------------------------
  // BinaryReader
  // -------------------------------------------------------------------------
  group('BinaryReader', () {
    test('read uint8', () {
      final r = BinaryReader(Uint8List.fromList([0x42]));
      expect(r.readUint8(), equals(0x42));
    });

    test('read uint16 little-endian', () {
      final r = BinaryReader(Uint8List.fromList([0x02, 0x01]));
      expect(r.readUint16(), equals(0x0102));
    });

    test('read uint32 little-endian', () {
      final r = BinaryReader(Uint8List.fromList([0x04, 0x03, 0x02, 0x01]));
      expect(r.readUint32(), equals(0x01020304));
    });

    test('read varray uint8', () {
      final r = BinaryReader(Uint8List.fromList([3, 10, 20, 30]));
      expect(r.readVarrayUint8(), equals(Uint8List.fromList([10, 20, 30])));
    });

    test('read string uint8-length', () {
      final r =
          BinaryReader(Uint8List.fromList([2, 0x68, 0x69])); // 2,'h','i'
      expect(r.readStringUint8(), equals('hi'));
    });

    test('tell and seekSet', () {
      final r = BinaryReader(Uint8List.fromList([1, 2, 3, 4]));
      expect(r.tell(), equals(0));
      r.readUint8();
      expect(r.tell(), equals(1));
      r.seekSet(0);
      expect(r.tell(), equals(0));
    });

    test('seekCur', () {
      final r = BinaryReader(Uint8List.fromList([1, 2, 3, 4]));
      r.seekCur(2);
      expect(r.tell(), equals(2));
    });

    test('length', () {
      final r = BinaryReader(Uint8List.fromList([1, 2, 3]));
      expect(r.length, equals(3));
    });

    test('buffer too small throws RangeError', () {
      final r = BinaryReader(Uint8List.fromList([0x01]));
      expect(() => r.readUint16(), throwsRangeError);
    });

    test('sequential reads', () {
      final w = BinaryWriter();
      w.writeUint8(0x01);
      w.writeUint16(0x0200);
      w.writeFloat32(3.0);
      final r = BinaryReader(w.dumps());
      expect(r.readUint8(), equals(0x01));
      expect(r.readUint16(), equals(0x0200));
      expect(r.readFloat32(), closeTo(3.0, 1e-5));
    });

    test('int16 signed', () {
      final w = BinaryWriter();
      w.writeInt16(-100);
      final r = BinaryReader(w.dumps());
      expect(r.readInt16(), equals(-100));
    });

    test('roundtrip all bytes 0-255', () {
      final payload = Uint8List.fromList(List.generate(256, (i) => i));
      final w = BinaryWriter();
      w.writeBytes(payload);
      final r = BinaryReader(w.dumps());
      expect(r.readBytes(256), equals(payload));
    });
  });
}
