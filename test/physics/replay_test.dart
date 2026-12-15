import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayog/app/recording.dart';
import 'package:prayog/physics/pendulum.dart';

import '../support/synthetic.dart';

Iterable<File> jsons(String dir) => Directory(dir).existsSync()
    ? Directory(dir)
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
    : const [];

RunResultOf analyseFile(File f) {
  final r = Recording.fromJson(
    jsonDecode(f.readAsStringSync()) as Map<String, dynamic>,
  );
  return RunResultOf(
    r,
    analysePendulum(
      'r',
      r.samples,
      lengthM: r.lengthM,
      bobDiameterM: r.bobDiameterM,
    ),
  );
}

class RunResultOf {
  RunResultOf(this.recording, this.result);
  final Recording recording;
  final dynamic result;
}

void main() {
  test('a recording survives JSON', () {
    final r = Recording(0.25, 0.04, syntheticSwing(lengthM: .25, ampDeg: 7));
    final back = Recording.fromJson(
      jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>,
    );
    expect(back.lengthM, 0.25);
    expect(back.bobDiameterM, 0.04);
    expect(back.samples.length, r.samples.length);
    expect(back.samples[5].x, r.samples[5].x);
    expect(back.samples[5].conf, r.samples[5].conf);
  });

  final good = jsons('test/replays').toList();
  test('every real recording gives g within 2% of 9.79', () {
    for (final f in good) {
      final r = analyseFile(f).result;
      expect(r.ok, isTrue, reason: '${f.path}: ${r.issues}');
      expect(r.g!.value, closeTo(9.79, 9.79 * 0.02), reason: f.path);
    }
  }, skip: good.isEmpty ? 'needs the real recordings from Task 12' : null);

  final rejected = jsons('test/replays/rejected').toList();
  test('every rejected recording is rejected', () {
    for (final f in rejected) {
      expect(analyseFile(f).result.ok, isFalse, reason: f.path);
    }
  }, skip: rejected.isEmpty ? 'no rejected recordings yet' : null);
}
