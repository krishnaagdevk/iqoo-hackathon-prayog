abstract class Llm {
  bool get isReady;
  String get name; // shown to the user
  Future<void> load(); // throws on failure
  Future<Map<String, dynamic>> json(String system, String user, Map<String, dynamic> schema);
  Stream<String> text(String system, String user);
  Future<void> unload();
}
