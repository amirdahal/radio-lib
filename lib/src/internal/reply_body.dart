import 'package:radio/src/internal/reply_status.dart';

class WriteRadioReplyBody {
  final ReplyStatus status;

  WriteRadioReplyBody({required this.status});

  factory WriteRadioReplyBody.fromBytes(List<int> response) {
    final statusByte = response[0];
    final status = ReplyStatus.fromByte(statusByte);

    return WriteRadioReplyBody(status: status);
  }
}
