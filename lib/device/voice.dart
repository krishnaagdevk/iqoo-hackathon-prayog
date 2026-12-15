import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Why listening gave nothing. Each has its own sentence for the user.
enum VoiceProblem {
  noPermission,
  noLanguagePack,
  notAvailable,
  noSpeech,
  failed,
}

/// On-device speech only. Every failure is reported with a reason: taps and typing always work.
class Voice {
  final _stt = SpeechToText();
  final _tts = FlutterTts();
  Completer<String?>? _heard;
  String _words = '';
  bool _ready = false;

  /// Why the last [listen] returned null. Null if it did not fail.
  VoiceProblem? lastProblem;

  /// The raw error text from Android, for the audit log.
  String lastError = '';

  static String locale(String lang) => lang == 'hi' ? 'hi-IN' : 'en-IN';

  static VoiceProblem problemFor(String error) {
    if (error.contains('permission')) return VoiceProblem.noPermission;
    if (error.contains('language')) return VoiceProblem.noLanguagePack;
    if (error.contains('no_match') || error.contains('speech_timeout')) {
      return VoiceProblem.noSpeech;
    }
    if (error.contains('busy') || error.contains('client')) {
      return VoiceProblem.notAvailable;
    }
    return VoiceProblem.failed;
  }

  Future<bool> init() async {
    if (_ready) return true;
    try {
      return _ready = await _stt.initialize(
        onStatus: (s) {
          debugPrint('voice status: $s');
          // 'notListening' also fires at the very start, before any error
          // arrives, so only 'done' ends a session.
          if (s == 'done') _finish();
        },
        onError: (e) {
          debugPrint('voice error: ${e.errorMsg}');
          lastError = e.errorMsg;
          lastProblem = problemFor(e.errorMsg);
          _finish();
        },
      );
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  void _finish() {
    if (_heard?.isCompleted == false) {
      _heard!.complete(_words.isEmpty ? null : _words);
    }
  }

  /// Listens until the person stops talking or [finish] is called. [onPartial] gets the words so far.
  /// [online] lets Google's servers hear the audio; the default keeps it on the phone.
  Future<String?> listen({
    required String lang,
    void Function(String)? onPartial,
    bool online = false,
  }) async {
    await stop();
    lastProblem = null;
    lastError = '';
    if (!await init()) {
      lastProblem = await _stt.hasPermission
          ? VoiceProblem.notAvailable
          : VoiceProblem.noPermission;
      return null;
    }
    _words = '';
    _heard = Completer<String?>();
    try {
      await _stt.listen(
        onResult: (r) {
          _words = r.recognizedWords;
          onPartial?.call(_words);
          if (r.finalResult) _finish();
        },
        listenOptions: SpeechListenOptions(
          onDevice: !online,
          localeId: locale(lang),
          listenFor: const Duration(seconds: 10),
          pauseFor: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      lastError = '$e';
      lastProblem = VoiceProblem.failed;
      _finish();
    }
    final text = await _heard!.future.timeout(
      const Duration(seconds: 12),
      onTimeout: () => null,
    );
    if (text == null) {
      // Android reports 'done' a few ms before the real error, so give a late error time to arrive.
      if (lastProblem == null) await Future<void>.delayed(const Duration(milliseconds: 400));
      lastProblem ??= VoiceProblem.noSpeech;
    }
    return text;
  }

  /// Ends listening and delivers what was heard so far.
  Future<void> finish() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }

  Future<void> speak(String text, {required String lang}) async {
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage(locale(lang));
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
