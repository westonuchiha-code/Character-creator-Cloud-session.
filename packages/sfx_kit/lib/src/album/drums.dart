// Copied from tool/album/lib/instruments.dart: the drums only.
/// Drums and the instruments the "samples" are made from, all synthesized
/// (no records sampled): kicks, snares, hats; Rhodes, upright bass, horns,
/// vibes, strings, piano.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'dsp.dart';

// ---- Drums ----

/// A round, thumping boom bap kick.
Float32List kick({double tone = 1, int seed = 1}) {
  final b = buf(0.5);
  final r = Rng(seed);
  var ph = 0.0;
  for (var i = 0; i < b.length; i++) {
    final t = i / sr;
    final f = 46 * tone + 110 * tone * math.exp(-t / 0.035);
    ph += tau * f / sr;
    var v = math.sin(ph) * decay(t, 0.18);
    v += r.noise * decay(t, 0.004) * 0.35; // beater click
    b[i] = sat(v, 1.8) * 0.9;
  }
  return b;
}

/// A cracking snare: a tone, a burst of noise, a short body.
Float32List snare({double tone = 1, double snap = 1, int seed = 2}) {
  final b = buf(0.4);
  final r = Rng(seed);
  final bp = Biquad.bandPass(1800 * tone, 0.8);
  final hp = Biquad.highPass(400);
  var ph = 0.0;
  for (var i = 0; i < b.length; i++) {
    final t = i / sr;
    ph += tau * (185 * tone + 60 * math.exp(-t / 0.01)) / sr;
    final body = math.sin(ph) * decay(t, 0.05) * 0.6;
    final n = hp.run(r.noise) * decay(t, 0.09 * snap) * 0.8;
    final crack = bp.run(r.noise) * decay(t, 0.015) * 1.2;
    b[i] = sat(body + n + crack, 1.6) * 0.8;
  }
  return b;
}

/// A hi-hat; [open] rings longer.
Float32List hat({bool open = false, int seed = 3}) {
  final b = buf(open ? 0.35 : 0.08);
  final r = Rng(seed);
  final hp = Biquad.highPass(7000);
  final bp = Biquad.bandPass(10000, 1.2);
  for (var i = 0; i < b.length; i++) {
    final t = i / sr;
    // Six detuned square "cymbal" partials plus noise.
    var m = 0.0;
    for (final f in [205.3, 304.4, 369.6, 522.7, 540.0, 800.0]) {
      m += (math.sin(tau * f * 8 * t) > 0 ? 1 : -1);
    }
    final v = hp.run(bp.run(m * 0.12 + r.noise * 0.6));
    b[i] = v * decay(t, open ? 0.12 : 0.018) * 0.55;
  }
  return b;
}

/// A rimshot / side stick.
Float32List rim({int seed = 4}) {
  final b = buf(0.12);
  final r = Rng(seed);
  final bp = Biquad.bandPass(2500, 3);
  for (var i = 0; i < b.length; i++) {
    final t = i / sr;
    b[i] =
        (bp.run(r.noise) * 2 + math.sin(tau * 820 * t) * 0.6) *
        decay(t, 0.012) *
        0.7;
  }
  return b;
}

/// A shaker / tambourine shake.
Float32List shaker({int seed = 5}) {
  final b = buf(0.12);
  final r = Rng(seed);
  final hp = Biquad.highPass(5000);
  for (var i = 0; i < b.length; i++) {
    final t = i / sr;
    final env = math.sin(math.pi * (t / 0.12).clamp(0, 1)) * decay(t, 0.05);
    b[i] = hp.run(r.noise) * env * 0.35;
  }
  return b;
}

// ---- Instruments ----
