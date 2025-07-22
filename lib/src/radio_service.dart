import 'dart:typed_data';

import 'package:flutter_blue_plus_windows/flutter_blue_plus_windows.dart';
import 'package:radio/radio.dart';
import 'package:radio/src/internal/reply_body.dart';
import 'package:radio/src/models/aprs_setting.dart';
import 'package:radio/src/models/device_info.dart';
import 'package:radio/src/models/notification.dart';
import 'package:radio/src/models/power_status.dart';
import 'package:radio/src/models/rfchannel.dart';
import 'package:radio/src/models/tnc_data_fragment.dart';

import 'ble_comm.dart';
import 'internal/command.dart';
import 'models/message.dart';
import 'models/position.dart';
import 'models/radio_setting.dart';

class RadioService {
  final BluetoothDevice device;
  late final BLEComm _ble;

  RadioService(this.device) {
    _ble = BLEComm(device);
  }

  Stream<Message> get incomingMessages => _ble.messageStream;

  Future<void> connect() => _ble.connect();

  Future<void> enableNotification() async {
    RegisterNotificationBody regBody = RegisterNotificationBody(
      eventType: RadioEvent.htStatusChanged,
    );

    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.registerNotification,
      body: regBody.toBytes(),
    );

    await _ble.sendRequest(request, (bytes) => print);
  }

  Future<DeviceInfo> readDeviceInfo() async {
    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.getDeviceInfo,
      body: Uint8List.fromList([3]),
    );

    DeviceInfoReplyBody deviceInfoReplyBody = await _ble.sendRequest(
      request,
      DeviceInfoReplyBody.fromBytes,
    );
    return deviceInfoReplyBody.deviceInfo;
  }

  Future<RadioSetting> readRadioSettings() async {
    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.readSettings,
    );

    SettingReplyBody settingReplyBody = await _ble.sendRequest(
      request,
      SettingReplyBody.fromBytes,
    );
    return settingReplyBody.setting;
  }

  Future<AprsSetting> readAprsSettings() async {
    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.readBssSetting,
    );

    AprsReplyBody aprsReplyBody = await _ble.sendRequest(
      request,
      AprsReplyBody.fromBytes,
    );
    return aprsReplyBody.setting;
  }

  Future<List<RfChannel>> readChannels(int channelCount) async {
    List<RfChannel> channels = [];
    try {
      for (var i = 0; i < channelCount; i++) {
        final request = Message.withCommandEnum(
          commandGroup: CommandGroup.basic,
          isReply: false,
          command: BasicCommand.getChannel,
          body: GetChannelBody(channelId: i).toBytes(),
        );

        RfChannelReplyBody channelReplyBody = await _ble.sendRequest(
          request,
          RfChannelReplyBody.fromBytes,
        );
        if (channelReplyBody.status == ReplyStatus.success) {
          channels.add(channelReplyBody.channel);
        }
      }
    } catch (e) {
      print(e);
    }

    return channels;
  }

  Future<Position?> getPosition() async {
    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.getPosition,
    );

    PositionReplyBody positionReplyBody = await _ble.sendRequest(
      request,
      PositionReplyBody.fromBytes,
    );
    if (positionReplyBody.status == ReplyStatus.success) {
      return positionReplyBody.position;
    }
    return null;
  }

  Future<Status> readRadioStatus() async {
    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.readHtStatus,
    );

    StatusReplyBody statusReplyBody = await _ble.sendRequest(
      request,
      StatusReplyBody.fromBytes,
    );
    return statusReplyBody.radioStatus;
  }

  Future<WriteRadioReplyBody> writeRadioSetting(RadioSetting setting) async {
    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.writeSettings,
      body: setting.toBytes(),
    );

    return await _ble.sendRequest(request, WriteRadioReplyBody.fromBytes);
  }

  Future<WriteRadioReplyBody> writeAprsSetting(AprsSetting setting) async {
    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.writeBssSetting,
      body: setting.toBytes(),
    );

    return await _ble.sendRequest(request, WriteRadioReplyBody.fromBytes);
  }

  Future<WriteRadioReplyBody> writeChannel(RfChannel channel) async {
    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.writeChannel,
      body: channel.toBytes(),
    );

    return await _ble.sendRequest(request, WriteRadioReplyBody.fromBytes);
  }

  Future<void> writePosition(Position position) async {
    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.setPosition,
      body: position.toBytes(),
    );

    await _ble.sendRequest(request, (bytes) {
      print("Set position bytes: $bytes");
    });
  }

  Future<void> sendTncData(Uint8List ax25Packet, int aprsChannel) async {
    final fragments = TncDataFragment.fragmentTncData(
      ax25Packet: ax25Packet,
      withChannelId: true,
      maxDataLength: 50,
      channelId: aprsChannel,
    );

    for (var fragment in fragments) {
      Message message = Message.withCommandEnum(
        commandGroup: CommandGroup.basic,
        command: BasicCommand.sendHTData,
        isReply: false,
        body: fragment,
      );

      await _ble.sendRequest(message, (reply) {});
    }
  }

  Future<dynamic> getPowerStatus(PowerStatusType powerStatusType) async {
    final request = Message.withCommandEnum(
      commandGroup: CommandGroup.basic,
      isReply: false,
      command: BasicCommand.readStatus,
      body: ReadPowerStatusBody(powerStatusType).toBytes(),
    );

    PowerStatusReplyBody powerStatusReplyBody = await _ble.sendRequest(
      request,
      PowerStatusReplyBody.fromBytes,
    );

    return powerStatusReplyBody.status?.value;
  }

  Future<bool> dispose() async {
    return await _ble.dispose();
  }
}
