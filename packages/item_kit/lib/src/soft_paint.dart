/// How things for the realistic characters are painted and lit: a page
/// twice as fine as the other items', painted as those characters'
/// clothes are (soft edges, folds, seams, stitching, shade where things
/// meet, calm colours, the owner's photo tiles as the grain), drawn
/// blended; and light that goes smoothly round what is round.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show clothAt, facetShade, photoTile;
import 'package:engine3d/engine3d.dart';

import 'geometry.dart' show Facets, Tex;
import 'paint.dart' show pageTexels;

/// Texels across a soft page.
const softPageSize = pageTexels * 2;

/// What a soft surface's grain is.
enum SoftKind {
  /// Tough woven nylon.
  cloth,

  /// Woven straps and bands.
  webbing,

  /// Netting and linings.
  mesh,
  plastic,
  rubber,

  /// Paint on sheet metal: chipped at edges by wear.
  paint,
  steel,
  brass,
  paper,
  foam,
}

double _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 1274126177) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  return ((h ^ (h >> 16)) & 0xffff) / 65535;
}

/// Smooth noise, 0..1.
double _noise(double x, double y, int seed) {
  final xi = x.floor(), yi = y.floor();
  double ease(double t) => t * t * (3 - 2 * t);
  final fx = ease(x - xi), fy = ease(y - yi);
  final a = _hash(xi, yi, seed) * (1 - fx) + _hash(xi + 1, yi, seed) * fx;
  final b =
      _hash(xi, yi + 1, seed) * (1 - fx) + _hash(xi + 1, yi + 1, seed) * fx;
  return a * (1 - fy) + b * fy;
}

double _step(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// A soft page: places handed out as they are asked for.
class SoftPage {
  SoftPage(this.wear, this.seed);

  /// How used it is, 0 (new) .. 1.
  final double wear;
  final int seed;
  final _rgb = Float32List(softPageSize * softPageSize * 3);
  var _x = 0, _y = 0, _row = 0;

  /// Texels kept round each place, painted as its edge is.
  static const _rim = 2;

  /// A place [w] by [h] texels of [kind] in [color], painted by [draw];
  /// what goes on it is told in its own texels, from its top left.
  Tex art(
    int w,
    int h,
    SoftKind kind,
    int color, [
    void Function(SoftArt a)? draw,
  ]) {
    const m = _rim * 2;
    if (_x + w + m > softPageSize) {
      _x = 0;
      _y += _row;
      _row = 0;
    }
    if (_x + w + m > softPageSize || _y + h + m > softPageSize) {
      throw StateError('The soft page is full ($w x $h at $_x, $_y)');
    }
    final a = SoftArt._(this, _x + _rim, _y + _rim, w, h, kind, color);
    a._ground();
    draw?.call(a);
    a._worn();
    final t = Tex((_x + _rim) / 2, (_y + _rim) / 2, w / 2, h / 2);
    _x += w + m;
    _row = math.max(_row, h + m);
    return t;
  }

  Uint32List finish() {
    final out = Uint32List(softPageSize * softPageSize);
    for (var i = 0; i < out.length; i++) {
      int ch(int k) => _rgb[i * 3 + k].round().clamp(0, 255);
      out[i] = 0xFF000000 | ch(0) << 16 | ch(1) << 8 | ch(2);
    }
    return out;
  }
}

/// A place of a soft page being painted. Everything has soft edges;
/// places may be between texels.
class SoftArt {
  SoftArt._(
    this._page,
    this._ox,
    this._oy,
    this.w,
    this.h,
    this.kind,
    this.color,
  );
  final SoftPage _page;
  final int _ox, _oy, w, h;
  final SoftKind kind;
  final int color;

  double get wear => _page.wear;

  /// The grain of [k] at a texel: about 1.
  double _grain(SoftKind k, int x, int y) {
    final gx = _ox + x, gy = _oy + y;
    double cloth(String id) => clothAt(id, gx, gy) ?? 0;
    double photo(String id) => photoTile(id)?.at(gx, gy) ?? 0;
    final slow = _noise(gx * 0.045, gy * 0.045, _page.seed) - 0.5;
    return switch (k) {
      SoftKind.cloth =>
        1 +
            slow * 0.1 +
            cloth('nylon_crinkle') * 0.05 +
            (((gx + gy) & 1) == 0 ? 0.018 : -0.018),
      SoftKind.webbing => 1 + slow * 0.06 + (gy.isEven ? 0.035 : -0.035),
      SoftKind.mesh => 1 + slow * 0.06 + cloth('mesh_white') * 0.16,
      SoftKind.plastic => 1 + slow * 0.05 + photo('plastic') * 0.035,
      SoftKind.rubber => 1 + slow * 0.05 + photo('rubber') * 0.08,
      SoftKind.paint => 1 + slow * 0.1 + photo('enamel') * 0.05,
      SoftKind.steel => 1 + slow * 0.14 + photo('enamel') * 0.07,
      SoftKind.brass => 1 + slow * 0.12,
      SoftKind.paper => 1 + slow * 0.05 + photo('paper') * 0.05,
      SoftKind.foam =>
        1 + slow * 0.05 + (_hash(gx, gy, _page.seed + 5) - 0.5) * 0.09,
    };
  }

  void _each(
    double x0,
    double y0,
    double x1,
    double y1,
    void Function(int x, int y, int i) at,
  ) {
    const m = SoftPage._rim;
    final ax = math.max(-m, x0.floor()), bx = math.min(w + m, x1.ceil() + 1);
    final ay = math.max(-m, y0.floor()), by = math.min(h + m, y1.ceil() + 1);
    for (var y = ay; y < by; y++) {
      for (var x = ax; x < bx; x++) {
        at(x, y, ((_oy + y) * softPageSize + _ox + x) * 3);
      }
    }
  }

  void _put(int i, int c, double a, double k) {
    if (a <= 0) return;
    final p = _page._rgb;
    for (var s = 0; s < 3; s++) {
      final v = (c >> (16 - s * 8) & 255) * k;
      p[i + s] += (v - p[i + s]) * a;
    }
  }

  void _times(int i, double k) {
    final p = _page._rgb;
    for (var s = 0; s < 3; s++) {
      // (Light goes to white, not past the colour.)
      p[i + s] = k <= 1
          ? p[i + s] * k
          : p[i + s] + (255 - p[i + s]) * (k - 1) * 0.6;
    }
  }

  void _ground() => _each(-9, -9, w + 9, h + 9, (x, y, i) {
    _put(i, color, 1, _grain(kind, x, y));
  });

  /// Lighter or darker by [k] (about 1) of each point (0..1 across and
  /// down).
  void light(double Function(double u, double v) k) =>
      _each(-9, -9, w + 9, h + 9, (x, y, i) {
        _times(i, k((x + 0.5) / w, (y + 0.5) / h));
      });

  /// How far (x, y) is out of a block with corners rounded by [r]
  /// (inside: below 0).
  static double _block(
    double px,
    double py,
    double x,
    double y,
    double w,
    double h,
    double r,
  ) {
    final qx = (px - x - w / 2).abs() - w / 2 + r;
    final qy = (py - y - h / 2).abs() - h / 2 + r;
    final ox = math.max(qx, 0.0), oy = math.max(qy, 0.0);
    return math.sqrt(ox * ox + oy * oy) + math.min(math.max(qx, qy), 0.0) - r;
  }

  /// A block of [c], its corners rounded by [r].
  void block(
    double x,
    double y,
    double w,
    double h,
    int c, {
    double r = 1,
    double a = 1,
    double soft = 0.7,
    SoftKind? as,
  }) => _each(x - 2, y - 2, x + w + 2, y + h + 2, (i, j, k) {
    final d = _block(i + 0.5, j + 0.5, x, y, w, h, r);
    _put(k, c, a * (1 - _step(-soft, soft, d)), _grain(as ?? kind, i, j));
  });

  /// The shade a thing [w] by [h] throws round itself: [k] dark, [blur]
  /// wide, moved by ([dx], [dy]).
  void shadow(
    double x,
    double y,
    double w,
    double h, {
    double r = 2,
    double k = 0.4,
    double blur = 6,
    double dx = 0,
    double dy = 1.5,
  }) => _each(x - blur * 2, y - blur * 2, x + w + blur * 2, y + h + blur * 2, (
    i,
    j,
    n,
  ) {
    final d = _block(i + 0.5, j + 0.5, x + dx, y + dy, w, h, r);
    _times(n, 1 - k * (1 - _step(-blur * 0.3, blur, d)));
  });

  /// A thing standing up off the cloth: its shade, itself, its top edge
  /// lit and its lower one dark; [puff] rounds it.
  void raised(
    double x,
    double y,
    double w,
    double h,
    int c, {
    double r = 2,
    double lift = 3,
    double puff = 0.12,
    SoftKind? as,
  }) {
    shadow(x, y, w, h, r: r, blur: lift * 1.8, dy: lift * 0.5, k: 0.42);
    block(x, y, w, h, c, r: r, as: as);
    _each(x - 1, y - 1, x + w + 1, y + h + 1, (i, j, n) {
      final d = _block(i + 0.5, j + 0.5, x, y, w, h, r);
      final inside = 1 - _step(-0.7, 0.7, d);
      if (inside <= 0) return;
      final v = (j + 0.5 - y) / h;
      final rim = 1 - _step(0, 2.2, -d);
      _times(
        n,
        1 +
            inside *
                ((0.5 - v) * 2 * puff + rim * (v < 0.5 ? 0.16 : -0.24) + 0.03),
      );
    });
  }

  /// A line of [c], [t] thick.
  void line(
    double x0,
    double y0,
    double x1,
    double y1,
    int c, {
    double t = 1,
    double a = 1,
    double soft = 0.6,
  }) => _along(x0, y0, x1, y1, t / 2 + soft, (n, d, s, l) {
    _put(n, c, a * (1 - _step(t / 2 - soft, t / 2 + soft, d.abs())), 1);
  });

  void _along(
    double x0,
    double y0,
    double x1,
    double y1,
    double wide,
    void Function(int n, double off, double at, double len) f, {
    double past = 0.5,
  }) {
    final dx = x1 - x0, dy = y1 - y0;
    final len = math.max(1e-6, math.sqrt(dx * dx + dy * dy));
    final ux = dx / len, uy = dy / len;
    _each(
      math.min(x0, x1) - wide - 1,
      math.min(y0, y1) - wide - 1,
      math.max(x0, x1) + wide + 1,
      math.max(y0, y1) + wide + 1,
      (i, j, n) {
        final px = i + 0.5 - x0, py = j + 0.5 - y0;
        final s = px * ux + py * uy, off = px * -uy + py * ux;
        if (s < -past || s > len + past || off.abs() > wide) return;
        f(n, off, s, len);
      },
    );
  }

  /// A seam: a sunk dark line with a lit lip.
  void seam(double x0, double y0, double x1, double y1, {double k = 1}) =>
      _along(x0, y0, x1, y1, 5, (n, d, s, l) {
        final g = math.exp(-d * d / 0.9), lip = math.exp(-(d - 2) * (d - 2));
        _times(n, 1 - 0.5 * k * g + 0.12 * k * lip);
      });

  /// A row of stitches in thread [c].
  void stitch(
    double x0,
    double y0,
    double x1,
    double y1,
    int c, {
    double len = 3,
    double gap = 2,
    double a = 0.7,
  }) => _along(x0, y0, x1, y1, 3, (n, d, s, l) {
    _times(n, 1 - 0.2 * math.exp(-d * d / 2));
    final t = s % (len + gap);
    if (t < len) _put(n, c, a * (1 - _step(0.2, 1.1, d.abs())), 1);
  });

  /// A fold in the cloth from one point to the other: a ridge [wide]
  /// texels across, lit on one side and dark on the other, dying out
  /// toward its ends ([k]: how deep; below 0: lit on the other side).
  void fold(
    double x0,
    double y0,
    double x1,
    double y1, {
    double wide = 6,
    double k = 0.22,
  }) => _along(x0, y0, x1, y1, wide * 2.4, (n, d, s, l) {
    final e = math.sin(math.pi * (s / l).clamp(0.0, 1.0));
    final p = d / wide;
    final up = math.exp(-(p + 0.55) * (p + 0.55) * 2.2);
    final dn = math.exp(-(p - 0.55) * (p - 0.55) * 2.2);
    _times(n, 1 + k * e * (up * 0.8 - dn));
  });

  /// Blots of [c] over [cover] of it, [size] texels across, as a
  /// camouflage cloth is printed.
  void blots(int c, double cover, int seed, {double size = 22}) =>
      _each(-9, -9, w + 9, h + 9, (x, y, i) {
        final n =
            _noise(x / size + 40, y / size + 40, seed) * 0.65 +
            _noise(x / size * 2.7 + 40, y / size * 2.7 + 40, seed + 9) * 0.35;
        final at = 0.72 - cover * 0.44;
        _put(i, c, _step(at - 0.02, at + 0.02, n), _grain(kind, x, y));
      });

  /// A soft round patch of light ([k] above 0) or shade.
  void glow(double cx, double cy, double rx, double ry, double k) =>
      _each(cx - rx, cy - ry, cx + rx, cy + ry, (i, j, n) {
        final dx = (i + 0.5 - cx) / rx, dy = (j + 0.5 - cy) / ry;
        final d = dx * dx + dy * dy;
        if (d < 1) _times(n, 1 + k * (1 - d) * (1 - d));
      });

  void disc(double cx, double cy, double r, int c, {double a = 1}) =>
      block(cx - r, cy - r, r * 2, r * 2, c, r: r, a: a);

  /// A strap lying across or down the cloth, its edges stitched.
  void strap(double x, double y, double w, double h, int c, {int? thread}) {
    raised(x, y, w, h, c, r: 1, lift: 2.4, puff: 0.05, as: SoftKind.webbing);
    if (thread == null) return;
    if (w > h) {
      stitch(x + 2, y + 2, x + w - 2, y + 2, thread, a: 0.35);
      stitch(x + 2, y + h - 2, x + w - 2, y + h - 2, thread, a: 0.35);
    } else {
      stitch(x + 2, y + 2, x + 2, y + h - 2, thread, a: 0.35);
      stitch(x + w - 2, y + 2, x + w - 2, y + h - 2, thread, a: 0.35);
    }
  }

  /// A zip from one point to the other: its tape and its teeth.
  void zip(double x0, double y0, double x1, double y1, int tape, int teeth) {
    line(x0, y0, x1, y1, tape, t: 9);
    _along(x0, y0, x1, y1, 7, (n, d, s, l) {
      _times(n, 1 - 0.35 * math.exp(-(d.abs() - 4.5) * (d.abs() - 4.5)));
      final up = (s % 3) < 1.6;
      if (d.abs() < 1.8) {
        _put(n, teeth, up ? 0.85 : 0.35, d < 0 ? 1.1 : 0.8);
      }
    });
  }

  /// A plus sign [size] across, its arms [t] thick.
  void cross(double cx, double cy, double size, double t, int c) {
    block(cx - t / 2, cy - size / 2, t, size, c, r: 0.6);
    block(cx - size / 2, cy - t / 2, size, t, c, r: 0.6);
  }

  /// [s] in plain letters cut with a stencil, [size] texels tall, its
  /// middle at ([cx], [cy]); [wide]: how broad its letters are, for a place
  /// that is stretched across.
  void text(
    String s,
    double cx,
    double cy,
    double size,
    int c, {
    double a = 1,
    double wide = 1,
  }) {
    final u = size / 5, k = u * wide, step = k * 2 + u * 1.9;
    var x = cx - (s.length * step - u * 0.9) / 2;
    final y = cy - size / 2;
    final thick = u * 0.36 * math.min(1.0, 0.4 + wide * 0.6);
    for (final ch in s.split('')) {
      for (final (x0, y0, x1, y1) in _strokes[ch] ?? const <_Stroke>[]) {
        _along(
          x + x0 * k + 0.5 * u,
          y + (y0 + 0.5) * u,
          x + x1 * k + 0.5 * u,
          y + (y1 + 0.5) * u,
          u,
          (n, d, s, l) {
            // (Round ends, so corners join softly.)
            final past = math.max(0.0, math.max(-s, s - l));
            final off = math.sqrt(d * d + past * past);
            _put(n, c, a * (1 - _step(thick, thick + 0.9, off)), 1);
          },
          past: u,
        );
      }
      x += step;
    }
  }

  /// Lines of print too small to read.
  void print(double x, double y, double w, int rows, int c, {double gap = 4}) {
    for (var r = 0; r < rows; r++) {
      var at = 0.0;
      final end = r == rows - 1 ? w * 0.6 : w;
      var k = 0;
      while (at < end) {
        final l = 3 + _hash(r, k++, _page.seed + 31) * 9;
        line(
          x + at,
          y + r * gap,
          x + math.min(at + l, end),
          y + r * gap,
          c,
          t: 1.1,
          a: 0.6,
        );
        at += l + 2.5;
      }
    }
  }

  /// Its use: rubbed edges are the painter's own ([rubbed]); here dust,
  /// stains, faded patches.
  void _worn() {
    final k = wear, seed = _page.seed;
    if (k <= 0.02) return;
    _each(-9, -9, w + 9, h + 9, (x, y, i) {
      final gx = (_ox + x).toDouble(), gy = (_oy + y).toDouble();
      final n =
          _noise(gx * 0.03, gy * 0.03, seed + 1) * 0.6 +
          _noise(gx * 0.11, gy * 0.11, seed + 2) * 0.4;
      final low = _step(0.35, 1, (y + 0.5) / h);
      final dirt = _step(0.52, 0.85, n + low * 0.12) * k;
      _put(i, 0xFF5E5140, dirt * 0.38, 1);
      final fade = _step(0.6, 0.9, 1 - n) * k;
      _put(i, 0xFFB9B2A4, fade * 0.16, 1);
      if (kind == SoftKind.paint || kind == SoftKind.steel) {
        final m =
            _noise(gx * 0.18, gy * 0.18, seed + 3) * 0.6 +
            _noise(gx * 0.5, gy * 0.5, seed + 4) * 0.4;
        final bare = _step(0.8 - k * 0.12, 0.86 - k * 0.12, m);
        _put(i, 0xFF6B4A36, bare * k * 0.8, 1);
      }
    });
  }

  /// Paint rubbed to bare metal along a line, more with wear.
  void rubbed(
    double x0,
    double y0,
    double x1,
    double y1,
    int under, {
    double wide = 3,
    double a = 0.7,
  }) => _along(x0, y0, x1, y1, wide, (n, d, s, l) {
    final m = _noise(s * 0.22, x0 + y0, _page.seed + 7);
    final reach = wide * (m - 0.35 + wear * 0.6);
    _put(n, under, a * (1 - _step(reach - 0.8, reach + 0.6, d.abs())), 1);
  });
}

typedef _Stroke = (double, double, double, double);

/// Letters as strokes on a grid 3 wide and 5 high.
const _strokes = <String, List<_Stroke>>{
  'A': [(0, 0, 0, 4), (2, 0, 2, 4), (0, 0, 2, 0), (0, 2.2, 2, 2.2)],
  'B': [
    (0, 0, 0, 4),
    (0, 0, 1.8, 0),
    (0, 2, 1.8, 2),
    (0, 4, 1.8, 4),
    (2, 0.4, 2, 1.6),
    (2, 2.4, 2, 3.6),
  ],
  'C': [(0, 0, 0, 4), (0, 0, 2, 0), (0, 4, 2, 4)],
  'D': [(0, 0, 0, 4), (0, 0, 1.7, 0), (0, 4, 1.7, 4), (2, 0.4, 2, 3.6)],
  'E': [(0, 0, 0, 4), (0, 0, 2, 0), (0, 2, 1.7, 2), (0, 4, 2, 4)],
  'F': [(0, 0, 0, 4), (0, 0, 2, 0), (0, 2, 1.7, 2)],
  'I': [(1, 0, 1, 4)],
  'L': [(0, 0, 0, 4), (0, 4, 2, 4)],
  'M': [(0, 0, 0, 4), (2, 0, 2, 4), (0, 0, 1, 1.8), (1, 1.8, 2, 0)],
  'N': [(0, 0, 0, 4), (2, 0, 2, 4), (0, 0, 2, 4)],
  'O': [(0, 0, 0, 4), (2, 0, 2, 4), (0, 0, 2, 0), (0, 4, 2, 4)],
  'P': [(0, 0, 0, 4), (0, 0, 2, 0), (2, 0, 2, 2), (0, 2, 2, 2)],
  'R': [(0, 0, 0, 4), (0, 0, 2, 0), (2, 0, 2, 2), (0, 2, 2, 2), (0.8, 2, 2, 4)],
  'S': [(0, 0, 2, 0), (0, 0, 0, 2), (0, 2, 2, 2), (2, 2, 2, 4), (0, 4, 2, 4)],
  'T': [(1, 0, 1, 4), (0, 0, 2, 0)],
  'U': [(0, 0, 0, 4), (2, 0, 2, 4), (0, 4, 2, 4)],
  'X': [(0, 0, 2, 4), (2, 0, 0, 4)],
  '0': [(0, 0, 0, 4), (2, 0, 2, 4), (0, 0, 2, 0), (0, 4, 2, 4)],
  '1': [(1, 0, 1, 4), (0.4, 0.4, 1, 0)],
  '2': [(0, 0, 2, 0), (2, 0, 2, 2), (0, 2, 2, 2), (0, 2, 0, 4), (0, 4, 2, 4)],
  '6': [(0, 0, 2, 0), (0, 0, 0, 4), (0, 2, 2, 2), (2, 2, 2, 4), (0, 4, 2, 4)],
  '9': [(0, 0, 2, 0), (0, 0, 0, 2), (0, 2, 2, 2), (2, 0, 2, 4), (0, 4, 2, 4)],
  'G': [
    (0, 0, 0, 4),
    (0, 0, 2, 0),
    (0, 4, 2, 4),
    (2, 2.2, 2, 4),
    (1.2, 2.2, 2, 2.2),
  ],
  'K': [(0, 0, 0, 4), (2, 0, 0, 2.2), (0.6, 1.8, 2, 4)],
  'H': [(0, 0, 0, 4), (2, 0, 2, 4), (0, 2, 2, 2)],
  'W': [(0, 0, 0.4, 4), (0.4, 4, 1, 1.6), (1, 1.6, 1.6, 4), (1.6, 4, 2, 0)],
  'Y': [(0, 0, 1, 2), (2, 0, 1, 2), (1, 2, 1, 4)],
  'Z': [(0, 0, 2, 0), (2, 0, 0, 4), (0, 4, 2, 4)],
  'V': [(0, 0, 1, 4), (1, 4, 2, 0)],
  '7': [(0, 0, 2, 0), (2, 0, 0.8, 4)],
  '3': [(0, 0, 2, 0), (2, 0, 2, 4), (0.4, 2, 2, 2), (0, 4, 2, 4)],
  '4': [(0, 0, 0, 2), (0, 2, 2, 2), (2, 0, 2, 4)],
  '5': [(0, 0, 2, 0), (0, 0, 0, 2), (0, 2, 2, 2), (2, 2, 2, 4), (0, 4, 2, 4)],
};

final _crease = math.cos(52 * math.pi / 180);

/// [m] with its faces' light and directions going smoothly into each
/// other where they meet flatter than a crease, and a little darker down
/// to the ground ([lo] to [hi]: the whole thing's foot and top).
Mesh softened(Mesh m, double lo, double hi) {
  final p = m.positions, n = m.normals;
  final at = <(int, int, int), List<int>>{};
  for (var i = 0; i < m.vertexCount; i++) {
    int r(int k) => (p[i * 3 + k] * 10000).round();
    (at[(r(0), r(1), r(2))] ??= []).add(i);
  }
  final nn = Float32List.fromList(n);
  final col = Uint32List(m.vertexCount);
  for (final same in at.values) {
    for (final i in same) {
      final own = Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2]);
      final sum = Vector3.zero();
      for (final j in same) {
        final o = Vector3(n[j * 3], n[j * 3 + 1], n[j * 3 + 2]);
        if (o.dot(own) >= _crease) sum.add(o);
      }
      final v = sum.length < 1e-9 ? own : sum.normalized();
      nn[i * 3] = v.x;
      nn[i * 3 + 1] = v.y;
      nn[i * 3 + 2] = v.z;
      final up = ((p[i * 3 + 1] - lo) / (hi - lo)).clamp(0.0, 1.0);
      final k = facetShade(v) * (0.84 + 0.16 * _step(0, 0.35, up));
      final c = (k.clamp(0.0, 1.0) * 255).round();
      col[i] = 0xFF000000 | c << 16 | c << 8 | c;
    }
  }
  return Mesh(
    positions: p,
    normals: nn,
    uvs: m.uvs,
    indices: m.indices,
    colors: col,
    sortOffsets: m.sortOffsets,
  );
}

/// A sheet of [cols] by [rows] cells through [at] (0..1 across, 0..1
/// down), its picture [t] laid on it; it faces the side from which
/// across goes right and down goes down ([flip]: the other).
void softSheet(
  Facets f,
  int cols,
  int rows,
  Vector3 Function(double u, double v) at,
  Tex t, {
  bool even = false,
  bool flip = false,
  (double, double) Function(double u, double v)? uv,
}) {
  for (var j = 0; j < rows; j++) {
    for (var i = 0; i < cols; i++) {
      final us = [i / cols, (i + 1) / cols], vs = [j / rows, (j + 1) / rows];
      final c = [
        (us[0], vs[0]),
        (us[1], vs[0]),
        (us[1], vs[1]),
        (us[0], vs[1]),
      ];
      final pts = <Vector3>[], uvs = <(double, double)>[];
      for (final (u, v) in c) {
        final q = at(u, v);
        if (pts.any((e) => (e - q).length < 1e-7)) continue;
        pts.add(q);
        final (tu, tv) = uv?.call(u, v) ?? (u, v);
        uvs.add(t.at(tu, tv));
      }
      if (pts.length < 3) continue;
      // (Each face told which side is out by its own corners.)
      void face(List<int> of) {
        final q = [for (final k in of) pts[k]];
        final n = Vector3.zero(), mid = Vector3.zero();
        for (var k = 0; k < q.length; k++) {
          n.add((q[k] - q[0]).cross(q[(k + 1) % q.length] - q[0]));
          mid.add(q[k]);
        }
        f.face(
          q,
          (p) => uvs[pts.indexWhere((e) => identical(e, p))],
          inside:
              mid / q.length.toDouble() + n.normalized() * (flip ? -1.0 : 1.0),
        );
      }

      // (Two triangles where the four corners do not lie flat.)
      final bent =
          pts.length == 4 &&
          (pts[1] - pts[0])
                  .cross(pts[2] - pts[0])
                  .normalized()
                  .dot(pts[3] - pts[0])
                  .abs() >
              1e-6;
      if (bent) {
        // ([even]: cut toward the middle, so all four quarters match and
        // no corner is left lying flat.)
        final far = (i * 2 + 1 - cols) * (j * 2 + 1 - rows) < 0;
        if (even && far) {
          face(const [0, 1, 3]);
          face(const [1, 2, 3]);
        } else {
          face(const [0, 1, 2]);
          face(const [0, 2, 3]);
        }
      } else {
        face([for (var k = 0; k < pts.length; k++) k]);
      }
    }
  }
}

/// How far down a solid through [rings] height [y] is, 0 (its top ring)
/// .. 1 (its lowest), as [softSolid] lays its picture.
double softDown(List<SoftRing> rings, double y) {
  final up = <double>[0];
  for (var i = 1; i < rings.length; i++) {
    final a = rings[i - 1], b = rings[i];
    final dy = b.y - a.y, dz = (b.cz + b.z) - (a.cz + a.z);
    up.add(up.last + math.sqrt(dy * dy + dz * dz));
  }
  for (var i = 1; i < rings.length; i++) {
    if (y <= rings[i].y) {
      final a = rings[i - 1].y, b = rings[i].y;
      final t = b == a ? 0.0 : ((y - a) / (b - a)).clamp(0.0, 1.0);
      return 1 - (up[i - 1] + (up[i] - up[i - 1]) * t) / up.last;
    }
  }
  return 0;
}

/// A stuffed pocket [w] by [h] standing [d] off what it is sewn to, open
/// at the back: [to] places its points (from its middle, z off the
/// cloth). Its picture [t] goes over its sides too ([softPadEdge]: how
/// much of it each side takes). [boxy]: its top is flat (something
/// stands in it).
void softPad(
  Facets f,
  double w,
  double h,
  double d,
  Vector3 Function(double x, double y, double z) to,
  Tex t, {
  bool boxy = false,
}) {
  final e = d * 0.8;
  List<(double, double)> across(double l, {bool flat = false}) => [
    (-l / 2, 0),
    if (flat) (-l / 2 + 0.0015, 0.92) else (-l / 2 + e * 0.28, 0.68),
    (-l / 2 + (flat ? e * 0.5 : e), flat ? 1.0 : 0.95),
    (0, 1.04),
    (l / 2 - e, 0.95),
    (l / 2 - e * 0.28, 0.68),
    (l / 2, 0),
  ];
  List<double> along(List<(double, double)> p) {
    final out = <double>[0];
    for (var i = 1; i < p.length; i++) {
      final dx = p[i].$1 - p[i - 1].$1, dz = (p[i].$2 - p[i - 1].$2) * d;
      out.add(out.last + math.sqrt(dx * dx + dz * dz));
    }
    return [for (final v in out) v / out.last];
  }

  final xs = across(w), ys = across(h, flat: boxy);
  final us = along(xs), vs = along(ys);
  final n = xs.length - 1;
  softSheet(
    f,
    n,
    n,
    (u, v) {
      final (x, a) = xs[(u * n).round()];
      final (y, b) = ys[(v * n).round()];
      return to(x, -y, d * math.min(a, 1.04) * math.min(b, 1.04));
    },
    t,
    even: true,
    uv: (u, v) => (us[(u * n).round()], vs[(v * n).round()]),
  );
}

/// The share of a [softPad]'s picture each of its sides takes across
/// [l], standing [d] off.
double softPadEdge(double l, double d) => d * 1.25 / (l + d * 1.0);

/// A band [wide] (along [side]) and [thick] following [path]: its
/// picture runs down it, its first point at the top, the outer face
/// being the one [side] x the way it goes points to.
void softBand(
  Facets f,
  List<Vector3> path,
  Vector3 side,
  double wide,
  double thick,
  Tex t, {
  Tex? inner,
}) {
  final s = side.normalized();
  final out = <Vector3>[];
  final len = <double>[0];
  for (var i = 0; i < path.length; i++) {
    final a = path[math.max(0, i - 1)];
    final b = path[math.min(path.length - 1, i + 1)];
    out.add(s.cross((b - a).normalized()).normalized());
    if (i > 0) len.add(len.last + (path[i] - path[i - 1]).length);
  }
  final n = path.length - 1;
  Vector3 at(int i, double a, double o) =>
      path[i] + s * (wide * a) + out[i] * (thick * o);
  int row(double v) => (v * n).round();
  double down(double v) => len[row(v)] / len.last;
  softSheet(
    f,
    1,
    n,
    (u, v) => at(row(v), u - 0.5, 0.5),
    t,
    uv: (u, v) => (u, down(v)),
    flip: true,
  );
  softSheet(
    f,
    1,
    n,
    (u, v) => at(row(v), u - 0.5, -0.5),
    inner ?? t,
    uv: (u, v) => (u, down(v)),
  );
  for (final e in const [-0.5, 0.5]) {
    softSheet(
      f,
      1,
      n,
      (u, v) => at(row(v), e, u - 0.5),
      t,
      uv: (u, v) => (e < 0 ? u * 0.06 : 1 - u * 0.06, down(v)),
      flip: e < 0,
    );
  }
  for (final i in [0, n]) {
    softSheet(
      f,
      1,
      1,
      (u, v) => at(i, u - 0.5, 0.5 - v),
      t,
      uv: (u, v) => (u, i == 0 ? v * 0.03 : 1 - v * 0.03),
      flip: i == n,
    );
  }
}

/// A level of a soft solid: its height, half its width and depth, how
/// square it is (2: an oval, 8: a box with small corners, infinite: a
/// box, of four sides) and where its
/// middle is.
class SoftRing {
  const SoftRing(
    this.y,
    this.x,
    this.z, {
    this.power = 5,
    this.cx = 0,
    this.cz = 0,
  });
  final double y, x, z, power, cx, cz;
}

/// Points spread evenly along the outline, the seam at the back.
List<(double, double)> _outline(SoftRing r, int sides) {
  // (A plain box: its four corners, the left side first, then the front.)
  if (r.power.isInfinite) {
    return [(-r.x, -r.z), (-r.x, r.z), (r.x, r.z), (r.x, -r.z)];
  }
  const fine = 240;
  final raw = [
    for (var i = 0; i <= fine; i++)
      () {
        final a = 2 * math.pi * i / fine + math.pi;
        final s = math.sin(a), c = math.cos(a), e = 2 / r.power;
        return (
          s.sign * math.pow(s.abs(), e) * r.x,
          c.sign * math.pow(c.abs(), e) * r.z,
        );
      }(),
  ];
  final len = <double>[0];
  for (var i = 0; i < fine; i++) {
    final dx = raw[i + 1].$1 - raw[i].$1, dz = raw[i + 1].$2 - raw[i].$2;
    len.add(len.last + math.sqrt(dx * dx + dz * dz));
  }
  final out = <(double, double)>[];
  var k = 0;
  for (var s = 0; s < sides; s++) {
    final want = len.last * s / sides;
    while (k < fine && len[k + 1] < want) {
      k++;
    }
    final t = (want - len[k]) / math.max(1e-9, len[k + 1] - len[k]);
    out.add((
      raw[k].$1 + (raw[k + 1].$1 - raw[k].$1) * t,
      raw[k].$2 + (raw[k + 1].$2 - raw[k].$2) * t,
    ));
  }
  return out;
}

/// How far out the side of a solid through [rings] is at height [y], as
/// it is really cut (flat between its [sides] points): toward +Z at
/// [across] (its x), or [toEnd] toward +X at [across] (its z).
double softReach(
  List<SoftRing> rings,
  int sides,
  double y,
  double across, {
  bool toEnd = false,
}) {
  var a = rings.first, b = rings[1];
  for (var i = 1; i < rings.length; i++) {
    a = rings[i - 1];
    b = rings[i];
    if (y <= b.y) break;
  }
  final t = ((y - a.y) / (b.y - a.y)).clamp(0.0, 1.0);
  final p = _outline(a, sides), q = _outline(b, sides);
  final at = [
    for (var i = 0; i < sides; i++)
      (
        a.cx + p[i].$1 + (b.cx + q[i].$1 - a.cx - p[i].$1) * t,
        a.cz + p[i].$2 + (b.cz + q[i].$2 - a.cz - p[i].$2) * t,
      ),
  ];
  var far = 0.0;
  for (var i = 0; i < sides; i++) {
    var (ax, az) = at[i];
    var (bx, bz) = at[(i + 1) % sides];
    if (toEnd) (ax, az, bx, bz) = (az, ax, bz, bx);
    if ((ax - across) * (bx - across) > 0 || ax == bx) continue;
    far = math.max(far, az + (bz - az) * (across - ax) / (bx - ax));
  }
  return far;
}

/// A solid through [rings], from the lowest up, [sides] points round:
/// [round] goes round it (its seam at the back) from the top ring to the
/// lowest, [top] and [low] lie on its ends (left out: open there).
void softSolid(
  Facets f,
  List<SoftRing> rings,
  Tex round, {
  int sides = 20,
  Tex? top,
  Tex? low,
}) {
  final pts = [
    for (final r in rings)
      [
        for (final (x, z) in _outline(r, sides))
          Vector3(r.cx + x, r.y, r.cz + z),
      ],
  ];
  // How far up its side each ring is, along the front.
  final up = <double>[0];
  for (var i = 1; i < rings.length; i++) {
    final a = pts[i - 1][sides ~/ 2], b = pts[i][sides ~/ 2];
    up.add(up.last + (b - a).length);
  }
  for (var i = 0; i + 1 < rings.length; i++) {
    softSheet(
      f,
      sides,
      1,
      (u, v) {
        final k = (u * sides).round() % sides;
        return v < 0.5 ? pts[i + 1][k] : pts[i][k];
      },
      round,
      uv: (u, v) => (u, 1 - (v < 0.5 ? up[i + 1] : up[i]) / up.last),
    );
  }
  void end(SoftRing r, List<Vector3> ring, Tex t, bool high) {
    f.face(
      ring,
      (p) => t.at(
        (p.x - r.cx) / r.x / 2 + 0.5,
        (high ? 1 : -1) * (p.z - r.cz) / r.z / 2 + 0.5,
      ),
      inside: Vector3(r.cx, r.y + (high ? -1 : 1), r.cz),
    );
  }

  if (low != null) end(rings.first, pts.first, low, false);
  if (top != null) end(rings.last, pts.last, top, true);
}

/// Folds here and there over a cloth, steered by [seed].
void softCreases(
  SoftArt a,
  int seed,
  int n, {
  double x0 = 0,
  double x1 = 1,
  double y0 = 0,
  double y1 = 1,
  double k = 0.13,
  double long = 40,
  double wide = 6,
}) {
  final r = math.Random(seed);
  for (var i = 0; i < n; i++) {
    final x = a.w * (x0 + (x1 - x0) * r.nextDouble());
    final y = a.h * (y0 + (y1 - y0) * r.nextDouble());
    final t = (r.nextDouble() - 0.5) * 1.5 + (r.nextBool() ? math.pi / 2 : 0.2);
    final l = long * (0.5 + r.nextDouble() * 0.7);
    a.fold(
      x - math.cos(t) * l / 2,
      y - math.sin(t) * l / 2,
      x + math.cos(t) * l / 2,
      y + math.sin(t) * l / 2,
      wide: wide * (0.6 + r.nextDouble() * 0.7),
      k: k * (r.nextBool() ? 1 : -1),
    );
  }
}

/// [c] lighter by [k], or darker below 0.
int softShade(int c, double k) {
  final to = k < 0 ? 0 : 255, a = k.abs();
  int ch(int s) {
    final v = c >> s & 255;
    return (v + (to - v) * a).round().clamp(0, 255) << s;
  }

  return 0xFF000000 | ch(16) | ch(8) | ch(0);
}
