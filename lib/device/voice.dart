import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// On-device speech only. Every failure here is silent: taps always work.
class Voice {
  final _stt = SpeechToText();
  final _tts = FlutterTts();
  Completer<String?>? _heard;
  String _words = '';
  bool _ready = false;

  static String _locale(String lang) => lang == 'hi' ? 'hi-IN' : 'en-IN';

  Future<bool> init() async {
    if (_ready) return true;
    try {
      return _ready = await _stt.initialize(
        onStatus: (s) {
          if (s == 'done') _finish();
        },
        onError: (_) => _finish(),
      );
    } catch (_) {
      return false;
    }
  }

  void _finish() {
    if (_heard?.isCompleted == false) _heard!.complete(_words.isEmpty ? null : _words);
  }

  Future<String?> listen({required String lang}) async {
    await stop();
    if (!await init()) return null;
    _words = '';
    _heard = Completer<String?>();
    try {
      await _stt.listen(
        onResult: (r) {
          _words = r.recognizedWords;
          if (r.finalResult) _finish();
        },
        listenOptions: SpeechListenOptions(
          onDevice: true,
          localeId: _locale(lang),
          listenFor: const Duration(seconds: 10),
          pauseFor: const Duration(seconds: 3),
        ),
      );
    } catch (_) {
      _finish();
    }
    return _heard!.future.timeout(const Duration(seconds: 12), onTimeout: () => null);
  }

  Future<void> speak(String text, {required String lang}) async {
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage(_locale(lang));
      await _tts.speak(text).timeout(const Duration(seconds: 20));
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
      await _stt.cancel();
    } catch (_) {}
  }
}
