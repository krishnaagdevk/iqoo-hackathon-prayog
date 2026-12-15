import 'dart:math';

import 'power_law.dart';

class MagnetRun {
  List<double>? baseline;
  double noise = 0;
  final readings = <({double cm, double field})>[];

  static List<double> mean(List<List<double>> s) => [
    for (var i = 0; i < 3; i++) s.fold(0.0, (a, v) => a + v[i]) / s.length,
  ];

  void setBaseline(List<List<double>> samples) {
    baseline = mean(samples);
    noise = sqrt(
      samples.fold(0.0, (a, v) => a + pow(magnetField(v, baseline!), 2)) /
          samples.length,
    );
    readings.clear();
  }

  String? add(double cm, List<List<double>> samples) {
    if (baseline == null || samples.isEmpty) return 'needBaseline';
    if (cm < 5) return 'tooClose';
    final field = magnetField(mean(samples), baseline!);
    if (field < 3 * max(noise, 0.1)) return 'weakField';
    readings.removeWhere((r) => r.cm == cm);
    readings.add((cm: cm, field: field));
    return null;
  }

  LawFit? finish(List<List<double>> endBaseline) {
    if (readings.length < 4 || magnetField(mean(endBaseline), baseline!) > 2) {
      return null;
    }
    return fitPowerLaw([for (final r in readings) (x: r.cm, y: r.field)]);
  }
}
