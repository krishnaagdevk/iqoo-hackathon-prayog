import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/physics/checks.dart';
import 'package:prayog/physics/pendulum.dart';
import 'package:prayog/physics/power_law.dart';
import 'package:prayog/physics/types.dart';

import '../support/synthetic.dart';

RunResult run(
  double l,
  double amp, {
  int cycles = 12,
  double noise = .5,
  double? entered,
}) => analysePendulum(
  'r',
  syntheticSwing(lengthM: l, ampDeg: amp, cycles: cycles, noisePx: noise),
  lengthM: entered ?? l,
);

void main() {
  test('g at short and long string', () {
    expect(run(.25, 9).g!.value, closeTo(9.81, .05));
    expect(run(1.0, 5).g!.value, closeTo(9.81, .05));
  });
  test('uncertainty is propagated', () {
    final g = gravity(
      lengthM: .5,
      sigmaLengthM: .002,
      fit: const PeriodFit(1.4185, .001, 50, .5, 12),
      angleRad: 0,
      bobDiameterM: .04,
    );
    expect(g.sigma, closeTo(.0416, .001));
  });
  test(
    'angle with 1 px noise',
    () => expect(run(.5, 8, noise: 1).angleDeg, closeTo(8, .5)),
  );
  test('wide swing, short run', () {
    expect(run(.5, 14).issues, contains(SetupIssue.swingTooWide));
    expect(run(.5, 8).ok, isTrue);
    expect(run(.5, 8, cycles: 7).issues, contains(SetupIssue.tooFewPeriods));
  });
  test('bob hidden for 0.7 s', () {
    final s = [
      for (final p in syntheticSwing(lengthM: .5, ampDeg: 8))
        p.t > 5 && p.t < 5.7 ? Sample(p.t, 0, 0, 0, 0) : p,
    ];
    final r = analysePendulum('r', s, lengthM: .5);
    expect(r.issues, contains(SetupIssue.bobLost));
    expect(r.g, isNull);
  });
  test('someone walks past', () {
    final s = [
      for (final p in syntheticSwing(lengthM: .5, ampDeg: 8))
        p.t > 5 && p.t < 6 ? Sample(p.t, p.x + 150, p.y, p.area, 1) : p,
    ];
    expect(analysePendulum('r', s, lengthM: .5).ok, isFalse);
  });
  test('wrong typed length gives no number', () {
    final r = run(.52, 8, entered: .25);
    expect(r.issues, contains(SetupIssue.lengthLooksWrong));
    expect(r.g, isNull);
  });
  test('setup checks', () {
    expect(
      checkPendulumSetup(
        bobVisible: true,
        bobLuma: 150,
        tiltDeg: 0,
        bobXNorm: 0,
      ),
      isEmpty,
    );
    expect(
      checkPendulumSetup(
        bobVisible: true,
        bobLuma: 50,
        tiltDeg: 3,
        bobXNorm: .4,
      ),
      [SetupIssue.tooDark, SetupIssue.phoneTilted, SetupIssue.offCentre],
    );
  });
  test('power law and field', () {
    expect(
      fitPowerLaw([
        for (final l in [.25, 1.0]) (x: l, y: trueT0(l, 0)),
      ]).exponent,
      closeTo(.5, .01),
    );
    expect(
      fitPowerLaw([
        for (final d in [6.0, 7.0, 8.0, 10.0, 12.0]) (x: d, y: 1 / (d * d * d)),
      ]).exponent,
      closeTo(-3, .001),
    );
    expect(magnetField([33, 4, 0], [30, 0, 0]), closeTo(5, 1e-9));
    expect(() => fitPowerLaw([(x: 1, y: 0)]), throwsArgumentError);
  });
}
