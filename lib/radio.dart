library;

import 'package:flutter_blue_plus_windows/flutter_blue_plus_windows.dart';
import 'package:radio/src/internal/ax25_codec.dart';
import 'package:radio/src/internal/event_handler.dart';
import 'package:radio/src/internal/reply_body.dart';
import 'package:radio/src/internal/reply_status.dart';
import 'package:radio/src/models/aprs_setting.dart';
import 'package:radio/src/models/device_info.dart';
import 'package:radio/src/models/position.dart';
import 'package:radio/src/models/power_status.dart';
import 'package:radio/src/models/radio_setting.dart';
import 'package:radio/src/models/rfchannel.dart';
import 'package:radio/src/models/status.dart';
import 'package:radio/src/public.dart';

import 'src/radio_service.dart';

export 'src/internal/reply_status.dart' show ReplyStatus;
export 'src/models/aprs_setting.dart' show AprsSetting, PacketFormat;
export 'src/models/device_info.dart' show DeviceInfo;
export 'src/models/position.dart' show Position;
export 'src/models/power_status.dart' show PowerStatusType;
export 'src/models/radio_setting.dart' hide SettingReplyBody;
export 'src/models/rfchannel.dart'
    show RfChannel, ModulationType, BandwidthType;
export 'src/models/status.dart';
export 'src/public.dart' hide AprsPacket;

class Radio {
  final BluetoothDevice _device;
  late final RadioService _service;

  late RadioSetting radioSetting;
  late AprsSetting aprsSetting;
  late DeviceInfo deviceInfo;
  late List<RfChannel> channels;
  late Status status;

  final Ax25Codec _codec = Ax25Codec();

  late final void Function(RadioEvents eventType, dynamic data) _eventCallback;

  Radio(this._device) {
    _service = RadioService(_device);
  }

  Future<void> connect() async {
    await _service.connect();
    await _initialize();
  }

  void _listenToMessages(Radio radio) {
    _service.incomingMessages.listen((message) {
      decodeMessage(message, _eventCallback, radio);
    });
  }

  Future<dynamic> powerStatus(PowerStatusType powerStatusType) async {
    return await _service.getPowerStatus(powerStatusType);
  }

  Future<int> batteryLevel() async {
    return await _service.getPowerStatus(PowerStatusType.batteryLevel);
  }

  Future<int> batteryLevelAsPercentage() async {
    return await _service.getPowerStatus(
      PowerStatusType.batteryLevelAsPercentage,
    );
  }

  Future<int> rcBatteryLevel() async {
    return await _service.getPowerStatus(PowerStatusType.rcbatteryLevel);
  }

  Future<double> batteryVoltage() async {
    BatteryVoltageStatus btVoltage = await _service.getPowerStatus(
      PowerStatusType.batteryVoltage,
    );
    return btVoltage.batteryVoltage;
  }

  Future<Position?> position() async {
    return await _service.getPosition();
  }

  Future<void> _initialize() async {
    deviceInfo = await _service.readDeviceInfo();
    radioSetting = await _service.readRadioSettings();
    aprsSetting = await _service.readAprsSettings();
    channels = await _service.readChannels(deviceInfo.channelCount);
    status = await _service.readRadioStatus();
  }

  Future<ReplyStatus> setRadioSettings(RadioSetting setting) async {
    WriteRadioReplyBody reply = await _service.writeRadioSetting(setting);
    if (reply.status == ReplyStatus.success) {
      radioSetting = setting;
    }
    // await _service.readRadioSettings();
    // _eventCallback(RadioEvents.radioSettingChanged, radioSetting);
    // print("Setting update: ${reply.status}");
    return reply.status;
  }

  Future<ReplyStatus> setAprsSettings(AprsSetting setting) async {
    WriteRadioReplyBody reply = await _service.writeAprsSetting(setting);
    if (reply.status == ReplyStatus.success) {
      aprsSetting = setting;
    }
    _eventCallback(RadioEvents.aprsSettingChanged, aprsSetting);
    return reply.status;
  }

  Future<ReplyStatus> setChannel(RfChannel channel) async {
    WriteRadioReplyBody reply = await _service.writeChannel(channel);
    if (reply.status == ReplyStatus.success) {
      int index = channels.indexWhere(
        (ch) => ch.channelId == channel.channelId,
      );
      channels[index] = channel;
    }
    return reply.status;
  }

  Future<void> setPosition(Position position) async {
    await _service.writePosition(position);
  }

  int _getAprsChannel() {
    return channels
            .firstWhere((ch) => ch.nameStr.toLowerCase() == "aprs")
            .channelId |
        3;
  }

  Future<void> sendMessage({
    required String recipient,
    required String message,
    required int messageId,
    String destCall = "APN000",
    int? aprsChannelId,
  }) async {
    var callsign = aprsSetting.aprsCallsign;
    var ssid = aprsSetting.aprsSsid;

    if (callsign.isEmpty || ssid.isNaN || ssid.isNegative) {
      throw UnsupportedError("Please verify your APRS callsign and ssid");
    }

    var srcCall = '$callsign-$ssid';

    var ax25Packet = _codec.buildAprsMessage(
      destCall: destCall,
      srcCall: srcCall,
      digipeaters: ["WIDE1-1", "WIDE2-1"],
      recipient: recipient,
      message: '$message{$messageId',
    );

    await _service.sendTncData(ax25Packet, aprsChannelId ?? _getAprsChannel());
  }

  Future<void> addEventHandler(
    void Function(RadioEvents eventType, dynamic data) callback,
  ) async {
    _eventCallback = callback;
    _listenToMessages(this);
    await _service.enableNotification();
  }

  Future<bool> dispose() async {
    bool disconnected = await _service.dispose();
    if (disconnected) {
      _eventCallback(RadioEvents.deviceDisconnected, null);
      return true;
    }
    return false;
  }
}
