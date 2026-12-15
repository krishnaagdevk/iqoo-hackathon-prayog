import 'package:flutter/material.dart';

import '../agent/lab_machine.dart';
import '../agent/templates.dart';
import '../app/lab_controller.dart';

/// The headline result, large, once the experiment is done. Empty until then.
Widget resultCard(BuildContext context, LabController lab) {
  if (!lab.finished) return const SizedBox.shrink();
  String? big, small;
  if (lab.plan.experiment == Experiment.magnet) {
    final e = lab.ledger.entries.where((e) => e.id == 'fit.n');
    final s = lab.ledger.entries.where((e) => e.id == 'fit.sn');
    if (e.isEmpty) return const SizedBox.shrink();
    big =
        'n = ${e.first.value.toStringAsFixed(2)}${s.isEmpty ? '' : ' ± ${s.first.value.toStringAsFixed(2)}'}';
    small = tr('resultMagnet', lab.lang);
  } else {
    final mean = lab.ledger.entries.where((e) => e.id == 'g.mean');
    final sm = lab.ledger.entries.where((e) => e.id == 'g.smean');
    final good = lab.runs.where((r) => r.ok).toList();
    if (mean.isNotEmpty && sm.isNotEmpty) {
      big =
          'g = ${mean.first.value.toStringAsFixed(2)} ± ${sm.first.value.toStringAsFixed(2)} m/s²';
    } else if (good.isNotEmpty) {
      final g = good.last.g!;
      big =
          'g = ${g.value.toStringAsFixed(2)} ± ${g.sigma.toStringAsFixed(2)} m/s²';
    }
    if (big == null) return const SizedBox.shrink();
    small = [
      for (final r in good)
        '${(r.lengthM * 100).round()} cm: T = ${r.period!.value.toStringAsFixed(3)} s',
    ].join('   ');
  }
  return Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Semantics(
        label: '${tr('resultTitle', lab.lang)}: $big',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('resultTitle', lab.lang),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Text(
              big,
              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
            ),
            Text(small),
            Row(
              children: [
                const Icon(Icons.straighten, size: 16),
                const SizedBox(width: 4),
                Text(
                  tr('labelMeasured', lab.lang),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
