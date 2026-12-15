import 'package:flutter/material.dart';

import '../agent/firewall.dart';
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
    final ledger = widget.lab.ledger;
    return Scaffold(
      appBar: AppBar(title: const Text('Audit log')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: const InputDecoration(labelText: 'Test the firewall: type a sentence with a number'),
            onSubmitted: (s) {
              final v = checkSentence(s, ledger.entries);
              setState(() => _verdict = v.ok ? 'TEST: allowed' : 'TEST: blocked ${v.offending.join(', ')}');
            },
          ),
          Text(_verdict, style: Theme.of(context).textTheme.titleMedium),
          const Divider(),
          const Text('Measured numbers'),
          for (final e in ledger.entries) Text('${e.source}  ${e.label} = ${e.value.toStringAsFixed(3)} ${e.unit}'),
          const Divider(),
          for (final e in ledger.events)
            ListTile(
              dense: true,
              title: Text(
                e.detail,
                style: e.kind == 'blocked' ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
              ),
              subtitle: Text('${e.at.toIso8601String().substring(11, 19)}  ${e.kind}  #${e.resultHash}'),
            ),
        ],
      ),
    );
  }
}
