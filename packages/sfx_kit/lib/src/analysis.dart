// Measuring a sound, since numbers are all this code can check:
// peak, loudness, where its energy sits, clicks at its ends, how well a
// loop joins, how much two variations differ.
import 'dart:math' as math;
import 'dart:typed_data';

import 'dsp.dart';

double peakOf(Sig x) {
  var p = 0.0;
  for (final v in x) {
    if (v.abs() > p) p = v.abs();
  }
  return p;
}

double rmsOf(Sig x, [int from = 0, int? to]) {
  to ??= x.length;
  if (to <= from) return 0;
  var s = 0.0;
  for (var i = from; i < to; i++) {
    s += x[i] * x[i];
  }
  return math.sqrt(s / (to - from));
}

/// The ear's frequency weighting (the K curve of loudness meters): a
/// high shelf and a low cut.
Sig kWeight(Sig x) {
  // Coefficients for 44.1 kHz.
  const b0 = 1.5308412300503478, b1 = -2.6509799951547297;
  const b2 = 1.1690790799215869, a1 = -1.6636551132560204;
  const a2 = 0.7125954280732254;
  const c0 = 1.0, c1 = -2.0, c2 = 1.0;
  const d1 = -1.9891696736297957, d2 = 0.9891990357870394;
  final out = Float64List(x.length);
  var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0;
  var u1 = 0.0, u2 = 0.0, v1 = 0.0, v2 = 0.0;
  for (var i = 0; i < x.length; i++) {
    final s = x[i];
    final y = b0 * s + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
    x2 = x1;
    x1 = s;
    y2 = y1;
    y1 = y;
    final v = c0 * y + c1 * u1 + c2 * u2 - d1 * v1 - d2 * v2;
    u2 = u1;
    u1 = y;
    v2 = v1;
    v1 = v;
    out[i] = v;
  }
  return out;
}

/// Loudness of a one-shot, in dB like a loudness meter's LUFS: the
/// loudest 200 ms of the ear-weighted signal (shorter sounds are spread
/// over 200 ms, as the ear does). Loops: the whole length.
double loudnessOf(List<Sig> chans, {bool whole = false}) {
  final ks = [for (final c in chans) kWeight(c)];
  final n = ks[0].length;
  final win = whole ? n : samples(0.2);
  final sq = Float64List(n);
  for (final k in ks) {
    for (var i = 0; i < n; i++) {
      sq[i] += k[i] * k[i];
    }
  }
  var best = 0.0, sum = 0.0;
  for (var i = 0; i < n; i++) {
    sum += sq[i];
    if (i >= win) sum -= sq[i - win];
    if (sum > best) best = sum;
  }
  final ms = best / win;
  return ms <= 1e-14 ? -120 : -0.691 + 10 * math.log(ms) / math.ln10;
}

void _fft(Float64List re, Float64List im) {
  final n = re.length;
  for (var i = 1, j = 0; i < n; i++) {
    var bit = n >> 1;
    for (; j & bit != 0; bit >>= 1) {
      j ^= bit;
    }
    j ^= bit;
    if (i < j) {
      final tr = re[i];
      re[i] = re[j];
      re[j] = tr;
      final ti = im[i];
      im[i] = im[j];
      im[j] = ti;
    }
  }
  for (var len = 2; len <= n; len <<= 1) {
    final ang = -2 * math.pi / len;
    final wr = math.cos(ang), wi = math.sin(ang);
    for (var i = 0; i < n; i += len) {
      var cr = 1.0, ci = 0.0;
      for (var j = 0; j < len >> 1; j++) {
        final a = i + j, b = i + j + (len >> 1);
        final xr = re[b] * cr - im[b] * ci, xi = re[b] * ci + im[b] * cr;
        re[b] = re[a] - xr;
        im[b] = im[a] - xi;
        re[a] += xr;
        im[a] += xi;
        final nr = cr * wr - ci * wi;
        ci = cr * wi + ci * wr;
        cr = nr;
      }
    }
  }
}

/// Power spectrum of [size] samples from [start] (Hann window);
/// [size] a power of two. Bin k is k * 44100 / size Hz.
Float64List powerSpectrum(Sig x, int start, int size) {
  final re = Float64List(size), im = Float64List(size);
  for (var i = 0; i < size; i++) {
    final p = start + i;
    final w = 0.5 - 0.5 * math.cos(2 * math.pi * i / size);
    re[i] = p >= 0 && p < x.length ? x[p] * w : 0;
  }
  _fft(re, im);
  final out = Float64List(size >> 1);
  for (var i = 0; i < out.length; i++) {
    out[i] = re[i] * re[i] + im[i] * im[i];
  }
  return out;
}

/// The whole sound's energy in [bands] bands spaced like the ear's
/// (log steps from 40 Hz to 18 kHz), in dB.
Float64List bandSpectrum(Sig x, {int bands = 24}) {
  const size = 2048;
  final acc = Float64List(size >> 1);
  for (var s = -size ~/ 2; s < x.length; s += size ~/ 2) {
    final p = powerSpectrum(x, s, size);
    for (var i = 0; i < acc.length; i++) {
      acc[i] += p[i];
    }
  }
  final out = Float64List(bands);
  for (var b = 0; b < bands; b++) {
    final lo = 40 * math.pow(18000 / 40, b / bands);
    final hi = 40 * math.pow(18000 / 40, (b + 1) / bands);
    var e = 0.0;
    final k0 = (lo * size / sampleRate).floor().clamp(1, acc.length - 1);
    final k1 = (hi * size / sampleRate).ceil().clamp(k0 + 1, acc.length);
    for (var k = k0; k < k1; k++) {
      e += acc[k];
    }
    out[b] = 10 * math.log(e + 1e-12) / math.ln10;
  }
  return out;
}

/// Where the sound's energy sits on average (Hz): low = dull or heavy,
/// high = bright or thin.
double centroidOf(Sig x) {
  const size = 2048;
  var num = 0.0, den = 0.0;
  for (var s = 0; s < x.length; s += size) {
    final p = powerSpectrum(x, s, size);
    for (var i = 1; i < p.length; i++) {
      num += p[i] * i * sampleRate / size;
      den += p[i];
    }
  }
  return den <= 0 ? 0 : num / den;
}

/// Share of the energy between [lo] and [hi] Hz (0..1).
double bandShare(Sig x, double lo, double hi) {
  const size = 2048;
  var inb = 0.0, all = 0.0;
  for (var s = 0; s < x.length; s += size) {
    final p = powerSpectrum(x, s, size);
    for (var i = 1; i < p.length; i++) {
      final hz = i * sampleRate / size;
      all += p[i];
      if (hz >= lo && hz < hi) inb += p[i];
    }
  }
  return all <= 0 ? 0 : inb / all;
}

/// Seconds for the sound to fall [dbDown] below its peak for good.
double decayTime(Sig x, {double dbDown = 30}) {
  final p = peakOf(x) * dbToGain(-dbDown);
  for (var i = x.length - 1; i >= 0; i--) {
    if (x[i].abs() > p) return i / sampleRate;
  }
  return 0;
}

/// How unlike two takes are: the mean difference of their band spectra
/// in dB, plus their difference in length and brightness. 0 = the same.
double difference(Sig a, Sig b) => Print(a).unlike(Print(b));

/// What [difference] looks at in a sound, worked out once, so one sound
/// can be held against many.
class Print {
  Print(Sig x)
    : bands = bandSpectrum(x),
      centre = centroidOf(x),
      length = x.length {
    mean = bands.reduce((a, b) => a + b) / bands.length;
  }
  final List<double> bands;
  final double centre;
  final int length;
  late final double mean;

  double unlike(Print o) {
    // Compare shapes, not levels.
    var d = 0.0;
    var n = 0;
    for (var i = 0; i < bands.length; i++) {
      final a = bands[i] - mean, b = o.bands[i] - o.mean;
      // Only bands that matter in at least one of them.
      if (a < -30 && b < -30) continue;
      d += (a - b).abs();
      n++;
    }
    final spec = n == 0 ? 0.0 : d / n;
    final len = (length - o.length).abs() / math.max(length, o.length);
    final bright =
        (centre - o.centre).abs() / math.max(1.0, math.max(centre, o.centre));
    return spec + len * 20 + bright * 20;
  }
}

/// The jump where a loop's end meets its start, against the biggest
/// step between neighbouring samples anywhere inside it. Under about 1
/// the join cannot be told from the rest.
double loopBump(Sig x) {
  if (x.length < 4) return 0;
  var biggest = 1e-9;
  for (var i = 1; i < x.length; i++) {
    final d = (x[i] - x[i - 1]).abs();
    if (d > biggest) biggest = d;
  }
  return (x[0] - x[x.length - 1]).abs() / biggest;
}

/// Level change across a loop's join, in dB: the last 150 ms against
/// the first 150 ms, less the biggest such change between neighbouring
/// stretches anywhere inside the loop (a throbbing loop changes level
/// all the time; the join must not stand out from that). 0 or less: the
/// join is no rougher than the loop itself.
double loopLevelStep(Sig x) {
  final w = samples(0.15);
  if (x.length < w * 4) return 0;
  double level(int from) => gainToDb(rmsOf(x, from, from + w) + 1e-9);
  final join = (level(0) - level(x.length - w)).abs();
  var inside = 0.0;
  for (var p = 0; p + 2 * w <= x.length; p += w ~/ 2) {
    final d = (level(p + w) - level(p)).abs();
    if (d > inside) inside = d;
  }
  return join - inside;
}
