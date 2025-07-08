import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:radio/src/internal/bit_buffer.dart';
import 'package:radio/src/models/rfchannel.dart' show Scale;

import '../internal/reply_status.dart';

enum ChannelType {
  // ignore: constant_identifier_names
  OFF(0),
  A(1),
  B(2);

  final int value;
  const ChannelType(this.value);

  static ChannelType fromValue(int value) {
    return ChannelType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => B,
    );
  }
}

class IntSplit {
  final int upperBits;
  final int lowerBits;

  IntSplit(this.upperBits, this.lowerBits);

  int fromParts(int upper, int lower) {
    if (upper >= (1 << upperBits) || lower >= (1 << lowerBits)) {
      throw ArgumentError('Invalid upper or lower part value');
    }
    return (upper << lowerBits) | lower;
  }
}

class Status {
  final bool isPowerOn;
  final bool isInTx;
  final bool isSq;
  final bool isInRx;
  final ChannelType doubleChannel;
  final bool isScan;
  final bool isRadio;
  final int currChId;
  final bool isGpsLocked;
  final bool isHfpConnected;
  final bool isAocConnected;
  final double rssi;
  final int currRegion;

  static final _channelSplit = IntSplit(4, 4);

  Status({
    required this.isPowerOn,
    required this.isInTx,
    required this.isSq,
    required this.isInRx,
    required this.doubleChannel,
    required this.isScan,
    required this.isRadio,
    required this.currChId,
    required this.isGpsLocked,
    required this.isHfpConnected,
    required this.isAocConnected,
    required this.rssi,
    required this.currRegion,
  });

  factory Status.fromBytes(Uint8List bytes) {
    if (bytes.length != 4) {
      throw StateError(
        'Invalid size for Status: expected 4 bytes, got ${bytes.length} bytes',
      );
    }

    final reader = BitBufferReader(bytes);
    final scale = Scale(100 / 15);

    final isPowerOn = reader.readBits(1) == 1; // Bit 0
    final isInTx = reader.readBits(1) == 1; // Bit 1
    final isSq = reader.readBits(1) == 1; // Bit 2
    final isInRx = reader.readBits(1) == 1; // Bit 3
    final doubleChannel = ChannelType.fromValue(reader.readBits(2)); // Bits 4–5
    final isScan = reader.readBits(1) == 1; // Bit 6
    final isRadio = reader.readBits(1) == 1; // Bit 7
    final currChIdLower = reader.readBits(4); // Bits 8–11
    final currChannelIdUpper = reader.readBits(4); // Bits 12–15
    final rssi = scale.forward(reader.readBits(4)); // Bits 16–19
    final currRegion = reader.readBits(6); // Bits 20–25
    final isGpsLocked = reader.readBits(1) == 1; // Bit 26
    final isHfpConnected = reader.readBits(1) == 1; // Bit 27
    final isAocConnected = reader.readBits(1) == 1; // Bit 28
    final unknown = reader.readBits(1); // Bit 29
    developer.log('Unknown field: $unknown', name: 'Status');
    final pad = reader.readBits(2); // Bits 30–31
    if (pad != 0) {
      developer.log('Non-zero padding bits detected: $pad', name: 'Status');
    }

    return Status(
      isPowerOn: isPowerOn,
      isInTx: isInTx,
      isSq: isSq,
      isInRx: isInRx,
      doubleChannel: doubleChannel,
      isScan: isScan,
      isRadio: isRadio,
      currChId: _channelSplit.fromParts(currChannelIdUpper, currChIdLower),
      isGpsLocked: isGpsLocked,
      isHfpConnected: isHfpConnected,
      isAocConnected: isAocConnected,
      rssi: rssi,
      currRegion: currRegion,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'isPowerOn': isPowerOn,
      'isInTx': isInTx,
      'isSq': isSq,
      'isInRx': isInRx,
      'doubleChannel': doubleChannel.name,
      'isScan': isScan,
      'isRadio': isRadio,
      'currChId': currChId,
      'isGpsLocked': isGpsLocked,
      'isHfpConnected': isHfpConnected,
      'isAocConnected': isAocConnected,
      'rssi': rssi,
      'currRegion': currRegion,
    };
  }
}

class StatusReplyBody {
  final ReplyStatus status;
  final Status radioStatus;

  StatusReplyBody({required this.status, required this.radioStatus});

  factory StatusReplyBody.fromBytes(List<int> response) {
    if (response.length < 4) {
      throw FormatException("Invalid reply length");
    }

    final statusByte = response[0];
    final status = ReplyStatus.fromByte(statusByte);
    final info = Status.fromBytes(Uint8List.fromList(response.sublist(1)));

    return StatusReplyBody(status: status, radioStatus: info);
  }
}
