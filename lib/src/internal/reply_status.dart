enum ReplyStatus {
  success(0),
  notSupported(1),
  notAuthenticated(2),
  insufficientResources(3),
  authenticating(4),
  invalidParameter(5),
  incorrectState(6),
  inProgress(7);

  final int value;
  const ReplyStatus(this.value);

  static ReplyStatus fromByte(int byte) =>
      ReplyStatus.values.firstWhere((e) => e.value == byte);
}
