// The `lab` versions: single waves drawn in code, morphing in our
// wavetable synth (chip_synth's Wavetable, which Waveform Painter
// draws and Sound Lab plays) and sent through fx_kit's effects chain in
// Sound Lab's order: source, then effects.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chip_synth/chip_synth.dart' show Wavetable;
import 'package:fx_kit/fx_kit.dart';

import '../dsp.dart';
import '../sound.dart';
import 'common.dart';

/// One stretch of a lab sound: when, how long, pitch from and to, place
/// in the wavetable from and to (0..1), and its level in dB.
typedef Lab = (double, double, double, double, double, double, double);

/// A cycle whose harmonics follow [weight] (by harmonic number).
List<double> _cycle(double Function(int h) weight, {int top = 60}) {
  const n = 1024;
  final out = Float64List(n);
  for (var h = 1; h <= top; h++) {
    final w = weight(h);
    if (w.abs() < 1e-4) continue;
    // Spread phases: the same sound with a rounder, less spiky wave.
    final ph = h * h * 0.37;
    for (var i = 0; i < n; i++) {
      out[i] += w * math.sin(2 * math.pi * h * i / n + ph);
    }
  }
  return out;
}

/// A mouth as a wavetable for a voice near [hz]: closed (m) at 0, then
/// oh, uh, ah, and ee at 1. Sliding along it opens and shuts the mouth.
Wavetable mouthTable(double hz) => Wavetable.fromCycles([
  for (final peaks in const [
    [(260.0, 90.0, 1.0), (1000.0, 200.0, 0.08)],
    [(500.0, 110.0, 1.0), (850.0, 130.0, 0.5), (2400.0, 250.0, 0.08)],
    [(600.0, 120.0, 1.0), (1190.0, 160.0, 0.5), (2390.0, 260.0, 0.15)],
    [(730.0, 130.0, 1.0), (1090.0, 160.0, 0.7), (2440.0, 280.0, 0.25)],
    [(300.0, 100.0, 0.8), (2250.0, 260.0, 0.7), (3000.0, 300.0, 0.4)],
  ])
    _cycle((h) {
      var w = 0.02 / h;
      for (final (f, width, g) in peaks) {
        w += g * math.exp(-math.pow((h * hz - f) / width, 2) / 2);
      }
      return w;
    }, top: math.min(60, (4000 / hz).ceil())),
]);

/// Metal and glass: from a plain sine at 0 to a few far-apart
/// overtones, to a hard crowded clang at 1.
final Wavetable metalTable = Wavetable.fromCycles([
  _cycle((h) => h == 1 ? 1 : 0),
  _cycle((h) => const {1: 1.0, 3: 0.5, 7: 0.35, 11: 0.2}[h] ?? 0),
  _cycle(
    (h) => const {1: 0.6, 5: 0.6, 9: 0.6, 13: 0.5, 17: 0.4, 23: 0.3}[h] ?? 0,
  ),
]);

/// Motors and buzz: from a hollow reed at 0 to a saw to a thin hard
/// buzz at 1.
final Wavetable buzzTable = Wavetable.fromCycles([
  _cycle((h) => h.isOdd ? 1 / h : 0),
  _cycle((h) => 1 / h),
  _cycle((h) => h < 4 ? 0.2 : 1 / math.sqrt(h), top: 40),
]);

/// Plays [parts] on [table]. [ring]: each part rings out by itself
/// instead of being held and let go.
Sig labPlay(
  Knobs k,
  Wavetable table,
  List<Lab> parts, {
  bool ring = false,
  List<EffectSpec> chain = const [],
  double tail = 0.25,
}) {
  final dry = mix([
    for (final (at0, sec, hz0, hz1, m0, m1, g) in parts)
      at(k.d(at0), db(_part(k, table, k.d(sec), hz0, hz1, m0, m1, ring), g)),
  ]);
  return fadeOut(chain.isEmpty ? dry : fx(dry, chain, tail: tail));
}

Sig _part(
  Knobs k,
  Wavetable table,
  double sec,
  double hz0,
  double hz1,
  double m0,
  double m1,
  bool ring,
) {
  final n = samples(sec);
  final out = Float64List(n);
  final up = math.min(sec * 0.2, ring ? 0.002 : 0.012);
  var ph = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate, u = i / n;
    // Pitch slides by ratio, as voices and motors do.
    final inc = k.f(hz0 * math.pow(hz1 / hz0, u).toDouble()) / sampleRate;
    ph = (ph + inc) % 1;
    final e = ring
        ? math.exp(-5 * u) * (1 - u)
        : math.min(1.0, (1 - u) / 0.25) * (1 - 0.3 * u);
    out[i] =
        table.sample(ph, m0 + (m1 - m0) * u, inc) * e * math.min(1.0, t / up);
  }
  return out;
}

/// A steady stretch for a loop: [hz] must fit the loop already.
Sig labHold(double sec, Wavetable table, double hz, Curve morph) {
  final out = Float64List(samples(sec));
  final inc = hz / sampleRate;
  for (var i = 0; i < out.length; i++) {
    out[i] = table.sample((i * inc) % 1, morph(i / sampleRate), inc);
  }
  return out;
}

EffectSpec _fx(EffectKind kind, Map<String, double> v) =>
    EffectSpec(kind, values: v);

/// The chains, named for what they do.
final labWide = [
  chorusSpec(rate: 0.9, depth: 4, mix: 0.45),
  reverbSpec(size: 0.25, mix: 0.14),
];
final labEcho = [
  chorusSpec(mix: 0.35),
  echoSpec(ms: 110, feedback: 0.35, mix: 0.3),
];
final labDirt = [
  _fx(EffectKind.drive, {'drive': 14, 'tone': 5200}),
  _fx(EffectKind.eq, {'low': 3, 'mid': 2}),
];
final labCrush = [
  _fx(EffectKind.bitcrush, {'bits': 6, 'downsample': 5}),
  reverbSpec(size: 0.2, mix: 0.1),
];
final labShake = [
  _fx(EffectKind.tremolo, {'rate': 13, 'depth': 0.8}),
  reverbSpec(size: 0.2, mix: 0.12),
];
final labRobot = [
  _fx(EffectKind.ringmod, {'freq': 70, 'mix': 0.45}),
  chorusSpec(mix: 0.3),
];
final labPhase = [
  _fx(EffectKind.phaser, {'rate': 1.2, 'depth': 0.8, 'feedback': 0.6}),
  reverbSpec(size: 0.3, mix: 0.15),
];
