import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/llm.dart';
import 'package:prayog/agent/templates.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/recording.dart';
import 'package:prayog/app/session_store.dart';
import 'package:prayog/agent/lab_machine.dart';
import 'package:prayog/device/native.dart';
import 'package:prayog/device/voice.dart';
import 'package:prayog/physics/magnet.dart';

import 'support/fakes.dart';
import 'support/synthetic.dart';

class SilentVoice extends Voice {
  @override
  Future<void> speak(String text, {required String lang}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('records survive a damaged file', () async {
    final d = await Directory.systemTemp.createTemp();
    final store = SessionStore(() async => d);
    await store.save(
      Session(DateTime(2026, 12, 16), 'लोलक', 'क्या?', ['g = 9.8'], [1, 2]),
    );
    await File('${d.path}/bad.json').writeAsString('{');
    final list = await store.list();
    expect(list, hasLength(1));
    expect(list.first.question, 'क्या?');
  });

  test('magnet rules', () {
    List<List<double>> at(double x) => [
      for (var i = 0; i < 20; i++) [30 + x, 0.0, 0.0],
    ];
    final m = MagnetRun();
    expect(m.add(6, at(10)), 'needBaseline');
    m.setBaseline(at(0));
    expect(m.add(4, at(10)), 'tooClose');
    expect(m.add(6, at(.1)), 'weakField');
    for (final d in [6.0, 7.0, 8.0, 10.0, 12.0]) {
      expect(m.add(d, at(20000 / (d * d * d))), isNull);
    }
    expect(m.finish(at(0))!.exponent, closeTo(-3, .05));
    expect(m.finish(at(3)), isNull);
  });

  test('two runs without the model still reach a saved record', () async {
    final d = await Directory.systemTemp.createTemp();
    final lab = LabController(
      Native(),
      FakeLlm(fail: const LlmException(LlmProblem.offline)),
      SilentVoice(),
      SessionStore(() async => d),
    )..lang = 'en';
    await lab.ask('Does a longer string make the swing slower?');
    for (final cm in [25.0, 100.0]) {
      await lab.report(
        lab.addRun(cm, syntheticSwing(lengthM: cm / 100, ampDeg: 7)),
      );
    }
    expect(lab.basicMode, isTrue);
    expect(
      lab.ledger.entries.where((e) => e.id == 'fit.n').single.value,
      closeTo(.5, .01),
    );
    expect(await lab.store.list(), hasLength(1));
  });

  Future<LabController> lab(FakeLlm llm, {DateTime Function()? now}) async {
    final d = await Directory.systemTemp.createTemp();
    return LabController(
      Native(),
      llm,
      SilentVoice(),
      SessionStore(() async => d),
      now: now,
    )..lang = 'en';
  }

  test('a question outside the two experiments gets an AI answer, not the menu', () async {
    final c = await lab(
      FakeLlm(
        reply: {'experiment': 'unsupported'},
        tokens: ['Physics studies forces. ', 'Chemistry studies matter.'],
      ),
    );
    final e = await c.ask('difference between physics and chemistry');
    expect(e, Experiment.unsupported);
    expect(c.chat.first.mine, isTrue);
    expect(c.chat.skip(1).map((m) => m.text).join(' '), contains('Chemistry'));
    expect(c.chat.map((m) => m.text), isNot(contains(tr('unsupported', 'en'))));
  });

  test('one failure pauses AI for 30 seconds, then a working call clears the warning', () async {
    var clock = DateTime(2026, 12, 16, 10);
    final llm = FakeLlm(
      fail: const LlmException(LlmProblem.offline),
      reply: {'experiment': 'pendulum'},
    );
    final c = await lab(llm, now: () => clock);
    await c.ask('pendulum');
    expect(c.aiProblem, LlmProblem.offline);
    expect(c.basicMode, isTrue);
    await c.ask('pendulum');
    expect(llm.jsonCalls, 1);
    llm.fail = null;
    clock = clock.add(const Duration(seconds: 31));
    await c.ask('pendulum');
    expect(llm.jsonCalls, 2);
    expect(c.aiProblem, isNull);
  });

  test('not set up makes no call', () async {
    final llm = FakeLlm(ready: false);
    final c = await lab(llm);
    await c.ask('pendulum');
    expect(llm.jsonCalls, 0);
    expect(c.aiProblem, LlmProblem.notSetUp);
    expect(c.state.name, 'setup');
  });

  test('each problem has a Hindi and English sentence', () {
    for (final p in LlmProblem.values) {
      for (final l in ['hi', 'en']) {
        expect(tr('ai_${p.name}', l), isNotEmpty);
      }
    }
  });

  test('too hot from thermal status 3', () async {
    final c = await lab(FakeLlm());
    c.thermalStatus = 2;
    expect(c.tooHot, isFalse);
    c.thermalStatus = 3;
    expect(c.tooHot, isTrue);
  });

  Future<LabController> twoRuns(
    FakeLlm llm, {
    double secondEntered = 100,
  }) async {
    final c = await lab(llm);
    await c.ask('pendulum');
    await c.report(c.addRun(25, syntheticSwing(lengthM: .25, ampDeg: 7)));
    await c.report(
      c.addRun(secondEntered, syntheticSwing(lengthM: 1, ampDeg: 5)),
    );
    return c;
  }

  bool has(LabController c, String id) =>
      c.ledger.entries.any((e) => e.id == id);

  test('AI can ask for one repeat, and only one', () async {
    final llm = FakeLlm(
      reply: {'experiment': 'pendulum', 'tool': 'checkSetup'},
    );
    final c = await twoRuns(llm);
    expect(c.wantsRun, isTrue);
    expect(c.finished, isFalse);
    await c.report(c.addRun(100, syntheticSwing(lengthM: 1, ampDeg: 5)));
    expect(c.wantsRun, isFalse);
    expect(c.state.name, 'saved');
    expect(llm.jsonCalls, lessThanOrEqualTo(4));
  });

  test('AI can skip the comparison', () async {
    final c = await twoRuns(
      FakeLlm(reply: {'experiment': 'pendulum', 'tool': 'saveRecord'}),
    );
    expect(c.state.name, 'saved');
    expect(has(c, 'fit.n'), isTrue);
    expect(has(c, 'g.mean'), isFalse);
  });

  test('without AI the comparison still happens', () async {
    final c = await twoRuns(FakeLlm(ready: false));
    expect(c.state.name, 'saved');
    expect(has(c, 'g.mean'), isTrue);
    expect(
      c.said.join(' '),
      anyOf(contains(tr('rulerMain', 'en')), contains(tr('timingMain', 'en'))),
    );
  });

  test('runs that disagree are not averaged', () async {
    final c = await twoRuns(FakeLlm(ready: false), secondEntered: 105);
    expect(c.said, contains(tr('disagree', 'en')));
    expect(has(c, 'g.mean'), isFalse);
  });

  test(
    'replay gives the same result as a live run on the same samples',
    () async {
      final data = syntheticSwing(lengthM: .5, ampDeg: 7);
      final a = await lab(FakeLlm(ready: false));
      final live = a.addRun(50, data);
      final b = await lab(FakeLlm(ready: false));
      final replayed = await b.replay(
        Recording(.5, .04, data),
        speed: double.infinity,
      );
      expect(replayed!.g!.value, live.g!.value);
      expect(b.isReplay, isTrue);
      expect(a.isReplay, isFalse);
    },
  );

  test('a replay is labelled in the audit log and the saved title, even after a live run', () async {
    final d = await Directory.systemTemp.createTemp();
    final c = LabController(
      Native(),
      FakeLlm(ready: false),
      SilentVoice(),
      SessionStore(() async => d),
    )..lang = 'en';
    await c.ask('pendulum');
    final r1 = await c.replay(
      Recording(.25, .04, syntheticSwing(lengthM: .25, ampDeg: 7)),
      speed: double.infinity,
    );
    await c.report(r1!);
    expect(
      c.ledger.events.any(
        (e) =>
            e.detail.contains('REPLAY') &&
            e.detail.contains('measure_pendulum'),
      ),
      isTrue,
    );
    await c.report(c.addRun(100, syntheticSwing(lengthM: 1, ampDeg: 5)));
    expect(c.isReplay, isTrue);
    expect((await c.store.list()).single.title, endsWith('(REPLAY)'));
  });

  test('a new experiment is not a replay', () async {
    final c = await lab(FakeLlm(ready: false));
    await c.replay(
      Recording(.25, .04, syntheticSwing(lengthM: .25, ampDeg: 7)),
      speed: double.infinity,
    );
    c.start(Experiment.pendulum);
    expect(c.isReplay, isFalse);
  });
}
