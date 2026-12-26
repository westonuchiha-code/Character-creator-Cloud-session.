// The building blocks every recipe is made of: noise, tones, struck
// resonators, filters, envelopes, grains and a few finishing tools.
// Everything is mono Float64List at 44.1 kHz; times are seconds.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fx_kit/fx_kit.dart';

const int sampleRate = 44100;
const double _sr = 44100.0;

typedef Sig = Float64List;

/// A frequency (or any knob) over time: seconds in, value out.
typedef Curve = double Function(double t);

int samples(double sec) => math.max(0, (sec * _sr).round());
double seconds(Sig x) => x.length / _sr;
double dbToGain(double db) => math.pow(10, db / 20).toDouble();
double gainToDb(double g) => g <= 1e-12 ? -240 : 20 * math.log(g) / math.ln10;

/// Small repeatable random source (xorshift32): the same seed gives the
/// same sound on every machine.
class Rng {
  Rng(int seed) : _s = (seed & 0x7fffffff) == 0 ? 0x1234567 : seed & 0x7fffffff;
  int _s;

  int _next() {
    var x = _s;
    x ^= (x << 13) & 0xffffffff;
    x ^= x >> 17;
    x ^= (x << 5) & 0xffffffff;
    _s = x & 0xffffffff;
    return _s;
  }

  /// 0 <= u < 1.
  double u() => _next() / 4294967296.0;

  /// -1 <= bi < 1.
  double bi() => u() * 2 - 1;
  double range(double a, double b) => a + (b - a) * u();
  int i(int n) => (u() * n).floor().clamp(0, n - 1);

  /// [v] moved up or down by at most [frac] of itself.
  double jit(double v, double frac) => v * (1 + bi() * frac);
  T pick<T>(List<T> l) => l[i(l.length)];
  Rng fork() => Rng(_next() ^ 0x5bd1e995);
}

Curve _curve(Object v) {
  if (v is Curve) return v;
  final d = (v as num).toDouble();
  return (_) => d;
}

/// Straight line from [a] to [b] over [sec], held after.
Curve line(double a, double b, double sec) =>
    (t) => t >= sec ? b : a + (b - a) * t / sec;

/// Exponential glide from [a] to [b]: fast at first, [tau] its time
/// constant.
Curve glide(double a, double b, double tau) =>
    (t) => b + (a - b) * math.exp(-t / tau);

/// Geometric slide from [a] to [b] over [sec] (equal musical steps).
Curve slide(double a, double b, double sec) =>
    (t) => t >= sec ? b : a * math.pow(b / a, t / sec);

// ---------------------------------------------------------------------------
// Sources
// ---------------------------------------------------------------------------

Sig silence(double sec) => Float64List(samples(sec));

Sig white(double sec, Rng r) {
  final out = Float64List(samples(sec));
  for (var i = 0; i < out.length; i++) {
    out[i] = r.bi();
  }
  return out;
}

/// Pink noise (equal power per octave): rain, wind, breath.
Sig pink(double sec, Rng r) {
  final out = Float64List(samples(sec));
  var b0 = 0.0, b1 = 0.0, b2 = 0.0, b3 = 0.0, b4 = 0.0, b5 = 0.0, b6 = 0.0;
  for (var i = 0; i < out.length; i++) {
    final w = r.bi();
    b0 = 0.99886 * b0 + w * 0.0555179;
    b1 = 0.99332 * b1 + w * 0.0750759;
    b2 = 0.96900 * b2 + w * 0.1538520;
    b3 = 0.86650 * b3 + w * 0.3104856;
    b4 = 0.55000 * b4 + w * 0.5329522;
    b5 = -0.7616 * b5 - w * 0.0168980;
    out[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.11;
    b6 = w * 0.115926;
  }
  return out;
}

/// Brown noise (rumble): thunder, engines' roar, far traffic.
Sig brown(double sec, Rng r) {
  final out = Float64List(samples(sec));
  var y = 0.0;
  for (var i = 0; i < out.length; i++) {
    y = (y + r.bi() * 0.02) * 0.998;
    out[i] = y * 3.5;
  }
  return out;
}

enum Wave { sine, tri, saw, square, pulse }

double _blep(double t, double dt) {
  if (t < dt) {
    final x = t / dt;
    return x + x - x * x - 1;
  }
  if (t > 1 - dt) {
    final x = (t - 1) / dt;
    return x * x + x + x + 1;
  }
  return 0;
}

/// An oscillator. [hz] is a number or a [Curve]. Saw, square and pulse
/// are band-limited (no fizz from aliasing).
Sig osc(
  double sec,
  Object hz, {
  Wave wave = Wave.sine,
  double width = 0.5,
  double phase = 0,
}) {
  final f = _curve(hz);
  final out = Float64List(samples(sec));
  var p = phase - phase.floorToDouble();
  for (var i = 0; i < out.length; i++) {
    final dt = (f(i / _sr) / _sr).clamp(0.0, 0.49);
    double v;
    switch (wave) {
      case Wave.sine:
        v = math.sin(2 * math.pi * p);
      case Wave.tri:
        v = 4 * (p - 0.5).abs() - 1;
      case Wave.saw:
        v = 2 * p - 1 - _blep(p, dt);
      case Wave.square:
      case Wave.pulse:
        final w = wave == Wave.square ? 0.5 : width;
        v = p < w ? 1.0 : -1.0;
        v += _blep(p, dt);
        var p2 = p + 1 - w;
        p2 -= p2.floorToDouble();
        v -= _blep(p2, dt);
    }
    out[i] = v;
    p += dt;
    if (p >= 1) p -= 1;
  }
  return out;
}

/// Two-operator FM: a carrier bent by a modulator. [ratio] is the
/// modulator's frequency over the carrier's, [index] how hard it bends.
Sig fm(double sec, Object hz, {double ratio = 2, Object index = 1.0}) {
  final f = _curve(hz), ix = _curve(index);
  final out = Float64List(samples(sec));
  var pc = 0.0, pm = 0.0;
  for (var i = 0; i < out.length; i++) {
    final t = i / _sr;
    final hzNow = f(t);
    out[i] = math.sin(2 * math.pi * pc + ix(t) * math.sin(2 * math.pi * pm));
    pc += hzNow / _sr;
    pm += hzNow * ratio / _sr;
    pc -= pc.floorToDouble();
    pm -= pm.floorToDouble();
  }
  return out;
}

/// One partial of a struck thing: its pitch, how long it rings (seconds
/// to fall 60 dB) and how loud it starts.
class Mode {
  const Mode(this.hz, this.t60, [this.gain = 1]);
  final double hz, t60, gain;
}

/// A struck object ringing: the sum of its partials, each dying at its
/// own rate. What makes metal metal and wood wood is the list of modes.
Sig ring(double sec, List<Mode> modes, [Rng? r]) {
  final out = Float64List(samples(sec));
  for (final m in modes) {
    if (m.hz >= _sr * 0.48 || m.hz <= 0) continue;
    final w = 2 * math.pi * m.hz / _sr;
    final k = 6.908 / (math.max(m.t60, 0.001) * _sr);
    final ph = r == null ? 0.0 : r.u() * 0.6;
    final len = math.min(out.length, samples(m.t60 * 1.3));
    for (var i = 0; i < len; i++) {
      out[i] += m.gain * math.exp(-k * i) * math.sin(w * i + ph);
    }
  }
  return out;
}

/// Modes of a free metal bar or plate from its lowest pitch (the
/// ratios real bars have: 1, 2.76, 5.4, 8.93, 13.34...).
List<Mode> barModes(
  double hz,
  double t60, {
  int count = 6,
  double bright = 0.7,
  double damp = 0.75,
  Rng? r,
}) {
  const ratios = [1.0, 2.756, 5.404, 8.933, 13.344, 18.64, 24.81, 31.87];
  return [
    for (var i = 0; i < math.min(count, ratios.length); i++)
      Mode(
        hz * ratios[i] * (r == null ? 1 : 1 + r.bi() * 0.02),
        t60 * math.pow(damp, i),
        math.pow(bright, i).toDouble(),
      ),
  ];
}

/// Modes that are whole multiples (a string, a pipe, a voice-like tone).
List<Mode> harmonicModes(
  double hz,
  double t60, {
  int count = 8,
  double bright = 0.6,
  double damp = 0.8,
  double stretch = 0,
}) => [
  for (var i = 1; i <= count; i++)
    Mode(
      hz * i * math.sqrt(1 + stretch * i * i),
      t60 * math.pow(damp, i - 1),
      math.pow(bright, i - 1).toDouble(),
    ),
];

/// Scattered modes of a rough plate or shell (sheet metal, a bin, a
/// car panel): dense, not in tune.
List<Mode> plateModes(
  double lowHz,
  double highHz,
  double t60,
  Rng r, {
  int count = 14,
  double tilt = 0.5,
}) => [
  for (var i = 0; i < count; i++)
    () {
      final u = (i + r.u()) / count;
      final hz = lowHz * math.pow(highHz / lowHz, u);
      return Mode(
        hz,
        t60 * (1 - 0.7 * u) * r.range(0.6, 1.2),
        math.pow(1 - u, tilt * 2).toDouble() * r.range(0.4, 1),
      );
    }(),
];

// ---------------------------------------------------------------------------
// Filters
// ---------------------------------------------------------------------------

enum _Svf { low, high, band, notch }

Sig _svf(Sig x, Object hz, double q, _Svf mode) {
  final f = _curve(hz);
  final out = Float64List(x.length);
  var ic1 = 0.0, ic2 = 0.0, a1 = 0.0, a2 = 0.0, a3 = 0.0;
  final k = 1 / q;
  final fixed = hz is num;
  for (var i = 0; i < x.length; i++) {
    if (i % 16 == 0 && (i == 0 || !fixed)) {
      final fc = f(i / _sr).clamp(10.0, _sr * 0.45);
      final g = math.tan(math.pi * fc / _sr);
      a1 = 1 / (1 + g * (g + k));
      a2 = g * a1;
      a3 = g * a2;
    }
    final v3 = x[i] - ic2;
    final v1 = a1 * ic1 + a2 * v3;
    final v2 = ic2 + a2 * ic1 + a3 * v3;
    ic1 = 2 * v1 - ic1;
    ic2 = 2 * v2 - ic2;
    out[i] = switch (mode) {
      _Svf.low => v2,
      _Svf.band => v1 * k,
      _Svf.high => x[i] - k * v1 - v2,
      _Svf.notch => x[i] - k * v1,
    };
  }
  return out;
}

/// Low-pass (12 dB an octave). [hz] a number or a [Curve]; [q] above
/// 0.7 adds a peak at the cutoff.
Sig lp(Sig x, Object hz, {double q = 0.707}) => _svf(x, hz, q, _Svf.low);
Sig hp(Sig x, Object hz, {double q = 0.707}) => _svf(x, hz, q, _Svf.high);

/// Band-pass, unity gain at its centre; higher [q] is narrower.
Sig bp(Sig x, Object hz, {double q = 2}) => _svf(x, hz, q, _Svf.band);
Sig notch(Sig x, Object hz, {double q = 2}) => _svf(x, hz, q, _Svf.notch);

/// Steeper low-pass and high-pass (24 dB an octave).
Sig lp4(Sig x, Object hz) => lp(lp(x, hz), hz);
Sig hp4(Sig x, Object hz) => hp(hp(x, hz), hz);

/// Gentle one-pole low-pass (6 dB an octave): takes the edge off.
Sig lp1(Sig x, double hz) {
  final a = 1 - math.exp(-2 * math.pi * hz / _sr);
  final out = Float64List(x.length);
  var y = 0.0;
  for (var i = 0; i < x.length; i++) {
    y += a * (x[i] - y);
    out[i] = y;
  }
  return out;
}

Sig hp1(Sig x, double hz) {
  final l = lp1(x, hz);
  for (var i = 0; i < x.length; i++) {
    l[i] = x[i] - l[i];
  }
  return l;
}

/// Boosts or cuts round [hz] by [db] (a bell).
Sig peak(Sig x, double hz, double db, {double q = 1}) {
  final b = Biquad()..peak(_sr, hz, db, q);
  return _biquad(x, b);
}

Sig shelfLow(Sig x, double hz, double db) =>
    _biquad(x, Biquad()..lowShelf(_sr, hz, db));
Sig shelfHigh(Sig x, double hz, double db) =>
    _biquad(x, Biquad()..highShelf(_sr, hz, db));

Sig _biquad(Sig x, Biquad b) {
  final out = Float64List(x.length);
  for (var i = 0; i < x.length; i++) {
    out[i] = b.run(0, x[i]);
  }
  return out;
}

/// A feedback comb: turns a burst into a pitched, pipe-like or
/// string-like ring at [hz]. [damp] 0..1 darkens each pass.
Sig comb(Sig x, double hz, {double feedback = 0.9, double damp = 0.3}) {
  final d = math.max(2, (_sr / hz).round());
  final buf = Float64List(d);
  final out = Float64List(x.length);
  var p = 0, last = 0.0;
  for (var i = 0; i < x.length; i++) {
    final y = buf[p];
    last = y * (1 - damp) + last * damp;
    buf[p] = x[i] + last * feedback;
    out[i] = x[i] + y;
    p = (p + 1) % d;
  }
  return out;
}

/// Runs [x] through formant peaks (a throat or a box): each is
/// (hz, q, gain); hz may be a [Curve].
Sig formants(Sig x, List<(Object, double, double)> peaks) {
  final out = Float64List(x.length);
  for (final (hz, q, g) in peaks) {
    final b = bp(x, hz, q: q);
    for (var i = 0; i < x.length; i++) {
      out[i] += b[i] * g;
    }
  }
  return out;
}

// ---------------------------------------------------------------------------
// Shaping
// ---------------------------------------------------------------------------

Sig gain(Sig x, double g) {
  final out = Float64List(x.length);
  for (var i = 0; i < x.length; i++) {
    out[i] = x[i] * g;
  }
  return out;
}

Sig db(Sig x, double d) => gain(x, dbToGain(d));

/// Multiplies by a [Curve] (any envelope).
Sig shape(Sig x, Curve f) {
  final out = Float64List(x.length);
  for (var i = 0; i < x.length; i++) {
    out[i] = x[i] * f(i / _sr);
  }
  return out;
}

Sig mul(Sig a, Sig b) {
  final out = Float64List(math.min(a.length, b.length));
  for (var i = 0; i < out.length; i++) {
    out[i] = a[i] * b[i];
  }
  return out;
}

/// Straight-line envelope through (time, level) pairs:
/// `env(x, [0, 0, 0.01, 1, 0.3, 0])`. Before the first point and after
/// the last it holds their levels.
Sig env(Sig x, List<double> pts) {
  final out = Float64List(x.length);
  var seg = 0;
  final count = pts.length ~/ 2;
  for (var i = 0; i < x.length; i++) {
    final t = i / _sr;
    while (seg < count - 1 && t >= pts[(seg + 1) * 2]) {
      seg++;
    }
    double v;
    if (t <= pts[0]) {
      v = pts[1];
    } else if (seg >= count - 1) {
      v = pts[count * 2 - 1];
    } else {
      final t0 = pts[seg * 2], t1 = pts[seg * 2 + 2];
      final v0 = pts[seg * 2 + 1], v1 = pts[seg * 2 + 3];
      v = v0 + (v1 - v0) * (t - t0) / (t1 - t0);
    }
    out[i] = x[i] * v;
  }
  return out;
}

/// A strike's envelope: up in [attack] seconds, then dying away with
/// time constant [tau] (63% gone after tau).
Sig decay(Sig x, double tau, {double attack = 0.0005}) {
  final out = Float64List(x.length);
  final a = math.max(1, samples(attack));
  for (var i = 0; i < x.length; i++) {
    final up = i < a ? i / a : 1.0;
    out[i] = x[i] * up * math.exp(-(i - math.min(i, a)) / (tau * _sr));
  }
  return out;
}

/// A swell and fall shaped like a breath or a pass-by: rises to its
/// top at [peakAt] (0..1 of the length) and falls away.
Sig swell(Sig x, {double peakAt = 0.4, double sharp = 2}) {
  final out = Float64List(x.length);
  for (var i = 0; i < x.length; i++) {
    final u = i / x.length;
    final v = u < peakAt
        ? math.pow(u / peakAt, sharp)
        : math.pow((1 - u) / (1 - peakAt), sharp);
    out[i] = x[i] * v;
  }
  return out;
}

/// Sums signals; the result is as long as the longest.
Sig mix(List<Sig> xs) {
  var n = 0;
  for (final x in xs) {
    n = math.max(n, x.length);
  }
  final out = Float64List(n);
  for (final x in xs) {
    for (var i = 0; i < x.length; i++) {
      out[i] += x[i];
    }
  }
  return out;
}

/// [x] starting [sec] later.
Sig at(double sec, Sig x) {
  final d = samples(sec);
  final out = Float64List(x.length + d);
  out.setRange(d, out.length, x);
  return out;
}

/// One after another.
Sig join(List<Sig> xs) {
  var n = 0;
  for (final x in xs) {
    n += x.length;
  }
  final out = Float64List(n);
  var p = 0;
  for (final x in xs) {
    out.setRange(p, p + x.length, x);
    p += x.length;
  }
  return out;
}

Sig take(Sig x, double sec) {
  final out = Float64List(samples(sec));
  out.setRange(0, math.min(out.length, x.length), x);
  return out;
}

/// Soft saturation (tape, an overdriven speaker): [amount] 0 leaves it
/// clean, 1 is warm, 4 is crunchy. Level is kept about the same.
Sig drive(Sig x, double amount) {
  if (amount <= 0) return x;
  final g = 1 + amount * 3;
  final norm = _tanh(g);
  final out = Float64List(x.length);
  for (var i = 0; i < x.length; i++) {
    out[i] = _tanh(x[i] * g) / norm;
  }
  return out;
}

double _tanh(double x) {
  if (x > 10) return 1;
  if (x < -10) return -1;
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

/// The crunch of an old console's sound chip: fewer bits and a lower
/// sample rate ([hold] = keep each sample this many steps).
Sig crush(Sig x, {int bits = 10, int hold = 2, double mixIn = 1}) {
  final out = Float64List(x.length);
  final q = math.pow(2, bits - 1).toDouble();
  var held = 0.0;
  for (var i = 0; i < x.length; i++) {
    if (i % hold == 0) held = (x[i] * q).roundToDouble() / q;
    out[i] = x[i] * (1 - mixIn) + held * mixIn;
  }
  return out;
}

/// Plays [x] faster or slower (pitch and length together), by a number
/// or a [Curve] of output time.
Sig speed(Sig x, Object ratio) {
  final f = _curve(ratio);
  final out = <double>[];
  var p = 0.0;
  var i = 0;
  while (p < x.length - 1) {
    final a = p.floor();
    final fr = p - a;
    out.add(x[a] * (1 - fr) + x[a + 1] * fr);
    p += f(i / _sr);
    i++;
    if (i > _sr * 120) break;
  }
  return Float64List.fromList(out);
}

Sig reverse(Sig x) => Float64List.fromList(x.reversed.toList());

/// Amplitude wobble: [depth] 0..1 at [hz] (a number or a [Curve]).
Sig tremolo(Sig x, Object hz, double depth, {Wave wave = Wave.sine}) {
  final l = osc(seconds(x), hz, wave: wave);
  final out = Float64List(x.length);
  for (var i = 0; i < x.length; i++) {
    out[i] = x[i] * (1 - depth * (0.5 + 0.5 * l[i]));
  }
  return out;
}

/// Slow random drift between 0 and 1, changing about [hz] times a
/// second: gusts of wind, a flickering flame, an unsteady throat.
Curve wander(Rng r, double hz, {double sec = 30}) {
  final n = (sec * hz).ceil() + 3;
  final pts = [for (var i = 0; i < n; i++) r.u()];
  return (t) {
    final x = (t * hz).clamp(0.0, n - 2.001);
    final i = x.floor();
    final f = x - i;
    final s = f * f * (3 - 2 * f);
    return pts[i] * (1 - s) + pts[i + 1] * s;
  };
}

/// Many small sounds scattered over [sec]: raindrops, gravel, sparks,
/// crackles. [grain] makes each one; [density] (0..1 over time) says
/// where they fall thickest.
Sig scatter(
  double sec,
  int count,
  Rng r,
  Sig Function(Rng r, double t) grain, {
  Curve? density,
}) {
  final out = Float64List(samples(sec));
  var placed = 0, tries = 0;
  while (placed < count && tries < count * 40) {
    tries++;
    final t = r.u() * sec;
    if (density != null && r.u() > density(t)) continue;
    final g = grain(r, t);
    // A grain that would run off the end is moved back to fit whole.
    final p = math.max(0, math.min(samples(t), out.length - g.length));
    for (var i = 0; i < g.length && p + i < out.length; i++) {
      out[p + i] += g[i];
    }
    placed++;
  }
  return out;
}

/// A tiny click with a pitch: the first instant of a hard contact.
Sig tick(Rng r, {double hz = 3000, double ms = 2, double q = 1.5}) =>
    decay(bp(white(ms * 4 / 1000, r), hz, q: q), ms / 1000 * 0.6);

/// A buzzing throat or reed: a pulse train at [hz] whose pitch shakes
/// a little ([jitter]) with breath mixed in. Feed it to [formants].
Sig voiceSource(
  double sec,
  Object hz,
  Rng r, {
  double jitter = 0.02,
  double breath = 0.1,
  double rough = 0,
}) {
  final f = _curve(hz);
  final wob = wander(r, 25, sec: sec + 1);
  final sub = wander(r, 60, sec: sec + 1);
  final out = Float64List(samples(sec));
  var p = 0.0;
  var cyc = 1.0;
  for (var i = 0; i < out.length; i++) {
    final t = i / _sr;
    final hzNow = f(t) * (1 + jitter * (wob(t) * 2 - 1));
    p += hzNow / _sr;
    if (p >= 1) {
      p -= 1;
      // Rough voices drop or weaken some cycles (a growl's rattle).
      cyc = rough > 0 ? 1 - rough * sub(t) * (r.u() < 0.5 ? 1.0 : 0.3) : 1.0;
    }
    // A glottal-like pulse: quick closure, slow opening.
    final pulse = p < 0.4 ? math.sin(math.pi * p / 0.4) : -0.15;
    out[i] = pulse * cyc + breath * r.bi();
  }
  return hp1(out, 40);
}

// ---------------------------------------------------------------------------
// Effects from fx_kit
// ---------------------------------------------------------------------------

/// Runs mono [x] (or a stereo pair) through fx_kit effects, with [tail]
/// seconds added for echoes and reverb to die away. Returns the same
/// number of channels it was given.
List<Sig> fxStereo(Sig l, Sig r, List<EffectSpec> specs, {double tail = 0}) {
  final n = math.max(l.length, r.length) + samples(tail);
  final buf = Float32List(n * 2);
  for (var i = 0; i < l.length; i++) {
    buf[i * 2] = l[i];
  }
  for (var i = 0; i < r.length; i++) {
    buf[i * 2 + 1] = r[i];
  }
  for (final s in specs) {
    Effect.create(s, _sr).process(buf, n);
  }
  final ol = Float64List(n), or = Float64List(n);
  for (var i = 0; i < n; i++) {
    ol[i] = buf[i * 2];
    or[i] = buf[i * 2 + 1];
  }
  return [ol, or];
}

Sig fx(Sig x, List<EffectSpec> specs, {double tail = 0}) {
  final st = fxStereo(x, x, specs, tail: tail);
  final out = Float64List(st[0].length);
  for (var i = 0; i < out.length; i++) {
    out[i] = (st[0][i] + st[1][i]) * 0.5;
  }
  return out;
}

EffectSpec reverbSpec({
  double size = 0.4,
  double damp = 0.5,
  double mix = 0.2,
}) => EffectSpec(
  EffectKind.reverb,
  values: {'size': size, 'damp': damp, 'mix': mix},
);

EffectSpec echoSpec({
  double ms = 180,
  double feedback = 0.3,
  double damp = 0.4,
  double mix = 0.25,
  bool pingpong = false,
}) => EffectSpec(
  EffectKind.echo,
  values: {
    'time': ms,
    'feedback': feedback,
    'damp': damp,
    'pingpong': pingpong ? 1 : 0,
    'mix': mix,
  },
);

EffectSpec chorusSpec({
  double rate = 0.6,
  double depth = 3,
  double mix = 0.5,
}) => EffectSpec(
  EffectKind.chorus,
  values: {'rate': rate, 'depth': depth, 'mix': mix},
);

EffectSpec compSpec({
  double threshold = -18,
  double ratio = 4,
  double attack = 3,
  double release = 90,
  double makeup = 4,
}) => EffectSpec(
  EffectKind.compressor,
  values: {
    'threshold': threshold,
    'ratio': ratio,
    'attack': attack,
    'release': release,
    'makeup': makeup,
  },
);

/// A little room round a dry sound. Short by default: a place, not a
/// cathedral.
Sig room(
  Sig x, {
  double size = 0.3,
  double damp = 0.5,
  double mix = 0.15,
  double tail = 0.5,
}) => fx(x, [reverbSpec(size: size, damp: damp, mix: mix)], tail: tail);

/// Makes a loop join itself without a bump: [x] must be [xfade]
/// seconds longer than the loop wanted; that extra end is faded into
/// the start.
Sig seamless(Sig x, double xfade) {
  final f = samples(xfade);
  final n = x.length - f;
  final out = Float64List(n);
  out.setRange(0, n, x);
  for (var i = 0; i < f; i++) {
    final u = i / f;
    final a = math.sin(u * math.pi / 2), b = math.cos(u * math.pi / 2);
    out[i] = x[i] * a + x[n + i] * b;
  }
  return out;
}
