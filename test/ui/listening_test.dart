import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/templates.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/session_store.dart';
import 'package:prayog/device/voice.dart';
import 'package:prayog/ui/home_screen.dart';
import 'package:prayog/ui/run_screen.dart';
import 'package:prayog/ui/theme.dart';

import '../support/fake_native.dart';
import '../support/fakes.dart';

void main() {
  voiceErrors();
  late FakeVoice voice;
  late LabController lab;

  Future<void> open(WidgetTester tester, {String lang = 'hi'}) async {
    voice = FakeVoice();
    lab = LabController(
      FakeNative(),
      FakeLlm(ready: false),
      voice,
      SessionStore(() async => Directory.systemTemp),
    )..lang = lang;
    await tester.pumpWidget(
      MaterialApp(theme: prayogTheme(), home: HomeScreen(lab)),
    );
    await tester.pump();
  }

  Future<void> tick(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
  }

  testWidgets(
    'tapping the mic shows that it is listening, with the words so far',
    (tester) async {
      await open(tester);
      voice.listenGate = Completer<void>();
      voice.partials = ['चुंबक', 'चुंबक दूर ले जाने पर'];
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.mic));
      await tick(tester);
      expect(lab.listening, isTrue);
      expect(find.text(tr('listening', 'hi')), findsOneWidget);
      expect(find.text('चुंबक दूर ले जाने पर'), findsOneWidget);
      expect(find.byIcon(Icons.stop), findsOneWidget);
      voice.listenGate!.complete();
      await tick(tester);
    },
  );

  testWidgets('tapping again while listening finishes it', (tester) async {
    await open(tester);
    voice.listenGate = Completer<void>();
    voice.heard = 'लोलक';
    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.mic));
    await tick(tester);
    await tester.tap(find.byIcon(Icons.stop));
    await tick(tester);
    expect(voice.finishes, 1);
    expect(lab.listening, isFalse);
    expect(find.text(tr('listening', 'hi')), findsNothing);
  });

  testWidgets('what was heard becomes the question and opens the experiment', (
    tester,
  ) async {
    await open(tester);
    voice.heard = 'क्या लंबी डोरी से झूला धीमा होता है?';
    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.mic));
    await tick(tester);
    await tick(tester);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(RunScreen), findsOneWidget);
  });

  for (final p in VoiceProblem.values) {
    for (final lang in ['hi', 'en']) {
      testWidgets(
        'a failure "${p.name}" is explained in $lang and the buttons still work',
        (tester) async {
          await open(tester, lang: lang);
          voice.heard = null;
          voice.problem = p;
          await tester.tap(find.byIcon(Icons.chat_bubble_outline));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.tap(find.byIcon(Icons.mic));
          await tick(tester);
          final expected = tr(
            p == VoiceProblem.noSpeech ? 'notHeard' : 'voice_${p.name}',
            lang,
          );
          expect(find.text(expected), findsOneWidget);
          expect(lab.voiceProblem, p);
          expect(lab.listening, isFalse);
          expect(find.byIcon(Icons.mic), findsOneWidget);
          expect(find.text(tr('cardPendulum', lang)), findsOneWidget);
        },
      );
    }
  }

  testWidgets('nothing heard and no reason means no speech', (tester) async {
    await open(tester, lang: 'en');
    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.mic));
    await tick(tester);
    expect(lab.voiceProblem, VoiceProblem.noSpeech);
  });
}

void voiceErrors() {
  test('Android error names map to the right reason', () {
    expect(
      Voice.problemFor('error_language_unavailable'),
      VoiceProblem.noLanguagePack,
    );
    expect(
      Voice.problemFor('error_language_not_supported'),
      VoiceProblem.noLanguagePack,
    );
    expect(Voice.problemFor('error_permission'), VoiceProblem.noPermission);
    expect(Voice.problemFor('error_no_match'), VoiceProblem.noSpeech);
    expect(Voice.problemFor('error_speech_timeout'), VoiceProblem.noSpeech);
    expect(Voice.problemFor('error_busy'), VoiceProblem.notAvailable);
    expect(Voice.problemFor('error_network'), VoiceProblem.failed);
    expect(
      Voice.problemFor('error_server_disconnected'),
      VoiceProblem.noLanguagePack,
    );
    expect(
      Voice.problemFor('error_server_disconnected', online: true),
      VoiceProblem.failed,
    );
  });
}
