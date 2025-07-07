import 'dart:typed_data';

import 'package:radio/src/internal/bit_buffer.dart';
import 'package:radio/src/internal/reply_status.dart' show ReplyStatus;

enum PowerStatusType {
  unknown(0),
  batteryLevel(1),
  batteryVoltage(2),
  rcbatteryLevel(3),
  batteryLevelAsPercentage(4);

  final int value;
  const PowerStatusType(this.value);
}

class BatteryVoltageStatus {
  final double batteryVoltage;

  BatteryVoltageStatus(this.batteryVoltage);

  factory BatteryVoltageStatus.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);
    return BatteryVoltageStatus(reader.readBits(16) / 1000);
  }
}

class BatteryLevelStatus {
  final int batteryLevel;

  BatteryLevelStatus(this.batteryLevel);

  factory BatteryLevelStatus.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);
    return BatteryLevelStatus(reader.readBits(8));
  }
}

class BatteryLevelPercentageStatus {
  final int batteryLevelPercentage;

  BatteryLevelPercentageStatus(this.batteryLevelPercentage);

  factory BatteryLevelPercentageStatus.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);
    return BatteryLevelPercentageStatus(reader.readBits(8));
  }
}

class RCBatteryLevelStatus {
  final int rcBatteryLevel;

  RCBatteryLevelStatus(this.rcBatteryLevel);

  factory RCBatteryLevelStatus.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);
    return RCBatteryLevelStatus(reader.readBits(8));
  }
}

class PowerStatus {
  final PowerStatusType powerStatusType;
  final dynamic value; // One of the status types above

  PowerStatus({required this.powerStatusType, required this.value});

  factory PowerStatus.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);
    final type = PowerStatusType.values[reader.readBits(16)];

    dynamic value;
    switch (type) {
      case PowerStatusType.batteryVoltage:
        value = BatteryVoltageStatus.fromBytes(reader.readByteArray(2));
        break;
      case PowerStatusType.batteryLevel:
      case PowerStatusType.batteryLevelAsPercentage:
      case PowerStatusType.rcbatteryLevel:
        value = reader.readBits(8);
        break;
      case PowerStatusType.unknown:
        throw ArgumentError("Unknown power status type");
    }

    return PowerStatus(powerStatusType: type, value: value);
  }
}

class ReadPowerStatusBody {
  final PowerStatusType powerStatusType;

  ReadPowerStatusBody(this.powerStatusType);

  Uint8List toBytes() {
    BitBufferWriter writer = BitBufferWriter();
    writer.writeBits(powerStatusType.value, 16);
    return writer.toBytes();
  }
}

class PowerStatusReplyBody {
  final ReplyStatus replyStatus;
  final PowerStatus? status;

  PowerStatusReplyBody({required this.replyStatus, this.status});

  factory PowerStatusReplyBody.fromBytes(List<int> bytes) {
    final reader = BitBufferReader(Uint8List.fromList(bytes));
    final status = ReplyStatus.values[reader.readBits(8)];

    if (status != ReplyStatus.success) {
      return PowerStatusReplyBody(replyStatus: status, status: null);
    }

    return PowerStatusReplyBody(
      replyStatus: status,
      status: PowerStatus.fromBytes(reader.readByteArray(bytes.length - 1)),
    );
  }
}
