/// Drum kits. Every piece is one hit into a mono buffer.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'dsp.dart';
import 'inst.dart';

typedef HitFn = Float32List Function(double vel, int seed);

class Piece {
  const Piece(this.fn, {this.level = 1, this.pan = 0, this.choke});
  final HitFn fn;
  final double level, pan;

  /// A hit on this piece cuts the ring of that one (closed hat, open hat).
  final String? choke;
}

Float32List _buf(double seconds) => Float32List((seconds * srd).round());

void _norm(Float32List b, double vel, [double to = 0.8]) {
  var p = 0.0;
  for (final v in b) {
    if (v.abs() > p) p = v.abs();
  }
  final g = p > 0 ? to / p * math.pow(vel, 1.4) : 0.0;
  final fade = math.min(b.length, 400);
  for (var i = 0; i < b.length; i++) {
    b[i] *= g;
    if (i >= b.length - fade) b[i] *= (b.length - i) / fade;
  }
}

HitFn kick(
        {double low = 50,
        double sweep = 120,
        double sweepT = 0.024,
        double decay = 0.17,
        double click = 0.35,
        double drive = 1.6,
        double len = 0.5}) =>
    (vel, seed) {
      final r = Rng(seed);
      final b = _buf(len);
      var ph = 0.0;
      final bp = Svf()..set(3200, 1.2);
      for (var i = 0; i < b.length; i++) {
        final t = i / srd;
        final f = low + sweep * (0.5 + 0.5 * vel) * math.exp(-t / sweepT);
        ph += tau * f / srd;
        var v = math.sin(ph) * math.exp(-t / decay);
        bp.run(r.bi());
        v += bp.bp * click * vel * math.exp(-t / 0.004);
        b[i] = tanh(v * drive);
      }
      _norm(b, vel);
      return b;
    };

HitFn snare(
        {double tone = 185,
        double noiseT = 0.1,
        double body = 0.8,
        double lo = 1400,
        double hi = 9000,
        double len = 0.42}) =>
    (vel, seed) {
      final r = Rng(seed);
      final b = _buf(len);
      final hp = Svf()..set(lo, 0.8);
      final lp = Svf()..set(hi, 0.7);
      var p1 = 0.0, p2 = 0.0;
      final nt = noiseT * (0.7 + 0.5 * vel);
      for (var i = 0; i < b.length; i++) {
        final t = i / srd;
        final bend = 1 + 0.25 * math.exp(-t / 0.012);
        p1 += tau * tone * bend / srd;
        p2 += tau * tone * 1.78 * bend / srd;
        final head = (math.sin(p1) * math.exp(-t / 0.07) +
                0.5 * math.sin(p2) * math.exp(-t / 0.045)) *
            body;
        hp.run(r.bi());
        lp.run(hp.hp);
        final wires = lp.lp * (math.exp(-t / nt) + 0.6 * math.exp(-t / 0.012));
        b[i] = tanh((head + wires * (0.7 + 0.4 * vel)) * 1.5);
      }
      _norm(b, vel);
      return b;
    };

/// A cloud of ringing modes: cymbals, hats, tambourines.
HitFn metal(
        {double lo = 3000,
        double hi = 12000,
        int modes = 34,
        double t60 = 0.08,
        double noise = 0.4,
        double noiseT = 0.03,
        double hp = 5000,
        double tilt = 0.6,
        int id = 1,
        double attackMs = 0.3}) =>
    (vel, seed) {
      final r = Rng(id * 7919);
      final freqs = <double>[], amps = <double>[], ts = <double>[];
      for (var k = 0; k < modes; k++) {
        final x = (k + r.next()) / modes;
        final f = lo * math.pow(hi / lo, x);
        freqs.add(f);
        amps.add((0.5 + r.next()) * math.pow(lo / f, tilt * (1.2 - vel)));
        ts.add(t60 * (0.5 + r.next()) * math.pow(lo / f, 0.35));
      }
      final b = modal(freqs, amps, ts, 0, maxLen: 4, softMs: attackMs);
      final r2 = Rng(seed);
      final f = Svf()..set(hp, 0.7);
      final n = math.min(b.length, (noiseT * 6 * srd).round());
      for (var i = 0; i < n; i++) {
        f.run(r2.bi());
        b[i] += f.hp * noise * math.exp(-i / (noiseT * srd));
      }
      _norm(b, vel);
      return b;
    };

HitFn tom(double f0, {double decay = 0.2}) => (vel, seed) {
      final r = Rng(seed);
      final b = _buf(0.6);
      var ph = 0.0, ph2 = 0.0;
      final lp = Svf()..set(2500, 0.7);
      for (var i = 0; i < b.length; i++) {
        final t = i / srd;
        final f = f0 * (1 + 0.45 * math.exp(-t / 0.035));
        ph += tau * f / srd;
        ph2 += tau * f * 1.59 / srd;
        lp.run(r.bi());
        b[i] = math.sin(ph) * math.exp(-t / decay) +
            0.3 * math.sin(ph2) * math.exp(-t / (decay * 0.5)) +
            lp.lp * 0.5 * vel * math.exp(-t / 0.01);
      }
      _norm(b, vel);
      return b;
    };

Float32List _clap(double vel, int seed) {
  final r = Rng(seed);
  final b = _buf(0.35);
  final f = Svf()..set(1500, 1.6);
  const starts = [0.0, 0.011, 0.022, 0.031];
  for (var i = 0; i < b.length; i++) {
    final t = i / srd;
    var e = 0.0;
    for (final s in starts) {
      if (t >= s) e += math.exp(-(t - s) / 0.006);
    }
    if (t >= 0.031) e += 0.7 * math.exp(-(t - 0.031) / 0.07);
    f.run(r.bi());
    b[i] = (f.bp + f.hp * 0.2) * e;
  }
  _norm(b, vel);
  return b;
}

Float32List _shaker(double vel, int seed) {
  final r = Rng(seed);
  final b = _buf(0.12);
  final f = Svf()..set(6500, 1.0);
  for (var i = 0; i < b.length; i++) {
    final t = i / srd;
    f.run(r.bi());
    final e = math.min(1.0, t / 0.012) * math.exp(-t / 0.028);
    b[i] = (f.hp * 0.6 + f.bp) * e;
  }
  _norm(b, vel);
  return b;
}

HitFn block(List<double> f, double t60) => (vel, seed) {
      final b = modal(f, <double>[1, 0.5, 0.25].sublist(0, f.length),
          [t60, t60 * 0.7, t60 * 0.5].sublist(0, f.length), 0);
      _norm(b, vel);
      return b;
    };

Float32List _granCassa(double vel, int seed) {
  final r = Rng(seed);
  final b = _buf(1.6);
  var ph = 0.0;
  final lp = Svf()..set(300, 0.7);
  for (var i = 0; i < b.length; i++) {
    final t = i / srd;
    ph += tau * (46 + 26 * math.exp(-t / 0.05)) / srd;
    lp.run(r.bi());
    b[i] = math.sin(ph) * math.exp(-t / 0.45) +
        lp.lp * 1.5 * math.exp(-t / 0.03);
  }
  _norm(b, vel);
  return b;
}

Float32List _swell(double vel, int seed) {
  // A cymbal roll that grows for two seconds and rings.
  final r = Rng(seed);
  final b = _buf(3.4);
  final f1 = Svf()..set(5200, 1.2), f2 = Svf()..set(8300, 1.5);
  final hp = Svf()..set(2500, 0.7);
  for (var i = 0; i < b.length; i++) {
    final t = i / srd;
    final e = t < 2 ? math.pow(t / 2, 2.2) : math.exp(-(t - 2) / 0.45);
    final x = r.bi();
    f1.run(x);
    f2.run(x);
    hp.run(x);
    b[i] = (hp.hp * 0.5 + f1.bp + f2.bp) * e;
  }
  _norm(b, vel);
  return b;
}

final HitFn _hatClosed = metal(t60: 0.07, noiseT: 0.012, id: 3);
final HitFn _hatOpen =
    metal(t60: 0.55, noise: 0.3, noiseT: 0.09, id: 3, modes: 40);
final HitFn _ride = metal(
    lo: 900, hi: 11000, modes: 46, t60: 2.0, noise: 0.25, hp: 6000, id: 5);
final HitFn _rideBell = metal(
    lo: 620, hi: 7000, modes: 18, t60: 1.6, noise: 0.1, tilt: 1.2, id: 6);
final HitFn _crash = metal(
    lo: 700,
    hi: 13000,
    modes: 70,
    t60: 2.4,
    noise: 0.5,
    noiseT: 0.12,
    hp: 3500,
    tilt: 0.35,
    id: 7);
final HitFn _china = metal(
    lo: 500, hi: 9000, modes: 50, t60: 1.1, noise: 0.6, noiseT: 0.1, id: 8);
final HitFn _tamb = metal(
    lo: 5000, hi: 13000, modes: 24, t60: 0.16, noise: 0.5, noiseT: 0.03, id: 9);
final HitFn _splash = metal(
    lo: 1500, hi: 13000, modes: 40, t60: 0.7, noise: 0.5, noiseT: 0.06, id: 10);

/// The letters a drum pattern may use:
/// k kick, s snare, m side stick, h closed hat, H open hat, r ride, R ride
/// bell, c crash, C china, z splash, 1 2 3 toms (high to low), p clap,
/// b tambourine, a shaker, w woodblock, W low block, t tick, g great drum,
/// u cymbal swell (it peaks two seconds after its place).
Map<String, Piece> kit(String style) {
  final common = <String, Piece>{
    'h': Piece(_hatClosed, level: 0.27, pan: 0.3, choke: 'H'),
    'H': Piece(_hatOpen, level: 0.27, pan: 0.3),
    'r': Piece(_ride, level: 0.25, pan: -0.35),
    'R': Piece(_rideBell, level: 0.3, pan: -0.35),
    'c': Piece(_crash, level: 0.42, pan: -0.25),
    'C': Piece(_china, level: 0.38, pan: 0.4),
    'z': Piece(_splash, level: 0.3, pan: 0.2),
    '1': Piece(tom(196), level: 0.7, pan: 0.3),
    '2': Piece(tom(146), level: 0.72, pan: 0),
    '3': Piece(tom(98, decay: 0.26), level: 0.75, pan: -0.35),
    'p': Piece(_clap, level: 0.55, pan: 0.05),
    'b': Piece(_tamb, level: 0.22, pan: -0.4),
    'a': Piece(_shaker, level: 0.2, pan: 0.45),
    'w': Piece(block([1150, 2700], 0.09), level: 0.4, pan: 0.35),
    'W': Piece(block([760, 1900], 0.11), level: 0.4, pan: -0.3),
    't': Piece(block([2100, 4900, 7300], 0.045), level: 0.3, pan: 0.1),
    'g': Piece(_granCassa, level: 1.0),
    'u': Piece(_swell, level: 0.4, pan: 0.1),
    'm': Piece(block([530, 1730, 2950], 0.07), level: 0.5, pan: -0.1),
  };
  switch (style) {
    case 'hop':
      return {
        ...common,
        'k': Piece(
            kick(
                low: 44,
                sweep: 80,
                sweepT: 0.04,
                decay: 0.28,
                click: 0.15,
                drive: 2.2,
                len: 0.7),
            level: 1.0),
        's': Piece(
            snare(tone: 200, noiseT: 0.085, lo: 900, hi: 6500, body: 1.0),
            level: 0.82),
        'h': Piece(metal(t60: 0.05, noiseT: 0.01, hi: 10000, id: 4),
            level: 0.22, pan: 0.25, choke: 'H'),
      };
    case 'soft':
      return {
        ...common,
        'k': Piece(kick(low: 52, sweep: 60, decay: 0.14, click: 0.12, drive: 1),
            level: 0.8),
        's': Piece(
            snare(tone: 210, noiseT: 0.14, lo: 2500, hi: 8000, body: 0.3),
            level: 0.5),
        'h': Piece(_hatClosed, level: 0.18, pan: 0.3, choke: 'H'),
      };
    default:
      return {
        ...common,
        'k': Piece(kick(), level: 1.0),
        's': Piece(snare(), level: 0.85, pan: 0.05),
      };
  }
}
