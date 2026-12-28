// The morphing waves: sets of single turns that melt into each other,
// all worked out here from formulas. Each is kept at several brightnesses
// so that no note has anything in it that would fold back.
import 'dart:math' as math;
import 'dart:typed_data';

import 'motion.dart';
import 'params.dart';

final _turnCos = Float64List.fromList([
  for (var i = 0; i < 2048; i++) math.cos(math.pi * i / 2048),
]);
final _turnSin = Float64List.fromList([
  for (var i = 0; i < 2048; i++) math.sin(math.pi * i / 2048),
]);

/// In place, from time to harmonics or back ([back], not scaled).
void _fft(Float64List re, Float64List im, {bool back = false}) {
  final n = re.length;
  for (var i = 1, j = 0; i < n; i++) {
    var bit = n >> 1;
    for (; j & bit != 0; bit >>= 1) {
      j ^= bit;
    }
    j ^= bit;
    if (i < j) {
      final a = re[i], b = im[i];
      re[i] = re[j];
      im[i] = im[j];
      re[j] = a;
      im[j] = b;
    }
  }
  for (var len = 2; len <= n; len <<= 1) {
    final half = len >> 1, apart = 4096 ~/ len;
    for (var k = 0; k < half; k++) {
      final c = _turnCos[k * apart];
      final s = back ? _turnSin[k * apart] : -_turnSin[k * apart];
      for (var i = k; i < n; i += len) {
        final j = i + half;
        final x = re[j] * c - im[j] * s, y = re[j] * s + im[j] * c;
        re[j] = re[i] - x;
        im[j] = im[i] - y;
        re[i] += x;
        im[i] += y;
      }
    }
  }
}

/// How much of harmonic h there is, as sines ([sin]) and cosines ([cos]).
class _Harmonics {
  final sin = Float64List(MorphWaves.most + 1);
  final cos = Float64List(MorphWaves.most + 1);

  /// From one turn drawn by [f], which is given 0 to 1.
  void draw(double Function(double p) f) {
    const n = 4096;
    final re = Float64List(n), im = Float64List(n);
    for (var i = 0; i < n; i++) {
      // Four looks at each place, so that steps in it are soft.
      for (var k = 0; k < 4; k++) {
        re[i] += f((i + k / 4) / n) / 4;
      }
    }
    _fft(re, im);
    for (var h = 1; h <= MorphWaves.most; h++) {
      sin[h] = -2 * im[h] / n;
      cos[h] = 2 * re[h] / n;
    }
  }

  /// Every frame of a set is as loud as the next, and none too peaky.
  void even() {
    var sum = 0.0;
    for (var h = 1; h <= MorphWaves.most; h++) {
      sum += sin[h] * sin[h] + cos[h] * cos[h];
    }
    var by = 0.5 / math.sqrt(sum / 2 + 1e-12);
    final x = turn(1024, MorphWaves.most ~/ 2);
    var peak = 0.0;
    for (final v in x) {
      peak = math.max(peak, v.abs());
    }
    by = math.min(by, 1.1 / (peak + 1e-12));
    for (var h = 0; h <= MorphWaves.most; h++) {
      sin[h] *= by;
      cos[h] *= by;
    }
  }

  /// One turn in [size] points with harmonics up to [top].
  Float64List turn(int size, int top) {
    final re = Float64List(size), im = Float64List(size);
    for (var h = 1; h <= math.min(top, size ~/ 2 - 1); h++) {
      re[h] = cos[h];
      im[h] = -sin[h];
    }
    _fft(re, im, back: true);
    return re;
  }
}

/// Voices' hills, in Hz at the C below middle C: where and how loud.
const _vowels = [
  [(730, 1.0), (1090, 0.6), (2440, 0.25)], // ah
  [(530, 1.0), (1840, 0.45), (2480, 0.3)], // eh
  [(280, 1.0), (2250, 0.35), (2990, 0.3)], // ee
  [(500, 1.0), (840, 0.55), (2540, 0.1)], // oh
  [(310, 1.0), (870, 0.3), (2240, 0.06)], // oo
];

double _hill(double hz, double at, double wide) {
  final d = (hz - at) / wide;
  return math.exp(-d * d / 2);
}

double _voice(double t, double hz) {
  final at = t * (_vowels.length - 1);
  final i = math.min(at.floor(), _vowels.length - 2);
  final f = at - i;
  var v = 0.0;
  for (var k = 0; k < 3; k++) {
    final (ha, la) = _vowels[i][k];
    final (hb, lb) = _vowels[i + 1][k];
    v +=
        (la + (lb - la) * f) *
        _hill(hz, ha + (hb - ha) * f, 70 + 45.0 * k + hz * 0.02);
  }
  return v;
}

/// The harmonics of set [set] at [t], 0 to 1 through it.
_Harmonics _frame(int set, double t) {
  final x = _Harmonics();
  const top = MorphWaves.most;
  final dice = Dice(set * 97 + 5);
  switch (morphWaves[set]) {
    case 'classic':
      // Sine, triangle, saw, square, thin pulse.
      final a = t * 4;
      for (var h = 1; h <= top; h++) {
        final sine = h == 1 ? 1.0 : 0.0;
        final tri = h.isEven ? 0.0 : (h % 4 == 1 ? 1 : -1) * 0.81 / (h * h);
        final saw = 0.6 / h;
        if (a <= 1) {
          x.sin[h] = sine + (tri - sine) * a;
        } else if (a <= 2) {
          x.sin[h] = tri + (saw - tri) * (a - 1);
        } else {
          // A saw less another a part of a turn later is a pulse.
          final k = math.min(a - 2, 1);
          final w = a <= 3 ? 0.5 : 0.5 - 0.44 * (a - 3);
          x.sin[h] = saw * (1 - k * math.cos(2 * math.pi * h * w));
          x.cos[h] = saw * k * math.sin(2 * math.pi * h * w);
        }
      }
    case 'fold':
      // A sine pushed until it folds over itself.
      x.draw(
        (p) => math.sin(
          (0.6 + 8.5 * t) * math.sin(2 * math.pi * p) + 1.1 * t * (1 - t),
        ),
      );
    case 'sync':
      // A saw made to start again before it is done.
      final r = math.pow(9, t).toDouble();
      x.draw((p) {
        final q = p * r;
        // Eased to nothing at its end, so it is edgy, not harsh.
        return (2 * (q - q.floor()) - 1) * (p < 0.7 ? 1 : (1 - p) / 0.3);
      });
    case 'vowels':
      for (var h = 1; h <= top; h++) {
        final hz = h * 130.8;
        x.sin[h] = (_voice(t, hz) + 0.004) / math.pow(h, 0.35);
      }
    case 'choir':
      // The same mouths, softer, every harmonic at its own place in the
      // turn, which is what makes many voices of one.
      for (var h = 1; h <= top; h++) {
        final hz = h * 130.8, turn = 2 * math.pi * dice.unit();
        final a =
            (_voice(1 - t, hz) + 0.35 * _hill(hz, 3100, 500) + 0.02) /
            math.pow(h, 0.7);
        x.sin[h] = a * math.cos(turn);
        x.cos[h] = a * math.sin(turn);
      }
    case 'growl':
      // A buzz with hollows and a throat that both move.
      for (var h = 1; h <= top; h++) {
        final comb = math.sin(math.pi * h * (0.045 + 0.2 * t)).abs();
        final throat =
            0.15 +
            1.6 * _hill(h * 1.0, 3 + 20 * t, 2 + 3 * t) +
            0.9 * _hill(h * 1.0, 9 + 34 * t * t, 3 + 5 * t);
        final a = comb * throat / math.pow(h, 0.55);
        x.sin[h] = h % 3 == 0 ? -a : a;
      }
    case 'organ':
      // One pipe after another drawn out.
      const pipes = [1, 2, 3, 4, 6, 8, 10, 12, 16, 20, 24];
      for (final (i, h) in pipes.indexed) {
        final a = (t * (pipes.length - 1) + 1 - i).clamp(0.0, 1.0);
        final turn = 2 * math.pi * dice.unit();
        x.sin[h] = a * math.cos(turn) / math.pow(i + 1, 0.4);
        x.cos[h] = a * math.sin(turn) / math.pow(i + 1, 0.4);
      }
    case 'glass':
      // A few far apart partials, the higher ones coming forward.
      const parts = [1, 3, 7, 12, 18, 26, 35, 47];
      for (final (i, h) in parts.indexed) {
        final a = i == 0 ? 0.7 : 0.9 * _hill(i * 1.0, 1 + 6 * t, 0.9);
        final turn = 2 * math.pi * dice.unit();
        x.sin[h] = a * math.cos(turn);
        x.cos[h] = a * math.sin(turn);
      }
    case 'metal':
      x.draw(
        (p) => math.sin(
          2 * math.pi * p +
              5 * t * math.sin(2 * math.pi * 3 * p) +
              2.6 * t * t * math.sin(2 * math.pi * 7 * p + 1),
        ),
      );
    default:
      // digital: five spectra thrown with dice, one into the next.
      final sets = [for (var i = 0; i < 5; i++) Float64List(top + 1)];
      final turns = Float64List(top + 1);
      for (var h = 1; h <= top; h++) {
        turns[h] = 2 * math.pi * dice.unit();
        for (final s in sets) {
          final on = dice.unit() < 0.42 || h == 1;
          s[h] = on ? (0.3 + dice.unit()) / math.pow(h, 0.75) : 0;
        }
      }
      final at = t * 4, i = math.min(at.floor(), 3), f = at - i;
      for (var h = 1; h <= top; h++) {
        final a = sets[i][h] + (sets[i + 1][h] - sets[i][h]) * f;
        x.sin[h] = a * math.cos(turns[h]);
        x.cos[h] = a * math.sin(turns[h]);
      }
  }
  return x..even();
}

/// One set, ready to play.
class MorphWaves {
  MorphWaves._(int set) {
    final all = [
      for (var i = 0; i < frames; i++) _frame(set, i / (frames - 1)),
    ];
    for (var top = most; top >= 1; top ~/= 2) {
      final size = math.max(top * 8, 256);
      final data = Float32List(frames * (size + 3));
      for (final (i, f) in all.indexed) {
        final x = f.turn(size, top);
        // The points before and after are there too, for reading between.
        final at = i * (size + 3);
        for (var k = 0; k < size + 3; k++) {
          data[at + k] = x[(k - 1) & (size - 1)];
        }
      }
      _levels.add(data);
      _sizes.add(size);
    }
  }

  static const frames = 33, most = 512;
  static final _made = <int, MorphWaves>{};

  /// Set number [set] of [morphWaves]; takes some milliseconds the first
  /// time it is asked for.
  static MorphWaves of(int set) => _made[set] ??= MorphWaves._(set);

  /// Every set, to be made away from the sound and handed to [take]
  /// where it plays, so that none is made in the middle of a note.
  static List<MorphWaves> makeAll() => [
    for (var i = 0; i < morphWaves.length; i++) of(i),
  ];

  static void take(List<MorphWaves> all) => _made.addAll(all.asMap());

  /// One turn of set [set] at [place] in [points] points (a power of
  /// two), for a picture.
  static Float64List shape(int set, double place, [int points = 128]) {
    assert(points & (points - 1) == 0);
    return _frame(set, place.clamp(0.0, 1.0)).turn(points, points ~/ 4);
  }

  final _levels = <Float32List>[];
  final _sizes = <int>[];

  /// Writes [out] from [phase] (turns), the speed (turns a sample) going
  /// from [f0] to [f1] and the place in the set from [p0] to [p1].
  /// Returns the phase it ends on.
  double render(
    Float64List out,
    double phase,
    double f0,
    double f1,
    double p0,
    double p1,
  ) {
    // The brightest with nothing that folds; its top is above hearing.
    var level = 0;
    final f = math.max(f0, f1);
    while (level < _levels.length - 1 && (most >> level) * f > 0.5) {
      level++;
    }
    final data = _levels[level], size = _sizes[level];
    final mask = size - 1, row = size + 3, n = out.length;
    final df = (f1 - f0) / n, dp = (p1 - p0) * (frames - 1) / n;
    var inc = f0, at = p0 * (frames - 1), p = phase;
    for (var i = 0; i < n; i++) {
      inc += df;
      at += dp;
      p += inc;
      if (p >= 1) p -= p.floorToDouble();
      var fr = at.toInt();
      if (fr > frames - 2) fr = frames - 2;
      final mix = at - fr;
      final t = p * size;
      final j = t.toInt(), x = t - j;
      final a = fr * row + (j & mask), b = a + row;
      final keep = 1 - mix;
      final ym = data[a] * keep + data[b] * mix;
      final y0 = data[a + 1] * keep + data[b + 1] * mix;
      final y1 = data[a + 2] * keep + data[b + 2] * mix;
      final y2 = data[a + 3] * keep + data[b + 3] * mix;
      final c1 = 0.5 * (y1 - ym);
      final c2 = ym - 2.5 * y0 + 2 * y1 - 0.5 * y2;
      final c3 = 0.5 * (y2 - ym) + 1.5 * (y0 - y1);
      out[i] = ((c3 * x + c2) * x + c1) * x + y0;
    }
    return p;
  }
}
