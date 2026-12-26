/// A bunker, its lab and a railway ([bunkerObjects]), from the owner's
/// JRPG pictures (2026-12-26): a glass tube of glowing liquid, a lit
/// floor panel, a round floor hatch with a wheel handle, a steel bunk
/// and a row of lockers; then a length of railway track, the buffer
/// stop at its end and a signal post; with their colour slots and
/// colourways ([bunkerSlots], [bunkerColourways]).
///
/// Built from faceted skins and flat faces (nature_shapes.dart) in three
/// flat tones with the owner's photo grain. Liquid, floor glass and the
/// signal's lamp are glowing parts. Each stands on y = 0, its footprint
/// centred on the origin; nothing runs through anything else, and long
/// posts and rails are cut into short lengths.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _wood = 'np_boards', _stone = 'nt_rock', _cloth = 'ph_nylon_crinkle';
const _iron = 'ph_gunmetal', _paint = 'ph_enamel';

typedef _Tones = ({int light, int mid, int dark});

// (Bare steel.)
const _Tones _steel = (light: 0xFF9C9CB4, mid: 0xFF686884, dark: 0xFF403C5C);
// (Paint: violet, teal, blue, coral, yellow, cream.)
const _Tones _violet = (light: 0xFFB8A0F0, mid: 0xFF8468C8, dark: 0xFF50408C);
const _Tones _teal = (light: 0xFF80DCCC, mid: 0xFF3CB0A4, dark: 0xFF2A7078);
const _Tones _blue = (light: 0xFF8CB4F0, mid: 0xFF4C7CD0, dark: 0xFF344C90);
const _Tones _coral = (light: 0xFFF47458, mid: 0xFFE0644C, dark: 0xFF983C40);
const _Tones _yellow = (light: 0xFFFFE078, mid: 0xFFF2BC34, dark: 0xFFB07C2C);
const _Tones _cream = (light: 0xFFFFF6E0, mid: 0xFFE8D8BC, dark: 0xFFA88C78);
// (Bed linen.)
const _Tones _sheet = (light: 0xFFF6F0FF, mid: 0xFFDCD4EC, dark: 0xFF9C90B8);
// (Sleepers, and the stones they lie on.)
const _Tones _oak = (light: 0xFFD09468, mid: 0xFFA46C48, dark: 0xFF6C4440);
const _Tones _gravel = (light: 0xFFA89CB8, mid: 0xFF887E9C, dark: 0xFF6C6488);

// (What glows: the tube's liquid, the floor's glass, the lamp.)
const _Tones _liquid = (light: 0xFFB8FFD0, mid: 0xFF58ECA8, dark: 0xFF20B898);
const _Tones _floor = (light: 0xFFE0FFFF, mid: 0xFF78E8F8, dark: 0xFF38B0E8);
const _Tones _lamp = (light: 0xFFFFF8C8, mid: 0xFFFFD058, dark: 0xFFFF9838);
const _dark = 0xFF2A2434, _glass = 0xFFC4F4EC;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

/// What [make] builds, added to [k] as plain parts of [group]: glowing
/// with [lit].
void _buildAs(
  ShapeKit k,
  String group,
  void Function(NtKit n) make, {
  bool lit = false,
}) {
  final own = ShapeKit();
  _build(own, make);
  for (final p in own.parts) {
    k.parts.add(ShapePart(group, p.mesh, p.colour, p.transform, lit: lit));
  }
}

NtRing _r(
  double y,
  double r,
  int c,
  String? tex, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double square = 0,
  double turn = 0,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  cz: cz,
  square: square,
  turn: turn,
  tex: tex,
);

/// A flat convex face through [p] (in order round it, either way),
/// seen from the side [out] points to; its texture laid flat on it.
void _face(NtKit n, List<Vector3> p, Vector3 out, int c, String? tex) {
  final flip = (p[1] - p[0]).cross(p[2] - p[0]).dot(out) < 0;
  final q = flip ? p.reversed.toList() : p;
  final ax = out.x.abs(), ay = out.y.abs(), az = out.z.abs();
  (double, double) uv(Vector3 v) => ay >= ax && ay >= az
      ? (v.x * 1.4, v.z * 1.4)
      : (ax >= az ? (v.z * 1.4, -v.y * 1.4) : (v.x * 1.4, -v.y * 1.4));
  for (var i = 1; i + 1 < q.length; i++) {
    n.tri(
      q[0],
      q[i],
      q[i + 1],
      c,
      tex: tex,
      ua: uv(q[0]),
      ub: uv(q[i]),
      uc: uv(q[i + 1]),
    );
  }
}

/// The tone of a face looking along [out]: light up, dark down.
int _shade(_Tones t, Vector3 out) {
  final y = out.y / out.length;
  return y > 0.4 ? t.light : (y < -0.4 ? t.dark : t.mid);
}

/// The outline [p] (its points (x, y), counter-clockwise) run along z
/// from [a0] to [a1] in [cuts] lengths; with [alongX] its points are
/// (z, y) and it runs along x. [ends]: its two ends closed (a convex
/// outline only) in [end] or the dark tone. Sides numbered in [skip]
/// (from point i to the next) are left out: they lie on something.
void _run(
  NtKit n,
  List<(double, double)> p,
  double a0,
  double a1,
  _Tones t,
  String? tex, {
  bool alongX = false,
  int cuts = 1,
  bool ends = true,
  int? end,
  Set<int> skip = const {},
}) {
  Vector3 at((double, double) h, double a) =>
      alongX ? Vector3(a, h.$2, h.$1) : Vector3(h.$1, h.$2, a);
  for (var i = 0; i < p.length; i++) {
    if (skip.contains(i)) continue;
    final a = p[i], b = p[(i + 1) % p.length];
    final out = at((b.$2 - a.$2, a.$1 - b.$1), 0);
    final c = _shade(t, out);
    for (var j = 0; j < cuts; j++) {
      final z0 = a0 + (a1 - a0) * j / cuts;
      final z1 = a0 + (a1 - a0) * (j + 1) / cuts;
      _face(n, [at(a, z0), at(b, z0), at(b, z1), at(a, z1)], out, c, tex);
    }
  }
  if (!ends) return;
  for (final (a, s) in [(a0, -1.0), (a1, 1.0)]) {
    _face(n, [for (final h in p) at(h, a)], at((0, 0), s), end ?? t.dark, tex);
  }
}

/// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]), cut along its
/// longest side in [cuts]; [under]: its underside too; without [ends],
/// open at the two ends of its run.
void _box(
  NtKit n,
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
  _Tones t,
  String? tex, {
  int cuts = 1,
  bool under = false,
  bool top = true,
  bool ends = true,
}) {
  final alongX = x1 - x0 > z1 - z0;
  final (h0, h1) = alongX ? (z0, z1) : (x0, x1);
  _run(
    n,
    [(h0, y0), (h1, y0), (h1, y1), (h0, y1)],
    alongX ? x0 : z0,
    alongX ? x1 : z1,
    t,
    tex,
    alongX: alongX,
    cuts: cuts,
    ends: ends,
    skip: {if (!under) 0, if (!top) 2},
  );
}

/// An upright square post round ([x], [z]), [half] thick either side,
/// from [y0] to [y1] in [cuts] lengths, open at both ends.
void _post(
  NtKit n,
  double x,
  double z,
  double half,
  double y0,
  double y1,
  int cuts,
  _Tones t,
  String? tex,
) {
  for (var j = 0; j < cuts; j++) {
    final a = y0 + (y1 - y0) * j / cuts, b = y0 + (y1 - y0) * (j + 1) / cuts;
    for (var i = 0; i < 4; i++) {
      final o = [
        Vector3(0, 0, 1),
        Vector3(1, 0, 0),
        Vector3(0, 0, -1),
        Vector3(-1, 0, 0),
      ][i];
      final s = Vector3(o.z, 0, -o.x);
      Vector3 p(double e, double y) =>
          Vector3(x, y, z) + o * half + s * (e * half);
      _face(
        n,
        [p(-1, a), p(1, a), p(1, b), p(-1, b)],
        o,
        i == 0 ? t.light : (i == 2 ? t.dark : t.mid),
        tex,
      );
    }
  }
}

/// A flat disc [r] across its middle ([cx], [y], [cz]), seen from below.
void _under(
  NtKit n,
  double y,
  double r,
  int sides,
  int c,
  String? tex, {
  double cx = 0,
  double cz = 0,
}) {
  final mid = Vector3(cx, y, cz);
  Vector3 p(int j) {
    final a = j * 2 * math.pi / sides;
    return mid + Vector3(math.sin(a) * r, 0, math.cos(a) * r);
  }

  for (var j = 0; j < sides; j++) {
    _face(n, [mid, p(j), p(j + 1)], Vector3(0, -1, 0), c, tex);
  }
}

/// A shape turned on a line from [at] along [axis]: rings of (how far
/// along, radius, tones of the band from it to the next), its far end
/// closed by a fan to [apex] along if given.
void _turned(
  NtKit n,
  Vector3 at,
  Vector3 axis,
  List<(double, double, _Tones)> rings,
  int sides,
  String? tex, {
  double? apex,
  int? cap,
}) {
  final ref = axis.y.abs() > 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0);
  final u = axis.cross(ref)..normalize();
  final w = u.cross(axis)..normalize();
  Vector3 p(int i, int j) {
    final a = j * 2 * math.pi / sides;
    final (d, r, _) = rings[i];
    return at + axis * d + u * (math.sin(a) * r) + w * (math.cos(a) * r);
  }

  for (var i = 0; i + 1 < rings.length; i++) {
    for (var j = 0; j < sides; j++) {
      final a = p(i, j), b = p(i, j + 1), c = p(i + 1, j + 1), d = p(i + 1, j);
      final out = (c - a).cross(d - b);
      _face(n, [a, b, c, d], out, _shade(rings[i].$3, out), tex);
    }
  }
  if (apex != null) {
    final m = at + axis * apex, i = rings.length - 1;
    for (var j = 0; j < sides; j++) {
      final a = p(i, j), b = p(i, j + 1);
      final out = (a - m).cross(b - m);
      _face(n, [m, a, b], out, cap ?? _shade(rings[i].$3, out), tex);
    }
  }
}

/// A pipe [r] thick through [pts], which lie in a plane square to
/// [side]; its bends mitred, its ends open; [loop]: its end joins its
/// start.
void _pipe(
  NtKit n,
  List<Vector3> pts,
  Vector3 side,
  double r,
  int sides,
  _Tones t,
  String? tex, {
  bool loop = false,
}) {
  final m = pts.length;
  Vector3 ring(int i, int j) {
    final p = pts[i % m];
    final from = loop || i > 0 ? pts[(i - 1 + m) % m] : p;
    final to = loop || i < m - 1 ? pts[(i + 1) % m] : p;
    final a = from == p ? (to - p) : (p - from);
    final b = to == p ? a : (to - p);
    a.normalize();
    b.normalize();
    final along = (a + b)..normalize();
    final v = along.cross(side)..normalize();
    final wide = 1 / math.max(0.5, along.dot(a));
    final e = (j + 0.5) * 2 * math.pi / sides;
    return p + side * (math.cos(e) * r) + v * (math.sin(e) * r * wide);
  }

  for (var i = 0; i < (loop ? m : m - 1); i++) {
    final heart = (pts[i] + pts[(i + 1) % m]) * 0.5;
    for (var j = 0; j < sides; j++) {
      final q = [
        ring(i, j),
        ring(i, j + 1),
        ring(i + 1, j + 1),
        ring(i + 1, j),
      ];
      final out = (q[0] + q[1] + q[2] + q[3]) * 0.25 - heart;
      _face(n, q, out, _shade(t, out), tex);
    }
  }
}

// ----------------------------------------------------------------- tube

/// A lab tube, 1.4 m across its floor pad and 2.2 m tall: a stepped pad
/// and collar, a clear glass between four rods, glowing liquid with
/// bubbles up its side standing three quarters full in it, a heavy cap
/// with a pipe down the back and a small panel at the foot.
void _tube(ShapeKit k) {
  const v = _violet, s = _steel, y = _yellow;
  const foot = 0.34, head = 1.85;
  _build(k, (n) {
    n.skin(
      [
        _r(0, 0.7, v.dark, _paint),
        _r(0.07, 0.7, v.mid, _paint),
        _r(0.1, 0.66, v.light, _paint),
        _r(0.1, 0.53, y.mid, _paint),
        _r(0.17, 0.53, y.light, _paint),
        _r(0.17, 0.5, s.mid, _iron),
        _r(foot, 0.5, s.light, _iron),
        _r(foot, 0.36, _dark, null),
      ],
      12,
      apex: foot,
    );
    for (var i = 0; i < 4; i++) {
      final a = (i + 0.5) * math.pi / 2;
      _post(
        n,
        math.sin(a) * 0.462,
        math.cos(a) * 0.462,
        0.016,
        foot,
        head,
        4,
        s,
        _iron,
      );
    }
    _under(n, head, 0.5, 12, s.dark, _iron);
    n.skin(
      [
        _r(head, 0.5, s.mid, _iron),
        _r(1.91, 0.5, s.light, _iron),
        _r(1.91, 0.47, y.mid, _paint),
        _r(1.97, 0.47, v.mid, _paint),
        _r(2.08, 0.42, v.light, _paint),
        _r(2.13, 0.27, s.mid, _iron),
        _r(2.18, 0.25, s.light, _iron),
      ],
      12,
      apex: 2.2,
    );
    // (The pipe: out of the cap, down the back, to the pad.)
    _pipe(
      n,
      [
        Vector3(0, 2.02, -0.46),
        Vector3(0, 2.02, -0.54),
        Vector3(0, 1.96, -0.596),
        for (var j = 1; j < 5; j++) Vector3(0, 1.96 - j * 0.45, -0.596),
        Vector3(0, 0.1, -0.596),
      ],
      Vector3(1, 0, 0),
      0.038,
      6,
      s,
      _iron,
    );
    // (The panel standing on the pad's front.)
    _box(n, -0.13, 0.1, 0.535, 0.13, 0.46, 0.61, v, _paint, cuts: 1);
    _box(n, -0.1, 0.17, 0.61, 0.1, 0.22, 0.622, y, _paint, under: true);
  });
  _buildAs(k, 'glow', (n) {
    const c = _liquid;
    n.skin(
      [
        _r(foot + 0.004, 0.345, c.dark, null),
        _r(0.6, 0.345, c.dark, null),
        _r(0.82, 0.345, c.mid, null),
        _r(1.1, 0.345, c.mid, null),
        _r(1.36, 0.345, c.light, null),
        _r(1.52, 0.345, 0xFFE8FFE8, null),
      ],
      12,
      apex: 1.54,
    );
    // (Bubbles between the liquid and the glass.)
    for (final (i, (deg, h, r)) in const [
      (15.0, 0.62, 0.024),
      (28.0, 0.86, 0.017),
      (8.0, 1.05, 0.021),
      (-38.0, 0.74, 0.02),
      (-28.0, 1.22, 0.024),
      (75.0, 0.95, 0.022),
      (105.0, 0.7, 0.018),
      (150.0, 1.15, 0.022),
      (195.0, 0.66, 0.022),
      (222.0, 1.0, 0.018),
      (260.0, 0.8, 0.023),
      (285.0, 1.18, 0.018),
    ].indexed) {
      final a = deg * math.pi / 180;
      final at = Vector3(math.sin(a) * 0.378, h, math.cos(a) * 0.378);
      n.bud(at, Vector3(0, 1, 0), r, r, r, 5, i.isEven ? 0xFFF4FFF0 : c.light);
    }
    // (The panel's screen.)
    _box(n, -0.1, 0.26, 0.61, 0.1, 0.42, 0.616, (
      light: c.light,
      mid: c.mid,
      dark: c.dark,
    ), null);
  }, lit: true);
  _buildAs(k, 'clear', (n) {
    n.skin([
      for (final h in const [foot + 0.004, 0.72, 1.1, 1.48, head - 0.004])
        _r(h, 0.428, _glass, null),
    ], 12);
  });
}

// ---------------------------------------------------------- floor panel

/// A lit floor panel, 1 m square and 7 cm high: a bevelled steel frame
/// with a painted plate on each corner and a cross over it, four panes
/// of glowing glass sunk between.
void _floorLight(ShapeKit k) {
  const s = _steel, a = _coral;
  const out = 0.5, rim = 0.46, pane = 0.37, bar = 0.025;
  const top = 0.06, low = 0.035;
  _build(k, (n) {
    for (var i = 0; i < 4; i++) {
      final q = Quaternion.axisAngle(Vector3(0, 1, 0), i * math.pi / 2);
      final o = q.rotated(Vector3(0, 0, 1));
      Vector3 p(double x, double y, double z) => q.rotated(Vector3(x, y, z));
      // (One side: its outer slope, then its flat top between the corner
      // plates, then the step down to the glass.)
      _face(
        n,
        [p(-out, 0, out), p(out, 0, out), p(rim, top, rim), p(-rim, top, rim)],
        o,
        s.mid,
        _iron,
      );
      const w = 0.27;
      for (final (x0, x1) in const [(-w, 0.0), (0.0, w)]) {
        _face(
          n,
          [
            p(x0, top, pane),
            p(x1, top, pane),
            p(x1, top, rim),
            p(x0, top, rim),
          ],
          Vector3(0, 1, 0),
          s.light,
          _iron,
        );
      }
      for (final (x0, x1) in const [(-pane, -bar), (bar, pane)]) {
        _face(
          n,
          [
            p(x0, low, pane),
            p(x1, low, pane),
            p(x1, top, pane),
            p(x0, top, pane),
          ],
          -o,
          s.dark,
          null,
        );
      }
      // (The corner plate, an L on the frame's top in two pieces, and
      // its bolt.)
      _face(
        n,
        [p(w, top, pane), p(pane, top, pane), p(rim, top, rim), p(w, top, rim)],
        Vector3(0, 1, 0),
        a.mid,
        _paint,
      );
      _face(
        n,
        [p(pane, top, w), p(rim, top, w), p(rim, top, rim), p(pane, top, pane)],
        Vector3(0, 1, 0),
        a.light,
        _paint,
      );
      final c = p(0.416, 0, 0.416);
      n.skin(
        [_r(top + 0.002, 0.024, s.dark, _iron, cx: c.x, cz: c.z)],
        6,
        apex: 0.074,
      );
      // (An arm of the cross: from the frame in to the middle plate.)
      const hub = 0.07;
      _face(
        n,
        [
          p(-bar, top, hub),
          p(bar, top, hub),
          p(bar, top, pane),
          p(-bar, top, pane),
        ],
        Vector3(0, 1, 0),
        s.mid,
        _iron,
      );
      for (final e in const [-1.0, 1.0]) {
        _face(
          n,
          [
            p(e * bar, low, hub),
            p(e * bar, low, pane),
            p(e * bar, top, pane),
            p(e * bar, top, hub),
          ],
          q.rotated(Vector3(e, 0, 0)),
          s.dark,
          null,
        );
      }
      // (The middle plate's slanted corner side.)
      final d = p(1, 0, 1);
      _face(
        n,
        [
          p(bar, low, hub),
          p(hub, low, bar),
          p(hub, top, bar),
          p(bar, top, hub),
        ],
        d,
        s.dark,
        null,
      );
      _face(
        n,
        [
          Vector3(0, top, 0),
          p(-bar, top, hub),
          p(bar, top, hub),
          p(hub, top, bar),
        ],
        Vector3(0, 1, 0),
        a.mid,
        _paint,
      );
    }
  });
  _buildAs(k, 'glow', (n) {
    const c = _floor, up = low + 0.001;
    for (var i = 0; i < 4; i++) {
      final q = Quaternion.axisAngle(Vector3(0, 1, 0), i * math.pi / 2);
      // (A pane: five-cornered round the middle plate, brighter toward
      // its heart.)
      const outer = [
        (0.025, 0.37),
        (0.37, 0.37),
        (0.37, 0.025),
        (0.07, 0.025),
        (0.025, 0.07),
      ];
      const heart = (0.215, 0.215);
      (double, double) mix((double, double) p, double t) =>
          (p.$1 + (heart.$1 - p.$1) * t, p.$2 + (heart.$2 - p.$2) * t);
      Vector3 at((double, double) p) => q.rotated(Vector3(p.$1, up, p.$2));
      for (var j = 0; j < 5; j++) {
        final a = outer[j], b = outer[(j + 1) % 5];
        for (final (t0, t1, col) in [
          (0.0, 0.24, c.dark),
          (0.24, 0.55, c.mid),
        ]) {
          _face(
            n,
            [at(mix(a, t0)), at(mix(b, t0)), at(mix(b, t1)), at(mix(a, t1))],
            Vector3(0, 1, 0),
            col,
            null,
          );
        }
      }
      _face(
        n,
        [for (final p in outer) at(mix(p, 0.55))],
        Vector3(0, 1, 0),
        c.light,
        null,
      );
    }
  }, lit: true);
}

// ---------------------------------------------------------------- hatch

/// A round floor hatch, 1.2 m across and 0.3 m to its wheel: a steel
/// collar banded in two colours, a stepped painted lid held by six
/// clamps, a hinge at the back and a wheel handle on top.
void _hatch(ShapeKit k) => _build(k, (n) {
  const s = _steel, l = _teal, y = _yellow, h = _coral;
  const sides = 16;
  n.skin([
    _r(0, 0.6, s.dark, _iron),
    _r(0.05, 0.59, s.light, _iron),
    _r(0.075, 0.565, s.light, _iron),
  ], sides);
  Vector3 at(int j, double r, double yy) {
    final a = j * 2 * math.pi / sides;
    return Vector3(math.sin(a) * r, yy, math.cos(a) * r);
  }

  // (The banded ring, then the lid.)
  for (var j = 0; j < sides; j++) {
    _face(
      n,
      [
        at(j, 0.565, 0.075),
        at(j + 1, 0.565, 0.075),
        at(j + 1, 0.475, 0.075),
        at(j, 0.475, 0.075),
      ],
      Vector3(0, 1, 0),
      j.isEven ? y.mid : s.dark,
      _paint,
    );
  }
  n.skin(
    [
      _r(0.075, 0.475, l.dark, _paint),
      _r(0.12, 0.465, l.mid, _paint),
      _r(0.135, 0.44, l.mid, _paint),
      _r(0.135, 0.29, l.dark, _paint),
      _r(0.165, 0.275, l.light, _paint),
      _r(0.18, 0.24, l.light, _paint),
    ],
    sides,
    apex: 0.18,
  );
  // (Six clamps lying outward on the lid.)
  for (var i = 0; i < 6; i++) {
    final a = (i + 0.5) * math.pi / 3;
    final o = Vector3(math.sin(a), 0, math.cos(a));
    final e = Vector3(o.z, 0, -o.x);
    Vector3 p(double r, double x, double yy) =>
        o * r + e * x + Vector3(0, yy, 0);
    const y0 = 0.137, r0 = 0.31, r1 = 0.425, w = 0.036;
    final top = [
      p(r0, -w, 0.17),
      p(r0, w, 0.17),
      p(r1, w, 0.158),
      p(r1, -w, 0.158),
    ];
    final low = [p(r0, -w, y0), p(r0, w, y0), p(r1, w, y0), p(r1, -w, y0)];
    _face(n, top, Vector3(0, 1, 0), s.light, _iron);
    for (final (j, out) in [-o, e, o, -e].indexed) {
      final m = (j + 1) % 4;
      _face(
        n,
        [low[j], low[m], top[m], top[j]],
        out,
        j.isEven ? s.dark : s.mid,
        _iron,
      );
    }
  }
  // (The hinge, on the banded ring behind the lid.)
  _box(n, -0.13, 0.077, -0.55, 0.13, 0.15, -0.485, s, _iron);
  // (The wheel: a stem and hub, three spokes, a round grip.)
  n.skin(
    [
      _r(0.182, 0.06, s.mid, _iron),
      _r(0.2, 0.034, s.mid, _iron),
      _r(0.245, 0.034, h.dark, _paint),
      _r(0.25, 0.05, h.mid, _paint),
      _r(0.29, 0.046, h.light, _paint),
    ],
    8,
    apex: 0.3,
  );
  const wy = 0.27, wr = 0.2;
  for (var i = 0; i < 3; i++) {
    final a = i * 2 * math.pi / 3;
    final o = Vector3(math.sin(a), 0, math.cos(a));
    _pipe(
      n,
      [o * 0.052 + Vector3(0, wy, 0), o * 0.181 + Vector3(0, wy, 0)],
      Vector3(o.z, 0, -o.x),
      0.013,
      4,
      h,
      _paint,
    );
  }
  _pipe(
    n,
    [
      for (var j = 0; j < 12; j++)
        Vector3(
          math.sin(j * math.pi / 6) * wr,
          wy,
          math.cos(j * math.pi / 6) * wr,
        ),
    ],
    Vector3(0, 1, 0),
    0.022,
    6,
    h,
    _paint,
    loop: true,
  );
});

// ----------------------------------------------------------------- bunk

/// A steel bunk for two, 2 m long, 0.96 m wide and 1.8 m tall: four
/// posts, two railed decks each with a mattress, a pillow and a blanket
/// turned back at the top; rungs up its foot, a guard rail on the upper
/// deck.
void _bunk(ShapeKit k) => _build(k, (n) {
  const f = _teal, m = _sheet, b = _coral;
  const px = 0.445, pz = 0.96, half = 0.03, top = 1.76;
  for (final x in const [-px, px]) {
    for (final z in const [-pz, pz]) {
      _post(n, x, z, half, 0, top, 4, f, _paint);
      n.skin(
        [
          _r(top, 0.043, f.dark, _paint, cx: x, cz: z, square: 0.6, rz: 0.034),
          _r(top + 0.03, 0.036, f.light, _paint, cx: x, cz: z),
        ],
        8,
        apex: 1.8,
      );
    }
  }
  const zi = pz - half, xi = px - half;
  for (final y in const [0.3, 1.14]) {
    // (The deck's rails: two along its sides, two across its ends.)
    for (final x in const [-px, px]) {
      _box(
        n,
        x - 0.02,
        y,
        -zi,
        x + 0.02,
        y + 0.11,
        zi,
        f,
        _paint,
        cuts: 4,
        under: true,
        ends: false,
      );
    }
    for (final z in const [-pz, pz]) {
      _box(
        n,
        -xi,
        y,
        z - 0.02,
        xi,
        y + 0.11,
        z + 0.02,
        f,
        _paint,
        cuts: 2,
        under: true,
        ends: false,
      );
    }
    // (The deck itself, seen from below; the mattress on it, a rounded
    // slab: bare at the head, under the blanket from there down.)
    const w = 0.425;
    for (var j = 0; j < 4; j++) {
      final z0 = -zi - 0.01 + j * 0.4725;
      _face(
        n,
        [
          Vector3(-w, y + 0.03, z0),
          Vector3(w, y + 0.03, z0),
          Vector3(w, y + 0.03, z0 + 0.4725),
          Vector3(-w, y + 0.03, z0 + 0.4725),
        ],
        Vector3(0, -1, 0),
        f.dark,
        _iron,
      );
    }
    List<(double, double)> slab(double hw, double h) => [
      (-hw, y + 0.04),
      (hw, y + 0.04),
      (hw, h - 0.05),
      (hw - 0.05, h),
      (-hw + 0.05, h),
      (-hw, h - 0.05),
    ];
    final my = y + 0.2;
    const fold = -0.32, cuff = -0.14;
    _run(
      n,
      slab(0.4, my),
      -0.92,
      fold,
      m,
      _cloth,
      cuts: 1,
      skip: const {0},
      end: m.mid,
    );
    _run(
      n,
      slab(0.418, my + 0.028),
      fold,
      cuff,
      m,
      _cloth,
      skip: const {0},
      end: m.dark,
    );
    _run(
      n,
      slab(0.412, my + 0.016),
      cuff,
      0.925,
      b,
      _cloth,
      cuts: 3,
      skip: const {0},
      end: b.dark,
    );
    // (The pillow.)
    n.skin(
      [
        _r(my + 0.003, 0.25, m.dark, _cloth, rz: 0.13, cz: -0.68, square: 0.7),
        _r(my + 0.045, 0.29, m.mid, _cloth, rz: 0.17, cz: -0.68, square: 0.7),
        _r(my + 0.09, 0.22, m.light, _cloth, rz: 0.11, cz: -0.68, square: 0.7),
      ],
      12,
      apex: my + 0.105,
    );
  }
  // (Rungs up the foot, and the two bars of the head.)
  void rung(double y, double z, _Tones t) => _box(
    n,
    -xi,
    y,
    z - 0.014,
    xi,
    y + 0.032,
    z + 0.014,
    t,
    _paint,
    cuts: 2,
    under: true,
    ends: false,
  );
  for (final y in const [0.6, 0.86, 1.46]) {
    rung(y, pz, b);
  }
  for (final y in const [0.7, 1.52, 1.66]) {
    rung(y, -pz, f);
  }
  rung(1.68, pz, f);
  // (The upper deck's guard rails, from the head posts to the middle.)
  for (final x in const [-px, px]) {
    for (final y in const [1.5, 1.66]) {
      _box(
        n,
        x - 0.014,
        y,
        -zi,
        x + 0.014,
        y + 0.032,
        0.1,
        f,
        _paint,
        cuts: 2,
        under: true,
        ends: false,
      );
    }
    _post(n, x, 0.116, 0.016, 1.25, 1.7, 1, f, _paint);
    _face(
      n,
      [
        Vector3(x - 0.016, 1.7, 0.1),
        Vector3(x + 0.016, 1.7, 0.1),
        Vector3(x + 0.016, 1.7, 0.132),
        Vector3(x - 0.016, 1.7, 0.132),
      ],
      Vector3(0, 1, 0),
      f.light,
      _paint,
    );
  }
});

// -------------------------------------------------------------- lockers

/// A row of three steel lockers, 1.26 m wide, 0.48 m deep and 1.95 m
/// tall: a case with a sloping top on a dark plinth, three painted
/// doors with a stripe across them, slatted vents high and low, a
/// handle and a blank card holder each.
void _lockers(ShapeKit k) => _build(k, (n) {
  const c = _blue, s = _steel, y = _yellow;
  const hw = 0.63, back = -0.24, front = 0.19;
  _box(
    n,
    -hw + 0.03,
    0,
    back + 0.02,
    hw - 0.03,
    0.08,
    front - 0.02,
    (light: s.dark, mid: s.dark, dark: s.dark),
    _iron,
    cuts: 3,
  );
  // (The case: its sides, back and top; its front shows in the gaps
  // round the doors.)
  const ys = [0.08, 0.52, 0.96, 1.4, 1.8];
  for (var j = 0; j < 4; j++) {
    for (final e in const [-1.0, 1.0]) {
      _face(
        n,
        [
          Vector3(e * hw, ys[j], back),
          Vector3(e * hw, ys[j], front),
          Vector3(e * hw, ys[j + 1], front),
          Vector3(e * hw, ys[j + 1], back),
        ],
        Vector3(e, 0, 0),
        c.mid,
        _paint,
      );
    }
    for (var i = 0; i < 3; i++) {
      final x0 = -hw + i * 0.42;
      for (final (z, col) in [(front, c.dark), (back, c.dark)]) {
        _face(
          n,
          [
            Vector3(x0, ys[j], z),
            Vector3(x0 + 0.42, ys[j], z),
            Vector3(x0 + 0.42, ys[j + 1], z),
            Vector3(x0, ys[j + 1], z),
          ],
          Vector3(0, 0, z),
          col,
          _paint,
        );
      }
    }
  }
  for (var i = 0; i < 3; i++) {
    final x0 = -hw + i * 0.42, x1 = x0 + 0.42;
    _face(
      n,
      [
        Vector3(x0, 1.8, front),
        Vector3(x1, 1.8, front),
        Vector3(x1, 1.95, back),
        Vector3(x0, 1.95, back),
      ],
      Vector3(0, 1, 0.3),
      c.light,
      _paint,
    );
    _face(
      n,
      [
        Vector3(x0, 1.8, back),
        Vector3(x1, 1.8, back),
        Vector3(x1, 1.95, back),
        Vector3(x0, 1.95, back),
      ],
      Vector3(0, 0, -1),
      c.dark,
      _paint,
    );
    _face(
      n,
      [
        Vector3(x0, 0.08, back),
        Vector3(x1, 0.08, back),
        Vector3(x1, 0.08, front),
        Vector3(x0, 0.08, front),
      ],
      Vector3(0, -1, 0),
      c.dark,
      _paint,
    );
  }
  for (final e in const [-1.0, 1.0]) {
    _face(
      n,
      [
        Vector3(e * hw, 1.8, back),
        Vector3(e * hw, 1.8, front),
        Vector3(e * hw, 1.95, back),
      ],
      Vector3(e, 0, 0),
      c.mid,
      _paint,
    );
  }
  // (The doors.)
  const df = front + 0.024;
  for (var i = 0; i < 3; i++) {
    final x0 = -hw + 0.012 + i * 0.42, x1 = x0 + 0.396;
    final d = (light: c.light, mid: i == 1 ? c.light : c.mid, dark: c.dark);
    for (final (y0, y1, t, u) in [
      (0.105, 0.5, d, true),
      (0.5, 0.9, d, false),
      (0.9, 1.22, d, false),
      (1.22, 1.3, y, false),
      (1.3, 1.36, d, false),
      (1.36, 1.4, y, false),
      (1.4, 1.775, d, false),
    ]) {
      _box(n, x0, y0, front, x1, y1, df, t, _paint, under: u, top: y1 > 1.77);
    }
    // (Vents: slats like little roofs.)
    for (final h in const [0.18, 0.24, 0.3, 1.5, 1.56, 1.62, 1.68]) {
      _run(
        n,
        [(df, h), (df + 0.018, h), (df, h + 0.036)],
        x0 + 0.08,
        x1 - 0.08,
        (light: c.light, mid: c.light, dark: _dark),
        null,
        alongX: true,
        skip: const {2},
        end: c.dark,
      );
    }
    // (The handle: a plate and a lever on it; the card holder.)
    _box(
      n,
      x1 - 0.085,
      0.92,
      df,
      x1 - 0.035,
      1.12,
      df + 0.008,
      s,
      _iron,
      under: true,
    );
    _box(
      n,
      x1 - 0.072,
      0.98,
      df + 0.008,
      x1 - 0.048,
      1.09,
      df + 0.026,
      (light: s.light, mid: s.light, dark: s.dark),
      _iron,
      under: true,
    );
    _box(
      n,
      x0 + 0.05,
      1.03,
      df,
      x0 + 0.17,
      1.1,
      df + 0.007,
      (light: s.light, mid: s.light, dark: s.mid),
      _iron,
      under: true,
    );
  }
});

// -------------------------------------------------------------- railway

/// How far each rail stands from the track's middle.
const _gauge = 0.55;

/// A 2 m length of railway track, 0.3 m high, to set end to end along
/// z: a low bed of stones, four wooden sleepers, two rails held by
/// painted clips.
void _track(ShapeKit k) => _build(k, (n) {
  const g = _gravel, t = _oak, s = _steel, y = _yellow;
  // (The bed: a flat mound in rough facets; its two ends the same in
  // every length, so the next one meets it.)
  const xs = [
    -0.99,
    -0.87,
    -0.64,
    -0.44,
    -0.22,
    0.0,
    0.22,
    0.44,
    0.64,
    0.87,
    0.99,
  ];
  const rows = 8;
  double wob(int i, int j) => ((i * 7 + j * 13 + i * j * 5) % 11) / 11;
  Vector3 bed(int i, int j) {
    final edge = i == 0 || i == xs.length - 1;
    final last = j == 0 || j == rows;
    final z = -1 + j * 2 / rows;
    return Vector3(
      edge ? xs[i] * (last ? 0.98 : 0.95 + 0.05 * wob(i, j)) : xs[i],
      edge ? 0 : (last ? 0.05 : 0.046 + 0.016 * wob(i, j)),
      z,
    );
  }

  final up = Vector3(0, 1, 0);
  for (var j = 0; j < rows; j++) {
    for (var i = 0; i + 1 < xs.length; i++) {
      final a = bed(i, j), b = bed(i + 1, j);
      final c = bed(i + 1, j + 1), e = bed(i, j + 1);
      final side = i == 0 || i == xs.length - 2;
      final v = (i * 3 + j * 5) % 7;
      final col = side ? g.dark : (v < 2 ? g.light : g.mid);
      _face(n, [a, b, c], up, col, _stone);
      _face(n, [a, c, e], up, v == 4 && !side ? g.dark : col, _stone);
    }
  }
  // (Bigger stones lying on it between the sleepers, clear of the
  // rails.)
  for (final (i, (x, z, r)) in const [
    (-0.78, -0.5, 0.062),
    (-0.3, -0.53, 0.05),
    (-0.08, -0.47, 0.066),
    (0.2, -0.52, 0.054),
    (0.76, -0.47, 0.056),
    (-0.74, 0.03, 0.054),
    (-0.22, -0.02, 0.066),
    (0.05, 0.04, 0.048),
    (0.32, -0.01, 0.06),
    (0.8, 0.02, 0.064),
    (-0.8, 0.48, 0.05),
    (-0.34, 0.51, 0.058),
    (0.0, 0.47, 0.06),
    (0.27, 0.52, 0.05),
    (0.74, 0.5, 0.062),
    (-0.16, 0.93, 0.045),
    (0.24, -0.935, 0.045),
  ].indexed) {
    n.skin(
      [
        _r(0.063, r, g.dark, _stone, cx: x, cz: z, turn: i * 0.37),
        _r(
          0.063 + r * 0.6,
          r * 0.72,
          i % 3 == 0 ? g.mid : g.light,
          _stone,
          cx: x + r * 0.12,
          cz: z,
          turn: i * 0.37 + 0.5,
        ),
      ],
      5,
      apex: 0.063 + r * 0.85,
      m: 0.4,
    );
  }
  for (final j in const [0, rows]) {
    for (var i = 0; i + 1 < xs.length; i++) {
      final a = bed(i, j), b = bed(i + 1, j);
      _face(
        n,
        [
          Vector3(a.x, 0, a.z),
          Vector3(b.x, 0, b.z),
          if (b.y > 0) b,
          if (a.y > 0) a,
        ],
        Vector3(0, 0, a.z),
        g.dark,
        _stone,
      );
    }
  }
  const bed0 = 0.064, sl = 0.15;
  for (var i = 0; i < 4; i++) {
    final z = -0.75 + i * 0.5;
    final e = i.isEven ? 0.86 : 0.83;
    _run(
      n,
      [
        (z - 0.115, bed0),
        (z + 0.115, bed0),
        (z + 0.115, sl - 0.02),
        (z + 0.095, sl),
        (z - 0.095, sl),
        (z - 0.115, sl - 0.02),
      ],
      -e,
      e,
      i == 1 ? (light: t.mid, mid: t.mid, dark: t.dark) : t,
      _wood,
      alongX: true,
      cuts: 4,
    );
    // (A clip each side of each rail.)
    for (final x in const [-_gauge, _gauge]) {
      for (final o in const [-1.0, 1.0]) {
        final a = x + o * 0.068, b = x + o * 0.122;
        _box(
          n,
          math.min(a, b),
          sl + 0.001,
          z - 0.045,
          math.max(a, b),
          sl + 0.034,
          z + 0.045,
          y,
          _paint,
        );
      }
    }
  }
  // (The rails: foot, web and head, the head's top worn bright.)
  const r0 = sl + 0.002;
  for (final x in const [-_gauge, _gauge]) {
    final p = [
      (x - 0.065, r0),
      (x + 0.065, r0),
      (x + 0.065, r0 + 0.014),
      (x + 0.014, r0 + 0.034),
      (x + 0.014, r0 + 0.094),
      (x + 0.036, r0 + 0.104),
      (x + 0.036, r0 + 0.138),
      (x - 0.036, r0 + 0.138),
      (x - 0.036, r0 + 0.104),
      (x - 0.014, r0 + 0.094),
      (x - 0.014, r0 + 0.034),
      (x - 0.065, r0 + 0.014),
    ];
    _run(n, p, -1, 1, s, _iron, cuts: 4, ends: false);
    for (final z in const [-1.0, 1.0]) {
      for (final part in const [
        [0, 1, 2, 3, 10, 11],
        [10, 3, 4, 9],
        [9, 4, 5, 6, 7, 8],
      ]) {
        _face(
          n,
          [for (final i in part) Vector3(p[i].$1, p[i].$2, z)],
          Vector3(0, 0, z),
          s.dark,
          _iron,
        );
      }
    }
  }
});

/// [p] cut off at x = [x0] and x = [x1].
List<Vector3> _between(List<Vector3> p, double x0, double x1) {
  var q = p;
  for (final (at, s) in [(x0, 1.0), (x1, -1.0)]) {
    final r = <Vector3>[];
    for (var i = 0; i < q.length; i++) {
      final a = q[i], b = q[(i + 1) % q.length];
      final da = (a.x - at) * s, db = (b.x - at) * s;
      if (da >= 0) r.add(a);
      if (da * db < 0) r.add(a + (b - a) * (da / (da - db)));
    }
    q = r;
  }
  return q;
}

/// A buffer stop for the end of the track, 1.84 m wide, 1.2 m tall,
/// facing +z: two steel posts on skids, each braced from behind, a beam
/// in slanted stripes across them and two round sprung buffers.
void _buffer(ShapeKit k) => _build(k, (n) {
  const r = _coral, w = _cream, s = _steel, y = _yellow;
  const skid = 0.12;
  for (final x in const [-_gauge, _gauge]) {
    _box(n, x - 0.1, 0, -0.74, x + 0.1, skid, 0.3, s, _iron, cuts: 3);
    _post(n, x, 0, 0.065, skid, 1.16, 3, s, _iron);
    // (The post's painted cap.)
    n.skin(
      [
        _r(1.16, 0.12, y.dark, _paint, cx: x, turn: 0.5),
        _r(1.18, 0.12, y.mid, _paint, cx: x, turn: 0.5),
      ],
      4,
      apex: 1.24,
    );
    // (The brace: from the post's back down to the skid, in two
    // lengths.)
    (double, double) mix((double, double) a, (double, double) b) =>
        ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
    const hi0 = (-0.065, 0.86), hi1 = (-0.065, 1.06);
    const lo0 = (-0.52, skid), lo1 = (-0.66, skid);
    final m0 = mix(hi0, lo0), m1 = mix(hi1, lo1);
    _run(
      n,
      [lo1, lo0, m0, m1],
      x - 0.05,
      x + 0.05,
      s,
      _iron,
      alongX: true,
      skip: const {0, 2},
      end: s.mid,
    );
    _run(
      n,
      [m1, m0, hi0, hi1],
      x - 0.05,
      x + 0.05,
      s,
      _iron,
      alongX: true,
      skip: const {0, 2},
      end: s.mid,
    );
  }
  // (Ties across: the skids' back ends, and between the posts.)
  const xi = _gauge - 0.1;
  _box(n, -xi, 0, -0.7, xi, 0.1, -0.56, y, _paint, cuts: 2, ends: false);
  _box(
    n,
    -_gauge + 0.065,
    0.44,
    -0.04,
    _gauge - 0.065,
    0.54,
    0.04,
    s,
    _iron,
    cuts: 2,
    under: true,
    ends: false,
  );
  // (The beam: each stripe a slanted piece of its front and back, its
  // piece of the top and of the underside.)
  const hw = 0.92, y0 = 0.74, y1 = 1.08, z0 = 0.067, z1 = 0.2, lean = 0.2;
  const step = 0.23;
  for (var i = -1; i < 8; i++) {
    final a = -hw + i * step, b = a + step;
    final t = i.isEven ? r : w;
    for (final (z, col) in [(z1, t.mid), (z0, t.dark)]) {
      final p = _between(
        [
          Vector3(a, y0, z),
          Vector3(b, y0, z),
          Vector3(b + lean, y1, z),
          Vector3(a + lean, y1, z),
        ],
        -hw,
        hw,
      );
      if (p.length > 2) {
        _face(n, p, Vector3(0, 0, z == z1 ? 1 : -1), col, _paint);
      }
    }
    for (final (yy, off, col) in [(y1, lean, t.light), (y0, 0.0, t.dark)]) {
      final x0 = math.max(-hw, a + off), x1 = math.min(hw, b + off);
      if (x1 - x0 < 1e-6) continue;
      _face(
        n,
        [
          Vector3(x0, yy, z0),
          Vector3(x1, yy, z0),
          Vector3(x1, yy, z1),
          Vector3(x0, yy, z1),
        ],
        Vector3(0, yy == y1 ? 1 : -1, 0),
        col,
        _paint,
      );
    }
  }
  for (final e in const [-1.0, 1.0]) {
    _face(
      n,
      [
        Vector3(e * hw, y0, z0),
        Vector3(e * hw, y0, z1),
        Vector3(e * hw, y1, z1),
        Vector3(e * hw, y1, z0),
      ],
      Vector3(e, 0, 0),
      r.dark,
      _paint,
    );
  }
  // (The buffers: a painted housing, a plunger, a domed plate.)
  for (final x in const [-_gauge, _gauge]) {
    _turned(
      n,
      Vector3(x, 0.91, z1 + 0.002),
      Vector3(0, 0, 1),
      [
        (0, 0.13, y),
        (0.04, 0.13, y),
        (0.04, 0.105, y),
        (0.18, 0.095, y),
        (0.18, 0.06, s),
        (0.28, 0.06, s),
        (0.28, 0.19, s),
        (0.32, 0.19, s),
        (0.345, 0.13, s),
      ],
      12,
      _iron,
      apex: 0.352,
      cap: s.light,
    );
  }
});

/// A railway signal, 2.9 m tall, facing +z: a stepped foot, a banded
/// post with climbing pegs and a relay box behind it, a round board on
/// top with a hooded lamp, its glass glowing.
void _signal(ShapeKit k) {
  const p = _cream, s = _steel, a = _coral;
  const ly = 2.56, bz = 0.075;
  final fwd = Vector3(0, 0, 1);
  _build(k, (n) {
    n.skin(
      [
        _r(0, 0.23, s.dark, _stone, turn: 0.5),
        _r(0.12, 0.21, s.light, _stone, turn: 0.5),
        _r(0.12, 0.13, s.mid, _iron, turn: 0.5),
        _r(0.2, 0.11, s.light, _iron, turn: 0.5),
        _r(0.2, 0.055, a.mid, _paint, turn: 0.5),
        _r(0.5, 0.055, p.mid, _paint, turn: 0.5),
        _r(0.8, 0.055, a.mid, _paint, turn: 0.5),
        _r(1.1, 0.055, p.mid, _paint, turn: 0.5),
        _r(1.5, 0.052, p.mid, _paint, turn: 0.5),
        _r(1.9, 0.05, p.mid, _paint, turn: 0.5),
        _r(2.2, 0.05, a.mid, _paint, turn: 0.5),
        _r(2.62, 0.05, a.light, _paint, turn: 0.5),
      ],
      8,
      apex: 2.66,
    );
    // (Pegs to climb by, left and right in turn.)
    for (var i = 0; i < 5; i++) {
      final x = i.isEven ? 1.0 : -1.0;
      _turned(
        n,
        Vector3(x * 0.052, 0.95 + i * 0.27, 0),
        Vector3(x, 0, 0),
        [(0, 0.014, s), (0.11, 0.014, s), (0.11, 0.024, s), (0.13, 0.024, s)],
        6,
        _iron,
        apex: 0.13,
      );
    }
    // (The relay box on the post's back.)
    _box(n, -0.12, 0.36, -0.22, 0.12, 0.74, -0.054, s, _iron, under: true);
    _box(n, -0.14, 0.742, -0.24, 0.14, 0.77, -0.054, a, _paint, under: true);
    // (The board: a pale rim round a dark face, and the lamp's barrel.)
    _turned(
      n,
      Vector3(0, ly, bz),
      fwd,
      [(0, 0.31, p), (0.035, 0.31, p), (0.045, 0.27, p)],
      14,
      _paint,
    );
    _turned(
      n,
      Vector3(0, ly, bz),
      fwd,
      [
        (0.045, 0.27, (light: s.dark, mid: s.dark, dark: s.dark)),
        (0.045, 0.165, a),
        (0.13, 0.155, a),
        (0.13, 0.13, (light: _dark, mid: _dark, dark: _dark)),
        (0.08, 0.128, (light: _dark, mid: _dark, dark: _dark)),
      ],
      14,
      _paint,
      apex: 0.08,
      cap: _dark,
    );
    // (The board's back, and the bracket holding it to the post.)
    _turned(
      n,
      Vector3(0, ly, bz),
      -fwd,
      [(0, 0.31, (light: p.dark, mid: p.dark, dark: p.dark))],
      14,
      _paint,
      apex: 0,
    );
    // (The hood: a sheet arched over the lamp, longest at its top.)
    const steps = 8;
    Vector3 hood(int i, double r, double d) {
      final e = (-20 + 220 * i / steps) * math.pi / 180;
      final reach = 0.05 + 0.2 * math.max(0, math.sin(e));
      return Vector3(
        math.cos(e) * r,
        ly + math.sin(e) * r,
        bz + 0.046 + d * (0.09 + reach),
      );
    }

    for (var i = 0; i < steps; i++) {
      final e = (-20 + 220 * (i + 0.5) / steps) * math.pi / 180;
      final o = Vector3(math.cos(e), math.sin(e), 0);
      _face(
        n,
        [
          hood(i, 0.192, 0),
          hood(i + 1, 0.192, 0),
          hood(i + 1, 0.192, 1),
          hood(i, 0.192, 1),
        ],
        o,
        _shade(a, o),
        _paint,
      );
      _face(
        n,
        [
          hood(i, 0.18, 0),
          hood(i + 1, 0.18, 0),
          hood(i + 1, 0.18, 1),
          hood(i, 0.18, 1),
        ],
        -o,
        a.dark,
        _paint,
      );
      _face(
        n,
        [
          hood(i, 0.18, 1),
          hood(i + 1, 0.18, 1),
          hood(i + 1, 0.192, 1),
          hood(i, 0.192, 1),
        ],
        fwd,
        a.light,
        _paint,
      );
    }
    for (final i in const [0, steps]) {
      _face(
        n,
        [
          hood(i, 0.18, 0),
          hood(i, 0.192, 0),
          hood(i, 0.192, 1),
          hood(i, 0.18, 1),
        ],
        Vector3(0, -1, 0),
        a.dark,
        _paint,
      );
    }
  });
  // (The glass: a low dome in the barrel, hottest at its heart.)
  _buildAs(k, 'glow', (n) {
    const c = _lamp;
    _Tones one(int v) => (light: v, mid: v, dark: v);
    _turned(
      n,
      Vector3(0, ly, bz),
      fwd,
      [
        (0.084, 0.126, one(c.dark)),
        (0.105, 0.1, one(c.mid)),
        (0.12, 0.06, one(c.light)),
      ],
      12,
      null,
      apex: 0.126,
    );
  }, lit: true);
}

/// The bunker's, the lab's and the railway's pieces.
final bunkerObjects = <RoomObjectType>[
  RoomObjectType(
    'bkTube',
    'Glass tube',
    'Bunker',
    3,
    3,
    2.2,
    _tube,
    tags: const RoomTags(
      light: LightTag(0, 1.1, 0, colour: 0xFF70F0B8, range: 6),
    ),
  ),
  RoomObjectType(
    'bkFloorLight',
    'Lit floor panel',
    'Bunker',
    2,
    2,
    0.08,
    _floorLight,
    tags: const RoomTags(
      light: LightTag(0, 0.3, 0, colour: 0xFF88E8FF, range: 4),
    ),
  ),
  RoomObjectType('bkHatch', 'Round floor hatch', 'Bunker', 3, 3, 0.3, _hatch),
  RoomObjectType('bkBunk', 'Steel bunk', 'Bunker', 2, 4, 1.8, _bunk),
  RoomObjectType('bkLockers', 'Locker row', 'Bunker', 3, 1, 1.95, _lockers),
  // (A covering: wagons stand over it, their wheels on its rails.)
  RoomObjectType(
    'bkTrack',
    'Railway track',
    'Bunker',
    4,
    4,
    0.3,
    _track,
    cover: true,
  ),
  RoomObjectType('bkBuffer', 'Buffer stop', 'Bunker', 4, 3, 1.24, _buffer),
  RoomObjectType(
    'bkSignal',
    'Signal post',
    'Bunker',
    2,
    2,
    2.88,
    _signal,
    tags: const RoomTags(
      light: LightTag(0, 2.56, 0.3, colour: 0xFFFFD070, range: 6),
    ),
  ),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots. What glows keeps its light in every colourway,
/// so the liquid, the floor's glass and the lamp are in no slot.
final bunkerSlots = <String, List<ColourSlot>>{
  // (Pad and cap; steel; bands.)
  'bkTube': [
    ColourSlot('body', _all(_violet)),
    ColourSlot('trim', _all(_steel)),
    ColourSlot('accent', _all(_yellow)),
  ],
  // (Frame; corner plates.)
  'bkFloorLight': [
    ColourSlot('body', _all(_steel)),
    ColourSlot('accent', _all(_coral)),
  ],
  // (Lid; collar and clamps; the bands; the wheel.)
  'bkHatch': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('trim', _all(_steel)),
    ColourSlot('accent', _all(_yellow)),
    ColourSlot('metal', _all(_coral)),
  ],
  // (Frame; sheets; blankets and rungs.)
  'bkBunk': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('trim', _all(_sheet)),
    ColourSlot('accent', _all(_coral)),
  ],
  // (Case and doors; plinth and handles; stripes.)
  'bkLockers': [
    ColourSlot('body', _all(_blue)),
    ColourSlot('trim', _all(_steel)),
    ColourSlot('accent', _all(_yellow)),
  ],
  // (Sleepers; stones; clips; rails.)
  'bkTrack': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_gravel)),
    ColourSlot('accent', _all(_yellow)),
    ColourSlot('metal', _all(_steel)),
  ],
  // (Stripes one and two; housings and caps; steel.)
  'bkBuffer': [
    ColourSlot('body', _all(_coral)),
    ColourSlot('trim', _all(_cream)),
    ColourSlot('accent', _all(_yellow)),
    ColourSlot('metal', _all(_steel)),
  ],
  // (Post and rim; steel; bands and lamp.)
  'bkSignal': [
    ColourSlot('body', _all(_cream)),
    ColourSlot('trim', _all(_steel)),
    ColourSlot('accent', _all(_coral)),
  ],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
  int? metal,
  bool muted = false,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
  muted: muted,
);

final _tubeWays = [
  _way('tang', 'Tangerine', 0xFFF08038, trim: 0xFF5C5088, accent: 0xFFF4ECD8),
  _way('ice', 'Ice and pink', 0xFFC8DCF0, trim: 0xFF7888B0, accent: 0xFFF060A0),
  _way('cherry', 'Cherry', 0xFFC83C58, trim: 0xFFB8A8B0, accent: 0xFF48D0D8),
  _way('ink', 'Ink and lime', 0xFF444068, trim: 0xFF8C88A8, accent: 0xFFA8E040),
];

final _floorWays = [
  _way('gold', 'Gold and violet', 0xFFD8A848, accent: 0xFF7048B8),
  _way('white', 'White and orange', 0xFFD8D8E4, accent: 0xFFF08030),
  _way('pink', 'Pink and teal', 0xFFE880B0, accent: 0xFF28A0A0),
  _way('night', 'Navy and yellow', 0xFF3C4880, accent: 0xFFF4CC40),
];

final _hatchWays = [
  _way(
    'grape',
    'Grape and lime',
    0xFF8458C0,
    trim: 0xFF50486C,
    accent: 0xFFB0E048,
    metal: 0xFFF4E8D0,
  ),
  _way(
    'orange',
    'Orange and blue',
    0xFFF08840,
    trim: 0xFF485080,
    accent: 0xFFF4ECDC,
    metal: 0xFF40A8E0,
  ),
  _way(
    'rose',
    'Rose and mint',
    0xFFE87898,
    trim: 0xFF6C5874,
    accent: 0xFF80E0C0,
    metal: 0xFFF2C040,
  ),
  _way(
    'steel',
    'Bare steel',
    0xFF8890A4,
    trim: 0xFF50506C,
    accent: 0xFFE06848,
    metal: 0xFF48A8A0,
    muted: true,
  ),
];

final _bunkWays = [
  _way(
    'plum',
    'Plum and gold',
    0xFF6C4CA0,
    trim: 0xFFF0E4D0,
    accent: 0xFFF0B440,
  ),
  _way('red', 'Red and sky', 0xFFD04848, trim: 0xFFE8ECF4, accent: 0xFF58B0E8),
  _way(
    'lemon',
    'Lemon and navy',
    0xFFF0CC48,
    trim: 0xFFDCE4F0,
    accent: 0xFF3C4C98,
  ),
  _way(
    'mint',
    'White and mint',
    0xFFE0DCE4,
    trim: 0xFFF4D8E0,
    accent: 0xFF50C898,
  ),
];

final _lockerWays = [
  _way(
    'mint',
    'Mint and coral',
    0xFF60C8A0,
    trim: 0xFF60607C,
    accent: 0xFFF07058,
  ),
  _way(
    'sunset',
    'Orange and plum',
    0xFFF08C44,
    trim: 0xFF5C4870,
    accent: 0xFF7C409C,
  ),
  _way(
    'pink',
    'Pink and cyan',
    0xFFEC78AC,
    trim: 0xFF686480,
    accent: 0xFF48D8E8,
  ),
  _way(
    'putty',
    'Putty and red',
    0xFFC8BCA8,
    trim: 0xFF68606C,
    accent: 0xFFD84840,
    muted: true,
  ),
];

final _trackWays = [
  _way(
    'desert',
    'Red desert',
    0xFF7C5468,
    trim: 0xFFD88858,
    accent: 0xFF48B8B0,
    metal: 0xFF7C7088,
  ),
  _way(
    'teal',
    'Painted sleepers',
    0xFF3C9C98,
    trim: 0xFFC8B494,
    accent: 0xFFF07050,
    metal: 0xFF606080,
  ),
  _way(
    'rust',
    'Rusted rails',
    0xFFD0A878,
    trim: 0xFF7888A8,
    accent: 0xFFB0D848,
    metal: 0xFFB0603C,
  ),
  _way(
    'grape',
    'Grape and pink',
    0xFF6850A0,
    trim: 0xFFDCC0CC,
    accent: 0xFFF078A8,
    metal: 0xFFA8A8BC,
  ),
];

final _bufferWays = [
  _way(
    'hazard',
    'Yellow and black',
    0xFFF2C038,
    trim: 0xFF443C54,
    accent: 0xFFE06048,
    metal: 0xFF7880A0,
  ),
  _way(
    'blue',
    'Blue and white',
    0xFF3C78D0,
    trim: 0xFFF0ECE4,
    accent: 0xFFF08840,
    metal: 0xFF606080,
  ),
  _way(
    'lime',
    'Lime and violet',
    0xFFA8D848,
    trim: 0xFF6C48A8,
    accent: 0xFFF0E8D4,
    metal: 0xFF685C80,
  ),
  _way(
    'pink',
    'Pink and teal',
    0xFFF078A8,
    trim: 0xFF2C9898,
    accent: 0xFFF4D048,
    metal: 0xFFA0A0B8,
  ),
];

final _signalWays = [
  _way(
    'blue',
    'Yellow and blue',
    0xFFF4CC48,
    trim: 0xFF485080,
    accent: 0xFF3C78D0,
  ),
  _way(
    'teal',
    'Teal and pink',
    0xFF40A8A4,
    trim: 0xFF50486C,
    accent: 0xFFF078A8,
  ),
  _way(
    'violet',
    'Violet and lime',
    0xFF8860C8,
    trim: 0xFF585470,
    accent: 0xFFB0E048,
  ),
  _way(
    'rust',
    'Red and cream',
    0xFFC84C44,
    trim: 0xFF6C5C68,
    accent: 0xFFF0E0C0,
  ),
];

/// Their colourways (each piece's own colours come first, as drawn).
final bunkerColourways = <String, List<RoomColourway>>{
  'bkTube': _tubeWays,
  'bkFloorLight': _floorWays,
  'bkHatch': _hatchWays,
  'bkBunk': _bunkWays,
  'bkLockers': _lockerWays,
  'bkTrack': _trackWays,
  'bkBuffer': _bufferWays,
  'bkSignal': _signalWays,
};
