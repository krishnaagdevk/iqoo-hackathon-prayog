import 'package:prayog/agent/llm.dart';

class FakeLlm implements Llm {
  FakeLlm({
    this.reply = const {},
    this.tokens = const [],
    this.fail,
    this.ready = true,
  });
  Map<String, dynamic> reply;
  List<String> tokens;
  Object? fail; // thrown by json, and by text after its tokens
  bool ready;
  int jsonCalls = 0, textCalls = 0;
  String lastSystem = '', lastUser = '';
  @override
  String get name => 'Fake';
  @override
  bool get isReady => ready;

  @override
  Future<Map<String, dynamic>> json(
    String system,
    String user,
    Map<String, dynamic> schema,
  ) async {
    jsonCalls++;
    if (fail != null) throw fail!;
    return reply;
  }

  @override
  Stream<String> text(String system, String user) async* {
    textCalls++;
    lastSystem = system;
    lastUser = user;
    yield* Stream.fromIterable(tokens);
    if (fail != null) throw fail!;
  }
}
