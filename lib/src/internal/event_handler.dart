import 'dart:typed_data';

import 'package:radio/radio.dart';
import 'package:radio/src/internal/ax25_codec.dart';
import 'package:radio/src/internal/command.dart';
import 'package:radio/src/models/message.dart';
import 'package:radio/src/models/notification.dart' show EventNotificationBody;
import 'package:radio/src/models/status.dart' show Status;
import 'package:radio/src/models/tnc_data_fragment.dart' show TncDataFragment;
import 'package:radio/src/public.dart';

Ax25Codec codec = Ax25Codec();

void decodeMessage(Message message, dynamic eventCallback, Radio radio) {
  switch (BasicCommand.fromValue(message.commandValue)) {
    case BasicCommand.unknown:
      throw UnimplementedError();
    case BasicCommand.eventNotification:
      EventNotificationBody event = EventNotificationBody.fromBytes(
        Uint8List.fromList(message.body),
      );
      filterEvent(event, eventCallback, radio);
    default:
      print('');
  }
}

void filterEvent(EventNotificationBody event, dynamic callback, Radio radio) {
  print("Handle ${event.eventType}");
  switch (event.eventType) {
    case RadioEvent.dataRxd:
      TncDataFragment data = event.event.tncDataFragment;
      TncDataFragment fragment = TncDataFragment.handleFragment(data);

      if (fragment.isFinalFragment) {
        AprsPacket? packet = decodeAprs(fragment);
        RadioEvents event = packet is PositionPacket
            ? RadioEvents.newBeacon
            : RadioEvents.newMessage;
        callback(event, packet);
      }
      break;
    case RadioEvent.htSettingsChanged:
      radio.radioSetting = event.event.settings;
      callback(RadioEvents.radioSettingChanged, event.event.settings);
      break;
    case RadioEvent.bssSettingsChanged:
      // TODO: Check for aprs setting change event
      print("From aprs event: ${event.event.settings.toMap()}");
      break;
    // callback(RadioEvents.aprsSettingChanged, null);
    case RadioEvent.htStatusChanged:
      Status status = event.event.status;
      callback(RadioEvents.radioStatusChanged, status);
    default:
      return;
  }
}

AprsPacket? decodeAprs(TncDataFragment data) {
  Map<String, dynamic> aprs = codec.decodeAX25(data.data);
  Map<String, dynamic> packet = codec.formatPacketOutput(aprs);
  if (packet.entries.isNotEmpty) {
    if (packet.containsKey("type")) {
      switch (packet["type"]) {
        case "position":
          return PositionPacket(
            timestamp: DateTime.timestamp(),
            source: packet["from"],
            destination: packet["to"],
            digipeaters: packet["path"],
            latitude: packet["details"]["latitude"],
            longitude: packet["details"]["longitude"],
            comment: packet["details"]["comment"],
            symbolTable: packet["details"]["symbolTable"],
            symbol: packet["details"]["symbol"],
            raw: packet["raw"],
          );

        case "message":
          return MessagePacket(
            timestamp: DateTime.timestamp(),
            source: packet["from"],
            destination: packet["to"],
            digipeaters: packet["path"],
            recipient: packet["details"]["addressee"],
            messageText: packet["details"]["messageText"],
            messageId: int.parse(packet["details"]["messageId"]),
          );
      }
    }
  }
  return null;
}
