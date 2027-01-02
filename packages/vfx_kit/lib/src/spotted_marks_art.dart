// The pictures of the spotted marks (spotted_marks.dart): small flipbooks
// drawn here pixel by pixel, each frame made as itself. Hard edges, a dark
// backing under bright paint, so each reads over a pale sky and in the dark.
import 'dart:math' as math;
import 'dart:typed_data';

import 'render.dart' show FxImage;

/// A frame's side, pixels.
const spottedMarkSize = 64;

const _n = spottedMarkSize;

// The paints.
const _ink = 0xFF0B0E1A;
const _white = 0xFFFFFFFF;
const _bone = 0xFFF2EAD0;
const _lime = 0xFFC8FF2A;
const _limeDark = 0xFF6FA80C;
const _magenta = 0xFFFF2E88;
const _cyan = 0xFF35E6FF;
const _yellow = 0xFFFFD21E;
const _gold = 0xFFFFB81C;
const _goldDark = 0xFFB86A08;
const _orange = 0xFFFF7A1A;
const _red = 0xFFD4142C;
const _redDark = 0xFF7A0A1C;
const _plum = 0xFF2A1633;
const _plumLight = 0xFF4A2A58;
const _violet = 0xFF5A2CC8;
const _grey = 0xFF3A4052;
const _steel = 0xFFB8C4D8;

/// A number from 0 to 1 that is always the same for the same three.
double _h(int a, [int b = 0, int c = 0]) {
  var x = a * 374761393 + b * 668265263 + c * 2147483647 + 0x27D4EB2F;
  x = (x ^ (x >> 13)) * 1274126177;
  x = x ^ (x >> 16);
  return (x & 0xFFFFFF) / 0x1000000;
}

class _Pic {
  final px = Uint32List(_n * _n);

  int at(int x, int y) =>
      x < 0 || y < 0 || x >= _n || y >= _n ? 0 : px[y * _n + x];

  void dot(int x, int y, int c) {
    if (x < 0 || y < 0 || x >= _n || y >= _n) return;
    px[y * _n + x] = c;
  }

  /// Every pixel whose middle [inside] says yes to.
  void where(bool Function(double x, double y) inside, int c) {
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        if (inside(x + 0.5, y + 0.5)) px[y * _n + x] = c;
      }
    }
  }

  void disc(double cx, double cy, double r, int c) {
    if (r <= 0) return;
    where((x, y) => (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r, c);
  }

  void ring(double cx, double cy, double r, double wide, int c) {
    where((x, y) {
      final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
      return (d - r).abs() <= wide / 2;
    }, c);
  }

  /// A stroke from one point to another, [w] wide at its start and [w1]
  /// (or the same) at its end, round at both.
  void line(
    double x0,
    double y0,
    double x1,
    double y1,
    double w,
    int c, {
    double? w1,
  }) {
    final dx = x1 - x0, dy = y1 - y0, l2 = dx * dx + dy * dy;
    where((x, y) {
      final t = l2 <= 0
          ? 0.0
          : (((x - x0) * dx + (y - y0) * dy) / l2).clamp(0.0, 1.0);
      final px = x0 + dx * t - x, py = y0 + dy * t - y;
      final r = (w + ((w1 ?? w) - w) * t) / 2;
      return px * px + py * py <= r * r;
    }, c);
  }

  /// Strokes through all of [p] one after the other, as far as [part]
  /// (0..1) of their whole length.
  void path(
    List<(double, double)> p,
    double w,
    int c, {
    double part = 1,
    double? w1,
  }) {
    if (part <= 0) return;
    var whole = 0.0;
    for (var i = 1; i < p.length; i++) {
      whole += _far(p[i - 1], p[i]);
    }
    var left = whole * part.clamp(0.0, 1.0), gone = 0.0;
    for (var i = 1; i < p.length && left > 0; i++) {
      final d = _far(p[i - 1], p[i]);
      final f = d <= 0 ? 1.0 : math.min(1.0, left / d);
      final (x0, y0) = p[i - 1];
      final (x1, y1) = p[i];
      double wide(double at) =>
          w + ((w1 ?? w) - w) * (whole <= 0 ? 0 : at / whole);
      line(
        x0,
        y0,
        x0 + (x1 - x0) * f,
        y0 + (y1 - y0) * f,
        wide(gone),
        c,
        w1: wide(gone + d * f),
      );
      left -= d;
      gone += d;
    }
  }

  void poly(List<(double, double)> p, int c) {
    where((x, y) {
      var inside = false;
      for (var i = 0, j = p.length - 1; i < p.length; j = i++) {
        final (xi, yi) = p[i];
        final (xj, yj) = p[j];
        if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
          inside = !inside;
        }
      }
      return inside;
    }, c);
  }

  /// A rim of [c] round all that is painted, [wide] pixels; [ragged]: so
  /// much of its outermost pixels are left out, by chance.
  void rim(int c, {int wide = 1, double ragged = 0, int seed = 0}) {
    for (var k = 0; k < wide; k++) {
      final was = Uint32List.fromList(px);
      int old(int x, int y) =>
          x < 0 || y < 0 || x >= _n || y >= _n ? 0 : was[y * _n + x];
      for (var y = 0; y < _n; y++) {
        for (var x = 0; x < _n; x++) {
          if (was[y * _n + x] != 0) continue;
          final near =
              old(x - 1, y) != 0 ||
              old(x + 1, y) != 0 ||
              old(x, y - 1) != 0 ||
              old(x, y + 1) != 0;
          if (!near) continue;
          if (k == wide - 1 && ragged > 0 && _h(x, y, seed) < ragged) continue;
          px[y * _n + x] = c;
        }
      }
    }
  }

  /// [other] laid over this.
  void over(_Pic other) {
    for (var i = 0; i < px.length; i++) {
      if (other.px[i] != 0) px[i] = other.px[i];
    }
  }

  /// This, with [under] wherever this has nothing.
  void under(_Pic under) {
    for (var i = 0; i < px.length; i++) {
      if (px[i] == 0) px[i] = under.px[i];
    }
  }

  /// [count] single specks within [r] of a point, thinner further out.
  void specks(
    double cx,
    double cy,
    double r,
    int count,
    int seed,
    int c, {
    bool big = false,
  }) {
    for (var i = 0; i < count; i++) {
      final a = _h(i, seed, 1) * math.pi * 2;
      final d = r * math.pow(_h(i, seed, 2), 0.7);
      final x = (cx + math.cos(a) * d).floor(),
          y = (cy + math.sin(a) * d).floor();
      dot(x, y, c);
      if (big && _h(i, seed, 3) < 0.35) {
        dot(x + 1, y, c);
        dot(x, y + 1, c);
        dot(x + 1, y + 1, c);
      }
    }
  }

  /// Only [keep] (0..1) of its pixels are left, the same ones each time.
  void thin(double keep, int seed) {
    for (var i = 0; i < px.length; i++) {
      if (px[i] != 0 && _h(i, seed, 9) >= keep) px[i] = 0;
    }
  }

  /// Its pixels of colour [from] turned to [to] where [inside].
  void turn(int from, int to, bool Function(double x, double y) inside) {
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        if (px[y * _n + x] == from && inside(x + 0.5, y + 0.5)) {
          px[y * _n + x] = to;
        }
      }
    }
  }

  /// Nothing of it is left outside [inside].
  void keep(bool Function(double x, double y) inside) {
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        if (!inside(x + 0.5, y + 0.5)) px[y * _n + x] = 0;
      }
    }
  }
}

double _far((double, double) a, (double, double) b) {
  final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
  return math.sqrt(dx * dx + dy * dy);
}

double _ease(double t) {
  final c = t.clamp(0.0, 1.0);
  return 1 - (1 - c) * (1 - c);
}

/// A line from one point to another that breaks [parts] times, each
/// break up to [by] pixels to a side.
List<(double, double)> _jag(
  double x0,
  double y0,
  double x1,
  double y1,
  int parts,
  double by,
  int seed,
) {
  final dx = x1 - x0, dy = y1 - y0;
  final l = math.sqrt(dx * dx + dy * dy);
  final nx = l <= 0 ? 0.0 : -dy / l, ny = l <= 0 ? 0.0 : dx / l;
  return [
    (x0, y0),
    for (var i = 1; i < parts; i++)
      () {
        final f = i / parts;
        // (One way, then the other: a zigzag, not a wobble.)
        final side = (i.isOdd ? 1 : -1) * by * (0.5 + 0.5 * _h(i, seed, 4));
        return (x0 + dx * f + nx * side, y0 + dy * f + ny * side);
      }(),
    (x1, y1),
  ];
}

/// A drip hanging from a point: a thin run with a round drop at its end.
void _drip(_Pic p, double x, double y, double long, int c, {double wide = 2}) {
  if (long <= 0) return;
  p.line(x, y, x, y + long, wide, c);
  p.disc(x, y + long, wide * 0.5 + 0.9, c);
}

/// A four-pointed glint.
void _glint(_Pic p, double cx, double cy, double tall, double wide, int c) {
  if (tall <= 0) return;
  p.poly([
    (cx, cy - tall),
    (cx + 1.6, cy - 1.6),
    (cx + wide, cy),
    (cx + 1.6, cy + 1.6),
    (cx, cy + tall),
    (cx - 1.6, cy + 1.6),
    (cx - wide, cy),
    (cx - 1.6, cy - 1.6),
  ], c);
}

// ---------------------------------------------------------------------------
// spray: a fat sprayed bar and a dot, lime on a black undercoat, that runs.

_Pic _spray(int k) {
  final paint = _Pic();
  // The bar comes down in three goes of the can, then the dot.
  final f = math.min(1.0, (k + 1) / 3);
  paint.line(35, 7, 35 - 4 * f, 7 + 31 * f, 12, _lime, w1: 12 - 5.5 * f);
  if (k >= 2) paint.disc(29.5, 49.5, k == 2 ? 3.2 : 5.2, _lime);
  // It runs.
  final run = _ease((k - 3) / 10);
  if (k >= 3) {
    _drip(paint, 37.5, 26, 15 * run, _lime, wide: 2.4);
    _drip(paint, 32.5, 37, 6 * run, _lime);
    _drip(paint, 28.5, 53, 8.5 * _ease((k - 5) / 10), _lime);
    _drip(paint, 39.5, 12, 7 * _ease((k - 6) / 9), _lime);
  }
  // A paler streak down its left, a darker side, the wet shine on the dot.
  paint.turn(_lime, 0xFFEFFFA8, (x, y) {
    final mid = 35 - 4 * (y - 7) / 31;
    return y < 33 && x > mid - 4.4 && x < mid - 2.2 && y > 6;
  });
  paint.turn(_lime, _limeDark, (x, y) {
    final mid = 35 - 4 * (y - 7) / 31;
    return y < 40 && x > mid + 2.6 + (y < 20 ? 1.2 : 0);
  });
  paint.turn(
    _lime,
    0xFFEFFFA8,
    (x, y) => (x - 28).abs() < 1.2 && (y - 48).abs() < 1.2,
  );
  // The black undercoat, ragged at its edge.
  final all = _Pic()..over(paint);
  all.rim(_ink, wide: 3, ragged: 0.45, seed: 3);
  // The mist of the can: first thick round the nozzle, then only what stuck.
  final mist = _Pic();
  if (k < 3) {
    mist.specks(35 - 4 * f, 7 + 31 * f, 13, 70, 11 + k, _lime);
    mist.specks(35, 14, 16, 30, 40 + k, _ink, big: true);
  }
  mist.specks(33, 26, 24, k < 3 ? 26 : 38, 5, _ink, big: true);
  mist.specks(32, 28, 26, k < 2 ? 8 : 22, 6, _lime);
  all.under(mist);
  return all;
}

// ---------------------------------------------------------------------------
// eye: a slit snaps open, the pupil tightens and finds you.

_Pic _eyeOf({
  required double open,
  required double lookX,
  required double lookY,
  required double pupil,
  double tear = 0,
  bool veins = true,
  bool lashesDown = false,
}) {
  const cx = 32.0, cy = 29.0, half = 27.0;
  bool lens(double x, double y, double h) {
    final u = (x - cx) / half;
    if (u.abs() >= 1) return false;
    final reach = h * (1 - u * u);
    // (The upper lid arches more than the lower one.)
    return y - cy <= reach * 0.8 && cy - y <= reach * 1.15;
  }

  final p = _Pic();
  final h = open;
  if (h > 1.2) {
    p.where((x, y) => lens(x, y, h), _bone);
    // The shade the lid throws.
    p.turn(_bone, 0xFFC9BFA4, (x, y) => !lens(x, y + 2.6, h));
    if (veins) {
      for (final (i, (x0, y0, x1, y1)) in const [
        (8.0, 29.0, 19.0, 25.0),
        (9.0, 30.0, 18.0, 33.0),
        (56.0, 29.0, 46.0, 26.0),
        (55.0, 30.0, 47.0, 34.0),
      ].indexed) {
        final v = _Pic()..path(_jag(x0, y0, x1, y1, 3, 1.4, 20 + i), 1, _red);
        v.keep((x, y) => lens(x, y, h));
        p.over(v);
      }
    }
    final ix = cx + lookX, iy = cy + lookY;
    final ball = _Pic()
      ..disc(ix, iy, 9.5, 0xFF4E7A0A)
      ..disc(ix, iy, 7.6, 0xFFB7E61E)
      ..disc(ix, iy, pupil, _ink)
      ..disc(ix - 3.2, iy - 3.4, 1.7, _white);
    ball.keep((x, y) => lens(x, y, h));
    p.over(ball);
  } else {
    // Shut: a dark seam.
    p.line(cx - half + 2, cy + 1, cx + half - 2, cy + 1, 2.4, _ink);
  }
  // The lids, and the lashes: thorns.
  p.rim(_ink, wide: 3);
  final lash = _Pic();
  for (var i = 0; i < 6; i++) {
    final u = -0.82 + i * 0.328;
    final x = cx + u * half;
    final top = lashesDown
        ? cy + 2 + (1 - u * u) * 1.5
        : cy - math.max(h, 1.0) * (1 - u * u) * 1.15 - 2;
    final lean = u * 5;
    final long = (lashesDown ? 6.5 : 7.5) * (0.75 + 0.25 * _h(i, 77));
    lash.line(
      x,
      top,
      x + lean,
      lashesDown ? top + long : top - long,
      3,
      _ink,
      w1: 0.8,
    );
  }
  p.under(lash);
  if (tear > 0) {
    _drip(p, 15.5, cy + math.max(h, 1.0) * 0.45 + 2, tear, _ink, wide: 2.4);
    _drip(p, 44.5, cy + math.max(h, 1.0) * 0.5 + 2, tear * 0.55, _ink);
  }
  // (A pale hairline round the ink: it is seen in the dark too.)
  p.rim(0xFFA79CC4, wide: 1);
  return p;
}

_Pic _eye(int k) {
  const opens = [1.0, 9.0, 19.0, 15.0, 16.0];
  const looks = [
    (0.0, 0.0), (0.0, 0.0), (0.0, -1.0), (0.0, 0.0), (-7.0, 0.0), //
    (-7.0, 0.0), (7.0, 1.0), (7.0, 1.0), (0.0, 3.0),
  ];
  final open = k < opens.length ? opens[k] : 16.0 + (k % 6 == 0 ? -1 : 0);
  final (lx, ly) = k < looks.length ? looks[k] : (0.0, 3.0);
  // Wide at first, a pinprick once it has found you.
  final pupil = k < 3
      ? 6.0
      : k < 8
      ? 4.0
      : k < 10
      ? 2.6
      : 1.8 + (k.isEven ? 0.5 : 0);
  return _eyeOf(
    open: open,
    lookX: lx + (k >= 10 && k % 3 == 0 ? 1 : 0),
    lookY: ly,
    pupil: pupil,
    tear: 12 * _ease((k - 9) / 9),
  );
}

// lost_blink: it looks about for you, finds nothing, and the lid comes down.
_Pic _lostBlink(int k) {
  const looks = [-7.0, -7.0, -7.0, 7.0, 7.0, 7.0, 0.0, 0.0];
  if (k < 8) {
    return _eyeOf(
      // (It comes open looking already.)
      open: k >= 6 ? 12 : const [8.0, 13.0, 15.0][math.min(k, 2)],
      lookX: looks[k],
      lookY: k >= 6 ? 4 : 0,
      pupil: 4.5,
      veins: false,
    );
  }
  if (k == 8) {
    return _eyeOf(open: 6, lookX: 0, lookY: 4, pupil: 4.5, veins: false);
  }
  // Shut, the lashes hanging; a last drop lets go.
  final p = _eyeOf(open: 0, lookX: 0, lookY: 0, pupil: 0, lashesDown: true);
  final fall = (k - 9) * 2.6;
  if (fall < 22) p.disc(32, 40 + fall, 1.8, _ink);
  return p;
}

// ---------------------------------------------------------------------------
// scratch: a jagged stroke gouged down through the air, and a small cross.

const _gouge = [(41.0, 4.0), (27.0, 21.0), (38.0, 23.0), (24.0, 43.0)];

_Pic _scratch(int k) {
  final cut = math.min(1.0, (k + 1) / 3);
  final p = _Pic();
  // The raw red under, the pale cut in it.
  p.path(_gouge, 9.5, _red, part: cut, w1: 4.5);
  final f = math.min(1.0, (k - 2) / 2);
  if (k >= 3) {
    p.line(19, 50, 19 + 9 * f, 50 + 8 * f, 4, _red);
    if (k >= 4) p.line(28, 50, 28 - 9 * f, 50 + 8 * f, 4, _red);
  }
  final core = _Pic()..path(_gouge, 4.4, _bone, part: cut, w1: 1.8);
  if (k >= 3) {
    core.line(19, 50, 19 + 9 * f, 50 + 8 * f, 1.5, _bone);
    if (k >= 4) core.line(28, 50, 28 - 9 * f, 50 + 8 * f, 1.5, _bone);
  }
  p.over(core);
  // A glint runs down the cut once.
  final g = (k - 7) / 5;
  if (g >= 0 && g <= 1) {
    p.turn(_bone, _white, (x, y) => (y - (4 + 40 * g)).abs() < 5);
    p.turn(_red, _orange, (x, y) => (y - (4 + 40 * g)).abs() < 5);
  }
  p.rim(_ink, wide: 2);
  // What is cut out flies off and falls.
  final chips = _Pic();
  for (var i = 0; i < 11; i++) {
    final born = (i % 4) * 0.8;
    final t = k - born;
    if (t < 0 || t > 9) continue;
    final (sx, sy) = _gouge[i % _gouge.length];
    final vx = (_h(i, 31) - 0.35) * 5.5, vy = -2.2 - _h(i, 32) * 2.5;
    final x = sx + vx * t, y = sy + vy * t + 0.42 * t * t;
    final c = i % 3 == 0 ? _bone : (i % 3 == 1 ? _red : _ink);
    chips.dot(x.floor(), y.floor(), c);
    if (i.isEven) chips.dot(x.floor() + 1, y.floor(), c);
    if (i % 4 == 0) chips.dot(x.floor(), y.floor() + 1, c);
  }
  p.under(chips);
  return p;
}

// ---------------------------------------------------------------------------
// flash: a flashbulb goes off, and a hard glint is burnt in where it was.

_Pic _flash(int k) {
  const cx = 32.0, cy = 31.0;
  final p = _Pic();
  if (k == 0) {
    // The bulb: everything white, rays to the corners.
    p.disc(cx, cy, 15, _white);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + 0.2;
      final r = i.isEven ? 31.0 : 22.0;
      p.line(
        cx,
        cy,
        cx + math.cos(a) * r,
        cy + math.sin(a) * r,
        7,
        _white,
        w1: 1,
      );
    }
    p.rim(_cyan, wide: 1);
    return p;
  }
  if (k == 1) {
    p.disc(cx, cy, 25, _white);
    p.ring(cx, cy, 28, 3, _cyan);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + 0.2;
      p.line(
        cx + math.cos(a) * 24,
        cy + math.sin(a) * 24,
        cx + math.cos(a) * 31,
        cy + math.sin(a) * 31,
        3,
        _white,
        w1: 1,
      );
    }
    return p;
  }
  // What it leaves in your eye: a dark blot, thinning at its edge.
  final blot = _Pic();
  final shrink = k < 5 ? 0.0 : math.min(4.0, (k - 5) * 0.5);
  blot.disc(cx, cy, 19 - shrink, _violet);
  blot.disc(cx, cy, 14.5 - shrink, _plum);
  blot.turn(_violet, 0, (x, y) => _h(x.floor(), y.floor(), 55) < 0.38);
  if (k == 2) blot.ring(cx, cy, 27, 2.4, _white);
  if (k == 3) {
    final r = _Pic()..ring(cx, cy, 30, 1.6, _cyan);
    r.thin(0.5, 8);
    blot.under(r);
  }
  p.over(blot);
  // The glint: tall and thin, it flickers between two sizes.
  final big = k < 4 || k % 4 < 2;
  final tall = k == 2 ? 30.0 : (big ? 25.0 : 21.0);
  final wide = k == 2 ? 17.0 : (big ? 12.0 : 9.0);
  final g = _Pic();
  _glint(g, cx, cy, tall, wide, _white);
  g.rim(_cyan, wide: 1);
  final core = _Pic();
  _glint(core, cx, cy, tall * 0.42, wide * 0.42, _yellow);
  core.disc(cx, cy, 2.2, _ink);
  g.over(core);
  p.over(g);
  // Square sparks round it, a few at a time.
  for (var i = 0; i < 6; i++) {
    if ((k + i) % 3 != 0) continue;
    final a = _h(i, 60) * math.pi * 2, d = 17 + _h(i, 61) * 11;
    final x = (cx + math.cos(a) * d).floor(),
        y = (cy + math.sin(a) * d).floor();
    for (var j = 0; j < 4; j++) {
      p.dot(x + j % 2, y + j ~/ 2, i.isEven ? _white : _cyan);
    }
  }
  return p;
}

// ---------------------------------------------------------------------------
// stitched: a needle sews a bar of crosses on a patch, and a button under it.

_Pic _stitched(int k) {
  final p = _Pic();
  // The patch: dark cloth, its weave showing, frayed at the edge.
  p.poly(const [
    (19, 2), (46, 4), (47, 44), (17, 42), //
  ], _plum);
  p.turn(_plum, _plumLight, (x, y) => (x.floor() + y.floor() * 2) % 5 == 0);
  p.rim(_ink, wide: 2, ragged: 0.5, seed: 21);
  // Crosses, top to bottom, one each frame.
  const ys = [9.0, 19.0, 29.0, 38.0];
  final thread = _Pic();
  for (var i = 0; i < ys.length; i++) {
    if (k < i) break;
    final y = ys[i];
    final lean = (i.isEven ? 1 : -1) * 0.8;
    thread.line(27.5 + lean, y - 4, 36.5 + lean, y + 4, 2.6, _bone);
    if (k > i) {
      thread.line(36.5 + lean, y - 4, 27.5 + lean, y + 4, 2.6, _bone);
    }
  }
  thread.rim(_ink, wide: 1);
  p.over(thread);
  // The button.
  if (k >= 4) {
    final b = _Pic()
      ..disc(32, 53.5, k == 4 ? 7.8 : 6.6, _red)
      ..disc(32, 53.5, k == 4 ? 5.6 : 4.6, 0xFFF03A4E);
    b.disc(30.2, 51.7, 1.1, _ink);
    b.disc(33.8, 51.7, 1.1, _ink);
    b.disc(30.2, 55.3, 1.1, _ink);
    b.disc(33.8, 55.3, 1.1, _ink);
    if (k >= 6) {
      b.line(30.2, 51.7, 33.8, 55.3, 1.2, _bone);
      b.line(33.8, 51.7, 30.2, 55.3, 1.2, _bone);
    }
    b.rim(_ink, wide: 2);
    p.over(b);
  }
  // The needle, at the stitch it is making; then it is gone.
  if (k < 6) {
    final (nx, ny) = k < 4 ? (38.0, ys[k] + 3) : (36.0, 52.0);
    final n = _Pic()..line(nx, ny, nx + 15, ny - 14, 2.2, _steel, w1: 0.8);
    n.rim(_ink, wide: 1);
    p.over(n);
    p.path([(nx + 2, ny - 2), (nx + 7, ny + 4), (nx + 4, ny + 9)], 1.1, _bone);
  } else {
    // The loose end hangs from the last cross and swings.
    final sway = const [0.0, 1.5, 2.5, 1.5, 0.0, -1.5, -2.5, -1.5][k % 8];
    final t = _Pic()
      ..path([(37.5, 42), (39 + sway * 0.4, 48), (41 + sway, 57)], 1.3, _bone);
    t.rim(_ink, wide: 1);
    p.under(t);
  }
  return p;
}

// ---------------------------------------------------------------------------
// cracked: the air breaks like a pane, a star of cracks, and a piece drops out.

const _crackAt = (31.0, 30.0);
const _crackTo = [
  (-1.45, 29.0), (-0.72, 26.0), (-0.1, 30.0), (0.62, 24.0), //
  (1.35, 31.0), (2.1, 25.0), (2.85, 29.0), (3.75, 24.0),
];

(double, double) _crackEnd(int i, [double part = 1]) {
  final (a, r) = _crackTo[i % _crackTo.length];
  return (
    _crackAt.$1 + math.cos(a) * r * part,
    _crackAt.$2 + math.sin(a) * r * part,
  );
}

_Pic _cracked(int k) {
  final (cx, cy) = _crackAt;
  final grow = math.min(1.0, (k + 1) / 3);
  const glass = 0xFFBFEFFF;
  final p = _Pic();
  // The panes between the cracks catch the light, every other one.
  if (k >= 1) {
    for (var i = 0; i < _crackTo.length; i += 2) {
      final pane = _Pic()
        ..poly([
          (cx, cy),
          _crackEnd(i, grow * 0.62),
          _crackEnd(i + 1, grow * 0.62),
        ], glass);
      // (Glass: half of it is not there.)
      pane.turn(glass, 0, (x, y) => (x.floor() + y.floor()).isEven);
      p.over(pane);
    }
  }
  final lines = _Pic();
  for (var i = 0; i < _crackTo.length; i++) {
    final (ex, ey) = _crackEnd(i);
    lines.path(
      _jag(cx, cy, ex, ey, 3, 1.5, 90 + i),
      2.6,
      _white,
      part: grow,
      w1: 1,
    );
    // The web between them.
    if (k >= 2) {
      final (ax, ay) = _crackEnd(i, 0.36);
      final (bx, by) = _crackEnd(i + 1, 0.4);
      lines.line(ax, ay, bx, by, 1.2, _white);
    }
    if (k >= 3 && i.isEven) {
      final (ax, ay) = _crackEnd(i, 0.7);
      final (bx, by) = _crackEnd(i + 1, 0.66);
      lines.line(ax, ay, bx, by, 1.2, _cyan);
    }
  }
  lines.rim(_ink, wide: 1);
  p.over(lines);
  // Where it was struck.
  p.disc(cx, cy, k == 0 ? 6.5 : 3.2, _white);
  if (k == 0) p.ring(cx, cy, 11, 2, _cyan);
  // One piece works loose, drops and turns; the hole it leaves is black.
  if (k >= 5) {
    final hole = [(cx, cy), _crackEnd(4, 0.66), _crackEnd(5, 0.62)];
    p.over(_Pic()..poly(hole, _ink));
    final t = (k - 5).toDouble();
    final fall = 0.55 * t * t, turn = t * 0.28;
    final mx = (hole[0].$1 + hole[1].$1 + hole[2].$1) / 3;
    final my = (hole[0].$2 + hole[1].$2 + hole[2].$2) / 3;
    if (my + fall < _n + 6) {
      final c = math.cos(turn), s = math.sin(turn);
      final shard = _Pic()
        ..poly([
          for (final (x, y) in hole)
            (
              mx + (x - mx) * c - (y - my) * s - t * 0.7,
              my + (x - mx) * s + (y - my) * c + fall + 1,
            ),
        ], glass);
      shard.rim(_white, wide: 1);
      shard.rim(_ink, wide: 1);
      p.over(shard);
    }
  }
  // A glint crosses it.
  final g = (k - 8) / 4;
  if (g >= 0 && g <= 1) {
    p.turn(glass, _white, (x, y) => ((x + y) - (20 + 90 * g)).abs() < 7);
  }
  return p;
}

// ---------------------------------------------------------------------------
// crown: three thorns sprayed in gold through a stencil; the gold runs.

_Pic _crown(int k) {
  final paint = _Pic();
  paint.poly(const [
    (12, 40), (9, 17), (20, 29), (25, 9), (31.5, 27), (38, 4), (43, 28), //
    (55, 14), (52, 40),
  ], _gold);
  paint.where((x, y) => x >= 12 && x <= 52 && y >= 39 && y <= 46, _gold);
  // The can goes across: what it has not reached is not there yet.
  final reach = 12 + (k + 1) * 15.0;
  paint.keep((x, y) => x < reach + (_h(y.floor(), 70) - 0.5) * 5);
  final run = _ease((k - 3) / 10);
  if (k >= 3) {
    _drip(paint, 17.5, 45, 11 * run, _gold, wide: 2.4);
    _drip(paint, 31.5, 45, 16 * run, _gold, wide: 2.6);
    _drip(paint, 40.5, 45, 6 * _ease((k - 5) / 9), _gold);
    _drip(paint, 48.5, 45, 9 * _ease((k - 4) / 10), _gold);
  }
  // Light from the left, a dark band with three stones in it.
  paint.turn(_gold, _goldDark, (x, y) => y >= 41 && y <= 43.5);
  paint.turn(_gold, 0xFFFFE98A, (x, y) {
    if (y >= 39) return y < 40.5;
    return (x > 10 && x < 13.5) ||
        (x > 24 && x < 27 && y < 26) ||
        (x > 36.5 && x < 39.5 && y < 26);
  });
  paint.turn(
    _goldDark,
    _magenta,
    (x, y) => (x - 22).abs() < 2 || (x - 32).abs() < 2 || (x - 42).abs() < 2,
  );
  final all = _Pic()..over(paint);
  all.rim(_ink, wide: 3, ragged: 0.45, seed: 13);
  final mist = _Pic();
  if (k < 3) {
    mist.specks(reach.clamp(12, 52).toDouble(), 26, 12, 60, 30 + k, _gold);
  }
  mist.specks(32, 28, 28, 34, 15, _ink, big: true);
  mist.specks(32, 26, 28, 18, 16, _gold);
  all.under(mist);
  // The tips light up, one after the other.
  for (final (i, (x, y)) in const [
    (9.0, 16.0), (25.0, 8.0), (38.0, 4.0), (55.0, 13.0), //
  ].indexed) {
    final t = k - 3 - i;
    if (t < 0 || t > 3) continue;
    _glint(all, x, y + 1, t == 1 ? 8 : 5, t == 1 ? 6 : 3.5, _white);
  }
  return all;
}

// ---------------------------------------------------------------------------
// record: a record going round is stopped dead; the needle skids across it.

_Pic _record(int k) {
  const cx = 32.0, cy = 31.0;
  final p = _Pic();
  p.disc(cx, cy, 26, _ink);
  for (final r in const [23.0, 19.5, 16.0, 12.5]) {
    p.ring(cx, cy, r, 1, _grey);
  }
  // The light on it shows how it turns: round fast, then jerked back, still.
  const turns = [0.0, 1.1, 2.2, 3.3, 2.5, 2.7, 2.6];
  final a = turns[math.min(k, turns.length - 1)];
  for (final side in const [0.0, math.pi]) {
    final b = a + side;
    final shine = _Pic()
      ..poly([
        (cx, cy),
        (cx + math.cos(b - 0.22) * 25, cy + math.sin(b - 0.22) * 25),
        (cx + math.cos(b + 0.22) * 25, cy + math.sin(b + 0.22) * 25),
      ], _steel);
    shine.turn(_steel, 0, (x, y) => (x.floor() + y.floor()).isEven);
    shine.keep((x, y) => (x - cx) * (x - cx) + (y - cy) * (y - cy) > 81);
    p.over(shine);
  }
  // The label, with a mark on it that turns too.
  p.disc(cx, cy, 9, _magenta);
  p.disc(cx + math.cos(a) * 5, cy + math.sin(a) * 5, 2.2, _yellow);
  p.disc(cx, cy, 1.8, _ink);
  p.rim(_bone, wide: 1);
  p.rim(_ink, wide: 1);
  // The skid: a jagged pale cut from the rim in, as the needle jumps.
  if (k >= 4) {
    final skid = _Pic()
      ..path(
        const [(55, 9), (44, 16), (48, 21), (38, 24), (42, 29), (34, 31)],
        3.4,
        _white,
        part: math.min(1.0, (k - 3) / 2),
        w1: 1.6,
      );
    skid.rim(_cyan, wide: 1);
    p.over(skid);
    // Sparks where the needle is.
    if (k < 9) {
      final (sx, sy) = k == 4 ? (46.0, 19.0) : (35.0, 31.0);
      p.specks(sx, sy, 9, 14, 80 + k, k.isEven ? _yellow : _white, big: true);
    }
  }
  // The arm of the player, its head on the record.
  final arm = _Pic();
  final (hx, hy) = k < 4
      ? (53.0, 12.0)
      : (k == 4 ? (46.0, 19.0) : (36.0, 30.0));
  arm.line(62, 2, hx, hy, 2.6, _steel);
  arm.disc(hx, hy, 2.6, _bone);
  arm.rim(_ink, wide: 1);
  p.over(arm);
  return p;
}

// ---------------------------------------------------------------------------
// tear: the air is torn open like paper, and what is behind it looks out.

_Pic _tear(int k) {
  final open = const [2.0, 8.0, 15.0, 12.5, 13.0][math.min(k, 4)];
  // The rip runs top to bottom, jagged on both sides.
  // (Big teeth down both sides, and a point at each end.)
  double bow(double y) {
    final end = math.min(1.0, math.min(y - 3, 59 - y) / 9);
    final tooth = ((y + 2) % 10 - 5).abs() / 5;
    return open * math.max(0.0, end) * (0.6 + 0.4 * tooth);
  }

  double left(double y) => 30 - bow(y) + (y - 31) * 0.12;
  double right(double y) => 34 + bow(y + 5) + (y - 31) * 0.12;
  bool inside(double x, double y) =>
      y > 3 && y < 59 && x > left(y) && x < right(y);
  final p = _Pic();
  p.where(inside, _magenta);
  // Behind the paper: hot colour, darker at the rims, a pale bar and a dot.
  p.turn(
    _magenta,
    _redDark,
    (x, y) => !inside(x - 2.2, y) || !inside(x + 2.2, y),
  );
  if (k >= 2) {
    final m = _Pic()
      ..line(32, 13, 32, 34, 6.5, _yellow, w1: 4)
      ..disc(32, 44, 3.6, _yellow);
    m.keep(inside);
    p.over(m);
  }
  // The paper's torn edge, curling back pale, and its shadow.
  p.rim(_bone, wide: 2, ragged: 0.3, seed: 44);
  p.rim(_ink, wide: 1);
  // Scraps come away.
  for (var i = 0; i < 7; i++) {
    final t = k - i * 0.5;
    if (t < 0 || t > 10) continue;
    final side = i.isEven ? -1 : 1;
    final x = 32 + side * (open + 3 + t * 1.6),
        y = 8 + i * 7.0 + 0.3 * t * t - t;
    p.dot(x.floor(), y.floor(), _bone);
    p.dot(x.floor() + 1, y.floor(), _bone);
    p.dot(x.floor(), y.floor() + 1, i % 3 == 0 ? _ink : _bone);
  }
  return p;
}

// ---------------------------------------------------------------------------
// static: a small television comes on over them: a line, snow, then a bar
// and a dot in green on its screen, and the picture slips.

_Pic _static(int k) {
  final p = _Pic();
  if (k == 0) {
    // The line a tube comes on with.
    p.line(12, 31, 52, 31, 3, _white);
    p.rim(_cyan, wide: 1);
    p.rim(_ink, wide: 1);
    return p;
  }
  bool screen(double x, double y) {
    if (x < 12 || x > 52 || y < 14 || y > 48) return false;
    // (Its corners are round.)
    final cx = x < 16 ? 16.0 : (x > 48 ? 48.0 : x);
    final cy = y < 18 ? 18.0 : (y > 44 ? 44.0 : y);
    return (x - cx) * (x - cx) + (y - cy) * (y - cy) <= 16;
  }

  const dark = 0xFF06200E, green = 0xFF5CFF5A, dim = 0xFF1C7A2A;
  if (k < 4) {
    // Snow: another every frame, and a pale band rolling down it.
    p.where(screen, _grey);
    for (var y = 14; y < 49; y += 2) {
      for (var x = 12; x < 53; x += 2) {
        final v = _h(x, y, 200 + k);
        final band = ((y - 14 - k * 11) % 35) < 6;
        final c = v < (band ? 0.7 : 0.4) ? _white : (v < 0.75 ? _grey : _ink);
        for (var j = 0; j < 4; j++) {
          if (screen(x + j % 2 + 0.5, y + j ~/ 2 + 0.5)) {
            p.dot(x + j % 2, y + j ~/ 2, c);
          }
        }
      }
    }
  } else {
    p.where(screen, dark);
    final m = _Pic()
      ..line(32, 19, 32, 34, 8, green, w1: 5)
      ..disc(32, 42.5, 3.8, green);
    // The picture slips sideways now and then, a band of it.
    final slip = k % 5 == 0 ? 5 : (k % 5 == 1 ? -2 : 0);
    final top = 18 + (k * 7) % 20;
    final moved = _Pic();
    for (var y = 0; y < _n; y++) {
      final by = y >= top && y < top + 9 ? slip : 0;
      for (var x = 0; x < _n; x++) {
        final c = m.at(x - by, y);
        if (c != 0) moved.dot(x, y, c);
      }
    }
    moved.keep(screen);
    p.over(moved);
    // Its lines.
    p.turn(green, dim, (x, y) => y.floor().isOdd);
    p.turn(dark, 0xFF0C3A18, (x, y) => y.floor().isOdd);
    if (k == 4) p.turn(dark, dim, (x, y) => true);
  }
  // The set: a bezel, two feet and two feelers.
  p.rim(_steel, wide: 2);
  p.line(20, 52, 18, 56, 2.4, _steel);
  p.line(44, 52, 46, 56, 2.4, _steel);
  p.line(28, 11, 20, 2, 1.6, _steel);
  p.line(36, 11, 45, 3, 1.6, _steel);
  p.disc(20, 2.5, 1.6, _magenta);
  p.disc(45, 3.5, 1.6, _magenta);
  p.rim(_ink, wide: 2);
  return p;
}

// ---------------------------------------------------------------------------
// ink: a blot of ink lands in the air, the same on both sides, with two
// pale holes in it that look at you; it runs.

_Pic _inkBlot(int k) {
  const cx = 32.0;
  final grow = const [0.35, 0.75, 1.12, 0.96, 1.0][math.min(k, 4)];
  final p = _Pic();
  const lobes = [
    (0.0, 26.0, 11.0), (9.0, 18.0, 8.0), (15.0, 28.0, 7.5), //
    (8.0, 37.0, 8.0), (19.0, 14.0, 4.5), (22.0, 36.0, 4.0), (0.0, 40.0, 6.0),
    (3.0, 12.0, 5.0),
  ];
  for (final (dx, y, r) in lobes) {
    for (final side in const [-1, 1]) {
      p.disc(cx + side * dx * grow, 27 + (y - 27) * grow, r * grow, _ink);
    }
  }
  // What it threw off as it landed.
  for (var i = 0; i < 9; i++) {
    final a = _h(i, 210) * math.pi,
        d = (13 + _h(i, 211) * 15) * math.min(1.0, (k + 1) / 2);
    for (final side in const [-1, 1]) {
      p.disc(
        cx + side * math.cos(a - 1.57) * d,
        26 - math.sin(a - 1.57).abs() * d * 0.2 + (_h(i, 212) - 0.5) * 34,
        1.1 + _h(i, 213),
        _ink,
      );
    }
  }
  final run = _ease((k - 4) / 10);
  if (k >= 4) {
    for (final side in const [-1, 1]) {
      _drip(p, cx + side * 8.5, 42, 12 * run, _ink, wide: 2.4);
      _drip(p, cx + side * 21.5, 37, 7 * run, _ink);
    }
    _drip(p, cx, 44, 15 * _ease((k - 6) / 9), _ink, wide: 2.6);
  }
  // A dull shine, and a pale hairline: it is seen in the dark too.
  p.turn(
    _ink,
    _violet,
    (x, y) => ((x - cx).abs() - 9).abs() < 1.3 && y > 13 && y < 19 && k >= 2,
  );
  p.rim(_violet, wide: 1);
  p.rim(0xFFA79CC4, wide: 1);
  // The holes: narrow at first, then wide, and something in them.
  if (k >= 2) {
    final wide = k < 4 ? 1.6 : (k % 7 == 6 ? 1.0 : 4.2);
    for (final side in const [-1, 1]) {
      final ex = cx + side * 8.0;
      p.where((x, y) {
        final u = (x - ex) / 5.2, v = (y - 27) / wide;
        return u * u + v * v <= 1;
      }, _lime);
      if (wide > 3) p.disc(ex + (k >= 8 ? 0 : side * -1.5), 27.5, 1.5, _ink);
    }
  }
  return p;
}

// ---------------------------------------------------------------------------
// keyhole: a brass plate with a keyhole; an eye comes to it and looks out.

_Pic _keyhole(int k) {
  const cx = 32.0;
  final p = _Pic();
  p.where((x, y) {
    final u = (x - cx) / 17, v = (y - 30) / 26;
    return u * u + v * v <= 1;
  }, _gold);
  p.turn(_gold, 0xFFFFE98A, (x, y) => x < 22 + (y - 30).abs() * 0.1 && x > 18);
  p.turn(_gold, _goldDark, (x, y) => x > 43);
  for (final y in const [9.0, 51.0]) {
    p.disc(cx, y, 2.2, _goldDark);
    p.line(cx - 1.5, y - 1, cx + 1.5, y + 1, 1, _ink);
  }
  // The hole.
  bool hole(double x, double y) {
    final dx = x - cx, dy = y - 24;
    if (dx * dx + dy * dy <= 64) return true;
    return y > 24 && y < 45 && dx.abs() < 2.5 + (y - 24) * 0.19;
  }

  p.where(hole, _ink);
  // The eye behind it: comes up to it, looks one way and the other, at you.
  if (k >= 3) {
    const looks = [0.0, 0.0, -3.5, -3.5, 3.5, 3.5, 0.0];
    final lx = looks[math.min(k - 3, looks.length - 1)];
    final shut = k == 11;
    final eye = _Pic();
    if (shut) {
      eye.line(cx - 6, 24.5, cx + 6, 24.5, 1.6, 0xFF8A7A5A);
    } else {
      final near = k == 3 ? 0.6 : 1.0;
      eye
        ..disc(cx, 24, 7.2 * near, _bone)
        ..disc(cx + lx, 24 + (k >= 9 ? 1.5 : 0), 4.4 * near, 0xFFB7E61E)
        ..disc(
          cx + lx,
          24 + (k >= 9 ? 1.5 : 0),
          (k >= 9 ? 1.4 : 2.4) * near,
          _ink,
        );
      if (k > 3) eye.disc(cx + lx - 1.8, 22.4, 1, _white);
    }
    eye.keep(hole);
    p.over(eye);
  }
  p.rim(_ink, wide: 2);
  p.rim(0xFFA79CC4, wide: 1);
  // The plate catches the light as it comes.
  if (k < 3) _glint(p, 22 + k * 7.0, 14 + k * 4.0, 8, 5, _white);
  return p;
}

// ---------------------------------------------------------------------------
// moth: a pale moth comes up, spreads its wings, and the spots on them are
// eyes.

_Pic _moth(int k) {
  const cx = 32.0;
  final span =
      const [0.15, 0.6, 1.0, 0.72, 1.0, 0.86][math.min(k, 5)] -
      (k > 5 && k.isOdd ? 0.1 : 0);
  final dy = const [9.0, 5.0, 1.0, 0.0][math.min(k, 3)] + 28;
  const dust = 0xFFD8CDB0, dustDark = 0xFF8E8468;
  final p = _Pic();
  for (final side in const [-1, 1]) {
    (double, double) at(double x, double y) => (cx + side * x * span, dy + y);
    final wings = _Pic()
      ..poly([at(1, -3), at(23, -21), at(29, -7), at(17, 5), at(1, 4)], dust)
      ..poly([at(1, 3), at(16, 5), at(19, 17), at(9, 22), at(1, 10)], dustDark);
    // Their edges are ragged, the veins dark.
    wings.line(
      at(1, -1).$1,
      at(1, -1).$2,
      at(25, -15).$1,
      at(25, -15).$2,
      1,
      dustDark,
    );
    wings.line(
      at(1, 0).$1,
      at(1, 0).$2,
      at(24, -5).$1,
      at(24, -5).$2,
      1,
      dustDark,
    );
    // The spot: a ring; then an eye in it.
    if (span > 0.5) {
      final (sx, sy) = at(17, -9);
      wings
        ..disc(sx, sy, 5.4 * math.min(1.0, span + 0.1), _ink)
        ..disc(sx, sy, 3.9 * span, k >= 5 ? _bone : _orange);
      if (k >= 5) {
        wings
          ..disc(sx - side * 0.5, sy + 0.8, 2.1, _red)
          ..disc(sx - side * 0.5, sy + 0.8, k % 6 == 5 ? 1.6 : 0.9, _ink);
      }
      final (lx, ly) = at(10, 12);
      wings.disc(lx, ly, 2.2, _ink);
      wings.disc(lx, ly, 1.1, _orange);
    }
    p.over(wings);
  }
  // The body and its feelers.
  p.line(cx, dy - 7, cx, dy + 12, 5, _plum, w1: 2.4);
  p.disc(cx, dy - 8, 3, _plum);
  p.disc(cx - 1.4, dy - 8.6, 0.9, _red);
  p.disc(cx + 1.4, dy - 8.6, 0.9, _red);
  for (final side in const [-1, 1]) {
    p.path(
      [
        (cx + side, dy - 10),
        (cx + side * 5, dy - 17),
        (cx + side * 9, dy - 18),
      ],
      1.1,
      _plum,
    );
  }
  p.rim(_ink, wide: 2);
  p.rim(0xFFA79CC4, wide: 1);
  // Dust comes off its wings and falls.
  for (var i = 0; i < 12; i++) {
    final t = k - 2 - (i % 5);
    if (t < 0 || t > 8) continue;
    final x = cx + (_h(i, 220) - 0.5) * 50,
        y = dy + 6 + _h(i, 221) * 10 + t * 2.4;
    p.dot(x.floor(), y.floor(), i.isEven ? dust : _white);
  }
  return p;
}

// ---------------------------------------------------------------------------
// lost_smear: a sprayed squiggle that goes nowhere, runs, and wears away.

_Pic _lostSmear(int k) {
  final paint = _Pic();
  final pts = [
    for (var i = 0; i <= 12; i++)
      (12.0 + i * 3.4, 22 + math.sin(i * 1.05) * 7 + i * 0.3),
  ];
  paint.path(pts, 6.5, _steel, part: (k + 1) / 3, w1: 4);
  final run = _ease((k - 2) / 9);
  if (k >= 2) {
    _drip(paint, 18.5, 26, 20 * run, _steel, wide: 2.2);
    _drip(paint, 31.5, 25, 27 * run, _steel, wide: 2.4);
    _drip(paint, 44.5, 27, 15 * run, _steel);
  }
  final all = _Pic()..over(paint);
  all.rim(_ink, wide: 2, ragged: 0.45, seed: 33);
  all.under(_Pic()..specks(32, 26, 24, 30, 52, _ink, big: true));
  // It wears away from the top.
  if (k >= 9) {
    final gone = (k - 8) / 6;
    all.turn(
      _steel,
      0,
      (x, y) => _h(x.floor(), y.floor(), 53) < gone * 1.3 - y / 120,
    );
    all.turn(_ink, 0, (x, y) => _h(x.floor(), y.floor(), 54) < gone * 0.9);
  }
  return all;
}

// ---------------------------------------------------------------------------
// On the ground under them.

// A ring of sprayed paint that widens and thins to specks.
_Pic _ringSpray(int k) {
  const c = 32.0;
  final r = 8 + 21 * _ease((k + 1) / 6);
  final p = _Pic()..ring(c, c, r, k < 3 ? 5 : 3.5, _white);
  p.rim(_ink, wide: 1, ragged: 0.5, seed: k);
  p.under(_Pic()..specks(c, c, r + 4, 40, 61, _white));
  if (k >= 4) p.thin(1 - (k - 3) / 7, 62);
  return p;
}

// Cracks run out over the ground from under their feet.
_Pic _ringCrack(int k) {
  const c = 32.0;
  final grow = _ease((k + 1) / 4);
  final p = _Pic();
  for (var i = 0; i < 9; i++) {
    final a = i * math.pi * 2 / 9 + _h(i, 63) * 0.4;
    final r = 19 + _h(i, 64) * 11;
    p.path(
      _jag(
        c + math.cos(a) * 6,
        c + math.sin(a) * 6,
        c + math.cos(a) * r,
        c + math.sin(a) * r,
        3,
        1.5,
        65 + i,
      ),
      2.4,
      _white,
      part: grow,
      w1: 1,
    );
  }
  p.rim(_ink, wide: 1);
  if (k >= 9) p.thin(1 - (k - 8) / 6, 66);
  return p;
}

// A broken ring that closes in on them, turning: they have you marked.
_Pic _ringLock(int k) {
  const c = 32.0;
  final r = 29 - 13 * _ease((k + 1) / 6);
  final turn = k * 0.32;
  final p = _Pic()..ring(c, c, r, 3.2, _white);
  p.turn(_white, 0, (x, y) {
    final a = (math.atan2(y - c, x - c) + turn) % (math.pi / 2);
    return a < 0.42;
  });
  // Four ticks pointing in.
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2 - turn + 0.2;
    p.line(
      c + math.cos(a) * (r + 2),
      c + math.sin(a) * (r + 2),
      c + math.cos(a) * (r - 5),
      c + math.sin(a) * (r - 5),
      2.6,
      _white,
      w1: 1,
    );
  }
  p.rim(_ink, wide: 1);
  if (k >= 9) p.thin(1 - (k - 8) / 5, 67);
  return p;
}

/// One of the flipbooks.
class SpottedBook {
  const SpottedBook(
    this.name,
    this.frames,
    this._draw, {
    this.fps = 20,
    this.metres = 1.3,
    this.ground = false,
  });

  /// The file's name: `<name>.png`, `<name>.vfx.json`.
  final String name;
  final int frames;
  final double fps;

  /// How wide it is drawn, metres.
  final double metres;

  /// It lies flat on the ground under them, not over their head.
  final bool ground;
  final _Pic Function(int k) _draw;

  double get seconds => frames / fps;

  /// Frames across the sheet.
  int get columns => math.min(frames, 6);
  int get rows => (frames / columns).ceil();

  /// Frame [k], ARGB, [spottedMarkSize] square.
  Uint32List frame(int k) => _draw(k.clamp(0, frames - 1)).px;

  /// All the frames, row after row, straight-alpha RGBA.
  FxImage sheet() {
    final out = FxImage(columns * _n, rows * _n);
    for (var k = 0; k < frames; k++) {
      final px = frame(k);
      final ox = (k % columns) * _n, oy = (k ~/ columns) * _n;
      for (var y = 0; y < _n; y++) {
        for (var x = 0; x < _n; x++) {
          final c = px[y * _n + x];
          if (c == 0) continue;
          final o = ((oy + y) * out.width + ox + x) * 4;
          out.rgba
            ..[o] = (c >> 16) & 0xFF
            ..[o + 1] = (c >> 8) & 0xFF
            ..[o + 2] = c & 0xFF
            ..[o + 3] = (c >> 24) & 0xFF;
        }
      }
    }
    return out;
  }

  /// What a game needs to know of the sheet.
  Map<String, Object?> sidecar() => {
    'format': 'vfx-flipbook/1',
    'kind': 'spottedMark',
    'name': name,
    'image': '$name.png',
    'frameWidth': _n,
    'frameHeight': _n,
    'frameCount': frames,
    'columns': columns,
    'rows': rows,
    'fps': fps,
    'loop': false,
    'holdLastFrame': true,
    'blend': 'alpha',
    // (A sign over someone: as bright at night.)
    'light': 'glow',
    'premultipliedAlpha': false,
    'filter': 'nearest',
    'billboardMetres': metres,
    // (Over a head: its lower edge's middle. On the ground: its middle.)
    'pivot': ground ? [0.5, 0.5] : [0.5, 1.0],
    if (ground) 'lies': 'ground',
  };
}

/// Every flipbook the marks use.
const spottedBooks = <SpottedBook>[
  SpottedBook('spotted_spray', 16, _spray),
  SpottedBook('spotted_eye', 18, _eye),
  SpottedBook('spotted_scratch', 14, _scratch),
  SpottedBook('spotted_flash', 14, _flash),
  SpottedBook('spotted_stitched', 16, _stitched),
  SpottedBook('spotted_cracked', 14, _cracked),
  SpottedBook('spotted_crown', 16, _crown),
  SpottedBook('spotted_record', 12, _record),
  SpottedBook('spotted_static', 14, _static),
  SpottedBook('spotted_ink', 16, _inkBlot),
  SpottedBook('spotted_keyhole', 16, _keyhole),
  SpottedBook('spotted_moth', 16, _moth),
  SpottedBook('spotted_tear', 14, _tear),
  SpottedBook('spotted_lost_blink', 18, _lostBlink),
  SpottedBook('spotted_lost_smear', 15, _lostSmear),
  SpottedBook('spotted_ring_spray', 10, _ringSpray, metres: 2.2, ground: true),
  SpottedBook('spotted_ring_crack', 14, _ringCrack, metres: 2.4, ground: true),
  SpottedBook('spotted_ring_lock', 14, _ringLock, metres: 2.2, ground: true),
];
