import 'dart:developer';
import 'dart:typed_data';

import 'package:radio/radio.dart';
import 'package:radio/src/internal/bit_buffer.dart';
import 'package:radio/src/internal/command.dart';
import 'package:radio/src/models/tnc_data_fragment.dart';

class RegisterNotificationBody {
  final RadioEvent eventType;

  RegisterNotificationBody({required this.eventType});

  factory RegisterNotificationBody.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);
    final eventValue = reader.readBits(8);
    return RegisterNotificationBody(
      eventType: RadioEvent.fromValue(eventValue),
    );
  }

  Uint8List toBytes() {
    final writer = BitBufferWriter();
    writer.writeBits(eventType.value, 8);
    return writer.toBytes();
  }

  Map<String, dynamic> toMap() {
    return {'event_type': eventType.name};
  }
}

class HTSettingsChangedEvent {
  final RadioSetting settings;

  HTSettingsChangedEvent(this.settings);

  Map<String, dynamic> toMap() => {'settings': settings.toMap()};
}

class BssSettingsChangedEvent {
  final AprsSetting settings;

  BssSettingsChangedEvent(this.settings);

  Map<String, dynamic> toMap() => {'settings': settings.toMap()};
}

class DataRxdEvent {
  final TncDataFragment tncDataFragment;

  DataRxdEvent(this.tncDataFragment);

  Map<String, dynamic> toMap() => {'tncDataFragment': tncDataFragment.toMap()};
}

class HTStatusChangedEvent {
  final Status status;

  HTStatusChangedEvent(this.status);

  Map<String, dynamic> toMap() => {'status': status.toMap()};
}

class UnknownEvent {
  final Uint8List data;

  UnknownEvent(this.data);

  Map<String, dynamic> toMap() => {'data': data.toList()};
}

class HTChChangedEvent {
  final RfChannel rfCh;

  HTChChangedEvent(this.rfCh);

  Map<String, dynamic> toMap() => {'rfCh': rfCh.toMap()};
}

class EventNotificationBody {
  final RadioEvent eventType;
  final dynamic event;

  EventNotificationBody({required this.eventType, required this.event});

  factory EventNotificationBody.fromBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError('Insufficient bytes for EventNotificationBody');
    }

    final reader = BitBufferReader(bytes);
    final eventType = RadioEvent.fromValue(reader.readBits(8));
    final remainingBytes = bytes.sublist(1);

    switch (eventType) {
      case RadioEvent.htChChanged:
        if (remainingBytes.length == 25) {
          return EventNotificationBody(
            eventType: eventType,
            event: HTChChangedEvent(RfChannel.fromBytes(bytes)),
          );
        }
        throw ArgumentError(
          'Invalid size for HTChChangedEvent: ${remainingBytes.length} bytes',
        );
      case RadioEvent.htSettingsChanged:
        return EventNotificationBody(
          eventType: eventType,
          event: HTSettingsChangedEvent(RadioSetting.fromBytes(remainingBytes)),
        );
      case RadioEvent.dataRxd:
        return EventNotificationBody(
          eventType: eventType,
          event: DataRxdEvent(TncDataFragment.fromBytes(remainingBytes)),
        );
      case RadioEvent.htStatusChanged:
        return EventNotificationBody(
          eventType: eventType,
          event: HTStatusChangedEvent(Status.fromBytes(remainingBytes)),
        );
      case RadioEvent.bssSettingsChanged:
        return EventNotificationBody(
          eventType: eventType,
          event: BssSettingsChangedEvent(AprsSetting.fromBytes(remainingBytes)),
        );
      default:
        debugger(message: 'Unknown event received: Event type [${bytes[0]}]');
        return EventNotificationBody(
          eventType: eventType,
          event: UnknownEvent(remainingBytes),
        );
    }
  }

  Map<String, dynamic> toMap() {
    return {'eventType': eventType.name, 'event': event.toMap()};
  }
}
