import 'dart:convert';
import 'dart:io';

import 'llm.dart';

/// TEST ONLY: Ollama cloud in place of the on-device model. Sends questions off the phone.
/// Release builds have no INTERNET permission, so this cannot work there.
class OllamaLlm implements Llm {
  OllamaLlm(this.key, {required this.model, required this.url});
  final String key, model;
  final Uri url;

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
      req.add(
        utf8.encode(
          jsonEncode({
            'model': model,
            'stream': false,
            'think': false,
            'options': {'temperature': 0, 'num_predict': 200},
            'messages': [
              {'role': 'system', 'content': system},
              {'role': 'user', 'content': user},
            ],
          }),
        ),
      );
      final res = await req.close().timeout(const Duration(seconds: 30));
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) throw HttpException('Ollama ${res.statusCode}');
      return (jsonDecode(body)['message']['content'] as String).trim();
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
