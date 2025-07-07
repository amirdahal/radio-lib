import 'dart:typed_data';

import 'package:radio/src/internal/bit_buffer.dart';
import 'package:radio/src/internal/reply_status.dart';

enum PacketFormat { bss, aprs }

PacketFormat packetFormatFromIndex(int index) => PacketFormat.values[index];
int packetFormatToIndex(PacketFormat format) => format.index;

class AprsSetting {
  final int maxFwdTimes;
  final int timeToLive;
  final bool pttReleaseSendLocation;
  final bool pttReleaseSendIdInfo;
  final bool pttReleaseSendBssUserId;
  bool shouldShareLocation;
  bool sendPwrVoltage;
  final PacketFormat packetFormat;
  final bool allowPositionCheck;
  int aprsSsid;
  int locationShareInterval;
  final int bssUserId;
  final String pttReleaseIdInfo;
  String beaconMessage;
  final String aprsSymbol;
  String aprsCallsign;

  AprsSetting({
    required this.maxFwdTimes,
    required this.timeToLive,
    required this.pttReleaseSendLocation,
    required this.pttReleaseSendIdInfo,
    required this.pttReleaseSendBssUserId,
    required this.shouldShareLocation,
    required this.sendPwrVoltage,
    required this.packetFormat,
    required this.allowPositionCheck,
    required this.aprsSsid,
    required this.locationShareInterval,
    required this.bssUserId,
    required this.pttReleaseIdInfo,
    required this.beaconMessage,
    required this.aprsSymbol,
    required this.aprsCallsign,
  });

  factory AprsSetting.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);

    final maxFwdTimes = reader.readBits(4);
    final timeToLive = reader.readBits(4);
    final pttReleaseSendLocation = reader.readBool();
    final pttReleaseSendIdInfo = reader.readBool();
    final pttReleaseSendBssUserId = reader.readBool();
    final shouldShareLocation = reader.readBool();
    final sendPwrVoltage = reader.readBool();
    final packetFormat = packetFormatFromIndex(reader.readBits(1));
    final allowPositionCheck = reader.readBool();
    reader.readBits(1); // _pad
    final aprsSsid = reader.readBits(4);
    reader.readBits(4); // _pad2
    final locationShareInterval = reader.readBits(8) * 10;
    final bssUserIdLower = reader.readBits(16);
    final bssUserIdUpper = reader.readBits(16);
    final bssUserId = (bssUserIdUpper << 16) | bssUserIdLower;
    final pttReleaseIdInfo = reader.readString(12);
    final beaconMessage = reader.readString(18);
    final aprsSymbol = reader.readString(2);
    final aprsCallsign = reader.readString(6);

    return AprsSetting(
      maxFwdTimes: maxFwdTimes,
      timeToLive: timeToLive,
      pttReleaseSendLocation: pttReleaseSendLocation,
      pttReleaseSendIdInfo: pttReleaseSendIdInfo,
      pttReleaseSendBssUserId: pttReleaseSendBssUserId,
      shouldShareLocation: shouldShareLocation,
      sendPwrVoltage: sendPwrVoltage,
      packetFormat: packetFormat,
      allowPositionCheck: allowPositionCheck,
      aprsSsid: aprsSsid,
      locationShareInterval: locationShareInterval,
      bssUserId: bssUserId,
      pttReleaseIdInfo: pttReleaseIdInfo,
      beaconMessage: beaconMessage,
      aprsSymbol: aprsSymbol,
      aprsCallsign: aprsCallsign,
    );
  }

  Uint8List toBytes() {
    final writer = BitBufferWriter();

    writer.writeBits(maxFwdTimes, 4);
    writer.writeBits(timeToLive, 4);
    writer.writeBool(pttReleaseSendLocation);
    writer.writeBool(pttReleaseSendIdInfo);
    writer.writeBool(pttReleaseSendBssUserId);
    writer.writeBool(shouldShareLocation);
    writer.writeBool(sendPwrVoltage);
    writer.writeBits(packetFormatToIndex(packetFormat), 1);
    writer.writeBool(allowPositionCheck);
    writer.writeBits(0, 1); // _pad
    writer.writeBits(aprsSsid, 4);
    writer.writeBits(0, 4); // _pad2
    writer.writeBits(locationShareInterval ~/ 10, 8);

    final bssUserIdLower = bssUserId & 0xFFFFFFFF;
    final bssUserIdUpper = (bssUserId >> 16) & 0xFFFFFFFF;
    writer.writeBits(bssUserIdLower, 16);
    writer.writeBits(bssUserIdUpper, 16);

    writer.writeString(pttReleaseIdInfo, 12);
    writer.writeString(beaconMessage, 18);
    writer.writeString(aprsSymbol, 2);
    writer.writeString(aprsCallsign, 6);

    return writer.toBytes();
  }

  Map<String, dynamic> toMap() => {
    'maxFwdTimes': maxFwdTimes,
    'timeToLive': timeToLive,
    'pttReleaseSendLocation': pttReleaseSendLocation,
    'pttReleaseSendIdInfo': pttReleaseSendIdInfo,
    'pttReleaseSendBssUserId': pttReleaseSendBssUserId,
    'shouldShareLocation': shouldShareLocation,
    'sendPwrVoltage': sendPwrVoltage,
    'packetFormat': packetFormat.name,
    'allowPositionCheck': allowPositionCheck,
    'aprsSsid': aprsSsid,
    'locationShareInterval': locationShareInterval,
    'bssUserId': bssUserId,
    'pttReleaseIdInfo': pttReleaseIdInfo,
    'beaconMessage': beaconMessage,
    'aprsSymbol': aprsSymbol,
    'aprsCallsign': aprsCallsign,
  };

  AprsSetting copyWith() {
    return AprsSetting(
      maxFwdTimes: maxFwdTimes,
      timeToLive: timeToLive,
      pttReleaseSendLocation: pttReleaseSendLocation,
      pttReleaseSendIdInfo: pttReleaseSendIdInfo,
      pttReleaseSendBssUserId: pttReleaseSendBssUserId,
      shouldShareLocation: shouldShareLocation,
      sendPwrVoltage: sendPwrVoltage,
      packetFormat: packetFormat,
      allowPositionCheck: allowPositionCheck,
      aprsSsid: aprsSsid,
      locationShareInterval: locationShareInterval,
      bssUserId: bssUserId,
      pttReleaseIdInfo: pttReleaseIdInfo,
      beaconMessage: beaconMessage,
      aprsSymbol: aprsSymbol,
      aprsCallsign: aprsCallsign,
    );
  }
}

class AprsReplyBody {
  final ReplyStatus status;
  final AprsSetting setting;

  AprsReplyBody({required this.status, required this.setting});

  factory AprsReplyBody.fromBytes(List<int> response) {
    if (response.length < 4) {
      throw FormatException("Invalid reply length");
    }

    final statusByte = response[0];
    final status = ReplyStatus.fromByte(statusByte);
    final settingBytes = response.sublist(1);
    final setting = AprsSetting.fromBytes(Uint8List.fromList(settingBytes));

    return AprsReplyBody(status: status, setting: setting);
  }
}
