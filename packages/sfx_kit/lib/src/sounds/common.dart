// Instruments the recipes share: things that are struck, plucked,
// blown or brushed, each built from how the real thing makes its noise.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chip_synth/chip_synth.dart' as chips;

import '../dsp.dart';

/// Pitch of a note [semitones] above (or below) A4 = 440 Hz.
double note(num semitones) => 440.0 * math.pow(2, semitones / 12);

/// A struck glass or small bell: a clear first partial with a close
/// twin (the shimmer), and higher partials that die sooner.
Sig glass(
  double hz,
  Rng r, {
  double t60 = 0.5,
  double bright = 0.5,
  double? sec,
}) => ring(sec ?? t60 * 1.1, [
  Mode(hz, t60, 1),
  Mode(hz * 1.004, t60 * 0.85, 0.45),
  Mode(hz * 2.0, t60 * 0.55, 0.7 * bright),
  Mode(hz * 3.01, t60 * 0.38, 0.4 * bright),
  Mode(hz * 4.2, t60 * 0.22, 0.25 * bright),
  Mode(hz * 5.43, t60 * 0.14, 0.15 * bright),
], r);

/// An FM bell (the sound chip bells of the era): bright at the strike,
/// purer as it rings.
Sig fmBell(
  double hz, {
  double t60 = 0.5,
  double ratio = 3.5,
  double index = 2.5,
}) => decay(
  fm(t60 * 1.1, hz, ratio: ratio, index: glide(index, 0.15, t60 * 0.18)),
  t60 / 6.9,
);

/// A plucked synth note: a saw whose filter snaps shut.
Sig pluck(double hz, {double t60 = 0.25, double open = 10}) => decay(
  lp(
    osc(t60 * 1.1, hz, wave: Wave.saw),
    glide(hz * open, hz * 1.5, t60 * 0.12),
    q: 1.2,
  ),
  t60 / 6.9,
);

/// Air moving past: band-passed noise sweeping from [from] to [to] Hz.
Sig whoosh(
  double sec,
  Rng r, {
  double from = 400,
  double to = 3000,
  double q = 1.2,
  double peakAt = 0.5,
  double sharp = 2,
}) => swell(
  bp(pink(sec, r), slide(from, to, sec), q: q),
  peakAt: peakAt,
  sharp: sharp,
);

/// A dull body thump: a sine that drops in pitch as it dies (a fist on
/// a table, a kick drum, a body hitting the floor).
Sig thump(
  double hz, {
  double t60 = 0.15,
  double drop = 2,
  double dropTau = 0.02,
}) => decay(osc(t60 * 1.1, glide(hz * drop, hz, dropTau)), t60 / 6.9);

/// A burst of filtered noise with a strike envelope.
Sig burst(
  Rng r,
  double sec, {
  double lo = 200,
  double hi = 8000,
  double tau = 0.03,
  double attack = 0.0005,
}) => decay(hp(lp(white(sec, r), hi), lo), tau, attack: attack);

/// A coin or small metal disc struck: high, out-of-tune partials in
/// close pairs that beat against each other.
Sig coin(double hz, Rng r, {double t60 = 0.35}) => mix([
  ring(t60 * 1.1, [
    Mode(hz, t60, 1),
    Mode(hz * 1.012, t60 * 0.9, 0.8),
    Mode(hz * 1.63, t60 * 0.7, 0.6),
    Mode(hz * 1.655, t60 * 0.6, 0.4),
    Mode(hz * 2.47, t60 * 0.45, 0.35),
    Mode(hz * 3.3, t60 * 0.3, 0.2),
  ], r),
  db(tick(r, hz: hz * 1.4, ms: 1.5), -6),
]);

/// Sparkle: a spray of tiny high pings, thinning out.
Sig sparkle(
  double sec,
  Rng r, {
  int count = 18,
  double lo = 3000,
  double hi = 9000,
  double fade = 1,
}) => scatter(
  sec,
  count,
  r,
  (r, t) => gain(
    ring(0.12, [Mode(r.range(lo, hi), r.range(0.04, 0.12), 1)]),
    (1 - fade * t / sec) * r.range(0.3, 1),
  ),
  density: (t) => 1 - 0.7 * t / sec,
);

/// The 16-bit crunch of the era, lightly: 11 bits at half rate, mixed
/// in with the clean sound.
Sig crunch(Sig x, [double amount = 0.5]) =>
    crush(x, bits: 11, hold: 2, mixIn: amount);

/// Plays a real chip voice from chip_synth, one register write a video
/// frame, through that machine's output filter. Each frame is
/// (hz, level 0..1, timbre 0..1); a level of 0 is silence.
Sig chip(String chipId, String patch, List<(double, double, double)> frames) {
  final info = chips.chipById(chipId);
  final voice = info.create(patch, sampleRate.toDouble());
  final hpf = chips.HighPass(info.highPassHz, sampleRate.toDouble());
  final lpf = chips.LowPass(info.lowPassHz, sampleRate.toDouble());
  final per = sampleRate / info.fps;
  final out = Float64List((frames.length * per).ceil());
  for (var f = 0; f < frames.length; f++) {
    final (hz, level, timbre) = frames[f];
    voice.latch(hz, level, timbre);
    final end = math.min(out.length, ((f + 1) * per).round());
    for (var i = (f * per).round(); i < end; i++) {
      out[i] = lpf.process(hpf.process(voice.next()));
    }
  }
  return out;
}

/// Frames of one chip note: [frames] long, its level falling from
/// [from] to [to].
List<(double, double, double)> chipNote(
  double hz,
  int frames, {
  double from = 1,
  double to = 0.3,
  double timbre = 0.5,
}) => [
  for (var i = 0; i < frames; i++)
    (hz, from + (to - from) * (frames == 1 ? 0 : i / (frames - 1)), timbre),
];

/// Lets go of the last notes over a moment instead of stopping dead:
/// some of these channels have no volume of their own (the NES
/// triangle), and a sound cut at full level reads as a mistake.
Sig fadeOut(Sig x) {
  final n = (x.length * 0.35).round().clamp(1, samples(0.09));
  final from = x.length - n;
  return Float64List.fromList([
    for (var i = 0; i < x.length; i++)
      i < from ? x[i] : x[i] * ((x.length - i) / n) * ((x.length - i) / n),
  ]);
}
