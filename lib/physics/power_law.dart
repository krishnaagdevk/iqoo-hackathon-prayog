import 'dart:math';

class LawFit {
  const LawFit(this.exponent, this.sigma, this.k);
  final double exponent, sigma, k;
}

/// y = k·x^n by least squares in log-log space.
LawFit fitPowerLaw(List<({double x, double y})> pts) {
  if (pts.length < 2 || pts.any((p) => p.x <= 0 || p.y <= 0)) {
    throw ArgumentError('need at least two positive points');
  }
  final lx = [for (final p in pts) log(p.x)],
      ly = [for (final p in pts) log(p.y)];
  final n = pts.length;
  final mx = lx.reduce((a, b) => a + b) / n,
      my = ly.reduce((a, b) => a + b) / n;
  var sxx = 0.0, sxy = 0.0;
  for (var i = 0; i < n; i++) {
    sxx += (lx[i] - mx) * (lx[i] - mx);
    sxy += (lx[i] - mx) * (ly[i] - my);
  }
  if (sxx == 0) throw ArgumentError('all x values are the same');
  final slope = sxy / sxx, c = my - slope * mx;
  var rss = 0.0;
  for (var i = 0; i < n; i++) {
    final e = ly[i] - (c + slope * lx[i]);
    rss += e * e;
  }
  return LawFit(slope, n > 2 ? sqrt(rss / (n - 2) / sxx) : 0, exp(c));
}

/// |B - B0| in µT, subtracting component by component.
double magnetField(List<double> withMagnet, List<double> baseline) {
  var sum = 0.0;
  for (var i = 0; i < 3; i++) {
    final d = withMagnet[i] - baseline[i];
    sum += d * d;
  }
  return sqrt(sum);
}
