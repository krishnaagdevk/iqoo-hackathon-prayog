import 'dart:convert';
import 'dart:io';

class Session {
  Session(this.when, this.title, this.question, this.lines, this.plot);
  final DateTime when;
  final String title, question;
  final List<String> lines;
  final List<double> plot;

  Map<String, dynamic> toJson() => {
    'when': when.toIso8601String(),
    'title': title,
    'question': question,
    'lines': lines,
    'plot': plot,
  };

  factory Session.fromJson(Map<String, dynamic> j) => Session(
    DateTime.parse(j['when'] as String),
    j['title'] as String,
    j['question'] as String,
    List<String>.from(j['lines'] as List),
    [for (final v in j['plot'] as List) (v as num).toDouble()],
  );
}

class SessionStore {
  SessionStore(this.dir);
  final Future<Directory> Function() dir;

  Future<void> save(Session s) async {
    final d = await dir();
    final file = File('${d.path}/session-${s.when.millisecondsSinceEpoch}.json');
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode(s.toJson()), flush: true);
    await tmp.rename(file.path);
  }

  Future<List<Session>> list() async {
    final out = <Session>[];
    await for (final f in (await dir()).list()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      try {
        out.add(Session.fromJson(jsonDecode(await f.readAsString()) as Map<String, dynamic>));
      } catch (_) {
        // A damaged file must not hide the others.
      }
    }
    return out..sort((a, b) => b.when.compareTo(a.when));
  }
}
