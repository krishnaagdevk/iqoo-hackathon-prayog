import 'dart:math';

import 'package:prayog/physics/simulate.dart';
import 'package:prayog/physics/types.dart';

double trueT0(double lengthM, double r) => 2 * pi * sqrt(lengthM * (1 + 0.4 * (r / lengthM) * (r / lengthM)) / 9.81);
double trueT(double lengthM, double ampDeg, [double r = 0.02]) {
  final th = ampDeg * pi / 180;
  return trueT0(lengthM, r) * (1 + th * th / 16);
}

List<Sample> syntheticSwing({
  required double lengthM,
  required double ampDeg,
  int cycles = 12,
  double fps = 60,
  double noisePx = 0.5,
  double drop = 0,
  double jitter = 0,
}) => simulateSwing(
  lengthM: lengthM,
  ampDeg: ampDeg,
  cycles: cycles,
  fps: fps,
  noisePx: noisePx,
  drop: drop,
  jitter: jitter,
  g: 9.81,
  seed: 1,
);
