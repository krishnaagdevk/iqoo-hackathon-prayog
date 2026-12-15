import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:path_provider/path_provider.dart';

import 'llm.dart';

const modelFile = 'gemma-4-E2B-it.litertlm';

/// Gemma 4 E2B on the phone. Unloads after 60 s idle.
class GemmaLlm implements Llm {
  InferenceModel? _model;
  Timer? _idle;
  Object? _failed; // a load that failed once is not retried until restart
  bool _initialised = false;
  String backend = '';

  @override
  String get name => 'Gemma 4 E2B${backend.isEmpty ? '' : ' ($backend)'}';

  @override
  bool get isReady => _model != null;

  @override
  Future<void> load() async {
    if (_model != null) return;
    if (_failed != null) throw _failed!;
    final path = '${(await getExternalStorageDirectory())!.path}/$modelFile';
    // A missing file can be pushed later, so this is not remembered.
    if (!File(path).existsSync()) throw StateError('model file missing');
    try {
      if (!_initialised) {
        await FlutterEdgeAi.initialize(inferenceEngines: const [LiteRtLmEngine()]);
        _initialised = true;
      }
      await FlutterEdgeAi.installModel(
        modelType: ModelType.gemma4,
        fileType: ModelFileType.litertlm,
      ).fromFile(path).install();
      try {
        _model = await FlutterEdgeAi.getActiveModel(maxTokens: 2048, preferredBackend: PreferredBackend.gpu);
        backend = 'GPU';
      } catch (_) {
        _model = await FlutterEdgeAi.getActiveModel(maxTokens: 2048, preferredBackend: PreferredBackend.cpu);
        backend = 'CPU';
      }
      _touch();
    } catch (e) {
      _failed = e;
      rethrow;
    }
  }

  void _touch() {
    _idle?.cancel();
    _idle = Timer(const Duration(seconds: 60), unload);
  }

  Future<InferenceModelSession> _session(String system, {ResponseFormat? format}) async {
    await load();
    _idle?.cancel();
    return _model!.openSession(topK: 1, maxOutputTokens: 120, systemInstruction: system, responseFormat: format);
  }

  @override
  Future<Map<String, dynamic>> json(String system, String user, Map<String, dynamic> schema) async {
    final s = await _session(system, format: ResponseFormat.jsonSchema(schema));
    try {
      await s.addQueryChunk(Message.text(text: user, isUser: true));
      return jsonDecode(await s.getResponse()) as Map<String, dynamic>;
    } finally {
      await s.close();
      _touch();
    }
  }

  @override
  Stream<String> text(String system, String user) async* {
    final s = await _session(system);
    try {
      await s.addQueryChunk(Message.text(text: user, isUser: true));
      yield* s.getResponseAsync();
    } finally {
      await s.close();
      _touch();
    }
  }

  @override
  Future<void> unload() async {
    _idle?.cancel();
    final m = _model;
    _model = null;
    await m?.close();
  }
}
