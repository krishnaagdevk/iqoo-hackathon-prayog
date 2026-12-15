import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'agent/cloud_llm.dart';
import 'app/lab_controller.dart';
import 'app/session_store.dart';
import 'device/native.dart';
import 'device/voice.dart';
import 'ui/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final native = Native();
  // All three come from .env: flutter run --dart-define-from-file=.env
  final lab = LabController(
    native,
    CloudLlm(
      key: const String.fromEnvironment('LLM_API_KEY'),
      baseUrl: const String.fromEnvironment('LLM_BASE_URL'),
      model: const String.fromEnvironment('MODEL_ID'),
    ),
    Voice(),
    SessionStore(getApplicationDocumentsDirectory),
  );
  native.thermal().listen((s) => lab.thermalStatus = s, onError: (_) {});
  runApp(
    MaterialApp(
      title: 'Prayog',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, brightness: Brightness.dark),
      home: HomeScreen(lab),
    ),
  );
}
