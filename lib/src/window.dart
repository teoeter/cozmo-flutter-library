/// Selective-Repeat ARQ sliding window (BaseWindow, ReceiveWindow, SendWindow).
library;

import 'dart:math' as math;
import 'exception.dart';

// ---------------------------------------------------------------------------
// BaseWindow
// ---------------------------------------------------------------------------

class BaseWindow {
  /// Number of slots in the window.
  final int size;

  /// First invalid sequence number (exclusive upper bound).
  final int maxSeq;

  /// Next expected sequence number.
  int expectedSeq;

  /// Internal storage slots.
  List<Object?> window;

  BaseWindow(int seqBits, {int? size, int? maxSeq})
      : size = _computeSize(seqBits, size),
        maxSeq = maxSeq ?? _computeMaxSeq(seqBits),
        expectedSeq = 0,
        window = List.filled(_computeSize(seqBits, size), null) {
    if (this.maxSeq < this.size * 2) {
      throw ArgumentError(
          'maxSeq (${this.maxSeq}) must be at least 2× window size (${this.size}).');
    }
  }

  static int _computeSize(int seqBits, int? override) {
    if (seqBits < 1) throw ArgumentError('Invalid sequence number bits: $seqBits');
    final natural = math.pow(2, seqBits - 1).toInt();
    if (override != null) {
      if (override <= 0 || override > natural) {
        throw ArgumentError('Invalid window size: $override');
      }
      return override;
    }
    return natural;
  }

  static int _computeMaxSeq(int seqBits) =>
      math.pow(2, seqBits).toInt();

  bool isValidSeq(int seq) => seq >= 0 && seq < maxSeq;

  void reset() {
    expectedSeq = 0;
    window = List.filled(size, null);
  }
}

// ---------------------------------------------------------------------------
// ReceiveWindow
// ---------------------------------------------------------------------------

class ReceiveWindow extends BaseWindow {
  int lastSeq;

  ReceiveWindow(super.seqBits, {super.size, super.maxSeq})
      : lastSeq = 0 {
    lastSeq = (expectedSeq + size - 1) % maxSeq;
  }

  bool isOutOfOrder(int seq) {
    if (expectedSeq > lastSeq) {
      // Window wraps: valid range is [expected..maxSeq-1] ∪ [0..last]
      // Out-of-order: seq is strictly between last and expected (exclusive).
      return seq > lastSeq && seq < expectedSeq;
    } else {
      return seq < expectedSeq || seq > lastSeq;
    }
  }

  bool exists(int seq) => window[seq % size] != null;

  void put(int seq, Object data) {
    if (!isValidSeq(seq)) return;
    if (isOutOfOrder(seq)) return;
    if (exists(seq)) return;
    window[seq % size] = data;
  }

  Object? get() {
    final data = window[expectedSeq % size];
    if (data != null) {
      window[expectedSeq % size] = null;
      expectedSeq = (expectedSeq + 1) % maxSeq;
      lastSeq = (expectedSeq + size - 1) % maxSeq;
    }
    return data;
  }

  @override
  void reset() {
    super.reset();
    lastSeq = (expectedSeq + size - 1) % maxSeq;
  }
}

// ---------------------------------------------------------------------------
// SendWindow
// ---------------------------------------------------------------------------

class SendWindow extends BaseWindow {
  int nextSeq;

  /// Highest sequence number that has been transmitted at least once.
  /// Packets with seq >= sentUpToSeq have not yet been sent.
  int sentUpToSeq;

  SendWindow(super.seqBits, {super.size, super.maxSeq})
      : nextSeq = 0,
        sentUpToSeq = 0;

  bool isOutOfOrder(int seq) {
    if (expectedSeq > nextSeq) {
      return expectedSeq > seq && seq >= nextSeq;
    } else {
      return seq < expectedSeq || seq >= nextSeq;
    }
  }

  bool isFull() {
    if (expectedSeq > nextSeq) {
      return (nextSeq + maxSeq - expectedSeq) >= size;
    } else {
      return (nextSeq - expectedSeq) >= size;
    }
  }

  int get unackedCount {
    if (expectedSeq > nextSeq) {
      return nextSeq + maxSeq - expectedSeq;
    } else {
      return nextSeq - expectedSeq;
    }
  }

  /// Add data to the window; returns assigned sequence number.
  /// Throws [NoSpace] if the window is full.
  int put(Object data) {
    if (isFull()) throw const NoSpace('Send window full.');
    window[nextSeq % size] = data;
    final seq = nextSeq;
    nextSeq = (nextSeq + 1) % maxSeq;
    return seq;
  }

  void acknowledge(int seq) {
    if (!isValidSeq(seq)) return;
    if (isOutOfOrder(seq)) return;
    var s = (seq + 1) % maxSeq;
    while (expectedSeq != s) {
      window[expectedSeq % size] = null;
      expectedSeq = (expectedSeq + 1) % maxSeq;
    }
  }

  /// Returns list of (sequenceNumber, data) pairs for ALL unacked packets.
  /// Used for ARQ retransmission.
  List<(int, Object?)> getAll() {
    final result = <(int, Object?)>[];
    var seq = expectedSeq;
    while (seq != nextSeq) {
      result.add((seq, window[seq % size]));
      seq = (seq + 1) % maxSeq;
    }
    return result;
  }

  /// Returns list of (sequenceNumber, data) pairs for packets not yet sent.
  /// Advances [sentUpToSeq] to [nextSeq] — call this after transmitting.
  List<(int, Object?)> getUnsent() {
    final result = <(int, Object?)>[];
    var seq = sentUpToSeq;
    while (seq != nextSeq) {
      result.add((seq, window[seq % size]));
      seq = (seq + 1) % maxSeq;
    }
    sentUpToSeq = nextSeq;
    return result;
  }

  @override
  void reset() {
    super.reset();
    nextSeq = 0;
    sentUpToSeq = 0;
  }
}
