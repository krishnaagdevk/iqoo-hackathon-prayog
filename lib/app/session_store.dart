import 'dart:convert';
import 'dart:io';

import '../agent/templates.dart';

class Session {
  Session(
    this.when,
    this.title,
    this.question,
    this.lines,
    this.plot, {
    this.lang = 'en',
    this.aim = '',
    this.method = '',
    this.rows = const [],
    this.conclusion = '',
    this.aiSummary = '',
    this.model = '',
    this.kind = 'pendulum',
  });
  final DateTime when;
  final String title, question;
  final List<String>
  lines; // result lines: measured numbers and fixed sentences
  final List<double> plot;
  final String lang, aim, method, conclusion, aiSummary, model;
  final String kind; // 'pendulum' or 'magnet'
  final List<List<String>>
  rows; // one per run: length, period, g or the reason it failed

  Map<String, dynamic> toJson() => {
    'when': when.toIso8601String(),
    'title': title,
    'question': question,
    'lines': lines,
    'plot': plot,
    'lang': lang,
    'aim': aim,
    'method': method,
    'rows': rows,
    'conclusion': conclusion,
    'aiSummary': aiSummary,
    'model': model,
    'kind': kind,
  };

  factory Session.fromJson(Map<String, dynamic> j) => Session(
    DateTime.parse(j['when'] as String),
    j['title'] as String,
    j['question'] as String,
    List<String>.from(j['lines'] as List),
    [for (final v in j['plot'] as List) (v as num).toDouble()],
    lang: j['lang'] as String? ?? 'en',
    aim: j['aim'] as String? ?? '',
    method: j['method'] as String? ?? '',
    rows: [
      for (final r in (j['rows'] as List? ?? const []))
        List<String>.from(r as List),
    ],
    conclusion: j['conclusion'] as String? ?? '',
    aiSummary: j['aiSummary'] as String? ?? '',
    model: j['model'] as String? ?? '',
    kind: j['kind'] as String? ?? 'pendulum',
  );
}

class SessionStore {
  SessionStore(this.dir);
  final Future<Directory> Function() dir;

  /// Small settings (language, ball size) in one file next to the records.
  Future<Map<String, dynamic>> readPrefs() async {
    try {
      final f = File('${(await dir()).path}/prefs.txt');
      return jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> writePrefs(Map<String, dynamic> prefs) async {
    final f = File('${(await dir()).path}/prefs.txt');
    await f.writeAsString(jsonEncode(prefs), flush: true);
  }

  Future<void> save(Session s) async {
    final d = await dir();
    final file = File(
      '${d.path}/session-${s.when.millisecondsSinceEpoch}.json',
    );
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode(s.toJson()), flush: true);
    await tmp.rename(file.path);
  }

  Future<List<Session>> list() async {
    final out = <Session>[];
    await for (final f in (await dir()).list()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      try {
        out.add(
          Session.fromJson(
            jsonDecode(await f.readAsString()) as Map<String, dynamic>,
          ),
        );
      } catch (_) {
        // A damaged file must not hide the others.
      }
    }
    return out..sort((a, b) => b.when.compareTo(a.when));
  }
}

/// The practical record as [heading, text] sections, in the session's language.
List<List<String>> recordSections(Session s) {
  String or(String v) => v.isEmpty ? '-' : v;
  final l = s.lang;
  return [
    [tr('pdfDate', l), s.when.toString().substring(0, 16)],
    [tr('pdfAim', l), or(s.aim)],
    [tr('pdfQuestion', l), or(s.question)],
    [tr('pdfMethod', l), or(s.method)],
    [
      tr(s.kind == 'magnet' ? 'pdfRunsMagnet' : 'pdfRuns', l),
      s.rows.isEmpty ? '-' : s.rows.map((r) => r.join('   ')).join('\n'),
    ],
    [tr('pdfResult', l), s.lines.isEmpty ? '-' : s.lines.join('\n')],
    [tr('pdfConclusion', l), or(s.conclusion)],
    [tr('pdfAi', l), or(s.aiSummary)],
    [tr('pdfModel', l), s.model.isEmpty ? tr('noModel', l) : s.model],
  ];
}

/// The plot is drawn after this section (the table of runs).
int recordPlotAfter(Session s) => 4;

/// The (x, y) labels for a record's plot.
(String, String) recordAxes(Session s, String lang) => s.kind == 'magnet'
    ? (tr('axisDistance', lang), tr('axisField', lang))
    : (tr('axisTime', lang), tr('axisPosition', lang));
