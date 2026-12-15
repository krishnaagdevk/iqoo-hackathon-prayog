enum SetupIssue {
  bobNotFound,
  tooDark,
  phoneTilted,
  swingTooWide,
  offCentre,
  bobLost,
  tooFewPeriods,
  lengthLooksWrong,
}

/// Live checks before a run. [bobXNorm] is -0.5..0.5 across the frame.
List<SetupIssue> checkPendulumSetup({
  required bool bobVisible,
  required double bobLuma,
  required double tiltDeg,
  required double bobXNorm,
}) => [
  if (!bobVisible) SetupIssue.bobNotFound,
  if (bobVisible && bobLuma < 70) SetupIssue.tooDark,
  if (tiltDeg.abs() > 2) SetupIssue.phoneTilted,
  if (bobVisible && bobXNorm.abs() > 0.25) SetupIssue.offCentre,
];

/// Middle of the ball's path over the last 2.5 s, so a swinging ball is not "off centre".
class CentreTracker {
  final _seen = <(double, double)>[];
  void add(double t, double xNorm) {
    _seen.add((t, xNorm));
    _seen.removeWhere((p) => t - p.$1 > 2.5 || t < p.$1);
  }

  double get middle {
    if (_seen.isEmpty) return 0;
    var lo = _seen.first.$2, hi = lo;
    for (final (_, x) in _seen) {
      if (x < lo) lo = x;
      if (x > hi) hi = x;
    }
    return (lo + hi) / 2;
  }
}
