import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../agent/templates.dart';
import '../app/lab_controller.dart';
import '../device/native.dart';
import '../physics/checks.dart';
import '../physics/types.dart';
import 'audit_screen.dart';
import 'plot_painter.dart';

class RunScreen extends StatefulWidget {
  const RunScreen(this.lab, {super.key, this.eyesFree = false, this.preview});
  final LabController lab;
  final bool eyesFree;
  final Widget? preview; // tests pass a placeholder
  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> {
  late final _length = TextEditingController(text: lab.nextLengthCm.round().toString());
  final _ball = TextEditingController(text: '4.0');
  var _centre = CentreTracker();
  LabController get lab => widget.lab;
  StreamSubscription<Frame>? _frames;
  StreamSubscription<List<double>>? _field;
  Frame? _frame;
  double _tilt = 0;
  bool _camera = false, _measuring = false;
  RunResult? _last;
  String _spoken = '';
  DateTime _spokenAt = DateTime(0);

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    final ok = await lab.native.requestCamera();
    if (!mounted) return;
    if (!ok) return unawaited(lab.say(tr('noCamera', lab.lang)));
    setState(() => _camera = true);
    _listen();
    _field = lab.native.field().listen((v) => _tilt = atan2(v[4], v[5]) * 180 / pi);
    if (widget.eyesFree) await lab.say(tr('setupPendulum', lab.lang));
  }

  void _listen() {
    _centre = CentreTracker();
    _frames = lab.native.bob().listen((f) {
      if (f.visible) _centre.add(f.sample.t, f.xNorm);
      setState(() => _frame = f);
      _coach();
    });
  }

  List<SetupIssue> get _issues {
    final f = _frame;
    return checkPendulumSetup(
      bobVisible: f?.visible ?? false,
      bobLuma: f?.luma ?? 0,
      tiltDeg: _tilt,
      bobXNorm: _centre.middle,
    );
  }

  double? get _lengthCm {
    final v = double.tryParse(_length.text);
    return v != null && v >= 10 && v <= 150 ? v : null;
  }

  double? get _ballSize {
    final v = double.tryParse(_ball.text);
    return v != null && v >= 1 && v <= 8 ? v : null;
  }

  /// Eyes-free: say what to fix, at most every 4 seconds.
  void _coach() {
    if (!widget.eyesFree || _measuring || lab.finished) return;
    final issues = _issues;
    var text = issues.isEmpty ? tr('start', lab.lang) : issueText(issues.first, lab.lang);
    if (issues.isNotEmpty && issues.first == SetupIssue.offCentre) {
      text = tr(_centre.middle < 0 ? 'moveLeft' : 'moveRight', lab.lang);
    }
    if (text == _spoken || DateTime.now().difference(_spokenAt).inSeconds < 4) return;
    _spoken = text;
    _spokenAt = DateTime.now();
    lab.say(text);
  }

  Future<void> _run() async {
    final cm = _lengthCm;
    if (_measuring || cm == null || _ballSize == null || !_camera || lab.tooHot || _issues.isNotEmpty) return;
    lab.ballCm = _ballSize!;
    setState(() {
      _measuring = true;
      _last = null;
    });
    // Speech finishes before the tone starts.
    if (widget.eyesFree) await lab.say(tr('measuring', lab.lang));
    await _frames?.cancel();
    _frames = null;
    final r = await lab.measure(cm, eyesFree: widget.eyesFree);
    if (!mounted) return;
    setState(() {
      _last = r;
      _measuring = false;
      _camera = false; // camera off while the result is spoken
    });
    await WidgetsBinding.instance.endOfFrame;
    await lab.report(r);
    if (!mounted || !lab.wantsRun) return;
    setState(() {
      _camera = true;
      _length.text = lab.nextLengthCm.round().toString();
    });
    _listen();
  }

  @override
  void dispose() {
    _frames?.cancel();
    _field?.cancel();
    lab.voice.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: lab,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(widget.eyesFree ? 'Eyes-free pendulum' : 'Pendulum'),
        actions: [
          IconButton(
            tooltip: 'Audit log',
            icon: const Icon(Icons.fact_check),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AuditScreen(lab))),
          ),
        ],
      ),
      body: widget.eyesFree ? _eyesFree() : _sighted(context),
    ),
  );

  Widget get _previewBox => SizedBox(
    height: 320,
    child:
        widget.preview ??
        const AspectRatio(
          aspectRatio: 3 / 4,
          child: AndroidView(viewType: 'prayog/preview'),
        ),
  );

  Widget _eyesFree() => Column(
    children: [
      if (_camera) _previewBox,
      Expanded(
        child: Semantics(
          button: true,
          label: _measuring ? tr('measuring', lab.lang) : tr('start', lab.lang),
          child: InkWell(
            onTap: _run,
            child: Center(
              child: Text(
                lab.said.isEmpty ? '' : lab.said.last,
                style: const TextStyle(fontSize: 24),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _sighted(BuildContext context) {
    final issues = _issues;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_camera) Center(child: _previewBox),
        if (!lab.finished) ...[
          TextField(
            controller: _length,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'String length, pivot to ball centre (cm)',
              errorText: _lengthCm == null ? 'Enter a length from 10 to 150 cm' : null,
            ),
          ),
          TextField(
            controller: _ball,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() => lab.ballCm = _ballSize ?? lab.ballCm),
            decoration: InputDecoration(
              labelText: 'Ball diameter (cm)',
              errorText: _ballSize == null ? 'Enter a size from 1 to 8 cm' : null,
            ),
          ),
          Text('Run ${min(lab.okRuns + 1, lab.plan.valuesCm.length)} of ${lab.plan.valuesCm.length}'),
          if (_measuring) Text('${min(lab.swings, 10)} / 10'),
          if (lab.tooHot) Text(tr('tooHot', lab.lang)),
          for (final i in issues)
            Text(issueText(i, lab.lang), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          OutlinedButton(
            onPressed: _measuring ? null : lab.native.calibrateColour,
            child: const Text('Calibrate colour (ball in the middle)'),
          ),
          FilledButton(
            onPressed: _measuring || lab.tooHot || issues.isNotEmpty || _lengthCm == null || _ballSize == null || !_camera
                ? null
                : _run,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
            child: Text(
              _measuring
                  ? tr('measuring', lab.lang)
                  : _last != null && !_last!.ok
                  ? tr('tryAgain', lab.lang)
                  : 'Start',
            ),
          ),
        ],
        plotBox(context, lab.plot),
        if (lab.basicMode) Text(tr('ai_${lab.aiProblem!.name}', lab.lang)),
        for (final s in lab.said.reversed)
          Card(
            child: Padding(padding: const EdgeInsets.all(12), child: Text(s)),
          ),
        if (kDebugMode && lab.samples.isNotEmpty && !_measuring && _last != null)
          TextButton(
            onPressed: () async => lab.saveReplay((await getExternalStorageDirectory())!, _last!.lengthM * 100),
            child: const Text('Save replay (debug)'),
          ),
      ],
    );
  }
}
