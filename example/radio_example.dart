import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:radio/radio.dart';

void main() {
  FlutterBluePlus.onScanResults.listen((results) async {
    if (results.isNotEmpty) {
      ScanResult r = results.last;
      print('${r.device.remoteId}: "${r.advertisementData.advName}" found!');

      if (r.device.advName.contains("UV-PRO")) {
        FlutterBluePlus.stopScan();

        final radio = Radio(r.device);

        await radio.connect();

        // final status = await radio.getStatus();
        // print("Radio status: $status");

        // await radio.sendCommand("PING");
        radio.dispose();
      }
    }
  }, onError: (e) => print(e));

  FlutterBluePlus.startScan();
}
