import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/agent/planner.dart';

void main() {
  final all = (jsonDecode(
    File('test/agent/questions.json').readAsStringSync(),
  ) as List).cast<Map<String, dynamic>>();

  test('the question set has the agreed shape', () {
    expect(all, hasLength(40));
    int n(String l) => all.where((q) => q['lang'] == l).length;
    expect([n('hi'), n('hinglish'), n('en')], [15, 10, 15]);
    expect(
      all.where((q) => q['expect'] == 'unsupported').length,
      greaterThanOrEqualTo(8),
    );
  });

  test('keywords alone get at least 28 of 40, and misses are listed', () {
    final misses = [
      for (final q in all)
        if (planByKeywords(q['q'] as String).experiment.name != q['expect'])
          q['q'],
    ];
    expect(
      40 - misses.length,
      greaterThanOrEqualTo(28),
      reason: 'missed: $misses',
    );
  });
}
