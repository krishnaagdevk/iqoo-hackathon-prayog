import 'dart:math';

import 'package:prayog/physics/types.dart';

double trueT0(double lengthM, double r) =>
    2 * pi * sqrt(lengthM * (1 + 0.4 * (r / lengthM) * (r / lengthM)) / 9.81);
double trueT(double lengthM, double ampDeg, [double r = 0.02]) {
  final th = ampDeg * pi / 180;
  return trueT0(lengthM, r) * (1 + th * th / 16);
}

List<Sample> syntheticSwing({
  required double lengthM,
  required double ampDeg,
  double bobRadiusM = 0.02,
  int cycles = 12,
  double fps = 60,
  double noisePx = 0.5,
  double pxPerM = 700,
  int seed = 1,
  double drop = 0,
  double jitter = 0,
}) {
  final rng = Random(seed);
  double gauss() =>
      sqrt(-2 * log(1 - rng.nextDouble())) * cos(2 * pi * rng.nextDouble());
  final th0 = ampDeg * pi / 180, period = trueT(lengthM, ampDeg, bobRadiusM);
  final area = pi * pow(bobRadiusM * pxPerM, 2).toDouble();
  final out = <Sample>[];
  for (var i = 0; i / fps <= cycles * period + 0.02; i++) {
    final t = i / fps;
    if (rng.nextDouble() < drop) continue;
    final th = th0 * exp(-0.004 * t) * cos(2 * pi * t / period + 0.4);
    out.add(
      Sample(
        t + jitter * (2 * rng.nextDouble() - 1),
        320 + pxPerM * lengthM * sin(th) + noisePx * gauss(),
        pxPerM * lengthM * cos(th) + noisePx * gauss(),
        area,
        1,
      ),
    );
  }
  return out;
}
