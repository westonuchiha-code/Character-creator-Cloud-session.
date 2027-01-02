/// The band: every instrument of the soundtrack, built from nothing but
/// arithmetic. Each one plays a single note into a mono buffer; the mixer
/// places it. Section instruments (strings, choir, brass) are made of
/// several players a side, each a little out of tune with its own vibrato.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'dsp.dart';

/// Plays one note: [midi] pitch, held [dur] seconds, [vel] 0 to 1.
typedef NoteFn = Float32List Function(
    double midi, double dur, double vel, int seed);

class Inst {
  const Inst(this.name, this.fn, {this.wide = false, this.strum = 0});
  final String name;
  final NoteFn fn;

  /// Played once a side with different players, for width.
  final bool wide;

  /// Seconds between the notes of a chord (a strummed or rolled chord).
  final double strum;
}

const int _ts = 2048;
final Float64List _sinTab = () {
  final t = Float64List(_ts);
  for (var i = 0; i < _ts; i++) {
    t[i] = math.sin(tau * i / _ts);
  }
  return t;
}();

/// One cycle of a tone whose partial [n] (at [hz]) has the level amp(n, hz).
/// Scaled so its RMS is 1.
Float32List harmTable(double f0, double Function(int n, double hz) amp,
    {Rng? phases, int maxPartials = 90, double top = 13000}) {
  final t = Float64List(_ts);
  final count = math.max(1, math.min(maxPartials, (top / f0).floor()));
  for (var n = 1; n <= count; n++) {
    final a = amp(n, n * f0);
    if (a.abs() < 1e-5) continue;
    final ph = phases == null ? 0 : (phases.next() * _ts).floor();
    for (var i = 0; i < _ts; i++) {
      t[i] += a * _sinTab[(n * i + ph) & (_ts - 1)];
    }
  }
  var s = 0.0;
  for (final v in t) {
    s += v * v;
  }
  final g = s > 0 ? 1 / math.sqrt(s / _ts) : 0.0;
  final out = Float32List(_ts + 1);
  for (var i = 0; i < _ts; i++) {
    out[i] = t[i] * g;
  }
  out[_ts] = out[0];
  return out;
}

double _pk(double hz, double fc, double bw) {
  final d = (hz - fc) / bw;
  return 1 / (1 + d * d);
}

/// Several players reading one table: detuned, each with a vibrato that
/// comes in after a moment. Adds into [out] for [n] samples.
void _ensemble(Float32List out, int n, Float32List table, double f0, Rng r,
    {int voices = 5,
    double detune = 12,
    double vibHz = 5.4,
    double vibCents = 7,
    double vibDelay = 0.25,
    double vibRamp = 0.4,
    double tremHz = 0,
    double tremDepth = 0}) {
  final g = 1 / math.sqrt(voices);
  for (var v = 0; v < voices; v++) {
    final cents = voices == 1 ? 0.0 : r.bi() * detune;
    final inc = f0 * math.pow(2.0, cents / 1200) * _ts / srd;
    var ph = r.next() * _ts;
    final rate = vibHz * (0.88 + 0.24 * r.next());
    final depth = vibCents * (0.7 + 0.6 * r.next()) * 0.0005776; // ln2/1200
    final w = tau * rate / srd;
    final lc = math.cos(w), ls = math.sin(w);
    final p0 = r.next() * tau;
    var lre = math.cos(p0), lim = math.sin(p0);
    final d0 = (vibDelay * srd).round(), d1 = (vibRamp * srd).round() + 1;
    final tw = tau * tremHz * (0.9 + 0.2 * r.next()) / srd;
    var tph = r.next() * tau;
    for (var i = 0; i < n; i++) {
      final nre = lre * lc - lim * ls;
      lim = lre * ls + lim * lc;
      lre = nre;
      var ramp = i < d0 ? 0.0 : (i - d0) / d1;
      if (ramp > 1) ramp = 1;
      ph += inc * (1 + depth * ramp * lim);
      if (ph >= _ts) ph -= _ts;
      final k = ph.floor();
      final fr = ph - k;
      var s = table[k] + (table[k + 1] - table[k]) * fr;
      if (tremDepth > 0) {
        tph += tw;
        s *= 1 - tremDepth * (0.5 + 0.5 * math.sin(tph));
      }
      out[i] += s * g;
    }
  }
}

/// Attack (eased), hold, release (eased), applied in place.
void _shape(Float32List b, double dur, double attack, double release,
    {double decayTo = 1, double decayTime = 0.3}) {
  final na = math.max(1, (attack * srd).round());
  final nd = (dur * srd).round();
  final nr = math.max(1, (release * srd).round());
  final kd = math.exp(-1 / (decayTime * srd));
  var sus = 1.0;
  var last = 0.0;
  for (var i = 0; i < b.length; i++) {
    double e;
    if (i < nd) {
      if (i < na) {
        final x = i / na;
        e = x * x * (3 - 2 * x);
      } else {
        sus = decayTo + (sus - decayTo) * kd;
        e = sus;
      }
      last = e;
    } else {
      final x = (i - nd) / nr;
      e = x >= 1 ? 0 : last * (1 - x) * (1 - x);
    }
    b[i] *= e;
  }
}

Float32List _noteBuf(double dur, double release) =>
    Float32List(((dur + release) * srd).round() + 8);

void _addNoise(Float32List b, Rng r, double seconds, double level,
    {double lo = 400, double hi = 6000, double at = 0}) {
  final n = math.min(b.length, ((at + seconds) * srd).round());
  final o = (at * srd).round();
  final f = Svf()..set(math.sqrt(lo * hi), 0.7);
  for (var i = o; i < n; i++) {
    final x = (i - o) / (n - o);
    f.run(r.bi());
    b[i] += f.bp * level * (1 - x) * (1 - x) * math.min(1.0, (i - o) / 40);
  }
}

// ---------------------------------------------------------------------
// Bowed strings
// ---------------------------------------------------------------------

NoteFn _strings({
  double attack = 0.07,
  double release = 0.22,
  int voices = 5,
  double detune = 13,
  double bright = 1,
  double decayTo = 1,
  double decayTime = 0.3,
  double trem = 0,
  double bow = 0.05,
}) =>
    (midi, dur, vel, seed) {
      final r = Rng(seed);
      final f0 = mtof(midi);
      final roll = (2800 + 5200 * vel) * bright;
      final table = harmTable(f0, (n, hz) {
        final body = 0.55 +
            0.9 * _pk(hz, 290, 110) +
            0.7 * _pk(hz, 470, 140) +
            0.5 * _pk(hz, 1100, 400) +
            0.9 * _pk(hz, 2700, 900);
        final x = hz / roll;
        return body / math.pow(n, 0.85) / (1 + x * x);
      }, phases: r);
      final b = _noteBuf(dur, release);
      final att = attack * (1.5 - 0.7 * vel);
      _ensemble(b, b.length, table, f0, r,
          voices: voices,
          detune: detune,
          vibHz: 5.6,
          vibCents: 8,
          vibDelay: 0.18,
          tremHz: trem,
          tremDepth: trem > 0 ? 0.65 : 0);
      if (bow > 0) {
        _addNoise(b, r, att + 0.08, bow * (0.5 + vel),
            lo: f0 * 2, hi: f0 * 8 + 1500);
      }
      // Rosin: a faint hiss under the whole note.
      final air = Svf()..set(5200, 0.6);
      for (var i = 0; i < b.length; i++) {
        air.run(r.bi());
        b[i] += air.bp * 0.035;
      }
      _shape(b, dur, att, release, decayTo: decayTo, decayTime: decayTime);
      final g = 0.30 * math.pow(vel, 1.2);
      for (var i = 0; i < b.length; i++) {
        b[i] *= g;
      }
      return b;
    };

// ---------------------------------------------------------------------
// Choir
// ---------------------------------------------------------------------

NoteFn _choir({bool ooh = false, double attack = 0.2, double release = 0.4}) =>
    (midi, dur, vel, seed) {
      final r = Rng(seed);
      final f0 = mtof(midi);
      final high = midi >= 60;
      final List<List<double>> fm = ooh
          ? (high
              ? [
                  [400, 90, 1],
                  [800, 110, 0.32],
                  [2800, 200, 0.12],
                ]
              : [
                  [340, 80, 1],
                  [640, 100, 0.3],
                  [2500, 200, 0.12],
                ])
          : (high
              ? [
                  [820, 110, 1],
                  [1180, 130, 0.55],
                  [2900, 220, 0.38],
                  [3900, 260, 0.16],
                ]
              : [
                  [640, 100, 1],
                  [1080, 120, 0.5],
                  [2600, 200, 0.45],
                  [3300, 240, 0.24],
                ]);
      final table = harmTable(f0, (n, hz) {
        var a = 0.015;
        for (final f in fm) {
          a += f[2] * _pk(hz, f[0], f[1] * 1.4);
        }
        return a / math.pow(n, 0.9);
      }, phases: r, top: 9000);
      final b = _noteBuf(dur, release);
      _ensemble(b, b.length, table, f0, r,
          voices: 6, detune: 16, vibHz: 5.2, vibCents: 13, vibDelay: 0.3);
      // Breath through the first two formants.
      final f1 = Svf()..set(fm[0][0], 4), f2 = Svf()..set(fm[1][0], 5);
      final f3 = Svf()..set(3400, 1.5);
      for (var i = 0; i < b.length; i++) {
        final x = r.bi();
        f1.run(x);
        f2.run(x);
        f3.run(x);
        b[i] += (f1.bp + f2.bp * 0.5) * 0.06 + f3.bp * 0.035;
      }
      _shape(b, dur, attack * (1.4 - 0.6 * vel), release);
      final g = 0.30 * math.pow(vel, 1.1);
      for (var i = 0; i < b.length; i++) {
        b[i] *= g;
      }
      return b;
    };

// ---------------------------------------------------------------------
// Brass and other filtered tones (the filter opens with the note)
// ---------------------------------------------------------------------

NoteFn _filtered({
  required double Function(int n, double hz, double vel) spectrum,
  int voices = 3,
  double detune = 6,
  double attack = 0.035,
  double release = 0.12,
  double cutLow = 500,
  double cutRange = 4500,
  double cutAttack = 0.03,
  double cutDecay = 0.18,
  double cutSustain = 0.6,
  double q = 0.8,
  double vibCents = 5,
  double vibDelay = 0.35,
  double vibHz = 5.3,
  double level = 0.3,
  double keyTrack = 0,
  double decayTo = 1,
  double decayTime = 0.3,
  double breath = 0,
  bool randomPhase = false,
}) =>
    (midi, dur, vel, seed) {
      final r = Rng(seed);
      final f0 = mtof(midi);
      final table = harmTable(f0, (n, hz) => spectrum(n, hz, vel),
          phases: randomPhase ? r : null);
      final b = _noteBuf(dur, release);
      _ensemble(b, b.length, table, f0, r,
          voices: voices,
          detune: detune,
          vibHz: vibHz,
          vibCents: vibCents,
          vibDelay: vibDelay);
      if (breath > 0) {
        final f = Svf()..set(f0 * 2.5 + 1800, 0.8);
        for (var i = 0; i < b.length; i++) {
          f.run(r.bi());
          b[i] += f.bp * breath;
        }
      }
      final svf = Svf();
      final na = (cutAttack * srd).round() + 1;
      final kd = math.exp(-1 / (cutDecay * srd));
      var e = 0.0;
      final range = cutRange * (0.25 + 0.75 * vel);
      final low = cutLow + keyTrack * f0;
      for (var i = 0; i < b.length; i++) {
        if (i < na) {
          e = i / na;
        } else {
          e = cutSustain + (e - cutSustain) * kd;
        }
        if ((i & 15) == 0) svf.set(low + range * e, q);
        svf.run(b[i]);
        b[i] = svf.lp;
      }
      _shape(b, dur, attack, release, decayTo: decayTo, decayTime: decayTime);
      final g = level * math.pow(vel, 1.2);
      for (var i = 0; i < b.length; i++) {
        b[i] *= g;
      }
      return b;
    };

// ---------------------------------------------------------------------
// Struck and plucked things: a set of ringing modes
// ---------------------------------------------------------------------

/// Sums decaying sine modes. [t60] seconds each takes to fade by 60 dB;
/// after [dur] every mode fades in [relT60] instead (a damper), unless it
/// is 0 (rings out). [maxLen] caps the buffer.
Float32List modal(List<double> freqs, List<double> amps, List<double> t60,
    double dur,
    {double relT60 = 0, double maxLen = 8, double softMs = 0.6}) {
  var longest = 0.0;
  var norm = 0.0;
  for (var k = 0; k < freqs.length; k++) {
    if (t60[k] > longest) longest = t60[k];
    norm += amps[k] * amps[k];
  }
  norm = 1 / math.sqrt(norm + 1e-12);
  var len = relT60 > 0 ? math.min(longest, dur + relT60) : longest;
  len = math.min(len, maxLen) * 0.85 + 0.02;
  final n = (len * srd).round();
  final nd = relT60 > 0 ? math.min(n, (dur * srd).round()) : n;
  final out = Float32List(n);
  final buf = Float64List(n);
  for (var k = 0; k < freqs.length; k++) {
    final f = freqs[k];
    if (f > 19000 || amps[k] == 0) continue;
    final w = tau * f / srd;
    final rr = math.pow(10.0, -3.0 / (t60[k] * srd)).toDouble();
    var c = math.cos(w) * rr, s = math.sin(w) * rr;
    var re = 0.0, im = -amps[k] * norm;
    for (var i = 0; i < nd; i++) {
      final nre = re * c - im * s;
      im = re * s + im * c;
      re = nre;
      buf[i] += re;
    }
    if (nd < n) {
      final r2 = math.pow(10.0, -3.0 / (math.min(relT60, t60[k]) * srd));
      c = math.cos(w) * r2;
      s = math.sin(w) * r2;
      for (var i = nd; i < n; i++) {
        final nre = re * c - im * s;
        im = re * s + im * c;
        re = nre;
        buf[i] += re;
      }
    }
  }
  final soft = (softMs * srd / 1000).round();
  final fade = math.min(n, 600);
  for (var i = 0; i < n; i++) {
    var v = buf[i];
    if (i < soft) v *= i / soft;
    if (i >= n - fade) v *= (n - i) / fade;
    out[i] = v;
  }
  return out;
}

/// A plucked or hammered string.
NoteFn _pluck({
  double pos = 0.18,
  double slope = 1.0,
  double t0 = 3.5,
  double beta = 0.35,
  double rel = 0.12,
  int partials = 24,
  double inharm = 0.00008,
  double bright = 1,
  double noise = 0.08,
  double level = 0.32,
  double drive = 0,
  double double_ = 0,
  double octave = 0,
  double maxLen = 6,
}) =>
    (midi, dur, vel, seed) {
      final r = Rng(seed);
      final f0 = mtof(midi);
      final freqs = <double>[], amps = <double>[], t60 = <double>[];
      final count = math.max(2, math.min(partials, (11000 / f0).floor()));
      final base = (t0 * math.pow(196 / f0, 0.4)).clamp(0.12, 9.0);
      final br = (3 + 16 * vel) * bright;
      void string(double mul, double gain, double cents) {
        final det = math.pow(2.0, cents / 1200);
        for (var n = 1; n <= count; n++) {
          final f = n * f0 * mul * det * math.sqrt(1 + inharm * n * n);
          if (f > 15000) break;
          final a = math.sin(math.pi * n * pos).abs() /
              math.pow(n, slope) *
              math.exp(-n / br) *
              gain;
          freqs.add(f);
          amps.add(a);
          t60.add(base / mul / (1 + beta * (n - 1)));
        }
      }

      string(1, 1, double_ > 0 ? -double_ : 0);
      if (double_ > 0) string(1, 0.9, double_);
      if (octave > 0) string(2, octave, 0);
      final b = modal(freqs, amps, t60, dur, relT60: rel, maxLen: maxLen);
      if (noise > 0) {
        _addNoise(b, r, 0.012, noise * (0.4 + vel), lo: 600, hi: 5000);
      }
      final g = level * math.pow(vel, 1.25);
      for (var i = 0; i < b.length; i++) {
        var v = b[i] * g;
        if (drive > 0) v = tanh(v * drive * 3) / (drive * 3) * 1.4;
        b[i] = v;
      }
      return b;
    };

NoteFn _piano({double detune = 0.7, double bright = 1}) =>
    (midi, dur, vel, seed) {
      final r = Rng(seed);
      final f0 = mtof(midi);
      final bInh = 0.00012 * math.pow(f0 / 110, 1.1) + 0.00005;
      final count = math.max(3, math.min(26, (9500 / f0).floor()));
      final base = (10 * math.pow(110 / f0, 0.55)).clamp(0.9, 12.0);
      // High notes have fewer, weaker overtones.
      final br = (4 + 15 * vel * vel) *
          bright *
          math.min(1.3, math.sqrt(330 / f0));
      final freqs = <double>[], amps = <double>[], t60 = <double>[];
      for (var n = 1; n <= count; n++) {
        final f = n * f0 * math.sqrt(1 + bInh * n * n);
        final a = (0.35 + math.sin(math.pi * n * 0.12).abs()) /
            math.pow(n, 0.9) *
            math.exp(-n / br);
        final t = base / (1 + 0.22 * (n - 1));
        if (n <= 7) {
          final d = math.pow(2.0, detune * (0.6 + r.next()) / 1200);
          freqs
            ..add(f / d)
            ..add(f * d);
          amps
            ..add(a * 0.75)
            ..add(a * 0.5);
          t60
            ..add(t * 0.4)
            ..add(t);
        } else {
          freqs.add(f);
          amps.add(a);
          t60.add(t * 0.6);
        }
      }
      final b = modal(freqs, amps, t60, dur, relT60: 0.22, maxLen: 7);
      _addNoise(b, r, 0.02, 0.16 * vel, lo: 300, hi: 6000);
      final g = 0.36 * math.pow(vel, 1.3);
      for (var i = 0; i < b.length; i++) {
        b[i] *= g;
      }
      return b;
    };

NoteFn _bar(List<double> ratios, List<double> amps, List<double> t60s,
        {double rel = 0,
        double level = 0.3,
        double trem = 0,
        double wobble = 0,
        double click = 0.06,
        double scaleRef = 440,
        double scalePow = 0.4,
        double softMs = 0.6}) =>
    (midi, dur, vel, seed) {
      final r = Rng(seed);
      final f0 = mtof(midi) * math.pow(2.0, r.bi() * wobble / 1200);
      final k = math.pow(scaleRef / f0, scalePow).clamp(0.3, 3.0);
      final b = modal(
          [for (final x in ratios) x * f0],
          [
            for (var i = 0; i < amps.length; i++)
              amps[i] * (i == 0 ? 1 : (0.35 + 0.65 * vel))
          ],
          [for (final t in t60s) t * k],
          dur,
          relT60: rel,
          softMs: softMs);
      if (click > 0) {
        _addNoise(b, r, 0.006, click * vel, lo: 1500, hi: 7000);
      }
      final g = level * math.pow(vel, 1.2);
      if (trem > 0) {
        for (var i = 0; i < b.length; i++) {
          b[i] *= g * (1 - 0.3 * (0.5 - 0.5 * math.cos(tau * trem * i / srd)));
        }
      } else {
        for (var i = 0; i < b.length; i++) {
          b[i] *= g;
        }
      }
      return b;
    };

Float32List _epiano(double midi, double dur, double vel, int seed) {
  final f0 = mtof(midi);
  const release = 0.14;
  final b = _noteBuf(dur, release);
  final w = tau * f0 / srd;
  final tc = (2.8 * math.pow(220 / f0, 0.35)).clamp(0.6, 5.0);
  final kAmp = math.exp(-1 / (tc * srd));
  final kIdx = math.exp(-1 / (0.22 * srd));
  final kTine = math.exp(-1 / (0.09 * srd));
  var amp = 1.0, idx = 1.0, tine = 1.0;
  final i0 = 0.35 + 2.2 * vel * vel;
  for (var i = 0; i < b.length; i++) {
    final ph = w * i;
    final m = math.sin(ph) * (i0 * idx + 0.25);
    final s = math.sin(ph + m) +
        0.6 * vel * tine * math.sin(ph * 7.03 + 0.5 * math.sin(ph * 7.03));
    b[i] = s * amp;
    amp *= kAmp;
    idx *= kIdx;
    tine *= kTine;
  }
  _shape(b, dur, 0.002, release);
  final g = 0.26 * math.pow(vel, 1.1);
  for (var i = 0; i < b.length; i++) {
    b[i] *= g;
  }
  return b;
}

Float32List _timpani(double midi, double dur, double vel, int seed) {
  final r = Rng(seed);
  final f0 = mtof(midi);
  final b = modal([
    for (final x in [1.0, 1.504, 1.742, 2.0, 2.245, 2.494, 2.8, 3.1]) x * f0
  ], [
    1,
    0.7,
    0.25,
    0.5,
    0.2,
    0.25,
    0.12,
    0.08
  ], [
    2.6,
    1.9,
    0.9,
    1.3,
    0.6,
    0.7,
    0.4,
    0.3
  ], dur, maxLen: 3.2);
  _addNoise(b, r, 0.05, 0.5 * vel, lo: 60, hi: 900);
  final g = 0.5 * math.pow(vel, 1.3);
  for (var i = 0; i < b.length; i++) {
    b[i] *= g;
  }
  return b;
}

Float32List _subBass(double midi, double dur, double vel, int seed) {
  final f0 = mtof(midi);
  final b = _noteBuf(dur, 0.09);
  final w = tau * f0 / srd;
  for (var i = 0; i < b.length; i++) {
    final t = i / srd;
    final ph = w * i + 0.9 * math.exp(-t / 0.03);
    b[i] = tanh((math.sin(ph) + 0.18 * math.sin(2 * ph)) * 1.4) * 0.8;
  }
  _shape(b, dur, 0.004, 0.09, decayTo: 0.75, decayTime: 0.5);
  final g = 0.4 * math.pow(vel, 1.1);
  for (var i = 0; i < b.length; i++) {
    b[i] *= g;
  }
  return b;
}

double _saw(int n, double hz, double vel) => 1 / n;

/// Every instrument by name.
final Map<String, Inst> band = {
  // Strings.
  'strings': Inst('strings', _strings(), wide: true),
  'stringsSlow': Inst(
      'stringsSlow', _strings(attack: 0.28, release: 0.5, bright: 0.8, bow: 0),
      wide: true),
  'stringsStacc': Inst(
      'stringsStacc',
      _strings(
          attack: 0.014,
          release: 0.1,
          decayTo: 0.12,
          decayTime: 0.16,
          bright: 1.25,
          bow: 0.14),
      wide: true),
  'stringsTrem': Inst(
      'stringsTrem', _strings(attack: 0.12, release: 0.3, trem: 11.5, bow: 0),
      wide: true),
  'violin': Inst(
      'violin',
      _strings(
          voices: 1, attack: 0.05, release: 0.15, bright: 1.15, bow: 0.04)),
  'cello': Inst(
      'cello',
      _strings(
          voices: 1, attack: 0.06, release: 0.2, bright: 0.9, bow: 0.05)),
  'pizz': Inst(
      'pizz',
      _pluck(
          pos: 0.22,
          t0: 0.5,
          beta: 0.55,
          partials: 14,
          rel: 0.3,
          noise: 0.1,
          double_: 5,
          level: 0.34)),
  // Voices.
  'choir': Inst('choir', _choir(), wide: true),
  'choirOoh': Inst('choirOoh', _choir(ooh: true, attack: 0.3, release: 0.5),
      wide: true),
  // Brass.
  'brass': Inst(
      'brass',
      _filtered(
          spectrum: (n, hz, v) =>
              (0.6 + _pk(hz, 1300, 700) + 0.5 * _pk(hz, 2600, 900)) / n,
          cutLow: 450,
          cutRange: 5200,
          keyTrack: 1,
          level: 0.3),
      wide: true),
  'trumpet': Inst(
      'trumpet',
      _filtered(
          spectrum: (n, hz, v) =>
              (0.5 + _pk(hz, 1400, 600) + 0.6 * _pk(hz, 2800, 900)) / n,
          voices: 1,
          cutLow: 600,
          cutRange: 6000,
          keyTrack: 1,
          vibCents: 9,
          level: 0.26)),
  'horn': Inst(
      'horn',
      _filtered(
          spectrum: (n, hz, v) => (0.4 + 1.2 * _pk(hz, 450, 300)) / n,
          voices: 2,
          attack: 0.07,
          release: 0.2,
          cutLow: 300,
          cutRange: 1800,
          cutAttack: 0.08,
          cutSustain: 0.75,
          keyTrack: 1,
          vibCents: 3,
          level: 0.34),
      wide: true),
  'trombone': Inst(
      'trombone',
      _filtered(
          spectrum: (n, hz, v) => (0.5 + _pk(hz, 600, 400)) / n,
          voices: 2,
          attack: 0.05,
          cutLow: 250,
          cutRange: 2800,
          keyTrack: 1,
          level: 0.34),
      wide: true),
  // Winds.
  'flute': Inst(
      'flute',
      _filtered(
          spectrum: (n, hz, v) =>
              const [1.0, 0.42, 0.14, 0.07, 0.025, 0.01][math.min(n, 6) - 1] *
              (n > 6 ? 0 : 1) *
              (n == 1 ? 1 : 0.6 + 0.6 * v),
          voices: 1,
          attack: 0.055,
          release: 0.12,
          cutLow: 2500,
          cutRange: 5000,
          cutSustain: 0.8,
          vibCents: 11,
          vibDelay: 0.25,
          breath: 0.1,
          level: 0.27)),
  'ocarina': Inst(
      'ocarina',
      _filtered(
          spectrum: (n, hz, v) => n == 1
              ? 1
              : n == 2
                  ? 0.05
                  : n == 3
                      ? 0.09
                      : 0,
          voices: 1,
          attack: 0.04,
          release: 0.1,
          cutLow: 4000,
          cutRange: 2000,
          vibCents: 9,
          vibDelay: 0.3,
          breath: 0.035,
          level: 0.27)),
  'oboe': Inst(
      'oboe',
      _filtered(
          spectrum: (n, hz, v) =>
              (0.12 + _pk(hz, 1150, 350) + 0.55 * _pk(hz, 2900, 500)) /
              math.pow(n, 0.5),
          voices: 1,
          attack: 0.03,
          release: 0.1,
          cutLow: 1800,
          cutRange: 5000,
          cutSustain: 0.8,
          vibCents: 8,
          vibDelay: 0.3,
          level: 0.22)),
  'clarinet': Inst(
      'clarinet',
      _filtered(
          spectrum: (n, hz, v) =>
              (n.isOdd ? 1.0 : 0.06) / n / (1 + (hz / 4800) * (hz / 4800)),
          voices: 1,
          attack: 0.04,
          release: 0.1,
          cutLow: 1200,
          cutRange: 4000,
          cutSustain: 0.85,
          vibCents: 4,
          vibDelay: 0.4,
          breath: 0.012,
          level: 0.27)),
  'bassoon': Inst(
      'bassoon',
      _filtered(
          spectrum: (n, hz, v) =>
              (0.25 + _pk(hz, 480, 200) + 0.3 * _pk(hz, 1200, 400)) /
              math.pow(n, 0.7),
          voices: 1,
          attack: 0.035,
          release: 0.1,
          cutLow: 900,
          cutRange: 2600,
          cutSustain: 0.8,
          vibCents: 5,
          vibDelay: 0.35,
          level: 0.27)),
  // Keys.
  'piano': Inst('piano', _piano()),
  'pianoOld': Inst('pianoOld', _piano(detune: 6, bright: 0.8)),
  'epiano': Inst('epiano', _epiano),
  'harpsichord': Inst(
      'harpsichord',
      _pluck(
          pos: 0.07,
          slope: 1.0,
          t0: 2.6,
          beta: 0.14,
          partials: 34,
          rel: 0.07,
          noise: 0.08,
          bright: 1.0,
          octave: 0.4,
          level: 0.3)),
  'organ': Inst(
      'organ',
      _filtered(
          spectrum: (n, hz, v) =>
              const {1: 1.0, 2: 0.8, 3: 0.55, 4: 0.5, 6: 0.25, 8: 0.2}[n] ??
              0.0,
          voices: 2,
          detune: 3,
          attack: 0.008,
          release: 0.05,
          cutLow: 6000,
          cutRange: 0,
          vibCents: 3,
          vibDelay: 0,
          level: 0.24),
      wide: true),
  'pipeOrgan': Inst(
      'pipeOrgan',
      _filtered(
          spectrum: (n, hz, v) =>
              const {
                1: 1.0,
                2: 0.75,
                3: 0.35,
                4: 0.55,
                5: 0.1,
                6: 0.25,
                8: 0.35,
                12: 0.14,
                16: 0.12
              }[n] ??
              0.02 / n,
          voices: 2,
          detune: 4,
          attack: 0.06,
          release: 0.16,
          cutLow: 7000,
          cutRange: 0,
          vibCents: 0,
          breath: 0.015,
          level: 0.24),
      wide: true),
  // Mallets and bells.
  'marimba': Inst(
      'marimba',
      _bar([1, 3.93, 9.6], [1, 0.4, 0.16], [0.75, 0.22, 0.09],
          scaleRef: 262, scalePow: 0.6, softMs: 0.8, click: 0.14, level: 0.42)),
  'vibes': Inst(
      'vibes',
      _bar([1, 3.99, 9.9], [1, 0.32, 0.12], [5, 1.4, 0.4],
          rel: 0.35, trem: 5.2, softMs: 0.7, click: 0.1, level: 0.36)),
  'glock': Inst(
      'glock',
      _bar([1, 2.76, 5.4, 8.93], [1, 0.6, 0.38, 0.16], [2.4, 1.3, 0.7, 0.35],
          scaleRef: 1760, scalePow: 0.3, level: 0.26)),
  'musicBox': Inst(
      'musicBox',
      _bar([1, 2.0, 6.27, 17.5], [1, 0.1, 0.45, 0.16], [1.9, 1.5, 0.7, 0.2],
          scaleRef: 1047, scalePow: 0.5, wobble: 7, click: 0.2, level: 0.3)),
  'celesta': Inst(
      'celesta',
      _bar([1, 2, 3, 4.1, 6.3], [1, 0.35, 0.12, 0.22, 0.1], [1.7, 1.0, 0.6, 0.4, 0.2],
          rel: 0.3, softMs: 1.2, click: 0.08, scaleRef: 880, level: 0.32)),
  'bell': Inst(
      'bell',
      _bar([0.5, 1, 1.2, 1.5, 2, 2.5, 3.01, 4.16],
          [0.45, 1, 0.75, 0.45, 0.85, 0.35, 0.4, 0.25],
          [7, 5.5, 4.5, 3.5, 3.2, 2.2, 1.8, 1.2],
          scaleRef: 523, scalePow: 0.3, click: 0.1, level: 0.3)),
  'timpani': Inst('timpani', _timpani),
  // Plucked.
  'guitar': Inst('guitar', _pluck(bright: 1.7, noise: 0.14, beta: 0.28), strum: 0.018),
  'steel': Inst(
      'steel',
      _pluck(
          pos: 0.13,
          slope: 0.9,
          t0: 5,
          beta: 0.2,
          partials: 32,
          bright: 1.6,
          noise: 0.1),
      strum: 0.014),
  'mute': Inst(
      'mute',
      _pluck(
          pos: 0.12, t0: 0.16, beta: 0.5, partials: 18, rel: 0.05, noise: 0.14)),
  'lead': Inst(
      'lead',
      _pluck(
          pos: 0.14,
          slope: 0.85,
          t0: 9,
          beta: 0.08,
          partials: 30,
          bright: 2,
          rel: 0.08,
          noise: 0.1,
          level: 0.4),
      strum: 0.008),
  'harp': Inst(
      'harp',
      _pluck(
          pos: 0.3,
          t0: 4.2,
          beta: 0.35,
          partials: 22,
          rel: 1.2,
          noise: 0.09,
          bright: 1.6,
          level: 0.36),
      strum: 0.03),
  'zither': Inst(
      'zither',
      _pluck(
          pos: 0.1,
          slope: 0.85,
          t0: 2.6,
          beta: 0.22,
          partials: 26,
          rel: 0.8,
          double_: 6,
          bright: 1.5,
          noise: 0.12,
          level: 0.26)),
  // Basses.
  'bass': Inst(
      'bass',
      _pluck(
          pos: 0.26,
          slope: 1.1,
          t0: 2.4,
          beta: 0.45,
          partials: 16,
          rel: 0.06,
          noise: 0.09,
          bright: 1.2,
          drive: 0.9,
          level: 0.5)),
  'pickBass': Inst(
      'pickBass',
      _pluck(
          pos: 0.12,
          slope: 0.85,
          t0: 2.2,
          beta: 0.3,
          partials: 22,
          rel: 0.05,
          noise: 0.12,
          bright: 1.5,
          drive: 1.3,
          level: 0.5)),
  'upright': Inst(
      'upright',
      _pluck(
          pos: 0.3,
          slope: 1.15,
          t0: 1.3,
          beta: 0.9,
          partials: 14,
          rel: 0.1,
          noise: 0.1,
          bright: 0.7,
          drive: 0.6,
          level: 0.5)),
  'synthBass': Inst(
      'synthBass',
      _filtered(
          spectrum: (n, hz, v) => 1 / n + (n.isOdd ? 0.5 / n : 0),
          voices: 2,
          detune: 5,
          attack: 0.004,
          release: 0.06,
          cutLow: 180,
          cutRange: 2600,
          cutAttack: 0.004,
          cutDecay: 0.14,
          cutSustain: 0.12,
          q: 1.8,
          vibCents: 0,
          decayTo: 0.7,
          decayTime: 0.4,
          level: 0.36)),
  'subBass': Inst('subBass', _subBass),
  // Synths.
  'sawLead': Inst(
      'sawLead',
      _filtered(
          spectrum: _saw,
          voices: 3,
          detune: 9,
          attack: 0.01,
          release: 0.1,
          cutLow: 900,
          cutRange: 4200,
          cutSustain: 0.7,
          q: 1.1,
          vibCents: 9,
          vibDelay: 0.25,
          level: 0.26)),
  'squareLead': Inst(
      'squareLead',
      _filtered(
          spectrum: (n, hz, v) => n.isOdd ? 1 / n : 0.04 / n,
          voices: 2,
          detune: 5,
          attack: 0.008,
          release: 0.08,
          cutLow: 1200,
          cutRange: 3000,
          cutSustain: 0.75,
          vibCents: 10,
          vibDelay: 0.22,
          level: 0.24)),
  'pad': Inst(
      'pad',
      _filtered(
          spectrum: (n, hz, v) => 1 / n + (n.isOdd ? 0.3 / n : 0),
          voices: 5,
          detune: 14,
          attack: 0.45,
          release: 0.7,
          cutLow: 700,
          cutRange: 2800,
          cutAttack: 0.9,
          cutSustain: 0.8,
          vibCents: 4,
          randomPhase: true,
          level: 0.3),
      wide: true),
  'glass': Inst(
      'glass',
      _filtered(
          spectrum: (n, hz, v) =>
              const {1: 1.0, 2: 0.15, 3: 0.3, 5: 0.12, 7: 0.06}[n] ?? 0.0,
          voices: 4,
          detune: 9,
          attack: 0.25,
          release: 0.9,
          cutLow: 5000,
          cutRange: 0,
          vibCents: 5,
          randomPhase: true,
          level: 0.26),
      wide: true),
};
