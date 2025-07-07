import 'dart:typed_data';
import 'package:radio/src/internal/bit_buffer.dart';
import '../internal/reply_status.dart';

class RadioSetting {
  int channelA;
  int channelB;
  bool scan;
  final int aghfpCallMode;
  int doubleChannel;
  int squelchLevel;
  final bool tailElim;
  bool autoRelayEn;
  final bool autoPowerOn;
  final bool keepAghfpLink;
  final int micGain;
  final int txHoldTime;
  final int txTimeLimit;
  final int localSpeaker;
  final int btMicGain;
  final bool adaptiveResponse;
  final bool disTone;
  bool powerSavingMode;
  final int autoPowerOff;
  int autoShareLocCh;
  final int hmSpeaker;
  final int positioningSystem;
  final int timeOffset;
  final bool useFreqRange2;
  final bool pttLock;
  final bool leadingSyncBitEn;
  final bool pairingAtPowerOn;
  final int screenTimeout;
  final int vfoX;
  final bool imperialUnit;
  final int wxMode;
  final int noaaCh;
  final int vfolTxPowerX;
  final int vfo2TxPowerX;
  final bool disDigitalMute;
  final bool signalingEccEn;
  final bool chDataLock;
  final int vfo1ModFreqX;
  final int vfo2ModFreqX;

  RadioSetting({
    required this.channelA,
    required this.channelB,
    required this.scan,
    required this.aghfpCallMode,
    required this.doubleChannel,
    required this.squelchLevel,
    required this.tailElim,
    required this.autoRelayEn,
    required this.autoPowerOn,
    required this.keepAghfpLink,
    required this.micGain,
    required this.txHoldTime,
    required this.txTimeLimit,
    required this.localSpeaker,
    required this.btMicGain,
    required this.adaptiveResponse,
    required this.disTone,
    required this.powerSavingMode,
    required this.autoPowerOff,
    required this.autoShareLocCh,
    required this.hmSpeaker,
    required this.positioningSystem,
    required this.timeOffset,
    required this.useFreqRange2,
    required this.pttLock,
    required this.leadingSyncBitEn,
    required this.pairingAtPowerOn,
    required this.screenTimeout,
    required this.vfoX,
    required this.imperialUnit,
    required this.wxMode,
    required this.noaaCh,
    required this.vfolTxPowerX,
    required this.vfo2TxPowerX,
    required this.disDigitalMute,
    required this.signalingEccEn,
    required this.chDataLock,
    required this.vfo1ModFreqX,
    required this.vfo2ModFreqX,
  });

  Uint8List toBytes() {
    final writer = BitBufferWriter();

    // First byte (bits 0-7)
    writer.writeBits(
      channelA & 0x0F,
      4,
    ); // lower 4 bits of channelA (13 = 1101)
    writer.writeBits(
      channelB & 0x0F,
      4,
    ); // lower 4 bits of channelB (13 = 1101)
    // 1101 1101 = 0xDD (221) - matches first byte

    // Second byte (bits 8-15)
    writer.writeBool(scan); // false (0)
    writer.writeBits(aghfpCallMode, 1); // 1
    writer.writeBits(doubleChannel, 2); // 0
    writer.writeBits(squelchLevel, 4); // 5 (0101)
    // 0 1 00 0101 = 01000101 = 0x45 (69) - matches second byte

    // Third byte (bits 16-23)
    writer.writeBool(tailElim); // true (1)
    writer.writeBool(autoRelayEn); // false (0)
    writer.writeBool(autoPowerOn); // true (1)
    writer.writeBool(keepAghfpLink); // false (0)
    writer.writeBits(micGain, 3); // 3 (011)

    // Fourth byte (bits 24-31)
    writer.writeBits(txHoldTime, 4); // 7 (0111)
    writer.writeBits(txTimeLimit, 5); // 10 (01010)
    writer.writeBits(localSpeaker, 2); // 1 (01)
    writer.writeBits(btMicGain, 3); // 4 (100)
    writer.writeBool(adaptiveResponse); // true (1)
    writer.writeBool(disTone); // false (0)

    writer.writeBool(powerSavingMode); // true (1)
    writer.writeBits(autoPowerOff, 3); // 4 (100)
    writer.writeBits(autoShareLocCh, 5); // 0 (00000)

    // Continue with remaining fields...
    writer.writeBits(hmSpeaker, 2);
    writer.writeBits(positioningSystem, 4);
    writer.writeBits(timeOffset, 6);
    writer.writeBool(useFreqRange2);
    writer.writeBool(pttLock);
    writer.writeBool(leadingSyncBitEn);
    writer.writeBool(pairingAtPowerOn);
    writer.writeBits(screenTimeout, 5);
    writer.writeBits(vfoX, 2);
    writer.writeBool(imperialUnit);
    writer.writeBits(channelA >> 4, 4);
    writer.writeBits(channelB >> 4, 4);
    writer.writeBits(wxMode, 2);
    writer.writeBits(noaaCh, 4);
    writer.writeBits(vfolTxPowerX, 2);
    writer.writeBits(vfo2TxPowerX, 2);
    writer.writeBool(disDigitalMute);
    writer.writeBool(signalingEccEn);
    writer.writeBool(chDataLock);
    writer.writeBits(0, 3); // padding
    writer.writeBits(vfo1ModFreqX, 32);
    writer.writeBits(vfo2ModFreqX, 32);

    return writer.toBytes();
  }

  factory RadioSetting.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);

    final lowA = reader.readBits(4);
    final lowB = reader.readBits(4);
    final scan = reader.readBool();
    final aghfpCallMode = reader.readBits(1);
    final doubleChannel = reader.readBits(2);
    final squelchLevel = reader.readBits(4);
    final tailElim = reader.readBool();
    final autoRelayEn = reader.readBool();
    final autoPowerOn = reader.readBool();
    final keepAghfpLink = reader.readBool();
    final micGain = reader.readBits(3);
    final txHoldTime = reader.readBits(4);
    final txTimeLimit = reader.readBits(5);
    final localSpeaker = reader.readBits(2);
    final btMicGain = reader.readBits(3);
    final adaptiveResponse = reader.readBool();
    final disTone = reader.readBool();
    final powerSavingMode = reader.readBool();
    final autoPowerOff = reader.readBits(3);
    final autoShareLocCh = reader.readBits(5);
    final hmSpeaker = reader.readBits(2);
    final positioningSystem = reader.readBits(4);
    final timeOffset = reader.readBits(6);
    final useFreqRange2 = reader.readBool();
    final pttLock = reader.readBool();
    final leadingSyncBitEn = reader.readBool();
    final pairingAtPowerOn = reader.readBool();
    final screenTimeout = reader.readBits(5);
    final vfoX = reader.readBits(2);
    final imperialUnit = reader.readBool();
    final highA = reader.readBits(4);
    final highB = reader.readBits(4);
    final wxMode = reader.readBits(2);
    final noaaCh = reader.readBits(4);
    final vfolTxPowerX = reader.readBits(2);
    final vfo2TxPowerX = reader.readBits(2);
    final disDigitalMute = reader.readBool();
    final signalingEccEn = reader.readBool();
    final chDataLock = reader.readBool();
    reader.readBits(3); // _pad: skip 3 bits (always 0)
    final vfo1ModFreqX = reader.readBits(32);
    final vfo2ModFreqX = reader.readBits(32);

    return RadioSetting(
      channelA: (highA << 4) | lowA,
      channelB: (highB << 4) | lowB,
      scan: scan,
      aghfpCallMode: aghfpCallMode,
      doubleChannel: doubleChannel,
      squelchLevel: squelchLevel,
      tailElim: tailElim,
      autoRelayEn: autoRelayEn,
      autoPowerOn: autoPowerOn,
      keepAghfpLink: keepAghfpLink,
      micGain: micGain,
      txHoldTime: txHoldTime,
      txTimeLimit: txTimeLimit,
      localSpeaker: localSpeaker,
      btMicGain: btMicGain,
      adaptiveResponse: adaptiveResponse,
      disTone: disTone,
      powerSavingMode: powerSavingMode,
      autoPowerOff: autoPowerOff,
      autoShareLocCh: autoShareLocCh,
      hmSpeaker: hmSpeaker,
      positioningSystem: positioningSystem,
      timeOffset: timeOffset,
      useFreqRange2: useFreqRange2,
      pttLock: pttLock,
      leadingSyncBitEn: leadingSyncBitEn,
      pairingAtPowerOn: pairingAtPowerOn,
      screenTimeout: screenTimeout,
      vfoX: vfoX,
      imperialUnit: imperialUnit,
      wxMode: wxMode,
      noaaCh: noaaCh,
      vfolTxPowerX: vfolTxPowerX,
      vfo2TxPowerX: vfo2TxPowerX,
      disDigitalMute: disDigitalMute,
      signalingEccEn: signalingEccEn,
      chDataLock: chDataLock,
      vfo1ModFreqX: vfo1ModFreqX,
      vfo2ModFreqX: vfo2ModFreqX,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'channelA': channelA,
      'channelB': channelB,
      'scan': scan,
      'aghfpCallMode': aghfpCallMode,
      'doubleChannel': doubleChannel,
      'squelchLevel': squelchLevel,
      'tailElim': tailElim,
      'autoRelayEn': autoRelayEn,
      'autoPowerOn': autoPowerOn,
      'keepAghfpLink': keepAghfpLink,
      'micGain': micGain,
      'txHoldTime': txHoldTime,
      'txTimeLimit': txTimeLimit,
      'localSpeaker': localSpeaker,
      'btMicGain': btMicGain,
      'adaptiveResponse': adaptiveResponse,
      'disTone': disTone,
      'powerSavingMode': powerSavingMode,
      'autoPowerOff': autoPowerOff,
      'autoShareLocCh': autoShareLocCh,
      'hmSpeaker': hmSpeaker,
      'positioningSystem': positioningSystem,
      'timeOffset': timeOffset,
      'useFreqRange2': useFreqRange2,
      'pttLock': pttLock,
      'leadingSyncBitEn': leadingSyncBitEn,
      'pairingAtPowerOn': pairingAtPowerOn,
      'screenTimeout': screenTimeout,
      'vfoX': vfoX,
      'imperialUnit': imperialUnit,
      'wxMode': wxMode,
      'noaaCh': noaaCh,
      'vfolTxPowerX': vfolTxPowerX,
      'vfo2TxPowerX': vfo2TxPowerX,
      'disDigitalMute': disDigitalMute,
      'signalingEccEn': signalingEccEn,
      'chDataLock': chDataLock,
      'vfo1ModFreqX': vfo1ModFreqX,
      'vfo2ModFreqX': vfo2ModFreqX,
    };
  }

  RadioSetting copyWith() {
    return RadioSetting(
      channelA: channelA,
      channelB: channelB,
      scan: scan,
      aghfpCallMode: aghfpCallMode,
      doubleChannel: doubleChannel,
      squelchLevel: squelchLevel,
      tailElim: tailElim,
      autoRelayEn: autoRelayEn,
      autoPowerOn: autoPowerOn,
      keepAghfpLink: keepAghfpLink,
      micGain: micGain,
      txHoldTime: txHoldTime,
      txTimeLimit: txTimeLimit,
      localSpeaker: localSpeaker,
      btMicGain: btMicGain,
      adaptiveResponse: adaptiveResponse,
      disTone: disTone,
      powerSavingMode: powerSavingMode,
      autoPowerOff: autoPowerOff,
      autoShareLocCh: autoShareLocCh,
      hmSpeaker: hmSpeaker,
      positioningSystem: positioningSystem,
      timeOffset: timeOffset,
      useFreqRange2: useFreqRange2,
      pttLock: pttLock,
      leadingSyncBitEn: leadingSyncBitEn,
      pairingAtPowerOn: pairingAtPowerOn,
      screenTimeout: screenTimeout,
      vfoX: vfoX,
      imperialUnit: imperialUnit,
      wxMode: wxMode,
      noaaCh: noaaCh,
      vfolTxPowerX: vfolTxPowerX,
      vfo2TxPowerX: vfo2TxPowerX,
      disDigitalMute: disDigitalMute,
      signalingEccEn: signalingEccEn,
      chDataLock: chDataLock,
      vfo1ModFreqX: vfo1ModFreqX,
      vfo2ModFreqX: vfo2ModFreqX,
    );
  }
}

class SettingReplyBody {
  final ReplyStatus status;
  final RadioSetting setting;

  SettingReplyBody({required this.status, required this.setting});

  factory SettingReplyBody.fromBytes(List<int> response) {
    if (response.length < 4) {
      throw FormatException("Invalid reply length");
    }

    final statusByte = response[0];
    final status = ReplyStatus.fromByte(statusByte);
    final settingBytes = response.sublist(1);
    final setting = RadioSetting.fromBytes(Uint8List.fromList(settingBytes));

    return SettingReplyBody(status: status, setting: setting);
  }
}
