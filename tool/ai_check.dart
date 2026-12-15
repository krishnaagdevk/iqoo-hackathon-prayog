// Checks the Gemini settings in .env from this computer: dart run tool/ai_check.dart
// Add --eval to score the 40 questions in test/agent/questions.json (needs at least 36 right).
// Never prints the key.
import 'dart:convert';
import 'dart:io';

import 'package:prayog/agent/cloud_llm.dart';
import 'package:prayog/agent/ledger.dart';
import 'package:prayog/agent/llm.dart';
import 'package:prayog/agent/planner.dart';

Future<void> main(List<String> args) async {
  final env = <String, String>{};
  for (final line in File('.env').readAsLinesSync()) {
    final i = line.indexOf('=');
    if (i > 0 && !line.startsWith('#')) {
      env[line.substring(0, i).trim()] = line.substring(i + 1).trim();
    }
  }
  final llm = CloudLlm(
    key: env['LLM_API_KEY'] ?? '',
    baseUrl: env['LLM_BASE_URL'] ?? '',
    model: env['MODEL_ID'] ?? '',
  );
  try {
    stdout.writeln('model: ${llm.name}');
    if (args.contains('--eval')) return await eval(llm);
    final clock = Stopwatch()..start();
    Object? why;
    final plan = await planQuestion(
      'क्या लंबी डोरी से झूला धीमा होता है?',
      llm,
      onError: (e) => why = e,
    );
    if (why != null) throw why!;
    stdout.writeln(
      'plan: ${plan.experiment.name} in ${clock.elapsedMilliseconds} ms',
    );
    for (final lang in ['hi', 'en']) {
      final ledger = Ledger()
        ..add(const LedgerEntry('run1.l', 'string length', 100, 'cm', 'run1'))
        ..add(const LedgerEntry('run1.t', 'period', 2.006, 's', 'run1'))
        ..add(const LedgerEntry('run1.g', 'g', 9.79, 'm/s²', 'run1'));
      clock.reset();
      var first = 0;
      await for (final s in explain(ledger, lang, llm)) {
        if (first == 0) first = clock.elapsedMilliseconds;
        stdout.writeln('  $s');
      }
      final blocked = ledger.events.where((e) => e.kind == 'blocked').toList();
      stdout.writeln(
        '$lang: first sentence $first ms, total ${clock.elapsedMilliseconds} ms, '
        '${ledger.events.length - blocked.length} allowed, ${blocked.length} blocked',
      );
      for (final b in blocked) {
        stdout.writeln('  blocked: ${b.detail}');
      }
    }
  } catch (e) {
    stderr.writeln('FAILED: ${problemOf(e).name} ($e)');
    exit(1);
  }
}

/// Each question once, 5 s apart for free-tier limits. A failed call counts as a miss, not as the keyword answer.
Future<void> eval(CloudLlm llm) async {
  final all = (jsonDecode(
    File('test/agent/questions.json').readAsStringSync(),
  ) as List).cast<Map<String, dynamic>>();
  var right = 0;
  for (final q in all) {
    Object? why;
    final plan = await planQuestion(
      q['q'] as String,
      llm,
      onError: (e) => why = e,
    );
    final ok = why == null && plan.experiment.name == q['expect'];
    if (ok) right++;
    if (!ok) {
      stdout.writeln(
        'MISS ${q['lang']}: ${q['q']} -> ${why != null ? 'AI ${problemOf(why!).name}' : plan.experiment.name} (wanted ${q['expect']})',
      );
    }
    await Future<void>.delayed(const Duration(seconds: 5));
  }
  stdout.writeln('Gemini: $right/${all.length} (gate: 36)');
  if (right < 36) exit(1);
}
