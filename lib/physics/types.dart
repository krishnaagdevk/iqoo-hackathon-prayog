import 'checks.dart';

/// One tracked frame: seconds, pixels, blob area px², confidence 0..1.
class Sample {
  const Sample(this.t, this.x, this.y, this.area, this.conf);
  final double t, x, y, area, conf;
}

class PeriodFit {
  const PeriodFit(
    this.period,
    this.sigma,
    this.amplitudePx,
    this.rmsPx,
    this.cycles,
  );
  final double period, sigma, amplitudePx, rmsPx;
  final int cycles;
}

class Measured {
  const Measured(this.value, this.sigma, this.unit);
  final double value, sigma;
  final String unit;
}

class RunResult {
  const RunResult(
    this.id,
    this.lengthM,
    this.fit,
    this.angleDeg,
    this.period,
    this.g,
    this.issues,
  );
  final String id;
  final double lengthM;
  final PeriodFit? fit;
  final double? angleDeg;
  final Measured? period, g;
  final List<SetupIssue> issues;
  bool get ok => issues.isEmpty;
}
