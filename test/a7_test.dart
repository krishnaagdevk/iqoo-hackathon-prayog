import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/lab_machine.dart';
import 'package:prayog/agent/llm.dart';
import 'package:prayog/agent/templates.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/session_store.dart';
import 'package:prayog/ui/home_screen.dart';
import 'package:prayog/ui/magnet_screen.dart';
import 'package:prayog/ui/run_screen.dart';
import 'package:prayog/ui/theme.dart';

import 'support/fake_native.dart';
import 'support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> tick(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
  }

  test('a slow AI is not reported as no internet', () {
    expect(problemOf(TimeoutException('slow')), LlmProblem.slow);
    expect(problemOf(const SocketException('no route')), LlmProblem.offline);
    for (final l in ['hi', 'en']) {
      expect(tr('ai_slow', l), isNotEmpty);
    }
  });

  test('language and ball size are remembered between launches', () async {
    final d = await Directory.systemTemp.createTemp();
    LabController make() => LabController(
      FakeNative(),
      FakeLlm(ready: false),
      FakeVoice(),
      SessionStore(() async => d),
    );
    final a = make()..lang = 'hi';
    await a.setBallCm(5.5);
    await a.setLang('en');
    final b = make();
    expect(b.lang, 'hi');
    await b.loadSettings();
    expect(b.lang, 'en');
    expect(b.ballCm, 5.5);
  });

  test('a damaged settings file is ignored', () async {
    final d = await Directory.systemTemp.createTemp();
    await File('${d.path}/prefs.txt').writeAsString('{{{');
    final c = LabController(
      FakeNative(),
      FakeLlm(ready: false),
      FakeVoice(),
      SessionStore(() async => d),
    );
    await c.loadSettings();
    expect(c.ballCm, 4.0);
  });

  Future<(LabController, FakeNative)> open(
    WidgetTester tester,
    Widget Function(LabController) screen, {
    String lang = 'en',
    Experiment e = Experiment.pendulum,
  }) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final n = FakeNative();
    final lab =
        LabController(
            n,
            FakeLlm(ready: false),
            FakeVoice(),
            SessionStore(() async => Directory.systemTemp),
          )
          ..lang = lang
          ..start(e);
    await tester.pumpWidget(
      MaterialApp(theme: prayogTheme(), home: screen(lab)),
    );
    await tester.pump();
    return (lab, n);
  }

  testWidgets('the experiment cards are off while the AI is planning', (
    tester,
  ) async {
    final (lab, _) = await open(tester, (l) => HomeScreen(l));
    FilledButton card() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, tr('cardPendulum', 'en')),
    );
    expect(card().onPressed, isNotNull);
    lab.busy = true;
    lab.thermalStatus = 0;
    await tester.pump();
    expect(card().onPressed, isNull);
  });

  testWidgets('the ball size field starts from the remembered size', (
    tester,
  ) async {
    final n = FakeNative();
    final lab =
        LabController(
            n,
            FakeLlm(ready: false),
            FakeVoice(),
            SessionStore(() async => Directory.systemTemp),
          )
          ..lang = 'en'
          ..ballCm = 5.5
          ..start(Experiment.pendulum);
    await tester.pumpWidget(
      MaterialApp(home: RunScreen(lab, preview: const SizedBox())),
    );
    await tester.pump();
    expect(find.widgetWithText(TextField, '5.5'), findsOneWidget);
  });

  testWidgets('colour calibration says whether it found a ball', (
    tester,
  ) async {
    final (lab, n) = await open(
      tester,
      (l) => RunScreen(l, preview: const SizedBox()),
    );
    await tester.tap(find.text(tr('calibrateLong', 'en')));
    await tick(tester);
    expect(lab.caption, tr('calibrated', 'en'));
    n.calibrateResult = false;
    await tester.tap(find.text(tr('calibrateLong', 'en')));
    await tick(tester);
    expect(lab.caption, tr('calibrateFail', 'en'));
  });

  testWidgets(
    'magnet steps 1 and 2 are both shown as current until the baseline is taken',
    (tester) async {
      final (lab, n) = await open(
        tester,
        (l) => MagnetScreen(l),
        e: Experiment.magnet,
      );
      List<bool> selected() => [
        for (final t
            in tester.widgetList<ListTile>(find.byType(ListTile)).take(4))
          t.selected,
      ];
      expect(selected(), [true, true, false, false]);
      lab.magnet.setBaseline([
        for (var i = 0; i < 5; i++) [30.0, 0.0, 0.0],
      ]);
      n.fields.add([0, 30, 0, 0, 0, 0, 0]);
      await tester.pump();
      expect(selected(), [false, false, true, false]);
    },
  );
}
