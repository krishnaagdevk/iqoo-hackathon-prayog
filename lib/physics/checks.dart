enum SetupIssue { bobNotFound, tooDark, phoneTilted, swingTooWide, offCentre, bobLost, tooFewPeriods, lengthLooksWrong }

/// Live checks before a run. [bobXNorm] is -0.5..0.5 across the frame.
List<SetupIssue> checkPendulumSetup({
  required bool bobVisible,
  required double bobLuma,
  required double tiltDeg,
  required double bobXNorm,
}) => [
  if (!bobVisible) SetupIssue.bobNotFound,
  if (bobVisible && bobLuma < 70) SetupIssue.tooDark,
  if (tiltDeg.abs() > 2) SetupIssue.phoneTilted,
  if (bobVisible && bobXNorm.abs() > 0.25) SetupIssue.offCentre,
];
