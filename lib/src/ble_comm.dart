import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_blue_plus_windows/flutter_blue_plus_windows.dart';
import 'package:radio/radio_exceptions.dart';

import 'models/message.dart';

enum RadioConstant {
  radioServiceUuid("00001100-d102-11e1-9b23-00025b00a5a5"),
  radioWriteUuid("00001101-d102-11e1-9b23-00025b00a5a5"),
  radioIndicateUuid("00001102-d102-11e1-9b23-00025b00a5a5");

  final String value;
  const RadioConstant(this.value);
}

class BLEComm {
  final BluetoothDevice device;

  late BluetoothCharacteristic? _writeChar;
  late BluetoothCharacteristic? _notifyChar;

  final StreamController<List<int>> _notificationStream =
      StreamController.broadcast();
  final StreamController<Message> _incomingMessages =
      StreamController<Message>.broadcast();

  late StreamSubscription<List<int>> _notificationSub;
  late StreamSubscription<List<int>> _incomingListener;

  BLEComm(this.device);

  Stream<Message> get messageStream => _incomingMessages.stream;

  Future<void> connect() async {
    print("Connecting to ${device.remoteId}...");

    try {
      await device.connect(autoConnect: false);
      await device.requestMtu(512);
    } on FlutterBluePlusException catch (e) {
      throw RadioConnectionException("Radio connection failed $e");
    }
    final services = await device.discoverServices();

    final BluetoothService service = services.firstWhere(
      (service) => service.uuid.str == RadioConstant.radioServiceUuid.value,
    );

    _writeChar = service.characteristics.firstWhere(
      (char) => char.uuid.str == RadioConstant.radioWriteUuid.value,
    );

    _notifyChar = service.characteristics.firstWhere(
      (char) => char.uuid.str == RadioConstant.radioIndicateUuid.value,
    );

    if (_writeChar == null || _notifyChar == null) {
      throw RadioConnectionException("Required characteristics not found");
    }

    _notificationSub = _notifyChar!.onValueReceived.listen((value) {
      _notificationStream.add(value);
    });

    _incomingListener = _notifyChar!.onValueReceived.listen((value) {
      try {
        final message = Message.fromBytes(value);
        // print(message.toMap());
        _incomingMessages.add(message);
      } catch (e) {
        print("Failed to parse incoming async message: $e");
      }
    });

    await _notifyChar!.setNotifyValue(true);
    print("Connected and notifications enabled.");
  }

  Future<T> sendRequest<T>(
    Message request,
    T Function(List<int> body) parser, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final completer = Completer<List<int>>();
    late final StreamSubscription<List<int>> responseSub;

    responseSub = _notificationStream.stream.listen((value) {
      if (!completer.isCompleted) {
        completer.complete(value);
      }
    });

    await _writeChar?.write(request.toBytes(), withoutResponse: false);

    try {
      final rawResponse = await completer.future.timeout(timeout);
      await responseSub.cancel();

      final message = Message.fromBytes(rawResponse);
      // if (!message.isReply) throw Exception("Received message is not a reply");

      return parser(message.body);
    } on TimeoutException {
      await responseSub.cancel();
      throw Exception("Timeout waiting for response");
    }
  }

  Future<bool> dispose() async {
    _notificationSub.cancel();
    _incomingListener.cancel();
    _notificationStream.close();
    _incomingMessages.close();
    try {
      await device.disconnect();
      return true;
    } catch (e) {
      developer.log('Disconnect error: $e');
      return false;
    }
  }
}
