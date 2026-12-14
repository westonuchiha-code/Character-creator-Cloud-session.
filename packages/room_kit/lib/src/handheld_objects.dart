/// Handheld LCD games, 1990s style, as small decorations: three shells
/// (the classic rounded one with corner bumpers, the wide quiz one with
/// side wings and a little keyboard, the tall one with a big speaker
/// grille), each shown three ways (lying loose, on a little plate stand,
/// sealed in a blister pack on a plain card): [handheldObjects], with
/// their colour slots and colourways ([handheldSlots],
/// [handheldColourways]: colourways.dart reads them).
///
/// No faceplate art, no text: plain plastic, rubbery buttons, a faded
/// screen (handheld_art.dart). About 13 × 11 × 2.5 cm, like the real
/// ones. Every piece is a closed outline pushed out from the face it sits
/// on, its bottom left open (it touches that face, never cuts into it);
/// the screen lies 2 mm deep in its raised bezel. A toy is built facing
/// +z, then laid down, stood up or carded. Front is +z.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';

typedef _P = (double, double);

/// Triangles in a toy's own space, each turned to face its [out] side.
class _Geo {
  final tris = <(Vector3, Vector3, Vector3, _P, _P, _P)>[];

  void tri(Vector3 a, Vector3 b, Vector3 c, _P ua, _P ub, _P uc, Vector3 out) {
    final n = (b - a).cross(c - a);
    if (n.length < 1e-12) return;
    if (n.dot(out) < 0) {
      tris.add((a, c, b, ua, uc, ub));
    } else {
      tris.add((a, b, c, ua, ub, uc));
    }
  }

  void quad(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d,
    _P ua,
    _P ub,
    _P uc,
    _P ud,
    Vector3 out,
  ) {
    tri(a, b, c, ua, ub, uc, out);
    tri(a, c, d, ua, uc, ud, out);
  }

  /// The triangles moved by [m] (turns and moves only), flat shaded.
  Mesh build(Matrix4 m) {
    final b = MeshBuilder();
    for (final (p0, p1, p2, u0, u1, u2) in tris) {
      final a = m.transformed3(p0.clone());
      final c = m.transformed3(p1.clone());
      final d = m.transformed3(p2.clone());
      final n = (c - a).cross(d - a)..normalize();
      final i = b.vertex(a.x, a.y, a.z, n.x, n.y, n.z, u0.$1, u0.$2);
      b.vertex(c.x, c.y, c.z, n.x, n.y, n.z, u1.$1, u1.$2);
      b.vertex(d.x, d.y, d.z, n.x, n.y, n.z, u2.$1, u2.$2);
      b.triangle(i, i + 1, i + 2);
    }
    return b.build();
  }

  /// Its lowest and highest z (a toy's back and front).
  (double, double) zRange() {
    var lo = double.infinity, hi = -double.infinity;
    for (final (a, b, c, _, _, _) in tris) {
      for (final v in [a, b, c]) {
        lo = math.min(lo, v.z);
        hi = math.max(hi, v.z);
      }
    }
    return (lo, hi);
  }
}

/// A piece of a toy: its triangles, colour, picture and group;
/// [inside]: only in a clear colourway (the board seen through it).
class _Piece {
  _Piece(
    this.geo,
    this.colour,
    this.tex, {
    this.group = 'body',
    this.inside = false,
  });
  final _Geo geo;
  final int colour;
  final String? tex;
  final String group;
  final bool inside;
}

Vector3 _v(_P p, double z) => Vector3(p.$1, p.$2, z);

/// [o] counter-clockwise (seen from +z).
List<_P> _ccw(List<_P> o) {
  var a = 0.0;
  for (var i = 0; i < o.length; i++) {
    final p = o[i], q = o[(i + 1) % o.length];
    a += p.$1 * q.$2 - q.$1 * p.$2;
  }
  return a >= 0 ? o : o.reversed.toList();
}

/// [o] (counter-clockwise) moved in by [by] (mitred corners).
List<_P> _inset(List<_P> o, double by) {
  final n = o.length;
  _P inward(_P a, _P b) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final l = math.sqrt(dx * dx + dy * dy);
    return l < 1e-12 ? (0, 0) : (-dy / l, dx / l);
  }

  return [
    for (var i = 0; i < n; i++)
      () {
        final n1 = inward(o[(i - 1 + n) % n], o[i]);
        final n2 = inward(o[i], o[(i + 1) % n]);
        var bx = n1.$1 + n2.$1, by2 = n1.$2 + n2.$2;
        final l = math.sqrt(bx * bx + by2 * by2);
        if (l < 1e-9) return o[i];
        bx /= l;
        by2 /= l;
        final cos = bx * n1.$1 + by2 * n1.$2;
        final d = math.min(by / math.max(cos, 0.3), by * 3);
        return (o[i].$1 + bx * d, o[i].$2 + by2 * d);
      }(),
  ];
}

_P _centre(List<_P> o) {
  var x = 0.0, y = 0.0;
  for (final p in o) {
    x += p.$1;
    y += p.$2;
  }
  return (x / o.length, y / o.length);
}

/// The bounds a picture is laid over once: (left, bottom, width, height).
typedef _Fit = (double, double, double, double);

_Fit _boundsOf(List<_P> o) {
  var x0 = double.infinity, y0 = double.infinity;
  var x1 = -double.infinity, y1 = -double.infinity;
  for (final (x, y) in o) {
    x0 = math.min(x0, x);
    y0 = math.min(y0, y);
    x1 = math.max(x1, x);
    y1 = math.max(y1, y);
  }
  return (x0, y0, x1 - x0, y1 - y0);
}

/// A flat cap over outline [o] at [z] facing [out] (a fan from its
/// middle: every outline here is star-shaped round it).
void _cap(_Geo g, List<_P> o, double z, Vector3 out, _Fit? fit, double rep) {
  _P uv(_P p) => fit == null
      ? (p.$1 / rep, -p.$2 / rep)
      : ((p.$1 - fit.$1) / fit.$3, 1 - (p.$2 - fit.$2) / fit.$4);
  final c = _centre(o);
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    g.tri(_v(c, z), _v(a, z), _v(b, z), uv(c), uv(a), uv(b), out);
  }
}

/// Outline [o] pushed out from [z0] to [z1], its top edge bevelled
/// [bevel] in; a back cap only if [back]. Pictures: tiled [rep] metres
/// a repeat, or laid once over [fit] on the top.
_Geo _prism(
  List<_P> o,
  double z0,
  double z1, {
  double bevel = 0,
  bool back = false,
  bool fitTop = false,
  double rep = 0.1,
}) {
  final g = _Geo();
  o = _ccw(o);
  final n = o.length;
  final zs = z1 - bevel;
  final top = bevel > 0 ? _inset(o, bevel) : o;
  final fit = fitTop ? _boundsOf(top) : null;
  var s = 0.0;
  for (var i = 0; i < n; i++) {
    final a = o[i], b = o[(i + 1) % n];
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final l = math.sqrt(dx * dx + dy * dy);
    if (l < 1e-9) continue;
    final out = Vector3(dy / l, -dx / l, 0);
    _P uv(double along, double z) =>
        fit != null ? (0.04, 0.04) : ((s + along) / rep, (z1 - z) / rep);
    g.quad(
      _v(a, z0),
      _v(b, z0),
      _v(b, zs),
      _v(a, zs),
      uv(0, z0),
      uv(l, z0),
      uv(l, zs),
      uv(0, zs),
      out,
    );
    if (bevel > 0) {
      final ta = top[i], tb = top[(i + 1) % n];
      g.quad(
        _v(a, zs),
        _v(b, zs),
        _v(tb, z1),
        _v(ta, z1),
        uv(0, zs),
        uv(l, zs),
        uv(l, z1),
        uv(0, z1),
        out + Vector3(0, 0, 1),
      );
    }
    s += l;
  }
  _cap(g, top, z1, Vector3(0, 0, 1), fit, rep);
  if (back) _cap(g, o, z0, Vector3(0, 0, -1), fit, rep);
  return g;
}

/// A rounded rectangle, counter-clockwise, [seg] steps a corner.
List<_P> _rr(
  double cx,
  double cy,
  double w,
  double h,
  double r, {
  int seg = 3,
}) {
  final x = w / 2 - r, y = h / 2 - r;
  return [
    for (final (ox, oy, a0) in [
      (x, -y, -90.0),
      (x, y, 0.0),
      (-x, y, 90.0),
      (-x, -y, 180.0),
    ])
      for (var k = 0; k <= seg; k++)
        () {
          final a = (a0 + 90 * k / seg) * math.pi / 180;
          return (cx + ox + r * math.cos(a), cy + oy + r * math.sin(a));
        }(),
  ];
}

List<_P> _circle(double cx, double cy, double r, {int seg = 10}) => [
  for (var k = 0; k < seg; k++)
    (
      cx + r * math.cos(2 * math.pi * k / seg),
      cy + r * math.sin(2 * math.pi * k / seg),
    ),
];

/// A pill [w] long and [h] across (along x).
List<_P> _pill(double cx, double cy, double w, double h, {int seg = 4}) {
  final r = h / 2, x = w / 2 - r;
  return [
    for (var k = 0; k <= seg; k++)
      () {
        final a = (-90 + 180 * k / seg) * math.pi / 180;
        return (cx + x + r * math.cos(a), cy + r * math.sin(a));
      }(),
    for (var k = 0; k <= seg; k++)
      () {
        final a = (90 + 180 * k / seg) * math.pi / 180;
        return (cx - x + r * math.cos(a), cy + r * math.sin(a));
      }(),
  ];
}

/// A raised bezel: a band between [outer] and [inner] (the same count,
/// point for point) from the face [z0] up to [z1]; its inside wall only
/// down to the screen at [zIn].
_Geo _rim(List<_P> outer, List<_P> inner, double z0, double zIn, double z1) {
  final g = _Geo();
  outer = _ccw(outer);
  inner = _ccw(inner);
  final n = outer.length;
  const uv = (0.3, 0.3);
  for (var i = 0; i < n; i++) {
    final a = outer[i], b = outer[(i + 1) % n];
    final c = inner[i], d = inner[(i + 1) % n];
    final ox = b.$1 - a.$1, oy = b.$2 - a.$2;
    g.quad(
      _v(a, z0),
      _v(b, z0),
      _v(b, z1),
      _v(a, z1),
      uv,
      uv,
      uv,
      uv,
      Vector3(oy, -ox, 0),
    );
    g.quad(
      _v(a, z1),
      _v(b, z1),
      _v(d, z1),
      _v(c, z1),
      uv,
      uv,
      uv,
      uv,
      Vector3(0, 0, 1),
    );
    final ix = d.$1 - c.$1, iy = d.$2 - c.$2;
    g.quad(
      _v(c, zIn),
      _v(d, zIn),
      _v(d, z1),
      _v(c, z1),
      uv,
      uv,
      uv,
      uv,
      Vector3(-iy, ix, 0),
    );
  }
  return g;
}

/// A rubber bumper round corner [k] (0 bottom right, then on
/// counter-clockwise) of rounded rectangle [o] ([seg] steps a corner):
/// [wide] out from the shell, [run] along each edge past the curve, from
/// [z0] to [z1]; its inside lips reach in to the shell's back (0) and
/// to its bevel ([zBevel]).
_Geo _bumper(
  List<_P> o,
  int k,
  int seg,
  double wide,
  double run,
  double z0,
  double z1,
  double zBevel,
) {
  final g = _Geo();
  final n = o.length;
  final first = k * (seg + 1), last = first + seg;
  _P unit(double x, double y) {
    final l = math.sqrt(x * x + y * y);
    return (x / l, y / l);
  }

  // The edge directions into and out of the curve.
  final pin = o[(first - 1 + n) % n], p0 = o[first];
  final pl = o[last], pout = o[(last + 1) % n];
  final dIn = unit(p0.$1 - pin.$1, p0.$2 - pin.$2);
  final dOut = unit(pout.$1 - pl.$1, pout.$2 - pl.$2);
  // Points along the shell's outline, and their outward normals.
  final ins = <_P>[
    (p0.$1 - dIn.$1 * run, p0.$2 - dIn.$2 * run),
    for (var i = first; i <= last; i++) o[i],
    (pl.$1 + dOut.$1 * run, pl.$2 + dOut.$2 * run),
  ];
  final mid = <_P>[for (var i = first; i <= last; i++) o[i]];
  final c = (
    (mid.first.$1 + mid.last.$1) / 2 - 0,
    (mid.first.$2 + mid.last.$2) / 2,
  );
  _P outward(int i) {
    if (i == 0) return (dIn.$2, -dIn.$1);
    if (i == ins.length - 1) return (dOut.$2, -dOut.$1);
    // (On the curve: away from the curve's middle.)
    final p = ins[i];
    final a = ins[i - 1], b = ins[i + 1];
    final t = unit(b.$1 - a.$1, b.$2 - a.$2);
    final nn = (t.$2, -t.$1);
    return nn.$1 * (p.$1 - c.$1) + nn.$2 * (p.$2 - c.$2) >= 0
        ? nn
        : (-nn.$1, -nn.$2);
  }

  final outs = [
    for (var i = 0; i < ins.length; i++)
      (ins[i].$1 + outward(i).$1 * wide, ins[i].$2 + outward(i).$2 * wide),
  ];
  const rep = 0.08;
  var s = 0.0;
  for (var i = 0; i + 1 < ins.length; i++) {
    final a = ins[i], b = ins[i + 1], oa = outs[i], ob = outs[i + 1];
    final l = math.sqrt(
      (ob.$1 - oa.$1) * (ob.$1 - oa.$1) + (ob.$2 - oa.$2) * (ob.$2 - oa.$2),
    );
    final nrm = Vector3(
      outward(i).$1 + outward(i + 1).$1,
      outward(i).$2 + outward(i + 1).$2,
      0,
    );
    _P uv(double along, double v) => ((s + along) / rep, v / rep);
    // Front and back rings.
    for (final (z, up) in [(z1, 1.0), (z0, -1.0)]) {
      g.quad(
        _v(a, z),
        _v(b, z),
        _v(ob, z),
        _v(oa, z),
        uv(0, 0),
        uv(l, 0),
        uv(l, wide),
        uv(0, wide),
        Vector3(0, 0, up),
      );
    }
    // The outside wall.
    g.quad(
      _v(oa, z0),
      _v(ob, z0),
      _v(ob, z1),
      _v(oa, z1),
      uv(0, 0),
      uv(l, 0),
      uv(l, z1 - z0),
      uv(0, z1 - z0),
      nrm,
    );
    // The lips inside, over the shell's front and back edges.
    for (final (lo, hi) in [(zBevel, z1), (z0, 0.0)]) {
      g.quad(
        _v(a, lo),
        _v(b, lo),
        _v(b, hi),
        _v(a, hi),
        uv(0, 0),
        uv(l, 0),
        uv(l, hi - lo),
        uv(0, hi - lo),
        -nrm,
      );
    }
    s += l;
  }
  // The ends.
  for (final (i, d) in [(0, -1.0), (ins.length - 1, 1.0)]) {
    final t = i == 0 ? dIn : dOut;
    final a = ins[i], oa = outs[i];
    g.quad(
      _v(a, z0),
      _v(oa, z0),
      _v(oa, z1),
      _v(a, z1),
      (0, 0),
      (wide / rep, 0),
      (wide / rep, (z1 - z0) / rep),
      (0, (z1 - z0) / rep),
      Vector3(t.$1 * d, t.$2 * d, 0),
    );
  }
  return g;
}

/// A d-pad: a cross [arm] from its middle to each end, [half] across.
List<_P> _cross(double cx, double cy, double arm, double half) => [
  for (final (x, y) in [
    (half, -arm),
    (half, -half),
    (arm, -half),
    (arm, half),
    (half, half),
    (half, arm),
    (-half, arm),
    (-half, half),
    (-arm, half),
    (-arm, -half),
    (-half, -half),
    (-half, -arm),
  ])
    (cx + x, cy + y),
];

/// Half a disc ([right] or left), [gap] off the middle line.
List<_P> _halfDisc(
  double cx,
  double cy,
  double r,
  double gap, {
  required bool right,
}) {
  const seg = 6;
  final a0 = right ? -90.0 : 90.0;
  final x = cx + (right ? gap : -gap);
  return [
    for (var k = 0; k <= seg; k++)
      () {
        final a = (a0 + 180 * k / seg) * math.pi / 180;
        return (x + r * math.cos(a), cy + r * math.sin(a));
      }(),
  ];
}

// --------------------------------------------------------------- shells

const _ink = 0xFF2A2832;
const _white = 0xFFFFFFFF;
const _bubble = 0xFFE6EEF2;

/// A shell's colours: plastic, trim (bumpers, small buttons, keys) and
/// the big buttons, and its card.
class _Colours {
  const _Colours(this.body, this.trim, this.accent, this.card);
  final int body, trim, accent, card;
}

const _classicCols = _Colours(0xFFD8303C, 0xFFF4C82C, 0xFFF0A81C, 0xFF2C6AD8);
const _quizCols = _Colours(0xFFB49CF0, 0xFF2CB8C8, 0xFFF0388C, 0xFFF0D23A);
const _tallCols = _Colours(0xFF6CB4E8, 0xFFF0D440, 0xFFF04C92, 0xFF8C3AC0);

/// What a toy is made of: its pieces (in its own space: face toward +z,
/// back at about z = 0, middle at the origin) and its size.
class _Toy {
  _Toy(this.pieces, this.w, this.h);
  final List<_Piece> pieces;
  final double w, h;

  (double, double) zRange() {
    var lo = double.infinity, hi = -double.infinity;
    for (final p in pieces) {
      final (a, b) = p.geo.zRange();
      lo = math.min(lo, a);
      hi = math.max(hi, b);
    }
    return (lo, hi);
  }
}

/// The parts every shell has on its face [t]: the bezel and the screen.
List<_Piece> _screen(List<_P> outer, List<_P> inner, double t) => [
  _Piece(_rim(outer, inner, t, t + 0.002, t + 0.0035), _ink, 'hh_shell'),
  _Piece(
    () {
      final g = _Geo();
      final o = _ccw(inner);
      _cap(g, o, t + 0.002, Vector3(0, 0, 1), _boundsOf(o), 1);
      return g;
    }(),
    _white,
    'hh_lcd',
  ),
];

const _board = 0xFF2E8A4E, _chip = 0xFF24222A, _module = 0xFF4A4852;
const _cell = 0xFF3A6AC8;

/// What a clear shell shows inside ([_Piece.inside]): the green board
/// ([board], from z 4 mm up 1.5 mm) with its [chips] ((x, y, w, h) on
/// it), the screen's module under the face's [screen] up to 2.5 mm under
/// the face [t], the speaker under its grille ([speaker]: x, y, r) and
/// the batteries ([cells]: (x, y, w, h), lying on the board).
List<_Piece> _inside(
  double t, {
  required List<_P> board,
  required List<_P> screen,
  List<(double, double, double, double)> chips = const [],
  (double, double, double)? speaker,
  (double, double, double, double)? cells,
}) {
  const b0 = 0.004, b1 = 0.0055;
  _Piece p(_Geo g, int c) => _Piece(g, c, null, inside: true);
  return [
    p(_prism(board, b0, b1, back: true), _board),
    for (final (x, y, w, h) in chips)
      p(_prism(_rr(x, y, w, h, 0.0006, seg: 1), b1, b1 + 0.0018), _chip),
    p(_prism(screen, t - 0.009, t - 0.0025, back: true), _module),
    if (speaker case (final x, final y, final r))
      p(
        _prism(_circle(x, y, r, seg: 12), t - 0.012, t - 0.0025, back: true),
        _chip,
      ),
    if (cells case (final x, final y, final w, final h))
      p(_prism(_rr(x, y, w, h, 0.002), b1, b1 + 0.009, bevel: 0.0015), _cell),
  ];
}

_Piece _button(List<_P> o, double t, double h, double bevel, int c) =>
    _Piece(_prism(o, t, t + h, bevel: bevel, rep: 0.08), c, 'hh_rubber');

/// The classic: a rounded oblong with rubber bumpers on its corners, a
/// rocker on the left, two pill buttons on the right, a row of four
/// small ones and speaker slots under the screen.
_Toy _classic(_Colours c) {
  const w = 0.13, h = 0.11, t = 0.022, bevel = 0.003, seg = 3;
  final o = _rr(0, 0, w, h, 0.015, seg: seg);
  return _Toy(
    [
      _Piece(_prism(o, 0, t, bevel: bevel, back: true), c.body, 'hh_shell'),
      for (var k = 0; k < 4; k++)
        _Piece(
          _bumper(o, k, seg, 0.004, 0.016, -0.0015, t + 0.0015, t - bevel),
          c.trim,
          'hh_rubber',
        ),
      ..._screen(
        _rr(0, 0.017, 0.066, 0.048, 0.005),
        _rr(0, 0.017, 0.054, 0.038, 0.002),
        t,
      ),
      for (final right in [false, true])
        _button(
          _halfDisc(-0.043, -0.014, 0.0135, 0.0008, right: right),
          t,
          0.0035,
          0.001,
          c.accent,
        ),
      for (final y in [-0.006, -0.024])
        _button(_pill(0.044, y, 0.024, 0.010), t, 0.003, 0.0008, c.accent),
      for (var i = 0; i < 4; i++)
        _button(
          _pill(-0.0165 + i * 0.011, -0.016, 0.0075, 0.0035, seg: 2),
          t,
          0.002,
          0.0005,
          c.trim,
        ),
      _Piece(
        _prism(
          _rr(0, -0.036, 0.036, 0.013, 0.003),
          t,
          t + 0.002,
          bevel: 0.0006,
          fitTop: true,
        ),
        c.body,
        'hh_grille',
      ),
      ..._inside(
        t,
        board: _rr(0, -0.004, 0.11, 0.09, 0.006),
        screen: _rr(0, 0.017, 0.056, 0.040, 0.003),
        chips: const [
          (-0.034, -0.034, 0.014, 0.012),
          (0.034, -0.034, 0.012, 0.009),
          (0.045, 0.026, 0.011, 0.011),
        ],
        speaker: (0, -0.036, 0.011),
        cells: (-0.043, 0.018, 0.016, 0.03),
      ),
    ],
    w + 0.008,
    h + 0.008,
  );
}

/// The quiz one: wide, its wings tapering out either side, a wide
/// screen, a keyboard block, a round button on the left wing and two
/// pills on the right.
_Toy _quiz(_Colours c) {
  const t = 0.020, bevel = 0.003;
  const half = <_P>[
    (0.050, -0.0425),
    (0.057, -0.0405),
    (0.062, -0.035),
    (0.068, -0.030),
    (0.077, -0.027),
    (0.085, -0.021),
    (0.0895, -0.011),
    (0.091, 0),
  ];
  final o = <_P>[
    for (final (x, y) in half) (x, y),
    for (final (x, y) in half.reversed.skip(1)) (x, -y),
    for (final (x, y) in half) (-x, -y),
    for (final (x, y) in half.reversed.skip(1)) (-x, y),
  ];
  return _Toy(
    [
      _Piece(_prism(o, 0, t, bevel: bevel, back: true), c.body, 'hh_shell'),
      ..._screen(
        _rr(0, 0.018, 0.076, 0.032, 0.004),
        _rr(0, 0.018, 0.066, 0.024, 0.002),
        t,
      ),
      for (var i = 0; i < 4; i++)
        _button(
          _pill(-0.018 + i * 0.012, -0.0035, 0.008, 0.0035, seg: 2),
          t,
          0.002,
          0.0005,
          c.trim,
        ),
      _Piece(
        _prism(
          _rr(0, -0.0245, 0.066, 0.025, 0.003),
          t,
          t + 0.0025,
          bevel: 0.0006,
          fitTop: true,
        ),
        c.trim,
        'hh_keys',
      ),
      _button(_circle(-0.070, 0.002, 0.0095), t, 0.0035, 0.001, c.accent),
      for (final y in [0.009, -0.007])
        _button(_pill(0.070, y, 0.016, 0.0085), t, 0.003, 0.0008, c.accent),
      ..._inside(
        t,
        board: _rr(0, -0.004, 0.12, 0.06, 0.006),
        screen: _rr(0, 0.018, 0.068, 0.026, 0.002),
        chips: const [
          (-0.036, -0.022, 0.014, 0.012),
          (0.036, -0.022, 0.012, 0.01),
          (0, -0.024, 0.022, 0.008),
        ],
        cells: (-0.048, 0.004, 0.018, 0.028),
      ),
    ],
    0.182,
    0.085,
  );
}

/// The tall one: wider at the shoulders, the screen up top, a row of
/// four small buttons, a d-pad and a round button, a big speaker grille
/// at the bottom.
_Toy _tall(_Colours c) {
  const t = 0.024, bevel = 0.003, seg = 3;
  final o = <_P>[
    for (final (cx, cy, r, a0) in const [
      (0.031, -0.0605, 0.012, -90.0),
      (0.032, 0.0565, 0.016, 0.0),
      (-0.032, 0.0565, 0.016, 90.0),
      (-0.031, -0.0605, 0.012, 180.0),
    ])
      for (var k = 0; k <= seg; k++)
        () {
          final a = (a0 + 90 * k / seg) * math.pi / 180;
          return (cx + r * math.cos(a), cy + r * math.sin(a));
        }(),
  ];
  return _Toy(
    [
      _Piece(_prism(o, 0, t, bevel: bevel, back: true), c.body, 'hh_shell'),
      ..._screen(
        _rr(0, 0.036, 0.060, 0.050, 0.005),
        _rr(0, 0.036, 0.050, 0.040, 0.002),
        t,
      ),
      for (var i = 0; i < 4; i++)
        _button(
          _pill(-0.018 + i * 0.012, 0.003, 0.008, 0.0035, seg: 2),
          t,
          0.002,
          0.0005,
          c.trim,
        ),
      _button(
        _cross(-0.024, -0.019, 0.0125, 0.0042),
        t,
        0.0035,
        0.0007,
        c.accent,
      ),
      _button(_circle(0.025, -0.019, 0.0105), t, 0.0035, 0.001, c.trim),
      _Piece(
        _prism(
          _rr(0, -0.050, 0.058, 0.028, 0.004),
          t,
          t + 0.002,
          bevel: 0.0006,
          fitTop: true,
        ),
        c.body,
        'hh_grille',
      ),
      ..._inside(
        t,
        board: _rr(0, -0.005, 0.07, 0.12, 0.006),
        screen: _rr(0, 0.036, 0.052, 0.042, 0.002),
        chips: const [
          (-0.02, -0.015, 0.012, 0.012),
          (0.02, -0.015, 0.012, 0.009),
          (0, 0.006, 0.02, 0.008),
        ],
        speaker: (0, -0.05, 0.013),
      ),
    ],
    0.096,
    0.145,
  );
}

// -------------------------------------------------------------- display

void _add(ShapeKit k, List<_Piece> ps, Matrix4 m) {
  for (final p in ps) {
    k.mesh(
      p.geo.build(m),
      p.colour,
      group: p.group,
      tex: p.tex,
      map: p.tex == null ? null : const TexMap.mesh(),
      inside: p.inside,
    );
  }
}

/// Lying loose on its back, turned [yaw].
void _loose(ShapeKit k, _Toy toy, double yaw) {
  final (lo, _) = toy.zRange();
  _add(
    k,
    toy.pieces,
    Matrix4.translation(Vector3(0, -lo, 0)) *
        Matrix4.rotationY(yaw) *
        Matrix4.rotationX(-math.pi / 2),
  );
}

/// The stand's lean back from upright.
const _lean = 0.27;
const _wood = 0xFFF0E4D8;

/// A shape pushed out along x from [x0] to [x1]: a convex [profile] of
/// (z, y) points; its sides along the profile, but those of [skip]
/// (edge i: from point i to the next) left out (they lie on something).
_Geo _alongX(
  List<_P> profile,
  double x0,
  double x1, {
  Set<int> skip = const {},
}) {
  final g = _Geo();
  const rep = 0.25;
  final n = profile.length;
  final c = _centre(profile);
  Vector3 at(double x, _P p) => Vector3(x, p.$2, p.$1);
  for (final (x, d) in [(x0, -1.0), (x1, 1.0)]) {
    for (var i = 0; i < n; i++) {
      final a = profile[i], b = profile[(i + 1) % n];
      g.tri(
        at(x, c),
        at(x, a),
        at(x, b),
        (c.$1 / rep, -c.$2 / rep),
        (a.$1 / rep, -a.$2 / rep),
        (b.$1 / rep, -b.$2 / rep),
        Vector3(d, 0, 0),
      );
    }
  }
  for (var i = 0; i < n; i++) {
    if (skip.contains(i)) continue;
    final a = profile[i], b = profile[(i + 1) % n];
    // (Outward: away from the profile's middle.)
    final mz = (a.$1 + b.$1) / 2 - c.$1, my = (a.$2 + b.$2) / 2 - c.$2;
    final l = math.sqrt(
      (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
    );
    g.quad(
      at(x0, a),
      at(x1, a),
      at(x1, b),
      at(x0, b),
      (x0 / rep, 0),
      (x1 / rep, 0),
      (x1 / rep, l / rep),
      (x0 / rep, l / rep),
      Vector3(0, my, mz),
    );
  }
  return g;
}

/// Stood on a little wooden plate stand [stand] wide, leaning back on its
/// rest ([rest] tall): a base, a lip in front, the rest and a strut
/// behind. [y0]: the thing's bottom; [lo], [hi]: its back and front.
void _onStand(
  ShapeKit k,
  List<_Piece> ps,
  double y0,
  double lo,
  double hi, {
  required double stand,
  required double rest,
}) {
  const base = 0.004, gap = 0.001, thick = 0.004;
  final s = math.sin(_lean), c = math.cos(_lean);
  _add(
    k,
    ps,
    Matrix4.translation(Vector3(0, base, 0)) *
        Matrix4.rotationX(-_lean) *
        Matrix4.translation(Vector3(0, -y0, -lo)),
  );
  // A point [along] up the thing's back and [off] behind it, (z, y).
  _P back(double along, double off) =>
      (-along * s - off * c, base + along * c - off * s);
  final front = (hi - lo) * c;
  final x0 = -stand / 2, x1 = stand / 2;
  // The rest and the strut: their feet on the base.
  final f0 = back(gap * s / c, gap),
      b0 = back((gap + thick) * s / c, gap + thick);
  final restP = [f0, back(rest, gap), back(rest, gap + thick), b0];
  final e = back(rest * 0.6, gap + thick),
      f = back(rest * 0.6 - 0.01, gap + thick);
  final zs = e.$1 - 0.036;
  final strut = [e, (zs, base), (zs + 0.009, base), f];
  final pieces = [
    // The base (its back past the strut's foot) and the lip on it.
    _alongX(
      [
        (zs - 0.006, 0),
        (front + gap + 0.005, 0),
        (front + gap + 0.005, base),
        (zs - 0.006, base),
      ],
      x0,
      x1,
    ),
    _alongX(
      [
        (front + gap, base),
        (front + gap + 0.005, base),
        (front + gap + 0.005, base + 0.008),
        (front + gap, base + 0.008),
      ],
      x0,
      x1,
      skip: {0},
    ),
    _alongX(restP, x0 * 0.8, x1 * 0.8, skip: {3}),
    _alongX(strut, -0.006, 0.006, skip: {1, 3}),
  ];
  for (final g in pieces) {
    k.mesh(
      g.build(Matrix4.identity()),
      _wood,
      tex: 'wood',
      map: const TexMap.mesh(),
    );
  }
}

/// On a little stand.
void _standing(ShapeKit k, _Toy toy) {
  final (lo, hi) = toy.zRange();
  _onStand(k, toy.pieces, -toy.h / 2, lo, hi, stand: 0.07, rest: 0.07);
}

/// Sealed in a blister pack (a clear bubble on a plain card), the card
/// on a stand.
void _carded(ShapeKit k, _Toy toy, int card) {
  const cardT = 0.0015, gap = 0.001, bottom = 0.025, top = 0.05;
  final cw = toy.w + 0.03, ch = toy.h + bottom + top;
  final (lo, hi) = toy.zRange();
  final mid = bottom + toy.h / 2;
  final face = cardT + gap + hi - lo;
  final ps = <_Piece>[
    _Piece(
      () {
        final g = _prism(_rr(0, ch / 2, cw, ch, 0.006), 0, cardT, back: true);
        // (The card's picture once over each face.)
        final fit = (-cw / 2, 0.0, cw, ch);
        final out = _Geo();
        for (final (a, b, cc, _, _, _) in g.tris) {
          final flat = (a.z - b.z).abs() < 1e-9 && (a.z - cc.z).abs() < 1e-9;
          _P uv(Vector3 v) => flat
              ? ((v.x - fit.$1) / fit.$3, 1 - (v.y - fit.$2) / fit.$4)
              : (0.02, 0.5);
          out.tris.add((a, b, cc, uv(a), uv(b), uv(cc)));
        }
        return out;
      }(),
      card,
      'hh_card',
    ),
    for (final p in toy.pieces)
      _Piece(
        () {
          final m = Matrix4.translation(Vector3(0, mid, cardT + gap - lo));
          final g = _Geo();
          for (final (a, b, cc, ua, ub, uc) in p.geo.tris) {
            g.tris.add((
              m.transformed3(a.clone()),
              m.transformed3(b.clone()),
              m.transformed3(cc.clone()),
              ua,
              ub,
              uc,
            ));
          }
          return g;
        }(),
        p.colour,
        p.tex,
        group: p.group,
        inside: p.inside,
      ),
    // The bubble: open onto the card, bevelled round its top.
    _Piece(
      _prism(
        _rr(0, mid, toy.w + 0.012, toy.h + 0.012, 0.012),
        cardT,
        face + 0.004,
        bevel: 0.005,
      ),
      _bubble,
      null,
      group: 'clear',
    ),
  ];
  _onStand(k, ps, 0, 0, face + 0.004, stand: 0.1, rest: 0.13);
}

// ------------------------------------------------------------ catalogue

/// The highest point of [shape] (an object's height).
double _top(void Function(ShapeKit k) shape) {
  final k = ShapeKit();
  shape(k);
  var top = 0.0;
  for (final p in k.parts) {
    final b = p.mesh.bounds;
    top = math.max(top, b[4]);
  }
  return (top * 1000).ceil() / 1000;
}

RoomObjectType _type(String id, String label, void Function(ShapeKit k) f) =>
    RoomObjectType(id, label, 'Small things', 1, 1, _top(f), f, small: true);

final _shells = <(String, String, _Toy Function(_Colours), _Colours, double)>[
  ('hhClassic', 'Handheld game', _classic, _classicCols, 0.32),
  ('hhQuiz', 'Quiz handheld', _quiz, _quizCols, -0.22),
  ('hhTall', 'Tall handheld', _tall, _tallCols, 0.18),
];

/// The handheld games: each shell loose, on a stand and carded.
final handheldObjects = <RoomObjectType>[
  for (final (id, label, make, cols, yaw) in _shells) ...[
    _type(id, label, (k) => _loose(k, make(cols), yaw)),
    _type('${id}Stand', '$label on a stand', (k) => _standing(k, make(cols))),
    _type(
      '${id}Card',
      '$label, carded',
      (k) => _carded(k, make(cols), cols.card),
    ),
  ],
];

// ---------------------------------------------------------- colourways

List<ColourSlot> _slotsOf(_Colours c, {required bool card}) => [
  ColourSlot('body', [c.body]),
  ColourSlot('trim', [c.trim]),
  ColourSlot('accent', [c.accent]),
  if (card) ColourSlot('fabric', [c.card]),
];

/// The games' colour slots: the shell's plastic (`body`), its bumpers,
/// keys and small buttons (`trim`), its big buttons (`accent`) and a
/// blister pack's card (`fabric`). Each is a grey picture tinted by its
/// colour, so a colourway keeps the wear and turns the colour.
final handheldSlots = <String, List<ColourSlot>>{
  for (final (id, _, _, cols, _) in _shells) ...{
    id: _slotsOf(cols, card: false),
    '${id}Stand': _slotsOf(cols, card: false),
    '${id}Card': _slotsOf(cols, card: true),
  },
};

const _classicWays = [
  RoomColourway(
    'grapeTangerine',
    'Grape and tangerine',
    colours: {
      'body': 0xFF5A3CC0,
      'trim': 0xFFF08A1E,
      'accent': 0xFF9CE03A,
      'fabric': 0xFFF0C828,
    },
  ),
  RoomColourway(
    'lagoonCoral',
    'Lagoon and coral',
    colours: {
      'body': 0xFF1EAEC8,
      'trim': 0xFFF0705A,
      'accent': 0xFFF4D838,
      'fabric': 0xFFE83C8C,
    },
  ),
  RoomColourway(
    'clearGrape',
    'Clear grape, magenta buttons',
    colours: {
      'body': 0xFFB890F8,
      'trim': 0xFF6A2AA8,
      'accent': 0xFFF03C9C,
      'fabric': 0xFF1E8C9C,
    },
    clear: {'body'},
  ),
  RoomColourway(
    'smokeRed',
    'Smoke grey, red buttons',
    colours: {
      'body': 0xFF8E8C94,
      'trim': 0xFF3E3C46,
      'accent': 0xFFD8303A,
      'fabric': 0xFF4A6A8A,
    },
    muted: true,
  ),
];

const _quizWays = [
  RoomColourway(
    'bubblegumTeal',
    'Bubblegum and teal',
    colours: {
      'body': 0xFFF08CC0,
      'trim': 0xFF1E9C9C,
      'accent': 0xFFF4D030,
      'fabric': 0xFF5A3CC0,
    },
  ),
  RoomColourway(
    'cobaltLemon',
    'Cobalt and lemon',
    colours: {
      'body': 0xFF2E50C8,
      'trim': 0xFFF0E040,
      'accent': 0xFFF06A28,
      'fabric': 0xFF30C8A0,
    },
  ),
  RoomColourway(
    'mintCherry',
    'Mint and cherry',
    colours: {
      'body': 0xFF7AE0BC,
      'trim': 0xFFD82848,
      'accent': 0xFF5A3CC0,
      'fabric': 0xFFF08A2A,
    },
  ),
  RoomColourway(
    'clearLagoon',
    'Clear lagoon, orange buttons',
    colours: {
      'body': 0xFF80DCEC,
      'trim': 0xFF5A3CC0,
      'accent': 0xFFF07A28,
      'fabric': 0xFFF0D030,
    },
    clear: {'body'},
  ),
];

const _tallWays = [
  RoomColourway(
    'tangerinePlum',
    'Tangerine and plum',
    colours: {
      'body': 0xFFF0802C,
      'trim': 0xFF6A2A90,
      'accent': 0xFF38D0E8,
      'fabric': 0xFF2A9C5A,
    },
  ),
  RoomColourway(
    'limeNavy',
    'Lime and navy',
    colours: {
      'body': 0xFFA8E040,
      'trim': 0xFF26306E,
      'accent': 0xFFF04C4C,
      'fabric': 0xFFF0C030,
    },
  ),
  RoomColourway(
    'cherryAqua',
    'Cherry and aqua',
    colours: {
      'body': 0xFFD82A44,
      'trim': 0xFF3ED8D0,
      'accent': 0xFFF4E040,
      'fabric': 0xFF2A2A7A,
    },
  ),
  RoomColourway(
    'clearLime',
    'Clear lime, pink buttons',
    colours: {
      'body': 0xFFC4F084,
      'trim': 0xFF26306E,
      'accent': 0xFFF04C92,
      'fabric': 0xFF8C3AC0,
    },
    clear: {'body'},
  ),
];

/// The games' colourways after their own look (each shell's original is
/// its reference's kind of colour): bold toy pairings, the one muted way
/// a grey classic with red buttons.
final handheldColourways = <String, List<RoomColourway>>{
  for (final (id, ways) in [
    ('hhClassic', _classicWays),
    ('hhQuiz', _quizWays),
    ('hhTall', _tallWays),
  ])
    for (final suffix in ['', 'Stand', 'Card']) '$id$suffix': ways,
};
