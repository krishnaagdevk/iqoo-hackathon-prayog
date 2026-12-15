import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/lab_machine.dart';
import 'package:prayog/agent/templates.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/session_store.dart';
import 'package:prayog/ui/audit_screen.dart';
import 'package:prayog/ui/home_screen.dart';
import 'package:prayog/ui/magnet_screen.dart';
import 'package:prayog/ui/run_screen.dart';
import 'package:prayog/ui/theme.dart';

import '../support/fake_native.dart';
import '../support/fakes.dart';

const english = [
  'Start',
  'Calibrate',
  'String length',
  'Take baseline',
  'Measure',
  'Fit',
  'Records',
  'Audit log',
  'Slide the magnet',
  'Pendulum',
  'Magnet',
  'Ball diameter',
  'Ask by voice',
  'type a question',
];

void main() {
  late FakeNative native;
  late FakeVoice voice;
  late LabController lab;

  Widget app(
    Widget Function(LabController) screen,
    String lang, {
    Experiment e = Experiment.pendulum,
  }) {
    native = FakeNative();
    voice = FakeVoice();
    lab =
        LabController(
            native,
            FakeLlm(ready: false),
            voice,
            SessionStore(() async => Directory.systemTemp),
          )
          ..lang = lang
          ..start(e);
    return MaterialApp(theme: prayogTheme(), home: screen(lab));
  }

  final screens = <String, Widget Function(LabController) Function()>{
    'home': () =>
        (l) => HomeScreen(l),
    'pendulum': () =>
        (l) => RunScreen(l, preview: const SizedBox()),
    'eyes-free': () =>
        (l) => RunScreen(l, eyesFree: true, preview: const SizedBox()),
    'magnet': () =>
        (l) => MagnetScreen(l),
    'audit': () =>
        (l) => AuditScreen(l),
    'records': () =>
        (l) => RecordsScreen(l),
  };

  for (final MapEntry(key: name, value: make) in screens.entries) {
    testWidgets('$name has no English in Hindi', (tester) async {
      await tester.pumpWidget(
        app(
          make(),
          'hi',
          e: name == 'magnet' ? Experiment.magnet : Experiment.pendulum,
        ),
      );
      await tester.pump();
      for (final word in english) {
        expect(
          find.textContaining(word),
          findsNothing,
          reason: '$name shows "$word"',
        );
      }
      for (final t in tester.widgetList<Tooltip>(find.byType(Tooltip))) {
        for (final word in english) {
          expect(
            t.message,
            isNot(contains(word)),
            reason: '$name tooltip "${t.message}"',
          );
        }
      }
    });

    testWidgets('$name meets the tap and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          make(),
          'en',
          e: name == 'magnet' ? Experiment.magnet : Experiment.pendulum,
        ),
      );
      await tester.pump();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    for (final lang in ['en', 'hi']) {
      testWidgets(
        '$name ($lang) does not overflow at 360 x 640 with text scale 2',
        (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2.0;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          await tester.pumpWidget(
            app(
              make(),
              lang,
              e: name == 'magnet' ? Experiment.magnet : Experiment.pendulum,
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('home works when the microphone hears nothing', (tester) async {
    await tester.pumpWidget(app((l) => HomeScreen(l), 'en'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.mic));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
    expect(voice.spoken, contains(tr('notHeard', 'en')));
    expect(find.text(tr('cardPendulum', 'en')), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('cardPendulum', 'en')));
    await tester.pumpAndSettle();
    expect(find.byType(RunScreen), findsOneWidget);
  });
}
