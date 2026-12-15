import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/firewall.dart';
import 'package:prayog/agent/ledger.dart';

void main() {
  const led = [
    LedgerEntry('run1.l', 'string length', 25, 'cm', 'run1'),
    LedgerEntry('run1.t', 'period', 1.004, 's', 'run1'),
    LedgerEntry('run1.g', 'g', 9.81, 'm/s²', 'run1'),
    LedgerEntry('run1.sg', 'uncertainty in g', 0.09, 'm/s²', 'run1'),
    LedgerEntry('run2.l', 'string length', 100, 'cm', 'run2'),
    LedgerEntry('run2.t', 'period', 2.008, 's', 'run2'),
    LedgerEntry('run2.g', 'g', 9.79, 'm/s²', 'run2'),
    LedgerEntry('run2.sg', 'uncertainty in g', 0.08, 'm/s²', 'run2'),
    LedgerEntry('fit.n', 'exponent of T against L', -2.98, '', 'fit'),
  ];

  test('wrong claims are blocked', () {
    for (final bad in [
      'g is .96 m/s²',
      '25 cm took 2.01 s and 100 cm took 1.00 s',
      'With the 100 cm string, the period is 1.00 s',
      'The uncertainty in g is 9.79 m/s²',
      'g is 0.08 m/s²',
      'The longer string swings faster',
      'The shorter string takes more time',
      'g is twice as big',
      'The 25 cm string took twice as long as the 100 cm string, so g doubled',
      'g is ９.６ m/s²',
      'The longer string gave less time per swing',
      'लंबी डोरी तेज़ झूलती है',
    ]) {
      expect(checkSentence(bad, led).ok, isFalse, reason: bad);
    }
  });

  test('correct sentences are allowed, whatever the formatting', () {
    for (final ok in [
      'The exponent is −2.98',
      'g is **9.79** m/s²',
      'g is `9.79` m/s²',
      'आवर्तकाल 2.01 सेकेंड है',
      'आवर्तकाल 2.01 सेकण्ड है।',
      'g का मान 9.79 मीटर/सेकंड² है',
      'g is 9.79 ms⁻²',
      'g is 9.79 metres per second squared',
      'the period was 2.01 seconds',
      'the length was 100 centimetres',
      'the length was 1 m',
      'रन1 की लंबाई 100 cm है।',
      'The 100 cm string took twice as long as the 25 cm string',
      'The longer string is slower',
      'The uncertainty in g is 0.08 m/s²',
      'g = 9.79 ± 0.08 m/s² and T = 2.01 s',
      'With the 100 cm string, the period is 2.01 s',
      '1.00 s for 25 cm and 2.01 s for 100 cm',
    ]) {
      expect(checkSentence(ok, led).ok, isTrue, reason: ok);
    }
  });
}
