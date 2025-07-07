class RadioConnectionException implements Exception {
  final String message;
  RadioConnectionException(this.message);
}

class RadioTimeoutException implements Exception {
  final String message;
  RadioTimeoutException(this.message);
}
