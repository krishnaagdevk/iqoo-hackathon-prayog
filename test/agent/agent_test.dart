import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/llm.dart';
import 'package:prayog/agent/lab_machine.dart';
import 'package:prayog/agent/ledger.dart';
import 'package:prayog/agent/planner.dart';

import '../support/fakes.dart';

void main() {
  test('allowed moves', () {
    Set<Tool> at(LabState s, [int ok = 0]) =>
        allowedTools(s, Experiment.pendulum, okRuns: ok, plannedRuns: 2);
    expect(at(LabState.idle), {Tool.checkSetup});
    expect(at(LabState.ready), {Tool.measurePendulum});
    expect(
      allowedTools(
        LabState.ready,
        Experiment.magnet,
        okRuns: 0,
        plannedRuns: 5,
      ),
      {Tool.measureMagnet},
    );
    expect(at(LabState.measured, 1), {Tool.checkSetup});
    expect(at(LabState.measured, 2), {Tool.fit, Tool.checkSetup});
    expect(
      allowedTools(
        LabState.measured,
        Experiment.pendulum,
        okRuns: 2,
        plannedRuns: 2,
        canRepeat: false,
      ),
      {Tool.fit},
    );
    expect(at(LabState.fitted, 2), {Tool.compare, Tool.saveRecord});
    expect(
      allowedTools(
        LabState.fitted,
        Experiment.pendulum,
        okRuns: 2,
        plannedRuns: 2,
        done: {Tool.compare},
      ),
      {Tool.saveRecord},
    );
    expect(
      allowedTools(
        LabState.fitted,
        Experiment.magnet,
        okRuns: 0,
        plannedRuns: 5,
      ),
      {Tool.saveRecord},
    );
    expect(at(LabState.saved), <Tool>{});
  });
  test('next tool falls back', () async {
    final one = FakeLlm();
    expect(await nextTool({Tool.checkSetup}, '', one), Tool.checkSetup);
    expect(one.jsonCalls, 0);
    final allowed = {Tool.checkSetup, Tool.fit};
    expect(
      await nextTool(
        allowed,
        '',
        FakeLlm(fail: const LlmException(LlmProblem.offline)),
      ),
      Tool.fit,
    );
    expect(
      await nextTool(allowed, '', FakeLlm(reply: {'tool': 'saveRecord'})),
      Tool.fit,
    );
    expect(
      await nextTool(allowed, '', FakeLlm(reply: {'tool': 'checkSetup'})),
      Tool.checkSetup,
    );
  });
  test('planner keyword fallback', () async {
    final llm = FakeLlm(fail: const LlmException(LlmProblem.offline));
    for (final q in [
      'Does a longer string make the swing slower?',
      'क्या लंबी डोरी से झूला धीमा होता है?',
    ]) {
      final p = await planQuestion(q, llm);
      expect(p.experiment, Experiment.pendulum, reason: q);
      expect(p.valuesCm, [25, 100]);
    }
    expect(
      (await planQuestion('चुंबक दूर ले जाने पर क्या होता है?', llm)).valuesCm,
      [6, 7, 8, 10, 12],
    );
    expect(
      (await planQuestion('who won the cricket match', llm)).experiment,
      Experiment.unsupported,
    );
  });
  test('explain blocks an invented number', () async {
    final ledger = Ledger()
      ..add(const LedgerEntry('g', 'g', 9.79, 'm/s²', 'r'));
    final out = await explain(
      ledger,
      'en',
      FakeLlm(tokens: ['The swing got ', 'slower. g is 9.', '6 m/s².']),
    ).toList();
    expect(out.first, 'The swing got slower.');
    expect(out.last, contains('removed'));
    expect(ledger.events.where((e) => e.kind == 'blocked'), hasLength(1));
  });
  test('a reply cut off mid-number is never shown', () async {
    final ledger = Ledger()
      ..add(const LedgerEntry('g', 'g', 9.79, 'm/s²', 'r'));
    final out = <String>[];
    final llm = FakeLlm(
      tokens: ['It got slower. g is 9.'],
      fail: const LlmException(LlmProblem.failed),
    );
    await expectLater(
      explain(ledger, 'en', llm).forEach(out.add),
      throwsA(isA<LlmException>()),
    );
    expect(out, ['It got slower.']);
  });
}
