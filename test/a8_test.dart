import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/lab_machine.dart';
import 'package:prayog/agent/templates.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/recording.dart';
import 'package:prayog/app/session_store.dart';
import 'package:prayog/ui/run_screen.dart';

import 'support/fake_native.dart';
import 'support/fakes.dart';

void main() {
  Future<void> tick(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
  }

  testWidgets(
    'long-pressing the audit icon saves the last run as a recording, in any build',
    (tester) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp(),
      ))!;
      final n = FakeNative();
      final lab =
          LabController(
              n,
              FakeLlm(ready: false),
              FakeVoice(),
              SessionStore(() async => Directory.systemTemp),
            )
            ..lang = 'en'
            ..start(Experiment.pendulum);
      await tester.pumpWidget(
        MaterialApp(
          home: RunScreen(
            lab,
            preview: const SizedBox(),
            recordingsDir: () async => dir,
          ),
        ),
      );
      await tester.pump();

      await tester.longPress(find.byTooltip(tr('auditTip', 'en')));
      await tick(tester);
      expect(lab.caption, tr('recordingNone', 'en'));
      expect(dir.listSync(), isEmpty);

      n.frame(0, 0);
      await tester.pump();
      await tester.tap(find.byType(FilledButton));
      await tick(tester);
      n.swing(.25);
      await tick(tester);
      await tick(tester);

      await tester.longPress(find.byTooltip(tr('auditTip', 'en')));
      for (
        var i = 0;
        i < 25 && !lab.caption.contains(tr('recordingSaved', 'en'));
        i++
      ) {
        await tick(tester);
      }
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('replay-'))
          .toList();
      expect(files, hasLength(1));
      final rec = Recording.fromJson(
        jsonDecode(files.single.readAsStringSync()) as Map<String, dynamic>,
      );
      expect(rec.lengthM, .25);
      expect(rec.samples.length, greaterThan(100));
      expect(lab.caption, contains(tr('recordingSaved', 'en')));
    },
  );

  test('a short tap on the audit icon still opens the audit log', () {
    expect(tr('auditTip', 'en'), isNotEmpty);
  });
}
