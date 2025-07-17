enum RadioEvents {
  newBeacon,
  newMessage,
  weatherReport,
  radioSettingChanged,
  aprsSettingChanged,
  radioStatusChanged,
  deviceDisconnected,
}

sealed class AprsPacket {
  Map<String, dynamic> toMap();
}

class PositionPacket extends AprsPacket {
  final DateTime timestamp;
  final String source;
  final String destination;
  final List<dynamic> digipeaters;
  final double latitude;
  final double longitude;
  double? altitude;
  final String comment;
  final String symbolTable;
  final String symbol;
  final String raw;

  PositionPacket({
    required this.timestamp,
    required this.source,
    required this.destination,
    required this.digipeaters,
    required this.latitude,
    required this.longitude,
    required this.comment,
    required this.symbolTable,
    required this.symbol,
    required this.raw,
    this.altitude,
  });

  @override
  Map<String, dynamic> toMap() {
    return {
      "source": source,
      "destination": destination,
      "digipeaters": digipeaters,
      "symbolTable": symbolTable,
      "symbol": symbol,
      "latitude": latitude,
      "longitude": longitude,
      "altitude": altitude,
      "comment": comment,
      "timestamp": timestamp,
    };
  }
}

class MessagePacket extends AprsPacket {
  final DateTime timestamp;
  final String source;
  final String destination;
  final List<dynamic> digipeaters;
  final String recipient;
  final String messageText;
  int? messageId;

  MessagePacket({
    required this.timestamp,
    required this.source,
    required this.destination,
    required this.digipeaters,
    required this.recipient,
    required this.messageText,
    this.messageId,
  });

  @override
  Map<String, dynamic> toMap() {
    return {
      "source": source,
      "destination": destination,
      "digipeaters": digipeaters,
      "recipient": recipient,
      "messageText": messageText,
      "messageId": messageId,
      "timestamp": timestamp,
    };
  }
}
