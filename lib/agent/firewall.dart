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
  'cm': 'cm',
  'µT': 'µT',
  'μT': 'µT',
  'm': 'm',
  's': 's',
  '%': '%',
  '°': '°',
};

final _number = RegExp(r'(?<![\d.])(?:(?<=^|[\s(=:])-)?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?');
final _letter = RegExp(r'[A-Za-zऀ-ॿ]');

String _normalise(String s) {
  var out = s.replaceAllMapped(RegExp('[०-९]'), (m) => '${m[0]!.codeUnitAt(0) - 0x0966}');
  out = out.replaceAll('m/s^2', 'm/s²').replaceAll('m/s2', 'm/s²');
  return out.replaceAllMapped(RegExp(r'''[^\s,.;:!?।()"'\-]+'''), (m) {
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

/// True only if every number in [sentence] matches a measured value (and unit).
Verdict checkSentence(String sentence, List<LedgerEntry> ledger) {
  if (sentence.trim().isEmpty) return const Verdict(false, []);
  final s = _normalise(sentence);
  final matches = _number.allMatches(s).toList();
  final bad = <String>[];
  for (var i = 0; i < matches.length; i++) {
    final m = matches[i];
    final text = m[0]!;
    final n = double.parse(text);
    var unit = _unitAt(s, m.end);
    // "a ± b unit": both numbers take the unit.
    if (unit == null && i + 1 < matches.length && s.substring(m.end, matches[i + 1].start).trim() == '±') {
      unit = _unitAt(s, matches[i + 1].end);
    }
    if (unit == null && n >= 1 && n <= 4 && !text.contains('.')) continue; // "2 lengths"
    final dot = text.indexOf('.');
    final decimals = dot < 0 ? 0 : text.substring(dot + 1).split(RegExp('[eE]')).first.length;
    final tolerance = 0.5 * pow(10, -decimals);
    final found = ledger.any((e) {
      final diff = (n - e.value).abs();
      final close = e.value == 0 ? diff == 0 : diff <= tolerance + 1e-12 && diff / e.value.abs() <= 0.01;
      return close && (unit ?? '') == e.unit;
    });
    if (!found) bad.add(unit == null ? text : '$text $unit');
  }
  return Verdict(bad.isEmpty, bad);
}
