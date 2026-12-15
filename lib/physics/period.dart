import 'dart:math';

import 'types.dart';

/// Period of the horizontal swing, or null if it cannot be fitted.
PeriodFit? estimatePeriod(List<Sample> s) {
  if (s.length < 30) return null;
  final n = s.length;
  final tm = s.fold(0.0, (a, p) => a + p.t) / n;
  final xm = s.fold(0.0, (a, p) => a + p.x) / n;
  final t = [for (final p in s) p.t - tm];
  final x = [for (final p in s) p.x - xm];
  final peak = x.fold(0.0, (a, v) => max(a, v.abs()));
  if (peak < 5) return null;

  final crossings = _crossings(t, x, peak);
  if (crossings.length < 6) return null; // under 3 cycles
  final rough = 2 * (crossings.last - crossings.first) / (crossings.length - 1);

  var best = rough;
  var half = 0.03 * rough;
  var points = 121;
  for (var pass = 0; pass < 5; pass++) {
    final step = 2 * half / (points - 1);
    final from = best - half;
    var bestRss = double.infinity;
    for (var i = 0; i < points; i++) {
      final trial = from + i * step;
      final rss = _fit(t, x, trial).rss;
      if (rss < bestRss) {
        bestRss = rss;
        best = trial;
      }
    }
    half = 2 * step;
    points = 41;
  }
  final f = _fit(t, x, best);
  final rms = sqrt(f.rss / n);
  final duration = t.last - t.first;
  final sigma =
      sqrt(6) * rms * best * best / (pi * f.amplitude * duration * sqrt(n));
  return PeriodFit(
    best,
    sigma,
    f.amplitude,
    rms,
    (duration / best + 0.05).floor(),
  );
}

/// Zero-crossing times; hysteresis of 20% of the peak stops noise adding crossings.
List<double> _crossings(List<double> t, List<double> x, double peak) {
  final h = 0.2 * peak;
  final out = <double>[];
  var side = 0;
  var zeroAt = 0.0;
  for (var i = 1; i < x.length; i++) {
    if (x[i - 1] * x[i] < 0) {
      zeroAt = t[i - 1] + (t[i] - t[i - 1]) * x[i - 1] / (x[i - 1] - x[i]);
    }
    final now = x[i] > h ? 1 : (x[i] < -h ? -1 : 0);
    if (now != 0 && now != side) {
      if (side != 0) out.add(zeroAt);
      side = now;
    }
  }
  return out;
}

/// Full swings so far. Cheap enough to call during a run.
int countSwings(List<Sample> s) {
  if (s.length < 10) return 0;
  final mean = s.fold(0.0, (a, p) => a + p.x) / s.length;
  final x = [for (final p in s) p.x - mean];
  final peak = x.fold(0.0, (a, v) => max(a, v.abs()));
  if (peak < 5) return 0;
  final c = _crossings([for (final p in s) p.t], x, peak);
  if (c.length < 2) return 0;
  final period = 2 * (c.last - c.first) / (c.length - 1);
  return ((s.last.t - s.first.t) / period + 0.05).floor();
}

/// Linear least squares of x on cos, sin, 1, t for a fixed period.
({double rss, double amplitude}) _fit(
  List<double> t,
  List<double> x,
  double period,
) {
  final w = 2 * pi / period;
  final m = List.generate(4, (_) => List.filled(5, 0.0));
  final row = List.filled(4, 1.0);
  var yy = 0.0;
  for (var i = 0; i < t.length; i++) {
    row[0] = cos(w * t[i]);
    row[1] = sin(w * t[i]);
    row[3] = t[i];
    yy += x[i] * x[i];
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        m[r][c] += row[r] * row[c];
      }
      m[r][4] += row[r] * x[i];
    }
  }
  final b = [for (var r = 0; r < 4; r++) m[r][4]];
  for (var k = 0; k < 4; k++) {
    for (var r = k + 1; r < 4; r++) {
      final f = m[r][k] / m[k][k];
      for (var c = k; c < 5; c++) {
        m[r][c] -= f * m[k][c];
      }
    }
  }
  final c = List.filled(4, 0.0);
  for (var k = 3; k >= 0; k--) {
    var v = m[k][4];
    for (var j = k + 1; j < 4; j++) {
      v -= m[k][j] * c[j];
    }
    c[k] = v / m[k][k];
  }
  var explained = 0.0;
  for (var k = 0; k < 4; k++) {
    explained += c[k] * b[k];
  }
  return (
    rss: max(0.0, yy - explained),
    amplitude: sqrt(c[0] * c[0] + c[1] * c[1]),
  );
}
