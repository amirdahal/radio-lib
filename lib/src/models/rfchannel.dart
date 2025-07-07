import 'dart:math' as math;
import 'dart:typed_data';

import 'package:radio/src/internal/bit_buffer.dart';

import '../internal/reply_status.dart';

class Scale {
  final double by;
  final int? nDigits;

  Scale(this.by, [this.nDigits]);

  double forward(int x) {
    double value = x * by;
    return nDigits == null
        ? value
        : (value * math.pow(10, nDigits!)).round() / math.pow(10, nDigits!);
  }

  int back(double y) => (y / by).round();
}

enum ModulationType {
  fm(0),
  am(1),
  dmr(2);

  final int value;
  const ModulationType(this.value);

  static ModulationType fromValue(int value) {
    return ModulationType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError('Invalid ModulationType value: $value'),
    );
  }
}

enum BandwidthType {
  narrow(0),
  wide(1);

  final int value;
  const BandwidthType(this.value);

  static BandwidthType fromValue(int value) {
    return BandwidthType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError('Invalid BandwidthType value: $value'),
    );
  }
}

class DCS {
  final int n;
  DCS(this.n);
}

class SubAudioMap {
  dynamic forward(int x) {
    if (x == 0) return null;
    return x < 6700 ? DCS(x) : x / 100.0;
  }

  int back(dynamic y) {
    if (y == null) return 0;
    if (y is DCS) {
      if (y.n >= 6700 || y.n <= 0) {
        throw ArgumentError('Invalid DCS value: ${y.n}');
      }
      return y.n;
    }
    if (y is double) {
      if (y < 67 || y > 254.1) {
        throw ArgumentError('Invalid subaudio value: $y');
      }
      return (y * 100).round();
    }
    throw ArgumentError('Invalid SubAudioMap value: $y');
  }
}

// enum ReplyStatus {
//   success(0);
//
//   final int value;
//   const ReplyStatus(this.value);
//
//   static ReplyStatus fromValue(int value) {
//     return ReplyStatus.values.firstWhere(
//           (e) => e.value == value,
//       orElse: () => throw ArgumentError('Invalid ReplyStatus value: $value'),
//     );
//   }
// }

class RfChannel {
  final int channelId;
  final ModulationType txMod;
  final double txFreq;
  final ModulationType rxMod;
  final double rxFreq;
  final dynamic txSubAudio; // float, DCS, or null
  final dynamic rxSubAudio; // float, DCS, or null
  final bool scan;
  final bool txAtMaxPower;
  final bool talkAround;
  final BandwidthType bandwidth;
  final bool preDeEmphBypass;
  final bool sign;
  final bool txAtMedPower;
  final bool txDisable;
  final bool fixedFreq;
  final bool fixedBandwidth;
  final bool fixedTxPower;
  final bool mute;
  final String nameStr;
  final List<int>? pad = []; // Padding to align to 4 bytes

  RfChannel({
    required this.channelId,
    required this.txMod,
    required this.txFreq,
    required this.rxMod,
    required this.rxFreq,
    required this.txSubAudio,
    required this.rxSubAudio,
    required this.scan,
    required this.txAtMaxPower,
    required this.talkAround,
    required this.bandwidth,
    required this.preDeEmphBypass,
    required this.sign,
    required this.txAtMedPower,
    required this.txDisable,
    required this.fixedFreq,
    required this.fixedBandwidth,
    required this.fixedTxPower,
    required this.mute,
    required this.nameStr,
    int? pad,
  });

  factory RfChannel.fromBytes(Uint8List bytes) {
    // if (bytes.length < 26) {
    //   throw ArgumentError('Insufficient bytes for RfCh');
    // }
    final reader = BitBufferReader(bytes); // Skip reply_status
    final scale = Scale(1e-6, 6);
    final subAudioMap = SubAudioMap();

    return RfChannel(
      channelId: reader.readBits(8),
      txMod: ModulationType.fromValue(reader.readBits(2)),
      txFreq: scale.forward(reader.readBits(30)),
      rxMod: ModulationType.fromValue(reader.readBits(2)),
      rxFreq: scale.forward(reader.readBits(30)),
      txSubAudio: subAudioMap.forward(reader.readBits(16)),
      rxSubAudio: subAudioMap.forward(reader.readBits(16)),
      scan: reader.readBool(),
      txAtMaxPower: reader.readBool(),
      talkAround: reader.readBool(),
      bandwidth: BandwidthType.fromValue(reader.readBits(1)),
      preDeEmphBypass: reader.readBool(),
      sign: reader.readBool(),
      txAtMedPower: reader.readBool(),
      txDisable: reader.readBool(),
      fixedFreq: reader.readBool(),
      fixedBandwidth: reader.readBool(),
      fixedTxPower: reader.readBool(),
      mute: reader.readBool(),
      pad: reader.readBits(4),
      nameStr: reader.readString(10),
    );
  }

  Uint8List toBytes() {
    final writer = BitBufferWriter();
    final scale = Scale(1e-6, 6);
    final subAudioMap = SubAudioMap();

    writer.writeBits(channelId, 8);
    writer.writeBits(txMod.value, 2);
    writer.writeBits(scale.back(txFreq), 30);
    writer.writeBits(rxMod.value, 2);
    writer.writeBits(scale.back(rxFreq), 30);
    writer.writeBits(subAudioMap.back(txSubAudio), 16);
    writer.writeBits(subAudioMap.back(rxSubAudio), 16);
    writer.writeBool(scan);
    writer.writeBool(txAtMaxPower);
    writer.writeBool(talkAround);
    writer.writeBits(bandwidth.value, 1);
    writer.writeBool(preDeEmphBypass);
    writer.writeBool(sign);
    writer.writeBool(txAtMedPower);
    writer.writeBool(txDisable);
    writer.writeBool(fixedFreq);
    writer.writeBool(fixedBandwidth);
    writer.writeBool(fixedTxPower);
    writer.writeBool(mute);
    writer.writeBits(0, 4); // _pad
    writer.writeString(nameStr, 10);

    return writer.toBytes();
  }

  Map<String, dynamic> toMap() {
    return {
      'channelId': channelId,
      'txMod': txMod.name,
      'txFreq': txFreq,
      'rxMod': rxMod.name,
      'rxFreq': rxFreq,
      'txSubAudio': txSubAudio is DCS ? {'n': txSubAudio.n} : txSubAudio,
      'rxSubAudio': rxSubAudio is DCS ? {'n': rxSubAudio.n} : rxSubAudio,
      'scan': scan,
      'txAtMaxPower': txAtMaxPower,
      'talkAround': talkAround,
      'bandwidth': bandwidth.name,
      'preDeEmphBypass': preDeEmphBypass,
      'sign': sign,
      'txAtMedPower': txAtMedPower,
      'txDisable': txDisable,
      'fixedFreq': fixedFreq,
      'fixedBandwidth': fixedBandwidth,
      'fixedTxPower': fixedTxPower,
      'mute': mute,
      'nameStr': nameStr,
    };
  }
}

class RfChDMR extends RfChannel {
  final int txColor;
  final int rxColor;
  final int slot;

  RfChDMR({
    required super.channelId,
    required super.txMod,
    required super.txFreq,
    required super.rxMod,
    required super.rxFreq,
    required super.txSubAudio,
    required super.rxSubAudio,
    required super.scan,
    required super.txAtMaxPower,
    required super.talkAround,
    required super.bandwidth,
    required super.preDeEmphBypass,
    required super.sign,
    required super.txAtMedPower,
    required super.txDisable,
    required super.fixedFreq,
    required super.fixedBandwidth,
    required super.fixedTxPower,
    required super.mute,
    required super.nameStr,
    required this.txColor,
    required this.rxColor,
    required this.slot,
  });

  factory RfChDMR.fromBytes(Uint8List bytes) {
    if (bytes.length < 28) {
      throw ArgumentError('Insufficient bytes for RfChDMR');
    }

    final reader = BitBufferReader(bytes.sublist(1));
    final scale = Scale(1e-6, 6);
    final subAudioMap = SubAudioMap();

    final rfCh = RfChannel(
      // Provide a default or parsed _pad value as needed
      channelId: reader.readBits(8),
      txMod: ModulationType.fromValue(reader.readBits(2)),
      txFreq: scale.forward(reader.readBits(30)),
      rxMod: ModulationType.fromValue(reader.readBits(2)),
      rxFreq: scale.forward(reader.readBits(30)),
      txSubAudio: subAudioMap.forward(reader.readBits(16)),
      rxSubAudio: subAudioMap.forward(reader.readBits(16)),
      scan: reader.readBool(),
      txAtMaxPower: reader.readBool(),
      talkAround: reader.readBool(),
      bandwidth: BandwidthType.fromValue(reader.readBits(1)),
      preDeEmphBypass: reader.readBool(),
      sign: reader.readBool(),
      txAtMedPower: reader.readBool(),
      txDisable: reader.readBool(),
      fixedFreq: reader.readBool(),
      fixedBandwidth: reader.readBool(),
      fixedTxPower: reader.readBool(),
      mute: reader.readBool(), // _pad
      pad: reader.readBits(4),
      nameStr: reader.readString(10),
    );

    return RfChDMR(
      channelId: rfCh.channelId,
      txMod: rfCh.txMod,
      txFreq: rfCh.txFreq,
      rxMod: rfCh.rxMod,
      rxFreq: rfCh.rxFreq,
      txSubAudio: rfCh.txSubAudio,
      rxSubAudio: rfCh.rxSubAudio,
      scan: rfCh.scan,
      txAtMaxPower: rfCh.txAtMaxPower,
      talkAround: rfCh.talkAround,
      bandwidth: rfCh.bandwidth,
      preDeEmphBypass: rfCh.preDeEmphBypass,
      sign: rfCh.sign,
      txAtMedPower: rfCh.txAtMedPower,
      txDisable: rfCh.txDisable,
      fixedFreq: rfCh.fixedFreq,
      fixedBandwidth: rfCh.fixedBandwidth,
      fixedTxPower: rfCh.fixedTxPower,
      mute: rfCh.mute,
      nameStr: rfCh.nameStr,
      txColor: reader.readBits(4),
      rxColor: reader.readBits(4),
      slot: reader.readBits(1),
    );
  }

  @override
  Uint8List toBytes() {
    final writer = BitBufferWriter();
    final scale = Scale(1e-6, 6);
    final subAudioMap = SubAudioMap();

    writer.writeBits(0, 8); // reply_status
    writer.writeBits(channelId, 8);
    writer.writeBits(txMod.value, 2);
    writer.writeBits(scale.back(txFreq), 30);
    writer.writeBits(rxMod.value, 2);
    writer.writeBits(scale.back(rxFreq), 30);
    writer.writeBits(subAudioMap.back(txSubAudio), 16);
    writer.writeBits(subAudioMap.back(rxSubAudio), 16);
    writer.writeBool(scan);
    writer.writeBool(txAtMaxPower);
    writer.writeBool(talkAround);
    writer.writeBits(bandwidth.value, 1);
    writer.writeBool(preDeEmphBypass);
    writer.writeBool(sign);
    writer.writeBool(txAtMedPower);
    writer.writeBool(txDisable);
    writer.writeBool(fixedFreq);
    writer.writeBool(fixedBandwidth);
    writer.writeBool(fixedTxPower);
    writer.writeBool(mute);
    writer.writeBits(0, 4); // _pad
    writer.writeString(nameStr, 10);
    writer.writeBits(txColor, 4);
    writer.writeBits(rxColor, 4);
    writer.writeBits(slot, 1);
    writer.writeBits(0, 7); // _pad2

    return writer.toBytes();
  }

  @override
  Map<String, dynamic> toMap() {
    return {
      ...super.toMap(),
      'txColor': txColor,
      'rxColor': rxColor,
      'slot': slot,
    };
  }
}

class ReadRFChReplyBody {
  final ReplyStatus replyStatus;
  final dynamic rfCh; // RfCh, RfChDMR, or null

  ReadRFChReplyBody({required this.replyStatus, required this.rfCh});

  factory ReadRFChReplyBody.fromBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError('Insufficient bytes for ReadRFChReplyBody');
    }

    final reader = BitBufferReader(bytes);
    final replyStatus = ReplyStatus.fromByte(reader.readBits(8));

    if (replyStatus != ReplyStatus.success) {
      return ReadRFChReplyBody(replyStatus: replyStatus, rfCh: null);
    }

    final remainingBytes = bytes.sublist(1);
    if (remainingBytes.length == 25) {
      return ReadRFChReplyBody(
        replyStatus: replyStatus,
        rfCh: RfChannel.fromBytes(bytes),
      );
    } else if (remainingBytes.length == 27) {
      return ReadRFChReplyBody(
        replyStatus: replyStatus,
        rfCh: RfChDMR.fromBytes(bytes),
      );
    } else {
      throw ArgumentError('Invalid rf_ch size: ${remainingBytes.length} bytes');
    }
  }

  Map<String, dynamic> toMap() {
    return {'replyStatus': replyStatus.name, 'rfCh': rfCh?.toMap()};
  }
}

class RfChFactory {
  static dynamic fromBytes(Uint8List bytes) {
    return ReadRFChReplyBody.fromBytes(bytes).rfCh;
  }
}

class GetChannelBody {
  final int channelId;

  GetChannelBody({required this.channelId});

  factory GetChannelBody.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);
    final chanId = reader.readBits(8);
    return GetChannelBody(channelId: chanId);
  }

  Uint8List toBytes() {
    final writer = BitBufferWriter();
    writer.writeBits(channelId, 8);
    return writer.toBytes();
  }

  Map<String, dynamic> toMap() {
    return {'channelId': channelId};
  }
}

class RfChannelReplyBody {
  final ReplyStatus status;
  final RfChannel channel;

  RfChannelReplyBody({required this.status, required this.channel});

  factory RfChannelReplyBody.fromBytes(List<int> response) {
    if (response.length < 4) {
      throw FormatException("Invalid reply length");
    }

    final statusByte = response[0];
    final status = ReplyStatus.fromByte(statusByte);
    final channelBytes = response.sublist(1);
    final chan = RfChannel.fromBytes(Uint8List.fromList(channelBytes));

    return RfChannelReplyBody(status: status, channel: chan);
  }
}
