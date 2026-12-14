/// Lighters as small decor: a few plain models ([lighterObjects]) with
/// their colour slots and colourways ([lighterSlots],
/// [lighterColourways]: colourways.dart reads them). A disposable gas
/// lighter, a slim flint lighter, a brushed flip-top shut and open and
/// lit, an engraved flip-top and its oval gift tin, a slim electric arc
/// lighter, a trench lighter (lit), a pen lighter (lit, its cap beside
/// it), a jumbo clear lighter and a torch lighter beside its box.
///
/// Our own prints and engravings (lighter_art.dart), never a real make
/// or logo. Each model's only options: its colourway and, where it has
/// one, its second picture (the swap: another print, engraving or
/// grille).
///
/// True sizes: a disposable 25 × 14 × 79 mm, a flip-top 38 × 13 × 57 mm,
/// a trench lighter 24 mm wide and 63 tall, a pen lighter 9 mm across.
/// Built in millimetres, then scaled. Flames are one closed teardrop
/// each (blue foot, white-hot body, orange tip), standing on the wick
/// out of reach of anything else. Layers never lie on each other:
/// prints are pictures on their part, not stickers on it; things
/// standing on a face leave their bottoms out, round things lying down
/// lie on an edge.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agCcw, agInset, agRR, agTop;
import 'catalogue.dart';
import 'colourways.dart';
import 'lighter_art.dart' show boxD, boxFaces, boxH, boxNetH, boxNetW, boxW;
import 'photo_tiles.dart' show photoTexId;

/// A colour picture's tint (it keeps its own colours).
const _pic = 0xFFFFFFFF;

/// The metals: a hood's and wheel's steel, the slim's chrome top, the
/// flip-tops' case, insert and insides, the tin, the arc lighter, brass.
const _steel = 0xFFB8BEC8, _wheelC = 0xFF9A9EA6, _chrome = 0xFFC8CED8;
const _case = 0xFFC4C8CE, _insert = 0xFFAEB4BC, _inside = 0xFF8A9098;
const _tinC = 0xFFC0C6CC, _arcC = 0xFFC4C8D2, _arcIn = 0xFF34343C;
const _brass = 0xFFC8A050, _tankC = 0xFFC6CCD6;

/// Plastics and the rest: the disposable's button, the trench's fuel
/// glass, the jumbo's clear body, fuel tube and button, the torch's
/// body and its black parts, the wick.
const _red = 0xFFD8282C, _amber = 0xFFE0A030, _clearBlue = 0xFF48B4F0;
const _tubeWhite = 0xFFF0F0EC, _jumboBtn = 0xFF2C2C34, _torchRed = 0xFFE03040;
const _black = 0xFF26262C, _wickC = 0xFFE8E0D0, _darkC = 0xFF6A6A70;

/// The plastic of a printed body made clear (its own slot, `accent`:
/// only a clear colourway shows it).
const _dispClear = 0xFFB8DCF0, _slimClear = 0xFFC8E0EC;

/// A printed plastic body between [rings] made clear ([_Pc.inside]):
/// its skin, ends ([top] too: false where a metal top stands on it), the
/// fuel tube from 2.4 mm up to the valve at ([x], [z]) under [valveTop].
List<_Pc> _clearBody(
  List<_Ring> rings,
  int seg,
  int colour, {
  required double x,
  required double valveTop,
  bool top = true,
}) {
  final tube = [_ry(2.4, 1.1, 0, x: x), _ry(valveTop - 4.5, 1.1, 1, x: x)];
  final valve = [
    _ry(valveTop - 4.5, 2.4, 0, x: x),
    _ry(valveTop, 2.4, 1, x: x),
  ];
  _Pc pc(AgGeo g, int c) => _Pc(g, c, _plasticTex, inside: true);
  return [
    pc(_skin(rings, seg, _yAxis), colour),
    if (top) pc(_end(rings.last, seg, _up), colour),
    pc(_end(rings.first, seg, _down), colour),
    pc(_skin(tube, 8, _yAxis), _tubeWhite),
    pc(_end(tube.first, 8, _down), _tubeWhite),
    pc(_skin(valve, 10, _yAxis), _black),
    pc(_end(valve.first, 10, _down), _black),
    pc(_end(valve.last, 10, _up), _black),
  ];
}

/// A piece: its triangles, colour, picture, the swapped look's, group;
/// [inside]: only in a clear colourway, [solid]: never in one (the
/// printed body a clear one replaces).
class _Pc {
  _Pc(
    this.geo,
    this.colour,
    this.tex, {
    this.alt,
    this.group = 'body',
    this.inside = false,
    this.solid = false,
  });
  final AgGeo geo;
  final int colour;
  final String tex;
  final String? alt;
  final String group;
  final bool inside, solid;

  _Pc moved(Matrix4 m) => _Pc(
    geo.moved(m),
    colour,
    tex,
    alt: alt,
    group: group,
    inside: inside,
    solid: solid,
  );
}

void _add(ShapeKit k, List<_Pc> ps, Matrix4 m) {
  for (final p in ps) {
    if (p.geo.tris.isEmpty) continue;
    k.mesh(
      p.geo.build(m),
      p.colour,
      group: p.group,
      tex: p.tex,
      alt: p.alt,
      map: const TexMap.mesh(),
      inside: p.inside,
      solid: p.solid,
    );
  }
}

List<_Pc> _moved(List<_Pc> ps, Matrix4 m) => [for (final p in ps) p.moved(m)];

/// Placed at ([x], [z]) mm, turned [yaw]; millimetres to metres.
Matrix4 _at(double x, double z, double yaw) =>
    Matrix4.translation(Vector3(x, 0, z) * 0.001) *
    Matrix4.rotationY(yaw) *
    Matrix4.diagonal3Values(0.001, 0.001, 0.001);

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

final _up = _v(0, 1, 0), _down = _v(0, -1, 0);

String get _chromeTex => photoTexId('silver_chrome');
String get _brassTex => photoTexId('brass');
String get _plasticTex => photoTexId('plastic');

// ----------------------------------------------------------------- round

/// A ring of a round piece: its middle, its two across-axes, its radii
/// on each, and the picture's v there.
typedef _Ring = (
  Vector3 c,
  Vector3 e1,
  Vector3 e2,
  double r1,
  double r2,
  double v,
);

/// [seg] points round [r], the first at -[e2] (a piece lying along a
/// floor with e2 up stands on an edge, not a face).
List<Vector3> _round(_Ring r, int seg) {
  final (c, e1, e2, r1, r2, _) = r;
  return [
    for (var k = 0; k <= seg; k++)
      () {
        final t = -math.pi / 2 + 2 * math.pi * k / seg;
        return c + e1 * (r1 * math.cos(t)) + e2 * (r2 * math.sin(t));
      }(),
  ];
}

/// The skin between [rings], [seg] round, facing out; the picture once
/// round (u) and the rings' v along. [axis]: the way the rings go (for
/// a step between two rings in one place).
AgGeo _skin(List<_Ring> rings, int seg, Vector3 axis) {
  final g = AgGeo();
  for (var i = 0; i + 1 < rings.length; i++) {
    final a = rings[i], b = rings[i + 1];
    final pa = _round(a, seg), pb = _round(b, seg);
    final d = b.$1 - a.$1;
    final ax = d.length > 1e-9 ? (d.clone()..normalize()) : axis;
    final along = d.dot(ax);
    for (var k = 0; k < seg; k++) {
      final mid = (pa[k] + pa[k + 1]) * 0.5 - a.$1;
      final rad = mid - ax * mid.dot(ax);
      if (rad.length > 1e-12) rad.normalize();
      final dr = (b.$4 + b.$5 - a.$4 - a.$5) / 2;
      final out = rad * along - ax * dr;
      g.quad(
        pa[k],
        pa[k + 1],
        pb[k + 1],
        pb[k],
        (k / seg, a.$6),
        ((k + 1) / seg, a.$6),
        ((k + 1) / seg, b.$6),
        (k / seg, b.$6),
        out,
      );
    }
  }
  return g;
}

/// A flat end over ring [r] facing [out], its picture once over it.
AgGeo _end(_Ring r, int seg, Vector3 out) {
  final g = AgGeo();
  final pts = _round(r, seg);
  for (var k = 0; k < seg; k++) {
    final t0 = -math.pi / 2 + 2 * math.pi * k / seg;
    final t1 = -math.pi / 2 + 2 * math.pi * (k + 1) / seg;
    g.tri(
      r.$1,
      pts[k],
      pts[k + 1],
      (0.5, 0.5),
      (0.5 + 0.5 * math.cos(t0), 0.5 - 0.5 * math.sin(t0)),
      (0.5 + 0.5 * math.cos(t1), 0.5 - 0.5 * math.sin(t1)),
      out,
    );
  }
  return g;
}

/// [g] turned to face the other way (an inside wall).
AgGeo _flipped(AgGeo g) => AgGeo()
  ..tris.addAll([
    for (final (a, b, c, ua, ub, uc) in g.tris) (a, c, b, ua, uc, ub),
  ]);

/// [g] with every texel at [uv] (a part in one plain colour of a print).
AgGeo _flatUv(AgGeo g, AgP uv) => AgGeo()
  ..tris.addAll([
    for (final (a, b, c, _, _, _) in g.tris) (a, b, c, uv, uv, uv),
  ]);

/// An upright ring at height [y]: [rx] across, [rz] front to back.
_Ring _ry(
  double y,
  double rx,
  double v, {
  double? rz,
  double x = 0,
  double z = 0,
}) => (_v(x, y, z), _v(1, 0, 0), _v(0, 0, 1), rx, rz ?? rx, v);

/// A ring round the z axis at [z] (a wheel), centred at ([x], [y]).
_Ring _rz(double z, double r, double v, double x, double y) =>
    (_v(x, y, z), _v(1, 0, 0), _v(0, 1, 0), r, r, v);

/// A ring round the x axis at [x] (a piece lying along x), its middle
/// [y] up and at [z].
_Ring _rx(double x, double r, double v, double y, double z) =>
    (_v(x, y, z), _v(0, 0, 1), _v(0, 1, 0), r, r, v);

final _xAxis = _v(1, 0, 0), _yAxis = _v(0, 1, 0), _zAxis = _v(0, 0, 1);

/// A spark wheel round the z axis at ([x], [y]), [r] across and [hw]
/// either side; its axle out to [axle] either side (no ends: they meet
/// the cheeks or the hood).
List<_Pc> _wheel(double x, double y, double r, double hw, double axle) {
  const seg = 14;
  final a = _rz(-hw, r, 0, x, y), b = _rz(hw, r, 1, x, y);
  return [
    _Pc(_skin([a, b], seg, _zAxis), _wheelC, 'lt_knurl'),
    _Pc(_end(a, seg, -_zAxis), _wheelC, _chromeTex),
    _Pc(_end(b, seg, _zAxis), _wheelC, _chromeTex),
    for (final s in [-1.0, 1.0])
      _Pc(
        _skin(
          [_rz(s * hw, 0.8, 0, x, y), _rz(s * axle, 0.8, 1, x, y)],
          6,
          _zAxis * s,
        ),
        _wheelC,
        _chromeTex,
      ),
  ];
}

/// A flame standing on [base], [h] tall and [r] at its widest: one
/// closed teardrop.
List<_Pc> _flame(Vector3 base, double h, double r) {
  const prof = [
    (0.0, 0.0),
    (0.05, 0.5),
    (0.16, 0.88),
    (0.3, 1.0),
    (0.47, 0.9),
    (0.64, 0.66),
    (0.8, 0.38),
    (0.92, 0.15),
    (1.0, 0.0),
  ];
  return [
    _Pc(
      _skin(
        [
          for (final (t, f) in prof)
            _ry(base.y + h * t, r * f, t, x: base.x, z: base.z),
        ],
        8,
        _yAxis,
      ),
      _pic,
      'lt_flame',
    ),
  ];
}

// ------------------------------------------------------------- outlines

/// Texel coordinates given a point, its distance round the path and its
/// place along its edge (0..1).
typedef _Uv = AgP Function(Vector3 p, double s, double t);

/// The faces between path [a] at height [ya] and path [b] (the same
/// count) at [yb]: walls (a and b alike), a flat strip (ya == yb) or a
/// bevel. Each faces [outOf] its edge's flat normal, which points away
/// from [ref]'s matching edge (or from [a]'s middle). [only]: just the
/// edges whose normal it passes. [closed]: the path goes round.
AgGeo _loft(
  List<AgP> a,
  double ya,
  List<AgP> b,
  double yb, {
  List<AgP>? ref,
  bool closed = true,
  Vector3 Function(Vector3 n)? outOf,
  _Uv? uv,
  bool Function(Vector3 n)? only,
}) {
  final g = AgGeo();
  final n = a.length;
  var cx = 0.0, cz = 0.0;
  for (final (x, z) in a) {
    cx += x / n;
    cz += z / n;
  }
  final uvOf = uv ?? (p, s, t) => (s / 16, -p.y / 16);
  var s = 0.0;
  for (var i = 0; i < (closed ? n : n - 1); i++) {
    final j = (i + 1) % n;
    final (ax, az) = a[i];
    final (bx, bz) = a[j];
    final l = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
    if (l < 1e-9) continue;
    var nm = _v((bz - az) / l, 0, -(bx - ax) / l);
    final mx = (ax + bx) / 2, mz = (az + bz) / 2;
    final (fx, fz) = ref == null
        ? (cx, cz)
        : ((ref[i].$1 + ref[j].$1) / 2, (ref[i].$2 + ref[j].$2) / 2);
    if (nm.x * (mx - fx) + nm.z * (mz - fz) < 0) nm = -nm;
    if (only != null && !only(nm)) {
      s += l;
      continue;
    }
    final p0 = _v(ax, ya, az), p1 = _v(bx, ya, bz);
    final p2 = _v(b[j].$1, yb, b[j].$2), p3 = _v(b[i].$1, yb, b[i].$2);
    g.quad(
      p0,
      p1,
      p2,
      p3,
      uvOf(p0, s, 0),
      uvOf(p1, s + l, 1),
      uvOf(p2, s + l, 1),
      uvOf(p3, s, 0),
      outOf == null ? nm : outOf(nm),
    );
    s += l;
  }
  return g;
}

/// Walls up outline [o] from [y0] to [y1].
AgGeo _walls(
  List<AgP> o,
  double y0,
  double y1, {
  List<AgP>? ref,
  bool closed = true,
  _Uv? uv,
  bool Function(Vector3 n)? only,
}) => _loft(o, y0, o, y1, ref: ref, closed: closed, uv: uv, only: only);

/// A flat cap over star-shaped outline [o] at [y], up or down.
AgGeo _cap(
  List<AgP> o,
  double y,
  bool up,
  AgP Function(double x, double z) uv,
) {
  final g = AgGeo();
  var cx = 0.0, cz = 0.0;
  for (final (x, z) in o) {
    cx += x / o.length;
    cz += z / o.length;
  }
  for (var i = 0; i < o.length; i++) {
    final (ax, az) = o[i];
    final (bx, bz) = o[(i + 1) % o.length];
    g.tri(
      _v(cx, y, cz),
      _v(ax, y, az),
      _v(bx, y, bz),
      uv(cx, cz),
      uv(ax, az),
      uv(bx, bz),
      up ? _up : _down,
    );
  }
  return g;
}

/// A flat strip between paths [a] and [b] at [y], up or down.
AgGeo _strip(
  List<AgP> a,
  List<AgP> b,
  double y,
  bool up, {
  bool closed = true,
}) => _loft(a, y, b, y, closed: closed, outOf: (_) => up ? _up : _down);

/// A flat plate in the x-y plane from [z0] to [z1], outline [o] (x, y,
/// convex); its edges along the foot ([foot]) left out.
List<AgGeo> _plate(List<AgP> o, double z0, double z1, double foot) {
  final front = AgGeo(), back = AgGeo(), edge = AgGeo();
  var cx = 0.0, cy = 0.0;
  for (final (x, y) in o) {
    cx += x / o.length;
    cy += y / o.length;
  }
  AgP uv(double x, double y) => (x / 16, -y / 16);
  for (var i = 0; i < o.length; i++) {
    final (ax, ay) = o[i];
    final (bx, by) = o[(i + 1) % o.length];
    front.tri(
      _v(cx, cy, z1),
      _v(ax, ay, z1),
      _v(bx, by, z1),
      uv(cx, cy),
      uv(ax, ay),
      uv(bx, by),
      _zAxis,
    );
    back.tri(
      _v(cx, cy, z0),
      _v(ax, ay, z0),
      _v(bx, by, z0),
      uv(cx, cy),
      uv(ax, ay),
      uv(bx, by),
      -_zAxis,
    );
    if ((ay - foot).abs() < 1e-6 && (by - foot).abs() < 1e-6) continue;
    final l = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
    var nm = _v((by - ay) / l, -(bx - ax) / l, 0);
    if (nm.x * ((ax + bx) / 2 - cx) + nm.y * ((ay + by) / 2 - cy) < 0) {
      nm = -nm;
    }
    edge.quad(
      _v(ax, ay, z0),
      _v(bx, by, z0),
      _v(bx, by, z1),
      _v(ax, ay, z1),
      uv(ax, z0),
      uv(bx, z0),
      uv(bx, z1),
      uv(ax, z1),
      nm,
    );
  }
  return [front, back, edge];
}

/// The angles round ([cx], [cz]) of the corners of [os] (their edges cut
/// to [step] mm or less), sorted.
List<double> _angles(List<List<AgP>> os, double cx, double cz, double step) {
  final out = <double>[];
  for (final o in os) {
    for (var i = 0; i < o.length; i++) {
      final (ax, az) = o[i];
      final (bx, bz) = o[(i + 1) % o.length];
      final l = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
      final n = math.max(1, (l / step).ceil());
      for (var k = 0; k < n; k++) {
        final x = ax + (bx - ax) * k / n, z = az + (bz - az) * k / n;
        out.add(math.atan2(z - cz, x - cx));
      }
    }
  }
  out.sort();
  return [
    for (var i = 0; i < out.length; i++)
      if (i == 0 || out[i] - out[i - 1] > 1e-6) out[i],
  ];
}

/// Where rays out of ([cx], [cz]) at [angles] cross outline [o] (convex
/// round that point): two outlines sampled alike can be joined by a
/// strip (a top with a hole), each keeping its own corners.
List<AgP> _rays(List<AgP> o, double cx, double cz, List<double> angles) => [
  for (final a in angles)
    () {
      final dx = math.cos(a), dz = math.sin(a);
      var best = double.infinity;
      for (var i = 0; i < o.length; i++) {
        final (ax, az) = o[i];
        final (bx, bz) = o[(i + 1) % o.length];
        final ex = bx - ax, ez = bz - az;
        final den = dx * ez - dz * ex;
        if (den.abs() < 1e-12) continue;
        final t = ((ax - cx) * ez - (az - cz) * ex) / den;
        final u = ((ax - cx) * dz - (az - cz) * dx) / den;
        if (t > 0 && u >= -1e-9 && u <= 1 + 1e-9) best = math.min(best, t);
      }
      return (cx + dx * best, cz + dz * best);
    }(),
];

/// [g]'s triangles cut in four, again and again, until none is over
/// [max] mm a side (big faces next to small pieces sort badly; all cut
/// alike, so their shared edges still meet).
AgGeo _fine(AgGeo g, double max) {
  var longest = 0.0;
  for (final (a, b, c, _, _, _) in g.tris) {
    for (final e in [b - a, c - b, a - c]) {
      longest = math.max(longest, e.length);
    }
  }
  var tris = g.tris;
  for (var cut = longest; cut > max; cut /= 2) {
    final next = <(Vector3, Vector3, Vector3, AgP, AgP, AgP)>[];
    AgP mid(AgP p, AgP q) => ((p.$1 + q.$1) / 2, (p.$2 + q.$2) / 2);
    for (final (a, b, c, ua, ub, uc) in tris) {
      final ab = (a + b) * 0.5, bc = (b + c) * 0.5, ca = (c + a) * 0.5;
      final uab = mid(ua, ub), ubc = mid(ub, uc), uca = mid(uc, ua);
      next
        ..add((a, ab, ca, ua, uab, uca))
        ..add((ab, b, bc, uab, ub, ubc))
        ..add((ca, bc, c, uca, ubc, uc))
        ..add((ab, bc, ca, uab, ubc, uca));
    }
    tris = next;
  }
  return AgGeo()..tris.addAll(tris);
}

/// A U-shaped path: from ([x1], -[hw]) back to a half round about
/// ([x0], 0) and out to ([x1], [hw]) (a gas lighter's hood, seen from
/// above, open toward +x).
List<AgP> _uPath(double x0, double x1, double hw, {int seg = 6}) => [
  (x1, -hw),
  for (var k = 0; k <= seg; k++)
    (
      x0 + hw * math.cos(-math.pi / 2 - math.pi * k / seg),
      hw * math.sin(-math.pi / 2 - math.pi * k / seg),
    ),
  (x1, hw),
];

/// A gas lighter's hood standing on [y0] up to [y1]: a U of thin sheet
/// round its wheel, open toward +x and at the top.
List<_Pc> _hood(
  double x0,
  double x1,
  double hw,
  double y0,
  double y1, {
  String? alt,
}) {
  const t = 0.42;
  final outer = _uPath(x0, x1, hw), inner = _uPath(x0, x1, hw - t);
  AgP uv(Vector3 p, double s, double _) => (s / 16, (y1 - p.y) / 16);
  final g = AgGeo();
  g.tris
    ..addAll(_walls(outer, y0, y1, ref: inner, closed: false, uv: uv).tris)
    ..addAll(_walls(inner, y0, y1, ref: outer, closed: false, uv: uv).tris)
    ..addAll(_strip(outer, inner, y1, true, closed: false).tris);
  // The arms' ends.
  for (final i in [0, outer.length - 1]) {
    final (ox, oz) = outer[i];
    final (ix, iz) = inner[i];
    g.quad(
      _v(ox, y0, oz),
      _v(ix, y0, iz),
      _v(ix, y1, iz),
      _v(ox, y1, oz),
      (0, 0),
      (0.05, 0),
      (0.05, 0.5),
      (0, 0.5),
      _xAxis,
    );
  }
  return [_Pc(g, _steel, 'lt_hood', alt: alt)];
}

// ----------------------------------------------------------- disposable

/// A disposable gas lighter (25 × 14 × 79 mm): the printed body, its
/// plain shoulder, the steel hood round the spark wheel and the gas
/// nozzle, the red button.
void _disposable(ShapeKit k) {
  const seg = 16;
  final ps = <_Pc>[];
  double v(double y) => (66 - y) / 66;
  final rings = [
    _ry(0, 11.9, v(0), rz: 6.1),
    _ry(1.0, 12.6, v(1), rz: 6.8),
    _ry(63.8, 12.6, v(63.8), rz: 6.8),
    _ry(65.2, 11.9, v(65.2), rz: 6.1),
  ];
  ps.add(
    _Pc(
      _skin(rings, seg, _yAxis),
      _pic,
      'lt_dispA',
      alt: 'lt_dispB',
      solid: true,
    ),
  );
  ps.add(
    _Pc(
      _flatUv(_end(rings.last, seg, _up), (0.5, 0.01)),
      _pic,
      'lt_dispA',
      alt: 'lt_dispB',
      solid: true,
    ),
  );
  const top = 65.2;
  ps.addAll(_clearBody(rings, seg, _dispClear, x: -6.6, valveTop: 62.8));
  ps.addAll(_hood(-6.6, 2.0, 4.3, top, 78.5));
  ps.addAll(_wheel(-1.2, 75.0, 4.4, 2.6, 3.88));
  // The nozzle.
  final nz = [_ry(top, 1.5, 0, x: -6.6), _ry(69.5, 1.5, 1, x: -6.6)];
  ps.add(_Pc(_skin(nz, 8, _yAxis), _steel, _chromeTex));
  ps.add(_Pc(_end(nz.last, 8, _up), _darkC, 'lt_dark'));
  // The button.
  final btn = agCcw(agRR(6.2, 0, 7.2, 5.6, 1.2, seg: 2));
  ps.add(_Pc(_walls(btn, top, 70.5), _red, _plasticTex));
  ps.add(
    _Pc(_cap(btn, 70.5, true, (x, z) => (x / 8, z / 8)), _red, 'lt_knurl'),
  );
  _add(k, ps, _at(0, 0, -0.35));
}

// ----------------------------------------------------------------- slim

/// A slim refillable flint lighter (24 × 13 × 83 mm): the printed body,
/// a step out to its tall chrome top, the spark wheel on top between its
/// two cheeks.
void _slim(ShapeKit k) {
  const seg = 16;
  final ps = <_Pc>[];
  double v(double y) => (57 - y) / 57;
  final body = [
    _ry(0, 11.4, v(0), rz: 5.8),
    _ry(1.2, 12.0, v(1.2), rz: 6.4),
    _ry(57, 12.0, v(57), rz: 6.4),
  ];
  ps.add(
    _Pc(
      _skin(body, seg, _yAxis),
      _pic,
      'lt_slimA',
      alt: 'lt_slimB',
      solid: true,
    ),
  );
  // (Clear: the body, the chrome top's floor over it, the tube and
  // valve.)
  ps.addAll(
    _clearBody(body, seg, _slimClear, x: 2.0, valveTop: 54.6, top: false),
  );
  ps.add(_Pc(_end(body.last, seg, _down), _chrome, _chromeTex, inside: true));
  final topRing = _ry(75.6, 11.4, 1, rz: 5.8);
  ps.add(
    _Pc(
      _skin(
        [
          _ry(57, 12.0, 0, rz: 6.4),
          _ry(57, 12.25, 0, rz: 6.65),
          _ry(74, 12.25, 0.9, rz: 6.65),
          topRing,
        ],
        seg,
        _yAxis,
      ),
      _chrome,
      _chromeTex,
    ),
  );
  ps.add(_Pc(_end(topRing, seg, _up), _chrome, _chromeTex));
  ps.addAll(_wheel(2.0, 79.4, 3.7, 2.3, 2.9));
  const cheek = [
    (-2.6, 75.6),
    (6.6, 75.6),
    (6.6, 79.0),
    (5.0, 81.6),
    (2.0, 82.4),
    (-1.0, 81.6),
    (-2.6, 79.0),
  ];
  for (final (z0, z1) in [(2.9, 3.5), (-3.5, -2.9)]) {
    for (final g in _plate(cheek, z0, z1, 75.6)) {
      ps.add(_Pc(g, _chrome, _chromeTex));
    }
  }
  _add(k, ps, _at(0, 0, 0.3));
}

// ------------------------------------------------------------- flip-top

/// A flip-top's outline (38 × 13 mm), its height shut (57) and where the
/// lid parts from the case (36).
final _flipO = agCcw(agRR(0, 0, 38, 13, 2.6, seg: 3));
const _flipH = 57.0, _flipSeam = 36.0;

/// The flip-top's walls' picture: round it, v over the whole height
/// shut (the seam in its place).
AgP _flipUv(Vector3 p, double s, double t) => (s / 32, (_flipH - p.y) / _flipH);

/// The hinge's knuckle at the back of the right end.
List<_Pc> _knuckle(int colour) {
  final a = _rz(-7.4, 1.1, 0, 19.3, _flipSeam);
  final b = _rz(-6.0, 1.1, 1, 19.3, _flipSeam);
  return [
    _Pc(_skin([a, b], 8, _zAxis), colour, _chromeTex),
    _Pc(_end(a, 8, -_zAxis), colour, _chromeTex),
    _Pc(_end(b, 8, _zAxis), colour, _chromeTex),
  ];
}

/// A flip-top shut: one case, the seam a line in its picture; the
/// front's picture its own ([front]: an engraving, fitted) or the walls'.
List<_Pc> _flipShut({String? front, String? frontAlt, String? alt}) {
  final ps = <_Pc>[];
  bool isFront(Vector3 n) => n.z > 0.99;
  ps.add(
    _Pc(
      _fine(
        _walls(
          _flipO,
          0,
          _flipH,
          uv: _flipUv,
          only: front == null ? null : (n) => !isFront(n),
        ),
        8,
      ),
      _case,
      'lt_flipSide',
      alt: alt,
    ),
  );
  if (front != null) {
    ps.add(
      _Pc(
        _fine(
          _walls(
            _flipO,
            0,
            _flipH,
            only: isFront,
            uv: (p, s, t) => ((p.x + 16.4) / 32.8, (_flipH - p.y) / _flipH),
          ),
          8,
        ),
        _case,
        front,
        alt: frontAlt,
      ),
    );
  }
  ps.add(
    _Pc(
      _fine(_cap(_flipO, _flipH, true, (x, z) => (x / 32, z / 32)), 8),
      _case,
      'lt_flipSide',
      alt: alt,
    ),
  );
  ps.addAll(_knuckle(_case));
  return ps;
}

void _flip(ShapeKit k) =>
    _add(k, _flipShut(alt: 'lt_flipSideB'), _at(0, 0, -0.3));

void _flipEngraved(ShapeKit k) =>
    _add(k, _flipShut(front: 'lt_engA', frontAlt: 'lt_engB'), _at(0, 0, 0.25));

/// A lid's shell over outline [o], [h] tall in its own space (open at
/// y = 0), walls [t] thick: outside, top, insides, its rim.
List<_Pc> _lid(
  List<AgP> o,
  double h,
  double t,
  int colour,
  String tex, {
  String? alt,
  double y0 = 0,
  double vTop = 0,
  double vH = 1,
}) {
  final inner = agInset(o, t);
  return [
    _Pc(
      _fine(
        _walls(
          o,
          0,
          h,
          ref: inner,
          uv: (p, s, _) => (s / 32, (vTop - (p.y + y0)) / vH),
        ),
        8,
      ),
      colour,
      tex,
      alt: alt,
    ),
    _Pc(
      _fine(_cap(o, h, true, (x, z) => (x / 32, z / 32)), 8),
      colour,
      tex,
      alt: alt,
    ),
    _Pc(_fine(_walls(inner, 0, h - t, ref: o), 8), _inside, _chromeTex),
    _Pc(
      _fine(_cap(inner, h - t, false, (x, z) => (x / 16, z / 16)), 8),
      _inside,
      _chromeTex,
    ),
    _Pc(_strip(o, inner, 0, false), _inside, _chromeTex),
  ];
}

/// A closed lid over outline [o], [h] tall in its own space: outside
/// and top, its open face one flat face with a picture of its inside
/// ([inside], fitted; nothing in it to sort).
List<_Pc> _lidBox(
  List<AgP> o,
  double h,
  int colour,
  String tex,
  String inside, {
  String? alt,
  double y0 = 0,
  double vTop = 0,
  double vH = 1,
}) {
  var x0 = double.infinity, x1 = -double.infinity;
  var z0 = double.infinity, z1 = -double.infinity;
  for (final (x, z) in o) {
    x0 = math.min(x0, x);
    x1 = math.max(x1, x);
    z0 = math.min(z0, z);
    z1 = math.max(z1, z);
  }
  return [
    _Pc(
      _fine(
        _walls(o, 0, h, uv: (p, s, _) => (s / 32, (vTop - (p.y + y0)) / vH)),
        4,
      ),
      colour,
      tex,
      alt: alt,
    ),
    _Pc(
      _fine(_cap(o, h, true, (x, z) => (x / 32, z / 32)), 4),
      colour,
      tex,
      alt: alt,
    ),
    _Pc(
      _fine(
        _cap(
          o,
          0,
          false,
          (x, z) => ((x - x0) / (x1 - x0), (z - z0) / (z1 - z0)),
        ),
        4,
      ),
      colour,
      inside,
    ),
  ];
}

/// The open flip-top's chimney's middle (x).
const _cx = -6.5;

/// A flip-top open and lit: the case, the insert standing out of it,
/// its chimney (holes on every side) with the flame rising out of it,
/// the wheel between its cheeks, the cam, the lid swung over to the
/// right on its hinge.
void _flipLit(ShapeKit k) {
  final ps = <_Pc>[];
  const seam = _flipSeam, ins = 38.5;
  final o2 = agInset(_flipO, 0.9);
  ps.add(
    _Pc(
      _fine(_walls(_flipO, 0, seam, uv: _flipUv), 8),
      _case,
      'lt_flipSide',
      alt: 'lt_flipSideB',
    ),
  );
  ps.add(_Pc(_strip(_flipO, o2, seam, true), _case, _chromeTex));
  ps.add(_Pc(_walls(o2, seam, ins), _insert, _chromeTex));
  // The chimney: a box with holes on every side, its open top seen as
  // the dark inside (one face: nothing inside it to sort), the wick's
  // end poking up through it. The insert's top runs round its foot.
  const cTop = 55.0;
  final cOut = agCcw(agRR(_cx, 0, 19, 10, 0.4, seg: 1));
  final cIn = agInset(cOut, 0.45);
  // (The insert's top stops 0.7 mm short of the chimney, which goes on
  // down into the insert: the two never touch.)
  final cFoot = agCcw(agRR(_cx, 0, 20.4, 11.4, 1.1, seg: 1));
  final rays = _angles([o2, cFoot], _cx, 0, 4);
  ps.add(
    _Pc(
      _loft(
        _rays(o2, _cx, 0, rays),
        ins,
        _rays(cFoot, _cx, 0, rays),
        ins,
        outOf: (_) => _up,
        uv: (p, s, t) => (p.x / 16, p.z / 16),
      ),
      _insert,
      _chromeTex,
    ),
  );
  ps.add(
    _Pc(
      _walls(
        cOut,
        seam,
        cTop,
        uv: (p, s, t) => (t, (cTop - p.y) / (cTop - ins)),
      ),
      _insert,
      'lt_chimney',
    ),
  );
  ps.add(_Pc(_strip(cOut, cIn, cTop, true), _insert, _chromeTex));
  ps.add(
    _Pc(_cap(cIn, cTop, true, (x, z) => (x / 8, z / 8)), _darkC, 'lt_dark'),
  );
  // The wick's end and its flame.
  final wick = [_ry(cTop, 1.3, 0, x: _cx), _ry(56.4, 1.3, 1, x: _cx)];
  ps.add(_Pc(_skin(wick, 8, _yAxis), _wickC, 'lt_wick'));
  ps.add(_Pc(_end(wick.last, 8, _up), _wickC, 'lt_wick'));
  ps.addAll(_flame(_v(_cx, 56.6, 0), 22, 3.2));
  // The wheel between its cheeks, the cam behind.
  ps.addAll(_wheel(11.0, 51.0, 4.0, 2.8, 3.4));
  const cheek = [
    (7.0, ins),
    (15.0, ins),
    (15.0, 50.0),
    (13.5, 53.5),
    (11.0, 54.6),
    (8.5, 53.5),
    (7.0, 50.0),
  ];
  for (final (z0, z1) in [(3.4, 3.9), (-3.9, -3.4)]) {
    for (final g in _plate(cheek, z0, z1, ins)) {
      ps.add(_Pc(g, _insert, _chromeTex));
    }
  }
  const cam = [
    (13.5, ins),
    (16.0, ins),
    (16.0, 42.0),
    (14.8, 44.5),
    (13.5, 44.5),
  ];
  for (final g in _plate(cam, -5.4, -4.6, ins)) {
    ps.add(_Pc(g, _insert, _chromeTex));
  }
  ps.addAll(_knuckle(_case));
  // The lid: shut, it sits on the seam; open, it turns 105 degrees about
  // the hinge's axis (front to back, just off the right end).
  final lid = _lidBox(
    _flipO,
    _flipH - seam,
    _case,
    'lt_flipSide',
    'lt_lidIn',
    alt: 'lt_flipSideB',
    y0: seam,
    vTop: _flipH,
    vH: _flipH,
  );

  final open =
      Matrix4.translation(_v(19.3, seam, 0)) *
      Matrix4.rotationZ(-105 * math.pi / 180) *
      Matrix4.translation(_v(-19.3, 0, 0));
  ps.addAll(_moved(lid, open));
  _add(k, ps, _at(-6, 0, -0.3));
}

// ------------------------------------------------------------- gift tin

/// An oval gift tin (82 × 44 × 22 mm): the base, the lid's deeper rim
/// over it, a rounded edge to its top, the pressed picture on it.
void _tin(ShapeKit k) {
  final ps = <_Pc>[];
  final o = agCcw(_stadium(82, 44, 6));
  final base = agInset(o, 0.8), top = agInset(o, 1.4);
  const ledge = 14.5, rim = 21.0, lidTop = 22.2;
  ps.add(_Pc(_fine(_walls(base, 0, ledge), 8), _tinC, _chromeTex));
  ps.add(_Pc(_strip(o, base, ledge, false), _tinC, _chromeTex));
  ps.add(_Pc(_fine(_walls(o, ledge, rim), 8), _tinC, _chromeTex));
  ps.add(
    _Pc(_loft(o, rim, top, lidTop, outOf: (n) => n + _up), _tinC, _chromeTex),
  );
  ps.add(
    _Pc(
      _fine(
        _cap(top, lidTop, true, (x, z) => ((x + 41) / 82, (z + 22) / 44)),
        8,
      ),
      _tinC,
      'lt_tinA',
      alt: 'lt_tinB',
    ),
  );
  _add(k, ps, _at(0, 0, 0.35));
}

/// A stadium [w] long (x) and [d] across, [seg] steps a round end.
List<AgP> _stadium(double w, double d, int seg) {
  final r = d / 2, x = w / 2 - r;
  return [
    for (var k = 0; k <= seg; k++)
      (
        x + r * math.cos(-math.pi / 2 + math.pi * k / seg),
        r * math.sin(-math.pi / 2 + math.pi * k / seg),
      ),
    for (var k = 0; k <= seg; k++)
      (
        -x + r * math.cos(math.pi / 2 + math.pi * k / seg),
        r * math.sin(math.pi / 2 + math.pi * k / seg),
      ),
  ];
}

// ------------------------------------------------------------------ arc

/// A slim electric arc lighter (24 × 11 × 70 mm), lid open: the engraved
/// front, the battery's lit dots down the right side, the dark insert
/// with its two electrodes and the purple arc between them, the lid
/// swung over on its hinge.
void _arc(ShapeKit k) {
  final ps = <_Pc>[];
  final o = agCcw(agRR(0, 0, 24, 11, 2.0, seg: 3));
  final oi = agInset(o, 0.8);
  const h = 70.0, ins = 72.5;
  bool front(Vector3 n) => n.z > 0.99;
  bool right(Vector3 n) => n.x > 0.99;
  ps.add(
    _Pc(
      _fine(
        _walls(
          o,
          0,
          h,
          only: (n) => !front(n) && !right(n),
          uv: (p, s, _) => (s / 16, (h - p.y) / 16),
        ),
        8,
      ),
      _arcC,
      _chromeTex,
    ),
  );
  ps.add(
    _Pc(
      _fine(
        _walls(
          o,
          0,
          h,
          only: front,
          uv: (p, s, _) => ((p.x + 10) / 20, (h - p.y) / h),
        ),
        8,
      ),
      _arcC,
      'lt_arcA',
      alt: 'lt_arcB',
    ),
  );
  ps.add(
    _Pc(
      _fine(
        _walls(
          o,
          0,
          h,
          only: right,
          uv: (p, s, _) => ((3.5 - p.z) / 7, (h - p.y) / h),
        ),
        8,
      ),
      _pic,
      'lt_arcSide',
    ),
  );
  ps.add(_Pc(_strip(o, oi, h, true), _arcC, _chromeTex));
  ps.add(_Pc(_walls(oi, h, ins), _arcIn, 'lt_dark'));
  ps.add(
    _Pc(
      _fine(
        _cap(oi, ins, true, (x, z) => ((x + 11.2) / 22.4, (z + 4.7) / 9.4)),
        3,
      ),
      _arcIn,
      'lt_arcTop',
    ),
  );
  // The electrodes and the arc between their tips.
  for (final s in [-1.0, 1.0]) {
    final post = agCcw(agRR(s * 3.2, 0, 1.2, 1.2, 0.2, seg: 1));
    ps.add(_Pc(_walls(post, ins, 77.0), _steel, _chromeTex));
    ps.add(
      _Pc(_cap(post, 77.0, true, (x, z) => (0.5, 0.5)), _steel, _chromeTex),
    );
  }
  ps.add(
    _Pc(
      _arcTube([
        _v(-2.6, 76.2, 0),
        _v(-1.5, 76.9, 0.3),
        _v(-0.3, 75.7, -0.25),
        _v(0.9, 76.8, 0.2),
        _v(1.8, 76.0, -0.1),
        _v(2.6, 76.3, 0),
      ], 0.5),
      _pic,
      'lt_arc',
    ),
  );
  ps.addAll(_arcKnuckle());
  // The lid: 15 mm, open 110 degrees about the hinge off the right end.
  final lid = _lid(o, 15, 0.5, _arcC, _chromeTex);
  final open =
      Matrix4.translation(_v(12.3, h, 0)) *
      Matrix4.rotationZ(-110 * math.pi / 180) *
      Matrix4.translation(_v(-12.3, 0, 0));
  ps.addAll(_moved(lid, open));
  _add(k, ps, _at(-5, 0, 0.3));
}

List<_Pc> _arcKnuckle() {
  final a = _rz(-6.6, 1.0, 0, 12.3, 70), b = _rz(-5.4, 1.0, 1, 12.3, 70);
  return [
    _Pc(_skin([a, b], 8, _zAxis), _arcC, _chromeTex),
    _Pc(_end(a, 8, -_zAxis), _arcC, _chromeTex),
    _Pc(_end(b, 8, _zAxis), _arcC, _chromeTex),
  ];
}

/// The arc: a thin square tube along [path], [r] across, its ends open
/// (they meet the electrodes).
AgGeo _arcTube(List<Vector3> path, double r) {
  final g = AgGeo();
  const sides = 4;
  final rings = <List<Vector3>>[];
  for (var i = 0; i < path.length; i++) {
    final t =
        (i == 0
              ? path[1] - path[0]
              : i == path.length - 1
              ? path[i] - path[i - 1]
              : path[i + 1] - path[i - 1])
          ..normalize();
    final side = t.cross(_zAxis)..normalize();
    final u = side.cross(t)..normalize();
    rings.add([
      for (var k = 0; k < sides; k++)
        () {
          final a = 2 * math.pi * (k + 0.5) / sides;
          return path[i] + side * (r * math.cos(a)) + u * (r * math.sin(a));
        }(),
    ]);
  }
  for (var i = 0; i + 1 < path.length; i++) {
    for (var k = 0; k < sides; k++) {
      final a = rings[i][k], b = rings[i][(k + 1) % sides];
      final c = rings[i + 1][(k + 1) % sides], d = rings[i + 1][k];
      final mid = (path[i] + path[i + 1]) * 0.5;
      g.quad(
        a,
        b,
        c,
        d,
        (k / sides, 0),
        ((k + 1) / sides, 0),
        ((k + 1) / sides, 1),
        (k / sides, 1),
        (a + b + c + d) * 0.25 - mid,
      );
    }
  }
  return g;
}

// --------------------------------------------------------------- trench

/// A trench lighter (24 × 12 mm, 63 tall, 56 across its windows): the
/// brass body, its stamped front and grille, a glass fuel window up each
/// side between knurled caps, the flame out of the hole on top.
void _trench(ShapeKit k) {
  final ps = <_Pc>[];
  final o = agCcw(agRR(0, 0, 24, 12, 1.5, seg: 2));
  const h = 63.0;
  bool front(Vector3 n) => n.z > 0.99;
  ps.add(
    _Pc(
      _fine(
        _walls(
          o,
          0,
          h,
          only: (n) => !front(n),
          uv: (p, s, _) => (s / 16, (h - p.y) / 16),
        ),
        8,
      ),
      _brass,
      _brassTex,
    ),
  );
  ps.add(
    _Pc(
      _fine(
        _walls(
          o,
          0,
          h,
          only: front,
          uv: (p, s, _) => ((p.x + 10.5) / 21, (h - p.y) / h),
        ),
        8,
      ),
      _brass,
      'lt_trenchA',
      alt: 'lt_trenchB',
    ),
  );
  ps.add(
    _Pc(
      _fine(_cap(o, h, true, (x, z) => ((x + 12) / 24, (z + 6) / 12)), 4),
      _brass,
      'lt_trenchTop',
    ),
  );
  ps.addAll(_flame(_v(0, h + 0.3, 0), 20, 2.6));
  // The windows and their caps.
  const seg = 12;
  for (final s in [-1.0, 1.0]) {
    final x = s * 16.2;
    final win = [_ry(4, 3.0, 0, x: x), _ry(48, 3.0, 1, x: x)];
    ps.add(_Pc(_skin(win, seg, _yAxis), _amber, 'lt_window'));
    for (final (y0, y1, bottom) in [(0.0, 4.0, false), (48.0, 52.0, true)]) {
      final a = _ry(y0, 3.5, 0, x: x), b = _ry(y1, 3.5, 1, x: x);
      ps.add(_Pc(_skin([a, b], seg, _yAxis), _brass, 'lt_knurl'));
      ps.add(_Pc(_end(b, seg, _up), _brass, _brassTex));
      if (bottom) ps.add(_Pc(_end(a, seg, _down), _brass, _brassTex));
    }
  }
  _add(k, ps, _at(0, 0, -0.3));
}

// ------------------------------------------------------------------ pen

/// A pen lighter (9 mm across, 66 tall to its wick) standing lit, its
/// cap lying beside it, open end out.
void _pen(ShapeKit k) {
  final ps = <_Pc>[];
  const seg = 12;
  double v(double y) => (62 - y) / 62;
  ps.add(
    _Pc(
      _skin(
        [_ry(0, 4.0, v(0)), _ry(1.0, 4.6, v(1)), _ry(62, 4.6, v(62))],
        seg,
        _yAxis,
      ),
      _brass,
      'lt_pen',
    ),
  );
  final collar = [
    _ry(62, 4.6, 0),
    _ry(62, 3.4, 0.1),
    _ry(64.5, 3.4, 0.4),
    _ry(64.5, 2.2, 0.5),
    _ry(66, 2.2, 0.7),
  ];
  ps.add(_Pc(_skin(collar, seg, _yAxis), _brass, _brassTex));
  ps.add(_Pc(_end(collar.last, seg, _up), _brass, _brassTex));
  final wick = [_ry(66, 1.0, 0), _ry(68.4, 1.0, 1)];
  ps.add(_Pc(_skin(wick, 8, _yAxis), _wickC, 'lt_wick'));
  ps.add(_Pc(_end(wick.last, 8, _up), _wickC, 'lt_wick'));
  ps.addAll(_flame(_v(0, 68.6, 0), 20, 2.6));
  // The cap, lying along x on an edge.
  const r = 5.2, ri = 4.7, cz = 13.0;
  double cv(double x) => (x + 12) / 34;
  _Ring at(double x, double rr) => _rx(x, rr, cv(x), r, cz);
  final outside = [
    at(-12, 0),
    at(-11.6, 3.2),
    at(-10.8, 4.6),
    at(-9.8, r),
    at(22, r),
    at(22, ri),
  ];
  ps.add(_Pc(_skin(outside, seg, _xAxis), _brass, 'lt_penCap'));
  final inside = [at(-9.0, ri), at(22, ri)];
  ps.add(_Pc(_flipped(_skin(inside, seg, _xAxis)), _darkC, 'lt_dark'));
  ps.add(_Pc(_end(inside.first, seg, _xAxis), _darkC, 'lt_dark'));
  _add(k, ps, _at(-4, -5, 0.35));
}

// ---------------------------------------------------------------- jumbo

/// A jumbo clear gas lighter (30 × 17 × 99 mm): the see-through body
/// with its fuel tube and valve inside, the steel hood, wheel, nozzle
/// and button on top.
void _jumbo(ShapeKit k) {
  const seg = 16, top = 84.4;
  final ps = <_Pc>[];
  final rings = [
    _ry(0, 14.4, 0, rz: 7.8),
    _ry(1.2, 15.0, 0, rz: 8.4),
    _ry(83, 15.0, 1, rz: 8.4),
    _ry(top, 14.4, 1, rz: 7.8),
  ];
  ps.add(
    _Pc(_skin(rings, seg, _yAxis), _clearBlue, _plasticTex, group: 'clear'),
  );
  ps.add(
    _Pc(_end(rings.last, seg, _up), _clearBlue, _plasticTex, group: 'clear'),
  );
  // Inside: the fuel tube up to the valve.
  final tube = [_ry(1.6, 1.3, 0, x: -8), _ry(77, 1.3, 1, x: -8)];
  ps.add(_Pc(_skin(tube, 8, _yAxis), _tubeWhite, _plasticTex));
  ps.add(_Pc(_end(tube.first, 8, _down), _tubeWhite, _plasticTex));
  final valve = [_ry(77, 3.0, 0, x: -8), _ry(83, 3.0, 1, x: -8)];
  ps.add(_Pc(_skin(valve, 10, _yAxis), _black, _plasticTex));
  ps.add(_Pc(_end(valve.first, 10, _down), _black, _plasticTex));
  ps.add(_Pc(_end(valve.last, 10, _up), _black, _plasticTex));
  // On top.
  ps.addAll(_hood(-8.0, 2.4, 5.6, top, 99.0, alt: 'lt_hoodB'));
  ps.addAll(_wheel(-1.2, 95.5, 5.2, 3.4, 5.18));
  final nz = [_ry(top, 1.8, 0, x: -8), _ry(89, 1.8, 1, x: -8)];
  ps.add(_Pc(_skin(nz, 8, _yAxis), _steel, _chromeTex));
  ps.add(_Pc(_end(nz.last, 8, _up), _darkC, 'lt_dark'));
  final btn = agCcw(agRR(7.5, 0, 9.0, 6.8, 1.4, seg: 2));
  ps.add(_Pc(_walls(btn, top, 90.5), _jumboBtn, _plasticTex));
  ps.add(
    _Pc(_cap(btn, 90.5, true, (x, z) => (x / 8, z / 8)), _jumboBtn, 'lt_knurl'),
  );
  _add(k, ps, _at(0, 0, 0.3));
}

// ---------------------------------------------------------------- torch

/// A refillable torch lighter (19 mm across, 92 tall) standing beside
/// its printed box (44 × 26 × 120 mm): the chrome tank, the ribbed body
/// with its slider, the black nozzle with its air holes and mouth.
void _torch(ShapeKit k) {
  const seg = 14, tx = -20.0, tz = 12.0;
  final ps = <_Pc>[];
  _Ring r(double y, double rr, double v) => _ry(y, rr, v, x: tx, z: tz);
  ps.add(
    _Pc(
      _skin([r(0, 8.6, 0), r(1.2, 9.4, 0.1), r(33, 9.4, 1)], seg, _yAxis),
      _tankC,
      _chromeTex,
    ),
  );
  ps.add(
    _Pc(
      _skin([r(33, 9.4, 1), r(70, 9.4, 0)], seg, _yAxis),
      _torchRed,
      'lt_torch',
    ),
  );
  ps.add(
    _Pc(
      _skin([r(70, 9.4, 0), r(72.5, 6.0, 0.3), r(72.5, 4.2, 0.4)], seg, _yAxis),
      _black,
      _plasticTex,
    ),
  );
  ps.add(
    _Pc(
      _skin([r(72.5, 4.2, 1), r(92, 4.2, 0), r(92, 2.4, 0)], seg, _yAxis),
      _black,
      'lt_nozzle',
    ),
  );
  final mouth = [r(90.5, 2.4, 0), r(92, 2.4, 1)];
  ps.add(_Pc(_flipped(_skin(mouth, seg, _yAxis)), _darkC, 'lt_dark'));
  ps.add(_Pc(_end(mouth.first, seg, _up), _darkC, 'lt_dark'));
  // The box, standing to the right.
  const bx = 19.0, hw = boxW / 2, hd = boxD / 2, h = boxH * 1.0;
  final o = [(bx - hw, -hd), (bx + hw, -hd), (bx + hw, hd), (bx - hw, hd)];
  (double, double, double, double) box(String f) {
    final (x, y, w, hh) = boxFaces[f]!;
    return (x / boxNetW, y / boxNetH, (x + w) / boxNetW, (y + hh) / boxNetH);
  }

  for (final (f, test, uOf)
      in <(String, bool Function(Vector3), double Function(Vector3))>[
        ('front', (n) => n.z > 0.99, (p) => (p.x - bx + hw) / boxW),
        ('back', (n) => n.z < -0.99, (p) => (bx + hw - p.x) / boxW),
        ('right', (n) => n.x > 0.99, (p) => (hd - p.z) / boxD),
        ('left', (n) => n.x < -0.99, (p) => (p.z + hd) / boxD),
      ]) {
    final (u0, v0, u1, v1) = box(f);
    ps.add(
      _Pc(
        _fine(
          _walls(
            o,
            0,
            h,
            only: test,
            uv: (p, s, _) =>
                (u0 + (u1 - u0) * uOf(p), v0 + (v1 - v0) * (h - p.y) / h),
          ),
          12,
        ),
        _pic,
        'lt_boxA',
        alt: 'lt_boxB',
      ),
    );
  }
  final (u0, v0, u1, v1) = box('top');
  ps.add(
    _Pc(
      _fine(
        _cap(
          o,
          h,
          true,
          (x, z) => (
            u0 + (u1 - u0) * (x - bx + hw) / boxW,
            v0 + (v1 - v0) * (z + hd) / boxD,
          ),
        ),
        12,
      ),
      _pic,
      'lt_boxA',
      alt: 'lt_boxB',
    ),
  );
  _add(k, ps, _at(0, 0, -0.3));
}

// ------------------------------------------------------------ catalogue

RoomObjectType _type(
  String id,
  String label,
  void Function(ShapeKit k) f,
  String? swap,
) => RoomObjectType(
  id,
  label,
  'Small things',
  1,
  1,
  agTop(f),
  f,
  small: true,
  tags: RoomTags(swap: swap),
);

/// The lighters: gas lighters, flip-tops (and the tin), then the rest.
final lighterObjects = <RoomObjectType>[
  _type('ltDisposable', 'Disposable lighter', _disposable, 'flames print'),
  _type('ltSlim', 'Slim flint lighter', _slim, 'flowers print'),
  _type('ltJumbo', 'Jumbo clear lighter', _jumbo, 'dotted hood'),
  _type('ltFlip', 'Flip-top lighter', _flip, 'polished case'),
  _type('ltFlipLit', 'Lit flip-top lighter', _flipLit, 'polished case'),
  _type('ltFlipEngraved', 'Engraved flip-top lighter', _flipEngraved, 'waves'),
  _type('ltTin', 'Lighter gift tin', _tin, 'waves'),
  _type('ltArc', 'Arc lighter', _arc, 'fan engraving'),
  _type('ltTrench', 'Trench lighter', _trench, 'round grille'),
  _type('ltPen', 'Pen lighter', _pen, null),
  _type('ltTorch', 'Torch lighter and box', _torch, 'ZENITH box'),
];

const _flipIds = {'ltFlip', 'ltFlipLit'};

/// The lighters' colour slots: prints (`body`, their pictures) and a
/// button (`trim`); metals (`metal`); see-through plastic and fuel glass
/// (`accent`: on the disposable and the slim, the clear body only their
/// clear colourway shows).
final lighterSlots = <String, List<ColourSlot>>{
  for (final t in lighterObjects)
    t.id: switch (t.id) {
      'ltDisposable' => const [
        ColourSlot('body', [_pic], textures: {'lt_dispA', 'lt_dispB'}),
        ColourSlot('trim', [_red]),
        ColourSlot('accent', [_dispClear]),
      ],
      'ltSlim' => const [
        ColourSlot('body', [_pic], textures: {'lt_slimA', 'lt_slimB'}),
        ColourSlot('metal', [_chrome]),
        ColourSlot('accent', [_slimClear]),
      ],
      'ltJumbo' => const [
        ColourSlot('accent', [_clearBlue]),
        ColourSlot('trim', [_jumboBtn]),
      ],
      final id when _flipIds.contains(id) || id == 'ltFlipEngraved' => const [
        ColourSlot('metal', [_case]),
      ],
      'ltTin' => const [
        ColourSlot('metal', [_tinC]),
      ],
      'ltArc' => const [
        ColourSlot('metal', [_arcC]),
      ],
      'ltTrench' => const [
        ColourSlot('metal', [_brass]),
        ColourSlot('accent', [_amber]),
      ],
      'ltPen' => const [
        ColourSlot('metal', [_brass]),
      ],
      _ => const [
        ColourSlot('body', [_torchRed], textures: {'lt_boxA', 'lt_boxB'}),
        ColourSlot('metal', [_tankC]),
      ],
    },
};

const _dispWays = [
  RoomColourway(
    'limeViolet',
    'Lime, violet button',
    colours: {'body': 0xFF7AD82A, 'trim': 0xFF6A2AC8, 'accent': _dispClear},
  ),
  RoomColourway(
    'tangerineTeal',
    'Tangerine, teal button',
    colours: {'body': 0xFFF07820, 'trim': 0xFF14A098, 'accent': _dispClear},
  ),
  RoomColourway(
    'clearPink',
    'Clear pink, yellow button',
    colours: {'body': 0xFFF47AB8, 'trim': 0xFFF4D040, 'accent': 0xFFF8A0D0},
    clear: {'accent'},
  ),
  RoomColourway(
    'graphite',
    'Graphite, grey button',
    colours: {'body': 0xFF4A4E58, 'trim': 0xFF9AA0A8, 'accent': _dispClear},
    muted: true,
  ),
];

const _slimWays = [
  RoomColourway(
    'peachGold',
    'Peach, gold top',
    colours: {'body': 0xFFF8B898, 'metal': 0xFFE0B848, 'accent': _slimClear},
  ),
  RoomColourway(
    'skyRose',
    'Sky, rose gold top',
    colours: {'body': 0xFF9AD0F4, 'metal': 0xFFE8A08C, 'accent': _slimClear},
  ),
  RoomColourway(
    'clearLemon',
    'Clear lemon, black top',
    colours: {'body': 0xFFF4E070, 'metal': 0xFF2E2E34, 'accent': 0xFFF0E050},
    clear: {'accent'},
  ),
  RoomColourway(
    'sand',
    'Sand, pewter top',
    colours: {'body': 0xFFE0D0B0, 'metal': 0xFF8A8478, 'accent': _slimClear},
    muted: true,
  ),
];

const _jumboWays = [
  RoomColourway(
    'lime',
    'Clear lime, red button',
    colours: {'accent': 0xFF8AE04A, 'trim': 0xFFE03040},
  ),
  RoomColourway(
    'pink',
    'Clear pink, white button',
    colours: {'accent': 0xFFF47AB8, 'trim': 0xFFF4F0E8},
  ),
  RoomColourway(
    'violet',
    'Clear violet, yellow button',
    colours: {'accent': 0xFF9A5AF0, 'trim': 0xFFF4D040},
  ),
  RoomColourway(
    'smoke',
    'Smoke, black button',
    colours: {'accent': 0xFF8A8A90, 'trim': 0xFF1E1E24},
    muted: true,
  ),
];

const _flipWays = [
  RoomColourway('gold', 'Gold', colours: {'metal': 0xFFE0B848}),
  RoomColourway('candyRed', 'Candy red', colours: {'metal': 0xFFD02838}),
  RoomColourway('lagoon', 'Lagoon enamel', colours: {'metal': 0xFF14A0A0}),
  RoomColourway(
    'matteBlack',
    'Matte black',
    colours: {'metal': 0xFF34343A},
    muted: true,
  ),
];

const _engravedWays = [
  RoomColourway(
    'antiqueBrass',
    'Antique brass',
    colours: {'metal': 0xFFB99368},
  ),
  RoomColourway('copper', 'Copper', colours: {'metal': 0xFFD07848}),
  RoomColourway('emerald', 'Emerald', colours: {'metal': 0xFF1E9A5A}),
  RoomColourway(
    'blackIce',
    'Black ice',
    colours: {'metal': 0xFF3A3E48},
    muted: true,
  ),
];

const _tinWays = [
  RoomColourway('gold', 'Gold', colours: {'metal': 0xFFE0B848}),
  RoomColourway('red', 'Red', colours: {'metal': 0xFFC8283A}),
  RoomColourway('royal', 'Royal blue', colours: {'metal': 0xFF3A4AC8}),
  RoomColourway(
    'pewter',
    'Pewter',
    colours: {'metal': 0xFF8A8C90},
    muted: true,
  ),
];

const _arcWays = [
  RoomColourway('violet', 'Violet', colours: {'metal': 0xFF8A4AE0}),
  RoomColourway('roseGold', 'Rose gold', colours: {'metal': 0xFFE8A08C}),
  RoomColourway('acid', 'Acid green', colours: {'metal': 0xFF8AD82A}),
  RoomColourway(
    'gunmetal',
    'Gunmetal',
    colours: {'metal': 0xFF5F5A59},
    muted: true,
  ),
];

const _trenchWays = [
  RoomColourway(
    'copperGreen',
    'Copper, green glass',
    colours: {'metal': 0xFFD07848, 'accent': 0xFF3AC070},
  ),
  RoomColourway(
    'nickelBlue',
    'Nickel, blue glass',
    colours: {'metal': 0xFFC4C8D0, 'accent': 0xFF3A8AE8},
  ),
  RoomColourway(
    'blackRed',
    'Black, red glass',
    colours: {'metal': 0xFF3A3A40, 'accent': 0xFFE03040},
  ),
  RoomColourway(
    'olive',
    'Olive drab, amber glass',
    colours: {'metal': 0xFF7A7A4A, 'accent': 0xFFE0A030},
    muted: true,
  ),
];

const _penWays = [
  RoomColourway('chrome', 'Chrome', colours: {'metal': 0xFFC8CED8}),
  RoomColourway('copper', 'Copper', colours: {'metal': 0xFFD07848}),
  RoomColourway('magenta', 'Magenta', colours: {'metal': 0xFFD02A88}),
  RoomColourway(
    'bronze',
    'Dark bronze',
    colours: {'metal': 0xFF8A6A40},
    muted: true,
  ),
];

const _torchWays = [
  RoomColourway(
    'cobalt',
    'Cobalt, chrome tank',
    colours: {'body': 0xFF2A5AD8, 'metal': 0xFFC6CCD6},
  ),
  RoomColourway(
    'limeBlack',
    'Lime, black tank',
    colours: {'body': 0xFF7AD82A, 'metal': 0xFF2E2E34},
  ),
  RoomColourway(
    'sunGold',
    'Sunflower, gold tank',
    colours: {'body': 0xFFF0B030, 'metal': 0xFFE0B848},
  ),
  RoomColourway(
    'stealth',
    'Stealth grey, gunmetal tank',
    colours: {'body': 0xFF4A4A52, 'metal': 0xFF5F5A59},
    muted: true,
  ),
];

/// The lighters' colourways (after their own look).
final lighterColourways = <String, List<RoomColourway>>{
  for (final t in lighterObjects)
    t.id: switch (t.id) {
      'ltDisposable' => _dispWays,
      'ltSlim' => _slimWays,
      'ltJumbo' => _jumboWays,
      final id when _flipIds.contains(id) => _flipWays,
      'ltFlipEngraved' => _engravedWays,
      'ltTin' => _tinWays,
      'ltArc' => _arcWays,
      'ltTrench' => _trenchWays,
      'ltPen' => _penWays,
      _ => _torchWays,
    },
};
