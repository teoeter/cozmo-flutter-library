/// Binary serialization helpers: BinaryReader and BinaryWriter.
library;

import 'dart:typed_data';

// ---------------------------------------------------------------------------
// BinaryWriter
// ---------------------------------------------------------------------------

class BinaryWriter {
  final List<Uint8List> _chunks = [];

  void clear() => _chunks.clear();

  int get length => _chunks.fold(0, (s, c) => s + c.length);

  Uint8List dumps() {
    final out = Uint8List(length);
    var offset = 0;
    for (final chunk in _chunks) {
      out.setRange(offset, offset + chunk.length, chunk);
      offset += chunk.length;
    }
    return out;
  }

  void writeBytes(Uint8List bytes) => _chunks.add(bytes);

  void writeUint8(int value) {
    final buf = Uint8List(1);
    buf[0] = value & 0xFF;
    _chunks.add(buf);
  }

  void writeUint16(int value) {
    final buf = Uint8List(2)..buffer.asByteData().setUint16(0, value, Endian.little);
    _chunks.add(buf);
  }

  void writeUint32(int value) {
    final buf = Uint8List(4)..buffer.asByteData().setUint32(0, value, Endian.little);
    _chunks.add(buf);
  }

  void writeInt8(int value) {
    final buf = Uint8List(1)..buffer.asByteData().setInt8(0, value);
    _chunks.add(buf);
  }

  void writeInt16(int value) {
    final buf = Uint8List(2)..buffer.asByteData().setInt16(0, value, Endian.little);
    _chunks.add(buf);
  }

  void writeInt32(int value) {
    final buf = Uint8List(4)..buffer.asByteData().setInt32(0, value, Endian.little);
    _chunks.add(buf);
  }

  void writeFloat32(double value) {
    final buf = Uint8List(4)..buffer.asByteData().setFloat32(0, value, Endian.little);
    _chunks.add(buf);
  }

  void writeFloat64(double value) {
    final buf = Uint8List(8)..buffer.asByteData().setFloat64(0, value, Endian.little);
    _chunks.add(buf);
  }

  void writeUint8Array(List<int> values) {
    final buf = Uint8List.fromList(values.map((v) => v & 0xFF).toList());
    _chunks.add(buf);
  }

  /// Write a variable-length byte array: length as uint8, then data.
  void writeVarrayUint8(List<int> values) {
    writeUint8(values.length);
    writeUint8Array(values);
  }

  /// Write a variable-length byte array: length as uint16 LE, then data.
  void writeVarrayUint16(List<int> values) {
    writeUint16(values.length);
    writeUint8Array(values);
  }

  /// Write a length-prefixed UTF-8 string (length as uint8).
  void writeStringUint8(String value) {
    final bytes = _utf8Encode(value);
    writeUint8(bytes.length);
    writeBytes(Uint8List.fromList(bytes));
  }

  /// Write a length-prefixed UTF-8 string (length as uint16).
  void writeStringUint16(String value) {
    final bytes = _utf8Encode(value);
    writeUint16(bytes.length);
    writeBytes(Uint8List.fromList(bytes));
  }
}

List<int> _utf8Encode(String s) {
  // Simple ASCII-compatible UTF-8 encoder without dart:convert dependency.
  final result = <int>[];
  for (final rune in s.runes) {
    if (rune < 0x80) {
      result.add(rune);
    } else if (rune < 0x800) {
      result.add(0xC0 | (rune >> 6));
      result.add(0x80 | (rune & 0x3F));
    } else if (rune < 0x10000) {
      result.add(0xE0 | (rune >> 12));
      result.add(0x80 | ((rune >> 6) & 0x3F));
      result.add(0x80 | (rune & 0x3F));
    } else {
      result.add(0xF0 | (rune >> 18));
      result.add(0x80 | ((rune >> 12) & 0x3F));
      result.add(0x80 | ((rune >> 6) & 0x3F));
      result.add(0x80 | (rune & 0x3F));
    }
  }
  return result;
}

String _utf8Decode(List<int> bytes) {
  // Decode UTF-8 bytes.
  final buf = StringBuffer();
  int i = 0;
  while (i < bytes.length) {
    final b = bytes[i];
    int codePoint;
    if (b & 0x80 == 0) {
      codePoint = b;
      i += 1;
    } else if (b & 0xE0 == 0xC0) {
      codePoint = ((b & 0x1F) << 6) | (bytes[i + 1] & 0x3F);
      i += 2;
    } else if (b & 0xF0 == 0xE0) {
      codePoint = ((b & 0x0F) << 12) |
          ((bytes[i + 1] & 0x3F) << 6) |
          (bytes[i + 2] & 0x3F);
      i += 3;
    } else {
      codePoint = ((b & 0x07) << 18) |
          ((bytes[i + 1] & 0x3F) << 12) |
          ((bytes[i + 2] & 0x3F) << 6) |
          (bytes[i + 3] & 0x3F);
      i += 4;
    }
    buf.writeCharCode(codePoint);
  }
  return buf.toString();
}

// ---------------------------------------------------------------------------
// BinaryReader
// ---------------------------------------------------------------------------

class BinaryReader {
  final Uint8List _buffer;
  int _index;

  BinaryReader(this._buffer, [this._index = 0]);

  Uint8List get buffer => _buffer;
  int get length => _buffer.length;

  int tell() => _index;

  void seekSet(int offset) {
    if (offset < 0 || offset > _buffer.length) {
      throw RangeError('Invalid offset: $offset');
    }
    _index = offset;
  }

  void seekCur(int delta) => seekSet(_index + delta);

  void _ensureBytes(int count) {
    if (_index + count > _buffer.length) {
      throw RangeError(
          'Buffer not large enough to read $count bytes at offset $_index '
          '(buffer size: ${_buffer.length})');
    }
  }

  int readUint8() {
    _ensureBytes(1);
    return _buffer[_index++];
  }

  int readUint16() {
    _ensureBytes(2);
    final v = ByteData.sublistView(_buffer, _index, _index + 2)
        .getUint16(0, Endian.little);
    _index += 2;
    return v;
  }

  int readUint32() {
    _ensureBytes(4);
    final v = ByteData.sublistView(_buffer, _index, _index + 4)
        .getUint32(0, Endian.little);
    _index += 4;
    return v;
  }

  int readInt8() {
    _ensureBytes(1);
    final v = ByteData.sublistView(_buffer, _index, _index + 1).getInt8(0);
    _index += 1;
    return v;
  }

  int readInt16() {
    _ensureBytes(2);
    final v = ByteData.sublistView(_buffer, _index, _index + 2)
        .getInt16(0, Endian.little);
    _index += 2;
    return v;
  }

  int readInt32() {
    _ensureBytes(4);
    final v = ByteData.sublistView(_buffer, _index, _index + 4)
        .getInt32(0, Endian.little);
    _index += 4;
    return v;
  }

  double readFloat32() {
    _ensureBytes(4);
    final v = ByteData.sublistView(_buffer, _index, _index + 4)
        .getFloat32(0, Endian.little);
    _index += 4;
    return v;
  }

  double readFloat64() {
    _ensureBytes(8);
    final v = ByteData.sublistView(_buffer, _index, _index + 8)
        .getFloat64(0, Endian.little);
    _index += 8;
    return v;
  }

  Uint8List readBytes(int count) {
    _ensureBytes(count);
    final slice = _buffer.sublist(_index, _index + count);
    _index += count;
    return slice;
  }

  /// Read a variable-length array: length as uint8, then data bytes.
  Uint8List readVarrayUint8() {
    final len = readUint8();
    return readBytes(len);
  }

  /// Read a length-prefixed UTF-8 string (length as uint8).
  String readStringUint8() {
    final len = readUint8();
    final bytes = readBytes(len);
    return _utf8Decode(bytes);
  }

  /// Read a length-prefixed UTF-8 string (length as uint16).
  String readStringUint16() {
    final len = readUint16();
    final bytes = readBytes(len);
    return _utf8Decode(bytes);
  }
}
