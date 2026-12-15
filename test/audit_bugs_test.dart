import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/llm.dart';
import 'package:prayog/agent/firewall.dart';
import 'package:prayog/agent/ledger.dart';
import 'package:prayog/agent/planner.dart';
import 'package:prayog/physics/checks.dart';
import 'package:prayog/physics/period.dart';

import 'support/fakes.dart';
import 'support/synthetic.dart';

void main() {
  const two = [
    LedgerEntry('run1.l', 'string length', 25, 'cm', 'run1'),
    LedgerEntry('run1.t', 'period', 1.004, 's', 'run1'),
    LedgerEntry('run2.l', 'string length', 100, 'cm', 'run2'),
    LedgerEntry('run2.t', 'period', 2.008, 's', 'run2'),
    LedgerEntry('fit.n', 'exponent', 0.5, '', 'fit'),
  ];
  test('a real number from the wrong run is blocked', () {
    expect(checkSentence('The 25 cm string took 2.01 s', two).ok, isFalse);
    expect(checkSentence('The 25 cm string took 1.00 s', two).ok, isTrue);
    expect(
      checkSentence('1.00 s for 25 cm and 2.01 s for 100 cm', two).ok,
      isTrue,
    );
  });
  test('a swinging ball still counts as centred', () {
    final c = CentreTracker();
    for (var i = 0; i < 90; i++) {
      c.add(i / 30, i.isEven ? .4 : -.4);
    }
    expect(c.middle.abs(), lessThan(.05));
  });
  test('swings are counted cheaply while measuring', () {
    final s = syntheticSwing(lengthM: .5, ampDeg: 8);
    expect(countSwings(s), inInclusiveRange(11, 12));
    expect(countSwings(s.sublist(0, 5)), 0);
  });
  test('an AI failure while planning is reported, not hidden', () async {
    Object? why;
    await planQuestion(
      'pendulum',
      FakeLlm(fail: const LlmException(LlmProblem.offline)),
      onError: (e) => why = e,
    );
    expect(why.toString(), contains('offline'));
  });
}
