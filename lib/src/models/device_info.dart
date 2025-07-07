import 'dart:typed_data';
import 'package:radio/src/internal/bit_buffer.dart';
import 'package:radio/src/internal/reply_status.dart';

class DeviceInfo {
  final int vendorId;
  final int productId;
  final int hardwareVersion;
  final int firmwareVersion;
  final bool supportsRadio;
  final bool supportsMediumPower;
  final bool fixedLocSpeakerVolume;
  final bool hasSpeaker;
  final bool hasHandMicrophoneSpeaker;
  final int regionCount;
  final bool supportsNoaa;
  final bool supportsGmrs;
  final bool supportsVfo;
  final bool supportsDmr;
  final bool notSupportSoftPowerCtrl;
  final int channelCount;
  final int frequencyRangeCount;

  DeviceInfo({
    required this.vendorId,
    required this.productId,
    required this.hardwareVersion,
    required this.firmwareVersion,
    required this.supportsRadio,
    required this.supportsMediumPower,
    required this.fixedLocSpeakerVolume,
    required this.hasSpeaker,
    required this.hasHandMicrophoneSpeaker,
    required this.regionCount,
    required this.supportsNoaa,
    required this.supportsGmrs,
    required this.supportsVfo,
    required this.supportsDmr,
    required this.notSupportSoftPowerCtrl,
    required this.channelCount,
    required this.frequencyRangeCount,
  });

  Map<String, dynamic> toMap() {
    return {
      'vendorId': vendorId,
      'productId': productId,
      'hardwareVersion': hardwareVersion,
      'firmwareVersion': firmwareVersion,
      'supportsRadio': supportsRadio,
      'supportsMediumPower': supportsMediumPower,
      'fixedLocationSpeakerVolume': fixedLocSpeakerVolume,
      'hasSpeaker': hasSpeaker,
      'hasHandMicrophoneSpeaker': hasHandMicrophoneSpeaker,
      'regionCount': regionCount,
      'supportsNoaa': supportsNoaa,
      'supportsGmrs': supportsGmrs,
      'supportsVfo': supportsVfo,
      'supportsDmr': supportsDmr,
      'supportsSoftwarePowerControl': notSupportSoftPowerCtrl,
      'channelCount': channelCount,
      'frequencyRangeCount': frequencyRangeCount,
    };
  }

  factory DeviceInfo.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes.sublist(1));

    return DeviceInfo(
      vendorId: reader.readBits(8),
      productId: reader.readBits(16),
      hardwareVersion: reader.readBits(8),
      firmwareVersion: reader.readBits(16),
      supportsRadio: reader.readBool(),
      supportsMediumPower: reader.readBool(),
      fixedLocSpeakerVolume: reader.readBool(),
      notSupportSoftPowerCtrl: reader.readBool(),
      hasSpeaker: !reader.readBool(), // Invert have_no_speaker
      hasHandMicrophoneSpeaker: reader.readBool(),
      regionCount: reader.readBits(6), // 6 bits
      supportsNoaa: reader.readBool(),
      supportsGmrs: reader.readBool(),
      supportsVfo: reader.readBool(),
      supportsDmr: reader.readBool(),
      channelCount: reader.readBits(8),
      frequencyRangeCount: (bytes[10] >> 4) & 0x0F, // Bits 4-7 of byte 10
    );
  }
}

class DeviceInfoReplyBody {
  final ReplyStatus status;
  final DeviceInfo deviceInfo;

  DeviceInfoReplyBody({required this.status, required this.deviceInfo});

  factory DeviceInfoReplyBody.fromBytes(List<int> response) {
    if (response.length < 4) {
      throw FormatException("Invalid reply length");
    }

    final statusByte = response[0];
    final status = ReplyStatus.fromByte(statusByte);
    final info = DeviceInfo.fromBytes(Uint8List.fromList(response));

    return DeviceInfoReplyBody(status: status, deviceInfo: info);
  }
}
