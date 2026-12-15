import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/templates.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/session_store.dart';
import 'package:prayog/device/voice.dart';

import 'support/fake_native.dart';
import 'support/fakes.dart';
import 'support/synthetic.dart';

void main() {
  recordTranslationTests();
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'a session keeps its new fields, and an old file without them still opens',
    () {
      final s = Session(
        DateTime(2026, 12, 16),
        'लोलक',
        'क्या?',
        ['g = 9.8'],
        [1, 2],
        lang: 'hi',
        aim: 'a',
        method: 'm',
        rows: [
          ['25 cm', '1.00 s', '9.8 ± 0.1'],
        ],
        conclusion: 'c',
        aiSummary: 'AI sentences shown: 3. Blocked: 1.',
        model: 'gemini-x',
      );
      final back = Session.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>,
      );
      expect(
        [
          back.lang,
          back.aim,
          back.method,
          back.rows,
          back.conclusion,
          back.aiSummary,
          back.model,
        ],
        [
          'hi',
          'a',
          'm',
          [
            ['25 cm', '1.00 s', '9.8 ± 0.1'],
          ],
          'c',
          'AI sentences shown: 3. Blocked: 1.',
          'gemini-x',
        ],
      );
      final old = Session.fromJson({
        'when': '2026-12-15T10:00:00.000',
        'title': 't',
        'question': 'q',
        'lines': ['x'],
        'plot': [1.0],
      });
      expect(old.lang, 'en');
      expect(old.rows, isEmpty);
      expect(old.aim, '');
    },
  );

  test('the AI summary counts shown and blocked sentences', () {
    expect(aiSummaryText(3, 1, 'en'), 'AI sentences shown: 3. Blocked: 1.');
    expect(aiSummaryText(3, 1, 'hi'), isNot(aiSummaryText(3, 1, 'en')));
  });

  test(
    'record sections follow the practical order, in the session language',
    () {
      final s = Session(
        DateTime(2026, 12, 16, 9, 30),
        'T',
        'Q',
        ['r'],
        [],
        rows: [
          ['25 cm', '1 s', 'g'],
        ],
        aim: 'A',
        method: 'M',
        conclusion: 'C',
        aiSummary: 'S',
        model: 'm',
      );
      final en = recordSections(s).map((x) => x.first).toList();
      expect(en, [
        tr('pdfDate', 'en'),
        tr('pdfAim', 'en'),
        tr('pdfQuestion', 'en'),
        tr('pdfMethod', 'en'),
        tr('pdfRuns', 'en'),
        tr('pdfResult', 'en'),
        tr('pdfConclusion', 'en'),
        tr('pdfAi', 'en'),
        tr('pdfModel', 'en'),
      ]);
      expect(recordPlotAfter(s), 4);
      final hi = recordSections(
        Session(s.when, 'T', 'Q', ['r'], [], lang: 'hi'),
      ).map((x) => x.first).toList();
      expect(hi.first, tr('pdfDate', 'hi'));
      expect(hi.first, isNot(en.first));
    },
  );

  test(
    'a finished experiment saves rows, aim, language and the AI summary',
    () async {
      final d = await Directory.systemTemp.createTemp();
      final lab = LabController(
        FakeNative(),
        FakeLlm(ready: false),
        SilentVoice(),
        SessionStore(() async => d),
      )..lang = 'en';
      await lab.ask('does a longer string swing slower?');
      await lab.report(lab.addRun(25, syntheticSwing(lengthM: .25, ampDeg: 7)));
      await lab.report(lab.addRun(100, syntheticSwing(lengthM: 1, ampDeg: 5)));
      final s = (await lab.store.list()).single;
      expect(s.lang, 'en');
      expect(s.aim, tr('aimPendulum', 'en'));
      expect(s.method, tr('methodPendulum', 'en'));
      expect(s.rows, hasLength(2));
      expect(s.rows.first.first, '25 cm');
      expect(s.aiSummary, 'AI sentences shown: 0. Blocked: 0.');
      expect(s.conclusion, tr('longerSlower', 'en'));
    },
    skip: false,
  );
}

class SilentVoice extends Voice {
  @override
  Future<void> speak(String text, {required String lang}) async {}
  @override
  Future<void> stop() async {}
}

void recordTranslationTests() {
  test('ledger labels and sources are translated', () {
    expect(ledgerLabel('string length', 'hi'), isNot('string length'));
    expect(ledgerLabel('string length', 'en'), 'string length');
    expect(ledgerLabel('field at 8 cm', 'hi'), contains('8 cm'));
    expect(ledgerLabel('field at 8 cm', 'hi'), isNot(contains('field')));
    expect(ledgerLabel('something new', 'hi'), 'something new');
    expect(sourceLabel('run2', 'hi'), isNot('run2'));
    expect(sourceLabel('run2', 'en'), 'run 2');
  });

  test('a Hindi session is saved in Hindi', () async {
    final d = await Directory.systemTemp.createTemp();
    final lab = LabController(
      FakeNative(),
      FakeLlm(ready: false),
      SilentVoice(),
      SessionStore(() async => d),
    )..lang = 'hi';
    await lab.ask('lolak');
    await lab.report(lab.addRun(25, syntheticSwing(lengthM: .25, ampDeg: 7)));
    await lab.report(lab.addRun(100, syntheticSwing(lengthM: 1, ampDeg: 5)));
    final s = (await lab.store.list()).single;
    expect(s.title, tr('recordTitlePendulum', 'hi'));
    expect(s.lines.join('\n'), isNot(contains('string length')));
    expect(s.lines.join('\n'), isNot(contains('uncertainty in')));
    expect(s.lines.join('\n'), contains(ledgerLabel('period', 'hi')));
    expect(s.kind, 'pendulum');
  });

  test('a magnet record has its own table heading and kind', () {
    final s = Session(
      DateTime(2026),
      'T',
      'Q',
      ['r'],
      [],
      kind: 'magnet',
      rows: [
        ['6 cm', '90 µT', ''],
      ],
    );
    final heads = recordSections(s).map((e) => e.first).toList();
    expect(heads, contains(tr('pdfRunsMagnet', 'en')));
    expect(heads, isNot(contains(tr('pdfRuns', 'en'))));
    final back = Session.fromJson(
      jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>,
    );
    expect(back.kind, 'magnet');
  });

  test('a record knows what its plot axes are', () {
    final p = Session(DateTime(2026), 'T', 'Q', [], [1, 2, 3]);
    final m = Session(DateTime(2026), 'T', 'Q', [], [1, 2, 3], kind: 'magnet');
    expect(recordAxes(p, 'en'), (
      tr('axisTime', 'en'),
      tr('axisPosition', 'en'),
    ));
    expect(recordAxes(m, 'en'), (
      tr('axisDistance', 'en'),
      tr('axisField', 'en'),
    ));
  });
}
