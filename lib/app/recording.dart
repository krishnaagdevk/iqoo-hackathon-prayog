import 'dart:convert';

import 'package:flutter/services.dart';

import '../physics/types.dart';

/// A real tracked run: the same JSON the debug "Save replay" button writes.
class Recording {
  const Recording(this.lengthM, this.bobDiameterM, this.samples);
  final double lengthM, bobDiameterM;
  final List<Sample> samples;

  factory Recording.fromJson(Map<String, dynamic> j) => Recording(
    (j['lengthM'] as num).toDouble(),
    (j['bobDiameterM'] as num).toDouble(),
    [
      for (final s in j['samples'] as List)
        Sample(
          (s[0] as num).toDouble(),
          (s[1] as num).toDouble(),
          (s[2] as num).toDouble(),
          (s[3] as num).toDouble(),
          (s[4] as num).toDouble(),
        ),
    ],
  );

  Map<String, dynamic> toJson() => {
    'lengthM': lengthM,
    'bobDiameterM': bobDiameterM,
    'samples': [
      for (final s in samples) [s.t, s.x, s.y, s.area, s.conf],
    ],
  };
}

/// The recordings bundled in assets/replay, in name order. Empty if there are none.
Future<List<Recording>> loadRecordings([AssetBundle? bundle]) async {
  final b = bundle ?? rootBundle;
  try {
    final names = [
      for (final a in (await AssetManifest.loadFromAssetBundle(b)).listAssets())
        if (a.startsWith('assets/replay/') && a.endsWith('.json')) a,
    ]..sort();
    return [
      for (final n in names)
        Recording.fromJson(
          jsonDecode(await b.loadString(n)) as Map<String, dynamic>,
        ),
    ];
  } catch (_) {
    return [];
  }
}
