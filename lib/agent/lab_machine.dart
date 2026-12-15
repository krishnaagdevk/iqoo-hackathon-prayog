enum Experiment { pendulum, magnet, unsupported }

enum LabState { idle, setup, ready, measured, fitted, saved }

enum Tool {
  checkSetup,
  measurePendulum,
  measureMagnet,
  fit,
  compare,
  saveRecord,
}

/// The moves the current state allows. The model may only pick one of these.
Set<Tool> allowedTools(
  LabState s,
  Experiment e, {
  required int okRuns,
  required int plannedRuns,
  Set<Tool> done = const {},
  bool canRepeat = true,
}) => switch (s) {
  LabState.idle || LabState.setup => {Tool.checkSetup},
  LabState.ready => {
    e == Experiment.magnet ? Tool.measureMagnet : Tool.measurePendulum,
  },
  LabState.measured =>
    okRuns < plannedRuns
        ? {Tool.checkSetup}
        : {Tool.fit, if (canRepeat) Tool.checkSetup},
  LabState.fitted => {
    if (e == Experiment.pendulum && !done.contains(Tool.compare)) Tool.compare,
    Tool.saveRecord,
  },
  LabState.saved => {},
};
