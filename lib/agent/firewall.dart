import 'dart:math';

import 'ledger.dart';

class Verdict {
  const Verdict(this.ok, this.offending);
  final bool ok;
  final List<String> offending;
}

const _words = <String, int>{
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'eleven': 11,
  'twelve': 12,
  'thirteen': 13,
  'fourteen': 14,
  'fifteen': 15,
  'sixteen': 16,
  'seventeen': 17,
  'eighteen': 18,
  'nineteen': 19,
  'twenty': 20,
  'thirty': 30,
  'forty': 40,
  'fifty': 50,
  'sixty': 60,
  'seventy': 70,
  'eighty': 80,
  'ninety': 90,
  'hundred': 100,
  'thousand': 1000,
  'तीन': 3,
  'चार': 4,
  'पांच': 5,
  'पाँच': 5,
  'छह': 6,
  'छः': 6,
  'सात': 7,
  'आठ': 8,
  'नौ': 9,
  'दस': 10,
  'ग्यारह': 11,
  'बारह': 12,
  'तेरह': 13,
  'चौदह': 14,
  'पंद्रह': 15,
  'पन्द्रह': 15,
  'सोलह': 16,
  'सत्रह': 17,
  'अठारह': 18,
  'उन्नीस': 19,
  'बीस': 20,
  'तीस': 30,
  'चालीस': 40,
  'पचास': 50,
  'साठ': 60,
  'सत्तर': 70,
  'अस्सी': 80,
  'नब्बे': 90,
  'सौ': 100,
  'हज़ार': 1000,
  'हजार': 1000,
};

// Longest first, so "seconds" wins over "s".
const _units = <String, String>{
  'm/s²': 'm/s²',
  'degrees': '°',
  'seconds': 's',
  'second': 's',
  'सेकंड': 's',
  'sec': 's',
  'सेकेंड': 's',
  'सेकण्ड': 's',
  'सेकेण्ड': 's',
  'centimetres': 'cm',
  'centimeters': 'cm',
  'centimetre': 'cm',
  'centimeter': 'cm',
  'metres': 'm',
  'meters': 'm',
  'metre': 'm',
  'meter': 'm',
  'cm': 'cm',
  'µT': 'µT',
  'μT': 'µT',
  'm': 'm',
  's': 's',
  '%': '%',
  '°': '°',
  'सेमी': 'cm',
  'मीटर': 'm',
  // Units nothing here is measured in, so a number carrying one matches no entry.
  'kg': 'kg',
  'km': 'km',
  'mm': 'mm',
  'ms': 'ms',
  'minutes': 'min',
  'Hz': 'Hz',
  'किलो': 'kg',
  'g': 'g',
  'N': 'N',
  'T': 'T',
};

// After a bare 1 to 4, these make it a count rather than a measurement.
const _counted = {
  'length',
  'lengths',
  'string',
  'strings',
  'run',
  'runs',
  'experiment',
  'experiments',
  'distance',
  'distances',
  'reading',
  'readings',
  'measurement',
  'measurements',
  'लंबाई',
  'लंबाइयाँ',
  'डोरी',
  'डोरियाँ',
  'डोरियों',
  'माप',
  'प्रयोग',
  'दूरी',
  'दूरियाँ',
};
final _nextWord = RegExp(r'\s*([A-Za-z\u0900-\u0963\u0966-\u097F]+)');
final _lastWord = RegExp(r'([A-Za-z\u0900-\u0963\u0966-\u097F]+)\s*$');

/// "2 lengths", "run 1": counting, not a claim about a measured value.
bool _isCount(String s, RegExpMatch m) {
  final next = _nextWord.matchAsPrefix(s, m.end)?[1]?.toLowerCase();
  final last = _lastWord.firstMatch(s.substring(0, m.start))?[1]?.toLowerCase();
  return _counted.contains(next) ||
      last == 'run' ||
      last == 'माप' ||
      last == 'रन';
}

final _number = RegExp(
  r'(?<![\d.])(?:(?<=^|[\s(=:])-)?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?',
);
final _letter = RegExp(r'[A-Za-z\u0900-\u0963\u0966-\u097F]'); // not the danda

String _normalise(String s) {
  var out = s
      .replaceAll(RegExp(r'[*_`$\\]'), '')
      .replaceAll('−', '-') // a real minus sign
      .replaceAllMapped(
        RegExp('[０-９]'),
        (m) => '${m[0]!.codeUnitAt(0) - 0xFF10}',
      )
      .replaceAllMapped(
        RegExp('[०-९]'),
        (m) => '${m[0]!.codeUnitAt(0) - 0x0966}',
      );
  out = out.replaceAllMapped(RegExp(r'(?<![\d.])\.(\d)'), (m) => '0.${m[1]}');
  // Every way of writing metres per second squared becomes one.
  out = out
      .replaceAll(
        RegExp(
          r'(metres|meters|metre|meter) per second squared',
          caseSensitive: false,
        ),
        'm/s²',
      )
      .replaceAll(RegExp(r'm\s*[·.]?\s*s\s*(⁻²|\^-2)'), 'm/s²')
      .replaceAll(
        RegExp(r'मीटर\s*(/|प्रति\s*)\s*सेक(ं|े)?(ड|ण्ड|ेंड)\s*(²|\^2|वर्ग)?'),
        'm/s²',
      )
      .replaceAll('m/s^2', 'm/s²')
      .replaceAll('m/s2', 'm/s²');
  return out.replaceAllMapped(RegExp(r"""[^\s,.;:!?।()"'\-]+"""), (m) {
    final v = _words[m[0]!.toLowerCase()];
    return v == null ? m[0]! : '$v';
  });
}

String? _unitAt(String s, int from) {
  var i = from;
  while (i < s.length && s[i] == ' ') {
    i++;
  }
  for (final u in _units.entries) {
    if (!s.startsWith(u.key, i)) continue;
    final end = i + u.key.length;
    if (end < s.length && _letter.hasMatch(s[end])) continue;
    return u.value;
  }
  return null;
}

/// The ledger value as it would be written in [unit], or null if the units do not convert.
double? _valueIn(LedgerEntry e, String unit) {
  if (e.unit == unit) return e.value;
  if (unit == 'm' && e.unit == 'cm') return e.value / 100;
  if (unit == 'cm' && e.unit == 'm') return e.value * 100;
  return null;
}

bool _close(double n, double value, double tolerance) {
  final diff = (n - value).abs();
  return value == 0
      ? diff == 0
      : diff <= tolerance + 1e-12 && diff / value.abs() <= 0.01;
}

final _uncertaintyWords = RegExp(
  r'uncertaint|error|±|अनिश्चितत|त्रुटि',
  caseSensitive: false,
);
final _negation = RegExp(r'\bnot\b|\bnever\b|नहीं');

/// Facts that are always wrong, or ratios the measurements do not show.
String? _wrongClaim(String s, List<LedgerEntry> ledger) {
  final t = s.toLowerCase();
  if (!_negation.hasMatch(t)) {
    for (final r in [
      RegExp(r'\blonger\b[^.!?।]*\b(faster|quicker|less time|shorter period)\b'),
      RegExp(r'\bshorter\b[^.!?।]*\b(slower|more time|longer period)\b'),
      RegExp(r'(लंबी|लम्बी)[^.!?।]*(तेज़|तेज|जल्दी|कम समय)'),
      RegExp(r'छोटी[^.!?।]*(धीमा|धीमी|धीरे|ज़्यादा समय|अधिक समय)'),
      RegExp(r'\b(farther|further)\b[^.!?।]*\b(stronger|increases|bigger|larger)\b'),
      RegExp(r'\b(closer|nearer)\b[^.!?।]*\b(weaker|decreases|smaller)\b'),
    ]) {
      final m = r.firstMatch(t);
      if (m != null) return m[0];
    }
  }
  // "twice", "half": only allowed about periods, and only if the measured periods really have that ratio.
  final ratios = <String, double>{
    r'twice|double|doubled|दोगुन|दुगुन|दुगन|दोगुना': 2,
    r'thrice|triple|tripled|तिगुन': 3,
    r'half|halved|आधा|आधी': 0.5,
  };
  final periods = [
    for (final e in ledger)
      if (e.id.endsWith('.t')) e.value,
  ];
  for (final MapEntry(key: words, value: ratio) in ratios.entries) {
    final m = RegExp('\\b(?:$words)').firstMatch(t) ?? RegExp(words).firstMatch(t);
    if (m == null) continue;
    final aboutTime = RegExp(r'period|time|swing|took|long|समय|आवर्तकाल|झूल').hasMatch(t);
    final aboutG = RegExp(r'\bg\b|gravity|गुरुत्व').hasMatch(t);
    var shown = false;
    for (final a in periods) {
      for (final b in periods) {
        if (a != b && ((a / b) / ratio - 1).abs() < 0.05) shown = true;
      }
    }
    if (!aboutTime || aboutG || !shown) return m[0];
  }
  return null;
}

/// True only if every number in [sentence] matches a measured value (and unit).
Verdict checkSentence(String sentence, List<LedgerEntry> ledger) {
  if (sentence.trim().isEmpty) return const Verdict(false, []);
  final s = _normalise(sentence);
  final wrong = _wrongClaim(s, ledger);
  if (wrong != null) return Verdict(false, [wrong]);
  final matches = _number.allMatches(s).toList();
  final breaks = [
    for (final m in RegExp(
      r'[;,]|\s(?:and|while|but|whereas|और|जबकि|लेकिन)\s',
    ).allMatches(s))
      m.end,
  ];
  int clauseOf(int pos) => breaks.where((e) => e <= pos).length;
  final bad = <String>[];
  final found = <(String, List<LedgerEntry>, int)>[];
  for (var i = 0; i < matches.length; i++) {
    final m = matches[i];
    final text = m[0]!;
    final n = double.parse(text);
    var unit = _unitAt(s, m.end);
    // "a ± b unit": both numbers take the unit.
    if (unit == null &&
        i + 1 < matches.length &&
        s.substring(m.end, matches[i + 1].start).trim() == '±') {
      unit = _unitAt(s, matches[i + 1].end);
    }
    if (unit == null &&
        n >= 1 &&
        n <= 4 &&
        !text.contains('.') &&
        _isCount(s, m)) {
      continue;
    }
    final dot = text.indexOf('.');
    final decimals = dot < 0
        ? 0
        : text.substring(dot + 1).split(RegExp('[eE]')).first.length;
    final tolerance = 0.5 * pow(10, -decimals);
    // Words just before this number say whether it is an uncertainty.
    final gap = s.substring(i == 0 ? 0 : matches[i - 1].end, m.start);
    final isUncertainty = _uncertaintyWords.hasMatch(gap);
    final hits = [
      for (final e in ledger)
        if (e.label.contains('uncertainty') == isUncertainty &&
            _valueIn(e, unit ?? '') != null &&
            _close(n, _valueIn(e, unit ?? '')!, tolerance))
          e,
    ];
    final shown = unit == null ? text : '$text $unit';
    hits.isEmpty ? bad.add(shown) : found.add((shown, hits, clauseOf(m.start)));
  }
  // Each clause that names one string length: its other numbers must come from that run.
  // A clause that names none keeps the length of the one before it.
  Set<String>? context;
  final clauses = {for (final f in found) f.$3}.toList()..sort();
  for (final c in clauses) {
    final inClause = [
      for (final f in found)
        if (f.$3 == c) f,
    ];
    bool isLength(LedgerEntry e) => e.id.endsWith('.l');
    final lengths = {
      for (final (_, hits, _) in inClause)
        for (final e in hits)
          if (isLength(e)) e.value,
    };
    if (lengths.length == 1) {
      context = {
        for (final e in ledger)
          if (isLength(e) && e.value == lengths.single) e.source,
      };
    } else if (lengths.length > 1) {
      context = null;
    }
    if (context == null) continue;
    for (final (shown, hits, _) in inClause) {
      if (hits.any(isLength)) continue;
      if (!hits.any(
        (e) => context!.contains(e.source) || !e.source.startsWith('run'),
      )) {
        bad.add(shown);
      }
    }
  }
  return Verdict(bad.isEmpty, bad);
}
