import 'dart:async';

import 'package:prayog/device/native.dart';
import 'package:prayog/device/voice.dart';
import 'package:prayog/physics/types.dart';

import 'synthetic.dart';

class FakeNative extends Native {
  final bobs = StreamController<Frame>.broadcast(sync: true);
  final fields = StreamController<List<double>>.broadcast(sync: true);
  final calls = <String>[];
  final dims = <bool>[];
  @override
  Future<void> dim(bool on) async => dims.add(on);
  String packStatus = 'missing', downloadResult = 'done';
  final downloads = <String>[];
  @override
  Future<String> voicePack(String tag) async => packStatus;
  @override
  Future<String> downloadVoicePack(String tag) async {
    downloads.add(tag);
    return downloadResult;
  }

  @override
  Stream<Frame> bob() => bobs.stream;
  @override
  Stream<List<double>> field() => fields.stream;
  @override
  Future<bool> requestCamera() async => true;
  @override
  Future<void> startRun({required bool eyesFree}) async => calls.add('start');
  @override
  Future<void> stopRun() async => calls.add('stop');
  bool calibrateResult = true;
  @override
  Future<bool> calibrateColour() async {
    calls.add('calibrate');
    return calibrateResult;
  }

  /// One frame of a 640 px wide picture.
  void frame(double t, double xNorm, {bool visible = true}) => bobs.add(
    Frame(Sample(t, 640 * (xNorm + .5), 200, 600, visible ? 1 : 0), 150, 640),
  );

  void swing(double lengthM, {double ampDeg = 7}) {
    for (final s in syntheticSwing(
      lengthM: lengthM,
      ampDeg: ampDeg,
      cycles: 14,
    )) {
      bobs.add(Frame(s, 150, 640));
    }
  }
}

/// Records what was said. [gate] holds speech open until completed.
class FakeVoice extends Voice {
  final spoken = <String>[];
  Completer<void>? gate;
  int stops = 0;
  String? heard; // what listen() returns; null means nothing was heard
  VoiceProblem? problem; // why, when nothing was heard
  List<String> partials = []; // words shown while listening
  Completer<void>? listenGate; // holds listen() open until completed
  int finishes = 0;
  bool? lastOnline;
  @override
  Future<String?> listen({
    required String lang,
    void Function(String)? onPartial,
    bool online = false,
  }) async {
    lastOnline = online;
    lastProblem = problem;
    for (final p in partials) {
      onPartial?.call(p);
    }
    await listenGate?.future;
    return heard;
  }

  @override
  Future<void> finish() async {
    finishes++;
    if (listenGate?.isCompleted == false) listenGate!.complete();
  }

  @override
  Future<void> speak(String text, {required String lang}) async {
    spoken.add(text);
    await gate?.future;
  }

  @override
  Future<void> stop() async => stops++;
}
