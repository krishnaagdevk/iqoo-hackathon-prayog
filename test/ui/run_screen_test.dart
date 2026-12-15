import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/templates.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/session_store.dart';
import 'package:prayog/agent/lab_machine.dart';
import 'package:prayog/ui/run_screen.dart';

import 'package:prayog/app/recording.dart';

import '../support/synthetic.dart';
import '../support/fake_native.dart';
import '../support/fakes.dart';

void main() {
  late FakeNative native;
  late FakeVoice voice;
  late LabController lab;

  Future<void> open(WidgetTester tester, {FakeLlm? llm}) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    native = FakeNative();
    voice = FakeVoice();
    lab =
        LabController(
            native,
            llm ?? FakeLlm(ready: false),
            voice,
            SessionStore(() async => Directory.systemTemp),
          )
          ..lang = 'en'
          ..start(Experiment.pendulum);
    await tester.pumpWidget(
      MaterialApp(
        home: RunScreen(lab, preview: const SizedBox(key: Key('preview'))),
      ),
    );
    await tester.pump();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);
  final length = 'String length, pivot to ball centre (cm)',
      ball = 'Ball diameter (cm)';
  bool startEnabled(WidgetTester t) =>
      t.widget<FilledButton>(find.byType(FilledButton)).onPressed != null;

  // Awaits on futures made outside the test zone only finish in real time.
  Future<void> tick(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
  }

  Future<void> run(
    WidgetTester tester,
    double lengthM, {
    double ampDeg = 7,
  }) async {
    native.frame(0, 0);
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tick(tester);
    native.swing(lengthM, ampDeg: ampDeg);
    await tick(tester);
    await tick(tester);
  }

  testWidgets('length rejects 0, text, 9 and 151', (tester) async {
    await open(tester);
    native.frame(0, 0);
    await tester.pump();
    expect(startEnabled(tester), isTrue);
    for (final bad in ['0', 'abc', '9', '151']) {
      await tester.enterText(field(length), bad);
      await tester.pump();
      expect(
        find.text('Enter a length from 10 to 150 cm'),
        findsOneWidget,
        reason: bad,
      );
      expect(startEnabled(tester), isFalse, reason: bad);
    }
  });

  testWidgets('ball size accepts 1 to 8 cm and is used', (tester) async {
    await open(tester);
    native.frame(0, 0);
    await tester.enterText(field(ball), '9');
    await tester.pump();
    expect(startEnabled(tester), isFalse);
    await tester.enterText(field(ball), '2.5');
    await tester.pump();
    expect(lab.ballCm, 2.5);
    expect(startEnabled(tester), isTrue);
  });

  testWidgets('a swinging ball does not block Start', (tester) async {
    await open(tester);
    for (var i = 0; i < 60; i++) {
      native.frame(i / 30, .4 * sin(i / 5));
    }
    native.frame(2, .4);
    await tester.pump();
    expect(find.text(tr('offCentre', 'en')), findsNothing);
    expect(startEnabled(tester), isTrue);
  });

  testWidgets('a path off to one side blocks Start', (tester) async {
    await open(tester);
    for (var i = 0; i < 60; i++) {
      native.frame(i / 30, .35 + .05 * sin(i / 5));
    }
    await tester.pump();
    expect(find.text(tr('offCentre', 'en')), findsOneWidget);
    expect(startEnabled(tester), isFalse);
  });

  testWidgets('too hot disables Start', (tester) async {
    await open(tester);
    native.frame(0, 0);
    lab.thermalStatus = 3;
    await tester.pump();
    expect(find.text(tr('tooHot', 'en')), findsOneWidget);
    expect(startEnabled(tester), isFalse);
  });

  testWidgets('live counter shows swings', (tester) async {
    await open(tester);
    native.frame(0, 0);
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tick(tester);
    for (var i = 0; i < 300; i++) {
      final t = 1 + i / 60;
      native.frame(t, .1 * sin(2 * pi * t)); // one swing a second
    }
    await tester.pump();
    expect(find.textContaining(RegExp(r'[1-9] / 10')), findsOneWidget);
    await tester.pump(const Duration(seconds: 31));
    await tick(tester);
  });

  testWidgets('a failed run shows its reason and Try again, and no g', (
    tester,
  ) async {
    await open(tester);
    await run(tester, .25, ampDeg: 14);
    expect(find.text(tr('tryAgain', 'en')), findsOneWidget);
    expect(find.text(tr('swingTooWide', 'en')), findsWidgets);
    expect(find.textContaining('g ='), findsNothing);
  });

  testWidgets('camera is off while the result is spoken, then back', (
    tester,
  ) async {
    await open(tester);
    voice.gate = Completer<void>();
    await run(tester, .25);
    expect(find.byKey(const Key('preview')), findsNothing);
    voice.gate!.complete();
    voice.gate = null;
    await tick(tester);
    await tick(tester);
    expect(find.byKey(const Key('preview')), findsOneWidget);
    expect(find.widgetWithText(TextField, '100'), findsOneWidget);
  });

  testWidgets('a repeat asked for by the AI reopens the camera', (
    tester,
  ) async {
    await open(tester, llm: FakeLlm(reply: {'tool': 'checkSetup'}));
    await run(tester, .25);
    await run(tester, 1);
    expect(lab.wantsRun, isTrue);
    expect(find.byKey(const Key('preview')), findsOneWidget);
    expect(find.text(tr('repeatRun', 'en')), findsOneWidget);
  });

  testWidgets('replay is labelled, needs no camera, and gives a result', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    native = FakeNative();
    voice = FakeVoice();
    lab =
        LabController(
            native,
            FakeLlm(ready: false),
            voice,
            SessionStore(() async => Directory.systemTemp),
          )
          ..lang = 'en'
          ..start(Experiment.pendulum);
    final rec = Recording(.25, .04, syntheticSwing(lengthM: .25, ampDeg: 7));
    await tester.pumpWidget(
      MaterialApp(
        home: RunScreen(lab, replay: [rec], replaySpeed: double.infinity),
      ),
    );
    await tester.pump();
    expect(find.text(tr('replayBanner', 'en')), findsOneWidget);
    expect(native.calls, isEmpty);
    expect(startEnabled(tester), isTrue);
    await tester.tap(find.byType(FilledButton));
    await tick(tester);
    await tick(tester);
    expect(lab.runs.single.ok, isTrue);
    expect(find.text(tr('replayBanner', 'en')), findsOneWidget);
    expect(native.calls, isEmpty);
  });
}
