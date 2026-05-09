/// Tests for window.dart — mirrors test_window.py exactly.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:cozmonaut_link/cozmonaut_link.dart';

void main() {
  // -------------------------------------------------------------------------
  // BaseWindow creation
  // -------------------------------------------------------------------------
  group('BaseWindow create', () {
    test('create 1', () {
      final w = BaseWindow(1);
      expect(w.size, equals(1));
      expect(w.expectedSeq, equals(0));
      expect(w.maxSeq, equals(2));
    });

    test('create 4', () {
      final w = BaseWindow(4);
      expect(w.size, equals(8));
      expect(w.expectedSeq, equals(0));
      expect(w.maxSeq, equals(16));
    });

    test('create 4 limited', () {
      final w = BaseWindow(4, size: 8);
      expect(w.size, equals(8));
      expect(w.expectedSeq, equals(0));
      expect(w.maxSeq, equals(16));
    });

    test('create invalid negative seqBits', () {
      expect(() => BaseWindow(-1), throwsArgumentError);
    });

    test('create invalid zero seqBits', () {
      expect(() => BaseWindow(0), throwsArgumentError);
    });

    test('create limited invalid zero size', () {
      expect(() => BaseWindow(3, size: 0), throwsArgumentError);
    });

    test('create limited invalid size too large', () {
      expect(() => BaseWindow(3, size: 10), throwsArgumentError);
    });
  });

  // -------------------------------------------------------------------------
  // BaseWindow isValidSeq — size 1
  // -------------------------------------------------------------------------
  group('BaseWindow isValidSeq (size 1)', () {
    late BaseWindow w;
    setUp(() => w = BaseWindow(1));

    test('negative', () => expect(w.isValidSeq(-1), isFalse));
    test('first valid', () => expect(w.isValidSeq(0), isTrue));
    test('last valid', () => expect(w.isValidSeq(1), isTrue));
    test('too large', () => expect(w.isValidSeq(2), isFalse));
    test('too large 2', () => expect(w.isValidSeq(100), isFalse));
  });

  // -------------------------------------------------------------------------
  // BaseWindow isValidSeq — size 4
  // -------------------------------------------------------------------------
  group('BaseWindow isValidSeq (4 bits)', () {
    late BaseWindow w;
    setUp(() => w = BaseWindow(4));

    test('negative', () => expect(w.isValidSeq(-1), isFalse));
    test('first valid', () => expect(w.isValidSeq(0), isTrue));
    test('last valid', () => expect(w.isValidSeq(15), isTrue));
    test('too large', () => expect(w.isValidSeq(16), isFalse));
    test('too large 2', () => expect(w.isValidSeq(100), isFalse));
  });

  // -------------------------------------------------------------------------
  // BaseWindow isValidSeq — 16 bits
  // -------------------------------------------------------------------------
  group('BaseWindow isValidSeq (16 bits)', () {
    late BaseWindow w;
    setUp(() => w = BaseWindow(16));

    test('negative', () => expect(w.isValidSeq(-1), isFalse));
    test('first valid', () => expect(w.isValidSeq(0), isTrue));
    test('last valid', () => expect(w.isValidSeq(65535), isTrue));
    test('too large', () => expect(w.isValidSeq(65536), isFalse));
    test('too large 2', () => expect(w.isValidSeq(100000), isFalse));
  });

  // -------------------------------------------------------------------------
  // ReceiveWindow
  // -------------------------------------------------------------------------
  group('ReceiveWindow', () {
    late ReceiveWindow w;
    setUp(() => w = ReceiveWindow(3, size: 4));

    test('is out of order', () {
      expect(w.isOutOfOrder(0), isFalse);
      expect(w.isOutOfOrder(3), isFalse);
      expect(w.isOutOfOrder(4), isTrue);
      expect(w.isOutOfOrder(7), isTrue);
    });

    test('is out of order wrapped', () {
      w.expectedSeq = 7;
      w.lastSeq = (w.expectedSeq + w.size - 1) % w.maxSeq;
      expect(w.isOutOfOrder(6), isTrue);
      expect(w.isOutOfOrder(7), isFalse);
      expect(w.isOutOfOrder(0), isFalse);
      expect(w.isOutOfOrder(1), isFalse);
      expect(w.isOutOfOrder(2), isFalse);
      expect(w.isOutOfOrder(3), isTrue);
    });

    test('exists', () {
      expect(w.exists(0), isFalse);
      expect(w.exists(1), isFalse);
      w.put(1, '1');
      expect(w.exists(0), isFalse);
      expect(w.exists(1), isTrue);
    });

    test('put get in order', () {
      expect(w.get(), isNull);
      w.put(1, '1');
      w.put(0, '0');
      expect(w.get(), equals('0'));
      expect(w.get(), equals('1'));
      expect(w.get(), isNull);
    });

    test('sequence in order', () {
      final sequence = List.generate(99, (i) => i + 1);
      final received = <Object>[];
      for (var i = 0; i < sequence.length; i++) {
        w.put(i % w.maxSeq, sequence[i]);
        Object? d;
        while ((d = w.get()) != null) {
          received.add(d!);
        }
      }
      expect(received, equals(sequence));
    });

    test('out of order delivery', () {
      final packets = [
        (0, 1), (1, 2), (2, 3), (4, 5), (3, 4),
        (5, 6), (7, 8), (6, 7), (0, 9), (1, 10),
      ];
      final expected = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
      final received = <Object>[];
      for (final (seq, data) in packets) {
        w.put(seq, data);
        Object? d;
        while ((d = w.get()) != null) {
          received.add(d!);
        }
      }
      expect(received, equals(expected));
    });
  });

  // -------------------------------------------------------------------------
  // SendWindow
  // -------------------------------------------------------------------------
  group('SendWindow', () {
    late SendWindow w;
    setUp(() => w = SendWindow(3, size: 4));

    test('is out of order empty', () {
      for (var i = -2; i < w.maxSeq + 2; i++) {
        expect(w.isOutOfOrder(i), isTrue,
            reason: 'seq $i should be out-of-order when empty');
      }
    });

    test('is out of order full', () {
      w.put('x');
      w.put('y');
      w.put('z');
      expect(w.isOutOfOrder(7), isTrue);
      expect(w.isOutOfOrder(0), isFalse);
      expect(w.isOutOfOrder(1), isFalse);
      expect(w.isOutOfOrder(2), isFalse);
      expect(w.isOutOfOrder(3), isTrue);
    });

    test('is out of order full wrapped', () {
      w.expectedSeq = 6;
      w.nextSeq = 6;
      w.put('w');
      w.put('x');
      w.put('y');
      w.put('z');
      expect(w.isOutOfOrder(0), isFalse);
      expect(w.isOutOfOrder(1), isFalse);
      expect(w.isOutOfOrder(2), isTrue);
      expect(w.isOutOfOrder(5), isTrue);
      expect(w.isOutOfOrder(6), isFalse);
      expect(w.isOutOfOrder(7), isFalse);
    });

    test('is out of order one', () {
      w.put('1');
      expect(w.isOutOfOrder(7), isTrue);
      expect(w.isOutOfOrder(0), isFalse);
      expect(w.isOutOfOrder(1), isTrue);
    });

    test('is full', () {
      expect(w.isFull(), isFalse);
      w.put('w');
      expect(w.isFull(), isFalse);
      w.put('x');
      expect(w.isFull(), isFalse);
      w.put('y');
      expect(w.isFull(), isFalse);
      w.put('z');
      expect(w.isFull(), isTrue);
    });

    test('is full wrapped', () {
      w.expectedSeq = 6;
      w.nextSeq = 6;
      expect(w.isFull(), isFalse);
      w.put('w');
      w.put('x');
      w.put('y');
      w.put('z');
      expect(w.isFull(), isTrue);
    });

    test('put assigns sequence', () {
      expect(w.window, equals([null, null, null, null]));
      w.put('x');
      expect(w.expectedSeq, equals(0));
      expect(w.nextSeq, equals(1));
      expect(w.window[0], equals('x'));
    });

    test('put full', () {
      w.put('w');
      w.put('x');
      w.put('y');
      w.put('z');
      expect(w.expectedSeq, equals(0));
      expect(w.nextSeq, equals(4));
      expect(w.window, equals(['w', 'x', 'y', 'z']));
    });

    test('put when full throws NoSpace', () {
      w.put('w');
      w.put('x');
      w.put('y');
      w.put('z');
      expect(() => w.put('e'), throwsA(isA<NoSpace>()));
    });

    test('acknowledge empty', () {
      w.acknowledge(5);
      expect(w.window, equals([null, null, null, null]));
      expect(w.expectedSeq, equals(0));
      expect(w.nextSeq, equals(0));
    });

    test('acknowledge', () {
      w.put('x');
      w.put('y');
      w.put('z');
      w.acknowledge(1);
      expect(w.window[2], equals('z'));
      expect(w.expectedSeq, equals(2));
      expect(w.nextSeq, equals(3));
    });

    test('acknowledge wrapped', () {
      w.expectedSeq = 6;
      w.nextSeq = 6;
      w.put('x');
      w.put('y');
      w.put('z');
      w.acknowledge(7);
      expect(w.window[0], equals('z'));
      expect(w.expectedSeq, equals(0));
      expect(w.nextSeq, equals(1));
    });

    test('getAll empty', () {
      expect(w.getAll(), isEmpty);
    });

    test('getAll', () {
      w.put('x');
      w.put('y');
      w.put('z');
      expect(w.getAll(), equals([(0, 'x'), (1, 'y'), (2, 'z')]));
    });

    test('getAll wrapped', () {
      w.expectedSeq = 6;
      w.nextSeq = 6;
      w.put('x');
      w.put('y');
      w.put('z');
      expect(w.getAll(), equals([(6, 'x'), (7, 'y'), (0, 'z')]));
    });
  });
}
