import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/lab_machine.dart';
import 'package:prayog/app/lab_controller.dart';
import 'package:prayog/app/recording.dart';
import 'package:prayog/app/session_store.dart';

import 'support/fake_native.dart';
import 'support/fakes.dart';
import 'support/synthetic.dart';

class HoldVoice extends FakeVoice {
  HoldVoice(this.on);
  final String on;
  final hit = Completer<void>();
  final go = Completer<void>();
  @override
  Future<void> speak(String text, {required String lang}) async {
    spoken.add(text);
    if (text.contains(on) && !hit.isCompleted) {
      hit.complete();
      await go.future;
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp());

  LabController make(FakeNative n, FakeVoice v, FakeLlm llm) =>
      LabController(n, llm, v, SessionStore(() async => dir))..lang = 'en';

  test(
    'leaving mid-measurement gives no ghost run in the next experiment',
    () async {
      final n = FakeNative();
      final lab = make(n, FakeVoice(), FakeLlm(ready: false))
        ..start(Experiment.pendulum);
      final old = lab.measure(25, eyesFree: false);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      lab.leave();
      lab.start(Experiment.pendulum);
      n.swing(.25);
      expect(await old, isNull);
      expect(lab.runs, isEmpty);
      expect(lab.state, LabState.setup);
    },
  );

  test('leaving mid-replay gives no ghost run either', () async {
    final lab = make(FakeNative(), FakeVoice(), FakeLlm(ready: false))
      ..start(Experiment.pendulum);
    final rec = (syntheticSwing(lengthM: .25, ampDeg: 7));
    final old = lab.replay(Recording(.25, .04, rec), speed: 50);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    lab.leave();
    expect(await old, isNull);
    expect(lab.runs, isEmpty);
  });

  for (final on in ['took more time', 'Record saved']) {
    test(
      'leaving while "$on" is spoken changes nothing in the next experiment',
      () async {
        final v = HoldVoice(on);
        final lab = make(FakeNative(), v, FakeLlm(ready: false))
          ..start(Experiment.pendulum);
        await lab.report(
          lab.addRun(25, syntheticSwing(lengthM: .25, ampDeg: 7)),
        );
        final rep = lab.report(
          lab.addRun(100, syntheticSwing(lengthM: 1, ampDeg: 5)),
        );
        await v.hit.future;
        lab.leave();
        lab.start(Experiment.magnet);
        final spokenBefore = v.spoken.length;
        v.go.complete();
        await rep;
        expect(v.spoken.length, spokenBefore, reason: 'nothing more is spoken');
        expect(lab.state, LabState.setup);
        expect(lab.plan.experiment, Experiment.magnet);
        final titles = [for (final s in await lab.store.list()) s.title];
        for (final s in await lab.store.list()) {
          expect(
            s.aim,
            contains('pendulum'),
            reason: 'a record keeps its own experiment: ${s.title}',
          );
        }
        expect(titles.length, lessThanOrEqualTo(1));
      },
    );
  }

  test(
    'leaving while the AI explains keeps the record that was already saved',
    () async {
      final v = HoldVoice('AI line');
      final lab = make(
        FakeNative(),
        v,
        FakeLlm(
          reply: {'tool': 'saveRecord'},
          tokens: ['AI line one. ', 'AI line two.'],
        ),
      )..start(Experiment.pendulum);
      await lab.report(lab.addRun(25, syntheticSwing(lengthM: .25, ampDeg: 7)));
      final rep = lab.report(
        lab.addRun(100, syntheticSwing(lengthM: 1, ampDeg: 5)),
      );
      await v.hit.future;
      lab.leave();
      lab.start(Experiment.magnet);
      v.go.complete();
      await rep;
      final list = await lab.store.list();
      expect(list, hasLength(1));
      expect(list.single.rows, hasLength(2));
      expect(list.single.aim, contains('pendulum'));
    },
  );

  test(
    'the record is saved before the AI explains, then updated with its lines',
    () async {
      final lab = make(
        FakeNative(),
        FakeVoice(),
        FakeLlm(
          reply: {'tool': 'saveRecord'},
          tokens: ['The swing got slower.'],
        ),
      )..start(Experiment.pendulum);
      await lab.report(lab.addRun(25, syntheticSwing(lengthM: .25, ampDeg: 7)));
      await lab.report(lab.addRun(100, syntheticSwing(lengthM: 1, ampDeg: 5)));
      final list = await lab.store.list();
      expect(list, hasLength(1));
      expect(list.single.conclusion, contains('The swing got slower.'));
    },
  );

  test(
    'a follow-up answer and its question are added to the saved record',
    () async {
      final llm = FakeLlm(
        reply: {'tool': 'saveRecord'},
        tokens: ['It is slower.'],
      );
      final lab = make(FakeNative(), FakeVoice(), llm)
        ..start(Experiment.pendulum);
      await lab.report(lab.addRun(25, syntheticSwing(lengthM: .25, ampDeg: 7)));
      await lab.report(lab.addRun(100, syntheticSwing(lengthM: 1, ampDeg: 5)));
      llm.tokens = ['Because the string is longer.'];
      await lab.askAbout('why is the long one slower?');
      final list = await lab.store.list();
      expect(list, hasLength(1));
      expect(list.single.conclusion, contains('Because the string is longer.'));
      expect(
        list.single.lines.any((l) => l.contains('why is the long one slower?')),
        isTrue,
      );
    },
  );
}
