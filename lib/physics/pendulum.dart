import 'dart:math';

import 'checks.dart';
import 'period.dart';
import 'types.dart';

/// Swing angle, using the bob's known diameter as the scale.
double swingAngleRad({
  required double amplitudePx,
  required double bobAreaPx,
  required double bobDiameterM,
  required double lengthM,
}) {
  final pxPerM = 2 * sqrt(bobAreaPx / pi) / bobDiameterM;
  return asin(min(1.0, amplitudePx / pxPerM / lengthM));
}

/// [lengthM] is pivot to bob centre. Corrects for swing angle and bob size.
Measured gravity({
  required double lengthM,
  required double sigmaLengthM,
  required PeriodFit fit,
  required double angleRad,
  required double bobDiameterM,
}) {
  final t0 = fit.period / (1 + angleRad * angleRad / 16);
  final r = bobDiameterM / 2 / lengthM;
  final g = 4 * pi * pi * lengthM * (1 + 0.4 * r * r) / (t0 * t0);
  final rl = sigmaLengthM / lengthM, rt = 2 * fit.sigma / fit.period;
  return Measured(g, g * sqrt(rl * rl + rt * rt), 'm/s²');
}

/// Weighted mean of several g values.
Measured combine(List<Measured> all) {
  var w = 0.0, sum = 0.0;
  for (final m in all) {
    final k = 1 / (m.sigma * m.sigma);
    w += k;
    sum += k * m.value;
  }
  return Measured(sum / w, 1 / sqrt(w), all.first.unit);
}

/// How much of the uncertainty in g comes from the ruler, 0..1. The rest is timing.
double lengthShare(double lengthM, PeriodFit fit) {
  final l = sigmaLength / lengthM, t = 2 * fit.sigma / fit.period;
  return l * l / (l * l + t * t);
}

/// Assumed ruler error, metres.
const sigmaLength = 0.002;

RunResult analysePendulum(
  String id,
  List<Sample> s, {
  required double lengthM,
  double bobDiameterM = 0.04,
}) {
  final good = [
    for (final p in s)
      if (p.conf >= 0.5) p,
  ];
  if (good.length < 30) {
    return RunResult(id, lengthM, null, null, null, null, const [
      SetupIssue.bobNotFound,
    ]);
  }

  final issues = <SetupIssue>{};
  var gap = max(good.first.t - s.first.t, s.last.t - good.last.t);
  for (var i = 1; i < good.length; i++) {
    gap = max(gap, good[i].t - good[i - 1].t);
  }
  if (gap > 0.3 || good.length < 0.9 * s.length) issues.add(SetupIssue.bobLost);

  final fit = estimatePeriod(good);
  if (fit == null) {
    return RunResult(id, lengthM, null, null, null, null, [
      ...issues,
      SetupIssue.tooFewPeriods,
    ]);
  }
  if (fit.rmsPx > 0.1 * fit.amplitudePx) issues.add(SetupIssue.bobLost);
  if (fit.cycles < 10) issues.add(SetupIssue.tooFewPeriods);

  final areas = [for (final p in good) p.area]..sort();
  final angle = swingAngleRad(
    amplitudePx: fit.amplitudePx,
    bobAreaPx: areas[areas.length ~/ 2],
    bobDiameterM: bobDiameterM,
    lengthM: lengthM,
  );
  final angleDeg = angle * 180 / pi;
  if (angleDeg > 10) issues.add(SetupIssue.swingTooWide);

  final g = gravity(
    lengthM: lengthM,
    sigmaLengthM: sigmaLength,
    fit: fit,
    angleRad: angle,
    bobDiameterM: bobDiameterM,
  );
  if (g.value < 8.8 || g.value > 10.8) issues.add(SetupIssue.lengthLooksWrong);

  // A run with any problem reports no g, so there is no number to quote.
  return RunResult(
    id,
    lengthM,
    fit,
    angleDeg,
    Measured(fit.period, fit.sigma, 's'),
    issues.isEmpty ? g : null,
    issues.toList(),
  );
}
