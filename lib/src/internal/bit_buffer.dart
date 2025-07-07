import 'dart:convert';
import 'dart:typed_data';

class BitBufferReader {
  final Uint8List _bytes;
  int _byteIndex = 0;
  int _bitPosition = 0;

  BitBufferReader(this._bytes);

  get bitPosition => _bitPosition;

  int readBits(int bitCount) {
    int result = 0;
    for (int i = 0; i < bitCount; i++) {
      if (_byteIndex >= _bytes.length) {
        throw RangeError('Unexpected end of buffer');
      }

      int currentByte = _bytes[_byteIndex];
      int bit = (currentByte >> (7 - _bitPosition)) & 1;
      result = (result << 1) | bit;

      _bitPosition++;
      if (_bitPosition == 8) {
        _bitPosition = 0;
        _byteIndex++;
      }
    }
    return result;
  }

  bool readBool() => readBits(1) == 1;
}

class BitBufferWriter {
  final List<int> _bytes = [];
  int _currentByte = 0;
  int _bitsInCurrentByte = 0;

  void writeBits(int value, int bitCount) {
    value &= (1 << bitCount) - 1; // Mask to required bits
    for (int i = bitCount - 1; i >= 0; i--) {
      _currentByte = (_currentByte << 1) | ((value >> i) & 1);
      _bitsInCurrentByte++;
      if (_bitsInCurrentByte == 8) {
        _bytes.add(_currentByte);
        _currentByte = 0;
        _bitsInCurrentByte = 0;
      }
    }
  }

  void writeBool(bool value) => writeBits(value ? 1 : 0, 1);

  Uint8List toBytes() {
    if (_bitsInCurrentByte > 0) {
      _bytes.add(_currentByte << (8 - _bitsInCurrentByte));
    }
    return Uint8List.fromList(_bytes);
  }
}

extension BitBufferWriterStrings on BitBufferWriter {
  void writeString(String value, int length) {
    final bytes = ascii.encode(value);
    for (int i = 0; i < length; i++) {
      final byte = i < bytes.length ? bytes[i] : 0;
      writeBits(byte, 8);
    }
  }
}

extension BitBufferReaderStrings on BitBufferReader {
  String readString(int length) {
    final bytes = <int>[];
    for (int i = 0; i < length; i++) {
      bytes.add(readBits(8));
    }
    return ascii.decode(bytes, allowInvalid: true).split('\x00').first;
  }

  BitBufferReader skip(int bits) {
    readBits(bits);
    return this;
  }
}

extension BitBufferReaderExtensions on BitBufferReader {
  Uint8List readByteArray(int length) {
    final result = Uint8List(length);
    for (int i = 0; i < length; i++) {
      result[i] = readBits(8);
    }
    return result;
  }
}

extension BitBufferWriterExtensions on BitBufferWriter {
  void writeByteArray(Uint8List data) {
    for (final byte in data) {
      writeBits(byte, 8);
    }
  }
}
