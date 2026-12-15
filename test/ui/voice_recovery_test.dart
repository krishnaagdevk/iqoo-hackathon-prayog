import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/templates.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/session_store.dart';
import 'package:prayog/device/voice.dart';
import 'package:prayog/ui/ask_box.dart';
import 'package:prayog/ui/home_screen.dart';
import 'package:prayog/ui/theme.dart';

import '../support/fake_native.dart';
import '../support/fakes.dart';

void main() {
  late FakeNative native;
  late FakeVoice voice;
  late LabController lab;

  Future<void> open(
    WidgetTester tester, {
    String lang = 'hi',
    Widget? home,
  }) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    native = FakeNative();
    voice = FakeVoice();
    lab = LabController(
      native,
      FakeLlm(ready: false),
      voice,
      SessionStore(() async => Directory.systemTemp),
    )..lang = lang;
    await tester.pumpWidget(
      MaterialApp(theme: prayogTheme(), home: home ?? HomeScreen(lab)),
    );
    await tester.pump();
  }

  Future<void> tick(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
  }

  Future<void> failWithMissingPack(WidgetTester tester) async {
    voice.heard = null;
    voice.problem = VoiceProblem.noLanguagePack;
    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.mic));
    await tick(tester);
  }

  testWidgets('a missing pack offers a download and online voice', (
    tester,
  ) async {
    await open(tester, lang: 'en');
    expect(find.text(tr('voiceDownload', 'en')), findsNothing);
    await failWithMissingPack(tester);
    expect(find.text(tr('voiceDownload', 'en')), findsOneWidget);
    expect(find.text(tr('voiceOnlineBtn', 'en')), findsOneWidget);
  });

  testWidgets('download asks for the right locale and clears the problem', (
    tester,
  ) async {
    await open(tester, lang: 'hi');
    await failWithMissingPack(tester);
    await tester.tap(find.text(tr('voiceDownload', 'hi')));
    await tick(tester);
    expect(native.downloads, ['hi-IN']);
    expect(lab.voiceProblem, isNull);
    expect(lab.caption, tr('voicePackReady', 'hi'));
    expect(find.text(tr('voiceDownload', 'hi')), findsNothing);
  });

  for (final (result, key) in [
    ('scheduled', 'voicePackScheduled'),
    ('failed', 'voicePackFailed'),
  ]) {
    testWidgets('a "$result" download says so and keeps the options', (
      tester,
    ) async {
      await open(tester, lang: 'en');
      native.downloadResult = result;
      await failWithMissingPack(tester);
      await tester.tap(find.text(tr('voiceDownload', 'en')));
      await tick(tester);
      expect(lab.caption, tr(key, 'en'));
      expect(find.text(tr('voiceOnlineBtn', 'en')), findsOneWidget);
    });
  }

  testWidgets('voice is offline unless the person chooses online', (
    tester,
  ) async {
    await open(tester, lang: 'en');
    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.mic));
    await tick(tester);
    expect(voice.lastOnline, isFalse);
    expect(lab.voiceOnline, isFalse);
  });

  testWidgets('choosing online voice says so and listens online', (
    tester,
  ) async {
    await open(tester, lang: 'en');
    await failWithMissingPack(tester);
    voice.heard = 'चुंबक';
    voice.problem = null;
    await tester.tap(find.text(tr('voiceOnlineBtn', 'en')));
    await tick(tester);
    await tick(tester);
    expect(lab.voiceOnline, isTrue);
    expect(voice.lastOnline, isTrue);
    expect(find.text(tr('voiceOnlineNotice', 'en')), findsOneWidget);
  });

  testWidgets(
    'the microphone beside the follow-up box uses the same listening path',
    (tester) async {
      final v = FakeVoice();
      final l = LabController(
        FakeNative(),
        FakeLlm(ready: false),
        v,
        SessionStore(() async => Directory.systemTemp),
      )..lang = 'en';
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: AskBox(l))));
      v.heard = 'why?';
      await tester.tap(find.byIcon(Icons.mic));
      await tick(tester);
      expect(v.lastOnline, isFalse);
      expect(l.listening, isFalse);
      expect(l.voiceProblem, isNull);
    },
  );
}
