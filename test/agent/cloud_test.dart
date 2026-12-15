import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/cloud_llm.dart';
import 'package:prayog/agent/llm.dart';

/// A local server standing in for Gemini. [handle] writes the reply.
Future<(HttpServer, CloudLlm)> serve(
  Future<void> Function(HttpRequest) handle, {
  String key = 'k',
}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen(handle);
  return (
    server,
    CloudLlm(
      key: key,
      baseUrl: 'http://127.0.0.1:${server.port}/v1/',
      model: 'm',
    ),
  );
}

String reply(String content, {String finish = 'stop'}) => jsonEncode({
  'choices': [
    {
      'message': {'content': content},
      'finish_reason': finish,
    },
  ],
});

Future<LlmProblem> problemFrom(Future<Object?> f) async {
  try {
    await f;
  } catch (e) {
    return problemOf(e);
  }
  throw StateError('no error');
}

void main() {
  test('base URL with or without a slash, or the full chat URL', () {
    const full =
        'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions';
    for (final u in [
      'https://generativelanguage.googleapis.com/v1beta/openai/',
      'https://generativelanguage.googleapis.com/v1beta/openai',
      full,
    ]) {
      expect(CloudLlm.chatUrl(u).toString(), full);
    }
  });

  test('not ready if any setting is empty', () async {
    for (final llm in [
      CloudLlm(key: '', baseUrl: 'http://x/', model: 'm'),
      CloudLlm(key: 'k', baseUrl: '', model: 'm'),
      CloudLlm(key: 'k', baseUrl: 'http://x/', model: ''),
    ]) {
      expect(llm.isReady, isFalse);
      expect(await problemFrom(llm.json('s', 'u', {})), LlmProblem.notSetUp);
      expect(
        await problemFrom(llm.text('s', 'u').toList()),
        LlmProblem.notSetUp,
      );
    }
  });

  test(
    'json sends the schema and low thinking, and reads a fenced reply',
    () async {
      Map<String, dynamic>? body;
      String? auth, path;
      final (server, llm) = await serve((r) async {
        auth = r.headers.value('authorization');
        path = r.uri.path;
        body = jsonDecode(await utf8.decodeStream(r)) as Map<String, dynamic>;
        r.response.write(reply('Sure:\n```json\n{"experiment":"magnet"}\n```'));
        await r.response.close();
      });
      final schema = {'type': 'object'};
      expect(await llm.json('s', 'u', schema), {'experiment': 'magnet'});
      expect(path, '/v1/chat/completions');
      expect(auth, 'Bearer k');
      expect(body!['model'], 'm');
      expect(body!['reasoning_effort'], 'low');
      expect(body!['response_format']['type'], 'json_schema');
      expect(body!['response_format']['json_schema']['schema'], schema);
      await server.close(force: true);
    },
  );

  test('the schema is also written into the prompt, for servers that ignore response_format', () async {
    Map<String, dynamic>? body;
    final (server, llm) = await serve((r) async {
      body = jsonDecode(await utf8.decodeStream(r)) as Map<String, dynamic>;
      r.response.write(reply('{"experiment":"magnet"}'));
      await r.response.close();
    });
    await llm.json('Classify.', 'u', {
      'type': 'object',
      'required': ['experiment'],
    });
    final system = (body!['messages'] as List).first['content'] as String;
    expect(system, contains('Classify.'));
    expect(system, contains('"required":["experiment"]'));
    await server.close(force: true);
  });

  test(
    'an empty reply (thinking used all the tokens) is an error, not a crash',
    () async {
      final (server, llm) = await serve((r) async {
        await r.drain<void>();
        r.response.write(
          jsonEncode({
            'choices': [
              {
                'message': {'content': null, 'reasoning_content': 'thinking'},
                'finish_reason': 'stop',
              },
            ],
          }),
        );
        await r.response.close();
      });
      expect(await problemFrom(llm.json('s', 'u', {})), LlmProblem.failed);
      await server.close(force: true);
    },
  );

  test(
    'streams text in pieces, including Hindi split across packets',
    () async {
      const parts = ['लंबी डोरी ', 'धीमी है।'];
      final (server, llm) = await serve((r) async {
        r.response.bufferOutput = false;
        final bytes = utf8.encode(
          '${[
            for (final p in parts) 'data: ${jsonEncode({
                'choices': [
                  {
                    'delta': {'content': p},
                  },
                ],
              })}\n\n',
          ].join()}data: [DONE]\n\n',
        );
        // Cut inside a Devanagari character.
        final cut = bytes.indexWhere((b) => b >= 0x80) + 1;
        r.response.add(bytes.sublist(0, cut));
        await r.response.flush();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        r.response.add(bytes.sublist(cut));
        await r.response.close();
      });
      final pieces = await llm.text('s', 'u').toList();
      expect(pieces.join(), 'लंबी डोरी धीमी है।');
      expect(pieces.length, greaterThan(1));
      await server.close(force: true);
    },
  );

  test('a cut-off reply is an error', () async {
    final (server, llm) = await serve((r) async {
      final body = utf8.decode(
        await r.fold<List<int>>([], (a, b) => a..addAll(b)),
      );
      if (body.contains('"stream":true')) {
        r.response.write(
          'data: ${jsonEncode({
            'choices': [
              {
                'delta': {'content': 'g is 9.'},
                'finish_reason': 'length',
              },
            ],
          })}\n\n',
        );
      } else {
        r.response.write(reply('{"a":1}', finish: 'length'));
      }
      await r.response.close();
    });
    expect(await problemFrom(llm.json('s', 'u', {})), LlmProblem.failed);
    expect(await problemFrom(llm.text('s', 'u').toList()), LlmProblem.failed);
    await server.close(force: true);
  });

  for (final (status, message, problem) in [
    (400, 'API key not valid', LlmProblem.badKey),
    (401, '', LlmProblem.badKey),
    (403, '', LlmProblem.badKey),
    (404, '', LlmProblem.badModel),
    (429, '', LlmProblem.limit),
    (400, 'other', LlmProblem.failed),
    (503, '', LlmProblem.failed),
  ]) {
    test('HTTP $status "$message" is ${problem.name}', () async {
      final (server, llm) = await serve((r) async {
        await r.drain<void>();
        r.response.statusCode = status;
        r.response.write(message);
        await r.response.close();
      }, key: 'secret-key');
      expect(await problemFrom(llm.json('s', 'u', {})), problem);
      expect(await problemFrom(llm.text('s', 'u').toList()), problem);
      try {
        await llm.json('s', 'u', {});
      } catch (e) {
        expect('$e', isNot(contains('secret-key')));
      }
      await server.close(force: true);
    });
  }

  test('a closed port means offline', () async {
    final (server, llm) = await serve((r) async {});
    await server.close(force: true);
    expect(await problemFrom(llm.json('s', 'u', {})), LlmProblem.offline);
  });
}
