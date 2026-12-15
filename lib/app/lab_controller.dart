import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../agent/lab_machine.dart';
import '../agent/ledger.dart';
import '../agent/llm.dart';
import '../agent/planner.dart';
import '../agent/templates.dart';
import '../device/native.dart';
import '../device/voice.dart';
import '../physics/checks.dart';
import '../physics/magnet.dart';
import '../physics/pendulum.dart';
import '../physics/period.dart';
import '../physics/power_law.dart';
import '../physics/types.dart';
import 'session_store.dart';

/// The one object the screens talk to.
class LabController extends ChangeNotifier {
  LabController(this.native, this.llm, this.voice, this.store, {DateTime Function()? now}) : now = now ?? DateTime.now;
  final DateTime Function() now;
  final Native native;
  final Llm llm;
  final Voice voice;
  final SessionStore store;
  final ledger = Ledger();

  String lang = 'hi';
  String question = '';
  LabState state = LabState.idle;
  ExperimentPlan plan = const ExperimentPlan(Experiment.pendulum, [25, 100]);
  final runs = <RunResult>[];
  final said = <String>[];
  List<Sample> samples = [];
  List<double> plot = [];
  bool busy = false;
  int _thermal = 0;
  int get thermalStatus => _thermal;
  set thermalStatus(int s) {
    _thermal = s;
    notifyListeners();
  }

  bool get tooHot => _thermal >= 3;

  LlmProblem? _problem;
  DateTime _pausedUntil = DateTime(0);

  /// Null: the last AI call worked, or none was needed yet.
  LlmProblem? get aiProblem => llm.isReady ? _problem : LlmProblem.notSetUp;
  bool get basicMode => aiProblem != null;

  /// After a failure the AI is left alone for 30 s, so a dead network is not waited on at every step.
  bool get aiAvailable => llm.isReady && !now().isBefore(_pausedUntil);

  void aiFailed(Object error) {
    _problem = problemOf(error);
    _pausedUntil = now().add(const Duration(seconds: 30));
    _log('check', 'AI failed: ${_problem!.name}');
    notifyListeners();
  }

  void aiWorked() {
    _problem = null;
    notifyListeners();
  }
  MagnetRun magnet = MagnetRun();

  int get okRuns => runs.where((r) => r.ok).length;
  double get nextLengthCm => plan.valuesCm[okRuns.clamp(0, plan.valuesCm.length - 1)];
  bool get finished => state == LabState.fitted || state == LabState.saved;

  void setLang(String l) {
    lang = l;
    notifyListeners();
  }

  Future<void> say(String text) async {
    said.add(text);
    notifyListeners();
    await voice.speak(text, lang: lang);
  }

  void _log(String kind, String detail, {String? runId}) => ledger.log(AuditEvent(kind, detail, runId: runId));

  void start(Experiment e) {
    question = '';
    _reset(planByKeywords(e == Experiment.magnet ? 'magnet' : 'pendulum'));
  }

  void _reset(ExperimentPlan p) {
    plan = p;
    runs.clear();
    said.clear();
    ledger.clear();
    samples = [];
    plot = [];
    magnet = MagnetRun();
    state = LabState.setup;
    notifyListeners();
  }

  /// Returns the experiment to open, or unsupported.
  Future<Experiment> ask(String q) async {
    busy = true;
    notifyListeners();
    var p = planByKeywords(q);
    if (aiAvailable) {
      var failed = false;
      p = await planQuestion(q, llm, onError: (e) {
        failed = true;
        aiFailed(e);
      });
      if (!failed) aiWorked();
    }
    busy = false;
    question = q;
    if (p.experiment == Experiment.unsupported) {
      notifyListeners();
      await say(tr('unsupported', lang));
    } else {
      _reset(p);
      _log('tool', 'plan(${p.experiment.name}, ${p.valuesCm}) from "${q.trim()}"');
    }
    return p.experiment;
  }

  /// One pendulum run: collect frames until 10 full swings or 30 s.
  Future<RunResult> measure(double lengthCm, {required bool eyesFree}) async {
    state = LabState.ready;
    samples = [];
    plot = [];
    notifyListeners();
    final done = Completer<void>();
    var checkedAt = 0;
    double? first;
    final sub = native.bob().listen((f) {
      first ??= f.sample.t;
      if (f.sample.t - first! < 1) return; // skip the hand letting go
      samples.add(f.sample);
      if (f.visible) plot.add(f.sample.x);
      if (samples.length - checkedAt < 30) return;
      checkedAt = samples.length;
      final fit = estimatePeriod([
        for (final s in samples)
          if (s.conf >= 0.5) s,
      ]);
      if (fit != null && fit.cycles >= 11 && !done.isCompleted) done.complete();
      notifyListeners();
    });
    await native.startRun(eyesFree: eyesFree);
    await done.future.timeout(const Duration(seconds: 30), onTimeout: () {});
    await native.stopRun();
    await sub.cancel();
    return addRun(lengthCm, samples);
  }

  /// Judges the samples and records the numbers. Separate so tests can call it.
  RunResult addRun(double lengthCm, List<Sample> data) {
    final id = 'run${runs.length + 1}';
    final r = analysePendulum(id, data, lengthM: lengthCm / 100);
    runs.add(r);
    state = LabState.measured;
    _log(
      'tool',
      'measure_pendulum($lengthCm cm) ${data.length} frames -> '
          '${r.ok ? "g=${r.g!.value.toStringAsFixed(2)}" : r.issues.map((i) => i.name).join(",")}',
      runId: id,
    );
    if (r.ok) {
      ledger
        ..add(LedgerEntry('$id.l', 'string length', lengthCm, 'cm', id))
        ..add(LedgerEntry('$id.t', 'period', r.period!.value, 's', id))
        ..add(LedgerEntry('$id.g', 'g', r.g!.value, 'm/s²', id))
        ..add(LedgerEntry('$id.sg', 'uncertainty in g', r.g!.sigma, 'm/s²', id));
    } else if (r.issues.contains(SetupIssue.lengthLooksWrong)) {
      _log('check', 'g outside 8.8-10.8 m/s², so no g is reported', runId: id);
    }
    notifyListeners();
    return r;
  }

  String describe(RunResult r) => r.ok
      ? pendulumResult(g: r.g!.value, sigma: r.g!.sigma, period: r.period!.value, lengthCm: r.lengthM * 100, lang: lang)
      : r.issues.map((i) => issueText(i, lang)).join(' ');

  /// Speaks the result and, when all lengths are done, fits and explains.
  Future<void> report(RunResult r) async {
    _log('template', describe(r), runId: r.id);
    await say(describe(r));
    if (!r.ok || okRuns < plan.valuesCm.length) return;
    var tool = aiAvailable
        ? await nextTool(
            allowedTools(state, plan.experiment, okRuns: okRuns, plannedRuns: plan.valuesCm.length),
            'All planned runs are measured.',
            llm,
            onError: aiFailed,
          )
        : Tool.fit;
    if (tool == Tool.checkSetup) tool = Tool.fit; // every planned run is done
    _log('tool', tool.name);
    final good = [
      for (final x in runs)
        if (x.ok) x,
    ];
    if (good.length >= 2 && good.first.lengthM != good.last.lengthM) {
      final fit = fitPowerLaw([for (final x in good) (x: x.lengthM, y: x.period!.value)]);
      ledger.add(LedgerEntry('fit.n', 'exponent of T against L', fit.exponent, '', 'fit'));
      _log('tool', 'fit(T ∝ L^n) n=${fit.exponent.toStringAsFixed(2)}');
      final slower =
          (good.last.lengthM - good.first.lengthM) * (good.last.period!.value - good.first.period!.value) > 0;
      if (slower) await say(tr('longerSlower', lang));
    }
    state = LabState.fitted;
    notifyListeners();
    await explainAndSave('Simple pendulum');
  }

  Future<void> explainAndSave(String title) async {
    if (aiAvailable) {
      try {
        await for (final s in explain(ledger, lang, llm)) {
          await say(s);
        }
        aiWorked();
      } catch (e) {
        aiFailed(e);
      }
    }
    await store.save(
      Session(DateTime.now(), title, question, [
        for (final e in ledger.entries) '${e.source}: ${e.label} = ${e.value.toStringAsFixed(3)} ${e.unit}',
        ...said,
      ], List.of(plot)),
    );
    _log('tool', 'save_record');
    state = LabState.saved;
    notifyListeners();
    await say(tr('saved', lang));
  }

  Future<void> reportMagnet(LawFit fit) async {
    ledger
      ..add(LedgerEntry('fit.n', 'exponent of field against distance', fit.exponent, '', 'magnet'))
      ..add(LedgerEntry('fit.sn', 'uncertainty in exponent', fit.sigma, '', 'magnet'));
    for (final r in magnet.readings) {
      ledger
        ..add(LedgerEntry('d${r.cm}', 'distance', r.cm, 'cm', 'magnet'))
        ..add(LedgerEntry('b${r.cm}', 'field at ${r.cm.round()} cm', r.field, 'µT', 'magnet'));
    }
    _log('tool', 'fit(B ∝ d^n) n=${fit.exponent.toStringAsFixed(2)}, raw sensor: ${await native.rawField()}');
    state = LabState.fitted;
    plot = [for (final r in magnet.readings) r.field];
    await say('${magnetResult(exponent: fit.exponent, sigma: fit.sigma, lang: lang)} ${tr('fieldFalls', lang)}');
    await explainAndSave('Magnet field');
  }

  /// Debug only: keep a real run for the replay tests.
  Future<void> saveReplay(Directory dir, double lengthCm) async {
    await File('${dir.path}/replay-${DateTime.now().millisecondsSinceEpoch}.json').writeAsString(
      jsonEncode({
        'lengthM': lengthCm / 100,
        'bobDiameterM': 0.04,
        'samples': [
          for (final s in samples) [s.t, s.x, s.y, s.area, s.conf],
        ],
      }),
    );
  }
}
