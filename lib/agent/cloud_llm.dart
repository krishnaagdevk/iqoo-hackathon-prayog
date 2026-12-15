import 'dart:convert';
import 'dart:io';

import 'llm.dart';

/// TEST ONLY: a cloud model in place of the on-device one (Gemini, DeepSeek or Ollama). Sends questions off the phone.
/// Release builds have no INTERNET permission, so this cannot work there.
class CloudLlm implements Llm {
  CloudLlm(this.key, {required this.model, required this.url});
  final String key, model;
  final Uri url;

  @override
  String get name => 'Cloud test: $model';

  @override
  bool get isReady => key.isNotEmpty;

  @override
  Future<void> load() async {}

  @override
  Future<void> unload() async {}

  Future<String> _chat(String system, String user) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.postUrl(url);
      req.headers
        ..set(HttpHeaders.authorizationHeader, 'Bearer $key')
        ..contentType = ContentType.json;
      // Ollama's own /api/chat differs from the OpenAI format that Gemini and DeepSeek use.
      final native = url.path.endsWith('/api/chat');
      req.add(
        utf8.encode(
          jsonEncode({
            'model': model,
            'stream': false,
            if (native) 'think': false,
            if (native) 'options': {'temperature': 0, 'num_predict': 200},
            if (!native) 'temperature': 0,
            if (!native) 'max_tokens': 1000, // room for models that think before answering
            'messages': [
              {'role': 'system', 'content': system},
              {'role': 'user', 'content': user},
            ],
          }),
        ),
      );
      final res = await req.close().timeout(const Duration(seconds: 30));
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) throw HttpException('cloud model: HTTP ${res.statusCode}');
      final reply = jsonDecode(body);
      final message = native ? reply['message'] : reply['choices'][0]['message'];
      return (message['content'] as String).trim();
    } finally {
      client.close();
    }
  }

  @override
  Future<Map<String, dynamic>> json(String system, String user, Map<String, dynamic> schema) async {
    final text = await _chat(
      '$system\nReply with only a JSON object matching this schema: ${jsonEncode(schema)}',
      user,
    );
    final from = text.indexOf('{'), to = text.lastIndexOf('}');
    if (from < 0 || to < from) throw const FormatException('no JSON in reply');
    return jsonDecode(text.substring(from, to + 1)) as Map<String, dynamic>;
  }

  @override
  Stream<String> text(String system, String user) async* {
    yield await _chat(system, user);
  }
}
