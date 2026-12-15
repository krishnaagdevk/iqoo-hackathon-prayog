import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../agent/templates.dart';
import '../app/lab_controller.dart';
import 'ask_box.dart';
import 'audit_screen.dart';
import 'plot_painter.dart';
import 'result_card.dart';

class MagnetScreen extends StatefulWidget {
  const MagnetScreen(this.lab, {super.key});
  final LabController lab;
  @override
  State<MagnetScreen> createState() => _MagnetScreenState();
}

class _MagnetScreenState extends State<MagnetScreen> {
  LabController get lab => widget.lab;
  StreamSubscription<List<double>>? _sub;
  final _window = <List<double>>[];
  double _strength = 0;
  bool _busy = false;
  String _message = '';

  /// Which steps are current: 1 and 2 until the baseline is taken, then 3 for the distances, then 4.
  bool _current(int i) => lab.magnet.baseline == null
      ? i <= 2
      : i == (lab.magnet.readings.length < 4 ? 3 : 4);

  @override
  void initState() {
    super.initState();
    _sub = lab.native.field().listen((v) {
      final b = v.sublist(1, 4);
      _window.add(b);
      if (_window.length > 200) _window.removeAt(0);
      setState(() => _strength = sqrt(b[0] * b[0] + b[1] * b[1] + b[2] * b[2]));
    });
  }

  /// Two seconds of fresh readings.
  Future<List<List<double>>> _collect() async {
    setState(() => _busy = true);
    _window.clear();
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _busy = false);
    return List.of(_window);
  }

  Future<void> _baseline() async {
    final s = await _collect();
    if (s.isEmpty || !mounted) return;
    setState(() {
      lab.magnet.setBaseline(s);
      _message = baselineNoise(lab.magnet.noise, lab.lang);
    });
  }

  Future<void> _measure(double cm) async {
    final s = await _collect();
    if (!mounted) return;
    final why = lab.magnet.add(cm, s);
    setState(() => _message = why == null ? '' : tr(why, lab.lang));
    if (why != null) await lab.say(_message);
  }

  Future<void> _finish() async {
    final s = await _collect();
    if (!mounted) return;
    final fit = s.isEmpty ? null : lab.magnet.finish(s);
    if (fit == null) return setState(() => _message = tr('redo', lab.lang));
    await _sub?.cancel(); // sensor off before the model runs
    await lab.reportMagnet(fit);
  }

  @override
  void dispose() {
    _sub?.cancel();
    lab.leave();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: lab,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(tr('titleMagnet', lab.lang)),
        actions: [
          IconButton(
            tooltip: tr('auditTip', lab.lang),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.fact_check),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AuditScreen(lab)),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          resultCard(context, lab),
          for (var i = 1; i <= 4; i++)
            ListTile(
              dense: true,
              selected: _current(i),
              selectedColor: Theme.of(context).colorScheme.primary,
              leading: CircleAvatar(radius: 14, child: Text('$i')),
              title: Text(tr('magnetStep$i', lab.lang)),
            ),
          Text(
            '${_strength.toStringAsFixed(1)} µT',
            style: Theme.of(context).textTheme.displayMedium,
          ),
          FilledButton(
            onPressed: _busy || lab.finished ? null : _baseline,
            child: Text(tr('baselineBtn', lab.lang)),
          ),
          for (final cm in lab.plan.valuesCm)
            ListTile(
              title: Text('${cm.round()} cm'),
              subtitle: Text(
                [
                  for (final r in lab.magnet.readings)
                    if (r.cm == cm) '${r.field.toStringAsFixed(1)} µT',
                ].join(),
              ),
              trailing: OutlinedButton(
                onPressed: _busy || lab.finished ? null : () => _measure(cm),
                child: Text(tr('measureBtn', lab.lang)),
              ),
            ),
          FilledButton(
            onPressed: _busy || lab.finished || lab.magnet.readings.length < 4
                ? null
                : _finish,
            child: Text(tr('fitBtn', lab.lang)),
          ),
          if (_busy) const LinearProgressIndicator(),
          Text(_message),
          plotBox(
            context,
            lab.plot,
            xLabel: tr('axisDistance', lab.lang),
            yLabel: tr('axisField', lab.lang),
            fit: lab.fitPlot,
          ),
          if (lab.finished) AskBox(lab),
          ...sayCards(lab),
        ],
      ),
    ),
  );
}
