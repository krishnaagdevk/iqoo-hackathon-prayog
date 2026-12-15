import 'package:prayog/agent/llm.dart';

class FakeLlm implements Llm {
  FakeLlm({this.reply = const {}, this.tokens = const [], this.failLoad = false});
  Map<String, dynamic> reply;
  List<String> tokens;
  bool failLoad;
  int jsonCalls = 0;
  @override
  String get name => 'Fake';
  @override
  bool get isReady => !failLoad;
  @override
  Future<void> load() async {
    if (failLoad) throw StateError('model file missing');
  }

  @override
  Future<Map<String, dynamic>> json(String system, String user, Map<String, dynamic> schema) async {
    jsonCalls++;
    await load();
    return reply;
  }

  @override
  Stream<String> text(String system, String user) async* {
    await load();
    yield* Stream.fromIterable(tokens);
  }

  @override
  Future<void> unload() async {}
}
