// A recording made ready to play: trimmed, turned round, stretched
// without changing its pitch and looped, all before a key goes down.
import 'dart:math' as math;
import 'dart:typed_data';

import 'oscillator.dart' show windowedSinc;
import 'patch.dart';
import 'wav.dart';

const _pad = 16;

class Recording {
  Recording._(this.data, this.rate, this.loopStart, this.loopEnd);

  /// One list per channel, with silence (or the loop going on) either
  /// side so reading between samples never runs out.
  final List<Float64List> data;
  final int rate;

  /// In samples of [data]; [loopEnd] is 0 when it doesn't loop.
  final int loopStart, loopEnd;

  bool get stereo => data.length > 1;
  int get start => _pad;
  int get end => data[0].length - _pad;

  /// What [prepare] reads from a sound; when none of these change the
  /// recording needn't be made again.
  static const controls = [
    'rec.start',
    'rec.end',
    'rec.reverse',
    'rec.stretch',
    'rec.loop',
    'rec.loopStart',
    'rec.loopEnd',
    'rec.loopFade',
  ];

  static Recording prepare(Audio a, Patch p) {
    final n = a.length;
    var from = (p['rec.start'] * n).round(), to = (p['rec.end'] * n).round();
    if (to < from) (from, to) = (to, from);
    if (to - from < 64) to = math.min(n, from + 64);
    if (to - from < 64) from = math.max(0, to - 64);
    var ch = [for (final c in a.channels) Float64List.sublistView(c, from, to)];
    if (p['rec.reverse'] > 0.5) {
      ch = [for (final c in ch) Float64List.fromList(c.reversed.toList())];
    }
    ch = stretch(ch, a.rate, p['rec.stretch']);
    ch = _level(ch, a.rate);
    final len = ch[0].length;
    final loop = p['rec.loop'].round();
    var ls = (p['rec.loopStart'] * len).round();
    var le = (p['rec.loopEnd'] * len).round();
    if (le < ls) (ls, le) = (le, ls);
    if (loop == 0 || le - ls < 64) {
      _edges(ch, a.rate, both: true);
      return Recording._(
        [for (final c in ch) _padded(c, null, 0)],
        a.rate,
        0,
        0,
      );
    }
    _edges(ch, a.rate, both: false);
    if (loop == 2) {
      // Out and back again, laid out in a row.
      ch = [
        for (final c in ch)
          Float64List.fromList([
            ...c.getRange(0, le),
            for (var i = le - 2; i > ls; i--) c[i],
          ]),
      ];
      le = ch[0].length;
    } else {
      // The end of the loop turns into what came before its start, so
      // going round again carries straight on.
      var f = (p['rec.loopFade'] * (le - ls)).round();
      f = math.min(f, (le - ls) ~/ 2);
      if (ls < f) ls = f;
      f = math.min(f, le - ls);
      ch = [
        for (final c in ch)
          () {
            final o = Float64List.fromList(c.sublist(0, le));
            for (var i = 0; i < f; i++) {
              final u = (i + 1) / f * math.pi / 2;
              o[le - f + i] =
                  c[le - f + i] * math.cos(u) + c[ls - f + i] * math.sin(u);
            }
            return o;
          }(),
      ];
    }
    return Recording._(
      [for (final c in ch) _padded(c, ls, le)],
      a.rate,
      ls + _pad,
      le + _pad,
    );
  }

  static Float64List _padded(Float64List c, int? ls, int le) {
    final o = Float64List(c.length + 2 * _pad);
    o.setRange(_pad, _pad + c.length, c);
    if (ls != null) {
      for (var i = 0; i < _pad; i++) {
        o[_pad + c.length + i] = c[ls + i];
      }
    }
    return o;
  }

  /// Recordings come at any level: the loudest moment is brought to full.
  static List<Float64List> _level(List<Float64List> ch, int rate) {
    var top = 0.0, sum = 0.0;
    for (final c in ch) {
      for (final v in c) {
        top = math.max(top, v.abs());
        sum += v;
      }
    }
    if (top < 1e-6) return ch;
    final mean = sum / (ch.length * ch[0].length);
    return [
      for (final c in ch)
        Float64List.fromList([for (final v in c) (v - mean) / top]),
    ];
  }

  /// A few milliseconds up at a cut start and down at a cut end.
  static void _edges(List<Float64List> ch, int rate, {required bool both}) {
    for (final c in ch) {
      final up = math.min(rate ~/ 700, c.length ~/ 4);
      final down = math.min(rate ~/ 150, c.length ~/ 4);
      for (var i = 0; i < up; i++) {
        c[i] *= i / up;
      }
      for (var i = 0; both && i < down; i++) {
        c[c.length - 1 - i] *= i / down;
      }
    }
  }
}

/// Longer or shorter without changing the pitch: short overlapping
/// pieces are laid down further apart or closer, each moved to where it
/// fits the last one best.
List<Float64List> stretch(List<Float64List> ch, int rate, double by) {
  if ((by - 1).abs() < 1e-3) {
    return [for (final c in ch) Float64List.fromList(c)];
  }
  final n = ch[0].length;
  final hop = math.max(16, math.min(rate * 24 ~/ 1000, n ~/ 6));
  final win = hop * 2, look = hop ~/ 2;
  final len = (n * by).round();
  final mono = Float64List(n + win * 2 + look * 2);
  for (var i = 0; i < n; i++) {
    for (final c in ch) {
      mono[i] += c[i];
    }
  }
  final fade = Float64List(win);
  for (var i = 0; i < win; i++) {
    fade[i] = 0.5 - 0.5 * math.cos(2 * math.pi * (i + 0.5) / win);
  }
  final out = [for (final _ in ch) Float64List(len + win)];
  final weight = Float64List(len + win);
  var last = 0;
  for (var o = 0; o < len; o += hop) {
    final want = (o / by).round();
    var best = math.min(want, n - 1);
    if (o > 0) {
      // Follow on from where the last piece would have gone.
      final follow = last + hop;
      var top = double.negativeInfinity;
      double score(int s, int skip) {
        var dot = 0.0, e = 1e-9;
        for (var i = 0; i < hop; i += skip) {
          final a = mono[math.min(follow + i, mono.length - 1)];
          final b = mono[math.min(s + i, mono.length - 1)];
          dot += a * b;
          e += b * b;
        }
        return dot / math.sqrt(e);
      }

      for (var s = want - look; s <= want + look; s += 4) {
        if (s < 0 || s >= n) continue;
        final v = score(s, 4);
        if (v > top) {
          top = v;
          best = s;
        }
      }
      final near = best;
      top = double.negativeInfinity;
      for (var s = near - 4; s <= near + 4; s++) {
        if (s < 0 || s >= n) continue;
        final v = score(s, 1);
        if (v > top) {
          top = v;
          best = s;
        }
      }
    }
    for (var i = 0; i < win; i++) {
      final s = best + i;
      if (s >= n) break;
      final f = o == 0 && i < hop ? 1.0 : fade[i];
      for (var c = 0; c < ch.length; c++) {
        out[c][o + i] += ch[c][s] * f;
      }
      weight[o + i] += f;
    }
    last = best;
  }
  return [
    for (final c in out)
      Float64List.fromList([
        for (var i = 0; i < len; i++) c[i] / math.max(weight[i], 0.25),
      ]),
  ];
}

const _taps = 16, _steps = 256;
final Float64List _between = () {
  final t = Float64List((_steps + 1) * _taps);
  for (var s = 0; s <= _steps; s++) {
    var sum = 0.0;
    for (var k = 0; k < _taps; k++) {
      final v = windowedSinc(
        k - (_taps / 2 - 1) - s / _steps,
        _taps / 2,
        cut: 0.96,
        beta: 7,
      );
      t[s * _taps + k] = v;
      sum += v;
    }
    for (var k = 0; k < _taps; k++) {
      t[s * _taps + k] /= sum;
    }
  }
  return t;
}();

/// Plays a [Recording] at any speed.
class Player {
  double _at = 0;
  bool _on = false;
  Recording? _of;

  bool get playing => _on;

  void start(Recording r, double late) {
    _of = r;
    _at = r.start - late * r.rate;
    _on = true;
  }

  void stop() => _on = false;

  /// Adds [n] samples to [l] and [rt] ([rt] may be the same list for
  /// one channel). [s0] to [s1] is the speed in its samples a sample.
  void add(
    Float64List l,
    Float64List rt,
    int n,
    double s0,
    double s1,
    double gl,
    double gr,
  ) {
    final r = _of;
    if (r == null || !_on) return;
    final a = r.data[0], b = r.data.length > 1 ? r.data[1] : r.data[0];
    final two = !identical(l, rt), wide = r.stereo;
    var speed = s0;
    final ds = (s1 - s0) / n;
    final loop = r.loopEnd - r.loopStart, end = r.end - 1;
    for (var i = 0; i < n; i++) {
      if (_at >= r.start) {
        final whole = _at.toInt();
        final u = (_at - whole) * _steps;
        final q = u.toInt(), v = u - q;
        final o = q * _taps, base = whole - (_taps ~/ 2 - 1);
        var x = 0.0, y = 0.0;
        for (var k = 0; k < _taps; k++) {
          final c0 = _between[o + k];
          final c = c0 + (_between[o + k + _taps] - c0) * v;
          x += a[base + k] * c;
          if (wide) y += b[base + k] * c;
        }
        if (!wide) y = x;
        if (two) {
          l[i] += x * gl;
          rt[i] += y * gr;
        } else {
          l[i] += (x + y) * 0.5 * gl;
        }
      }
      _at += speed;
      speed += ds;
      if (loop > 0 && r.loopEnd > 0) {
        while (_at >= r.loopEnd) {
          _at -= loop;
        }
      } else if (_at >= end) {
        _on = false;
        return;
      }
    }
  }
}
