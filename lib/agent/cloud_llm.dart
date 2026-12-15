import 'dart:convert';
import 'dart:io';

import 'llm.dart';

/// Google Gemini through its OpenAI-compatible endpoint. Only text and numbers leave the phone.
class CloudLlm implements Llm {
  CloudLlm({required this.key, required this.baseUrl, required this.model});
  final String key, baseUrl, model;

  static Uri chatUrl(String baseUrl) {
    var u = baseUrl.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return Uri.parse(
      u.endsWith('/chat/completions') ? u : '$u/chat/completions',
    );
  }

  @override
  String get name => model;

  @override
  bool get isReady => key.isNotEmpty && baseUrl.isNotEmpty && model.isNotEmpty;

  Future<HttpClientResponse> _post(
    HttpClient client,
    String system,
    String user,
    Map<String, dynamic> extra,
  ) async {
    if (!isReady) throw const LlmException(LlmProblem.notSetUp);
    final req = await client.postUrl(chatUrl(baseUrl));
    req.headers
      ..set(HttpHeaders.authorizationHeader, 'Bearer $key')
      ..contentType = ContentType.json;
    req.add(
      utf8.encode(
        jsonEncode({
          'model': model,
          'temperature': 0,
          'max_tokens': 2000, // thinking uses part of this
          'reasoning_effort': 'low',
          'messages': [
            {'role': 'system', 'content': system},
            {'role': 'user', 'content': user},
          ],
          ...extra,
        }),
      ),
    );
    final res = await req.close().timeout(const Duration(seconds: 30));
    if (res.statusCode == 200) return res;
    final body = await res.transform(utf8.decoder).join();
    final code = res.statusCode;
    throw LlmException(switch (code) {
      401 || 403 => LlmProblem.badKey,
      400 when body.contains('API key') => LlmProblem.badKey,
      404 => LlmProblem.badModel,
      429 => LlmProblem.limit,
      _ => LlmProblem.failed,
    }, 'HTTP $code');
  }

  static void _checkNotCut(dynamic choice) {
    if (choice['finish_reason'] == 'length') {
      throw const LlmException(LlmProblem.failed, 'reply cut off');
    }
  }

  HttpClient _client() =>
      HttpClient()..connectionTimeout = const Duration(seconds: 5);

  @override
  Future<Map<String, dynamic>> json(
    String system,
    String user,
    Map<String, dynamic> schema,
  ) async {
    final client = _client();
    try {
      // Some servers ignore response_format, so the schema is in the prompt as well.
      final res = await _post(
        client,
        '$system\nReply with only a JSON object matching this schema: ${jsonEncode(schema)}',
        user,
        {
          'response_format': {
            'type': 'json_schema',
            'json_schema': {'name': 'reply', 'strict': true, 'schema': schema},
          },
        },
      );
      final choice = jsonDecode(
        await res.transform(utf8.decoder).join(),
      )['choices'][0];
      _checkNotCut(choice);
      final text = choice['message']?['content'];
      if (text is! String || text.isEmpty) {
        throw const LlmException(LlmProblem.failed, 'empty reply');
      }
      final from = text.indexOf('{'), to = text.lastIndexOf('}');
      if (from < 0 || to < from) {
        throw const LlmException(LlmProblem.failed, 'no JSON in reply');
      }
      return jsonDecode(text.substring(from, to + 1)) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Stream<String> text(String system, String user) async* {
    final client = _client();
    try {
      final res = await _post(client, system, user, {'stream': true});
      await for (final line
          in res.transform(utf8.decoder).transform(const LineSplitter())) {
        if (!line.startsWith('data:')) continue;
        final data = line.substring(5).trim();
        if (data == '[DONE]') return;
        final choices = jsonDecode(data)['choices'] as List?;
        if (choices == null || choices.isEmpty) continue;
        final piece = choices[0]['delta']?['content'] as String?;
        if (piece != null && piece.isNotEmpty) yield piece;
        _checkNotCut(choices[0]);
      }
    } finally {
      client.close(
        force: true,
      ); // also stops the request if the listener cancels
    }
  }
}
