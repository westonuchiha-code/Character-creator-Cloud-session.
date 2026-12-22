/// "Chase": a short instrumental Eurobeat track for the car chase movie,
/// rendered by our own code (album's DSP and drums, fx_kit's effects).
///
/// 158 BPM, D minor (the final drop goes up a whole step to E minor):
/// four-on-the-floor kick, off-beat open hats, octave-jumping bass, a
/// supersaw lead hook, brass stabs, a build, a drop, a break, a final drop
/// and a clean ending.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:album/dsp.dart';
import 'package:album/instruments.dart' as inst;
import 'package:fx_kit/fx_kit.dart' hide Biquad;

const bpm = 158.0;
const beat = 60 / bpm;
const step = beat / 4; // a 16th note
const barLen = beat * 4;

/// A part of the song, in bars.
class Section {
  const Section(this.name, this.startBar, this.bars);
  final String name;
  final int startBar, bars;
  int get endBar => startBar + bars;
  double get start => startBar * barLen;
}

const sections = [
  Section('intro', 0, 8),
  Section('build', 8, 8),
  Section('drop', 16, 16),
  Section('break', 32, 8),
  Section('final drop', 40, 16),
  Section('end', 56, 1),
];

const _tail = 2.6; // seconds of ring-out after the last bar
const totalBars = 57;
const length = totalBars * barLen + _tail;

Section sectionAt(int bar) =>
    sections.lastWhere((s) => bar >= s.startBar, orElse: () => sections.first);

/// The song map for the video: BPM, section start times, one entry a bar.
Map<String, Object?> songMap() => {
  'kind': 'song_map',
  'title': 'Chase',
  'bpm': bpm,
  'barSeconds': barLen,
  'length': length,
  'sections': [
    for (final s in sections)
      {
        'name': s.name,
        'start': double.parse(s.start.toStringAsFixed(3)),
        'bars': s.bars,
      },
  ],
  'bars': [
    for (var b = 0; b < totalBars; b++)
      {
        's': sectionAt(b).name,
        'e': switch (sectionAt(b).name) {
          'intro' => 0.5,
          'build' => 0.7,
          'drop' => 0.95,
          'break' => 0.45,
          'final drop' => 1.0,
          _ => 0.6,
        },
      },
  ],
};

// ---- Notes ----

const _pcs = {
  'C': 0, 'C#': 1, 'Db': 1, 'D': 2, 'D#': 3, 'Eb': 3, 'E': 4, 'F': 5, //
  'F#': 6, 'Gb': 6, 'G': 7, 'G#': 8, 'Ab': 8, 'A': 9, 'Bb': 10, 'B': 11,
};

int note(String n) {
  final m = RegExp(r'^([A-G][#b]?)(-?\d)$').firstMatch(n)!;
  return (int.parse(m[2]!) + 1) * 12 + _pcs[m[1]]!;
}

/// The four chords, one a bar: Dm, Bb, C, A.
const _roots = [38, 34, 36, 33]; // D2, Bb1, C2, A1
const _voicings = [
  [62, 65, 69], // Dm: D4 F4 A4
  [62, 65, 70], // Bb: D4 F4 Bb4
  [64, 67, 72], // C:  E4 G4 C5
  [64, 69, 73], // A:  E4 A4 C#5
];

/// The hook, 16ths ('-' holds, '.' rests), eight bars.
const _hook = [
  'D5 - - A5 - - D6 - C6 - A5 - F5 - G5 A5',
  'Bb5 - - A5 - - F5 - G5 - - F5 - D5 - -',
  'E5 - - G5 - - C6 - Bb5 - A5 - G5 - E5 G5',
  'A5 - - - C#6 - - - E6 - - - C#6 - A5 -',
  'D5 - - A5 - - D6 - C6 - A5 - F5 - G5 A5',
  'Bb5 - - D6 - - F6 - E6 - D6 - C6 - Bb5 -',
  'C6 - - E6 - - G6 - E6 - C6 - G5 - E5 -',
  'C#6 - - - E6 - - - A5 - - - . . . .',
];

/// (16th step from the hook's start, midi, length in 16ths).
List<(int, int, int)> _hookNotes() {
  final out = <(int, int, int)>[];
  for (var b = 0; b < _hook.length; b++) {
    final toks = _hook[b].split(' ');
    for (var i = 0; i < toks.length; i++) {
      final t = toks[i];
      if (t == '-' || t == '.') continue;
      var len = 1;
      while (i + len < toks.length && toks[i + len] == '-') {
        len++;
      }
      out.add((b * 16 + i, note(t), len));
    }
  }
  return out;
}

// ---- Buses and synths ----

/// Interleaved stereo buffer.
class Bus {
  Bus() : d = Float32List((length * sr).ceil() * 2);
  final Float32List d;
  int get frames => d.length ~/ 2;

  void add(int i, double l, double r) {
    if (i < 0 || i >= frames) return;
    d[2 * i] += l;
    d[2 * i + 1] += r;
  }

  /// A mono sound at [at] seconds, panned -1..1 (equal power).
  void mono(Float32List s, double at, double gain, [double pan = 0]) {
    final a = (pan + 1) * math.pi / 4;
    final gl = math.cos(a) * gain * math.sqrt2,
        gr = math.sin(a) * gain * math.sqrt2;
    final o = (at * sr).round();
    for (var i = 0; i < s.length; i++) {
      add(o + i, s[i] * gl, s[i] * gr);
    }
  }

  void mixInto(Bus dst, double gain) {
    for (var i = 0; i < d.length; i++) {
      dst.d[i] += d[i] * gain;
    }
  }

  void fx(List<EffectSpec> chain) {
    final c = FxChain(sr)..configure(chain);
    c.process(d, frames);
  }
}

double _blep(double t, double dt) {
  if (t < dt) {
    t /= dt;
    return t + t - t * t - 1;
  }
  if (t > 1 - dt) {
    t = (t - 1) / dt;
    return t * t + t + t + 1;
  }
  return 0;
}

/// Band-limited saw, -1..1, at phase [ph] (0..1) with increment [dt].
double _saw(double ph, double dt) => 2 * ph - 1 - _blep(ph, dt);

/// Topology-preserving state-variable filter; cutoff can move every sample.
class _Svf {
  double _ic1 = 0, _ic2 = 0;
  double lp = 0, bp = 0;
  void run(double x, double fc, [double q = 0.8]) {
    final g = math.tan(math.pi * fc.clamp(20, sr * 0.45) / sr);
    final k = 1 / q;
    final a1 = 1 / (1 + g * (g + k)), a2 = g * a1, a3 = g * a2;
    final v3 = x - _ic2;
    final v1 = a1 * _ic1 + a2 * v3;
    final v2 = _ic2 + a2 * _ic1 + a3 * v3;
    _ic1 = 2 * v1 - _ic1;
    _ic2 = 2 * v2 - _ic2;
    lp = v2;
    bp = v1;
  }
}

/// A stack of detuned saws (supersaw / brass / pad) through a low pass.
/// [cutoff] is given the time since the note started.
void saws(
  Bus bus,
  double at,
  double dur,
  List<int> notes, {
  required double gain,
  required double Function(double t) cutoff,
  List<double> cents = const [-24, -14, -6, 0, 6, 14, 24],
  double width = 0.8,
  double attack = 0.004,
  double decayT = 0.2,
  double sustain = 0.8,
  double release = 0.12,
  double bend = 0, // semitones below the note it starts, gliding up
  double q = 0.8,
  int seed = 1,
}) {
  final r = Rng(seed);
  final n = ((dur + release) * sr).ceil();
  final l = Float64List(n), rr = Float64List(n);
  for (final m in notes) {
    for (var v = 0; v < cents.length; v++) {
      final pan = cents.length == 1 ? 0.0 : (v / (cents.length - 1) * 2 - 1);
      final a = (pan * width + 1) * math.pi / 4;
      final gl = math.cos(a), gr = math.sin(a);
      var ph = r.next;
      final base = mtof(m + cents[v] / 100);
      for (var i = 0; i < n; i++) {
        final t = i / sr;
        final f = bend == 0
            ? base
            : base * math.pow(2, -bend * math.exp(-t / 0.03) / 12);
        final dt = f / sr;
        ph += dt;
        if (ph >= 1) ph -= 1;
        final s = _saw(ph, dt);
        l[i] += s * gl;
        rr[i] += s * gr;
      }
    }
  }
  final fl = _Svf(), fr = _Svf();
  final norm = gain / math.sqrt(cents.length * notes.length);
  final o = (at * sr).round();
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    final c = cutoff(t);
    fl.run(l[i], c, q);
    fr.run(rr[i], c, q);
    final e = adsr(t, attack, decayT, sustain, release, dur) * norm;
    bus.add(o + i, fl.lp * e, fr.lp * e);
  }
}

/// The octave bass: saw + square, plucky filter.
void bassNote(Bus bus, double at, double dur, int m, double gain) {
  final n = ((dur + 0.03) * sr).ceil();
  final f = _Svf();
  final freq = mtof(m), dt = freq / sr;
  var p1 = 0.0, p2 = 0.37;
  final o = (at * sr).round();
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    p1 += dt;
    if (p1 >= 1) p1 -= 1;
    p2 += dt * 1.003;
    if (p2 >= 1) p2 -= 1;
    var sq = _saw(p2, dt) - _saw((p2 + 0.5) % 1, dt);
    final x = _saw(p1, dt) * 0.6 + sq * 0.4;
    f.run(x, 260 + 1900 * math.exp(-t / 0.06), 1.1);
    final e = adsr(t, 0.002, 0.08, 0.7, 0.03, dur) * gain;
    final v = sat(f.lp * 1.4, 1.2) * e;
    bus.add(o + i, v, v);
  }
}

/// A punchy Eurobeat kick.
Float32List kick() {
  final b = buf(0.32);
  final r = Rng(11);
  var ph = 0.0;
  for (var i = 0; i < b.length; i++) {
    final t = i / sr;
    ph += tau * (52 + 170 * math.exp(-t / 0.022)) / sr;
    var v = math.sin(ph) * decay(t, 0.13);
    v += r.noise * decay(t, 0.003) * 0.4;
    b[i] = sat(v, 2.4) * 0.95;
  }
  return b;
}

/// A clap: three quick noise bursts and a short tail.
Float32List clap() {
  final b = buf(0.3);
  final r = Rng(12);
  final bp = Biquad.bandPass(1300, 1.4);
  for (var i = 0; i < b.length; i++) {
    final t = i / sr;
    var e = decay(t - 0.022, 0.07) * (t >= 0.022 ? 1 : 0);
    for (final s in [0.0, 0.009, 0.017]) {
      if (t >= s && t < s + 0.008) e = math.max(e, decay(t - s, 0.004));
    }
    b[i] = bp.run(r.noise) * e * 1.6;
  }
  return b;
}

/// A crash cymbal.
Float32List crash() {
  final b = buf(2.2);
  final r = Rng(13);
  final hp = Biquad.highPass(4500);
  for (var i = 0; i < b.length; i++) {
    final t = i / sr;
    var m = 0.0;
    for (final f in [312.0, 447.0, 581.0, 733.0]) {
      m += math.sin(tau * f * 9.3 * t) > 0 ? 0.08 : -0.08;
    }
    b[i] = hp.run(r.noise * 0.7 + m) * decay(t, 0.55) * 0.5;
  }
  return b;
}

/// A rising noise sweep of [dur] seconds.
Float32List riser(double dur) {
  final b = buf(dur);
  final r = Rng(14);
  final f = _Svf();
  for (var i = 0; i < b.length; i++) {
    final p = i / b.length;
    f.run(r.noise, 400 * math.pow(20, p).toDouble(), 2);
    b[i] = f.bp * p * p * 0.7;
  }
  return b;
}

// ---- The arrangement ----

/// Renders the song: interleaved stereo, peak below 0.9.
Float32List render() {
  final drums = Bus(), bass = Bus(), synth = Bus(), lead = Bus();
  final k = kick(), cl = clap(), cr = crash();
  final oh = inst.hat(open: true, seed: 21), ch = inst.hat(seed: 22);
  final kicks = <double>[];

  double t(int bar, [num s = 0]) => bar * barLen + s * step;
  int keyAt(int bar) => bar >= 40 ? 2 : 0; // final drop: up a whole step

  for (var b = 0; b < totalBars; b++) {
    final sec = sectionAt(b).name;
    final key = keyAt(b);
    final chord = b % 4;
    final local = b - sectionAt(b).startBar;
    final full = sec == 'drop' || sec == 'final drop';

    // Crash on the downbeat of each big moment.
    if ((full && local % 8 == 0) ||
        sec == 'end' ||
        (sec == 'build' && local == 0)) {
      drums.mono(cr, t(b), 0.55, 0.2);
    }

    // Kick: four on the floor, out in the break, the last two bars of the
    // build, and the end bar has only its first hit.
    final kickOn = switch (sec) {
      'break' => false,
      'build' => local < 6,
      _ => true,
    };
    if (kickOn) {
      for (var q = 0; q < (sec == 'end' ? 1 : 4); q++) {
        kicks.add(t(b, q * 4));
        drums.mono(k, t(b, q * 4), 0.95);
      }
    }

    // Hats: open on the off-beats, closed 16ths underneath.
    if (sec != 'end' && sec != 'break') {
      for (var q = 0; q < 4; q++) {
        drums.mono(oh, t(b, q * 4 + 2), full ? 0.55 : 0.45, 0.25);
        if (full || local >= 4 || sec == 'build') {
          for (final s in [1, 3]) {
            drums.mono(ch, t(b, q * 4 + s), 0.22, -0.3);
          }
        }
      }
    }

    // Clap on 2 and 4.
    if (full || (sec == 'intro' && local >= 4)) {
      drums.mono(cl, t(b, 4), 0.7, -0.05);
      drums.mono(cl, t(b, 12), 0.7, -0.05);
    }

    // Snare rolls: the whole build, the last four bars of the break.
    final rollBar = sec == 'build'
        ? local
        : (sec == 'break' && local >= 4 ? local : -1);
    if (rollBar >= 0) {
      final div = switch (rollBar) {
        < 4 => 4, // quarters
        < 6 => 2, // 8ths
        6 => 1, // 16ths
        _ => 0, // 32nds
      };
      final hits = div == 0 ? 32 : 16 ~/ div;
      for (var h = 0; h < hits; h++) {
        final s = div == 0 ? h / 2 : h * div;
        final p = (rollBar * 16 + s) / 128;
        final sn = inst.snare(tone: 1 + p * 0.5, snap: 0.6, seed: 30 + h);
        drums.mono(sn, t(b, s), 0.25 + 0.5 * p, 0.1);
      }
    }
    if ((sec == 'build' && local == 0) || (sec == 'break' && local == 4)) {
      drums.mono(riser(barLen * 4), t(b), 0.6);
    }

    // Bass: 8ths, low root on the beat, the octave on the off-beat.
    if (sec != 'break' && sec != 'end') {
      final root = _roots[chord] + key;
      final silentLast = sec == 'build' && local >= 6;
      if (!silentLast) {
        for (var e = 0; e < 8; e++) {
          bassNote(
            bass,
            t(b, e * 2),
            step * 1.6,
            e.isEven ? root : root + 12,
            e.isEven ? 0.8 : 0.65,
          );
        }
      }
    }

    final v = [for (final n in _voicings[chord]) n + key];

    // Arp: 16ths over the chord, opening through the intro and build.
    if (sec == 'intro' || sec == 'build' || (sec == 'break' && local >= 4)) {
      final tones = [v[0], v[1], v[2], v[0] + 12];
      const order = [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 3, 2, 1, 2];
      final open = sec == 'intro'
          ? 500 + local * 180.0
          : sec == 'build'
          ? 1900 + local * 700.0
          : 1200 + (local - 4) * 900.0;
      for (var s = 0; s < 16; s++) {
        saws(
          synth,
          t(b, s),
          step * 0.7,
          [tones[order[s]] + 12],
          gain: 0.16,
          cents: const [-8, 8],
          width: 0.5,
          decayT: 0.06,
          sustain: 0.4,
          release: 0.05,
          cutoff: (x) => open * (0.6 + 0.8 * math.exp(-x / 0.05)),
          seed: b * 16 + s,
        );
      }
    }

    // Brass stabs: a riff in the second half of the intro, hits in the drops.
    if ((sec == 'intro' && local >= 4) || full) {
      final hits = sec == 'intro'
          ? const [(0, 2), (3, 2), (6, 2), (10, 1), (12, 3)]
          : const [(0, 2), (3, 2), (6, 2)];
      for (final (s, len) in hits) {
        saws(
          synth,
          t(b, s),
          step * len * 0.8,
          v,
          gain: sec == 'intro' ? 0.5 : 0.36,
          cents: const [-9, 0, 9],
          width: 0.6,
          attack: 0.006,
          decayT: 0.12,
          sustain: 0.6,
          release: 0.07,
          bend: 0.35,
          q: 1.2,
          cutoff: (x) => 500 + 4200 * math.exp(-x / 0.07),
          seed: 100 + b * 7 + s,
        );
      }
    }

    // Pads: the break, and soft under the second half of the build.
    if (sec == 'break' || (sec == 'build' && local >= 4)) {
      saws(
        synth,
        t(b),
        barLen,
        [...v, v[0] - 12],
        gain: 0.42,
        attack: 0.25,
        decayT: 0.4,
        sustain: 0.85,
        release: 0.4,
        cutoff: (x) => sec == 'break' ? 1400 : 2400,
        seed: 200 + b,
      );
    }
  }

  // The hook: both drops (twice each), softly filtered in the break.
  final hook = _hookNotes();
  void playHook(int startBar, int key, {bool soft = false, int maxBar = 8}) {
    for (final (s, m, len) in hook) {
      if (s >= maxBar * 16) continue;
      final at = t(startBar, s);
      final dur = step * len * 0.92;
      saws(
        lead,
        at,
        dur,
        [m + key],
        gain: soft ? 0.38 : 0.62,
        sustain: 0.8,
        release: 0.09,
        cutoff: soft
            ? (x) => 1300 + 900 * math.exp(-x / 0.1)
            : (x) => 3200 + 6500 * math.exp(-x / 0.12),
        seed: 300 + startBar * 200 + s,
      );
      if (!soft) {
        // The octave below, for body.
        saws(
          lead,
          at,
          dur,
          [m + key - 12],
          gain: 0.32,
          cents: const [-12, 0, 12],
          sustain: 0.8,
          release: 0.09,
          cutoff: (x) => 2200 + 3000 * math.exp(-x / 0.12),
          seed: 900 + startBar * 200 + s,
        );
      }
    }
  }

  playHook(16, 0);
  playHook(24, 0);
  playHook(32, 0, soft: true, maxBar: 6);
  playHook(40, 2);
  playHook(48, 2);

  // The ending: one big chord on the last downbeat, ringing out.
  const endBar = 56;
  final ev = [for (final n in _voicings[0]) n + 2];
  saws(
    synth,
    t(endBar),
    beat * 1.5,
    ev,
    gain: 0.55,
    cents: const [-9, 0, 9],
    bend: 0.35,
    q: 1.2,
    release: 0.5,
    cutoff: (x) => 700 + 4000 * math.exp(-x / 0.25),
    seed: 990,
  );
  saws(
    lead,
    t(endBar),
    beat * 2.5,
    [ev[0] + 12, ev[2] + 12],
    gain: 0.6,
    release: 1.2,
    cutoff: (x) => 2500 + 6000 * math.exp(-x / 0.3),
    seed: 991,
  );
  bassNote(bass, t(endBar), beat * 2, _roots[0] + 2, 0.9);

  // Synths duck under the kick (the pump).
  for (final bus in [synth, lead]) {
    final g = Float32List(bus.frames)..fillRange(0, bus.frames, 1);
    for (final kt in kicks) {
      final o = (kt * sr).round();
      for (var i = 0; i < (0.25 * sr).round() && o + i < g.length; i++) {
        g[o + i] = math.min(g[o + i], 1 - 0.42 * math.exp(-i / sr / 0.07));
      }
    }
    for (var i = 0; i < bus.frames; i++) {
      bus.d[2 * i] *= g[i];
      bus.d[2 * i + 1] *= g[i];
    }
  }

  synth.fx([
    EffectSpec(
      EffectKind.chorus,
      values: {'rate': 0.4, 'depth': 2.5, 'mix': 0.3},
    ),
    EffectSpec(
      EffectKind.reverb,
      values: {'size': 0.55, 'damp': 0.5, 'mix': 0.2},
    ),
  ]);
  lead.fx([
    EffectSpec(
      EffectKind.echo,
      values: {
        'time': step * 3 * 1000, // a dotted 8th
        'feedback': 0.3,
        'damp': 0.5,
        'pingpong': 1,
        'mix': 0.18,
      },
    ),
    EffectSpec(
      EffectKind.reverb,
      values: {'size': 0.6, 'damp': 0.45, 'mix': 0.18},
    ),
  ]);
  drums.fx([
    EffectSpec(
      EffectKind.reverb,
      values: {'size': 0.25, 'damp': 0.6, 'mix': 0.08},
    ),
  ]);

  final master = Bus();
  drums.mixInto(master, 1.0);
  bass.mixInto(master, 0.75);
  synth.mixInto(master, 0.85);
  lead.mixInto(master, 0.9);

  // Master: high pass, glue compression, soft ceiling, a short fade at the
  // very end, then normalize to -1 dBFS (never clips).
  final hl = Biquad.highPass(28), hr = Biquad.highPass(28);
  for (var i = 0; i < master.frames; i++) {
    master.d[2 * i] = hl.run(master.d[2 * i]);
    master.d[2 * i + 1] = hr.run(master.d[2 * i + 1]);
  }
  master.fx([
    EffectSpec(
      EffectKind.compressor,
      values: {
        'threshold': -14,
        'ratio': 3,
        'attack': 8,
        'release': 120,
        'makeup': 3,
      },
    ),
  ]);
  var p = 0.0;
  for (final x in master.d) {
    p = math.max(p, x.abs());
  }
  final pre = 1.6 / p; // drive the ceiling a little
  for (var i = 0; i < master.d.length; i++) {
    final x = master.d[i] * pre;
    master.d[i] = x / math.sqrt(1 + x * x * 0.35);
  }
  final fade = (0.4 * sr).round();
  for (var i = 0; i < fade; i++) {
    final g = i / fade;
    final j = master.frames - 1 - i;
    master.d[2 * j] *= g;
    master.d[2 * j + 1] *= g;
  }
  normalize(master.d, 0.89);
  return master.d;
}
