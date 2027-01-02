// The pictures of the fight openings (fight_openings.dart): each is drawn
// a pixel at a time, small and chunky, over the whole screen. A painter is
// asked for one pixel at one moment and says its colour (0: the picture
// under it shows).
//
// Every opening has a way to cover the walking picture and a way of its
// own to uncover the fight picture: none is another played backwards.
import 'dart:math' as math;
import 'dart:typed_data';

/// The frames' size in pixels (4:3).
const fightOpeningWidth = 160, fightOpeningHeight = 120;

const _w = fightOpeningWidth, _h = fightOpeningHeight;

/// One moment of an opening.
class OpeningNow {
  const OpeningNow(this.a, this.b, this.t, this.k);

  /// How far the covering is (0..1; 1: all of the screen is covered).
  final double a;

  /// How far the uncovering is (0 until the swap, 1: nothing is left).
  final double b;

  /// Seconds from the start, and the frame's number.
  final double t;
  final int k;
}

/// The colour (0xAARRGGBB) of pixel ([x], [y]) at [n].
typedef OpeningPaint = int Function(int x, int y, OpeningNow n);

// ---- small tools ----

double _hash(int x, int y, [int s = 0]) {
  var n = (x * 374761393 + y * 668265263 + s * 1274126177) & 0x7fffffff;
  n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff;
  return ((n ^ (n >> 16)) & 0xffff) / 65536;
}

double _noise(double x, double y, [int s = 0]) {
  final xi = x.floor(), yi = y.floor();
  final fx = x - xi, fy = y - yi;
  final sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
  final a = _hash(xi, yi, s), b = _hash(xi + 1, yi, s);
  final c = _hash(xi, yi + 1, s), d = _hash(xi + 1, yi + 1, s);
  return a + (b - a) * sx + (c - a) * sy + (a - b - c + d) * sx * sy;
}

double _fbm(double x, double y, [int s = 0]) =>
    (_noise(x, y, s) +
        0.5 * _noise(x * 2, y * 2, s + 1) +
        0.25 * _noise(x * 4, y * 4, s + 2)) /
    1.75;

double _c(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);
double _ease(double v) {
  v = _c(v);
  return v * v * (3 - 2 * v);
}

double _out(double v) {
  v = 1 - _c(v);
  return 1 - v * v * v;
}

double _tri(double u) => 1 - (2 * (u - u.floorToDouble()) - 1).abs();
double _frac(double u) => u - u.floorToDouble();
double _far(num dx, num dy) => math.sqrt(dx * dx + dy * dy);

int _mix(int c0, int c1, double k) {
  k = _c(k);
  int ch(int s) =>
      (((c0 >> s) & 255) + (((c1 >> s) & 255) - ((c0 >> s) & 255)) * k).round();
  return (ch(24) << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

int _shade(int c, double k) {
  int ch(int s) => (((c >> s) & 255) * k).round().clamp(0, 255);
  return (c & 0xFF000000) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

int _shadow(double alpha) => (_c(alpha) * 255).round() << 24;

/// A line drawn by hand over the screen: points in order along it.
class _Path {
  _Path(int count, (double, double) Function(double s) at)
    : xs = Float64List(count),
      ys = Float64List(count) {
    for (var i = 0; i < count; i++) {
      final (x, y) = at(i / (count - 1));
      xs[i] = x;
      ys[i] = y;
    }
  }
  final Float64List xs, ys;

  /// How far ([x], [y]) is from what is drawn up to [upTo] (0..1) of it.
  double far(int x, int y, double upTo) {
    final n = (upTo * xs.length).floor().clamp(0, xs.length);
    var best = 1e9;
    for (var i = 0; i < n; i++) {
      final dx = xs[i] - x, dy = ys[i] - y;
      final d = dx * dx + dy * dy;
      if (d < best) best = d;
    }
    return math.sqrt(best);
  }
}

// ---- torn paper ----

int _paper(int x, int y) {
  var c = _mix(0xFFEFE5CA, 0xFFD6C8A4, _fbm(x * 0.09, y * 0.3, 5));
  if (y % 12 == 7) c = _mix(c, 0xFF7F97B4, 0.4);
  if (_hash(x, y, 3) > 0.97) c = _shade(c, 0.86);
  return c;
}

double _tear(double y) =>
    _w / 2 +
    (_fbm(y * 0.13, 3, 31) - 0.5) * 30 +
    (_hash(1, y.round(), 9) - 0.5) * 3;

int tornPaper(int x, int y, OpeningNow n) {
  if (n.b <= 0) {
    // Four strips slapped on from the two sides.
    const bands = 4;
    final edge = (_fbm(x * 0.06, 0, 11) - 0.5) * 10;
    final by = (y + edge) / (_h / bands);
    final i = by.floor().clamp(0, bands - 1);
    final p = _out(n.a * 1.18 - i * 0.06);
    if (p <= 0) return 0;
    final rag =
        (_fbm(y * 0.22, i * 7.0, 21) - 0.5) * 14 + (_hash(0, y, i) - 0.5) * 3;
    final lead = p * (_w + 24) - 12 + rag;
    final d = i.isEven ? lead - x : lead - (_w - 1 - x);
    if (d > 0) {
      final slid = ((1 - p) * (_w + 24)).round();
      var c = _paper(i.isEven ? x + slid : x - slid, y + i * 31);
      if (d < 2.5) c = 0xFFFFFDF4;
      if (by - i < 0.09 && i > 0) c = _shade(c, 0.74);
      return c;
    }
    if (d > -6) return _shadow((1 + d / 6) * 0.45);
    return 0;
  }
  // Torn down the middle, the halves pulled apart.
  final pull = n.b * n.b * (_w * 0.64) + n.b * 8;
  final ly = y - pull * 0.16, ry = y + pull * 0.12;
  final dl = _tear(ly) - (x + pull), dr = (x - pull) - _tear(ry);
  if (dl > 0) {
    return dl < 2.5 ? 0xFFFFFDF4 : _paper((x + pull).round(), ly.round() + 93);
  }
  if (dr >= 0) {
    return dr < 2.5 ? 0xFFFFFDF4 : _paper((x - pull).round(), ry.round() + 93);
  }
  final near = math.max(dl, dr);
  if (near > -6) return _shadow((1 + near / 6) * 0.45);
  return 0;
}

// ---- TV static ----

int _snow(int x, int y, int seed, {double bright = 1}) {
  final g = _hash(x, y, seed);
  var v = (30 + 215 * g * g) * bright;
  if (y.isOdd) v *= 0.72;
  final vi = v.round().clamp(0, 255);
  final f = _hash(x, y, seed + 7);
  if (f > 0.95) return 0xFF000000 | (vi ~/ 2 << 16) | (vi << 8) | (vi ~/ 2);
  if (f < 0.05) return 0xFF000000 | (vi << 16) | (vi ~/ 2 << 8) | vi;
  return 0xFF000000 | (vi << 16) | (vi << 8) | vi;
}

int tvStatic(int x, int y, OpeningNow n) {
  if (n.b <= 0) {
    final bar = (n.t * 170) % (_h + 30) - 15;
    final inBar = (y - bar).abs() < 5 + n.a * 10;
    final rowOn = _hash(0, y ~/ 2, 41) < n.a * 1.25 - 0.1;
    if (inBar) return _snow(x, y, n.k, bright: 1.25);
    // (A band jumps sideways as it fills.)
    if (rowOn) return _snow(x + (_hash(3, y ~/ 2, n.k) * 9).round(), y, n.k);
    if (_hash(x, y, n.k + 100) < n.a * n.a * 0.9) return _snow(x, y, n.k);
    return 0;
  }
  // The picture loses its hold: the snow rolls up and away.
  final edge = _h * (1 - _out(n.b * 1.05)) + (_hash(0, 0, n.k) - 0.5) * 3;
  if (y < edge) {
    final jump = (_hash(5, y ~/ 3, n.k) - 0.5) * 12 * n.b;
    return _snow(x + jump.round(), y, n.k, bright: 1 - n.b * 0.3);
  }
  if (y < edge + 6) return _shadow((1 - (y - edge) / 6) * (1 - n.b * 0.5));
  if (_hash(x ~/ 2, y, n.k + 50) < (1 - n.b) * (1 - n.b) * 0.18) {
    return _snow(x, y, n.k) & 0xB0FFFFFF;
  }
  return 0;
}

// ---- spray paint ----

final _sprayPath = _Path(230, (s) {
  const sweeps = 7;
  final u = s * sweeps;
  return (
    _tri(u / 2) * (_w + 36) - 18 + math.sin(s * 40) * 4,
    -8 + s * (_h + 16) + math.sin(s * 23) * 3,
  );
});

final List<(double, double)> _splats = [
  for (var i = 0; i < 11; i++)
    (12 + _hash(i, 1, 60) * (_w - 24), 10 + _hash(i, 2, 61) * (_h - 20)),
];

int _sprayColour(int x, int y, double d) {
  var c = _mix(0xFFEC1F7E, 0xFF9C12A0, _fbm(x * 0.05, y * 0.05, 71));
  if (d < 4) c = _mix(c, 0xFFFF7AB8, 0.7 - d * 0.15);
  if (_hash(x, y, 72) > 0.94) c = _shade(c, 0.8);
  return c;
}

int sprayPaint(int x, int y, OpeningNow n) {
  if (n.b <= 0) {
    final upTo = n.a * 1.12;
    final d = _sprayPath.far(x, y, upTo);
    if (d < 21) return _sprayColour(x, y, d);
    // The mist at its edge.
    if (d < 30 && _hash(x, y, 73) > (d - 21) / 9 + 0.12) {
      return _sprayColour(x, y, d);
    }
    // Runs of paint going down.
    final col = x ~/ 3;
    if (_hash(col, 0, 77) > 0.8) {
      final top = _hash(col, 1, 78) * 0.8;
      final long = (upTo - top) * (50 + 90 * _hash(col, 2, 79));
      final from = -8 + top * (_h + 16);
      if (long > 0 && y > from && y < from + 18 + long && x % 3 != 2) {
        return _sprayColour(x, y, 9);
      }
    }
    return 0;
  }
  // Thinner thrown at it: holes open and eat the paint.
  var hole = 1e9;
  for (final (i, (sx, sy)) in _splats.indexed) {
    final r = math.pow(_c(n.b * 1.15 - i * 0.05), 2) * 110;
    if (r <= 0) continue;
    final d = _far(sx - x, sy - y) - r;
    if (d < hole) hole = d;
  }
  hole += (_fbm(x * 0.11, y * 0.11, 81) - 0.5) * 16;
  if (hole < 0) return 0;
  if (hole < 7 && _hash(x, y, 82) > 0.35 + hole / 12) return 0;
  final c = _sprayColour(x, y, 9);
  return hole < 3 ? _mix(c, 0xFFFFD0E6, 0.6) : c;
}

// ---- scratched record ----

int _record(double r, double th, double spin) {
  if (r < 2) return 0xFF050506;
  if (r < 15) {
    // The label, with a mark that shows it turning.
    final m = _frac((th - spin) / (2 * math.pi));
    if (m < 0.12 && r > 5) return 0xFF2A1408;
    return r > 12.5 ? 0xFFB87010 : 0xFFF0A820;
  }
  if (r < 18) return 0xFF09090B;
  const rings = [0xFF17171B, 0xFF222228, 0xFF0D0D10];
  var c = rings[(r * 0.8).floor() % 3];
  if ((r > 52 && r < 54) || (r > 84 && r < 86)) c = 0xFF08080A;
  final sheen = math.pow(math.cos(th - spin * 0.25).abs(), 14).toDouble();
  return _mix(c, 0xFFB8C4D8, sheen * 0.75);
}

int scratchedRecord(int x, int y, OpeningNow n) {
  final dx = x - _w / 2 + 0.5, dy = y - _h / 2 + 0.5;
  final r = _far(dx, dy), th = math.atan2(dy, dx);
  if (n.b <= 0) {
    final big = _ease(n.a / 0.7) * 112;
    // (Spinning, then dragged back and forth under a hand.)
    final spin = n.t * 13 + (n.a > 0.7 ? math.sin((n.a - 0.7) * 42) * 1.4 : 0);
    if (r < big) return r > big - 1.5 ? 0xFF6A6A78 : _record(r, th, spin);
    if (r < big + 5) return _shadow((1 - (r - big) / 5) * 0.5);
    return 0;
  }
  // The groove is pulled off like a thread, from the rim inwards.
  final spin = n.t * 26;
  final turn = _frac((th - spin) / (2 * math.pi));
  final v = r / 118 + 0.11 * turn;
  final cut = 1.1 - 1.32 * _ease(n.b);
  if (v > cut) return 0;
  if (v > cut - 0.025) return 0xFFD8DCE8;
  return _record(r, th, spin);
}

// ---- shattering glass ----

class _Glass {
  _Glass() {
    const hit = (58.0, 50.0);
    seeds.add(hit);
    for (var i = 1; i < count; i++) {
      // (More of them, and smaller, round where it was hit.)
      final a = _hash(i, 0, 90) * 2 * math.pi;
      final d = math.pow(_hash(i, 1, 91), 0.7) * 125 + 6;
      seeds.add((
        (hit.$1 + math.cos(a) * d * 1.2).clamp(-10, _w + 10).toDouble(),
        (hit.$2 + math.sin(a) * d).clamp(-10, _h + 10).toDouble(),
      ));
    }
    for (var y = 0; y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        var d1 = 1e9, d2 = 1e9, best = 0;
        for (var i = 0; i < count; i++) {
          final dx = seeds[i].$1 - x, dy = seeds[i].$2 - y;
          final d = dx * dx + dy * dy;
          if (d < d1) {
            d2 = d1;
            d1 = d;
            best = i;
          } else if (d < d2) {
            d2 = d;
          }
        }
        cell[y * _w + x] = best;
        crack[y * _w + x] = math.sqrt(d2) - math.sqrt(d1) < 1.5 ? 1 : 0;
      }
    }
    for (var i = 0; i < count; i++) {
      away.add(_far(seeds[i].$1 - hit.$1, seeds[i].$2 - hit.$2) / 150);
    }
  }
  static const count = 30;
  final seeds = <(double, double)>[];
  final away = <double>[];
  final cell = Uint8List(_w * _h), crack = Uint8List(_w * _h);

  int shard(int i, int x, int y) {
    var c = _mix(0xFFC8E0EE, 0xFF5E86A6, _hash(i, 5, 92));
    if ((x - y + 200 + (_hash(i, 6, 93) * 40).round()) % 23 < 4) {
      c = _mix(c, 0xFFFFFFFF, 0.6);
    }
    return c;
  }
}

final _glass = _Glass();

int shatteringGlass(int x, int y, OpeningNow n) {
  final g = _glass;
  if (n.b <= 0) {
    final i = g.cell[y * _w + x], line = g.crack[y * _w + x] == 1;
    final dx = x - 58, dy = y - 50;
    final far = _far(dx, dy);
    if (far < 3.5) return 0xFFFFFFFF;
    final frosted = n.a > 0.32 + 0.42 * g.away[i];
    if (line && far < n.a / 0.3 * 170) return 0xFFF4FAFF;
    if (frosted) return g.shard(i, x, y);
    // (Fine cracks run out from the hit before it goes.)
    final th = math.atan2(dy, dx);
    if (far < n.a / 0.3 * 90 &&
        _frac(th * 11 / (2 * math.pi) + 0.003 * far) < 0.035) {
      return 0xE0F4FAFF;
    }
    return 0;
  }
  // The pieces drop out, the ones round the hit first.
  for (var i = 0; i < _Glass.count; i++) {
    final f = n.b - 0.42 * g.away[i] - 0.08 * _hash(i, 7, 94);
    final fall = f > 0 ? f : 0.0;
    final sx = (x - (_hash(i, 8, 95) - 0.5) * fall * 70).round();
    final sy = (y - fall * fall * 760 + fall * 30).round();
    if (sx < 0 || sx >= _w || sy < 0 || sy >= _h) continue;
    if (g.cell[sy * _w + sx] != i) continue;
    if (g.crack[sy * _w + sx] == 1) return 0xFFF4FAFF;
    return _shade(g.shard(i, sx, sy), 1 - _c(fall * 1.2) * 0.5);
  }
  return 0;
}

// ---- ink ----

final List<(double, double, double)> _blots = [
  for (var i = 0; i < 9; i++)
    (
      8 + _hash(i, 1, 110) * (_w - 16),
      8 + _hash(i, 2, 111) * (_h - 16),
      i * 0.035,
    ),
];

int inkBlot(int x, int y, OpeningNow n) {
  const ink = 0xFF0A0C18, wet = 0xFF2B3160;
  if (n.b <= 0) {
    var f = 1e9;
    for (final (bx, by, wait) in _blots) {
      final r = math.pow(_c(n.a * 1.2 - wait), 2.2) * 118 - 3;
      if (r <= 0) continue;
      final d = _far(bx - x, by - y) - r;
      if (d < f) f = d;
    }
    f +=
        (_fbm(x * 0.08, y * 0.08, 112) - 0.5) * 24 +
        (_fbm(x * 0.3, y * 0.3, 113) - 0.5) * 7;
    if (f < -3) return ink;
    if (f < 0) return wet;
    if (f < 12 && _hash(x ~/ 2, y ~/ 2, 114) > 0.965) return ink;
    return 0;
  }
  // Water runs down it and carries it off in streaks.
  final m =
      _fbm(x * 0.16, y * 0.022 - n.b * 1.6, 115) * 0.7 +
      _hash(x ~/ 2, 0, 116) * 0.22 +
      (1 - y / _h) * 0.08;
  final gone = n.b * 1.25 - 0.06;
  if (m < gone) return 0;
  if (m < gone + 0.05) return 0xC02B3160;
  return m < gone + 0.1 ? wet : ink;
}

// ---- blinds ----

int _slat(double into) =>
    into > 0.9 ? 0xFF5C5646 : _mix(0xFFF0E8D2, 0xFF9C947E, into * into);

int blinds(int x, int y, OpeningNow n) {
  const slats = 10, high = _h / slats;
  if (n.b <= 0) {
    final i = y ~/ high;
    final p = _ease(n.a * 1.5 - i * 0.05);
    final thick = 1 + p * (high - 1);
    final into = (y - i * high - (high - thick) / 2) / thick;
    if (into >= 0 && into < 1 && n.a > 0.02) return _slat(into);
    // (Their cords.)
    if ((x == 38 || x == 121) && n.a > 0.02) return 0xC0403A30;
    return 0;
  }
  // The cords are cut: the slats drop, the lowest first, each tipping.
  for (var i = slats - 1; i >= 0; i--) {
    final f = n.b * 1.1 - (slats - 1 - i) * 0.055;
    final fall = f > 0 ? f : 0.0;
    final tip = fall * 26 * (i.isEven ? 1 : -1) * (x - _w / 2) / (_w / 2);
    final into = (y - fall * fall * 620 - tip - i * high) / high;
    if (into >= 0 && into < 1) return _slat(into);
  }
  return 0;
}

// ---- falling tiles ----

int _tile(int c, int r, int lx, int ly, int wide, int high) {
  var base = _mix(0xFF36465A, 0xFF5A6C82, _hash(c, r, 120));
  if (_hash(c, r, 121) > 0.86) {
    base = _mix(0xFF8E4426, 0xFFB86A34, _hash(c, r, 122));
  }
  if (lx == 0 || ly == 0) return _mix(base, 0xFFFFFFFF, 0.35);
  if (lx >= wide - 1 || ly >= high - 1) return _shade(base, 0.5);
  if (_hash(c, r, 123) > 0.7 && (lx - ly).abs() < 1 && lx > 3 && lx < 12) {
    return _shade(base, 0.65);
  }
  return _hash(c * 16 + lx, r * 15 + ly, 124) > 0.9 ? _shade(base, 0.9) : base;
}

int fallingTiles(int x, int y, OpeningNow n) {
  const wide = 16, high = 15, rows = 8;
  final c = x ~/ wide, lx = x % wide;
  if (n.b <= 0) {
    for (var r = rows - 1; r >= 0; r--) {
      final wait = (rows - 1 - r) * 0.07 + _hash(c, r, 125) * 0.12;
      final p = _c((n.a * 1.25 - wait) / 0.3);
      if (p <= 0) continue;
      final top = r * high - (1 - p * p) * (r * high + 20);
      final ly = (y - top).floor();
      if (ly >= 0 && ly < high) return _tile(c, r, lx, ly, wide, high);
    }
    return 0;
  }
  // Each turns on its edge and is gone, in a wave from a corner.
  final r = y ~/ high, ly = y % high;
  final p = _c((n.b * 1.05 - (c + r) / 17 * 0.6) / 0.36);
  final half = wide / 2 * math.cos(p * math.pi / 2);
  if ((lx - wide / 2 + 0.5).abs() >= half) return 0;
  return _mix(_tile(c, r, lx, ly, wide, high), 0xFFD8E2EA, p * 0.8);
}

// ---- eyes in the dark ----

final List<(int, int, int)> _eyes = [
  for (var i = 0; i < 8; i++)
    (
      16 + (_hash(i, 1, 130) * (_w - 32)).round(),
      12 + (((i * 3) % 8) / 8 * (_h - 30) + _hash(i, 2, 131) * 10).round(),
      const [0xFFE8D23C, 0xFFE8D23C, 0xFFB8F05A, 0xFFF0863C][i % 4],
    ),
];

int? _eyeAt(int x, int y, double open, int which) {
  final (ex, ey, colour) = _eyes[which];
  if (open <= 0.05) return null;
  for (final side in const [-7, 7]) {
    final dx = (x - ex - side) / 5.0, dy = (y - ey) / (3.4 * open);
    if (dx * dx + dy * dy < 1) {
      if ((x - ex - side).abs() < 1) return 0xFF050308;
      return dy < -0.45 ? _shade(colour, 0.7) : colour;
    }
  }
  return null;
}

int eyesInTheDark(int x, int y, OpeningNow n) {
  const dark = 0xFF0A0612, rim = 0xFF2E1844;
  final ex = (x - _w / 2) / (_w / 2), ey = (y - _h / 2) / (_h / 2);
  if (n.b <= 0) {
    final e = _far(ex, ey) + (_fbm(x * 0.07, y * 0.07, 132) - 0.5) * 0.4;
    final open = 1.7 * (1 - _ease(n.a / 0.72)) - 0.22;
    if (e < open) return 0;
    for (var i = 0; i < _eyes.length; i++) {
      final o = _c((n.a - 0.3 - 0.07 * i) / 0.14);
      if (_eyeAt(x, y, o, i) case final c?) return c;
    }
    return e < open + 0.09 ? rim : dark;
  }
  // They shut; then the dark itself opens like one great lid.
  final lid = _c((n.b - 0.12) / 0.88);
  final hh = lid * lid * 150 + lid * 12;
  final across = 1 - math.pow((x - _w / 2) / 150, 2);
  final d = (y - _h / 2 + 0.5).abs() - hh * across;
  if (d < 0) return 0;
  for (var i = 0; i < _eyes.length; i++) {
    final o = 1 - _c((n.b - 0.02 * i) / 0.2);
    if (_eyeAt(x, y, o, i) case final c?) return c;
  }
  if (lid > 0 && d < 2) return 0xFF7A1830;
  if (lid > 0 && d < 5) return 0xFF3A0C22;
  return dark;
}

// ---- gold diamonds ----

int goldDiamonds(int x, int y, OpeningNow n) {
  const s = 22.0;
  final p = (x + y) / s, q = (x - y) / s + 20;
  final ip = p.floor(), iq = q.floor();
  final u = (p - ip - 0.5) * 2, v = (q - iq - 0.5) * 2;
  final m = math.max(u.abs(), v.abs());
  final cx = (ip + iq + 1 - 20) * s / 2, cy = (ip - iq + 20) * s / 2;
  final far = _far(cx - _w / 2, cy - _h / 2) / 110;
  int face(double shine) {
    if ((ip + iq).isEven) return _mix(0xFF140A1E, 0xFF2A1640, 1 - m);
    return _mix(
      0xFFA87408,
      0xFFFFE27A,
      _c(1 - m + 0.5 * math.sin((x - y) * 0.2 + shine)),
    );
  }

  if (n.b <= 0) {
    final g = _c((n.a * 1.12 - far * 0.55) / 0.35);
    if (g <= 0) return 0;
    if (g < 1) {
      if (m > g) return 0;
      if (m > g - 0.16) return 0xFFFFF6C8;
    }
    return face(n.a * 9);
  }
  // Each folds to a thin star and winks out.
  final left = 1 - _c((n.b * 1.1 - _hash(ip, iq, 140) * 0.5) / 0.45);
  if (left >= 1) return face(9 + n.b * 9);
  if (left <= 0) return 0;
  final e = 0.45 + 3 * left * left, k = math.sqrt(left);
  if (math.pow(u.abs() / k, e) + math.pow(v.abs() / k, e) >= 1) return 0;
  return _mix(face(9 + n.b * 9), 0xFFFFFFFF, 1 - left);
}

// ---- rising water ----

int risingWater(int x, int y, OpeningNow n) {
  int water(double deep) {
    var c = _mix(0xFF1C8896, 0xFF052634, deep / 90);
    if (math.sin(x * 0.21 + y * 0.12 + n.t * 5) > 0.93) {
      c = _mix(c, 0xFF7FE0D8, 0.35);
    }
    // (Bubbles going up.)
    final col = x ~/ 9;
    final by =
        _h -
        _frac(n.t * (0.5 + _hash(col, 0, 150)) + _hash(col, 1, 151)) *
            (_h + 20);
    final bx = col * 9 + 4 + math.sin(n.t * 6 + col) * 2;
    final d = _far(x - bx, y - by);
    if (d > 1.2 && d < 2.4 && _hash(col, 2, 152) > 0.4) {
      c = _mix(c, 0xFFCFFFF6, 0.7);
    }
    return c;
  }

  if (n.b <= 0) {
    final level = _h + 6 - _ease(n.a) * (_h + 22);
    final top =
        level +
        math.sin(x * 0.12 + n.t * 9) * 3.2 +
        math.sin(x * 0.05 - n.t * 6) * 2.2;
    final deep = y - top;
    if (deep < 0) return 0;
    if (deep < 2) return 0xFFEAFFF8;
    if (deep < 5) return 0xFF58CCC0;
    return water(deep);
  }
  // Rings spread through it from three drops and it is gone between them.
  const drops = [(44.0, 40.0), (118.0, 72.0), (70.0, 104.0)];
  var left = 2.0;
  for (final (i, (dx, dy)) in drops.indexed) {
    final d = _far(x - dx, y - dy);
    final reach = (n.b * 1.1 - i * 0.08) * 260;
    if (d > reach) continue;
    final ring = _frac(d / 15 - n.b * 2.6 + i * 0.31);
    final over = ring - (n.b * 1.75 - i * 0.1 - d / 600);
    if (over < left) left = over;
  }
  if (left < 0) return 0;
  if (left < 0.1) return 0xFFEAFFF8;
  if (left < 0.2) return 0xFF58CCC0;
  return water(y.toDouble());
}

// ---- jaws ----

int jaws(int x, int y, OpeningNow n) {
  int gum(double back) {
    final c = _mix(0xFF6A1224, 0xFF10040A, back / 34);
    return _hash(x ~/ 2, y ~/ 2, 160) > 0.93 ? _mix(c, 0xFFC04860, 0.4) : c;
  }

  int tooth(double u, double tipward) {
    final side = (_frac(u) - 0.5).abs() * 2;
    final c = _mix(0xFFF0E9CC, 0xFF9C9270, side * side);
    return tipward < 1.6 ? 0xFF5E5640 : c;
  }

  const period = 20.0, long = 27.0;
  // (It closes most of the way, gapes, and snaps.)
  final p = n.b > 0
      ? 1.0
      : n.a < 0.55
      ? _ease(n.a / 0.55) * 0.82
      : n.a < 0.72
      ? 0.82 - _ease((n.a - 0.55) / 0.17) * 0.14
      : 0.68 + _out((n.a - 0.72) / 0.14) * 0.32;
  final upper = 46.5 - (1 - p) * 84, lower = 73.5 + (1 - p) * 84;
  final tu = _tri(x / period), tl = _tri(x / period + 0.5);
  final yu = upper + long * tu, yl = lower - long * tl;
  int? c;
  if (y < yu) {
    c = y < upper ? gum(upper - y) : tooth(x / period, yu - y);
  } else if (y >= yl) {
    c = y > lower ? gum(y - lower) : tooth(x / period + 0.5, y - yl + 1);
  }
  if (n.b <= 0) return c ?? 0;
  // Swallowed: a throat opens in the middle of the shut teeth.
  final d =
      _far(x - _w / 2, (y - _h / 2) * 1.15) +
      (_fbm(x * 0.09, y * 0.09, 161) - 0.5) * 22 -
      (n.b * n.b * 140 + n.b * 14 - 9);
  if (d < 0) return 0;
  if (d < 3) return 0xFFD05070;
  if (d < 7) return 0xFF7A1830;
  return _shade(c ?? 0xFF10040A, 1 - n.b * 0.5);
}

// ---- equalizer ----

int equalizer(int x, int y, OpeningNow n) {
  const wide = 10, step = 6;
  final i = x ~/ wide, lx = x % wide;
  final up = _h - 1 - y, seg = up ~/ step;
  int led(double bright) {
    if (lx == wide - 1 || up % step == step - 1) return 0xFF07070B;
    final f = up / _h;
    final c = f < 0.55
        ? 0xFF38E878
        : f < 0.8
        ? 0xFFFFD838
        : 0xFFFF3850;
    return _shade(
      lx == 0 || up % step == 0 ? _mix(c, 0xFFFFFFFF, 0.4) : c,
      bright,
    );
  }

  if (n.b <= 0) {
    final beat =
        0.5 + 0.5 * math.sin(n.t * 24 + i * 2.1 + _hash(i, 0, 170) * 6);
    final high = _c(
      n.a * (0.35 + 0.5 * _hash(i, 1, 171)) * (0.45 + beat) * (1 - n.a) * 2.2 +
          _c((n.a - 0.45) / 0.45) * 1.05,
    );
    final top = (high * _h / step).ceil();
    if (seg < top) return led(1);
    // (The mark each leaves above it.)
    if (seg == top + 2 && n.a > 0.05 && n.a < 0.9) {
      return up % step == step - 1 || lx == wide - 1 ? 0 : 0xFFF4F4FF;
    }
    return 0;
  }
  // The power goes: the lamps die one by one, flickering.
  final dies = _hash(i, seg, 172) * 0.8 + (1 - up / _h) * 0.1;
  if (dies < n.b * 1.05 - 0.04) return 0;
  final weak = dies < n.b * 1.05 + 0.12;
  return led(weak ? 0.45 + 0.4 * _hash(i, seg, n.k) : 1);
}

// ---- stage curtain ----

int stageCurtain(int x, int y, OpeningNow n) {
  int cloth(double along, double gather) {
    final fold =
        0.5 + 0.5 * math.sin(along * gather + math.sin(y * 0.05) * 0.7);
    final c = _mix(0xFF3E0612, 0xFFB01830, fold * fold);
    return fold > 0.93 ? _mix(c, 0xFFFF8090, 0.35) : c;
  }

  const gold = 0xFFE8C040, deep = 0xFF8A6A14;
  if (n.b <= 0) {
    // (They swing shut and sway once where they meet.)
    final reach =
        _out(n.a / 0.8) * 84 - math.sin(_c((n.a - 0.8) / 0.2) * math.pi) * 2.5;
    final sway = math.sin(y * 0.045 + n.t * 5) * 3 * (1 - _c(n.a / 0.8));
    final l = reach + sway - x, r = x - (_w - 1 - reach - sway);
    final d = math.max(l, r);
    if (d < 0) return d > -5 ? _shadow((1 + d / 5) * 0.5) : 0;
    if (d < 3) return (y ~/ 2).isEven ? gold : deep;
    return cloth(d, 0.42);
  }
  // Hauled up in one piece, its hem in swags.
  final lift = _ease(n.b) * (_h + 26);
  final hem = _h - lift + 9 * math.sin(x * math.pi / 32).abs();
  final d = hem - y;
  if (d < 0) return d > -5 ? _shadow((1 + d / 5) * 0.5) : 0;
  if (d < 4) return (x ~/ 2).isEven ? gold : deep;
  return cloth((x - _w / 2).abs(), 0.42 + n.b * 0.25);
}

// ---- tape tracking ----

int tapeTracking(int x, int y, OpeningNow n) {
  const high = 8;
  const bars = [
    0xFFC8C8C8, 0xFFC8C83C, 0xFF3CC8C8, 0xFF3CC83C, //
    0xFFC83CC8, 0xFFC83C3C, 0xFF3C3CC8,
  ];
  final j = y ~/ high;
  int tape() {
    final slide = (_hash(j, n.k, 180) * 40).round();
    final streak = _hash(
      (x + slide) ~/ (2 + (_hash(j, n.k, 181) * 7).floor()),
      y,
      n.k,
    );
    if (_hash(j, 3, 182) > 0.55) {
      final c = bars[((x + slide) ~/ 23) % bars.length];
      return _shade(c, 0.45 + 0.55 * streak);
    }
    final v = (40 + 200 * streak * streak).round();
    final c = 0xFF000000 | (v << 16) | (v << 8) | v;
    return y % high == 0 ? _shade(c, 0.4) : c;
  }

  if (n.b <= 0) {
    final on = n.a > _hash(j, 0, 183) * 0.78 + 0.04;
    if (on || _hash(j, n.k, 184) < n.a * 0.3) return tape();
    return 0;
  }
  // A bright bar rolls down the screen and leaves the picture clean.
  final edge = _ease(n.b) * (_h + 14) - 7 + (_hash(1, n.k, 185) - 0.5) * 2;
  if (y < edge) return 0;
  if (y < edge + 5) {
    return _hash(x ~/ 3, y, n.k) > 0.25 ? 0xFFF8F8FF : 0xFF9090A0;
  }
  return tape();
}

// ---- crayon scribble ----

final _scribble = _Path(420, (s) {
  const sweeps = 13;
  final across = _tri(s * sweeps / 2) * 2 - 1;
  // (Down the screen's slant, back and forth across it.)
  final mx = -14 + s * (_w + 28), my = -10 + s * (_h + 20);
  final wild = math.sin(s * 57) * 5;
  return (mx + across * 84 + wild, my - across * 96 + wild);
});

int _crayon(int x, int y) {
  if (_hash(x, y, 190) > 0.9) return 0xFF4A3E66;
  return _mix(0xFF1C1630, 0xFF2C2248, _fbm(x * 0.2, y * 0.2, 191));
}

int crayonScribble(int x, int y, OpeningNow n) {
  if (n.b <= 0) {
    if (n.a >= 1) return _crayon(x, y);
    final d = _scribble.far(x, y, n.a * 1.1);
    // (Thick wax with a rough edge, the paper's grain showing in it.)
    final rough = _fbm(x * 0.35, y * 0.35, 192) * 5;
    if (d < 11 + rough) {
      if (d > 8 && _hash(x, y, 193) > 0.6 && n.a < 0.9) return 0;
      return _crayon(x, y);
    }
    return 0;
  }
  // Rubbed out in three wide passes, crumbs left behind for a moment.
  final along = (x * 0.8 - y * 0.6 + 80) / 210;
  final band = ((x * 0.6 + y * 0.8) / 74).floor();
  final pass = _c((n.b * 1.15 - band * 0.17) / 0.38);
  final edge =
      (band.isEven ? along : 1 - along) +
      (_fbm(x * 0.1, y * 0.1, 194) - 0.5) * 0.16;
  if (edge < pass * 1.25 - 0.08) {
    return _hash(x ~/ 2, y ~/ 2, 195) > 0.93 + n.b * 0.07 ? 0xC0A89CB8 : 0;
  }
  return _crayon(x, y);
}

// ---- halftone dots ----

int halftoneDots(int x, int y, OpeningNow n) {
  const gap = 12.0;
  const inks = [0xFF18C8E8, 0xFFF0308C, 0xFFFFE030];
  // (Rows set off from each other, as printed dots are.)
  final row = (y / (gap * 0.87)).round();
  final col = ((x - (row.isOdd ? gap / 2 : 0)) / gap).round();
  var best = 1e9, bc = col, br = row;
  for (var r = row - 1; r <= row + 1; r++) {
    for (var c = col - 1; c <= col + 1; c++) {
      final d = _far(
        x - (c * gap + (r.isOdd ? gap / 2 : 0)),
        y - r * gap * 0.87,
      );
      if (d < best) {
        best = d;
        bc = c;
        br = r;
      }
    }
  }
  final cx = bc * gap + (br.isOdd ? gap / 2 : 0), cy = br * gap * 0.87;
  final ink = inks[(bc + br * 2) % 3 < 0 ? 0 : (bc + br * 2) % 3];
  if (n.b <= 0) {
    final grown = _c((n.a * 1.45 - (cx + cy * 0.6) / 240 * 0.6) / 0.5);
    final r = grown * 9.2;
    if (n.a < 1 && best > r) return 0;
    if (n.a < 1 && best > r - 1.3) return 0xFF1A1440;
    return best < r * 0.45 ? _mix(ink, 0xFFFFFFFF, 0.25) : ink;
  }
  // Each bursts into a ring that thins away, from the middle outwards.
  final when =
      _far(cx - _w / 2, cy - _h / 2) / 110 * 0.5 + _hash(bc, br, 200) * 0.1;
  final burst = _c((n.b * 1.1 - when) / 0.4);
  if (burst <= 0) return ink;
  final hole = burst * 10.5;
  if (best < hole) return 0;
  return best < hole + 1.3 ? 0xFFFFFFFF : ink;
}

// ---- slime ----

int slimeDrip(int x, int y, OpeningNow n) {
  int slime(double depth) {
    var c = _mix(0xFF86DC2C, 0xFF2F7A1C, _fbm(x * 0.07, y * 0.04, 210));
    if (depth < 2.2) return 0xFF1C4A12;
    if (depth < 5) c = _mix(c, 0xFFD8FF8A, 0.55);
    if (_hash(x ~/ 2, y ~/ 2, 211) > 0.96) c = _mix(c, 0xFFE8FFB0, 0.6);
    return c;
  }

  if (n.b <= 0) {
    final base = _ease(n.a) * (_h + 34) - 34 + math.sin(x * 0.09) * 3;
    var bottom = base;
    // (Fat drops hang under its edge and run ahead of it.)
    final j = (x / 15).round();
    for (var k = j - 1; k <= j + 1; k++) {
      final cx = k * 15 + (_hash(k, 0, 212) - 0.5) * 8;
      final wide = 4 + _hash(k, 1, 213) * 5;
      final off = (x - cx) / wide;
      if (off.abs() >= 1) continue;
      final long = (14 + 48 * _hash(k, 2, 214)) * _c(n.a * 2.2);
      final drop = base + long * math.sqrt(1 - off * off);
      if (drop > bottom) bottom = drop;
    }
    return y < bottom ? slime(bottom - y) : 0;
  }
  // Bubbles swell in it and burst, each leaving a hole.
  var hole = 1e9;
  for (var i = 0; i < 16; i++) {
    final r =
        _ease((n.b * 1.25 - i * 0.045) / 0.55) * (26 + 30 * _hash(i, 3, 215));
    if (r <= 0) continue;
    final d =
        _far(
          x - (8 + _hash(i, 4, 216) * (_w - 16)),
          y - (8 + _hash(i, 5, 217) * (_h - 16)),
        ) -
        r;
    if (d < hole) hole = d;
  }
  if (hole < 0 || n.b > 0.97) return 0;
  if (hole < 1.5) return 0xFFE8FFB0;
  if (hole < 3.5) return 0xFF1C4A12;
  return slime(9);
}

// ---- glitch blocks ----

int glitchBlocks(int x, int y, OpeningNow n) {
  const neon = [
    0xFF00F0C8, 0xFFFF2A6D, 0xFF2A2AFF, 0xFFF8F000, //
    0xFF101018, 0xFFF4F4FF, 0xFF8A2BE2,
  ];
  int block(int sx, int sy) {
    final bx = sx ~/ 32, by = sy ~/ 24;
    // (Some big ones are cut into smaller.)
    final fine = _hash(bx, by, 220) > 0.5;
    final id = fine ? _hash(sx ~/ 16, sy ~/ 8, 221) : _hash(bx, by, 222);
    var c = neon[(id * neon.length).floor() % neon.length];
    if (sy.isOdd) c = _shade(c, 0.78);
    if (_hash(sx ~/ 4, sy ~/ 2, 223) > 0.9) c = _mix(c, 0xFFFFFFFF, 0.5);
    return c;
  }

  if (n.b <= 0) {
    final cx = x ~/ 8, cy = y ~/ 8;
    final when =
        _hash(x ~/ 32, y ~/ 24, 224) * 0.55 + _hash(cx, cy, 225) * 0.3 + 0.03;
    if (n.a >= when) return block(x, y);
    // (It stutters before it sticks.)
    if (n.a > when - 0.12 && _hash(cx, cy, n.k) > 0.55) return block(x + 8, y);
    return 0;
  }
  // The rows are dragged off sideways, this way and that.
  final j = y ~/ 8;
  final go = _ease((n.b * 1.35 - _hash(j, 0, 226) * 0.35) / 0.8);
  final off = (go * (_w + 12)).round() * (j.isEven ? 1 : -1);
  final sx = x - off;
  if (sx < 0 || sx >= _w) return 0;
  if (go > 0 && (j.isEven ? sx < 2 : sx >= _w - 2)) return 0xFFF4F4FF;
  return block(sx, y);
}

// ---- cobweb ----

int cobweb(int x, int y, OpeningNow n) {
  const hx = 96.0, hy = 44.0, spokes = 17, gap = 9.0;
  final dx = x - hx, dy = y - hy;
  final r = _far(dx, dy), th = math.atan2(dy, dx);
  // (Threads between the spokes sag towards the middle.)
  final between = _frac(th * spokes / (2 * math.pi) + 0.27);
  final sag = r * (1 + 0.07 * math.cos(between * 2 * math.pi));
  final toSpoke = (between - 0.5).abs() < 0.5
      ? (0.5 - (between - 0.5).abs()) * 2 * math.pi / spokes * r
      : 0.0;
  final toRing = (0.5 - (_frac(sag / gap) - 0.5).abs()) * gap;
  final near = math.min(toSpoke, toRing);
  int silk(double thick) {
    final t = _c(near / (thick + 0.01));
    var c = _mix(0xFFF0F2FA, 0xFF7C7E9C, t * t);
    if (_hash(x, y, 230) > 0.93) c = _mix(c, 0xFFFFFFFF, 0.6);
    return c;
  }

  if (n.b <= 0) {
    final thick = 0.5 + n.a * n.a * 5.2;
    final reach = n.a * 3.2 * 190;
    if (n.a >= 1) return silk(4.6);
    // (What spins it, let down on its own thread.)
    final sy = -8 + _out(n.a * 1.3) * 52, sdx = x - 34;
    if (_far(sdx, (y - sy) * 0.8) < 4.2 || _far(sdx, y - sy + 5) < 2.4) {
      return 0xFF0C0810;
    }
    if (y < sy && sdx == 0) return 0xFFE0E2EE;
    if (y > sy - 6 && y < sy + 5) {
      final leg = (sdx.abs() - 3 - (y - sy).abs() * 0.8).abs();
      if (sdx.abs() < 10 && leg < 0.8 && (y - sy).round() % 3 != 2) {
        return 0xFF0C0810;
      }
    }
    if (r < reach && near < thick) return silk(thick);
    return 0;
  }
  // Torn from the middle: a ragged hole opens and the threads let go.
  final rag =
      r * (1 + 0.28 * math.cos(th * 5 + 1.3) + 0.12 * math.cos(th * 11)) +
      (_hash(x ~/ 2, y ~/ 2, 231) - 0.5) * 7;
  final hole = n.b * n.b * 210 + n.b * 22 - 6;
  if (rag < hole) return 0;
  if (rag < hole + 9 && toSpoke > 1.4) return 0;
  return silk(4.6);
}

// ---- stitched shut ----

int stitchedShut(int x, int y, OpeningNow n) {
  int cloth(int sx, int sy) {
    var c = _mix(0xFFC2A472, 0xFF8E7448, _fbm(sx * 0.04, sy * 0.04, 240));
    // (Its weave.)
    if ((sx ~/ 2 + sy ~/ 2).isEven) c = _shade(c, 0.9);
    if (_hash(sx, sy, 241) > 0.95) c = _shade(c, 0.75);
    return c;
  }

  const thread = 0xFF2A1418;
  bool cross(int sx, int sy, double upTo) {
    final i = ((sx - 10) / 20).round();
    if (i < 0 || i > 7 || i >= upTo) return false;
    final lx = sx - (10 + i * 20), ly = sy - _h ~/ 2;
    if (lx.abs() > 6 || ly.abs() > 7) return false;
    return (lx.abs() * 1.15 - ly.abs()).abs() < 1.3;
  }

  if (n.b <= 0) {
    final shut = _ease(n.a / 0.62);
    final top = shut * (_h / 2 + 4) - 4 + math.sin(x * 0.11) * 2 * (1 - shut);
    final low = _h - top;
    final sewn = (n.a - 0.62) / 0.32 * 8.5;
    if (n.a > 0.62 && cross(x, y, sewn)) return thread;
    final slid = (_h / 2 - top).round();
    if (y < top) return y > top - 2 ? 0xFF5A4628 : cloth(x, y + slid);
    if (y >= low) return y < low + 2 ? 0xFF5A4628 : cloth(x, y - slid);
    if (y < top + 5) return _shadow((1 - (y - top) / 5) * 0.45);
    return 0;
  }
  // The thread snaps and the two halves are wrenched apart, askew.
  final apart = n.b * n.b * 100 + n.b * 6;
  final skew = (x / _w - 0.5) * n.b * 70;
  final ty = (y + apart + skew).round(),
      by = (y - apart * 1.1 + skew * 0.7).round();
  if (ty < _h / 2) {
    if (cross(x, ty, 8) && ty < _h / 2 - 1) return thread;
    // (Ends of thread hang from it.)
    return ty > _h / 2 - 3 ? 0xFF5A4628 : cloth(x, ty);
  }
  if (by >= _h / 2) {
    return by < _h / 2 + 2 ? 0xFF5A4628 : cloth(x, by);
  }
  final i = ((x - 10) / 20).round();
  if ((x - 10 - i * 20).abs() < 1 && ty < _h / 2 + 4 + 9 * _hash(i, 0, 242)) {
    return thread;
  }
  return 0;
}

// ---- pocket watch ----

int _watchFace(double sx, double sy, double hand) {
  final dx = sx - _w / 2, dy = sy - _h / 2;
  final r = _far(dx, dy), th = math.atan2(dx, -dy);
  if (r > 58) {
    if (r < 61) return 0xFF6A4E10;
    if (r < 66) return _mix(0xFFF0CC50, 0xFFB08418, _frac(th * 3));
    if (r < 68) return 0xFF6A4E10;
    // (The cloth it lies on.)
    final c = _mix(0xFF0E1A16, 0xFF1C2E28, _fbm(sx * 0.06, sy * 0.06, 250));
    return ((sx + sy) ~/ 3).isEven ? c : _shade(c, 0.85);
  }
  if (r < 3.5) return 0xFF2A1A10;
  // The hands.
  double off(double at) {
    var d = (th - at) % (2 * math.pi);
    if (d > math.pi) d -= 2 * math.pi;
    return d.abs() * r;
  }

  if (r < 50 && off(hand) < 1.6) return 0xFF1A1014;
  if (r < 30 && off(hand / 12 + 2.2) < 2.2) return 0xFF1A1014;
  // The marks of the hours.
  final hour = _frac(th / (2 * math.pi) * 12 + 0.5) - 0.5;
  if (r > 46 && r < 55 && hour.abs() * 2 * math.pi / 12 * r < 1.4) {
    return 0xFF3A2418;
  }
  var c = _mix(0xFFF6ECD0, 0xFFD8C69C, r / 58);
  if (r > 55.5) c = 0xFFB8A070;
  return c;
}

int pocketWatch(int x, int y, OpeningNow n) {
  if (n.b <= 0) {
    // The long hand goes once round and leaves the watch behind it.
    final swept = _ease(n.a / 0.86) * 2 * math.pi;
    final dx = x - _w / 2 + 0.5, dy = y - _h / 2 + 0.5;
    var th = math.atan2(dx, -dy);
    if (th < 0) th += 2 * math.pi;
    final r = _far(dx, dy);
    if (n.a < 0.86 && th > swept) {
      // (The hand itself, ahead of what it uncovers.)
      if ((th - swept) * r < 2.2 && r < 140) return 0xFF1A1014;
      return r < 3.5 ? 0xFF2A1A10 : 0;
    }
    return _watchFace(x + 0.5, y + 0.5, swept);
  }
  // It is lifted away on its chain, swinging.
  final s = 1 - _ease(n.b) * 0.93;
  final cx = _w / 2 + math.sin(n.b * 7.5) * 30 * n.b;
  final cy = _h / 2 - _ease(n.b) * 82;
  final sx = (x + 0.5 - cx) / s + _w / 2, sy = (y + 0.5 - cy) / s + _h / 2;
  final keep = 68 + (1 - _c(n.b / 0.22)) * 70;
  if (_far(sx - _w / 2, sy - _h / 2) < keep) {
    return _watchFace(sx, sy, 2 * math.pi + n.b * 9);
  }
  // (Its chain.)
  final top = cy - 68 * s;
  if (n.b > 0.22 && y < top) {
    final at = cx + (_w / 2 - cx) * (top - y) / (top + 6);
    if ((x - at).abs() < 1.2 && (y ~/ 2).isEven) return 0xFFF0CC50;
  }
  return 0;
}
