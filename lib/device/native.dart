import 'package:flutter/services.dart';

import 'dart:typed_data';

import '../physics/types.dart';

class Frame {
  const Frame(this.sample, this.luma, this.width);
  final Sample sample;
  final double luma, width;
  bool get visible => sample.conf >= 0.5;
  double get xNorm => sample.x / width - 0.5;
}

/// Everything Kotlin does for us. Only numbers come back.
class Native {
  static const _device = MethodChannel('prayog/device');
  static const _bob = EventChannel('prayog/bob');
  static const _field = EventChannel('prayog/field');
  static const _thermal = EventChannel('prayog/thermal');

  Stream<Frame> bob() => _bob.receiveBroadcastStream().map((e) {
    final v = e as Float64List;
    return Frame(Sample(v[0], v[1], v[2], v[3], v[4]), v[5], v[6]);
  });

  /// [t, bx, by, bz, ax, ay, az]
  Stream<List<double>> field() =>
      _field.receiveBroadcastStream().map((e) => e as Float64List);
  Stream<int> thermal() =>
      _thermal.receiveBroadcastStream().map((e) => e as int);

  Future<bool> requestCamera() async =>
      await _device.invokeMethod<bool>('requestCamera') ?? false;
  Future<void> startRun({required bool eyesFree}) =>
      _device.invokeMethod('startRun', {'eyesFree': eyesFree});
  Future<void> stopRun() => _device.invokeMethod('stopRun');
  /// 'installed', 'missing', 'unsupported' or 'unknown' for a locale such as hi-IN.
  Future<String> voicePack(String tag) async =>
      await _device.invokeMethod<String>('voicePack', {'tag': tag}) ??
      'unknown';

  /// 'done', 'scheduled', 'failed' or 'unsupported'. Can take a minute.
  Future<String> downloadVoicePack(String tag) async =>
      await _device.invokeMethod<String>('downloadVoicePack', {'tag': tag}) ??
      'failed';

  Future<void> dim(bool on) => _device.invokeMethod('dim', {'on': on});
  /// True if a clear coloured ball was found in the middle and its colour saved.
  Future<bool> calibrateColour() async =>
      await _device
          .invokeMethod<bool>('calibrateColour')
          .timeout(const Duration(seconds: 3), onTimeout: () => false) ??
      false;
  Future<bool> rawField() async =>
      await _device.invokeMethod<bool>('rawField') ?? false;
  Future<String> writePdf(
    String title,
    List<List<String>> sections,
    List<double> plot,
    int plotAfter,
    String xLabel,
    String yLabel,
  ) async => (await _device.invokeMethod<String>('writePdf', {
    'title': title,
    'sections': sections,
    'plot': plot,
    'plotAfter': plotAfter,
    'xLabel': xLabel,
    'yLabel': yLabel,
  }))!;
}
