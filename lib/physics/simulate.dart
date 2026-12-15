import 'dart:math';

import 'types.dart';

/// A made-up but realistic swing in a 480 x 640 frame. Always shown to the user as SIMULATED.
List<Sample> simulateSwing({
  required double lengthM,
  double ampDeg = 7,
  double bobRadiusM = 0.02,
  double g = 9.79,
  int cycles = 13,
  double fps = 30,
  double noisePx = 0.6,
  double pxPerM = 700,
  double drop = 0,
  double jitter = 0,
  int? seed,
}) {
  final rng = Random(seed);
  double gauss() => sqrt(-2 * log(1 - rng.nextDouble())) * cos(2 * pi * rng.nextDouble());
  final th0 = ampDeg * pi / 180, r = bobRadiusM / lengthM;
  final period = 2 * pi * sqrt(lengthM * (1 + 0.4 * r * r) / g) * (1 + th0 * th0 / 16);
  final area = pi * pow(bobRadiusM * pxPerM, 2).toDouble();
  final out = <Sample>[];
  for (var i = 0; i / fps <= cycles * period + 0.02; i++) {
    final t = i / fps;
    if (rng.nextDouble() < drop) continue;
    final th = th0 * exp(-0.004 * t) * cos(2 * pi * t / period + 0.4);
    out.add(
      Sample(
        t + jitter * (2 * rng.nextDouble() - 1),
        240 + pxPerM * lengthM * sin(th) + noisePx * gauss(),
        430 + pxPerM * lengthM * (cos(th) - 1) + noisePx * gauss(),
        area,
        1,
      ),
    );
  }
  return out;
}

/// Two seconds of fake magnetometer readings with the magnet at [cm]; null means far away.
List<List<double>> simulateField(double? cm, {int? seed}) {
  final rng = Random(seed);
  double n() => 0.6 * (rng.nextDouble() - 0.5);
  final b = cm == null ? 0.0 : 20000 / (cm * cm * cm);
  return [
    for (var i = 0; i < 100; i++) [22 + b + n(), -8 + n(), -38 + n()],
  ];
}
