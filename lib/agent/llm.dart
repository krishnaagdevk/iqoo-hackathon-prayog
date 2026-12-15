abstract class Llm {
  bool get isReady;
  Future<void> load(); // throws on failure
  Future<Map<String, dynamic>> json(String system, String user, Map<String, dynamic> schema);
  Stream<String> text(String system, String user);
  Future<void> unload();
}
