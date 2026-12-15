import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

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
import 'recording.dart';
import 'session_store.dart';

/// The one object the screens talk to.
class LabController extends ChangeNotifier {
  LabController(
    this.native,
    this.llm,
    this.voice,
    this.store, {
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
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
  final saidAi = <bool>[]; // parallel to [said]: written by the AI path
  bool _quiet = false; // set by stopTalking
  bool answering = false;
  bool listening = false; // the microphone is open
  String heard = ''; // the words heard so far while listening
  VoiceProblem? voiceProblem; // why the last listen gave nothing
  bool voiceOnline = false; // the person let Google hear the audio
  bool downloadingVoice = false;
  String caption = ''; // the last thing said, saved or not
  String lastResult = ''; // the last result sentence, for saying it again
  int _speaking = 0;
  bool get speaking => _speaking > 0;
  String _fixedConclusion = '';
  bool isReplay = false; // stays true until the next experiment is started
  List<Sample> samples = [];
  List<double> plot = [];
  List<double> fitPlot =
      []; // the fitted line, same points as [plot], magnet only
  bool busy = false;
  double ballCm = 4.0; // diameter of the ball, sets the pixel scale
  int swings = 0; // live count while measuring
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
  final _done = <Tool>{};
  int _session = 0; // raised when an experiment starts or the screen is left
  Completer<void>? _measureDone;
  DateTime? _savedWhen;
  String _title = '';
  final _asked = <String>[];
  bool _stale(int s) => s != _session;

  /// Leaving a screen: end any run, drop everything still in flight and go quiet.
  /// Does not notify, so it is safe to call from dispose.
  void leave() {
    _session++;
    _quiet = true;
    if (_measureDone?.isCompleted == false) _measureDone!.complete();
    voice.stop();
  }

  Future<void> _sayIn(int s, String text, {bool ai = false, bool record = true}) async {
    if (_stale(s)) return;
    await say(text, ai: ai, record: record);
  }
  int _decisions = 0; // AI choices in this experiment, the plan included
  bool _repeated = false, _repeatPending = false;

  int get okRuns => runs.where((r) => r.ok).length;
  double get nextLengthCm =>
      plan.valuesCm[okRuns.clamp(0, plan.valuesCm.length - 1)];
  bool get finished => state == LabState.fitted || state == LabState.saved;

  /// The next thing needed is another pendulum run.
  bool get wantsRun =>
      !finished && (okRuns < plan.valuesCm.length || _repeatPending);

  /// Language and ball size from the last launch. Damaged or missing settings are ignored.
  Future<void> loadSettings() async {
    final p = await store.readPrefs();
    final l = p['lang'];
    if (l == 'hi' || l == 'en') lang = l as String;
    final b = p['ballCm'];
    if (b is num && b >= 1 && b <= 8) ballCm = b.toDouble();
    notifyListeners();
  }

  Future<void> _savePrefs() async {
    try {
      await store.writePrefs({'lang': lang, 'ballCm': ballCm});
    } catch (_) {}
  }

  Future<void> setLang(String l) async {
    lang = l;
    notifyListeners();
    await _savePrefs();
  }

  Future<void> setBallCm(double v) async {
    ballCm = v;
    await _savePrefs();
  }

  /// [record] false is for guidance, which is spoken and shown but not kept in the practical record.
  Future<void> say(String text, {bool ai = false, bool record = true}) async {
    if (ai && _quiet) return;
    caption = text;
    if (record) {
      said.add(text);
      saidAi.add(ai);
    }
    _speaking++;
    notifyListeners();
    try {
      await voice.speak(text, lang: lang);
    } finally {
      _speaking--;
    }
  }

  /// Opens the microphone. Returns what was said, or null after saying why nothing came.
  Future<String?> hear() async {
    if (listening) return null;
    listening = true;
    heard = '';
    voiceProblem = null;
    notifyListeners();
    String? said;
    try {
      said = await voice.listen(
        lang: lang,
        online: voiceOnline,
        onPartial: (t) {
          heard = t;
          notifyListeners();
        },
      );
    } finally {
      listening = false;
      notifyListeners();
    }
    if (said != null && said.trim().isNotEmpty) return said;
    final why = voice.lastProblem ?? VoiceProblem.noSpeech;
    voiceProblem = why;
    _log('check', 'voice: ${why.name} ${voice.lastError}'.trim());
    await say(
      tr(why == VoiceProblem.noSpeech ? 'notHeard' : 'voice_${why.name}', lang),
      record: false,
    );
    return null;
  }

  /// Fetches the offline speech pack for the current language.
  Future<void> downloadVoicePack() async {
    downloadingVoice = true;
    notifyListeners();
    String r;
    try {
      r = await native.downloadVoicePack(Voice.locale(lang));
    } catch (_) {
      r = 'failed';
    }
    downloadingVoice = false;
    _log('check', 'voice pack download: $r');
    if (r == 'done') voiceProblem = null;
    await say(
      tr(switch (r) {
        'done' => 'voicePackReady',
        'scheduled' => 'voicePackScheduled',
        _ => 'voicePackFailed',
      }, lang),
      record: false,
    );
  }

  /// The person chose to let Google hear the audio. Used for this session only.
  void useOnlineVoice() {
    voiceOnline = true;
    voiceProblem = null;
    _log('check', 'online voice chosen');
    notifyListeners();
  }

  /// Second tap on the microphone: stop and use what was heard.
  Future<void> stopListening() => voice.finish();

  /// A follow-up question about the result. The numbers it may quote are the ledger's.
  Future<void> askAbout(String question) async {
    var q = question.trim();
    if (q.isEmpty || answering) return;
    if (q.length > 300) q = q.substring(0, 300);
    if (!aiAvailable) {
      await say(tr('ai_${(aiProblem ?? LlmProblem.failed).name}', lang));
      return;
    }
    final session = _session;
    answering = true;
    _quiet = false;
    notifyListeners();
    try {
      await _sayExplanation(session, question: q);
      aiWorked();
      if (!_stale(session)) {
        _asked.add(q);
        if (_savedWhen != null) await _saveSession();
      }
    } catch (e) {
      aiFailed(e);
    } finally {
      answering = false;
      notifyListeners();
    }
  }

  Future<void> _sayExplanation(int session, {String? question}) async {
    await for (final s in explain(ledger, lang, llm, question: question)) {
      if (_quiet || _stale(session)) break;
      await say(s, ai: s != tr('removed', lang));
    }
  }

  void _log(String kind, String detail, {String? runId}) =>
      ledger.log(AuditEvent(kind, detail, runId: runId));

  void start(Experiment e) {
    question = '';
    _reset(planByKeywords(e == Experiment.magnet ? 'magnet' : 'pendulum'));
  }

  void _reset(ExperimentPlan p) {
    plan = p;
    runs.clear();
    said.clear();
    saidAi.clear();
    caption = lastResult = '';
    ledger.clear();
    samples = [];
    plot = [];
    fitPlot = [];
    magnet = MagnetRun();
    state = LabState.setup;
    _session++;
    if (_measureDone?.isCompleted == false) _measureDone!.complete();
    _savedWhen = null;
    _asked.clear();
    isReplay = false;
    _fixedConclusion = '';
    _done.clear();
    _decisions = 0;
    _repeated = _repeatPending = false;
    notifyListeners();
  }

  /// Returns the experiment to open, or unsupported.
  Future<Experiment> ask(String q) async {
    busy = true;
    notifyListeners();
    var p = planByKeywords(q);
    if (aiAvailable) {
      var failed = false;
      p = await planQuestion(
        q,
        llm,
        onError: (e) {
          failed = true;
          aiFailed(e);
        },
      );
      if (!failed) aiWorked();
    }
    busy = false;
    question = q;
    if (p.experiment == Experiment.unsupported) {
      notifyListeners();
      await say(tr('unsupported', lang));
    } else {
      final asked = _problem == null && llm.isReady;
      _reset(p);
      if (asked) _decisions = 1;
      _log(
        'tool',
        'plan(${p.experiment.name}, ${p.valuesCm}) from "${q.trim()}"',
      );
    }
    return p.experiment;
  }

  /// One pendulum run: collect frames until 10 full swings or 30 s.
  Future<RunResult?> measure(double lengthCm, {required bool eyesFree}) async {
    final session = _session;
    state = LabState.ready;
    samples = [];
    plot = [];
    notifyListeners();
    final done = Completer<void>();
    _measureDone = done;
    var checkedAt = 0;
    swings = 0;
    double? first;
    final sub = native.bob().listen((f) {
      if (_stale(session)) return;
      first ??= f.sample.t;
      if (f.sample.t - first! < 1) return; // skip the hand letting go
      samples.add(f.sample);
      if (f.visible) plot.add(f.sample.x);
      if (samples.length - checkedAt < 15) return;
      checkedAt = samples.length;
      swings = countSwings([
        for (final s in samples)
          if (s.conf >= 0.5) s,
      ]);
      if (swings >= 11 && !done.isCompleted) done.complete();
      notifyListeners();
    });
    await native.startRun(eyesFree: eyesFree);
    await done.future.timeout(const Duration(seconds: 30), onTimeout: () {});
    await native.stopRun();
    await sub.cancel();
    if (_stale(session)) return null;
    return addRun(lengthCm, samples);
  }

  /// Plays a recorded run through the same analysis as a live one. Always labelled REPLAY.
  Future<RunResult?> replay(Recording r, {double speed = 1}) async {
    final session = _session;
    isReplay = true;
    ballCm = r.bobDiameterM * 100;
    state = LabState.ready;
    samples = [];
    plot = [];
    swings = 0;
    notifyListeners();
    var pending = 0.0;
    double? last;
    for (var i = 0; i < r.samples.length; i++) {
      final s = r.samples[i];
      if (last != null && speed.isFinite && speed > 0) {
        pending += (s.t - last) / speed;
        if (pending >= 0.03) {
          await Future<void>.delayed(
            Duration(microseconds: (pending * 1e6).round()),
          );
          pending = 0;
        }
      }
      if (_stale(session)) return null;
      last = s.t;
      samples.add(s);
      if (s.conf >= 0.5) plot.add(s.x);
      if (i % 15 == 14) {
        swings = countSwings([
          for (final x in samples)
            if (x.conf >= 0.5) x,
        ]);
        notifyListeners();
      }
    }
    if (_stale(session)) return null;
    return addRun(r.lengthM * 100, r.samples);
  }

  /// Judges the samples and records the numbers. Separate so tests can call it.
  RunResult addRun(double lengthCm, List<Sample> data) {
    final id = 'run${runs.length + 1}';
    final r = analysePendulum(
      id,
      data,
      lengthM: lengthCm / 100,
      bobDiameterM: ballCm / 100,
    );
    runs.add(r);
    state = LabState.measured;
    _log(
      'tool',
      '${isReplay ? 'REPLAY ' : ''}measure_pendulum($lengthCm cm) ${data.length} frames -> '
          '${r.ok ? "g=${r.g!.value.toStringAsFixed(2)}" : r.issues.map((i) => i.name).join(",")}',
      runId: id,
    );
    if (r.ok) {
      _repeatPending = false;
      ledger
        ..add(LedgerEntry('$id.l', 'string length', lengthCm, 'cm', id))
        ..add(LedgerEntry('$id.t', 'period', r.period!.value, 's', id))
        ..add(LedgerEntry('$id.g', 'g', r.g!.value, 'm/s²', id))
        ..add(
          LedgerEntry('$id.sg', 'uncertainty in g', r.g!.sigma, 'm/s²', id),
        );
    } else if (r.issues.contains(SetupIssue.lengthLooksWrong)) {
      _log('check', 'g outside 8.8-10.8 m/s², so no g is reported', runId: id);
    }
    notifyListeners();
    return r;
  }

  String describe(RunResult r) => r.ok
      ? pendulumResult(
          g: r.g!.value,
          sigma: r.g!.sigma,
          period: r.period!.value,
          lengthCm: r.lengthM * 100,
          lang: lang,
        )
      : r.issues.map((i) => issueText(i, lang)).join(' ');

  /// Speaks the result and, when all lengths are done, lets the agent finish.
  Future<void> report(RunResult r) async {
    final session = _session;
    _log('template', describe(r), runId: r.id);
    if (r.ok) lastResult = describe(r);
    await say(describe(r));
    if (_stale(session) || !r.ok || okRuns < plan.valuesCm.length) return;
    await _agent(session);
  }

  List<RunResult> get _good => [
    for (final r in runs)
      if (r.ok) r,
  ];

  /// The AI picks each next step from the allowed ones. Code does the step.
  Future<void> _agent(int session) async {
    while (state != LabState.saved && !_stale(session)) {
      final allowed = allowedTools(
        state,
        plan.experiment,
        okRuns: okRuns,
        plannedRuns: plan.valuesCm.length,
        done: _done,
        canRepeat: !_repeated,
      );
      var tool = defaultTool(allowed);
      if (allowed.length > 1 && aiAvailable && _decisions < 4) {
        _decisions++;
        var failed = false;
        tool = await nextTool(
          allowed,
          _context(),
          llm,
          onError: (e) {
            failed = true;
            aiFailed(e);
          },
        );
        if (_stale(session)) return;
        if (!failed) aiWorked();
      }
      _log('tool', tool.name);
      _done.add(tool);
      switch (tool) {
        case Tool.checkSetup:
          _repeated = true;
          _repeatPending = true;
          state = LabState.setup;
          notifyListeners();
          await _sayIn(session, tr('repeatRun', lang));
          return;
        case Tool.fit:
          await _fit(session);
        case Tool.compare:
          await _compare(session);
        case Tool.saveRecord:
          await explainAndSave(tr('recordTitlePendulum', lang), session);
        case Tool.measurePendulum || Tool.measureMagnet:
          return; // never allowed once runs are done
      }
    }
  }

  String _context() {
    final lines = [
      for (final r in _good)
        'length ${(r.lengthM * 100).round()} cm, period ${r.period!.value.toStringAsFixed(3)} s, '
            'g ${r.g!.value.toStringAsFixed(2)} ± ${r.g!.sigma.toStringAsFixed(2)}',
    ];
    return 'All planned runs are measured: ${lines.join('; ')}. '
        'fit: fit the law T against L. compare: compare and average the g values. '
        'saveRecord: explain and save. checkSetup: measure the last length once more. '
        'Choose checkSetup only if the g values disagree by more than their uncertainty.';
  }

  Future<void> _fit(int session) async {
    final good = _good;
    state = LabState.fitted;
    notifyListeners();
    if (good.length < 2 || good.first.lengthM == good.last.lengthM) return;
    final fit = fitPowerLaw([
      for (final x in good) (x: x.lengthM, y: x.period!.value),
    ]);
    ledger.add(
      LedgerEntry('fit.n', 'exponent of T against L', fit.exponent, '', 'fit'),
    );
    _log('tool', 'fit(T ∝ L^n) n=${fit.exponent.toStringAsFixed(2)}');
    final slower =
        (good.last.lengthM - good.first.lengthM) *
            (good.last.period!.value - good.first.period!.value) >
        0;
    if (slower) {
      _fixedConclusion = tr('longerSlower', lang);
      await _sayIn(session, _fixedConclusion);
    }
  }

  Future<void> _compare(int session) async {
    final good = _good;
    if (good.length < 2) return;
    for (final a in good) {
      for (final b in good) {
        final limit =
            3 * sqrt(a.g!.sigma * a.g!.sigma + b.g!.sigma * b.g!.sigma);
        if ((a.g!.value - b.g!.value).abs() > limit) {
          return _sayIn(session, tr('disagree', lang));
        }
      }
    }
    final mean = combine([for (final r in good) r.g!]);
    ledger
      ..add(LedgerEntry('g.mean', 'average g', mean.value, 'm/s²', 'fit'))
      ..add(
        LedgerEntry(
          'g.smean',
          'uncertainty in average g',
          mean.sigma,
          'm/s²',
          'fit',
        ),
      );
    await _sayIn(
      session,
      meanResult(g: mean.value, sigma: mean.sigma, lang: lang),
    );
    final last = good.last;
    await _sayIn(
      session,
      tr(
        lengthShare(last.lengthM, last.fit!) > 0.5 ? 'rulerMain' : 'timingMain',
        lang,
      ),
    );
  }

  /// Saves the record at once, lets the AI explain, then saves it again with the AI's lines.
  Future<void> explainAndSave(String title, int session) async {
    _title = title;
    _savedWhen = now();
    await _saveSession();
    if (_stale(session)) return;
    if (aiAvailable) {
      _quiet = false;
      try {
        await _sayExplanation(session);
        aiWorked();
      } catch (e) {
        aiFailed(e);
      }
      if (_stale(session)) return;
    }
    await _saveSession();
    if (_stale(session)) return;
    _log('tool', 'save_record');
    state = LabState.saved;
    notifyListeners();
    await say(tr('saved', lang));
  }

  /// Writes the current experiment to its one file. Built before the write, so leaving cannot mix experiments.
  Future<void> _saveSession() {
    final aiLines = [
      for (var i = 0; i < said.length; i++)
        if (saidAi[i]) said[i],
    ];
    final blocked = ledger.events.where((e) => e.kind == 'blocked').length;
    final magnetic = plan.experiment == Experiment.magnet;
    return store.save(
      Session(
        _savedWhen!,
        isReplay ? '$_title (REPLAY)' : _title,
        question,
        [
          for (final e in ledger.entries)
            '${sourceLabel(e.source, lang)}: ${ledgerLabel(e.label, lang)} = ${e.value.toStringAsFixed(3)} ${e.unit}',
          for (var i = 0; i < said.length; i++)
            if (!saidAi[i]) said[i],
          for (final q in _asked) 'Q: $q',
        ],
        List.of(plot),
        lang: lang,
        kind: magnetic ? 'magnet' : 'pendulum',
        aim: tr(magnetic ? 'aimMagnet' : 'aimPendulum', lang),
        method: tr(magnetic ? 'methodMagnet' : 'methodPendulum', lang),
        rows: magnetic
            ? [
                for (final r in magnet.readings)
                  [
                    '${r.cm.round()} cm',
                    '${r.field.toStringAsFixed(1)} µT',
                    '',
                  ],
              ]
            : [
                for (final r in runs)
                  [
                    '${(r.lengthM * 100).round()} cm',
                    r.period == null
                        ? '-'
                        : '${r.period!.value.toStringAsFixed(3)} s',
                    r.ok
                        ? 'g = ${r.g!.value.toStringAsFixed(2)} ± ${r.g!.sigma.toStringAsFixed(2)} m/s²'
                        : r.issues.map((i) => issueText(i, lang)).join(' '),
                  ],
              ],
        conclusion: aiLines.isNotEmpty ? aiLines.join(' ') : _fixedConclusion,
        aiSummary: aiSummaryText(aiLines.length, blocked, lang),
        model: aiLines.isEmpty ? '' : llm.name,
      ),
    );
  }

  Future<void> reportMagnet(LawFit fit) async {
    final session = _session;
    ledger
      ..add(
        LedgerEntry(
          'fit.n',
          'exponent of field against distance',
          fit.exponent,
          '',
          'magnet',
        ),
      )
      ..add(
        LedgerEntry(
          'fit.sn',
          'uncertainty in exponent',
          fit.sigma,
          '',
          'magnet',
        ),
      );
    for (final r in magnet.readings) {
      ledger
        ..add(LedgerEntry('d${r.cm}', 'distance', r.cm, 'cm', 'magnet'))
        ..add(
          LedgerEntry(
            'b${r.cm}',
            'field at ${r.cm.round()} cm',
            r.field,
            'µT',
            'magnet',
          ),
        );
    }
    final raw = await native.rawField();
    if (_stale(session)) return;
    _log(
      'tool',
      'fit(B ∝ d^n) n=${fit.exponent.toStringAsFixed(2)}, raw sensor: $raw',
    );
    state = LabState.fitted;
    final sorted = [...magnet.readings]..sort((a, b) => a.cm.compareTo(b.cm));
    plot = [for (final r in sorted) r.field];
    fitPlot = [
      for (final r in sorted) fit.k * pow(r.cm, fit.exponent).toDouble(),
    ];
    _fixedConclusion = tr('fieldFalls', lang);
    await _sayIn(
      session,
      '${magnetResult(exponent: fit.exponent, sigma: fit.sigma, lang: lang)} $_fixedConclusion',
    );
    await explainAndSave(tr('recordTitleMagnet', lang), session);
  }

  /// Keeps the last run as a recording for the replay tests and the replay button.
  Future<String> saveReplay(Directory dir, double lengthCm) async {
    final file = File(
      '${dir.path}/replay-${DateTime.now().millisecondsSinceEpoch}.json',
    );
    await file.writeAsString(
      jsonEncode(Recording(lengthCm / 100, ballCm / 100, samples).toJson()),
    );
    return file.path.split(RegExp(r'[\\/]')).last;
  }
}
