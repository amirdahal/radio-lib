enum CommandGroup {
  basic(2),
  extended(10);

  final int value;
  const CommandGroup(this.value);

  static CommandGroup fromValue(int val) =>
      CommandGroup.values.firstWhere((e) => e.value == val);
}

enum BasicCommand {
  unknown(0),
  eventNotification(9),
  getDeviceInfo(4),
  readSettings(10),
  writeSettings(11),
  readBssSetting(33),
  writeBssSetting(34),
  sendHTData(31),
  registerNotification(6),
  getInScan(15),
  setInScan(16),
  getVolume(22),
  setVolume(23),
  getChannel(13),
  writeChannel(14),
  readStatus(5),
  readHtStatus(20),
  getPosition(76),
  setPosition(32);

  final int value;
  const BasicCommand(this.value);

  static BasicCommand fromValue(int val) => BasicCommand.values.firstWhere(
    (e) => e.value == val,
    orElse: () => BasicCommand.unknown,
  );
}

enum ExtendedCommand {
  unknown(0),
  getBtSignal(769),
  devRegistration(1825); // Extend as needed

  final int value;
  const ExtendedCommand(this.value);

  static ExtendedCommand fromValue(int val) => ExtendedCommand.values
      .firstWhere((e) => e.value == val, orElse: () => ExtendedCommand.unknown);
}

enum RadioEvent {
  unknown(0),
  htStatusChanged(1),
  dataRxd(2),
  newInquiryData(3),
  restoreFactorySettings(4),
  htChChanged(5),
  htSettingsChanged(6),
  ringingStopped(7),
  radioStatusChanged(8),
  userAction(9),
  systemEvent(10),
  bssSettingsChanged(11);

  final int value;
  const RadioEvent(this.value);

  static RadioEvent fromValue(int val) => RadioEvent.values.firstWhere(
    (e) => e.value == val,
    orElse: () => RadioEvent.unknown,
  );
}
