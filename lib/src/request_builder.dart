import 'dart:convert';

class RequestBuilder {
  static List<String> buildStartupSequence() {
    return List.generate(30, (i) => "REQ_$i");
  }

  static List<int> encode(String command) {
    return utf8.encode(command);
  }

  static String decode(List<int> data) {
    return utf8.decode(data);
  }
}
