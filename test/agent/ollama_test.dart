import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/ollama_llm.dart';

void main() {
  test('reads JSON out of a chatty reply and sends the key', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    String? auth;
    server.listen((r) {
      auth = r.headers.value('authorization');
      r.response.write(
        jsonEncode({
          'message': {'content': 'Sure:\n```json\n{"experiment":"magnet"}\n```'},
        }),
      );
      r.response.close();
    });
    final llm = OllamaLlm('k', model: 'm', url: Uri.parse('http://127.0.0.1:${server.port}/api/chat'));
    expect(await llm.json('s', 'u', {}), {'experiment': 'magnet'});
    expect(auth, 'Bearer k');
    await server.close();
  });
}
