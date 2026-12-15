enum Load { full, reduced, minimal }

/// What the app may still do at this heat level. NaN headroom is ignored.
Load loadFor({required int thermalStatus, required double headroom}) {
  if (thermalStatus >= 3) return Load.minimal;
  if (thermalStatus == 2 || headroom > 0.8) return Load.reduced;
  return Load.full;
}
