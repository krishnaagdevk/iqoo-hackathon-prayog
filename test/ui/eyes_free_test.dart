import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/lab_machine.dart';
import 'package:prayog/agent/templates.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/session_store.dart';
import 'package:prayog/ui/run_screen.dart';

import '../support/fake_native.dart';
import '../support/fakes.dart';

void main() {
  late FakeNative native;
  late FakeVoice voice;
  late LabController lab;
  var clock = DateTime(2026, 12, 16, 10);

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    clock = DateTime(2026, 12, 16, 10);
    native = FakeNative();
    voice = FakeVoice();
    lab =
        LabController(
            native,
            FakeLlm(ready: false),
            voice,
            SessionStore(() async => Directory.systemTemp),
            now: () => clock,
          )
          ..lang = 'en'
          ..start(Experiment.pendulum);
    await tester.pumpWidget(
      MaterialApp(
        home: RunScreen(
          lab,
          eyesFree: true,
          preview: const SizedBox(key: Key('preview')),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tick(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
  }

  void centred() {
    for (var i = 0; i < 5; i++) {
      native.frame(i / 30, 0);
    }
  }

  testWidgets('the whole body is one labelled button', (tester) async {
    await open(tester);
    final button = find.byKey(const Key('eyesFree'));
    final semantics = tester.widget<Semantics>(button);
    expect(semantics.properties.button, isTrue);
    expect(semantics.properties.label, isNotEmpty);
    expect(
      find.descendant(of: button, matching: find.byKey(const Key('preview'))),
      findsOneWidget,
    );
  });

  testWidgets('it says which string to use before each run', (tester) async {
    await open(tester);
    await tick(tester);
    expect(voice.spoken, contains(useLength(25, 'en')));
    centred();
    clock = clock.add(const Duration(seconds: 5));
    await tester.tap(find.byKey(const Key('eyesFreeButton')));
    await tick(tester);
    native.swing(.25);
    await tick(tester);
    await tick(tester);
    expect(lab.runs.single.ok, isTrue);
    expect(voice.spoken, contains(useLength(100, 'en')));
  });

  testWidgets(
    'a ball to the left says move left, to the right says move right',
    (tester) async {
      await open(tester);
      await tick(tester);
      clock = clock.add(const Duration(seconds: 5));
      for (var i = 0; i < 20; i++) {
        native.frame(i / 30, -.4);
      }
      await tick(tester);
      expect(voice.spoken, contains(tr('moveLeft', 'en')));
      clock = clock.add(const Duration(seconds: 30));
      for (var i = 0; i < 20; i++) {
        native.frame(
          10 + i / 30,
          .4,
        ); // later than the 2.5 s the tracker remembers
      }
      await tick(tester);
      expect(voice.spoken, contains(tr('moveRight', 'en')));
    },
  );

  testWidgets('an unfixed problem is repeated after 12 seconds, not before', (
    tester,
  ) async {
    await open(tester);
    await tick(tester);
    clock = clock.add(const Duration(seconds: 5));
    for (var i = 0; i < 20; i++) {
      native.frame(i / 30, .4);
    }
    await tick(tester);
    int count() => voice.spoken.where((s) => s == tr('moveRight', 'en')).length;
    expect(count(), 1);
    clock = clock.add(const Duration(seconds: 6));
    native.frame(2, .4);
    await tick(tester);
    expect(count(), 1);
    clock = clock.add(const Duration(seconds: 7));
    native.frame(3, .4);
    await tick(tester);
    expect(count(), 2);
  });

  testWidgets('no coaching while speech is still going', (tester) async {
    await open(tester);
    voice.gate = Completer<void>();
    clock = clock.add(const Duration(seconds: 5));
    lab.say('something long', record: false);
    for (var i = 0; i < 20; i++) {
      native.frame(i / 30, .4);
    }
    expect(voice.spoken, isNot(contains(tr('moveRight', 'en'))));
    voice.gate!.complete();
  });

  testWidgets('coaching sentences are not saved in the record', (tester) async {
    await open(tester);
    await tick(tester);
    clock = clock.add(const Duration(seconds: 5));
    for (var i = 0; i < 20; i++) {
      native.frame(i / 30, .4);
    }
    expect(voice.spoken, isNotEmpty);
    expect(lab.said, isEmpty);
  });

  testWidgets('a tap while not ready says what is wrong', (tester) async {
    await open(tester);
    await tick(tester);
    voice.spoken.clear();
    await tester.tap(find.byKey(const Key('eyesFreeButton')));
    await tick(tester);
    expect(voice.spoken, [tr('bobNotFound', 'en')]);
    expect(native.calls, isEmpty);
  });

  testWidgets('after the result, a tap repeats it', (tester) async {
    await open(tester);
    lab.lastResult = 'The result sentence.';
    lab.state = LabState.saved;
    lab.thermalStatus = 0;
    await tester.pump();
    voice.spoken.clear();
    await tester.tap(find.byKey(const Key('eyesFreeButton')));
    await tick(tester);
    expect(voice.spoken, ['The result sentence.']);
  });

  testWidgets('the screen dims for a run and comes back', (tester) async {
    await open(tester);
    await tick(tester);
    centred();
    clock = clock.add(const Duration(seconds: 5));
    await tester.tap(find.byKey(const Key('eyesFreeButton')));
    await tick(tester);
    native.swing(.25);
    await tick(tester);
    await tick(tester);
    expect(native.dims, [true, false]);
  });
}
