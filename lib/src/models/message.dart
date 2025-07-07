import 'dart:typed_data';

import 'package:radio/src/internal/command.dart';

class Message {
  final CommandGroup commandGroup;
  final bool isReply;
  final int commandValue;
  final List<int> body;

  Message({
    required this.commandGroup,
    required this.isReply,
    required this.commandValue,
    required this.body,
  });

  /// Encodes the message into bytes matching the Python `Bitfield.to_bytes()`.
  List<int> toBytes() {
    final bytes = BytesBuilder();

    // Command group (16-bit, big-endian)
    bytes.add([(commandGroup.value >> 8) & 0xFF, commandGroup.value & 0xFF]);

    // 1-bit is_reply + 15-bit command
    final raw = ((isReply ? 1 : 0) << 15) | (commandValue & 0x7FFF);
    bytes.add([(raw >> 8) & 0xFF, raw & 0xFF]);

    // Append the encoded body
    bytes.add(body);

    return bytes.toBytes();
  }

  /// Factory to construct from Dart enum values
  factory Message.withCommandEnum({
    required CommandGroup commandGroup,
    required bool isReply,
    required Object command, // BasicCommand or ExtendedCommand
    Uint8List? body,
  }) {
    final int commandValue;
    if (commandGroup == CommandGroup.basic && command is BasicCommand) {
      commandValue = command.value;
    } else if (commandGroup == CommandGroup.extended &&
        command is ExtendedCommand) {
      commandValue = command.value;
    } else {
      throw ArgumentError('Invalid command enum for $commandGroup');
    }

    return Message(
      commandGroup: commandGroup,
      isReply: isReply,
      commandValue: commandValue,
      body: body ?? Uint8List(0),
    );
  }

  factory Message.fromBytes(List<int> bytes) {
    if (bytes.length < 4) {
      throw const FormatException('Message too short');
    }

    // Parse commandGroup (first 2 bytes, big-endian)
    final groupVal = (bytes[0] << 8) | bytes[1];
    final commandGroup = CommandGroup.fromValue(groupVal);

    // Parse isReply + command (next 2 bytes)
    final commandRaw = (bytes[2] << 8) | bytes[3];
    final isReply = (commandRaw & 0x8000) != 0;
    final commandValue = commandRaw & 0x7FFF;

    // Remaining is the body
    final body = bytes.sublist(4);

    return Message(
      commandGroup: commandGroup,
      isReply: isReply,
      commandValue: commandValue,
      body: body,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "Command Group": commandGroup,
      "Command Value": commandValue,
      "Command": commandGroup == CommandGroup.basic
          ? BasicCommand.fromValue(commandValue)
          : ExtendedCommand.fromValue(commandValue),
      "Is Reply": isReply,
      "Body": body,
    };
  }
}
