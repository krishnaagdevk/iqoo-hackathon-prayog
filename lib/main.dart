import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'agent/gemma_llm.dart';
import 'agent/cloud_llm.dart';
import 'app/lab_controller.dart';
import 'app/session_store.dart';
import 'device/native.dart';
import 'device/voice.dart';
import 'ui/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final native = Native();
  // Test builds only, all from .env: flutter run --dart-define-from-file=.env
  const key = String.fromEnvironment('LLM_API_KEY', defaultValue: String.fromEnvironment('OLLAMA_API_KEY'));
  const url = String.fromEnvironment('LLM_BASE_URL', defaultValue: String.fromEnvironment('OLLAMA_BASE_URL'));
  const model = String.fromEnvironment('MODEL_ID');
  const cloud = kDebugMode && key != '' && url != '' && model != '';
  final lab = LabController(
    native,
    cloud ? CloudLlm(key, model: model, url: Uri.parse(url)) : GemmaLlm(),
    Voice(),
    SessionStore(getApplicationDocumentsDirectory),
  );
  native.thermal().listen((s) => lab.thermalStatus = s, onError: (_) {});
  runApp(
    MaterialApp(
      title: 'Prayog',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, brightness: Brightness.dark),
      builder: (context, child) =>
          cloud ? Banner(message: 'CLOUD TEST', location: BannerLocation.bottomStart, child: child!) : child!,
      home: HomeScreen(lab),
    ),
  );
}
