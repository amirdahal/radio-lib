import 'dart:typed_data';

import '../internal/bit_buffer.dart';
import '../internal/reply_status.dart';

class TimeMapper {
  DateTime forward(int x) {
    return DateTime.fromMillisecondsSinceEpoch(x * 1000, isUtc: true);
  }

  int back(DateTime y) {
    return y.millisecondsSinceEpoch ~/ 1000;
  }
}

class SignedMapper {
  final int bits;
  final int maxUnsigned;
  final int maxSigned;

  SignedMapper(this.bits)
    : maxUnsigned = 1 << bits,
      maxSigned = 1 << (bits - 1);

  int forward(int x) {
    if (x >= maxSigned) {
      return x - maxUnsigned;
    }
    return x;
  }

  int back(int y) {
    if (y < 0) {
      return y + maxUnsigned;
    }
    return y;
  }
}

class DegreesMapper {
  double forward(int x) {
    return x / (60 * 500);
  }

  int back(double y) {
    return (y * 60 * 500).toInt();
  }
}

class OptionalMapper {
  final int magic;

  OptionalMapper(this.magic);

  int? forward(int x) {
    return x == magic ? null : x;
  }

  int back(int? y) {
    return y ?? magic;
  }
}

class Position {
  final double latitude;
  final double longitude;
  final int? altitude;
  final int? speed;
  final int? heading;
  final DateTime time;
  final int accuracy;

  Position({
    required this.latitude,
    required this.longitude,
    this.altitude,
    this.speed,
    this.heading,
    required this.time,
    required this.accuracy,
  });

  factory Position.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);

    final signedMapper24 = SignedMapper(24);
    final signedMapper16 = SignedMapper(16);
    final degreesMapper = DegreesMapper();
    final optionalAltMapper = OptionalMapper(-32768);
    final optionalMapper = OptionalMapper(0xFFFF);
    final timeMapper = TimeMapper();

    final latitude = degreesMapper.forward(
      signedMapper24.forward(reader.readBits(24)),
    ); // Bits 0–23
    final longitude = degreesMapper.forward(
      signedMapper24.forward(reader.readBits(24)),
    ); // Bits 24–47
    int? altitude;
    int? speed;
    int? heading;
    DateTime? time;
    int accuracy = 0;

    if (bytes.length >= 16) {
      altitude = optionalAltMapper.forward(
        signedMapper16.forward(reader.readBits(16)),
      ); // Bits 48–63
      speed = optionalMapper.forward(reader.readBits(16)); // Bits 64–79
      heading = optionalMapper.forward(reader.readBits(16)); // Bits 80–95
      time = timeMapper.forward(reader.readBits(32)); // Bits 96–127
    }
    if (bytes.length == 18) {
      accuracy = reader.readBits(16); // Bits 128–143
    }

    return Position(
      latitude: latitude,
      longitude: longitude,
      altitude: altitude,
      speed: speed,
      heading: heading,
      time: time ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      accuracy: accuracy,
    );
  }

  Uint8List toBytes() {
    final writer = BitBufferWriter(); // Full 18 bytes

    final signedMapper24 = SignedMapper(24);
    final signedMapper16 = SignedMapper(16);
    final degreesMapper = DegreesMapper();
    final optionalAltMapper = OptionalMapper(-32768);
    final optionalMapper = OptionalMapper(0xFFFF);
    final timeMapper = TimeMapper();

    writer.writeBits(
      signedMapper24.back(degreesMapper.back(latitude)),
      24,
    ); // Bits 0–23
    writer.writeBits(
      signedMapper24.back(degreesMapper.back(longitude)),
      24,
    ); // Bits 24–47
    writer.writeBits(
      signedMapper16.back(optionalAltMapper.back(altitude)),
      16,
    ); // Bits 48–63
    writer.writeBits(optionalMapper.back(speed), 16); // Bits 64–79
    writer.writeBits(optionalMapper.back(heading), 16); // Bits 80–95
    writer.writeBits(timeMapper.back(time), 32); // Bits 96–127
    writer.writeBits(accuracy, 16); // Bits 128–143

    return writer.toBytes();
  }

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'altitude': altitude,
      'speed': speed,
      'heading': heading,
      'time': time.toIso8601String(),
      'accuracy': accuracy,
    };
  }
}

class PositionReplyBody {
  final ReplyStatus status;
  final Position? position;

  PositionReplyBody({required this.status, this.position});

  factory PositionReplyBody.fromBytes(List<int> response) {
    if (response.isEmpty) {
      throw FormatException("Invalid reply length");
    }

    final statusByte = response[0];
    final status = ReplyStatus.fromByte(statusByte);
    Position? pos;
    if (status == ReplyStatus.success) {
      final positionBytes = response.sublist(1);
      pos = Position.fromBytes(Uint8List.fromList(positionBytes));
    }
    return PositionReplyBody(status: status, position: pos);
  }
}
