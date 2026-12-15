import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/llm.dart';
import 'package:prayog/agent/templates.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/session_store.dart';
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
    await store.save(Session(DateTime(2026, 12, 16), 'लोलक', 'क्या?', ['g = 9.8'], [1, 2]));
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
    final lab = LabController(Native(), FakeLlm(fail: const LlmException(LlmProblem.offline)), SilentVoice(), SessionStore(() async => d))
      ..lang = 'en';
    await lab.ask('Does a longer string make the swing slower?');
    for (final cm in [25.0, 100.0]) {
      await lab.report(lab.addRun(cm, syntheticSwing(lengthM: cm / 100, ampDeg: 7)));
    }
    expect(lab.basicMode, isTrue);
    expect(lab.ledger.entries.where((e) => e.id == 'fit.n').single.value, closeTo(.5, .01));
    expect(await lab.store.list(), hasLength(1));
  });

  Future<LabController> lab(FakeLlm llm, {DateTime Function()? now}) async {
    final d = await Directory.systemTemp.createTemp();
    return LabController(Native(), llm, SilentVoice(), SessionStore(() async => d), now: now)..lang = 'en';
  }

  test('one failure pauses AI for 30 seconds, then a working call clears the warning', () async {
    var clock = DateTime(2026, 12, 16, 10);
    final llm = FakeLlm(fail: const LlmException(LlmProblem.offline), reply: {'experiment': 'pendulum'});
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
}
