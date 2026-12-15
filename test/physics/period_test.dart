import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/physics/period.dart';
import 'package:prayog/physics/types.dart';

import '../support/synthetic.dart';

void main() {
  final t = trueT(0.5, 8);
  test('recovers the period at 60 fps', () {
    final f = estimatePeriod(syntheticSwing(lengthM: .5, ampDeg: 8))!;
    expect(f.period, closeTo(t, t * .001));
    expect(f.cycles, inInclusiveRange(11, 12));
    expect(f.sigma, greaterThan(0));
    expect(f.sigma, lessThan(t * .01));
  });
  for (final (name, s) in [
    (
      '30 fps with 1 px noise',
      syntheticSwing(lengthM: .5, ampDeg: 8, fps: 30, noisePx: 1),
    ),
    ('10% dropped frames', syntheticSwing(lengthM: .5, ampDeg: 8, drop: .1)),
    ('2 ms jitter', syntheticSwing(lengthM: .5, ampDeg: 8, jitter: .002)),
  ]) {
    test(
      'tolerates $name',
      () => expect(estimatePeriod(s)!.period, closeTo(t, t * .002)),
    );
  }
  test('null for a still bob', () {
    final still = [
      for (var i = 0; i < 600; i++) Sample(i / 60, 320, 200, 600, 1),
    ];
    expect(estimatePeriod(still), isNull);
  });
  test(
    'null for fewer than 3 cycles',
    () => expect(
      estimatePeriod(syntheticSwing(lengthM: .5, ampDeg: 8, cycles: 2)),
      isNull,
    ),
  );
}
