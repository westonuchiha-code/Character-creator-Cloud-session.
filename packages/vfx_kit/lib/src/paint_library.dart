// The paint splatter recipes. Paint is thick: its blobs are round and
// fat, strings hold them together, runs keep their width and stop in a
// bead, and there is no mist. Sizes are in texels of the picture.
part of 'spatter.dart';

PaintSplat _p(
  String id,
  PaintGroup g,
  String label,
  List<String> on,
  double across,
  void Function(_Pad p) paint, {
  int w = 128,
  int h = 128,
  String lay = 'anywhere',
}) => PaintSplat._(
  'paint_$id',
  g,
  label,
  on,
  paint,
  width: w,
  height: h,
  across: across,
  lay: lay,
);

// ------------------------------------------------------------ helpers

/// A round drop of paint.
void _dab(_Pad p, double x, double y, double r, {double k = 1}) => p.blob(
  x,
  y,
  r,
  k: k,
  lump: r < 3 ? 0.02 : 0.07,
  lobes: 4,
  sy: r < 2 ? 1 : p.rnd(0.86, 1),
  rot: p.turn,
  shine: false,
);

/// A line of mud through [pts]: lumpy where it is thick, broken into
/// crumbs where it is thin.
void _crumbled(_Pad p, List<(double, double, double)> pts, {double k = 1}) {
  for (var i = 0; i + 1 < pts.length; i++) {
    final (x0, y0, r0) = pts[i];
    final (x1, y1, r1) = pts[i + 1];
    final l = math.sqrt(math.pow(x1 - x0, 2) + math.pow(y1 - y0, 2));
    var d = 0.0;
    while (d < l) {
      final f = d / l, r = r0 + (r1 - r0) * f;
      final x = x0 + (x1 - x0) * f, y = y0 + (y1 - y0) * f;
      if (r > 2.2) {
        p._seg(x, y, r * p.rnd(0.72, 1.12), x, y, r, k);
        d += r * 0.5;
      } else {
        // (Mud holds no string: bits of it, with gaps.)
        final off = r * 1.2 + 0.6;
        final c = math.max(0.7, r * p.rnd(0.5, 1.5));
        if (p.rnd() < 0.72) {
          p._seg(
            x + p.rnd(-off, off),
            y + p.rnd(-off, off),
            c,
            x + (x1 - x0) / l * c,
            y + (y1 - y0) / l * c,
            c * 0.6,
            k,
          );
        }
        d += c * p.rnd(1.4, 3.2);
      }
    }
  }
  p._commit();
}

/// A smooth line of paint through [pts] (x, y, half-width).
void _strand(_Pad p, List<(double, double, double)> pts, {double k = 1}) {
  if (pts.length < 2) return;
  if (p.mud && !p.flat) {
    _crumbled(p, pts, k: k);
    return;
  }
  final out = <(double, double, double)>[];
  for (var i = 0; i + 1 < pts.length; i++) {
    final a = pts[math.max(0, i - 1)], b = pts[i], c = pts[i + 1];
    final d = pts[math.min(pts.length - 1, i + 2)];
    final l = math.sqrt(math.pow(c.$1 - b.$1, 2) + math.pow(c.$2 - b.$2, 2));
    final n = math.max(2, (l / 2.5).ceil());
    double cr(double a, double b, double c, double d, double t) =>
        0.5 *
        (2 * b +
            (c - a) * t +
            (2 * a - 5 * b + 4 * c - d) * t * t +
            (3 * b - a - 3 * c + d) * t * t * t);
    for (var s = i == 0 ? 0 : 1; s <= n; s++) {
      final t = s / n;
      out.add((
        cr(a.$1, b.$1, c.$1, d.$1, t),
        cr(a.$2, b.$2, c.$2, d.$2, t),
        b.$3 + (c.$3 - b.$3) * t,
      ));
    }
  }
  p.path(out, k: k);
}

/// A string from one place to another, sagging [bow] to one side, thick
/// at its ends and thin in the middle ([r]: half its thinnest width),
/// with [beads] along it.
void _hang(
  _Pad p,
  double x0,
  double y0,
  double x1,
  double y1,
  double r, {
  double bow = 0,
  int beads = 0,
}) {
  final dx = x1 - x0, dy = y1 - y0;
  final l = math.max(1.0, math.sqrt(dx * dx + dy * dy));
  (double, double) at(double f) {
    final b = bow * 4 * f * (1 - f);
    return (x0 + dx * f - dy / l * b, y0 + dy * f + dx / l * b);
  }

  _strand(p, [
    for (var i = 0; i <= 6; i++)
      (
        at(i / 6).$1,
        at(i / 6).$2,
        r * (1 + 1.1 * math.pow((i / 3 - 1).abs(), 4)),
      ),
  ]);
  for (var i = 0; i < beads; i++) {
    final (x, y) = at((i + p.rnd(0.3, 0.7)) / beads * 0.8 + 0.1);
    _dab(p, x, y, r * p.rnd(1.6, 2.3));
  }
}

/// Paint thrown out from (cx, cy) along [a]: a finger off the body, a
/// string, and the blob at its end [d] out.
void _throw(
  _Pad p,
  double cx,
  double cy,
  double a,
  double from,
  double d,
  double r, {
  bool joined = true,
}) {
  final ca = math.cos(a), sa = math.sin(a);
  final x = cx + ca * d, y = cy + sa * d;
  if (joined) {
    final bow = p.rnd(-0.07, 0.07) * d;
    _hang(
      p,
      cx + ca * from,
      cy + sa * from,
      x,
      y,
      math.max(0.55, r * p.rnd(0.18, 0.34)),
      bow: bow,
      beads: d - from > 26 && p.rnd() < 0.6 ? 1 : 0,
    );
    // (The finger's root, thick where it leaves the body.)
    p.line(
      cx + ca * (from - r * 1.5),
      cy + sa * (from - r * 1.5),
      cx + ca * (from + r * 2.2) - sa * bow * 0.2,
      cy + sa * (from + r * 2.2) + ca * bow * 0.2,
      r * 1.25,
      r * 0.3,
    );
  }
  // (The blob, a little drawn out the way it flew.)
  p.blob(x, y, r * 1.12, sy: 0.8, rot: a, lump: 0.05, lobes: 4, shine: false);
}

/// A fat splat: a body and [n] throws of it all round, out to [reach].
void _splat(
  _Pad p,
  double cx,
  double cy,
  double r,
  double reach,
  int n, {
  double r0 = 1.6,
  double r1 = 5,
  double from = 0,
  double sweep = 2 * _pi,
  double joined = 0.7,
}) {
  p.blob(cx, cy, r, k: 1.3, lump: 0.16, lobes: 7, shine: false);
  for (var i = 0; i < n; i++) {
    final a = from + (i + p.rnd(0.15, 0.85)) / n * sweep;
    final f = math.pow(p.rnd(), 1.3);
    final d = r + (reach - r) * (0.18 + 0.82 * f);
    final rr = r0 + (r1 - r0) * (1 - f) * p.rnd(0.4, 1);
    _throw(p, cx, cy, a, r * 0.86, d, rr, joined: p.rnd() < joined);
  }
}

/// Loose drops about (cx, cy) between [d0] and [d1] out.
void _loose(
  _Pad p,
  double cx,
  double cy,
  double d0,
  double d1,
  int n, {
  double r0 = 0.8,
  double r1 = 2.6,
  double from = 0,
  double sweep = 2 * _pi,
}) {
  for (var i = 0; i < n; i++) {
    final a = from + p.rnd() * sweep, d = p.rnd(d0, d1);
    final r = r0 + (r1 - r0) * math.pow(p.rnd(), 2.2);
    _dab(p, cx + math.cos(a) * d, cy + math.sin(a) * d, r);
  }
}

/// A thick run down from (x, y): as wide at the bottom as the top, a
/// fat bead where it stopped. [r]: half its width.
void _drip(
  _Pad p,
  double x,
  double y,
  double len,
  double r, {
  double wander = 0.8,
  double bead = 1.6,
}) {
  final ph = p.turn;
  double at(double f) => x + wander * math.sin(f * 3 + ph) * f;
  if (p.mud && !p.flat) {
    // Mud slumps a little, then only its water runs on: a thin trail
    // that narrows, grit left along it.
    p.line(x, y, at(0.25), y + len * 0.25, r * 1.5, r * 0.7);
    p.path([
      for (var i = 0; i <= 10; i++)
        (
          at(i / 10) + 0.5 * math.sin(i * 1.9 + ph),
          y + len * i / 10,
          math.max(0.8, r * (0.72 - 0.4 * i / 10)),
        ),
    ], k: 0.42);
    for (var i = 0; i < len / 9; i++) {
      final f = p.rnd(0.3, 1);
      _dab(p, at(f) + p.rnd(-0.8, 0.8), y + len * f, p.rnd(0.6, 1.3));
    }
    return;
  }
  _strand(p, [
    (x, y, r * 2.1),
    (at(0.12), y + math.min(r * 2.6, len * 0.2), r * 1.1),
    for (var i = 1; i <= 5; i++)
      (at(0.2 + i * 0.16), y + len * (0.2 + i * 0.16), r * p.rnd(0.9, 1.05)),
  ]);
  p.blob(
    at(1),
    y + len - r * 0.4,
    r * bead,
    sy: 1.35,
    lump: 0.02,
    lobes: 3,
    k: 1.2,
    shine: false,
  );
}

/// A blob blown back along x: a blunt head at (x, y) and a tail of
/// [len] behind it, thinning into rivulets.
void _blown(
  _Pad p,
  double x,
  double y,
  double r,
  double len, {
  int tails = 1,
  double wander = 1,
}) {
  p.blob(x, y, r, sy: 0.85, lump: 0.06, lobes: 4, k: 1.2, shine: false);
  for (var i = 0; i < tails; i++) {
    final v = tails == 1 ? 0.0 : -1 + 2 * i / (tails - 1);
    final l = len * p.rnd(0.6, 1), ph = p.turn;
    final rr = tails == 1 ? r * 0.72 : r * 1.1 / tails;
    final y0 = y + v * r * 0.6;
    double yy(double f) =>
        y0 + v * r * 0.5 * f + wander * math.sin(f * 5 + ph) * f;
    _strand(p, [
      (x, y0, rr * 1.1),
      for (final f in [0.3, 0.55, 0.8]) (x + l * f, yy(f), rr * (1 - 0.65 * f)),
      (x + l, yy(1), math.max(0.5, rr * 0.3)),
    ]);
    // (What the wind left at its tip.)
    if (p.rnd() < 0.6) {
      _dab(p, x + l, yy(1), math.max(0.9, rr * p.rnd(0.5, 0.8)));
    }
  }
}

/// A tyre's tread in paint along x, [wide] across at [y]: blocks of
/// paint, fading with each turn of the wheel.
void _tread(
  _Pad p,
  double y,
  double wide, {
  double x0 = 0,
  double x1 = 256,
  double fade = 0.6,
  double lean = 3,
}) {
  final cols = 4, cw = wide / cols;
  for (var x = x0; x < x1; x += 7) {
    final f = (x - x0) / (x1 - x0);
    for (var c = 0; c < cols; c++) {
      final yy = y - wide / 2 + (c + 0.5) * cw;
      final side = c < cols / 2 ? 1 : -1;
      final wear = _noise(x / 17, c * 1.7, p.seed + 5);
      if (wear < fade * f * 1.1) continue;
      p.line(
        x + (c.isOdd ? 3 : 0),
        yy - cw * 0.26,
        x + (c.isOdd ? 3 : 0) + lean * side,
        yy + cw * 0.26,
        1.9,
        1.9,
        wear < fade * f * 1.1 + 0.18 ? 0.45 : 1,
      );
    }
  }
}

/// Drops and streaks thrown along x from the left, within [cone].
void _flung(
  _Pad p,
  double x,
  double y,
  double ang,
  double cone,
  double reach,
  int n, {
  double r0 = 0.9,
  double r1 = 3.4,
  double long = 3,
}) {
  for (var i = 0; i < n; i++) {
    final a = ang + (p.rnd() + p.rnd() - 1) * cone / 2;
    final f = math.pow(p.rnd(), 0.7);
    final d = reach * (0.08 + 0.92 * f);
    final r = r0 + (r1 - r0) * math.pow(p.rnd(), 1.8) * (1.1 - 0.5 * f);
    final ca = math.cos(a), sa = math.sin(a);
    final l = r * long * p.rnd(0.5, 1.2) * (0.5 + f);
    final px = x + ca * d, py = y + sa * d;
    // (A blob with its string trailing behind it.)
    if (l > r * 1.4) {
      p.line(
        px - ca * l,
        py - sa * l,
        px,
        py,
        math.max(0.5, r * 0.25),
        r * 0.8,
      );
    }
    _dab(p, px, py, r);
  }
}

// ------------------------------------------------------------ recipes

/// Every paint splatter, in the order of their numbers (a number once
/// given never changes: new ones go at the end).
final List<PaintSplat> paintLibrary = [
  // ------------------------------------------------------------- blobs
  _p(
    'blob_fat',
    PaintGroup.blob,
    'One fat blob',
    _any,
    0.12,
    (p) {
      p.blob(32, 32, 20, k: 1.3, lump: 0.09, lobes: 5, shine: false);
      _dab(p, 56, 13, 2.2);
    },
    w: 64,
    h: 64,
  ),
  _p(
    'blob_dropped',
    PaintGroup.blob,
    'Blob dropped from high up',
    _floor,
    0.25,
    (p) {
      p.blob(32, 32, 16, k: 1.3, lump: 0.05, lobes: 5, shine: false);
      for (var i = 0; i < 13; i++) {
        final a = (i + p.rnd(-0.25, 0.25)) / 13 * 2 * _pi;
        _throw(p, 32, 32, a, 14, p.rnd(18.5, 25), p.rnd(1.3, 2.4));
      }
    },
    w: 64,
    h: 64,
  ),
  _p(
    'blob_pair',
    PaintGroup.blob,
    'Two blobs run together',
    _any,
    0.16,
    (p) {
      p.blob(23, 26, 14, lump: 0.08, k: 1.2, shine: false);
      p.blob(43, 40, 11, lump: 0.08, k: 1.2, shine: false);
      _dab(p, 54, 19, 2.6);
      _dab(p, 13, 50, 1.8);
    },
    w: 64,
    h: 64,
  ),
  _p('blob_handful', PaintGroup.blob, 'Handful of blobs', _any, 0.5, (p) {
    for (final (x, y, r) in [
      (40.0, 44.0, 16.0),
      (83.0, 34.0, 10.0),
      (74.0, 80.0, 19.0),
      (30.0, 90.0, 8.0),
      (108.0, 62.0, 6.5),
      (108.0, 104.0, 9.0),
      (56.0, 14.0, 5.0),
    ]) {
      p.blob(x, y, r, lump: 0.1, lobes: 5, k: 1.2, shine: false);
    }
    _loose(p, 64, 64, 20, 60, 14, r1: 2.8);
  }),
  _p('blob_drops', PaintGroup.blob, 'Drops, big and small', _any, 0.4, (p) {
    final at = <(double, double, double)>[];
    var tries = 0;
    while (at.length < 34 && tries++ < 900) {
      final r = 1.2 + 8 * math.pow(p.rnd(), 3);
      final x = p.rnd(r + 2, 126 - r), y = p.rnd(r + 2, 126 - r);
      if (at.any(
        (q) =>
            math.sqrt(math.pow(q.$1 - x, 2) + math.pow(q.$2 - y, 2)) <
            q.$3 + r + 2.5,
      )) {
        continue;
      }
      at.add((x, y, r));
      _dab(p, x, y, r);
    }
  }),
  _p(
    'blob_flecks',
    PaintGroup.blob,
    'Fine flecks off a flicked brush',
    _any,
    0.6,
    (p) {
      for (var i = 0; i < 90; i++) {
        final x = p.rnd(4, 124), y = p.rnd(4, 124);
        final f = 1 - ((x - 64).abs() + (y - 64).abs()) / 160;
        _dab(p, x, y, 0.8 + 2.2 * f * math.pow(p.rnd(), 2));
      }
    },
  ),
  _p('blob_slapped', PaintGroup.blob, 'Slap of paint thrown flat', _any, 0.7, (
    p,
  ) {
    p.blob(58, 66, 34, sy: 0.66, rot: -0.4, lump: 0.16, lobes: 7, shine: false);
    p.blob(80, 52, 17, lump: 0.14, shine: false);
    for (var i = 0; i < 9; i++) {
      _throw(p, 62, 62, -1.1 + i * 0.17, 30, p.rnd(42, 62), p.rnd(1.6, 3.6));
    }
    _loose(p, 62, 62, 44, 60, 9, from: 1.6, sweep: 2.8);
  }),
  // ----------------------------------------------------------- strings
  _p(
    'string_long',
    PaintGroup.string,
    'One long string',
    _any,
    1.2,
    (p) {
      _strand(p, [
        (4, 40, 3.2),
        (40, 22, 1.5),
        (86, 34, 1.1),
        (128, 44, 1.5),
        (176, 26, 1),
        (218, 24, 1.3),
        (250, 38, 3),
      ]);
      _dab(p, 5, 40, 5);
      _dab(p, 128, 44, 3);
      _dab(p, 250, 38, 4.4);
    },
    w: 256,
    h: 64,
    lay: 'along x',
  ),
  _p(
    'string_loops',
    PaintGroup.string,
    'String curling in loops',
    _any,
    0.9,
    (p) {
      _strand(p, [
        for (var i = 0; i <= 66; i++)
          (
            12 + i * 3.5 + 13 * math.sin(i * 0.62),
            32 + 15 * math.cos(i * 0.62) + 4 * math.sin(i * 0.13),
            1.35 + 0.35 * math.sin(i * 0.31),
          ),
      ]);
      _dab(p, 12, 47, 4.4);
      _dab(p, 246, 24, 3.4);
    },
    w: 256,
    h: 64,
    lay: 'along x',
  ),
  _p('string_wave', PaintGroup.string, 'Whipped S of paint', _any, 1.0, (p) {
    double sx(double f) => 64 + 46 * math.sin(f * 6.1 + 0.1) * (1 - 0.2 * f);
    double sy(double f) => 14 + 102 * f;
    _strand(p, [
      for (var i = 0; i <= 12; i++)
        (
          sx(i / 12),
          sy(i / 12),
          1.2 + 3.6 * math.pow((i / 12 - 0.4).abs(), 1.2),
        ),
    ]);
    for (final (f, r) in [(0.0, 6.0), (0.36, 2.6), (0.63, 3.2), (1.0, 4.2)]) {
      _dab(p, sx(f), sy(f), r);
    }
    _loose(p, 64, 64, 20, 58, 7, r1: 2.4);
  }),
  _p(
    'string_beads',
    PaintGroup.string,
    'String broken into beads',
    _any,
    0.9,
    (p) {
      var x = 8.0;
      var last = (0.0, 0.0);
      var i = 0;
      while (x < 250) {
        final y = 32 + 13 * math.sin(x / 31);
        final r = p.rnd(2, 5);
        if (i > 0 && p.rnd() < 0.72) _hang(p, last.$1, last.$2, x, y, 0.7);
        _dab(p, x, y, r);
        last = (x, y);
        x += p.rnd(13, 25);
        i++;
      }
    },
    w: 256,
    h: 64,
    lay: 'along x',
  ),
  _p(
    'string_scribble',
    PaintGroup.string,
    'Tangle of dribbled strings',
    _flat,
    1.4,
    (p) {
      // (Dribbled off a moving stick: wide lazy curves, crossing over.)
      for (var s = 0; s < 4; s++) {
        final a = p.turn, b = p.turn, c = p.turn;
        final fx = p.rnd(0.24, 0.42), fy = p.rnd(0.27, 0.46);
        _strand(p, [
          for (var i = 0; i <= 26; i++)
            (
              64 + 38 * math.sin(i * fx + a) + 17 * math.sin(i * fx * 2.3 + c),
              64 + 38 * math.sin(i * fy + b) + 17 * math.cos(i * fy * 1.9 + c),
              1.25 + 0.75 * math.sin(i * 0.7 + a),
            ),
        ]);
      }
      _loose(p, 64, 64, 10, 60, 14, r1: 3.6);
    },
  ),
  _p(
    'string_flicks',
    PaintGroup.string,
    'Three strings flicked side by side',
    _any,
    1.0,
    (p) {
      for (var i = 0; i < 3; i++) {
        final y = 30.0 + i * 32;
        final bow = p.rnd(-9, 9);
        _hang(
          p,
          10.0 + i * 5,
          y,
          112.0 - i * 8,
          y - 10,
          1.1,
          bow: bow,
          beads: 3,
        );
        _dab(p, 10.0 + i * 5, y, p.rnd(3.4, 5.4));
        _dab(p, 112.0 - i * 8, y - 10, p.rnd(2.4, 3.6));
        _dab(p, 121.0 - i * 8, y - 11, 1.3);
      }
    },
    lay: 'along x',
  ),
  // -------------------------------------------------------------- webs
  _p('web_burst', PaintGroup.web, 'Web of strings from one blob', _any, 1.2, (
    p,
  ) {
    p.blob(60, 66, 11, k: 1.3, lump: 0.18, shine: false);
    final ends = <(double, double)>[];
    for (var i = 0; i < 11; i++) {
      final a = (i + p.rnd(-0.25, 0.25)) / 11 * 2 * _pi;
      final d = p.rnd(36, 57);
      final x = 60 + math.cos(a) * d, y = 66 + math.sin(a) * d;
      ends.add((x, y));
      _throw(p, 60, 66, a, 10, d, p.rnd(1.8, 4.4));
    }
    for (var i = 0; i < 11; i++) {
      if (p.rnd() < 0.3) continue;
      final a = ends[i], b = ends[(i + 1) % 11];
      final f = p.rnd(0.5, 0.95);
      (double, double) on((double, double) e) =>
          (60 + (e.$1 - 60) * f, 66 + (e.$2 - 66) * f);
      final (ax, ay) = on(a);
      final (bx, by) = on(b);
      _hang(p, ax, ay, bx, by, 0.65, bow: p.rnd(1, 5));
    }
  }),
  _p(
    'web_net',
    PaintGroup.web,
    'Torn sheet, more holes than paint',
    _any,
    1.0,
    (p) {
      final at = <(double, double)>[];
      for (var j = 0; j < 5; j++) {
        for (var i = 0; i < 5; i++) {
          at.add((
            15.0 + i * 24 + (j.isOdd ? 8 : -3) + p.rnd(-7, 7),
            14.0 + j * 25 + p.rnd(-7, 7),
          ));
        }
      }
      for (var i = 0; i < at.length; i++) {
        final (x, y) = at[i];
        _dab(p, x, y, p.rnd(1.8, 5));
        for (final j in [i + 1, i + 5, i + 4]) {
          if (j >= at.length || (j == i + 1 && j % 5 == 0)) continue;
          if (p.rnd() < 0.27) continue;
          final (ax, ay) = at[j];
          if ((ax - x).abs() > 44) continue;
          _hang(p, x, y, ax, ay, p.rnd(0.7, 1.7), bow: p.rnd(-4, 4));
        }
      }
    },
  ),
  _p(
    'web_between',
    PaintGroup.web,
    'Strings stretched between two blobs',
    _any,
    0.8,
    (p) {
      p.blob(20, 62, 15, k: 1.2, lump: 0.2, shine: false);
      p.blob(107, 66, 13, k: 1.2, lump: 0.2, shine: false);
      for (var i = 0; i < 6; i++) {
        final v = i - 2.5;
        _hang(
          p,
          28,
          62 + v * 5,
          100,
          66 + v * 4,
          p.rnd(0.6, 1.5),
          bow: v * p.rnd(5, 9),
          beads: i.isEven ? 1 : 0,
        );
      }
      _loose(p, 64, 64, 30, 56, 8, r1: 2.2);
    },
    lay: 'along x',
  ),
  _p('web_thrown', PaintGroup.web, 'Web thrown one way', _any, 1.4, (p) {
    p.blob(17, 64, 13, k: 1.3, lump: 0.2, shine: false);
    var row = <(double, double)>[];
    for (var ring = 0; ring < 4; ring++) {
      final next = <(double, double)>[];
      final n = 4 + ring;
      for (var i = 0; i < n; i++) {
        final a = (n == 1 ? 0 : -0.75 + 1.5 * i / (n - 1)) + p.rnd(-0.07, 0.07);
        final d = 26.0 + ring * 25 + p.rnd(-6, 6);
        next.add((14 + math.cos(a) * d, 64 + math.sin(a) * d));
      }
      for (final (i, (x, y)) in next.indexed) {
        if (y < 3 || y > 125 || x > 125) continue;
        final from = row.isEmpty
            ? (18.0, 64.0)
            : row[(i * row.length ~/ n).clamp(0, row.length - 1)];
        if (p.rnd() < 0.86) {
          _hang(
            p,
            from.$1,
            from.$2,
            x,
            y,
            1.5 - ring * 0.25,
            bow: p.rnd(-3, 3),
          );
        }
        if (i > 0 && p.rnd() < 0.45) {
          _hang(
            p,
            next[i - 1].$1,
            next[i - 1].$2,
            x,
            y,
            0.65,
            bow: p.rnd(-4, 1),
          );
        }
        _dab(p, x, y, p.rnd(1.4, 4.6 - ring * 0.7));
      }
      row = next;
    }
  }, lay: 'along x'),
  _p('web_lace', PaintGroup.web, 'Fine lace of strings over drops', _any, 1.3, (
    p,
  ) {
    for (var i = 0; i < 10; i++) {
      final a = (i + p.rnd(0, 0.8)) / 10 * 2 * _pi;
      final b = a + p.rnd(1.4, 2.8);
      final d = p.rnd(44, 59), e = p.rnd(44, 59);
      _hang(
        p,
        64 + math.cos(a) * d,
        64 + math.sin(a) * d,
        64 + math.cos(b) * e,
        64 + math.sin(b) * e,
        p.rnd(0.6, 1.1),
        bow: p.rnd(10, 26) * (i.isEven ? 1 : -1),
        beads: 2,
      );
    }
    _loose(p, 64, 64, 6, 58, 22, r1: 5);
  }),
  // -------------------------------------------------------------- runs
  _p(
    'run_one',
    PaintGroup.run,
    'One long thick run',
    _wall,
    0.12,
    (p) {
      p.blob(32, 17, 13, k: 1.2, lump: 0.1, shine: false);
      _drip(p, 32, 24, 88, 3.6, wander: 1.6);
    },
    w: 64,
    h: 128,
    lay: 'upright',
  ),
  _p(
    'run_beads',
    PaintGroup.run,
    'Row of short drips, each in a bead',
    _wall,
    0.6,
    (p) {
      _strand(p, [
        for (var i = 0; i <= 10; i++)
          (4 + i * 12, 14 + p.rnd(-2, 2), p.rnd(6, 9)),
      ]);
      for (var i = 0; i < 9; i++) {
        _drip(p, 11 + i * 13.3, 18, p.rnd(12, 40), p.rnd(1.7, 3.1));
      }
    },
    h: 64,
    lay: 'upright',
  ),
  _p(
    'run_curtain',
    PaintGroup.run,
    'Curtain of paint coming down',
    _wall,
    0.8,
    (p) {
      p.line(-4, 6, 132, 6, 15, 15, 1.2);
      var x = 6.0;
      while (x < 124) {
        final r = p.rnd(3, 6.5);
        _drip(p, x, 16, p.rnd(24, 98), r, bead: 1.35);
        x += r * p.rnd(2.1, 3.4);
      }
    },
    lay: 'upright',
  ),
  _p('run_splat', PaintGroup.run, 'Splat on a wall, running', _wall, 0.7, (p) {
    _splat(p, 64, 38, 21, 54, 15, r1: 4.6);
    for (final x in [48.0, 57.0, 66.0, 76.0, 83.0]) {
      _drip(p, x, 50, p.rnd(26, 72), p.rnd(1.9, 3.4));
    }
  }, lay: 'upright'),
  _p('run_blobs', PaintGroup.run, 'Blobs, each with its own run', _wall, 0.6, (
    p,
  ) {
    for (final (x, y, r) in [
      (22.0, 22.0, 9.0),
      (55.0, 40.0, 12.0),
      (92.0, 18.0, 8.0),
      (108.0, 52.0, 10.0),
      (32.0, 74.0, 6.5),
      (78.0, 80.0, 5.5),
    ]) {
      p.blob(x, y, r, lump: 0.08, lobes: 5, k: 1.2, shine: false);
      _drip(
        p,
        x + p.rnd(-1, 1),
        y + r * 0.5,
        math.min(r * p.rnd(2.8, 6.5), 120 - y),
        r * 0.27,
      );
    }
    _loose(p, 64, 60, 20, 60, 12, r1: 2);
  }, lay: 'upright'),
  _p(
    'run_joined',
    PaintGroup.run,
    'Runs that met on the way down',
    _wall,
    0.4,
    (p) {
      _dab(p, 14, 12, 7);
      _dab(p, 34, 9, 6);
      _dab(p, 51, 15, 7);
      _strand(p, [(14, 14, 3), (17, 34, 2.4), (28, 54, 2.6), (32, 66, 3.4)]);
      _strand(p, [(34, 10, 2.8), (33, 34, 2.3), (33, 66, 3.2)]);
      _strand(p, [(51, 16, 3), (48, 36, 2.4), (37, 58, 2.6), (33, 70, 3.4)]);
      _drip(p, 33, 66, 52, 4.2, wander: 1.4);
    },
    w: 64,
    h: 128,
    lay: 'upright',
  ),
  _p(
    'run_thrown',
    PaintGroup.run,
    'Thrown line of paint, dripping',
    _wall,
    1.2,
    (p) {
      final pts = <(double, double, double)>[
        for (var i = 0; i <= 9; i++)
          (6.0 + i * 13, 44 - 24 * math.sin(i / 9 * 2.6), 5.5 - i * 0.36),
      ];
      _strand(p, pts);
      for (final (x, y, r) in pts) {
        if (p.rnd() < 0.8) _drip(p, x, y, p.rnd(14, 74), r * 0.42);
      }
      _loose(p, 64, 30, 20, 56, 12, r1: 2.4, from: _pi, sweep: _pi);
    },
    lay: 'upright',
  ),
  // ------------------------------------------------------------ bursts
  _p(
    'burst_barrel',
    PaintGroup.burst,
    'Barrel burst: a coat, then blobs and '
        'strings',
    _flat,
    4,
    (p) {
      _splat(p, 128, 128, 54, 122, 38, r0: 2.4, r1: 11, joined: 0.75);
      _loose(p, 128, 128, 74, 122, 46, r1: 4.4);
    },
    w: 256,
    h: 256,
  ),
  _p(
    'burst_side',
    PaintGroup.burst,
    'Barrel burst to one side',
    _flat,
    4,
    (p) {
      p.blob(44, 128, 40, k: 1.3, lump: 0.2, lobes: 7, shine: false);
      for (var i = 0; i < 25; i++) {
        final a = -0.95 + (i + p.rnd(0.1, 0.9)) / 25 * 1.9;
        final f = math.pow(p.rnd(), 1.1);
        _throw(
          p,
          44,
          128,
          a,
          34,
          56 + f * 142 * math.cos(a * 0.6),
          2.6 + 8 * (1 - f) * p.rnd(0.4, 1),
          joined: p.rnd() < 0.75,
        );
      }
      _flung(p, 44, 128, 0, 1.9, 200, 44, r1: 4.6);
    },
    w: 256,
    h: 256,
    lay: 'along x',
  ),
  _p('burst_splat', PaintGroup.burst, 'Big round splat', _any, 1.2, (p) {
    _splat(p, 64, 64, 27, 61, 19, r1: 5.5);
  }),
  _p('burst_star', PaintGroup.burst, 'Splat with long arms', _any, 1.4, (p) {
    p.blob(64, 64, 15, k: 1.3, lump: 0.2, lobes: 6, shine: false);
    for (var i = 0; i < 10; i++) {
      final a = (i + p.rnd(-0.3, 0.3)) / 10 * 2 * _pi,
          b = a + p.rnd(-0.22, 0.22);
      final d = p.rnd(32, 57), r = p.rnd(2, 4.6);
      _strand(p, [
        (64 + math.cos(a) * 9, 64 + math.sin(a) * 9, 7),
        (64 + math.cos(a) * 19, 64 + math.sin(a) * 19, 4.2),
        (64 + math.cos(a) * d * 0.62, 64 + math.sin(a) * d * 0.62, r * 0.55),
        (64 + math.cos(b) * d, 64 + math.sin(b) * d, r * 0.5),
      ]);
      _dab(p, 64 + math.cos(b) * d, 64 + math.sin(b) * d, r);
    }
    _loose(p, 64, 64, 34, 60, 14, r1: 2.6);
  }),
  _p(
    'burst_ring',
    PaintGroup.burst,
    'Ring left where the barrel stood',
    _floor,
    2.4,
    (p) {
      p.blob(
        64,
        64,
        34,
        k: 1.2,
        lump: 0.1,
        lobes: 7,
        hollow: 0.55,
        shine: false,
      );
      for (var i = 0; i < 20; i++) {
        final a = (i + p.rnd(0.1, 0.9)) / 20 * 2 * _pi;
        _throw(p, 64, 64, a, 32, p.rnd(39, 60), p.rnd(1.4, 4));
      }
    },
  ),
  _p(
    'burst_loose',
    PaintGroup.burst,
    'Far edge of a burst: blobs alone',
    _any,
    2,
    (p) {
      for (var i = 0; i < 30; i++) {
        final a = p.turn, d = 60 * math.sqrt(p.rnd());
        final r = 1.2 + 4.6 * math.pow(p.rnd(), 2);
        final x = 64 + math.cos(a) * d, y = 64 + math.sin(a) * d;
        if (r > 2 && p.rnd() < 0.6) {
          final l = r * p.rnd(2, 4);
          p.line(x, y, x + math.cos(a) * l, y + math.sin(a) * l, r * 0.7, 0.5);
        }
        _dab(p, x, y, r);
      }
    },
  ),
  _p(
    'burst_double',
    PaintGroup.burst,
    'Two splats, one over the other',
    _any,
    1.4,
    (p) {
      _splat(p, 46, 50, 19, 44, 12, r1: 4.6);
      _splat(p, 82, 80, 16, 42, 12, r1: 4);
    },
  ),
  // ------------------------------------------------------------- drive
  _p(
    'drive_front',
    PaintGroup.drive,
    'Hit head on: a coat driven back',
    _wall,
    1.6,
    (p) {
      p.blob(10, 64, 46, k: 1.3, lump: 0.16, lobes: 9, sy: 1.2, shine: false);
      for (var i = 0; i < 24; i++) {
        final y = 6.0 + i * 5 + p.rnd(-2, 2);
        final l = p.rnd(26, 74);
        final x =
            10 + 42 * math.sqrt(math.max(0, 1 - math.pow((y - 64) / 60, 2)));
        _strand(p, [
          (x - 8, y, 3.4),
          (x + l * 0.4, y + (y - 64) * 0.05, 1.8),
          (x + l, y + (y - 64) * 0.13, 0.8),
        ]);
        _dab(p, x + l, y + (y - 64) * 0.13, p.rnd(1.2, 3));
      }
    },
    lay: 'along x',
  ),
  _p(
    'drive_side',
    PaintGroup.drive,
    'Thrown up along the side, off the front '
        'wheel',
    _wall,
    3,
    (p) {
      // (A low wave: heavy along the bottom, rising and thinning back.)
      for (var i = 0; i < 60; i++) {
        final f = math.pow(p.rnd(), 1.4).toDouble();
        final x = 8 + f * 236;
        final top =
            104 *
            math.sin(math.min(1, f * 2.6 + 0.2) * _pi / 2) *
            (1 - f * 0.62);
        final up = math.pow(p.rnd(), 1.7) * top;
        final r = (6.5 - 4.4 * f) * (1 - 0.6 * up / 110) * p.rnd(0.4, 1.1);
        final a = -0.62 * (1 - f * 0.7);
        final l = r * p.rnd(2, 5);
        final y = 124 - up;
        p.line(
          x - math.cos(a) * l,
          y - math.sin(a) * l,
          x,
          y,
          math.max(0.5, r * 0.3),
          r * 0.85,
        );
        _dab(p, x, y, math.max(0.9, r));
      }
      _strand(p, [
        (0, 124, 10),
        (40, 124, 9),
        (90, 126, 6),
        (150, 127, 3.4),
        (220, 128, 1.4),
      ]);
    },
    w: 256,
    h: 128,
    lay: 'along x',
  ),
  _p(
    'drive_sheet',
    PaintGroup.drive,
    'Sheet thrown up, torn into fingers',
    _flat,
    2,
    (p) {
      p.line(-6, 122, 134, 122, 16, 16, 1.2);
      for (var i = 0; i < 12; i++) {
        final x = 5.0 + i * 10.8 + p.rnd(-3, 3);
        final l = p.rnd(28, 92), lean = p.rnd(-7, 13);
        _strand(p, [
          (x, 116, 7),
          (x + lean * 0.3, 112 - l * 0.35, 3),
          (x + lean * 0.7, 112 - l * 0.75, 1.3),
          (x + lean, 112 - l, 1),
        ]);
        _dab(p, x + lean, 112 - l, p.rnd(2, 4.6));
        if (l > 50) {
          _dab(p, x + lean * 1.3, 112 - l - p.rnd(7, 13), p.rnd(1, 2.2));
        }
      }
    },
    lay: 'upright',
  ),
  _p(
    'drive_bonnet',
    PaintGroup.drive,
    'Slopped over a bonnet and drawn back',
    _wall,
    1.8,
    (p) {
      p.blob(34, 60, 28, k: 1.3, lump: 0.22, lobes: 6, sy: 1.1, shine: false);
      p.blob(52, 86, 16, k: 1.1, lump: 0.2, shine: false);
      for (var i = 0; i < 9; i++) {
        final y = 32.0 + i * 8 + p.rnd(-2, 2);
        _blown(p, 46 + p.rnd(-6, 6), y, p.rnd(3, 6), p.rnd(24, 70));
      }
      _flung(p, 40, 62, 0, 1.1, 84, 14, r1: 3);
    },
    lay: 'along x',
  ),
  _p(
    'drive_puddle',
    PaintGroup.drive,
    'Puddle driven through',
    _floor,
    4,
    (p) {
      p.blob(74, 64, 48, k: 1.2, lump: 0.16, lobes: 7, sy: 0.92, shine: false);
      // (Two wheels went through it and carried it on.)
      for (final y in [40.0, 88.0]) {
        p.mask(
          (x, yy) =>
              !(x > 30 && x < 122 && (yy - y).abs() < 7) ||
              _noise(x / 9, yy / 2.2, p.seed + 3) > 0.62,
        );
        _tread(p, y, 14, x0: 116, x1: 256, fade: 0.75);
        for (final s in [-1.0, 1.0]) {
          for (var i = 0; i < 9; i++) {
            final x = p.rnd(50, 126), out = p.rnd(9, 26);
            _dab(p, x + out * 0.7, y + s * out, p.rnd(1, 3.4));
          }
        }
      }
    },
    w: 256,
    h: 128,
    lay: 'along x',
  ),
  _p(
    'drive_wash',
    PaintGroup.drive,
    'Low wash along a sill',
    _wall,
    2.4,
    (p) {
      _strand(p, [
        for (var i = 0; i <= 12; i++)
          (i * 21.4, 60 - 4 * math.sin(i * 0.9), 11 - i * 0.55),
      ]);
      for (var i = 0; i < 42; i++) {
        final x = p.rnd(4, 246);
        final up = math.pow(p.rnd(), 1.8) * 46 * (1 - x / 420);
        final r = p.rnd(0.9, 3.6) * (1 - up / 80);
        p.line(x - r * 3, 52 - up + r, x, 52 - up, 0.5, r * 0.8);
        _dab(p, x, 52 - up, r);
      }
    },
    w: 256,
    h: 64,
    lay: 'along x',
  ),
  // ------------------------------------------------------------- wheel
  _p(
    'wheel_fan',
    PaintGroup.wheel,
    'Fan thrown up behind a wheel',
    _wall,
    1.8,
    (p) {
      for (var i = 0; i < 70; i++) {
        final a = -0.06 - 1.15 * math.pow(p.rnd(), 1.2);
        final d = 14 + 118 * math.pow(p.rnd(), 0.85);
        final r = (0.8 + 3.4 * math.pow(p.rnd(), 2)) * (1.15 - d / 220);
        final x = 6 + math.cos(a) * d, y = 122 + math.sin(a) * d;
        final l = r * p.rnd(2, 5);
        p.line(x - math.cos(a) * l, y - math.sin(a) * l, x, y, 0.45, r * 0.8);
        _dab(p, x, y, math.max(0.8, r));
      }
      p.blob(5, 122, 12, k: 1.2, lump: 0.25, shine: false);
    },
    lay: 'along x',
  ),
  _p('wheel_arch', PaintGroup.wheel, 'Flung round a wheel arch', _wall, 1, (p) {
    for (var i = 0; i < 74; i++) {
      final a = -_pi * p.rnd(0.02, 0.98);
      final d = 36 + 26 * math.pow(p.rnd(), 1.9);
      final x = 64 + math.cos(a) * d, y = 100 + math.sin(a) * d;
      final r = p.rnd(0.9, 3.8) * (1 - (d - 36) / 44);
      // (Thrown along the way the tyre turns.)
      final ta = a + 1.1, l = r * p.rnd(1.6, 3.6);
      p.line(x, y, x + math.cos(ta) * l, y + math.sin(ta) * l, r * 0.8, 0.5);
      _dab(p, x, y, math.max(0.8, r));
    }
  }, lay: 'upright'),
  _p('wheel_spin', PaintGroup.wheel, 'Spun off a wheel, all round', _any, 1.2, (
    p,
  ) {
    for (var i = 0; i < 26; i++) {
      final a = (i + p.rnd(-0.3, 0.3)) / 26 * 2 * _pi;
      final d = p.rnd(38, 57);
      final r = p.rnd(0.9, 2.3);
      _strand(p, [
        for (var s = 0; s <= 4; s++)
          (
            64 + math.cos(a + s * 0.09) * (18 + (d - 18) * s / 4),
            64 + math.sin(a + s * 0.09) * (18 + (d - 18) * s / 4),
            math.max(0.55, r * (0.9 - 0.14 * s)),
          ),
      ]);
      _dab(
        p,
        64 + math.cos(a + 0.36) * d,
        64 + math.sin(a + 0.36) * d,
        r * 1.3,
      );
    }
    p.blob(64, 64, 19, k: 1.1, lump: 0.12, lobes: 7, hollow: 0.6, shine: false);
  }),
  _p(
    'wheel_streaks',
    PaintGroup.wheel,
    'Streaks thrown straight back',
    _flat,
    1.8,
    (p) {
      for (var i = 0; i < 34; i++) {
        final y = 32 + (p.rnd() + p.rnd() - 1) * 28;
        final x = p.rnd(2, 210), r = p.rnd(0.8, 2.8);
        final l = r * p.rnd(5, 13);
        _strand(p, [(x, y, 0.55), (x + l * 0.6, y, r * 0.6), (x + l, y, r)]);
        _dab(p, x + l, y, r * 1.15);
      }
    },
    w: 256,
    h: 64,
    lay: 'along x',
  ),
  _p(
    'wheel_track',
    PaintGroup.wheel,
    'Tyre track in paint',
    _floor,
    2.2,
    (p) {
      _tread(p, 32, 30, x0: -4, x1: 262, fade: 0.32);
      _loose(p, 128, 32, 20, 100, 6, r1: 1.6);
    },
    w: 256,
    h: 64,
    lay: 'along x',
  ),
  _p(
    'wheel_track_end',
    PaintGroup.wheel,
    'Tyre track running out of paint',
    _floor,
    2.2,
    (p) {
      p.blob(8, 32, 16, k: 1.2, lump: 0.12, sy: 1.1, shine: false);
      _tread(p, 32, 30, x0: 14, x1: 256, fade: 0.95);
    },
    w: 256,
    h: 64,
    lay: 'along x',
  ),
  _p(
    'wheel_skid',
    PaintGroup.wheel,
    'Tyre skidded through paint',
    _floor,
    2.4,
    (p) {
      _bundle(
        p,
        (u, v) => (4 + u * 246, 32 + v * 14 + 3 * math.sin(u * 3)),
        rows: 11,
        r: 1.5,
        steps: 24,
        taper: 0.35,
        ragged: 0.3,
      );
      p.wear(0.27, long: 26, wide: 1.1);
      for (final s in [-1.0, 1.0]) {
        for (var i = 0; i < 9; i++) {
          _dab(p, p.rnd(10, 220), 32 + s * p.rnd(18, 28), p.rnd(1, 2.8));
        }
      }
    },
    w: 256,
    h: 64,
    lay: 'along x',
  ),
  // -------------------------------------------------------------- wind
  _p(
    'wind_blob',
    PaintGroup.wind,
    'Blob drawn back in one tail',
    _wall,
    0.3,
    (p) {
      _blown(p, 17, 32, 13, 94, wander: 2);
      _dab(p, 119, 35, 1.8);
    },
    w: 128,
    h: 64,
    lay: 'along x',
  ),
  _p(
    'wind_fork',
    PaintGroup.wind,
    'Blob drawn back in rivulets',
    _wall,
    0.4,
    (p) {
      _blown(p, 22, 32, 17, 88, tails: 5, wander: 2);
    },
    w: 128,
    h: 64,
    lay: 'along x',
  ),
  _p('wind_drops', PaintGroup.wind, 'Drops all streaking back', _wall, 0.7, (
    p,
  ) {
    final at = <(double, double)>[];
    var tries = 0;
    while (at.length < 17 && tries++ < 600) {
      final x = p.rnd(6, 88), y = p.rnd(7, 121);
      if (at.any((q) => (q.$2 - y).abs() < 6 && (q.$1 - x).abs() < 46)) {
        continue;
      }
      at.add((x, y));
      final r = p.rnd(1.6, 4.6);
      _blown(p, x, y, r, math.min(r * p.rnd(4, 9), 122 - x));
    }
  }, lay: 'along x'),
  _p('wind_comb', PaintGroup.wind, 'Wet coat combed back', _wall, 1, (p) {
    p.line(4, -6, 4, 134, 19, 19, 1.2);
    for (var i = 0; i < 17; i++) {
      final y = 4 + i * 7.5 + p.rnd(-1.5, 1.5);
      _blown(p, 18, y, p.rnd(3, 5), p.rnd(30, 100), wander: 1.6);
    }
  }, lay: 'along x'),
  _p(
    'wind_creep',
    PaintGroup.wind,
    'Drops creeping back, leaving beads',
    _wall,
    0.6,
    (p) {
      for (var i = 0; i < 6; i++) {
        final y = 12.0 + i * 20.5 + p.rnd(-3, 3);
        var x = p.rnd(6, 26);
        final end = p.rnd(80, 116), ph = p.turn;
        double yy(double x) => y + 2.4 * math.sin(x / 15 + ph);
        while (x < end) {
          final s = p.rnd(7, 15);
          if (p.rnd() < 0.7) _hang(p, x, yy(x), x + s, yy(x + s), 0.65);
          _dab(p, x, yy(x), p.rnd(0.9, 2.1));
          x += s;
        }
        // (What is still moving: the fat head at the far end.)
        p.blob(
          end,
          yy(end),
          p.rnd(3.2, 5.4),
          sy: 0.8,
          lump: 0.05,
          shine: false,
        );
      }
    },
    lay: 'along x',
  ),
  _p(
    'wind_glass',
    PaintGroup.wind,
    'Spread up a windscreen in a fan',
    _wall,
    1.2,
    (p) {
      p.blob(64, 116, 20, k: 1.2, lump: 0.2, sy: 0.6, shine: false);
      for (var i = 0; i < 15; i++) {
        final a = -_pi / 2 + (i - 7) * 0.13 + p.rnd(-0.04, 0.04);
        final l = p.rnd(50, 106) * (1 - (i - 7).abs() * 0.03),
            r = p.rnd(1.3, 3);
        _strand(p, [
          (64 + math.cos(a) * 8, 116 + math.sin(a) * 6, r * 1.5),
          (64 + math.cos(a) * l * 0.5, 114 + math.sin(a) * l * 0.5, r * 0.75),
          (64 + math.cos(a) * l, 114 + math.sin(a) * l, r * 0.5),
        ]);
        _dab(p, 64 + math.cos(a) * l, 114 + math.sin(a) * l, r * 1.1);
      }
    },
    lay: 'upright',
  ),
  // ------------------------------------------------------------- pools
  _p('pool_round', PaintGroup.pool, 'Puddle of paint', _floor, 1.6, (p) {
    p.blob(62, 65, 49, k: 1.1, lump: 0.1, lobes: 6, shine: false);
    _dab(p, 116, 16, 4);
    _dab(p, 14, 116, 3);
  }),
  _p(
    'pool_spill',
    PaintGroup.pool,
    'Spilled from a tin, spreading one way',
    _floor,
    1.8,
    (p) {
      _strand(p, [
        (14, 58, 9),
        (52, 62, 17),
        (110, 66, 27),
        (170, 63, 36),
      ], k: 1.1);
      p.blob(196, 64, 46, k: 1, lump: 0.16, lobes: 7, shine: false);
      for (var i = 0; i < 7; i++) {
        _throw(p, 196, 64, -1.2 + i * 0.4, 42, p.rnd(48, 57), p.rnd(2, 4));
      }
      _loose(p, 70, 64, 26, 54, 8, r1: 3);
    },
    w: 256,
    h: 128,
    lay: 'along x',
  ),
  _p(
    'pool_folds',
    PaintGroup.pool,
    'Poured thick, folded on itself',
    _floor,
    0.8,
    (p) {
      p.blob(64, 64, 45, k: 1, lump: 0.1, lobes: 6, sy: 0.7, shine: false);
      // (The stream laid down in rings, not yet sunk in.)
      for (var pass = 0; pass < 2; pass++) {
        _strand(p, [
          for (var i = 0; i <= 44; i++)
            (
              64 + (36 - i * 0.75) * math.cos(i * 0.45),
              64 + (24 - i * 0.5) * math.sin(i * 0.45),
              2.2,
            ),
        ]);
      }
    },
  ),
  _p(
    'pool_arms',
    PaintGroup.pool,
    'Puddle with arms finding their way out',
    _floor,
    2,
    (p) {
      p.blob(60, 62, 30, k: 1.1, lump: 0.2, lobes: 6, shine: false);
      for (final (a, l) in [
        (0.3, 56.0),
        (1.5, 48.0),
        (2.7, 40.0),
        (4.4, 46.0),
      ]) {
        final b = a + p.rnd(-0.5, 0.5);
        final x = 60 + math.cos(b) * l, y = 62 + math.sin(b) * l;
        _strand(p, [
          (60 + math.cos(a) * 22, 62 + math.sin(a) * 22, 11),
          (60 + math.cos(a) * l * 0.7, 62 + math.sin(a) * l * 0.7, 6),
          (x, y, 6.5),
        ]);
        _dab(p, x, y, 8.5);
      }
    },
  ),
  // ----------------------------------------------------------- cartoon
  _p('toon_splat', PaintGroup.toon, 'Cartoon splat', _any, 1, (p) {
    _splat(p, 64, 64, 27, 54, 11, r0: 3.4, r1: 7, joined: 1);
    p._shine(56, 54, 24);
  }),
  _p('toon_star', PaintGroup.toon, 'Cartoon burst with fat arms', _any, 1, (p) {
    p.blob(64, 64, 22, lump: 0.1);
    for (var i = 0; i < 8; i++) {
      final a = i / 8 * 2 * _pi + p.rnd(-0.12, 0.12);
      final d = i.isEven ? 50.0 : 38.0;
      final x = 64 + math.cos(a) * d, y = 64 + math.sin(a) * d;
      p.line(64, 64, x, y, 9, 3.4);
      p.blob(x, y, i.isEven ? 7 : 5.5, lump: 0.02);
    }
  }),
  _p('toon_drops', PaintGroup.toon, 'Cartoon drops', _any, 0.4, (p) {
    for (final (x, y, r) in [
      (42.0, 46.0, 23.0),
      (92.0, 34.0, 14.0),
      (88.0, 88.0, 20.0),
      (34.0, 98.0, 11.0),
      (60.0, 112.0, 5.0),
    ]) {
      p.blob(x, y, r, lump: 0.03);
    }
  }),
  _p('toon_drips', PaintGroup.toon, 'Cartoon paint dripping down', _wall, 0.8, (
    p,
  ) {
    p.line(-6, 8, 134, 8, 17, 17);
    for (final (x, l, r) in [
      (12.0, 44.0, 7.0),
      (34.0, 82.0, 8.0),
      (56.0, 34.0, 6.0),
      (77.0, 96.0, 8.5),
      (99.0, 54.0, 7.0),
      (118.0, 74.0, 6.0),
    ]) {
      _drip(p, x, 14, l, r, wander: 0, bead: 1.2);
      p._shine(x + 2, 14 + l, r * 2.4);
    }
  }, lay: 'upright'),
  _p('toon_wave', PaintGroup.toon, 'Cartoon paint thrown one way', _any, 1.6, (
    p,
  ) {
    p.blob(28, 66, 21, lump: 0.12);
    for (final (a, l, r) in [
      (-0.95, 52.0, 4.0),
      (-0.55, 74.0, 6.5),
      (-0.27, 57.0, 4.5),
      (-0.08, 86.0, 8.0),
      (0.2, 62.0, 5.0),
      (0.42, 82.0, 6.0),
      (0.8, 50.0, 4.5),
    ]) {
      final x = 28 + math.cos(a) * l, y = 66 + math.sin(a) * l;
      _strand(p, [
        (28 + math.cos(a) * 12, 66 + math.sin(a) * 12, 9),
        (28 + math.cos(a) * l * 0.55, 66 + math.sin(a) * l * 0.55, r * 0.62),
        (x, y, r * 0.5),
      ]);
      p.blob(x, y, r, lump: 0.03);
    }
    p.blob(106, 34, 4.5, lump: 0.02);
    p.blob(118, 84, 3.6, lump: 0.02);
    p.blob(92, 116, 3.4, lump: 0.02);
  }, lay: 'along x'),
  _p('toon_puddle', PaintGroup.toon, 'Cartoon puddle', _floor, 1.2, (p) {
    p.blob(60, 64, 40, lump: 0.16, lobes: 6, sy: 0.8);
    p.blob(108, 100, 9, lump: 0.02);
    p.blob(20, 20, 6, lump: 0.02);
  }),
];
