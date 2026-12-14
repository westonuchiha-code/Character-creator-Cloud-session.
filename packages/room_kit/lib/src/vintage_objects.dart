/// Vintage tech as plain models ([vintageObjects]) with their colour
/// slots and colourways ([vintageSlots], [vintageColourways]:
/// colourways.dart reads them): an LED clock radio, a valve
/// oscilloscope and a small bench scope, a wooden valve radio, an
/// analogue multimeter with its test leads, a reel-to-reel tape deck, a
/// transistor radio and a tray of valves and parts.
///
/// Our own shapes, never a real set, and no make or logo
/// (vintage_art.dart: dials and scales carry numbers only). The clock
/// radio and the transistor radio are plastic, and their clear
/// colourways ([ShapeKit.inside]) show what is inside: boards, a
/// speaker, a transformer, a ferrite rod, a battery. The wood and metal
/// cabinets stay solid.
///
/// True sizes (a clock radio 22 cm wide, a 7 inch tape reel, a valve
/// 5-11 cm tall). Every piece is a closed outline pushed out from the
/// face it sits on, its bottom left open (it touches that face, never
/// cuts into it); layers over each other stand at least 2 mm apart (no
/// depth buffer: docs/MODEL_RULES.md). Front is +z.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agCcw, agInset, agLathe, agTop, agTube;
import 'catalogue.dart';
import 'colourways.dart';
import 'vintage_art.dart' show scopeKnobs, scopePlateH, scopePlateW;

part 'vintage_models.dart';

typedef _P = AgP;

/// A colour picture's tint (it keeps its own colours).
const _pic = 0xFFFFFFFF;

/// What shows inside a clear shell.
const _chip = 0xFF24222A, _copper = 0xFFC8783A, _metal = 0xFFB8BCC4;
const _cellRed = 0xFFD8403A, _capBlue = 0xFF2E58B0;
const _capDark = 0xFF2C2A36, _wireDark = 0xFF2A2830;
const _magnet = 0xFF3A3A44, _glassDark = 0xFF3A3C48;
const _ink = 0xFF2A2832;

/// How a piece looks: its colour, picture, the swap's picture, the more
/// looks' pictures and group; [inside]: only in a clear colourway.
class _Look {
  const _Look(
    this.colour, {
    this.tex,
    this.alt,
    this.looks,
    this.inside = false,
  });
  final int colour;
  final String? tex, alt;
  final List<String>? looks;
  final String group = 'body';
  final bool inside;
}

/// A piece: its triangles and how they look.
class _Pc {
  _Pc(this.geo, this.look);
  final AgGeo geo;
  final _Look look;

  _Pc moved(Matrix4 m) => _Pc(geo.moved(m), look);
}

void _add(ShapeKit k, List<_Pc> ps, [Matrix4? m]) {
  for (final p in ps) {
    if (p.geo.tris.isEmpty) continue;
    final l = p.look;
    k.mesh(
      p.geo.build(m ?? Matrix4.identity()),
      l.colour,
      group: l.group,
      tex: l.tex,
      alt: l.alt,
      looks: l.looks,
      map: l.tex == null ? null : const TexMap.mesh(),
      inside: l.inside,
    );
  }
}

List<_Pc> _moved(List<_Pc> ps, Matrix4 m) => [for (final p in ps) p.moved(m)];

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);
Vector3 _vp(_P p, double z) => Vector3(p.$1, p.$2, z);

// ------------------------------------------------------------- placing

/// A frame at [o] whose x and y are [x] and [y] (unit, at right angles;
/// its z their cross).
Matrix4 _frame(Vector3 o, Vector3 x, Vector3 y) {
  final z = x.cross(y);
  return Matrix4(
    x.x,
    x.y,
    x.z,
    0, //
    y.x,
    y.y,
    y.z,
    0, //
    z.x,
    z.y,
    z.z,
    0, //
    o.x,
    o.y,
    o.z,
    1,
  );
}

Matrix4 _at(double x, double y, double z) => Matrix4.translation(_v(x, y, z));

/// A piece built along +z turned to point along +y, at ([x], [y], [z]).
Matrix4 _upAt(double x, double y, double z) =>
    _at(x, y, z) * Matrix4.rotationX(-math.pi / 2);

/// A piece built along +z turned to point along +x.
Matrix4 _rightAt(double x, double y, double z) =>
    _at(x, y, z) * Matrix4.rotationY(math.pi / 2);

// ------------------------------------------------------------- outlines

double _area(List<_P> o) {
  var a = 0.0;
  for (var i = 0; i < o.length; i++) {
    final p = o[i], q = o[(i + 1) % o.length];
    a += p.$1 * q.$2 - q.$1 * p.$2;
  }
  return a / 2;
}

/// Triangles over a simple outline [o] (counter-clockwise): ear clipping.
List<(int, int, int)> _tris(List<_P> o) {
  final idx = [for (var i = 0; i < o.length; i++) i];
  final out = <(int, int, int)>[];
  double cross(_P a, _P b, _P c) =>
      (b.$1 - a.$1) * (c.$2 - a.$2) - (b.$2 - a.$2) * (c.$1 - a.$1);
  bool inTri(_P p, _P a, _P b, _P c) =>
      cross(a, b, p) > 1e-12 &&
      cross(b, c, p) > 1e-12 &&
      cross(c, a, p) > 1e-12;
  var guard = 0;
  while (idx.length > 3 && guard++ < 20000) {
    var cut = false;
    for (var i = 0; i < idx.length; i++) {
      final ia = idx[(i - 1 + idx.length) % idx.length];
      final ib = idx[i], ic = idx[(i + 1) % idx.length];
      final a = o[ia], b = o[ib], c = o[ic];
      if (cross(a, b, c) <= 1e-12) continue;
      var blocked = false;
      for (final j in idx) {
        if (j == ia || j == ib || j == ic) continue;
        if (inTri(o[j], a, b, c)) {
          blocked = true;
          break;
        }
      }
      if (blocked) continue;
      out.add((ia, ib, ic));
      idx.removeAt(i);
      cut = true;
      break;
    }
    if (!cut) {
      // (Only straight runs left: drop the flattest corner.)
      var best = 0, flat = double.infinity;
      for (var i = 0; i < idx.length; i++) {
        final c = cross(
          o[idx[(i - 1 + idx.length) % idx.length]],
          o[idx[i]],
          o[idx[(i + 1) % idx.length]],
        ).abs();
        if (c < flat) {
          flat = c;
          best = i;
        }
      }
      idx.removeAt(best);
    }
  }
  if (idx.length == 3) out.add((idx[0], idx[1], idx[2]));
  return out;
}

/// A flat cap over outline [o] at [z] facing [out] (+z or -z), its
/// picture by [uv].
void _cap(AgGeo g, List<_P> o, double z, double out, AgP Function(_P) uv) {
  o = agCcw(o);
  for (final (a, b, c) in _tris(o)) {
    g.tri(
      _vp(o[a], z),
      _vp(o[b], z),
      _vp(o[c], z),
      uv(o[a]),
      uv(o[b]),
      uv(o[c]),
      _v(0, 0, out),
    );
  }
}

/// A flat cap of its own.
AgGeo _capGeo(List<_P> o, double z, double out, AgP Function(_P) uv) {
  final g = AgGeo();
  _cap(g, o, z, out, uv);
  return g;
}

/// The bounds of [o]: (left, bottom, width, height).
(double, double, double, double) _bounds(List<_P> o) {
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

/// A picture laid once over [o]'s bounds (its top at the top).
AgP Function(_P) _fitUv(List<_P> o) {
  final (x0, y0, w, h) = _bounds(o);
  return (p) => ((p.$1 - x0) / w, 1 - (p.$2 - y0) / h);
}

/// A picture tiled [rep] metres a repeat.
AgP Function(_P) _tileUv(double rep) =>
    (p) => (p.$1 / rep, -p.$2 / rep);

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

List<_P> _circle(double cx, double cy, double r, {int seg = 12}) => [
  for (var k = 0; k < seg; k++)
    (
      cx + r * math.cos(2 * math.pi * k / seg),
      cy + r * math.sin(2 * math.pi * k / seg),
    ),
];

/// A pill [w] long and [h] across (along x).
List<_P> _pill(double cx, double cy, double w, double h, {int seg = 3}) {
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

/// [o] scaled [s] about ([cx], [cy]) and moved by ([dx], [dy]).
List<_P> _scaled(
  List<_P> o,
  double s, {
  double sy = -1,
  double cx = 0,
  double cy = 0,
  double dx = 0,
  double dy = 0,
}) => [
  for (final (x, y) in o)
    (cx + (x - cx) * s + dx, cy + (y - cy) * (sy < 0 ? s : sy) + dy),
];

// --------------------------------------------------------------- shapes

/// Outline [o] pushed out from [z0] to [z1], its top edge bevelled
/// [bevel] in; its top unless [top] is false, its back only if [back].
/// Its sides tiled [rep] metres a repeat; its top tiled too, or its
/// picture laid once over it ([fit]).
AgGeo _prism(
  List<_P> o,
  double z0,
  double z1, {
  double bevel = 0,
  bool top = true,
  bool back = false,
  bool fit = false,
  double rep = 0.1,
}) {
  final g = AgGeo();
  o = agCcw(o);
  final n = o.length;
  final zs = z1 - bevel;
  final up = bevel > 0 ? agInset(o, bevel) : o;
  var s = 0.0;
  for (var i = 0; i < n; i++) {
    final a = o[i], b = o[(i + 1) % n];
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final l = math.sqrt(dx * dx + dy * dy);
    if (l < 1e-9) continue;
    final out = _v(dy / l, -dx / l, 0);
    // (A picture laid once over the top: the sides take its corner.)
    AgP uv(double along, double z) =>
        fit ? (0.02, 0.02) : ((s + along) / rep, (z1 - z) / rep);
    g.quad(
      _vp(a, z0),
      _vp(b, z0),
      _vp(b, zs),
      _vp(a, zs),
      uv(0, z0),
      uv(l, z0),
      uv(l, zs),
      uv(0, zs),
      out,
    );
    if (bevel > 0) {
      g.quad(
        _vp(a, zs),
        _vp(b, zs),
        _vp(up[(i + 1) % n], z1),
        _vp(up[i], z1),
        uv(0, zs),
        uv(l, zs),
        uv(l, z1),
        uv(0, z1),
        out + _v(0, 0, 1),
      );
    }
    s += l;
  }
  if (top) _cap(g, up, z1, 1, fit ? _fitUv(up) : _tileUv(rep));
  if (back) _cap(g, o, z0, -1, fit ? _fitUv(o) : _tileUv(rep));
  return g;
}

/// Rings of the same count ([rings]: outline and z, in order) joined
/// side to side; the last ring capped ([end]) and the first ([start]).
/// Pictures tiled [rep] metres a repeat; the end cap's laid once over it
/// ([fitEnd]).
AgGeo _loft(
  List<(List<_P>, double)> rings, {
  bool start = false,
  bool end = true,
  bool fitEnd = false,
  double rep = 0.1,
}) {
  final g = AgGeo();
  final rs = [for (final (o, z) in rings) (agCcw(o), z)];
  final n = rs.first.$1.length;
  var v = 0.0;
  for (var j = 0; j + 1 < rs.length; j++) {
    final (o0, z0) = rs[j];
    final (o1, z1) = rs[j + 1];
    var s = 0.0;
    final dv = (z1 - z0).abs() + 0.01;
    for (var i = 0; i < n; i++) {
      final a = o0[i], b = o0[(i + 1) % n];
      final c = o1[(i + 1) % n], d = o1[i];
      final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
      final l = math.sqrt(dx * dx + dy * dy) + 1e-9;
      g.quad(
        _vp(a, z0),
        _vp(b, z0),
        _vp(c, z1),
        _vp(d, z1),
        (s / rep, v / rep),
        ((s + l) / rep, v / rep),
        ((s + l) / rep, (v + dv) / rep),
        (s / rep, (v + dv) / rep),
        _v(dy / l, -dx / l, 0),
      );
      s += l;
    }
    v += dv;
  }
  final (oe, ze) = rs.last;
  final (_, z2) = rs[rs.length - 2];
  if (end) {
    _cap(g, oe, ze, ze >= z2 ? 1 : -1, fitEnd ? _fitUv(oe) : _tileUv(rep));
  }
  final (os, zs) = rs.first;
  final (_, z1) = rs[1];
  if (start) _cap(g, os, zs, zs >= z1 ? 1 : -1, _tileUv(rep));
  return g;
}

/// A profile of (z, y) points pushed out along x from [x0] to [x1]: its
/// sides along the profile (those of [skip], edge i from point i to the
/// next, left out: they lie on something), its ends unless [left] or
/// [right] is false. Pictures tiled [rep] metres a repeat, or laid once round its
/// sides ([fit]: across x, and round the profile from its first point).
AgGeo _alongX(
  List<_P> profile,
  double x0,
  double x1, {
  Set<int> skip = const {},
  bool left = true,
  bool right = true,
  bool fit = false,
  double rep = 0.1,
}) {
  final g = AgGeo();
  final n = profile.length;
  var cz = 0.0, cy = 0.0;
  for (final (z, y) in profile) {
    cz += z / n;
    cy += y / n;
  }
  Vector3 at(double x, _P p) => _v(x, p.$2, p.$1);
  var total = 0.0;
  for (var i = 0; i < n; i++) {
    final a = profile[i], b = profile[(i + 1) % n];
    total += math.sqrt(
      (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
    );
  }
  var s = 0.0;
  for (var i = 0; i < n; i++) {
    final a = profile[i], b = profile[(i + 1) % n];
    final l = math.sqrt(
      (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
    );
    if (!skip.contains(i)) {
      final mz = (a.$1 + b.$1) / 2 - cz, my = (a.$2 + b.$2) / 2 - cy;
      AgP uv(double x, double t) =>
          fit ? ((x - x0) / (x1 - x0), t / total) : (x / rep, t / rep);
      g.quad(
        at(x0, a),
        at(x1, a),
        at(x1, b),
        at(x0, b),
        uv(x0, s),
        uv(x1, s),
        uv(x1, s + l),
        uv(x0, s + l),
        _v(0, my, mz),
      );
    }
    s += l;
  }
  {
    final o = agCcw(profile);
    for (final (x, d) in [if (left) (x0, -1.0), if (right) (x1, 1.0)]) {
      for (final (ia, ib, ic) in _tris(o)) {
        AgP uv(_P p) => (p.$1 / rep, -p.$2 / rep);
        g.tri(
          at(x, o[ia]),
          at(x, o[ib]),
          at(x, o[ic]),
          uv(o[ia]),
          uv(o[ib]),
          uv(o[ic]),
          _v(d, 0, 0),
        );
      }
    }
  }
  return g;
}

/// A cylinder round the z axis from [z0] to [z1], [r] round; its front
/// and back closed unless told not.
AgGeo _cyl(
  double r,
  double z0,
  double z1, {
  int seg = 12,
  bool front = true,
  bool back = true,
  double? fitR,
}) => agLathe(
  [if (back) (z0, 0.0), (z0, r), (z1, r), if (front) (z1, 0.0)],
  seg: seg,
  fitR: fitR,
);

/// A ring round the z axis from [z0] to [z1] between [ri] and [ro];
/// its back left open when it sits on a face ([back] false).
AgGeo _ringZ(
  double ri,
  double ro,
  double z0,
  double z1, {
  int seg = 14,
  bool back = true,
}) => agLathe([
  if (back) (z0, ri),
  (z0, ro),
  (z1, ro),
  (z1, ri),
  (z0, ri),
], seg: seg);

/// A flat face over outline [o] at [z] facing +z, with a rectangular
/// hole ([hx0], [hy0]) to ([hx1], [hy1]) (the outline cut round it).
AgGeo _holed(
  List<_P> o,
  double z,
  double hx0,
  double hy0,
  double hx1,
  double hy1, {
  double rep = 0.1,
}) {
  List<_P> clip(
    List<_P> poly,
    bool Function(_P) inside,
    _P Function(_P, _P) cut,
  ) {
    final out = <_P>[];
    for (var i = 0; i < poly.length; i++) {
      final a = poly[i], b = poly[(i + 1) % poly.length];
      final ia = inside(a), ib = inside(b);
      if (ia) out.add(a);
      if (ia != ib) out.add(cut(a, b));
    }
    return out;
  }

  _P atY(_P a, _P b, double y) {
    final t = (y - a.$2) / (b.$2 - a.$2);
    return (a.$1 + (b.$1 - a.$1) * t, y);
  }

  _P atX(_P a, _P b, double x) {
    final t = (x - a.$1) / (b.$1 - a.$1);
    return (x, a.$2 + (b.$2 - a.$2) * t);
  }

  final c = agCcw(o);
  final above = clip(c, (p) => p.$2 >= hy1, (a, b) => atY(a, b, hy1));
  final below = clip(c, (p) => p.$2 <= hy0, (a, b) => atY(a, b, hy0));
  final mid = clip(
    clip(c, (p) => p.$2 <= hy1, (a, b) => atY(a, b, hy1)),
    (p) => p.$2 >= hy0,
    (a, b) => atY(a, b, hy0),
  );
  final left = clip(mid, (p) => p.$1 <= hx0, (a, b) => atX(a, b, hx0));
  final right = clip(mid, (p) => p.$1 >= hx1, (a, b) => atX(a, b, hx1));
  final g = AgGeo();
  for (final part in [above, below, left, right]) {
    if (part.length < 3 || _area(part).abs() < 1e-10) continue;
    _cap(g, part, z, 1, _tileUv(rep));
  }
  return g;
}

/// A tube along [path] ([r] round, [sides] sides), its ends closed
/// unless told not.
AgGeo _tube(
  List<Vector3> path,
  double r, {
  int sides = 6,
  bool capStart = true,
  bool caps = true,
}) => agTube(path, r, sides: sides, capStart: capStart, caps: caps);

/// A smooth path through [pts] (Catmull-Rom, [n] steps a span).
List<Vector3> _smooth(List<Vector3> pts, {int n = 4}) {
  final out = <Vector3>[pts.first];
  for (var i = 0; i + 1 < pts.length; i++) {
    final p0 = pts[math.max(0, i - 1)], p1 = pts[i];
    final p2 = pts[i + 1], p3 = pts[math.min(pts.length - 1, i + 2)];
    for (var k = 1; k <= n; k++) {
      final t = k / n, t2 = t * t, t3 = t2 * t;
      out.add(
        (p1 * 2 +
                (p2 - p0) * t +
                (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 +
                (p1 * 3 - p0 - p2 * 3 + p3) * t3) *
            0.5,
      );
    }
  }
  return out;
}

// ----------------------------------------------------- common pieces

/// A raised bezel from [outer] to [inner] (the same count) on a face at
/// [t], [h] tall, the screen ([screen]) sunk 1.5 mm in it (2 mm off
/// the face), bulged [bulge] in its middle (a picture tube).
List<_Pc> _screen(
  List<_P> outer,
  List<_P> inner,
  double t,
  _Look bezel,
  _Look screen, {
  double h = 0.0035,
  double bulge = 0,
}) {
  final g = AgGeo();
  final o = agCcw(outer), i = agCcw(inner);
  final n = o.length;
  final zs = t + 0.002;
  for (var k = 0; k < n; k++) {
    final a = o[k], b = o[(k + 1) % n], c = i[k], d = i[(k + 1) % n];
    final ox = b.$1 - a.$1, oy = b.$2 - a.$2;
    const uv = (0.3, 0.3);
    g.quad(
      _vp(a, t),
      _vp(b, t),
      _vp(b, t + h),
      _vp(a, t + h),
      uv,
      uv,
      uv,
      uv,
      _v(oy, -ox, 0),
    );
    g.quad(
      _vp(a, t + h),
      _vp(b, t + h),
      _vp(d, t + h),
      _vp(c, t + h),
      uv,
      uv,
      uv,
      uv,
      _v(0, 0, 1),
    );
    final ix = d.$1 - c.$1, iy = d.$2 - c.$2;
    g.quad(
      _vp(c, zs),
      _vp(d, zs),
      _vp(d, t + h),
      _vp(c, t + h),
      uv,
      uv,
      uv,
      uv,
      _v(-iy, ix, 0),
    );
  }
  final fit = _fitUv(i);
  final AgGeo s;
  if (bulge > 0) {
    final (x0, y0, w, hh) = _bounds(i);
    final cx = x0 + w / 2, cy = y0 + hh / 2;
    final mid = _scaled(i, 0.55, cx: cx, cy: cy);
    final s0 = _loft([(i, zs), (mid, zs + bulge)], end: false);
    s = AgGeo();
    for (final (a, b, c, _, _, _) in s0.tris) {
      AgP m(Vector3 p) => fit((p.x, p.y));
      s.tri(a, b, c, m(a), m(b), m(c), (b - a).cross(c - a));
    }
    _cap(s, mid, zs + bulge, 1, fit);
  } else {
    s = AgGeo();
    _cap(s, i, zs, 1, fit);
  }
  return [_Pc(g, bezel), _Pc(s, screen)];
}

/// A button: outline [o] on a face at [t], [h] tall, bevelled.
_Pc _button(List<_P> o, double t, double h, _Look l, {double bevel = 0.0008}) =>
    _Pc(_prism(o, t, t + h, bevel: bevel, rep: 0.05), l);

/// A plate laid on a face at [t] with its picture once over it (a
/// grille, a window).
_Pc _plate(List<_P> o, double t, double h, _Look l, {double bevel = 0.0005}) =>
    _Pc(_prism(o, t, t + h, bevel: bevel, fit: true), l);

const _boardLook = _Look(_pic, tex: 'vt_board', inside: true);

/// A green board over [o] from [z0], 1.5 mm thick, with chips ((x, y,
/// w, h) on its face) and its other bits.
List<_Pc> _board(
  List<_P> o,
  double z0, {
  List<(double, double, double, double)> chips = const [],
}) {
  final z1 = z0 + 0.0015;
  final g = _prism(o, z0, z1, back: true, rep: 0.04);
  final c = AgGeo();
  for (final (x, y, w, h) in chips) {
    c.tris.addAll(
      _prism(_rr(x, y, w, h, 0.0005, seg: 1), z1, z1 + 0.0016).tris,
    );
  }
  return [
    _Pc(g, _boardLook),
    if (chips.isNotEmpty) _Pc(c, const _Look(_chip, inside: true)),
  ];
}

/// A copper coil (round the z axis) from [z0], [h] tall.
List<_Pc> _coilPart(double ro, double z0, double h) => [
  _Pc(_ringZ(ro * 0.45, ro, z0, z0 + h), const _Look(_copper, inside: true)),
];

/// A capacitor standing on a board (round the z axis) from [z0].
List<_Pc> _capacitor(double r, double z0, double h, {int c = _capBlue}) => [
  _Pc(_cyl(r, z0, z0 + h, back: false), _Look(c, inside: true)),
];

/// A speaker seen from inside: its magnet and frame behind a face at
/// [t] (its front 2 mm behind), [r] round, [d] deep (round the z axis).
List<_Pc> _speakerBack(double r, double t, double d) {
  final f = t - 0.002;
  return [
    _Pc(
      agLathe([(f, r), (f - d * 0.55, r * 0.42), (f - d * 0.55, 0)], seg: 14),
      const _Look(_metal, inside: true),
    ),
    _Pc(
      _cyl(r * 0.36, f - d, f - d * 0.55, front: false),
      const _Look(_magnet, inside: true),
    ),
  ];
}

// ---------------------------------------------------------- catalogue

RoomObjectType _type(
  String id,
  String label,
  void Function(ShapeKit k) f, {
  String? swap,
  List<String>? looks,
  String group = 'Electronics',
}) => RoomObjectType(
  id,
  label,
  group,
  1,
  1,
  agTop(f),
  f,
  small: true,
  tags: RoomTags(swap: swap, looks: looks),
);

/// The vintage tech: a clock radio, two oscilloscopes, a valve radio, a
/// multimeter, a tape deck, a transistor radio and a tray of valves.
final vintageObjects = <RoomObjectType>[
  _type('vtClockRadio', 'LED clock radio', _clockRadio, swap: 'Alarm set'),
  _type(
    'vtScope',
    'Valve oscilloscope',
    (k) => _scope(k),
    swap: 'Square wave',
    looks: const ['Loop figure'],
  ),
  _type(
    'vtScopeBench',
    'Bench oscilloscope',
    _benchScope,
    swap: 'Square wave',
    looks: const ['Loop figure'],
  ),
  _type('vtValveRadio', 'Valve radio', _valveRadio, swap: 'Dial lit'),
  _type(
    'vtMeter',
    'Multimeter with test leads',
    _meterModel,
    swap: 'Needle up',
  ),
  _type('vtReelDeck', 'Reel-to-reel tape deck', _reelDeck, swap: 'Peaking'),
  _type('vtTransistor', 'Transistor radio', _transistor, swap: 'FM dial'),
  _type(
    'vtValveTray',
    'Tray of valves and parts',
    _valveTray,
    group: 'Small things',
  ),
];

/// A model's colours: its case (`body`: the slot a clear colourway
/// makes see-through), a panel, bezel or keys (`trim`), a detail
/// (`accent`: knobs, chrome, a snooze bar) and its cloth (`fabric`).
class _Cols {
  const _Cols(this.body, this.trim, this.accent, [this.fabric]);
  final int body, trim, accent;
  final int? fabric;
}

const _clockCols = _Cols(0xFFE2D8BE, 0xFF3A3632, 0xFFC0803A);
const _scopeCols = _Cols(0xFF5A6A80, 0xFFC4C8CC, 0xFF26262A);
const _benchCols = _Cols(0xFFDCD2B8, 0xFF3A5A9C, 0xFF2A2A2E);
const _radioCols = _Cols(0xFF8A4A26, 0xFF3E2216, 0xFFC8A050, 0xFFC8B48A);
const _meterCols = _Cols(0xFFD6C49C, 0xFF242428, 0xFFB8BCC4);
const _deckCols = _Cols(0xFF26262C, 0xFFC8CACE, 0xFF9A9EA6);
const _transCols = _Cols(0xFFE8604C, 0xFFD8B860, 0xFFC8CCD4);
const _trayCols = _Cols(0xFF9A6034, 0xFF2A2624, 0xFF3A6AC8, 0xFF7A2A3A);

final _colsOf = <String, _Cols>{
  'vtClockRadio': _clockCols,
  'vtScope': _scopeCols,
  'vtScopeBench': _benchCols,
  'vtValveRadio': _radioCols,
  'vtMeter': _meterCols,
  'vtReelDeck': _deckCols,
  'vtTransistor': _transCols,
  'vtValveTray': _trayCols,
};

/// Each model's colour slots. Each part is plain or a grey picture
/// tinted by its colour, so a colourway keeps the grain (wood, brushed
/// metal, cloth) and turns the colour.
final vintageSlots = <String, List<ColourSlot>>{
  for (final e in _colsOf.entries)
    e.key: [
      ColourSlot('body', [e.value.body]),
      ColourSlot('trim', [e.value.trim]),
      ColourSlot('accent', [e.value.accent]),
      if (e.value.fabric case final f?) ColourSlot('fabric', [f]),
    ],
};

RoomColourway _way(
  String id,
  String label,
  int body,
  int trim,
  int accent, {
  int? fabric,
  bool muted = false,
  bool clear = false,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': trim, 'accent': accent, 'fabric': ?fabric},
  muted: muted,
  clear: clear ? const {'body'} : const {},
);

// The clear tints: smoke, grape, ice, lime.
const _smoke = 0xFF9A98A6, _grape = 0xFFB48CF4, _ice = 0xFFD8E8F4;
const _lime = 0xFFB4EC6C;

/// The colourways after each model's own look: bold pairings, clear
/// ones only for the plastic radios; at most one muted.
final vintageColourways = <String, List<RoomColourway>>{
  'vtClockRadio': [
    _way(
      'clearSmoke',
      'Clear smoke, red keys',
      _smoke,
      0xFFD83A34,
      0xFFF0E6D0,
      clear: true,
    ),
    _way(
      'clearGrape',
      'Clear grape',
      _grape,
      0xFF2A2830,
      0xFF8CE85C,
      clear: true,
    ),
    _way('avocado', 'Avocado and orange', 0xFF7A9A3A, 0xFFF4EEDC, 0xFFF07A1C),
  ],
  'vtScope': [
    _way('hammerGreen', 'Hammertone green', 0xFF3E7A5A, 0xFFD8D4C4, 0xFF1E1E22),
    _way('signal', 'Signal orange', 0xFFE06A28, 0xFFE8E4DA, 0xFF2A2A30),
    _way('labBlue', 'Lab blue and yellow', 0xFF2A4AA0, 0xFFB8C8E0, 0xFFE8C040),
    _way(
      'battleship',
      'Battleship grey',
      0xFF7A7C7E,
      0xFFA8AAA8,
      0xFF3A3A3A,
      muted: true,
    ),
  ],
  'vtScopeBench': [
    _way('tealMustard', 'Teal and mustard', 0xFF2A8A8A, 0xFFE0B030, 0xFF1E1E22),
    _way('lilac', 'Lilac and charcoal', 0xFFC8B4E8, 0xFF34323A, 0xFFE84C8C),
    _way('redWhite', 'Red and white', 0xFFF0ECE4, 0xFFC82C30, 0xFF26242A),
  ],
  'vtValveRadio': [
    _way(
      'redLacquer',
      'Red lacquer',
      0xFFB82C2C,
      0xFF2A1A18,
      0xFFE0B848,
      fabric: 0xFFE8DCC0,
    ),
    _way(
      'jadeIvory',
      'Jade and ivory',
      0xFF2E8A6A,
      0xFFE6DCC4,
      0xFFD8B850,
      fabric: 0xFFEADFC4,
    ),
    _way(
      'midnight',
      'Midnight and gold',
      0xFF2A2E5A,
      0xFF14142A,
      0xFFE8C048,
      fabric: 0xFFE88A3A,
    ),
    _way(
      'blondeOak',
      'Blonde oak',
      0xFFC89A60,
      0xFF6A4A2E,
      0xFFB8A070,
      fabric: 0xFF9A8A6A,
      muted: true,
    ),
  ],
  'vtMeter': [
    _way('safety', 'Safety yellow', 0xFFF0C820, 0xFF1E1E22, 0xFF2A2A2E),
    _way('mint', 'Mint and slate', 0xFF9CD8C0, 0xFF2A3A44, 0xFFE8E8E0),
    _way('brick', 'Brick and cream', 0xFFB8482E, 0xFFF0E6CC, 0xFF3A3A3A),
  ],
  'vtReelDeck': [
    _way('silver', 'All silver', 0xFFB8BCC2, 0xFFDCDEE2, 0xFF3A3A40),
    _way('cobalt', 'Cobalt and silver', 0xFF2A3E8A, 0xFFD0D4DA, 0xFFE8C048),
    _way('oxblood', 'Oxblood and brass', 0xFF5A1A22, 0xFFD8B870, 0xFF2A2026),
  ],
  'vtTransistor': [
    _way(
      'clearIce',
      'Clear ice, gold grille',
      _ice,
      0xFFD8B860,
      0xFFC8CCD4,
      clear: true,
    ),
    _way('clearLime', 'Clear lime', _lime, 0xFFF0EEE6, 0xFFF04C9C, clear: true),
    _way('navyPink', 'Navy and pink', 0xFF24306A, 0xFFF08CB4, 0xFFE8E4DA),
  ],
  'vtValveTray': [
    _way(
      'navyFelt',
      'Navy felt',
      0xFF5A3420,
      0xFF2A2624,
      0xFFE8C040,
      fabric: 0xFF24306E,
    ),
    _way(
      'mustardTeal',
      'Mustard felt, teal tray',
      0xFF2A7A80,
      0xFF3A2A24,
      0xFFE04C8C,
      fabric: 0xFFD8A830,
    ),
    _way(
      'violetBlack',
      'Violet felt, black tray',
      0xFF26242A,
      0xFF5A3A28,
      0xFF4CC0A0,
      fabric: 0xFF7A4AC0,
    ),
  ],
};
