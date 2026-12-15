enum Experiment { pendulum, magnet, unsupported }

enum LabState { idle, setup, ready, measured, fitted, saved }

enum Tool { checkSetup, measurePendulum, measureMagnet, fit, compare, saveRecord }

/// The moves the current state allows. The model may only pick one of these.
Set<Tool> allowedTools(LabState s, Experiment e, {required int okRuns, required int plannedRuns}) => switch (s) {
  LabState.idle || LabState.setup => {Tool.checkSetup},
  LabState.ready => {e == Experiment.magnet ? Tool.measureMagnet : Tool.measurePendulum},
  LabState.measured => {
    Tool.checkSetup,
    if (okRuns >= plannedRuns) Tool.fit,
    if (okRuns >= plannedRuns && okRuns >= 2) Tool.compare,
  },
  LabState.fitted => {Tool.checkSetup, Tool.compare, Tool.saveRecord},
  LabState.saved => {},
};
