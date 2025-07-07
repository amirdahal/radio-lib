import 'dart:typed_data';
import 'dart:convert';

enum PacketType { position, message }

class Ax25Codec {
  static final Map<int, String> _frameTypes = {
    0x03: "UI (Unnumbered Information)",
    0x00: "I (Information)",
    0x01: "S (Supervisory)",
    0x11: "SABM (Set Asynchronous Balanced Mode)",
    0x2F: "UA (Unnumbered Acknowledge)",
    0x43: "DISC (Disconnect)",
    0x0F: "DM (Disconnected Mode)",
    0x63: "FRMR (Frame Reject)",
  };

  Map<String, dynamic>? decodeAddress(Uint8List addrBytes) {
    if (addrBytes.length != 7) {
      return null;
    }
    var callsign = String.fromCharCodes(
      addrBytes.sublist(0, 6).map((b) => b >> 1),
    ).trim();
    callsign = callsign.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (callsign.isEmpty) {
      return null;
    }
    int ssid = (addrBytes[6] >> 1) & 0x0F;
    bool isLast = (addrBytes[6] & 0x01) == 1;
    return {"callsign": callsign, "ssid": ssid, "is_last": isLast};
  }

  Map<String, dynamic> decodeAX25(Uint8List packet) {
    var ax25Packet = packet;
    if (packet.length >= 2 && packet[0] == 0xC0 && packet[1] == 0x00) {
      ax25Packet = packet.sublist(
        2,
        packet.length - (packet.last == 0xC0 ? 1 : 0),
      );
    }
    if (ax25Packet.length < 14) {
      return {"error": "Packet too short for AX.25 (need at least 14 bytes)"};
    }
    var addresses = <Map<String, dynamic>>[];
    int offset = 0;
    while (offset + 7 <= ax25Packet.length) {
      var addr = decodeAddress(ax25Packet.sublist(offset, offset + 7));
      if (addr == null) {
        return {"error": "Invalid address field"};
      }
      addresses.add(addr);
      offset += 7;
      if (addr["is_last"] == true) {
        break;
      }
    }
    if (offset > ax25Packet.length ||
        addresses.isEmpty ||
        !addresses.last["is_last"]) {
      return {"error": "No end-of-address marker found"};
    }
    var result = <String, dynamic>{
      "timestamp": DateTime.timestamp(),
      "destination": addresses[0]["ssid"] != 0
          ? "${addresses[0]['callsign']}-${addresses[0]['ssid']}"
          : addresses[0]["callsign"],
      "source": addresses[1]["ssid"] != 0
          ? "${addresses[1]['callsign']}-${addresses[1]['ssid']}"
          : addresses[1]["callsign"],
      "digipeaters": addresses.length > 2
          ? addresses
                .sublist(2)
                .map(
                  (addr) => addr["ssid"] != 0
                      ? "${addr['callsign']}-${addr['ssid']}"
                      : addr["callsign"],
                )
                .toList()
          : <String>[],
    };
    if (offset >= ax25Packet.length) {
      return {"error": "Missing control field"};
    }
    int control = ax25Packet[offset];
    result["control"] = control;
    result["frame_type"] =
        _frameTypes[control] ??
        "Unknown (0x${control.toRadixString(16).padLeft(2, '0')})";
    offset += 1;
    if (control == 0x03 || (control & 0x03) == 0x00) {
      if (offset >= ax25Packet.length) {
        return {"error": "Missing PID"};
      }
      result["pid"] = ax25Packet[offset];
      offset += 1;
    } else {
      result["pid"] = null;
    }
    if (offset < ax25Packet.length) {
      result["info"] = ax25Packet.sublist(offset);
      try {
        result["info_ascii"] = String.fromCharCodes(result["info"]);
      } catch (e) {
        result["info_ascii"] = "";
      }
      if (result["pid"] == 0xF0 && result["info_ascii"].isNotEmpty) {
        result["aprs"] = parseAPRS(result["info_ascii"]);
      }
    } else {
      result["info"] = Uint8List(0);
      result["info_ascii"] = "";
    }
    return result;
  }

  Uint8List ax25Callsign(String call, {int ssid = 0, bool last = false}) {
    final paddedCall = call.toUpperCase().padRight(6).substring(0, 6);
    final callBytes = <int>[];
    for (var i = 0; i < 6; i++) {
      callBytes.add(paddedCall.codeUnitAt(i) << 1);
    }
    final ssidByte = 0x60 | (ssid << 1) | (last ? 0x01 : 0x00);
    callBytes.add(ssidByte);
    return Uint8List.fromList(callBytes);
  }

  Uint8List buildAprsMessage({
    required String destCall,
    required String srcCall,
    required List<String> digipeaters,
    required String recipient,
    required String message,
    bool includeKissDelimiters = false,
  }) {
    final dest = ax25Callsign(destCall, ssid: 0, last: false);
    final srcParts = srcCall.split('-');
    final srcBase = srcParts[0];
    final srcSsid = srcParts.length > 1 ? int.tryParse(srcParts[1]) ?? 0 : 0;
    final src = ax25Callsign(srcBase, ssid: srcSsid, last: digipeaters.isEmpty);
    final digis = <int>[];
    for (var i = 0; i < digipeaters.length; i++) {
      final parts = digipeaters[i].split('-');
      final call = parts[0];
      final ssid = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
      final isLast = (i == digipeaters.length - 1);
      digis.addAll(ax25Callsign(call, ssid: ssid, last: isLast));
    }
    final paddedRecipient = recipient.padRight(9).substring(0, 9);
    final payload = ':$paddedRecipient:$message';
    final controlPid = [0x03, 0xF0];
    final frame = <int>[];
    if (includeKissDelimiters) {
      frame.addAll([0xC0, 0x00]);
    }
    frame.addAll(dest);
    frame.addAll(src);
    frame.addAll(digis);
    frame.addAll(controlPid);
    frame.addAll(utf8.encode(payload));
    if (includeKissDelimiters) {
      frame.addAll([0xC0]);
    }
    return Uint8List.fromList(frame);
  }

  Uint8List buildAprsPosition({
    required String destCall,
    required String srcCall,
    required List<String> digipeaters,
    required String positionData,
    bool includeKissDelimiters = false,
  }) {
    final dest = ax25Callsign(destCall, ssid: 0, last: false);
    final srcParts = srcCall.split('-');
    final srcBase = srcParts[0];
    final srcSsid = srcParts.length > 1 ? int.tryParse(srcParts[1]) ?? 0 : 0;
    final src = ax25Callsign(srcBase, ssid: srcSsid, last: digipeaters.isEmpty);
    final digis = <int>[];
    for (var i = 0; i < digipeaters.length; i++) {
      final parts = digipeaters[i].split('-');
      final call = parts[0];
      final ssid = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
      final isLast = (i == digipeaters.length - 1);
      digis.addAll(ax25Callsign(call, ssid: ssid, last: isLast));
    }
    final controlPid = [0x03, 0xF0];
    final frame = <int>[];
    if (includeKissDelimiters) {
      frame.addAll([0xC0, 0x00]);
    }
    frame.addAll(dest);
    frame.addAll(src);
    frame.addAll(digis);
    frame.addAll(controlPid);
    frame.addAll(utf8.encode(positionData));
    if (includeKissDelimiters) {
      frame.addAll([0xC0]);
    }
    return Uint8List.fromList(frame);
  }

  Uint8List buildAprsWeather({
    required String destCall,
    required String srcCall,
    required List<String> digipeaters,
    required String weatherData,
    bool includeKissDelimiters = false,
  }) {
    final dest = ax25Callsign(destCall, ssid: 0, last: false);
    final srcParts = srcCall.split('-');
    final srcBase = srcParts[0];
    final srcSsid = srcParts.length > 1 ? int.tryParse(srcParts[1]) ?? 0 : 0;
    final src = ax25Callsign(srcBase, ssid: srcSsid, last: digipeaters.isEmpty);
    final digis = <int>[];
    for (var i = 0; i < digipeaters.length; i++) {
      final parts = digipeaters[i].split('-');
      final call = parts[0];
      final ssid = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
      final isLast = (i == digipeaters.length - 1);
      digis.addAll(ax25Callsign(call, ssid: ssid, last: isLast));
    }
    final controlPid = [0x03, 0xF0];
    final frame = <int>[];
    if (includeKissDelimiters) {
      frame.addAll([0xC0, 0x00]);
    }
    frame.addAll(dest);
    frame.addAll(src);
    frame.addAll(digis);
    frame.addAll(controlPid);
    frame.addAll(utf8.encode(weatherData));
    if (includeKissDelimiters) {
      frame.addAll([0xC0]);
    }
    return Uint8List.fromList(frame);
  }

  Map<String, dynamic> parseAPRS(String infoAscii) {
    var aprs = <String, dynamic>{};
    if (infoAscii.isEmpty) {
      aprs["type"] = "unknown";
      aprs["raw"] = infoAscii;
      return aprs;
    }
    var dataId = infoAscii[0];
    aprs["data_identifier"] = dataId;
    switch (dataId) {
      case ':':
        aprs["type"] = "message";
        var rest = infoAscii.substring(1);
        var parts = rest.split(":");
        if (parts.length >= 2) {
          parts = [parts[0], parts.sublist(1).join(":")];
          String addressee = parts[0]
              .substring(0, parts[0].length > 9 ? 9 : parts[0].length)
              .trim();
          String message = parts[1].trim();
          aprs["addressee"] = addressee;
          if (message.contains("{")) {
            var msgParts = message.split("{");
            aprs["message"] = msgParts[0];
            aprs["message_id"] = msgParts[1];
          } else {
            aprs["message"] = message;
            aprs["message_id"] = null;
          }
        } else {
          aprs["addressee"] = parts[0].trim();
          aprs["message"] = "";
          aprs["message_id"] = null;
        }
        break;
      case '!':
      case '=':
      case '/':
      case '@':
        aprs["type"] = "position";
        if (infoAscii.length >= 19) {
          var lat = infoAscii.substring(1, 9);
          var symbolTable = infoAscii[9];
          var lon = infoAscii.substring(10, 19);
          var symbol = infoAscii.length > 19 ? infoAscii[19] : '';
          var comment = infoAscii.length > 20 ? infoAscii.substring(20) : '';
          aprs["latitude"] = _parseLat(lat);
          aprs["longitude"] = _parseLon(lon);
          aprs["symbol_table"] = symbolTable;
          aprs["symbol"] = symbol;
          aprs["comment"] = comment.trim();
        } else {
          aprs["error"] = "Invalid position format";
          aprs["raw"] = infoAscii;
        }
        break;
      case '>':
        aprs["type"] = "status";
        aprs["status"] = infoAscii.substring(1).trim();
        break;
      case '_':
        aprs["type"] = "weather";
        if (infoAscii.length >= 24) {
          var time = infoAscii.substring(1, 7);
          var windDir = infoAscii.substring(8, 11);
          var windSpeed = infoAscii.substring(12, 15);
          var gust = infoAscii.substring(16, 19);
          var temp = infoAscii.substring(20, 23);
          var rain = infoAscii.substring(24, 27);
          aprs["time"] = time;
          aprs["wind_direction"] = int.tryParse(windDir) ?? 0;
          aprs["wind_speed"] = int.tryParse(windSpeed) ?? 0;
          aprs["gust"] = int.tryParse(gust) ?? 0;
          aprs["temperature"] = int.tryParse(temp) ?? 0;
          aprs["rain"] = int.tryParse(rain) ?? 0;
          aprs["comment"] = infoAscii.length > 27
              ? infoAscii.substring(27).trim()
              : '';
        } else {
          aprs["error"] = "Invalid weather format";
          aprs["raw"] = infoAscii;
        }
        break;
      case ';':
        aprs["type"] = "object";
        if (infoAscii.length >= 29) {
          var name = infoAscii.substring(1, 10).trim();
          var time = infoAscii.substring(11, 17);
          var lat = infoAscii.substring(18, 26);
          var symbolTable = infoAscii[26];
          var lon = infoAscii.substring(27, 36);
          var symbol = infoAscii.length > 36 ? infoAscii[36] : '';
          var comment = infoAscii.length > 37
              ? infoAscii.substring(37).trim()
              : '';
          aprs["name"] = name;
          aprs["time"] = time;
          aprs["latitude"] = _parseLat(lat);
          aprs["longitude"] = _parseLon(lon);
          aprs["symbol_table"] = symbolTable;
          aprs["symbol"] = symbol;
          aprs["comment"] = comment;
        } else {
          aprs["error"] = "Invalid object format";
          aprs["raw"] = infoAscii;
        }
        break;
      case '`':
      case '\'':
      case ',':
        aprs["type"] = "mic-e";
        aprs["raw"] = infoAscii;
        break;
      default:
        aprs["type"] = "unknown";
        aprs["raw"] = infoAscii;
        break;
    }
    return aprs;
  }

  double? _parseLat(String lat) {
    if (lat.length != 8) return null;
    var deg = int.tryParse(lat.substring(0, 2)) ?? 0;
    var min = double.tryParse(lat.substring(2, 7)) ?? 0.0;
    var dir = lat[7].toUpperCase();
    var result = deg + (min / 60.0);
    return dir == 'S' ? -result : result;
  }

  double? _parseLon(String lon) {
    if (lon.length != 9) return null;
    var deg = int.tryParse(lon.substring(0, 3)) ?? 0;
    var min = double.tryParse(lon.substring(3, 8)) ?? 0.0;
    var dir = lon[8].toUpperCase();
    var result = deg + (min / 60.0);
    return dir == 'W' ? -result : result;
  }

  String? formatAPRSPacket(Map<String, dynamic> result) {
    if (result.containsKey("error") || result["pid"] != 0xF0) {
      return null;
    }
    var path = [
      result["source"],
      result["destination"],
      ...result["digipeaters"],
    ];
    String pathStr = "${path[0]}>${path.sublist(1).join(',')}";
    return "$pathStr:${result['info_ascii']}";
  }

  Map<String, dynamic> formatPacketOutput(Map<String, dynamic> result) {
    if (result.containsKey("error")) {
      return {"error": result["error"]};
    }
    var output = <String, dynamic>{
      "timestamp": result["timestamp"],
      "from": result["source"],
      "to": result["destination"],
      "path": result["digipeaters"],
      "via": result["digipeaters"].isNotEmpty ? result["digipeaters"].last : "",
      "raw": formatAPRSPacket(result) ?? result["info_ascii"],
      "type": result.containsKey("aprs") ? result["aprs"]["type"] : "unknown",
    };
    if (result.containsKey("aprs")) {
      var aprs = result["aprs"];
      var details = <String, dynamic>{"type": aprs["type"]};
      switch (aprs["type"]) {
        case "message":
          details["addressee"] = aprs["addressee"];
          details["messageText"] = aprs["message"];
          details["messageId"] = aprs["message_id"];
          break;
        case "position":
          details["latitude"] = aprs["latitude"];
          details["longitude"] = aprs["longitude"];
          details["symbolTable"] = aprs["symbol_table"];
          details["symbol"] = aprs["symbol"];
          details["comment"] = aprs["comment"];
          break;
        case "weather":
          details["time"] = aprs["time"];
          details["windDirection"] = aprs["wind_direction"];
          details["windSpeed"] = aprs["wind_speed"];
          details["gust"] = aprs["gust"];
          details["temperature"] = aprs["temperature"];
          details["rain"] = aprs["rain"];
          details["comment"] = aprs["comment"];
          break;
      }
      output["details"] = details;
    }
    return output;
  }
}
