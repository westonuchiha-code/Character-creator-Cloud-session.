// What a sound measures, for whoever can't listen to it.
import 'dart:math' as math;
import 'dart:typed_data';

import 'wav.dart';

class Report {
  Report._(
    this.seconds,
    this.loudness,
    this.peak,
    this.clipped,
    this.pitch,
    this.brightness,
    this.lows,
    this.width,
    this.click,
  );

  final double seconds;

  /// Loudness of its loud parts and its highest peak, in dB (0 is full).
  final double loudness, peak;

  /// Samples at full scale.
  final int clipped;

  /// The note it holds longest in Hz, or null when it has none.
  final double? pitch;

  /// The middle of its spectrum in Hz; the share of it under 200 Hz.
  final double brightness, lows;

  /// How different left and right are: 0 the same, 1 nothing alike.
  final double width;

  /// The biggest jump at its very start or end.
  final double click;

  Map<String, Object?> toJson() => {
    'seconds': _r(seconds, 2),
    'loudness_db': _r(loudness, 1),
    'peak_db': _r(peak, 1),
    'clipped_samples': clipped,
    'pitch_hz': pitch == null ? null : _r(pitch!, 1),
    'brightness_hz': brightness.round(),
    'share_under_200hz': _r(lows, 2),
    'stereo_width': _r(width, 2),
    'edge_jump': _r(click, 4),
  };

  static double _r(double v, int d) => double.parse(v.toStringAsFixed(d));

  static Report of(Audio a) {
    final l = a.channels[0], r = a.channels.last, n = a.length;
    var top = 0.0, clipped = 0, both = 0.0, diff = 0.0;
    final mono = Float64List(n);
    for (var i = 0; i < n; i++) {
      final m = math.max(l[i].abs(), r[i].abs());
      if (m > top) top = m;
      if (m >= 0.9999) clipped++;
      mono[i] = (l[i] + r[i]) / 2;
      both += l[i] * l[i] + r[i] * r[i];
      diff += (l[i] - r[i]) * (l[i] - r[i]);
    }
    // Loudness: 0.4 s pieces, those more than 10 dB under the rest left out.
    final piece = math.max(1, math.min(n, (a.rate * 0.4).round()));
    final parts = <double>[];
    for (var s = 0; s + piece <= n; s += math.max(1, piece ~/ 4)) {
      var e = 0.0;
      for (var i = s; i < s + piece; i++) {
        e += l[i] * l[i] + r[i] * r[i];
      }
      parts.add(e / (2 * piece));
    }
    final mean = parts.reduce((a, b) => a + b) / parts.length;
    final loud = parts.where((p) => p >= mean * 0.1).toList();
    final power = loud.reduce((a, b) => a + b) / loud.length;
    double dbOf(double p) => 10 * math.log(math.max(p, 1e-12)) / math.ln10;

    const size = 4096;
    var weighted = 0.0, total = 0.0, low = 0.0;
    for (var s = 0; s < n; s += size) {
      final m = spectrum(mono, s, size);
      for (var k = 1; k < m.length; k++) {
        final f = k * a.rate / size;
        weighted += m[k] * f;
        total += m[k];
        if (f < 200) low += m[k];
      }
    }
    return Report._(
      a.seconds,
      dbOf(power),
      dbOf(top * top),
      clipped,
      _pitch(mono, a.rate),
      total == 0 ? 0 : weighted / total,
      total == 0 ? 0 : low / total,
      both == 0 ? 0 : math.min(1, diff / both),
      [
        l.first.abs(),
        l.last.abs(),
        r.first.abs(),
        r.last.abs(),
      ].reduce(math.max),
    );
  }

  static double? _pitch(Float64List x, int rate) {
    final found = <double>[];
    const win = 2048;
    final hop = math.max(1024, x.length ~/ 40);
    for (var s = 0; s + win * 2 < x.length; s += hop) {
      var e = 0.0;
      for (var i = 0; i < win; i++) {
        e += x[s + i] * x[s + i];
      }
      if (e / win < 1e-6) continue;
      final top = math.min(win, rate ~/ 28);
      final d = Float64List(top);
      var run = 0.0;
      int? lag;
      for (var t = 1; t < top; t++) {
        var v = 0.0;
        for (var i = 0; i < win; i += 2) {
          final q = x[s + i] - x[s + i + t];
          v += q * q;
        }
        run += v;
        d[t] = run == 0 ? 1 : v * t / run;
        if (lag == null &&
            t > rate ~/ 3000 &&
            d[t - 1] < 0.15 &&
            d[t] > d[t - 1]) {
          lag = t - 1;
          break;
        }
      }
      if (lag == null || lag < 2) continue;
      final a = d[lag - 1], b = d[lag], c = d[lag + 1];
      final m = a - 2 * b + c;
      found.add(rate / (lag + (m == 0 ? 0 : 0.5 * (a - c) / m)));
    }
    if (found.length < 3) return null;
    found.sort();
    final mid = found[found.length ~/ 2];
    final near = found.where((f) => (f / mid - 1).abs() < 0.03).length;
    return near * 3 >= found.length ? mid : null;
  }
}

/// The pitch in Hz that most of [x] agrees on, or null.
double? pitchOf(Float64List x, int rate) => Report._pitch(x, rate);

/// Power at each frequency of [size] samples from [from].
Float64List spectrum(List<double> x, int from, int size) {
  final re = Float64List(size), im = Float64List(size);
  for (var i = 0; i < size && from + i < x.length; i++) {
    re[i] = x[from + i] * (0.5 - 0.5 * math.cos(2 * math.pi * i / size));
  }
  for (var i = 1, j = 0; i < size; i++) {
    var bit = size >> 1;
    for (; j & bit != 0; bit >>= 1) {
      j ^= bit;
    }
    j ^= bit;
    if (i < j) {
      final t = re[i];
      re[i] = re[j];
      re[j] = t;
    }
  }
  for (var len = 2; len <= size; len <<= 1) {
    final a = -2 * math.pi / len;
    for (var k = 0; k < len ~/ 2; k++) {
      final c = math.cos(a * k), s = math.sin(a * k);
      for (var i = k; i < size; i += len) {
        final j = i + len ~/ 2;
        final tr = re[j] * c - im[j] * s, ti = re[j] * s + im[j] * c;
        re[j] = re[i] - tr;
        im[j] = im[i] - ti;
        re[i] += tr;
        im[i] += ti;
      }
    }
  }
  return Float64List.fromList([
    for (var i = 0; i < size ~/ 2; i++) re[i] * re[i] + im[i] * im[i],
  ]);
}
