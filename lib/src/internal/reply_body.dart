import 'dart:typed_data';

import 'package:radio/src/internal/bit_buffer.dart';
import 'package:radio/src/internal/reply_status.dart';

class WriteRadioReplyBody {
  final ReplyStatus status;

  WriteRadioReplyBody({required this.status});

  factory WriteRadioReplyBody.fromBytes(List<int> response) {
    BitBufferReader reader = BitBufferReader(Uint8List.fromList(response));
    int st = reader.readBits(8);
    final status = ReplyStatus.fromByte(st);

    return WriteRadioReplyBody(status: status);
  }
}
