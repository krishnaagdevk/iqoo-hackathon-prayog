import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../agent/templates.dart';
import '../app/lab_controller.dart';
import '../app/recording.dart';
import '../device/native.dart';
import '../physics/checks.dart';
import '../physics/types.dart';
import 'ask_box.dart';
import 'audit_screen.dart';
import 'plot_painter.dart';
import 'result_card.dart';

class RunScreen extends StatefulWidget {
  const RunScreen(
    this.lab, {
    super.key,
    this.eyesFree = false,
    this.preview,
    this.replay,
    this.replaySpeed = 1,
    this.recordingsDir,
  });
  final LabController lab;
  final bool eyesFree;
  final Widget? preview; // tests pass a placeholder
  final List<Recording>? replay; // recorded runs to play instead of the camera
  final double replaySpeed; // 1 = real time
  final Future<Directory> Function()? recordingsDir; // tests pass a temp folder
  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> {
  late final _length = TextEditingController(text: _lengthText());
  late final _ball = TextEditingController(text: lab.ballCm.toString());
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

  /// Long-press on the audit icon: keep the last run as a recording (works in release builds too).
  Future<void> _saveRecording() async {
    final run = _last;
    if (_measuring || run == null || lab.samples.isEmpty) {
      await lab.say(tr('recordingNone', lab.lang), record: false);
      return;
    }
    final dir = await (widget.recordingsDir ?? () async => (await getExternalStorageDirectory())!)();
    final name = await lab.saveReplay(dir, run.lengthM * 100);
    await lab.say('${tr('recordingSaved', lab.lang)} $name', record: false);
  }

  Future<void> _calibrate() async {
    final ok = await lab.native.calibrateColour();
    if (!mounted) return;
    await lab.say(tr(ok ? 'calibrated' : 'calibrateFail', lab.lang), record: false);
  }

  bool get _live => _camera || widget.replay != null;

  String _lengthText() {
    final r = widget.replay;
    return (r == null
            ? lab.nextLengthCm
            : r[lab.okRuns % r.length].lengthM * 100)
        .round()
        .toString();
  }

  Future<void> _open() async {
    if (widget.replay != null) return; // a replay needs no camera
    final ok = await lab.native.requestCamera();
    if (!mounted) return;
    if (!ok) return unawaited(lab.say(tr('noCamera', lab.lang), record: false));
    setState(() => _camera = true);
    _listen();
    _field = lab.native.field().listen(
      (v) => _tilt = atan2(v[4], v[5]) * 180 / pi,
    );
    if (widget.eyesFree) {
      await lab.say(tr('setupPendulum', lab.lang), record: false);
      if (mounted) {
        await lab.say(useLength(lab.nextLengthCm, lab.lang), record: false);
      }
    }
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
    if (widget.replay != null) return [];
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

  /// The one thing to fix first, said as an instruction. Null when ready.
  String? get _problem {
    if (!_camera) return tr('noCamera', lab.lang);
    if (lab.tooHot) return tr('tooHot', lab.lang);
    final issues = _issues;
    if (issues.isEmpty) return null;
    if (issues.first == SetupIssue.offCentre) {
      return tr(_centre.middle < 0 ? 'moveLeft' : 'moveRight', lab.lang);
    }
    return issueText(issues.first, lab.lang);
  }

  /// Eyes-free: say what to fix, not over other speech, a new sentence at most every 4 s, the same one every 12 s.
  void _coach() {
    if (!widget.eyesFree || _measuring || lab.finished || lab.speaking) return;
    final text = _problem ?? tr('start', lab.lang);
    final since = lab.now().difference(_spokenAt).inSeconds;
    if (since < 4 || (text == _spoken && since < 12)) return;
    _spoken = text;
    _spokenAt = lab.now();
    lab.say(text, record: false);
  }

  Future<void> _run() async {
    if (lab.finished) {
      if (lab.lastResult.isNotEmpty) {
        await lab.say(lab.lastResult, record: false);
      }
      return;
    }
    final cm = _lengthCm;
    if (_measuring) return;
    if (cm == null ||
        _ballSize == null ||
        !_live ||
        lab.tooHot ||
        _issues.isNotEmpty) {
      final why = _problem;
      if (widget.eyesFree && why != null) await lab.say(why, record: false);
      return;
    }
    lab.ballCm = _ballSize!;
    setState(() {
      _measuring = true;
      _last = null;
    });
    // Speech finishes before the tone starts.
    if (widget.eyesFree) {
      await lab.say(tr('measuring', lab.lang), record: false);
      await lab.native.dim(true);
    }
    await _frames?.cancel();
    _frames = null;
    final RunResult? r;
    try {
      r = widget.replay == null
          ? await lab.measure(cm, eyesFree: widget.eyesFree)
          : await lab.replay(
              widget.replay![lab.okRuns % widget.replay!.length],
              speed: widget.replaySpeed,
            );
    } finally {
      if (widget.eyesFree) await lab.native.dim(false);
    }
    if (!mounted || r == null) return;
    setState(() {
      _last = r;
      _measuring = false;
      _camera = false; // camera off while the result is spoken
    });
    await WidgetsBinding.instance.endOfFrame;
    await lab.report(r);
    if (!mounted || !lab.wantsRun) return;
    setState(() {
      _camera = widget.replay == null;
      _length.text = _lengthText();
    });
    if (widget.replay == null) _listen();
    if (widget.eyesFree) {
      await lab.say(useLength(lab.nextLengthCm, lab.lang), record: false);
    }
  }

  @override
  void dispose() {
    _frames?.cancel();
    _field?.cancel();
    lab.leave();
    if (widget.eyesFree) lab.native.dim(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: lab,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(
          tr(
            widget.eyesFree
                ? 'titleEyesFree'
                : (widget.replay != null ? 'titleReplay' : 'titlePendulum'),
            lab.lang,
          ),
        ),
        actions: [
          if (widget.eyesFree)
            IconButton(
              tooltip: tr('calibrate', lab.lang),
              icon: const Icon(Icons.palette),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _measuring ? null : _calibrate,
            ),
          // A tap opens the audit log; a long press keeps the last run as a recording.
          Tooltip(
            message: tr('auditTip', lab.lang),
            triggerMode: TooltipTriggerMode.manual,
            child: Semantics(
              button: true,
              label: tr('auditTip', lab.lang),
              excludeSemantics: true,
              child: InkResponse(
                radius: 24,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AuditScreen(lab)),
                ),
                onLongPress: _saveRecording,
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(Icons.fact_check),
                ),
              ),
            ),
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

  Widget _eyesFree() => Semantics(
    key: const Key('eyesFree'),
    button: true,
    excludeSemantics: true,
    label: _measuring ? tr('measuring', lab.lang) : tr('start', lab.lang),
    child: InkWell(
      key: const Key('eyesFreeButton'),
      onTap: _run,
      child: Column(
        children: [
          if (_camera) IgnorePointer(child: _previewBox),
          Expanded(
            child: Center(
              child: Text(
                lab.caption,
                style: const TextStyle(fontSize: 24),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _sighted(BuildContext context) {
    final issues = _issues;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        resultCard(context, lab),
        if (widget.replay != null || lab.isReplay)
          Container(
            color: Theme.of(context).colorScheme.tertiaryContainer,
            padding: const EdgeInsets.all(12),
            child: Text(
              tr('replayBanner', lab.lang),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        if (_camera) Center(child: _previewBox),
        const SizedBox(height: 16),
        if (!lab.finished) ...[
          TextField(
            controller: _length,
            enabled: widget.replay == null,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: tr('lengthLabel', lab.lang),
              errorText: _lengthCm == null ? tr('lengthError', lab.lang) : null,
            ),
          ),
          TextField(
            controller: _ball,
            enabled: widget.replay == null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              setState(() {});
              final v = _ballSize;
              if (v != null) lab.setBallCm(v);
            },
            decoration: InputDecoration(
              labelText: tr('ballLabel', lab.lang),
              errorText: _ballSize == null ? tr('ballError', lab.lang) : null,
            ),
          ),
          Text(
            runOf(
              min(lab.okRuns + 1, lab.plan.valuesCm.length),
              lab.plan.valuesCm.length,
              lab.lang,
            ),
          ),
          if (_measuring) Text('${min(lab.swings, 10)} / 10'),
          if (lab.tooHot) Text(tr('tooHot', lab.lang)),
          for (final i in issues)
            Text(
              issueText(i, lab.lang),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          OutlinedButton(
            onPressed: _measuring ? null : _calibrate,
            child: Text(tr('calibrateLong', lab.lang)),
          ),
          FilledButton(
            onPressed:
                _measuring ||
                    lab.tooHot ||
                    issues.isNotEmpty ||
                    _lengthCm == null ||
                    _ballSize == null ||
                    !_live
                ? null
                : _run,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(64),
            ),
            child: Text(
              _measuring
                  ? tr('measuring', lab.lang)
                  : _last != null && !_last!.ok
                  ? tr('tryAgain', lab.lang)
                  : tr('startBtn', lab.lang),
            ),
          ),
        ],
        plotBox(
          context,
          lab.plot,
          xLabel: tr('axisTime', lab.lang),
          yLabel: tr('axisPosition', lab.lang),
        ),
        if (lab.basicMode) Text(tr('ai_${lab.aiProblem!.name}', lab.lang)),
        if (lab.finished) AskBox(lab),
        ...sayCards(lab),
        if (kDebugMode &&
            lab.samples.isNotEmpty &&
            !_measuring &&
            _last != null)
          TextButton(
            onPressed: () async => lab.saveReplay(
              (await getExternalStorageDirectory())!,
              _last!.lengthM * 100,
            ),
            child: Text(tr('saveReplayDebug', lab.lang)),
          ),
      ],
    );
  }
}
