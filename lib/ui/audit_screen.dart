import 'package:flutter/material.dart';

import '../agent/firewall.dart';
import '../agent/templates.dart';
import '../app/lab_controller.dart';

class AuditScreen extends StatefulWidget {
  const AuditScreen(this.lab, {super.key});
  final LabController lab;
  @override
  State<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends State<AuditScreen> {
  String _verdict = '';

  @override
  Widget build(BuildContext context) {
    final lab = widget.lab;
    final ledger = lab.ledger;
    return Scaffold(
      appBar: AppBar(title: Text(tr('auditTitle', lab.lang))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: InputDecoration(
              labelText: tr('firewallHint', lab.lang),
            ),
            onSubmitted: (s) {
              final v = checkSentence(s, ledger.entries);
              setState(
                () => _verdict = v.ok
                    ? tr('testAllowed', lab.lang)
                    : '${tr('testBlocked', lab.lang)} ${v.offending.join(', ')}',
              );
            },
          ),
          Text(_verdict, style: Theme.of(context).textTheme.titleMedium),
          const Divider(),
          Text(tr('measuredNumbers', lab.lang)),
          for (final e in ledger.entries)
            Text(
              '${e.source}  ${e.label} = ${e.value.toStringAsFixed(3)} ${e.unit}',
            ),
          const Divider(),
          for (final e in ledger.events)
            ListTile(
              dense: true,
              title: Text(
                e.detail,
                style: e.kind == 'blocked'
                    ? const TextStyle(decoration: TextDecoration.lineThrough)
                    : null,
              ),
              subtitle: Text(
                '${e.at.toIso8601String().substring(11, 19)}  ${e.kind}  #${e.resultHash}',
              ),
            ),
        ],
      ),
    );
  }
}
