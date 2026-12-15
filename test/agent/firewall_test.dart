import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/firewall.dart';
import 'package:prayog/agent/ledger.dart';

void main() {
  const ledger = [
    LedgerEntry('g', 'g', 9.79, 'm/s²', 'r'),
    LedgerEntry('sg', 'uncertainty', 0.08, 'm/s²', 'r'),
    LedgerEntry('t', 'period', 2.006, 's', 'r'),
    LedgerEntry('l', 'length', 100, 'cm', 'r'),
    LedgerEntry('n', 'exponent', 0.50, '', 'r'),
  ];
  test('passes measured numbers', () {
    for (final ok in [
      'g is 9.8 m/s²',
      'g = 9.79 ± 0.08 m/s²',
      'The period was 2.01 s',
      'लंबाई 100 cm थी',
      'g का मान ९.८ m/s² है',
      'We used 2 lengths',
      'Longer string, slower swing',
      'We did 2 runs',
      'In run 1 the swing was faster',
      'हमने 2 माप लिए।',
      '2 डोरियों की तुलना',
      'The exponent is 0.50',
      'समय 2.01 सेकंड।',
      'लंबाई 100 सेमी थी',
    ]) {
      expect(checkSentence(ok, ledger).ok, isTrue, reason: ok);
    }
  });
  test('blocks everything else', () {
    for (final bad in [
      'g is 9.6 m/s²',
      'g is 2.01 m/s²',
      'g is 10 m/s²',
      'g is 9.81 m/s²',
      'g का मान ९.५ है',
      'It took fifteen seconds',
      'इसमें पंद्रह सेकंड लगे',
      'about 1e3 times',
      'accuracy was 99%',
      'g is 2.01',
      'g is 2',
      'g = 3',
      'g का मान 2 है',
      'It was 4 times slower',
      'The period was 2',
      '0.5 kg',
      '9.79 km',
    ]) {
      expect(checkSentence(bad, ledger).ok, isFalse, reason: bad);
    }
    expect(checkSentence('', ledger).ok, isFalse);
  });
}
