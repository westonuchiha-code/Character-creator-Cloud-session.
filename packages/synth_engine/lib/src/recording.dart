// A recording made ready to play: trimmed, turned round, stretched
// without changing its pitch and looped, all before a key goes down.
import 'dart:math' as math;
import 'dart:typed_data';

import 'instrument.dart';
import 'oscillator.dart' show windowedSinc;
import 'patch.dart';
import 'wav.dart';

const _pad = 192;

class Recording {
  Recording._(this.data, this.rate, this.loopStart, this.loopEnd, {this.zone})
    : notes = const [] {
    levels.add(data);
    for (var i = 1; i < 4; i++) {
      levels.add([for (final c in levels.last) _halved(c)]);
    }
  }

  Recording._instrument(this.notes)
    : data = notes.first.data,
      rate = notes.first.rate,
      loopStart = 0,
      loopEnd = 0,
      zone = null;

  /// An instrument's recorded notes; empty for an ordinary recording.
  final List<Recording> notes;

  /// Which keys play it, when it is one of an instrument's notes.
  final Zone? zone;
  int _turn = 0;

  /// What to play for this key pressed this hard: the recording itself,
  /// or one of an instrument's notes, each in turn when there are several
  /// alike. Null for a key the instrument hasn't got.
  Recording? pick(int key, double velocity) {
    if (notes.isEmpty) return this;
    var many = 0;
    for (final n in notes) {
      if (n.zone!.answers(key, velocity)) many++;
    }
    if (many == 0) return null;
    var at = _turn++ % many;
    for (final n in notes) {
      if (n.zone!.answers(key, velocity) && at-- == 0) return n;
    }
    return null;
  }

  /// One list per channel, with silence (or the loop going on) either
  /// side so reading between samples never runs out.
  final List<List<double>> data;
  final int rate;

  /// [data], then the same with its top octave taken off and every
  /// other sample dropped, three times over. Played more than an octave
  /// up, a recording is read from the one that has nothing left to fold
  /// back down.
  final List<List<List<double>>> levels = [];

  static final Float64List _half = () {
    const n = 47;
    final h = Float64List(n);
    var sum = 0.0;
    for (var i = 0; i < n; i++) {
      h[i] = windowedSinc(i - 23.0, 24, cut: 0.5, beta: 8);
      sum += h[i];
    }
    for (var i = 0; i < n; i++) {
      h[i] /= sum;
    }
    return h;
  }();

  /// The same for an instrument, which is long: every other tap of this
  /// filter is nothing and the two sides are alike, so most of the work can
  /// be left out.
  static Float32List _halved32(Float32List c) {
    final h = _half, o = Float32List(c.length ~/ 2 + 1), n = c.length;
    final side = Float64List.fromList([
      for (var k = 1; k <= 23; k += 2) h[23 + k],
    ]);
    final middle = h[23];
    for (var j = 0; j < o.length; j++) {
      final at = 2 * j;
      var v = at < n ? middle * c[at] : 0.0;
      if (at >= 23 && at + 23 < n) {
        for (var k = 0; k < 12; k++) {
          v += side[k] * (c[at - 2 * k - 1] + c[at + 2 * k + 1]);
        }
      } else {
        for (var k = 0; k < 12; k++) {
          final a = at - 2 * k - 1, b = at + 2 * k + 1;
          v += side[k] * ((a >= 0 && a < n ? c[a] : 0) + (b < n ? c[b] : 0));
        }
      }
      o[j] = v;
    }
    return o;
  }

  static List<double> _halved(List<double> c) {
    if (c is Float32List) return _halved32(c);
    final h = _half, o = Float64List(c.length ~/ 2 + 1);
    for (var j = 0; j < o.length; j++) {
      var v = 0.0;
      final from = 2 * j - 23;
      final a = from < 0 ? -from : 0;
      final b = math.min(h.length, c.length - from);
      for (var k = a; k < b; k++) {
        v += h[k] * c[from + k];
      }
      o[j] = v;
    }
    return o;
  }

  /// In samples of [data]; [loopEnd] is 0 when it doesn't loop.
  final int loopStart, loopEnd;

  bool get stereo => data.length > 1 || notes.any((n) => n.data.length > 1);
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
    final map = a.map;
    if (map == null) return _one(a, p, null);
    return Recording._instrument([
      for (final z in map.zones)
        _one(
          Audio([for (final c in a.channels) _part(c, z)], z.rate ?? a.rate),
          p,
          z,
        ),
    ]);
  }

  static Float64List _part(List<double> c, Zone z) {
    final o = Float64List(z.to - z.from);
    for (var i = 0; i < o.length; i++) {
      o[i] = c[z.from + i] * z.gain;
    }
    return o;
  }

  static Recording _one(Audio a, Patch p, Zone? zone) {
    final n = a.length;
    var from = (p['rec.start'] * n).round(), to = (p['rec.end'] * n).round();
    if (to < from) (from, to) = (to, from);
    if (to - from < 64) to = math.min(n, from + 64);
    if (to - from < 64) from = math.max(0, to - 64);
    var ch = [
      for (final c in a.channels)
        c is Float64List
            ? Float64List.sublistView(c, from, to)
            : Float64List.fromList(c.sublist(from, to)),
    ];
    if (p['rec.reverse'] > 0.5) {
      ch = [for (final c in ch) Float64List.fromList(c.reversed.toList())];
    }
    ch = stretch(ch, a.rate, p['rec.stretch']);
    // An instrument's notes are level with each other already.
    if (zone == null) ch = _level(ch, a.rate);
    List<double> done(Float64List c, int? ls, int le) {
      final o = _padded(c, ls, le);
      return zone == null ? o : Float32List.fromList(o);
    }

    final len = ch[0].length;
    final loop = p['rec.loop'].round();
    var ls = (p['rec.loopStart'] * len).round();
    var le = (p['rec.loopEnd'] * len).round();
    if (le < ls) (ls, le) = (le, ls);
    // A loop the maker put in a note is used as it is, unless the note was
    // cut or turned round, or another loop is asked for.
    if (zone?.loop case (final x, final y)
        when loop == 0 &&
            to - from == n &&
            len == n &&
            p['rec.reverse'] < 0.5) {
      _edges(ch, a.rate, both: false);
      return Recording._(
        [for (final c in ch) done(c.sublist(0, y), x, y)],
        a.rate,
        x + _pad,
        y + _pad,
        zone: zone,
      );
    }
    if (loop == 0 || le - ls < 64) {
      _edges(ch, a.rate, both: true);
      return Recording._(
        [for (final c in ch) done(c, null, 0)],
        a.rate,
        0,
        0,
        zone: zone,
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
      [for (final c in ch) done(c, ls, le)],
      a.rate,
      ls + _pad,
      le + _pad,
      zone: zone,
    );
  }

  static Float64List _padded(Float64List c, int? ls, int le) {
    final o = Float64List(c.length + 2 * _pad);
    o.setRange(_pad, _pad + c.length, c);
    if (ls != null) {
      for (var i = 0; i < _pad; i++) {
        o[_pad + c.length + i] = c[ls + i % (le - ls)];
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

/// Where sudden sounds begin (a knock, a slam, a bark), the loudest
/// first: a 5 ms piece at least four times the power of anything in the
/// 60 ms before it.
List<int> _attacks(Float64List mono, int n, int rate) {
  final piece = math.max(8, rate ~/ 200);
  final e = Float64List(n ~/ piece);
  var top = 0.0;
  for (var j = 0; j < e.length; j++) {
    var sum = 0.0;
    for (var i = j * piece; i < (j + 1) * piece; i++) {
      sum += mono[i] * mono[i];
    }
    e[j] = sum;
    top = math.max(top, sum);
  }
  final found = <int>[];
  for (var j = 0; j < e.length; j++) {
    var before = top * 1e-4;
    for (var k = math.max(0, j - 12); k < j; k++) {
      before = math.max(before, e[k]);
    }
    if (e[j] > 4 * before && e[j] > 0.01 * top) found.add(j);
  }
  found.sort((a, b) => e[b].compareTo(e[a]));
  return [
    for (final j in found)
      () {
        // The very sample it rises at.
        var before = top * 1e-4;
        for (var k = math.max(0, j - 12); k < j; k++) {
          before = math.max(before, e[k]);
        }
        final over = 8 * before / piece;
        for (var i = j * piece; i < (j + 1) * piece; i++) {
          if (mono[i] * mono[i] > over) return i;
        }
        return j * piece;
      }(),
  ];
}

/// Longer or shorter without changing the pitch: short overlapping
/// pieces are laid down further apart or closer, each moved to where it
/// fits the last one best. Sudden sounds are not stretched at all (they
/// would come out twice, or blurred); the time is made up between them.
List<Float64List> stretch(List<Float64List> ch, int rate, double by) {
  if ((by - 1).abs() < 1e-3) {
    return [for (final c in ch) Float64List.fromList(c)];
  }
  final n = ch[0].length;
  final hop = math.max(16, math.min(rate * 24 ~/ 1000, n ~/ 6));
  // Far enough to find the next turn of the lowest growl or engine.
  final win = hop * 2, look = hop * 5 ~/ 6;
  final len = (n * by).round();
  final mono = Float64List(n + win * 2 + look * 2);
  for (var i = 0; i < n; i++) {
    for (final c in ch) {
      mono[i] += c[i];
    }
  }

  // The stretches of the recording kept as they are: from, to, the
  // sudden sound each is for and the first sudden sound in it.
  final keep = <(int, int, int, int)>[];
  var kept = 0;
  final most = math.min(0.4 * n, 0.5 * len);
  final near = math.max(1, rate ~/ 500);
  for (final t in _attacks(mono, n, rate)) {
    var a = math.max(0, t - win - near);
    var b = math.min(n, t + rate ~/ 200 + hop + near);
    var of = t, first = t;
    final apart = [
      for (final z in keep)
        if (z.$2 < a || z.$1 > b) z,
    ];
    for (final z in keep) {
      if (z.$2 < a || z.$1 > b) continue;
      a = math.min(a, z.$1);
      b = math.max(b, z.$2);
      of = z.$3;
      first = math.min(first, z.$4);
    }
    final sum = apart.fold(b - a, (s, z) => s + z.$2 - z.$1);
    if (sum > most) continue;
    keep
      ..clear()
      ..addAll(apart)
      ..add((a, b, of, first));
    kept = sum;
  }
  keep.sort((x, y) => x.$1.compareTo(y.$1));
  // Where in the recording each moment of the result comes from: the
  // corners of a bent line. Each sudden sound lands where an even
  // stretch would have put it, if what lies between can take that;
  // otherwise all that lies between is stretched alike.
  var from = <double>[0], to = <double>[0];
  var even = true;
  for (final z in keep) {
    final at = z.$3 * by - (z.$3 - z.$1);
    final slope = (at - to.last) / math.max(1, z.$1 - from.last);
    if (at < to.last || slope > 3 * math.max(by, 1)) even = false;
    to.add(at);
    from.add(z.$1.toDouble());
    to.add(at + z.$2 - z.$1);
    from.add(z.$2.toDouble());
  }
  if (to.last > len ||
      (len - to.last) / math.max(1, n - from.last) > 3 * math.max(by, 1)) {
    even = false;
  }
  if (!even) {
    final rest = n - kept == 0 ? 1.0 : (len - kept) / (n - kept);
    from = [0];
    to = [0];
    for (final z in keep) {
      to.add(to.last + (z.$1 - from.last) * rest);
      from.add(z.$1.toDouble());
      to.add(to.last + z.$2 - z.$1);
      from.add(z.$2.toDouble());
    }
  }
  to.add(len.toDouble());
  from.add(n.toDouble());

  final fade = Float64List(win);
  for (var i = 0; i < win; i++) {
    fade[i] = 0.5 - 0.5 * math.cos(2 * math.pi * (i + 0.5) / win);
  }
  final out = [for (final _ in ch) Float64List(len + win)];
  final weight = Float64List(len + win);
  var last = 0, part = 0, done = -1;
  // The kept stretch being carried straight through, if any.
  (int, int, int, int)? run;
  final piece = math.min(hop, n);
  for (var o = 0; o < len; o += hop) {
    while (part < to.length - 2 && to[part + 1] <= o) {
      part++;
    }
    final span = to[part + 1] - to[part];
    final want =
        (from[part] +
                (span <= 0
                    ? 0
                    : (o - to[part]) / span * (from[part + 1] - from[part])))
            .round();
    var best = math.min(want, n - 1);
    final follow = last + hop;
    var middle = want, reach = look;
    if (run != null && (follow >= run.$2 || follow >= n)) run = null;
    if (run == null && part.isOdd && part != done) {
      // Coming up to a sudden sound: start a piece early enough that the
      // sound falls where two pieces that carry on from each other
      // meet, and look only a little way for where to start it.
      run = keep[part ~/ 2];
      done = part;
      middle = math.max(0, math.min(want, run.$4 - hop - near));
      reach = near;
    } else if (run != null) {
      // Inside one: carry straight on.
      best = follow;
    }
    if (o > 0 && best != follow) {
      // Follow on from where the last piece would have gone.
      var top = double.negativeInfinity;
      double score(int s, int skip) {
        var dot = 0.0, e = 1e-9;
        for (var i = 0; i < piece; i += skip) {
          final a = mono[math.min(follow + i, mono.length - 1)];
          final b = mono[math.min(s + i, mono.length - 1)];
          dot += a * b;
          e += b * b;
        }
        return dot / math.sqrt(e);
      }

      best = math.min(middle, n - 1);
      for (var s = middle - reach; s <= middle + reach; s += 4) {
        if (s < 0 || s >= n) continue;
        final v = score(s, 4);
        if (v > top) {
          top = v;
          best = s;
        }
      }
      final close = best;
      top = double.negativeInfinity;
      for (var s = close - 4; s <= close + 4; s++) {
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

final _no64 = Float64List(0);
final _no32 = Float32List(0);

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
    double gl0,
    double gr0,
    double gl1,
    double gr1,
  ) {
    final r = _of;
    if (r == null || !_on) return;
    // More than an octave up, read what has already had its top taken
    // off, so nothing folds back down.
    final top = math.max(s0, s1);
    final lv = top <= 1.001
        ? 0
        : top <= 2.002
        ? 1
        : top <= 4.004
        ? 2
        : 3;
    final data = r.levels[lv];
    final a = data[0], b = data.length > 1 ? data[1] : data[0];
    // Known to be the one kind or the other, each is read much faster.
    final a64 = a is Float64List ? a : _no64;
    final b64 = b is Float64List ? b : _no64;
    final a32 = a is Float32List ? a : _no32;
    final b32 = b is Float32List ? b : _no32;
    final half = a is Float32List;
    final scale = 1 / (1 << lv);
    final two = !identical(l, rt), wide = data.length > 1;
    var speed = s0;
    final ds = (s1 - s0) / n;
    var gl = gl0, gr = gr0;
    final dl = (gl1 - gl0) / n, dr = (gr1 - gr0) / n;
    final loop = r.loopEnd - r.loopStart, end = r.end - 1;
    for (var i = 0; i < n; i++) {
      if (_at >= r.start) {
        final at = _at * scale;
        final whole = at.toInt();
        final u = (at - whole) * _steps;
        final q = u.toInt(), v = u - q;
        final o = q * _taps, base = whole - (_taps ~/ 2 - 1);
        var x = 0.0, y = 0.0;
        for (var k = 0; k < _taps; k++) {
          final c0 = _between[o + k];
          final c = c0 + (_between[o + k + _taps] - c0) * v;
          if (half) {
            x += a32[base + k] * c;
            if (wide) y += b32[base + k] * c;
          } else {
            x += a64[base + k] * c;
            if (wide) y += b64[base + k] * c;
          }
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
      gl += dl;
      gr += dr;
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
