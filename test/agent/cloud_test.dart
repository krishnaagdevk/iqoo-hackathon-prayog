import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/cloud_llm.dart';

void main() {
  for (final (path, wrap) in <(String, Object Function(Object))>[
    ('/api/chat', (m) => {'message': m}),
    (
      '/v1/chat/completions',
      (m) => {
        'choices': [
          {'message': m},
        ],
      },
    ),
  ]) {
    test('reads JSON from a chatty reply on $path', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      String? auth;
      server.listen((r) {
        auth = r.headers.value('authorization');
        r.response.write(jsonEncode(wrap({'content': 'Sure:\n```json\n{"experiment":"magnet"}\n```'})));
        r.response.close();
      });
      final llm = CloudLlm('k', model: 'm', url: Uri.parse('http://127.0.0.1:${server.port}$path'));
      expect(await llm.json('s', 'u', {}), {'experiment': 'magnet'});
      expect(auth, 'Bearer k');
      await server.close();
    });
  }
}
