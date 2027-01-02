/// Plays every instrument and drum once and prints what came out: length,
/// peak, level, and where its brightness sits. A way to spot a broken one.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:monster_music/drums.dart';
import 'package:monster_music/dsp.dart';
import 'package:monster_music/inst.dart';

String describe(Float32List b) {
  var peak = 0.0, sum = 0.0, diff = 0.0, bad = 0;
  for (var i = 0; i < b.length; i++) {
    final v = b[i];
    if (v.isNaN || v.isInfinite) bad++;
    if (v.abs() > peak) peak = v.abs();
    sum += v * v;
    if (i > 0) diff += (v - b[i - 1]) * (v - b[i - 1]);
  }
  // Brightness from the ratio of the slope's power to the signal's.
  final bright = sum > 0 ? math.asin(math.min(1, math.sqrt(diff / sum) / 2)) * srd / math.pi : 0;
  return '${(b.length / srd).toStringAsFixed(2)}s peak ${peak.toStringAsFixed(3)} '
      'rms ${linToDb(math.sqrt(sum / b.length)).toStringAsFixed(1)} dB bright ${bright.round()} Hz'
      '${bad > 0 ? '  BROKEN: $bad bad samples' : ''} start ${b[0].abs().toStringAsFixed(4)} end ${b.last.abs().toStringAsFixed(4)}';
}

void main() {
  for (final e in band.entries) {
    for (final m in [36, 60, 84]) {
      final b = e.value.fn(m.toDouble(), 1.0, 0.8, 7);
      final st = Stereo(b.length);
      st.l.setAll(0, b);
      st.r.setAll(0, b);
      final sh = bandShares(st).map((v) => (v * 100).toStringAsFixed(1)).join('/');
      print('${e.key.padRight(13)} $m $sh  ${describe(b)}');
    }
  }
  for (final style in ['rock', 'hop', 'soft']) {
    for (final e in kit(style).entries) {
      print('$style ${e.key} ${describe(e.value.fn(0.8, 3))}');
    }
  }
}
