/// Home objects as plain models ([homeObjects]) with their colour slots
/// and colourways ([homeSlots], [homeColourways]: colourways.dart reads
/// them): three coffee tables (glass top on chrome, low wood with a
/// slatted shelf, chunky laminate on a block and a drum), a wall clock,
/// a round and a tall arched wall mirror, curtains on a pole (closed and
/// tied back), a pedestal fan and a box fan, a panel radiator with its
/// pipes and valves, a nightstand, a dresser, a built-in bath, a
/// microwave and a toaster.
///
/// Our own shapes in a late-'80s to early-2000s home, no make or logo.
/// Wood, laminate, cloth, enamel, plastic and metal are the owner's
/// photo tiles (home_art.dart) tinted by the slot's colour, so a
/// colourway keeps the grain. The wall clock and the pedestal fan are
/// plastic, and their clear colourways show what is inside (the clock's
/// movement and hands, the fan's motor windings and base weight); the
/// furniture stays solid.
///
/// True sizes (a coffee table 42 cm tall, a bath 1.7 m, a microwave 46
/// cm wide). Blocks are boxes where they can be (the room's merge carves
/// what lies inside another box), rounded things lathes and tubes; long
/// faces are cut into slabs, and layers stand at least 2 mm apart (no
/// depth buffer: docs/MODEL_RULES.md). Front is +z; wall things have the
/// wall's face at z = 0.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agLathe, agTop, agTube;
import 'catalogue.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId;

part 'home_models.dart';
part 'home_toaster.dart';

typedef _P = AgP;

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

/// A colour picture's tint (it keeps its own colours).
const _pic = 0xFFFFFFFF;

/// Photo tile [id]'s texture and its repeat (40 texels a metre).
String _ph(String id) => photoTexId(id);
TexMap _phMap(String id) {
  final s = const {'paper': 0.8, 'leather': 0.8, 'board': 0.8}[id] ?? 0.4;
  return TexMap(s, s);
}

/// Our own pictures' repeats (40 texels a metre).
const _woodMap = TexMap(1.6, 1.6), _map32 = TexMap(0.8, 0.8);

// ------------------------------------------------------------- blocks

/// A box ([k.box]) with its picture: [grainUp] lays the picture's rows
/// up the box (a leg's grain) by turning it a quarter about z. With
/// [cut] a big panel is built of pieces no more than 0.26 m across and
/// up (their touching faces carved away by the room's merge, their
/// pictures lined up), so no long face sorts against a small one.
void _bx(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z, {
  String? tex,
  TexMap? map,
  String? alt,
  bool grainUp = false,
  bool cut = false,
  String group = 'body',
  bool inside = false,
  bool solid = false,
}) {
  final nx = cut ? math.max(1, (w / 0.26).ceil()) : 1;
  final ny = cut ? math.max(1, (h / 0.26).ceil()) : 1;
  final base = tex == null ? null : map ?? const TexMap(0.5, 0.5);
  for (var i = 0; i < nx; i++) {
    for (var j = 0; j < ny; j++) {
      final ox = -w / 2 + w * (i + 0.5) / nx;
      final oy = -h / 2 + h * (j + 0.5) / ny;
      // (The piece's offset in its own turned axes.)
      final (lx, ly) = grainUp ? (oy, -ox) : (ox, oy);
      final m = base == null || (nx == 1 && ny == 1)
          ? base
          : TexMap(
              base.metresU,
              base.metresV,
              u0: base.u0 - lx,
              v0: base.v0 - ly,
            );
      k.box(
        grainUp ? h / ny : w / nx,
        grainUp ? w / nx : h / ny,
        d,
        c,
        x + ox,
        y + oy,
        z,
        turnZ: grainUp ? math.pi / 2 : 0,
        tex: tex,
        map: m,
        alt: alt,
        group: group,
        inside: inside,
        solid: solid,
      );
    }
  }
}

/// Triangles [g] as a part of [k] (their own uvs).
void _geo(
  ShapeKit k,
  AgGeo g,
  int c, {
  String? tex,
  String? alt,
  List<String>? looks,
  String group = 'body',
  bool inside = false,
  bool solid = false,
}) {
  if (g.tris.isEmpty) return;
  k.mesh(
    g.build(Matrix4.identity()),
    c,
    group: group,
    tex: tex,
    alt: alt,
    looks: looks,
    map: tex == null ? null : const TexMap.mesh(),
    inside: inside,
    solid: solid,
  );
}

// ------------------------------------------------------------- placing

Matrix4 _at(double x, double y, double z) => Matrix4.translation(_v(x, y, z));

/// A piece built along +z turned to point along +y, at ([x], [y], [z]).
Matrix4 _upAt(double x, double y, double z) =>
    _at(x, y, z) * Matrix4.rotationX(-math.pi / 2);

/// A piece built along +z turned to point along +x.
Matrix4 _rightAt(double x, double y, double z) =>
    _at(x, y, z) * Matrix4.rotationY(math.pi / 2);

// ------------------------------------------------------------- shapes

/// A lathe round the z axis ([profile]: (z, r) from the back out), moved
/// by [m].
AgGeo _lathe(
  List<_P> profile,
  Matrix4 m, {
  int seg = 12,
  double? fitR,
  double rep = 0.4,
}) => agLathe(profile, seg: seg, fitR: fitR, rep: rep).moved(m);

/// A tube along [path].
AgGeo _tube(
  List<Vector3> path,
  double r, {
  int sides = 6,
  bool caps = true,
  bool capStart = true,
}) => agTube(path, r, sides: sides, caps: caps, capStart: capStart);

/// A closed loop through [pts] (a ring of wire): the path round and back
/// to its start.
List<Vector3> _loop(List<Vector3> pts) => [...pts, pts.first];

/// A circle of [n] points round ([cx], [cy]) at depth [z] (xy plane).
List<Vector3> _circleXY(double cx, double cy, double z, double r, int n) => [
  for (var i = 0; i < n; i++)
    _v(
      cx + r * math.cos(2 * math.pi * i / n),
      cy + r * math.sin(2 * math.pi * i / n),
      z,
    ),
];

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

/// A rounded rectangle with a fixed count of points (so rings of
/// different sizes match point for point): [seg] steps a corner, [nx]
/// more points along each long (x) edge and [ny] along each short one.
/// Counter-clockwise from the bottom right corner.
List<_P> _rrN(
  double cx,
  double cy,
  double w,
  double h,
  double r, {
  int seg = 3,
  int nx = 0,
  int ny = 0,
}) {
  final x = w / 2 - r, y = h / 2 - r;
  final out = <_P>[];
  final corners = [(x, -y, -90.0), (x, y, 0.0), (-x, y, 90.0), (-x, -y, 180.0)];
  for (var c = 0; c < 4; c++) {
    final (ox, oy, a0) = corners[c];
    for (var k = 0; k <= seg; k++) {
      final a = (a0 + 90 * k / seg) * math.pi / 180;
      out.add((cx + ox + r * math.cos(a), cy + oy + r * math.sin(a)));
    }
    // (The edge to the next corner, cut.)
    final (nxo, nyo, na) = corners[(c + 1) % 4];
    final a1 = na * math.pi / 180;
    final from = out.last;
    final to = (cx + nxo + r * math.cos(a1), cy + nyo + r * math.sin(a1));
    final n = c.isEven ? ny : nx;
    for (var i = 1; i <= n; i++) {
      final t = i / (n + 1);
      out.add((
        from.$1 + (to.$1 - from.$1) * t,
        from.$2 + (to.$2 - from.$2) * t,
      ));
    }
  }
  return out;
}

/// Rings ([rings]: an outline in (x, z) and its height y, all of one
/// count) joined side to side; faces out from the rings' middle, or in
/// ([inward]: a basin). Pictures tiled [rep] metres a repeat.
AgGeo _loftY(
  List<(List<_P>, double)> rings, {
  bool inward = false,
  double rep = 0.4,
}) {
  final g = AgGeo();
  final n = rings.first.$1.length;
  var cx = 0.0, cz = 0.0;
  for (final (x, z) in rings.first.$1) {
    cx += x / n;
    cz += z / n;
  }
  for (var j = 0; j + 1 < rings.length; j++) {
    final (o0, y0) = rings[j];
    final (o1, y1) = rings[j + 1];
    var s = 0.0;
    for (var i = 0; i < n; i++) {
      final a = o0[i], b = o0[(i + 1) % n];
      final c = o1[(i + 1) % n], d = o1[i];
      final l = math.sqrt(
        (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
      );
      final mx = (a.$1 + b.$1 + c.$1 + d.$1) / 4 - cx;
      final mz = (a.$2 + b.$2 + c.$2 + d.$2) / 4 - cz;
      // (Out along the side's own normal in plan, tipped by the slope.)
      final nx = b.$2 - a.$2, nz = -(b.$1 - a.$1);
      final sx = nx * mx + nz * mz >= 0 ? nx : -nx;
      final sz = nx * mx + nz * mz >= 0 ? nz : -nz;
      final out = _v(sx, 0, sz);
      if (inward) out.scale(-1);
      g.quad(
        _v(a.$1, y0, a.$2),
        _v(b.$1, y0, b.$2),
        _v(c.$1, y1, c.$2),
        _v(d.$1, y1, d.$2),
        (s / rep, y0 / rep),
        ((s + l) / rep, y0 / rep),
        ((s + l) / rep, y1 / rep),
        (s / rep, y1 / rep),
        out,
      );
      s += l;
    }
  }
  return g;
}

/// A flat face over convex outline [o] (x, z) at height [y], facing up
/// ([up]) or down, cut in rings toward its middle (no long fan
/// triangles). Tiled [rep] metres a repeat.
AgGeo _flatY(List<_P> o, double y, {bool up = true, double rep = 0.4}) {
  final g = AgGeo();
  final n = o.length;
  var cx = 0.0, cz = 0.0;
  for (final (x, z) in o) {
    cx += x / n;
    cz += z / n;
  }
  List<_P> at(double s) => [
    for (final (x, z) in o) (cx + (x - cx) * s, cz + (z - cz) * s),
  ];
  final out = _v(0, up ? 1 : -1, 0);
  AgP uv(_P p) => (p.$1 / rep, p.$2 / rep);
  const scales = [1.0, 0.68, 0.36];
  for (var j = 0; j + 1 < scales.length; j++) {
    final a = at(scales[j]), b = at(scales[j + 1]);
    for (var i = 0; i < n; i++) {
      final p = a[i], q = a[(i + 1) % n], r = b[(i + 1) % n], s = b[i];
      g.quad(
        _v(p.$1, y, p.$2),
        _v(q.$1, y, q.$2),
        _v(r.$1, y, r.$2),
        _v(s.$1, y, s.$2),
        uv(p),
        uv(q),
        uv(r),
        uv(s),
        out,
      );
    }
  }
  final inner = at(scales.last);
  for (var i = 0; i < n; i++) {
    final p = inner[i], q = inner[(i + 1) % n];
    g.tri(
      _v(cx, y, cz),
      _v(p.$1, y, p.$2),
      _v(q.$1, y, q.$2),
      uv((cx, cz)),
      uv(p),
      uv(q),
      out,
    );
  }
  return g;
}

/// A flat ring between outlines [a] and [b] (the same count) at height
/// [y], facing up.
AgGeo _ringY(List<_P> a, List<_P> b, double y, {double rep = 0.4}) {
  final g = AgGeo();
  final n = a.length;
  AgP uv(_P p) => (p.$1 / rep, p.$2 / rep);
  for (var i = 0; i < n; i++) {
    final p = a[i], q = a[(i + 1) % n], r = b[(i + 1) % n], s = b[i];
    g.quad(
      _v(p.$1, y, p.$2),
      _v(q.$1, y, q.$2),
      _v(r.$1, y, r.$2),
      _v(s.$1, y, s.$2),
      uv(p),
      uv(q),
      uv(r),
      uv(s),
      _v(0, 1, 0),
    );
  }
  return g;
}

/// An outline [o] (x, y) pushed out from [z0] to [z1] (its back open
/// unless [back]), its front cut in rings ([_flatY]'s way); the front's
/// picture laid once over it ([fit]) or tiled [rep].
AgGeo _slabZ(
  List<_P> o,
  double z0,
  double z1, {
  bool back = false,
  bool fit = false,
  double rep = 0.4,
}) {
  final g = AgGeo();
  final n = o.length;
  var x0 = double.infinity, y0 = double.infinity;
  var x1 = -double.infinity, y1 = -double.infinity;
  for (final (x, y) in o) {
    x0 = math.min(x0, x);
    y0 = math.min(y0, y);
    x1 = math.max(x1, x);
    y1 = math.max(y1, y);
  }
  AgP uv(_P p) => fit
      ? ((p.$1 - x0) / (x1 - x0), 1 - (p.$2 - y0) / (y1 - y0))
      : (p.$1 / rep, -p.$2 / rep);
  var s = 0.0;
  var cx = 0.0, cy = 0.0;
  for (final (x, y) in o) {
    cx += x / n;
    cy += y / n;
  }
  for (var i = 0; i < n; i++) {
    final a = o[i], b = o[(i + 1) % n];
    final l = math.sqrt(
      (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
    );
    final mx = (a.$1 + b.$1) / 2 - cx, my = (a.$2 + b.$2) / 2 - cy;
    g.quad(
      _v(a.$1, a.$2, z0),
      _v(b.$1, b.$2, z0),
      _v(b.$1, b.$2, z1),
      _v(a.$1, a.$2, z1),
      fit ? (0.02, 0.02) : (s / rep, z0 / rep),
      fit ? (0.02, 0.02) : ((s + l) / rep, z0 / rep),
      fit ? (0.02, 0.02) : ((s + l) / rep, z1 / rep),
      fit ? (0.02, 0.02) : (s / rep, z1 / rep),
      _v(mx, my, 0),
    );
    s += l;
  }
  // (The front, and maybe the back, as rings toward the middle.)
  for (final (z, f) in [(z1, 1.0), if (back) (z0, -1.0)]) {
    List<_P> at(double k) => [
      for (final (x, y) in o) (cx + (x - cx) * k, cy + (y - cy) * k),
    ];
    const scales = [1.0, 0.66, 0.33];
    for (var j = 0; j + 1 < scales.length; j++) {
      final a = at(scales[j]), b = at(scales[j + 1]);
      for (var i = 0; i < n; i++) {
        final p = a[i], q = a[(i + 1) % n], r = b[(i + 1) % n], t = b[i];
        g.quad(
          _v(p.$1, p.$2, z),
          _v(q.$1, q.$2, z),
          _v(r.$1, r.$2, z),
          _v(t.$1, t.$2, z),
          uv(p),
          uv(q),
          uv(r),
          uv(t),
          _v(0, 0, f),
        );
      }
    }
    final inner = at(scales.last);
    for (var i = 0; i < n; i++) {
      final p = inner[i], q = inner[(i + 1) % n];
      g.tri(
        _v(cx, cy, z),
        _v(p.$1, p.$2, z),
        _v(q.$1, q.$2, z),
        uv((cx, cy)),
        uv(p),
        uv(q),
        _v(0, 0, f),
      );
    }
  }
  return g;
}

/// A raised frame between outlines [outer] and [inner] (the same count)
/// from [z0] to [z1]: its outer wall, its face, its inner wall down to
/// [zIn]; open at the back (it hangs on a wall).
AgGeo _frameZ(
  List<_P> outer,
  List<_P> inner,
  double z0,
  double zIn,
  double z1, {
  double rep = 0.4,
}) {
  final g = AgGeo();
  final n = outer.length;
  var s = 0.0;
  for (var i = 0; i < n; i++) {
    final a = outer[i], b = outer[(i + 1) % n];
    final c = inner[i], d = inner[(i + 1) % n];
    final l = math.sqrt(
      (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
    );
    // (Outward in plan: away from the inner outline.)
    final ox = (a.$1 + b.$1 - c.$1 - d.$1) / 2;
    final oy = (a.$2 + b.$2 - c.$2 - d.$2) / 2;
    AgP uv(double along, double v) => ((s + along) / rep, v / rep);
    g.quad(
      _v(a.$1, a.$2, z0),
      _v(b.$1, b.$2, z0),
      _v(b.$1, b.$2, z1),
      _v(a.$1, a.$2, z1),
      uv(0, 0),
      uv(l, 0),
      uv(l, z1 - z0),
      uv(0, z1 - z0),
      _v(ox, oy, 0),
    );
    g.quad(
      _v(a.$1, a.$2, z1),
      _v(b.$1, b.$2, z1),
      _v(d.$1, d.$2, z1),
      _v(c.$1, c.$2, z1),
      uv(0, 0),
      uv(l, 0),
      uv(l, 0.03),
      uv(0, 0.03),
      _v(0, 0, 1),
    );
    g.quad(
      _v(c.$1, c.$2, zIn),
      _v(d.$1, d.$2, zIn),
      _v(d.$1, d.$2, z1),
      _v(c.$1, c.$2, z1),
      uv(0, 0),
      uv(l, 0),
      uv(l, z1 - zIn),
      uv(0, z1 - zIn),
      _v(-ox, -oy, 0),
    );
    s += l;
  }
  return g;
}

/// An outline (x, y) with points no more than [step] apart.
List<_P> _dense(List<_P> o, double step) {
  final out = <_P>[];
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    final l = math.sqrt(
      (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
    );
    final n = math.max(1, (l / step).ceil());
    for (var k = 0; k < n; k++) {
      out.add((a.$1 + (b.$1 - a.$1) * k / n, a.$2 + (b.$2 - a.$2) * k / n));
    }
  }
  return out;
}

/// A sheet of cloth: [at] (u across 0..1, v down 0..1) gives each point,
/// [nu] × [nv] cells; both faces (front toward +z, a lining behind:
/// only the side facing the eye is drawn). Pictures tiled [rep] metres a
/// repeat over the sheet's own width [w] and height [h].
AgGeo _sheet(
  Vector3 Function(double u, double v) at,
  int nu,
  int nv,
  double w,
  double h, {
  double rep = 0.8,
}) {
  final g = AgGeo();
  final pts = [
    for (var j = 0; j <= nv; j++)
      [for (var i = 0; i <= nu; i++) at(i / nu, j / nv)],
  ];
  for (var j = 0; j < nv; j++) {
    for (var i = 0; i < nu; i++) {
      final a = pts[j][i], b = pts[j][i + 1];
      final c = pts[j + 1][i + 1], d = pts[j + 1][i];
      AgP uv(int ii, int jj) => (ii / nu * w / rep, jj / nv * h / rep);
      // (The front: its normal from the cell's own corners, toward +z.)
      final n = (c - a).cross(b - d);
      final front = n.z >= 0 ? n : -n;
      g.quad(
        a,
        b,
        c,
        d,
        uv(i, j),
        uv(i + 1, j),
        uv(i + 1, j + 1),
        uv(i, j + 1),
        front,
      );
      g.quad(
        a,
        b,
        c,
        d,
        uv(i, j),
        uv(i + 1, j),
        uv(i + 1, j + 1),
        uv(i, j + 1),
        -front,
      );
    }
  }
  return g;
}

// ---------------------------------------------------------- catalogue

RoomObjectType _type(
  String id,
  String label,
  String group,
  int w,
  int d,
  void Function(ShapeKit k) f, {
  String? swap,
  List<String>? looks,
  bool small = false,
  RoomMount mount = RoomMount.floor,
  double? surface,
  String? container,
}) => RoomObjectType(
  id,
  label,
  group,
  w,
  d,
  agTop(f),
  f,
  small: small,
  mount: mount,
  tags: RoomTags(
    swap: swap,
    looks: looks,
    surfaceTop: surface,
    container: container,
  ),
);

/// The home objects: coffee tables, a wall clock, mirrors, curtains,
/// fans, a radiator, a nightstand, a dresser, a bath, a microwave and
/// a toaster.
final homeObjects = <RoomObjectType>[
  _type(
    'hmCoffeeGlass',
    'Glass-top coffee table',
    'Furniture',
    3,
    2,
    _coffeeGlass,
    surface: 0.391,
  ),
  _type(
    'hmCoffeeWood',
    'Low wooden coffee table',
    'Furniture',
    3,
    2,
    _coffeeWood,
    surface: 0.4,
  ),
  _type(
    'hmCoffeeBlock',
    'Laminate block coffee table',
    'Furniture',
    3,
    2,
    _coffeeBlock,
    surface: 0.399,
  ),
  _type(
    'hmWallClock',
    'Wall clock',
    'Wall',
    1,
    1,
    _wallClock,
    swap: 'Plain face',
    mount: RoomMount.wall,
  ),
  _type(
    'hmMirrorRound',
    'Round wall mirror',
    'Wall',
    2,
    1,
    _mirrorRound,
    mount: RoomMount.wall,
  ),
  _type(
    'hmMirrorTall',
    'Tall arched mirror',
    'Wall',
    2,
    1,
    _mirrorTall,
    mount: RoomMount.wall,
  ),
  _type(
    'hmCurtainsShut',
    'Curtains, closed',
    'Wall',
    3,
    1,
    (k) => _curtains(k, open: false),
    swap: 'Tonal print',
    mount: RoomMount.wall,
  ),
  _type(
    'hmCurtainsOpen',
    'Curtains, tied back',
    'Wall',
    3,
    1,
    (k) => _curtains(k, open: true),
    swap: 'Tonal print',
    mount: RoomMount.wall,
  ),
  _type('hmFanPedestal', 'Pedestal fan', 'Electronics', 1, 1, _fanPedestal),
  _type('hmFanBox', 'Box fan', 'Electronics', 1, 1, _fanBox),
  _type('hmRadiator', 'Radiator with pipes', 'Furniture', 2, 1, _radiator),
  _type(
    'hmNightstand',
    'Nightstand',
    'Storage',
    1,
    1,
    _nightstand,
    surface: 0.56,
    container: 'drawer',
  ),
  _type(
    'hmDresser',
    'Dresser',
    'Storage',
    2,
    1,
    _dresser,
    surface: 0.8,
    container: 'drawer',
  ),
  _type('hmBathtub', 'Bath', 'Bathroom', 4, 2, _bathtub),
  _type(
    'hmMicrowave',
    'Microwave',
    'Kitchen',
    1,
    1,
    _microwave,
    swap: 'Cooking',
    small: true,
  ),
  _type(
    'hmToaster',
    'Toaster',
    'Kitchen',
    1,
    1,
    _toaster,
    swap: 'Toast popped up',
    looks: ['Empty'],
    small: true,
  ),
];

/// A model's colours by slot (the slots it has: [colourSlots]' names).
class _Cols {
  const _Cols({
    required this.body,
    this.trim,
    this.accent,
    this.fabric,
    this.metal,
  });
  final int body;
  final int? trim, accent, fabric, metal;

  Map<String, int> get bySlot => {
    'body': body,
    'trim': ?trim,
    'accent': ?accent,
    'fabric': ?fabric,
    'metal': ?metal,
  };
}

const _glassCols = _Cols(
  body: 0xFFB8BEC6,
  accent: 0xFF26242C,
  trim: 0xFF3A3A40,
);
const _woodCols = _Cols(body: 0xFFC8904E, trim: 0xFF8A5A30);
const _blockCols = _Cols(
  body: 0xFFE8E4DA,
  trim: 0xFF1E1E24,
  accent: 0xFF2A4AC8,
);
const _clockCols = _Cols(body: 0xFFD83A3A, trim: 0xFFC8CCD4);
const _mirrorRoundCols = _Cols(body: 0xFFD8B060);
const _mirrorTallCols = _Cols(body: 0xFF2E7A72, trim: 0xFFE0C070);
const _curtainCols = _Cols(
  fabric: 0xFFF08A3A,
  body: 0xFFD8B460,
  accent: 0xFF8A3A9A,
);
const _fanCols = _Cols(
  body: 0xFFF0ECE0,
  trim: 0xFF4AA8E0,
  accent: 0xFF2E6AD8,
  metal: 0xFFC0C4CA,
);
const _boxFanCols = _Cols(
  body: 0xFF3A8A6A,
  trim: 0xFFF0E8D4,
  accent: 0xFFE84A3A,
  metal: 0xFFB8BCC2,
);
const _radCols = _Cols(body: 0xFFECE8E0, metal: 0xFFC87A40, accent: 0xFFF4F2EC);
const _standCols = _Cols(
  body: 0xFFD8A868,
  trim: 0xFFCC7A3A,
  accent: 0xFFF0E8D8,
);
const _dresserCols = _Cols(
  body: 0xFF3A3436,
  trim: 0xFF2C2628,
  accent: 0xFFD8B060,
);
const _bathCols = _Cols(
  body: 0xFFE8B4B4,
  metal: 0xFFD0B060,
  accent: 0xFFF0EAE0,
);
const _microCols = _Cols(
  body: 0xFFEEEAE2,
  trim: 0xFF2A2A30,
  accent: 0xFFB8BCC4,
);

const _toasterCols = _Cols(
  body: 0xFFC8CCD4,
  trim: 0xFF26262C,
  accent: 0xFFE8E4DA,
);

final _colsOf = <String, _Cols>{
  'hmCoffeeGlass': _glassCols,
  'hmCoffeeWood': _woodCols,
  'hmCoffeeBlock': _blockCols,
  'hmWallClock': _clockCols,
  'hmMirrorRound': _mirrorRoundCols,
  'hmMirrorTall': _mirrorTallCols,
  'hmCurtainsShut': _curtainCols,
  'hmCurtainsOpen': _curtainCols,
  'hmFanPedestal': _fanCols,
  'hmFanBox': _boxFanCols,
  'hmRadiator': _radCols,
  'hmNightstand': _standCols,
  'hmDresser': _dresserCols,
  'hmBathtub': _bathCols,
  'hmMicrowave': _microCols,
  'hmToaster': _toasterCols,
};

/// Each model's colour slots. Each part is plain or a grey picture
/// tinted by its colour, so a colourway keeps the grain (wood, laminate,
/// cloth, enamel, metal) and turns the colour.
final homeSlots = <String, List<ColourSlot>>{
  for (final e in _colsOf.entries)
    e.key: [
      for (final s in colourSlots)
        if (e.value.bySlot[s] case final c?) ColourSlot(s, [c]),
    ],
};

RoomColourway _way(
  String id,
  String label, {
  required int body,
  int? trim,
  int? accent,
  int? fabric,
  int? metal,
  bool muted = false,
  Set<String> clear = const {},
}) => RoomColourway(
  id,
  label,
  colours: {
    'body': body,
    'trim': ?trim,
    'accent': ?accent,
    'fabric': ?fabric,
    'metal': ?metal,
  },
  muted: muted,
  clear: clear,
);

// The clear tints: ice, smoke, tangerine, lime.
const _ice = 0xFFC8E4F4, _smoke = 0xFF9A98A6, _tangerine = 0xFFF8A050;
const _lime = 0xFFB4EC6C;

/// The colourways after each model's own look: bold pairings and era
/// palettes, clear ones only for the clock and the pedestal fan; at
/// most one muted.
final homeColourways = <String, List<RoomColourway>>{
  'hmCoffeeGlass': [
    _way(
      'brassInk',
      'Brass frame, ink shelf',
      body: 0xFFD8B060,
      accent: 0xFF24306E,
      trim: 0xFF5A4424,
    ),
    _way(
      'blackPink',
      'Black frame, hot pink shelf',
      body: 0xFF2A2A30,
      accent: 0xFFF04C9C,
      trim: 0xFF141418,
    ),
    _way(
      'whiteMint',
      'White frame, mint shelf',
      body: 0xFFF0EEEA,
      accent: 0xFF7CD8B8,
      trim: 0xFFB8B4AC,
    ),
  ],
  'hmCoffeeWood': [
    _way('ashRed', 'Black ash, red legs', body: 0xFF3A3436, trim: 0xFFC83030),
    _way(
      'limedTeal',
      'Limed oak, teal legs',
      body: 0xFFE6DCC4,
      trim: 0xFF2A8A8A,
    ),
    _way(
      'cherryGold',
      'Cherry and mustard',
      body: 0xFF9A3A2A,
      trim: 0xFFE0A830,
    ),
    _way('walnut', 'Walnut', body: 0xFF6A4A32, trim: 0xFF4A3424, muted: true),
  ],
  'hmCoffeeBlock': [
    _way(
      'pinkTeal',
      'Pink top, teal drum',
      body: 0xFFF4A8C8,
      trim: 0xFF2A2A30,
      accent: 0xFF1EA8A0,
    ),
    _way(
      'mintGrape',
      'Mint and grape',
      body: 0xFFB8ECD4,
      trim: 0xFF5A2A8A,
      accent: 0xFFE8D040,
    ),
    _way(
      'blackGold',
      'Black and gold',
      body: 0xFF2E2C30,
      trim: 0xFFD8B050,
      accent: 0xFFD83A4A,
    ),
    _way(
      'putty',
      'Putty',
      body: 0xFFD8D0C0,
      trim: 0xFF8A847A,
      accent: 0xFFB0A898,
      muted: true,
    ),
  ],
  'hmWallClock': [
    _way(
      'clearIce',
      'Clear ice, chrome ring',
      body: _ice,
      trim: 0xFFC8CCD4,
      clear: const {'body'},
    ),
    _way(
      'clearTangerine',
      'Clear tangerine',
      body: _tangerine,
      trim: 0xFFF0EEE8,
      clear: const {'body'},
    ),
    _way('cobaltLemon', 'Cobalt and lemon', body: 0xFF2A48C0, trim: 0xFFF0D840),
    _way('mintBlack', 'Mint and black', body: 0xFF9CE0C0, trim: 0xFF26242A),
  ],
  'hmMirrorRound': [
    _way('chrome', 'Chrome', body: 0xFFC8CCD4),
    _way('pinkLacquer', 'Pink lacquer', body: 0xFFF07AA8),
    _way('blackGloss', 'Black gloss', body: 0xFF26242A),
    _way('bleached', 'Bleached wood', body: 0xFFD8CCB4, muted: true),
  ],
  'hmMirrorTall': [
    _way('whiteSilver', 'White and silver', body: 0xFFF0EEE8, trim: 0xFFB8BCC4),
    _way('plumGold', 'Plum and gold', body: 0xFF6A2A5A, trim: 0xFFE0B848),
    _way('coralBlue', 'Coral and blue', body: 0xFFF08060, trim: 0xFF3A6AD8),
  ],
  'hmCurtainsShut': _curtainWays,
  'hmCurtainsOpen': _curtainWays,
  'hmFanPedestal': [
    _way(
      'clearIce',
      'Clear ice',
      body: _ice,
      trim: 0xFFA8D8F4,
      accent: 0xFF3A7AE0,
      metal: 0xFFC0C4CA,
      clear: const {'body', 'trim'},
    ),
    _way(
      'clearLime',
      'Clear lime, smoke blades',
      body: _lime,
      trim: _smoke,
      accent: 0xFFF04C9C,
      metal: 0xFF3A3A40,
      clear: const {'body', 'trim'},
    ),
    _way(
      'blackRed',
      'Black and red',
      body: 0xFF2A2A30,
      trim: 0xFFD83A34,
      accent: 0xFFE8E4DA,
      metal: 0xFF4A4A52,
    ),
    _way(
      'peachTeal',
      'Peach and teal',
      body: 0xFFF4B890,
      trim: 0xFF2A9A9A,
      accent: 0xFF2A9A9A,
      metal: 0xFFD8D4CC,
    ),
  ],
  'hmFanBox': [
    _way(
      'lilacYellow',
      'Lilac and yellow',
      body: 0xFFB8A0E8,
      trim: 0xFFF0D840,
      accent: 0xFF2A2830,
      metal: 0xFFE8E6E0,
    ),
    _way(
      'orangeNavy',
      'Orange and navy',
      body: 0xFFF07A2A,
      trim: 0xFF24306A,
      accent: 0xFFF0EEE8,
      metal: 0xFF2A2A30,
    ),
    _way(
      'almond',
      'Almond',
      body: 0xFFE4D8BC,
      trim: 0xFFC8BCA0,
      accent: 0xFF8A7A60,
      metal: 0xFFB8B4AC,
      muted: true,
    ),
  ],
  'hmRadiator': [
    _way(
      'pillarRed',
      'Pillar-box red',
      body: 0xFFC82A2A,
      metal: 0xFFC8CCD4,
      accent: 0xFF2A2A30,
    ),
    _way(
      'cobalt',
      'Cobalt and brass',
      body: 0xFF2A48B8,
      metal: 0xFFD8B060,
      accent: 0xFFF0EEE8,
    ),
    _way(
      'mint',
      'Mint and copper',
      body: 0xFFA8E0C8,
      metal: 0xFFC87A40,
      accent: 0xFFE86AA8,
    ),
  ],
  'hmNightstand': [
    _way(
      'ashRed',
      'Black ash, red drawer',
      body: 0xFF34302E,
      trim: 0xFFC82C34,
      accent: 0xFFC8CCD4,
    ),
    _way(
      'whitePastel',
      'White and lilac',
      body: 0xFFF0EEE8,
      trim: 0xFFB8A0E8,
      accent: 0xFF2AA8A0,
    ),
    _way(
      'tealMustard',
      'Teal and mustard',
      body: 0xFF2A7A80,
      trim: 0xFFE0A830,
      accent: 0xFFF0E8D8,
    ),
  ],
  'hmDresser': [
    _way(
      'pineWhite',
      'Pine and white',
      body: 0xFFD8A868,
      trim: 0xFFF0ECE4,
      accent: 0xFF3A6AD8,
    ),
    _way(
      'cherryBrass',
      'Cherry and brass',
      body: 0xFF8A2E24,
      trim: 0xFF6A2018,
      accent: 0xFFE0C070,
    ),
    _way(
      'limeGrey',
      'Grey and lime',
      body: 0xFF6A6E74,
      trim: 0xFFB8E04C,
      accent: 0xFF2A2A30,
    ),
  ],
  'hmBathtub': [
    _way(
      'avocado',
      'Avocado',
      body: 0xFF8AA048,
      metal: 0xFFD0B060,
      accent: 0xFFF0EAE0,
    ),
    _way(
      'burgundy',
      'Burgundy and gold',
      body: 0xFF6A1E2E,
      metal: 0xFFE0C060,
      accent: 0xFFE0C060,
    ),
    _way(
      'skyChrome',
      'Sky blue and chrome',
      body: 0xFF8CC8EC,
      metal: 0xFFC8CCD4,
      accent: 0xFF2A48C0,
    ),
    _way(
      'pampas',
      'Pampas',
      body: 0xFFE0D4B8,
      metal: 0xFFC8CCD4,
      accent: 0xFFF0EAE0,
      muted: true,
    ),
  ],
  'hmMicrowave': [
    _way(
      'black',
      'Black and chrome',
      body: 0xFF26262C,
      trim: 0xFF141418,
      accent: 0xFFC8CCD4,
    ),
    _way(
      'redCream',
      'Red and cream',
      body: 0xFFC82C30,
      trim: 0xFFF0E8D4,
      accent: 0xFFF0E8D4,
    ),
    _way(
      'almond',
      'Almond',
      body: 0xFFE4D8BC,
      trim: 0xFF5A5048,
      accent: 0xFFC8BCA0,
      muted: true,
    ),
  ],
  'hmToaster': [
    _way(
      'tomato',
      'Tomato red',
      body: 0xFFD03A2C,
      trim: 0xFFF0E8D4,
      accent: 0xFFC8CCD4,
    ),
    _way(
      'aquaTangerine',
      'Aqua and tangerine',
      body: 0xFF5CC4C0,
      trim: 0xFFF08A34,
      accent: 0xFFF4F0E4,
    ),
    _way(
      'almond',
      'Almond',
      body: 0xFFE4D8BC,
      trim: 0xFF6A4A34,
      accent: 0xFFC8BCA0,
      muted: true,
    ),
  ],
};

final _curtainWays = [
  _way(
    'cobaltChrome',
    'Cobalt on chrome',
    fabric: 0xFF2A48C0,
    body: 0xFFC8CCD4,
    accent: 0xFFF0D840,
  ),
  _way(
    'limeBlack',
    'Lime on black',
    fabric: 0xFFB4E04C,
    body: 0xFF2A2A30,
    accent: 0xFFE84A9A,
  ),
  _way(
    'grapeGold',
    'Grape and gold',
    fabric: 0xFF6A3AA8,
    body: 0xFFE0C060,
    accent: 0xFFF08CB4,
  ),
  _way(
    'oatmeal',
    'Oatmeal on wood',
    fabric: 0xFFD8CCB0,
    body: 0xFF8A5A34,
    accent: 0xFFB8A888,
    muted: true,
  ),
];
