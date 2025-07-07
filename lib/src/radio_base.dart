import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'ble_comm.dart';

class Radio {
  final BluetoothDevice device;
  late final BLEComm _ble;

  Radio(this.device) {
    _ble = BLEComm(device);
  }

  Future<void> connectAndInitialize() async {
    await _ble.connect();

    // final requests = List.generate(30, (i) => 'REQUEST_$i');
    // await _ble.sendRequestsSequentially(requests);
  }

  void dispose() {
    _ble.dispose();
  }
}
