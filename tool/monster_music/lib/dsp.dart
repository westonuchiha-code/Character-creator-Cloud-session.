/// Offline sound tools for the soundtrack: buffers, filters, a stereo hall,
/// a limiter and loudness measuring. Everything is 44.1 kHz.
library;

import 'dart:math' as math;
import 'dart:typed_data';

const int sr = 44100;
const double srd = 44100.0;
const double tau = math.pi * 2;

double mtof(num m) => 440.0 * math.pow(2.0, (m - 69) / 12.0);
double dbToLin(double db) => math.pow(10.0, db / 20.0).toDouble();
double linToDb(double v) => v <= 1e-12 ? -240.0 : 20 * math.log(v) / math.ln10;

/// A small, fast, seeded random source (the same sound every render).
class Rng {
  Rng(int seed) : _s = (seed * 2654435761 + 12345) & 0xFFFFFFFF {
    for (var i = 0; i < 4; i++) {
      next();
    }
  }
  int _s;

  /// 0 to 1.
  double next() {
    _s ^= (_s << 13) & 0xFFFFFFFF;
    _s ^= _s >> 17;
    _s ^= (_s << 5) & 0xFFFFFFFF;
    return _s / 4294967296.0;
  }

  /// -1 to 1.
  double bi() => next() * 2 - 1;
  double range(double a, double b) => a + (b - a) * next();
}

int hashStr(String s) {
  var h = 2166136261;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 16777619) & 0xFFFFFFFF;
  }
  return h;
}

/// A stereo buffer.
class Stereo {
  Stereo(int n) : l = Float32List(n), r = Float32List(n);
  final Float32List l, r;
  int get length => l.length;

  void add(Stereo o, [double g = 1]) {
    final n = math.min(length, o.length);
    for (var i = 0; i < n; i++) {
      l[i] += o.l[i] * g;
      r[i] += o.r[i] * g;
    }
  }

  void gain(double g) {
    for (var i = 0; i < length; i++) {
      l[i] *= g;
      r[i] *= g;
    }
  }

  double peak() {
    var p = 0.0;
    for (var i = 0; i < length; i++) {
      final a = l[i].abs(), b = r[i].abs();
      if (a > p) p = a;
      if (b > p) p = b;
    }
    return p;
  }
}

/// Topology-preserving state variable filter; the cutoff may move every
/// sample. [lp], [bp], [hp] hold the last outputs.
class Svf {
  double _s1 = 0, _s2 = 0;
  double _g = 0.1, _k = 1.4, _a1 = 0, _a2 = 0, _a3 = 0;
  double lp = 0, bp = 0, hp = 0;

  void set(double hz, [double q = 0.707]) {
    final f = hz < 15 ? 15.0 : (hz > 19000 ? 19000.0 : hz);
    _g = math.tan(math.pi * f / srd);
    _k = 1 / q;
    _a1 = 1 / (1 + _g * (_g + _k));
    _a2 = _g * _a1;
    _a3 = _g * _a2;
  }

  void run(double x) {
    final v3 = x - _s2;
    final v1 = _a1 * _s1 + _a2 * v3;
    final v2 = _s2 + _a2 * _s1 + _a3 * v3;
    _s1 = 2 * v1 - _s1;
    _s2 = 2 * v2 - _s2;
    lp = v2;
    bp = v1;
    hp = x - _k * v1 - v2;
  }
}

/// RBJ biquad.
class Biquad {
  double b0 = 1, b1 = 0, b2 = 0, a1 = 0, a2 = 0;
  double _x1 = 0, _x2 = 0, _y1 = 0, _y2 = 0;

  Biquad.lowPass(double f, [double q = 0.707]) {
    _set(f, q, 0);
  }
  Biquad.highPass(double f, [double q = 0.707]) {
    _set(f, q, 1);
  }
  Biquad.bandPass(double f, [double q = 1]) {
    _set(f, q, 2);
  }
  Biquad.peak(double f, double db, [double q = 1]) {
    final a = math.pow(10, db / 40).toDouble();
    final w = tau * f / srd, al = math.sin(w) / (2 * q), c = math.cos(w);
    final a0 = 1 + al / a;
    b0 = (1 + al * a) / a0;
    b1 = -2 * c / a0;
    b2 = (1 - al * a) / a0;
    a1 = -2 * c / a0;
    a2 = (1 - al / a) / a0;
  }
  Biquad.highShelf(double f, double db) {
    final a = math.pow(10, db / 40).toDouble();
    final w = tau * f / srd, c = math.cos(w), s = math.sin(w);
    final al = s / 2 * math.sqrt(2.0);
    final sq = 2 * math.sqrt(a) * al;
    final a0 = (a + 1) - (a - 1) * c + sq;
    b0 = a * ((a + 1) + (a - 1) * c + sq) / a0;
    b1 = -2 * a * ((a - 1) + (a + 1) * c) / a0;
    b2 = a * ((a + 1) + (a - 1) * c - sq) / a0;
    a1 = 2 * ((a - 1) - (a + 1) * c) / a0;
    a2 = ((a + 1) - (a - 1) * c - sq) / a0;
  }
  Biquad.lowShelf(double f, double db) {
    final a = math.pow(10, db / 40).toDouble();
    final w = tau * f / srd, c = math.cos(w), s = math.sin(w);
    final al = s / 2 * math.sqrt(2.0);
    final sq = 2 * math.sqrt(a) * al;
    final a0 = (a + 1) + (a - 1) * c + sq;
    b0 = a * ((a + 1) - (a - 1) * c + sq) / a0;
    b1 = 2 * a * ((a - 1) - (a + 1) * c) / a0;
    b2 = a * ((a + 1) - (a - 1) * c - sq) / a0;
    a1 = -2 * ((a - 1) + (a + 1) * c) / a0;
    a2 = ((a + 1) + (a - 1) * c - sq) / a0;
  }

  void _set(double f, double q, int type) {
    final w = tau * f.clamp(10, srd * 0.45) / srd;
    final al = math.sin(w) / (2 * q), c = math.cos(w);
    final a0 = 1 + al;
    switch (type) {
      case 0:
        b0 = (1 - c) / 2 / a0;
        b1 = (1 - c) / a0;
        b2 = b0;
      case 1:
        b0 = (1 + c) / 2 / a0;
        b1 = -(1 + c) / a0;
        b2 = b0;
      default:
        b0 = al / a0;
        b1 = 0;
        b2 = -al / a0;
    }
    a1 = -2 * c / a0;
    a2 = (1 - al) / a0;
  }

  double run(double x) {
    final y = b0 * x + b1 * _x1 + b2 * _x2 - a1 * _y1 - a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y;
    return y;
  }

  void process(Float32List b) {
    for (var i = 0; i < b.length; i++) {
      b[i] = run(b[i]);
    }
  }
}

double softClip(double x) {
  if (x > 3) return 1;
  if (x < -3) return -1;
  return x * (27 + x * x) / (27 + 9 * x * x);
}

double _tanh(double x) {
  if (x > 4) return 1;
  if (x < -4) return -1;
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

double tanh(double x) => _tanh(x);

/// The hall every track shares: a stereo feedback delay network (eight
/// lines, damped), with a pre-delay and diffusers in front. It does not
/// move in time, so a loop's second pass sounds exactly like its first.
class Hall {
  Hall({
    this.seconds = 2.2,
    this.damp = 5200,
    this.preDelayMs = 22,
    this.size = 1.0,
    this.lowCut = 180,
  });
  final double seconds, damp, preDelayMs, size, lowCut;

  /// Returns only the echoing part of [input].
  Stereo process(Stereo input) {
    final n = input.length;
    final out = Stereo(n);
    const base = [1423, 1637, 1879, 2131, 2377, 2659, 2903, 3181];
    final len = [for (final b in base) (b * size).round() | 1];
    final lines = [for (final d in len) Float64List(d)];
    final idx = List<int>.filled(8, 0);
    final fb = [
      for (final d in len) math.pow(10.0, -3.0 * d / (seconds * srd)).toDouble()
    ];
    final dk = 1 - math.exp(-tau * damp / srd);
    final lpState = Float64List(8);
    final pre = (preDelayMs * srd / 1000).round() + 1;
    final preL = Float64List(pre), preR = Float64List(pre);
    var pi = 0;
    // Diffusers: two all-passes a side.
    const apLen = [223, 347, 281, 419];
    final ap = [for (final d in apLen) Float64List((d * size).round() | 1)];
    final api = List<int>.filled(4, 0);
    final hpL = Biquad.highPass(lowCut), hpR = Biquad.highPass(lowCut);
    final v = Float64List(8);
    double allpass(int k, double x) {
      final buf = ap[k];
      final i = api[k];
      final d = buf[i];
      final y = d - 0.6 * x;
      buf[i] = x + 0.6 * y;
      api[k] = i + 1 == buf.length ? 0 : i + 1;
      return y;
    }

    for (var t = 0; t < n; t++) {
      var xl = preL[pi], xr = preR[pi];
      preL[pi] = input.l[t];
      preR[pi] = input.r[t];
      pi = pi + 1 == pre ? 0 : pi + 1;
      xl = allpass(1, allpass(0, hpL.run(xl)));
      xr = allpass(3, allpass(2, hpR.run(xr)));
      var sum = 0.0;
      for (var k = 0; k < 8; k++) {
        final y = lines[k][idx[k]];
        final s = lpState[k] + (y - lpState[k]) * dk;
        lpState[k] = s;
        v[k] = s * fb[k];
        sum += v[k];
      }
      sum *= 0.25; // Householder: v - 2/N * sum
      var ol = 0.0, or = 0.0;
      for (var k = 0; k < 8; k++) {
        final w = v[k] - sum + (k.isEven ? xl : xr);
        lines[k][idx[k]] = w;
        idx[k] = idx[k] + 1 == len[k] ? 0 : idx[k] + 1;
        if (k.isEven) {
          ol += (k & 2) == 0 ? v[k] : -v[k];
        } else {
          or += (k & 2) == 0 ? v[k] : -v[k];
        }
      }
      out.l[t] = ol * 0.35;
      out.r[t] = or * 0.35;
    }
    return out;
  }
}

/// A tempo echo (left and right a little apart); time-invariant.
Stereo echo(Stereo input, double seconds,
    {double feedback = 0.35, double damp = 3000, double spread = 1.0}) {
  final n = input.length;
  final out = Stereo(n);
  final dl = math.max(1, (seconds * srd).round());
  final dr = math.max(1, (seconds * srd * (1 + 0.5 * spread)).round());
  final bl = Float64List(dl), br = Float64List(dr);
  var il = 0, ir = 0;
  final k = 1 - math.exp(-tau * damp / srd);
  var sl = 0.0, sR = 0.0;
  for (var t = 0; t < n; t++) {
    final yl = bl[il], yr = br[ir];
    sl += (yl - sl) * k;
    sR += (yr - sR) * k;
    final m = (input.l[t] + input.r[t]) * 0.5;
    bl[il] = m + sR * feedback;
    br[ir] = sl * feedback;
    il = il + 1 == dl ? 0 : il + 1;
    ir = ir + 1 == dr ? 0 : ir + 1;
    out.l[t] = sl;
    out.r[t] = sR;
  }
  return out;
}

/// Look-ahead limiter: nothing goes over [ceiling].
void limit(Stereo b, {double ceiling = 0.89, double releaseMs = 120}) {
  const look = 220; // 5 ms
  final n = b.length;
  final gainNeeded = Float32List(n);
  for (var i = 0; i < n; i++) {
    final a = math.max(b.l[i].abs(), b.r[i].abs());
    gainNeeded[i] = a > ceiling ? ceiling / a : 1.0;
  }
  // The lowest gain needed in the window ahead (sliding minimum).
  final minAhead = Float32List(n);
  final dq = Int32List(n);
  var head = 0, tail = 0;
  for (var i = 0; i < n + look; i++) {
    if (i < n) {
      while (tail > head && gainNeeded[dq[tail - 1]] >= gainNeeded[i]) {
        tail--;
      }
      dq[tail++] = i;
    }
    final o = i - look;
    if (o >= 0) {
      while (dq[head] < o) {
        head++;
      }
      minAhead[o] = gainNeeded[dq[head]];
    }
  }
  final rel = 1 - math.exp(-1 / (releaseMs * srd / 1000));
  final att = 1 - math.exp(-1 / (look / 3));
  var g = 1.0;
  for (var i = 0; i < n; i++) {
    final target = minAhead[i];
    g += (target - g) * (target < g ? att : rel);
    var gg = g;
    if (gainNeeded[i] < gg) gg = gainNeeded[i];
    b.l[i] *= gg;
    b.r[i] *= gg;
  }
}

/// Loudness as broadcasters measure it (K-weighted, gated), in LUFS.
double loudness(Stereo b, [int from = 0, int? to]) {
  to ??= b.length;
  final chans = [b.l, b.r];
  const block = 17640, hop = 4410; // 400 ms, 100 ms
  final n = to - from;
  if (n < block) return _plainLoud(b, from, to);
  final count = (n - block) ~/ hop + 1;
  final power = Float64List(count);
  for (final ch in chans) {
    final pre = Biquad.highShelf(1500, 4.0);
    final hp = Biquad.highPass(38, 0.5);
    final sq = Float64List(n ~/ hop + 1);
    for (var i = 0; i < n; i++) {
      final y = hp.run(pre.run(ch[from + i]));
      sq[i ~/ hop] += y * y;
    }
    for (var j = 0; j < count; j++) {
      var s = 0.0;
      for (var q = 0; q < 4; q++) {
        s += sq[j + q];
      }
      power[j] += s / block;
    }
  }
  double lk(double p) => -0.691 + 10 * math.log(p + 1e-12) / math.ln10;
  var sum = 0.0;
  var c = 0;
  for (final p in power) {
    if (lk(p) > -70) {
      sum += p;
      c++;
    }
  }
  if (c == 0) return -120;
  final rel = lk(sum / c) - 10;
  sum = 0;
  c = 0;
  for (final p in power) {
    final l = lk(p);
    if (l > -70 && l > rel) {
      sum += p;
      c++;
    }
  }
  return c == 0 ? -120 : lk(sum / c);
}

double _plainLoud(Stereo b, int from, int to) {
  var s = 0.0;
  for (var i = from; i < to; i++) {
    s += b.l[i] * b.l[i] + b.r[i] * b.r[i];
  }
  return -0.691 + 10 * math.log(s / math.max(1, to - from) + 1e-12) / math.ln10;
}

/// How loud the loud parts of a stem are (plain RMS of the blocks within
/// 20 dB of its loudest), linear.
double activeRms(Stereo b) {
  const block = 8820;
  final powers = <double>[];
  for (var o = 0; o + block <= b.length; o += block) {
    var s = 0.0;
    for (var i = o; i < o + block; i++) {
      s += b.l[i] * b.l[i] + b.r[i] * b.r[i];
    }
    powers.add(s / (2 * block));
  }
  if (powers.isEmpty) return 0;
  final mx = powers.reduce(math.max);
  if (mx <= 0) return 0;
  var sum = 0.0;
  var c = 0;
  for (final p in powers) {
    if (p > mx * 0.01) {
      sum += p;
      c++;
    }
  }
  return math.sqrt(sum / c);
}

/// Shares of the power in five bands: under 120 Hz, to 500, to 2 k, to 6 k,
/// above.
List<double> bandShares(Stereo b, [int from = 0, int? to]) {
  to ??= b.length;
  final cuts = [120.0, 500.0, 2000.0, 6000.0];
  final lps = [for (final c in cuts) Svf()..set(c, 0.707)];
  final lps2 = [for (final c in cuts) Svf()..set(c, 0.707)];
  final p = Float64List(5);
  for (var i = from; i < to; i++) {
    var x = (b.l[i] + b.r[i]) * 0.5;
    var prev = 0.0;
    final total = x;
    for (var k = 0; k < 4; k++) {
      lps[k].run(total);
      lps2[k].run(lps[k].lp);
      final low = lps2[k].lp;
      final band = low - prev;
      p[k] += band * band;
      prev = low;
    }
    x = total - prev;
    p[4] += x * x;
  }
  final s = p.reduce((a, b) => a + b) + 1e-20;
  return [for (final v in p) v / s];
}

/// Power of [b] between [lo] and [hi] Hz, block by block (0.4 s).
List<double> bandPowerBlocks(Stereo b, double lo, double hi) {
  const block = 17640;
  final h = Biquad.highPass(lo), l = Biquad.lowPass(hi);
  final out = <double>[];
  var s = 0.0;
  for (var i = 0; i < b.length; i++) {
    final y = l.run(h.run((b.l[i] + b.r[i]) * 0.5));
    s += y * y;
    if ((i + 1) % block == 0) {
      out.add(s / block);
      s = 0;
    }
  }
  return out;
}

Uint8List wavBytes(Stereo b, int from, int to) {
  final n = to - from;
  final bytes = ByteData(44 + n * 4);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      bytes.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  bytes.setUint32(4, 36 + n * 4, Endian.little);
  str(8, 'WAVEfmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 2, Endian.little);
  bytes.setUint32(24, sr, Endian.little);
  bytes.setUint32(28, sr * 4, Endian.little);
  bytes.setUint16(32, 4, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  str(36, 'data');
  bytes.setUint32(40, n * 4, Endian.little);
  final pcm = toPcm(b, from, to);
  for (var i = 0; i < pcm.length; i++) {
    bytes.setInt16(44 + i * 2, pcm[i], Endian.little);
  }
  return bytes.buffer.asUint8List();
}

/// 16-bit interleaved, with a little dither.
Int16List toPcm(Stereo b, int from, int to) {
  final n = to - from;
  final pcm = Int16List(n * 2);
  final r = Rng(99);
  for (var i = 0; i < n; i++) {
    final d1 = (r.next() - r.next()) * 0.5, d2 = (r.next() - r.next()) * 0.5;
    pcm[i * 2] = (b.l[from + i] * 32767 + d1).round().clamp(-32768, 32767);
    pcm[i * 2 + 1] = (b.r[from + i] * 32767 + d2).round().clamp(-32768, 32767);
  }
  return pcm;
}
