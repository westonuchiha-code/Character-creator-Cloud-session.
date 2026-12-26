/// Builds the junkyard cat out of the Car Creator's own parts, as the
/// junkyard ape is: bonnets down its back, wings over its shoulders,
/// doors on its ribs, quarter panels on its haunches, shock absorbers in
/// its legs, a tail of coil springs or exhaust pipe, headlamps for eyes
/// and wiper blades for whiskers. Every part of it, the dark frame too,
/// is a piece of its own on a joint of its own: its death lets them all
/// go, and each one drops, bounces and comes to lie on the ground (the
/// wheels and tyres roll off first and tip over).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart'
    show CarDesign, CarKit, CarModel, buildCarModel;
import 'package:character_kit/facet.dart' show FacetLook, facetShade;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../junk_ape/rig.dart' show quatSlerp, quatTurn;
import '../model.dart';
import 'moves.dart';
import 'rig.dart';

// ------------------------------------------------------------ geometry

/// Flat faces, each with its own corners, in some space.
class _Geo {
  final p = <double>[], n = <double>[], uv = <double>[];
  final idx = <int>[];

  /// A flat face through [pts], facing away from [inside], all of it at
  /// [at] on the page.
  void face(List<Vector3> pts, Vector3 inside, (double, double) at) {
    final nn = Vector3.zero(), mid = Vector3.zero();
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i], b = pts[(i + 1) % pts.length];
      nn.x += (a.y - b.y) * (a.z + b.z);
      nn.y += (a.z - b.z) * (a.x + b.x);
      nn.z += (a.x - b.x) * (a.y + b.y);
      mid.add(a);
    }
    if (nn.length < 1e-12) return;
    nn.normalize();
    mid.scale(1 / pts.length);
    var order = [for (var i = 0; i < pts.length; i++) i];
    if (nn.dot(mid - inside) < 0) {
      nn.negate();
      order = order.reversed.toList();
    }
    final first = p.length ~/ 3;
    for (final i in order) {
      p.addAll([pts[i].x, pts[i].y, pts[i].z]);
      n.addAll([nn.x, nn.y, nn.z]);
      uv.addAll([at.$1, at.$2]);
    }
    for (var k = 1; k + 1 < pts.length; k++) {
      idx.addAll([first, first + k, first + k + 1]);
    }
  }

  bool get isEmpty => idx.isEmpty;

  /// Its box: (min, max).
  (Vector3, Vector3) get box {
    final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
    for (var i = 0; i + 2 < p.length; i += 3) {
      final v = Vector3(p[i], p[i + 1], p[i + 2]);
      Vector3.min(lo, v, lo);
      Vector3.max(hi, v, hi);
    }
    return (lo, hi);
  }
}

/// A place and a turn for a shape: its own x, y and z turned to [ex],
/// [ey] and [ez], [s] times its size, at [pos].
class _At {
  _At(this.pos, this.ex, this.ey, this.ez, [this.s = 1]);
  _At.plain()
    : pos = Vector3.zero(),
      ex = Vector3(1, 0, 0),
      ey = Vector3(0, 1, 0),
      ez = Vector3(0, 0, 1),
      s = 1;
  final Vector3 pos, ex, ey, ez;
  final double s;

  Vector3 dir(Vector3 v) => ex * v.x + ey * v.y + ez * v.z;
  Vector3 point(Vector3 v) => pos + dir(v) * s;

  /// [child] (given in this one's own space) in the space this is in.
  _At then(_At child) => _At(
    point(child.pos),
    dir(child.ex),
    dir(child.ey),
    dir(child.ez),
    s * child.s,
  );
}

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

Vector3 _square(Vector3 v, Vector3 to) => (v - to * v.dot(to))..normalize();

/// A door (or a part made like one) at [pos], its outside facing [z],
/// its top as near [y] as that allows.
_At _zy(Vector3 pos, Vector3 z, Vector3 y, [double s = 1.5]) {
  final ez = z.normalized(), ey = _square(y, ez);
  return _At(pos, ey.cross(ez), ey, ez, s);
}

/// A bonnet (or a part made like one) at [pos], its top facing [y], its
/// front edge as near [x] as that allows.
_At _yx(Vector3 pos, Vector3 y, Vector3 x, [double s = 1.5]) {
  final ey = y.normalized(), ex = _square(x, ey);
  return _At(pos, ex, ey, ex.cross(ey), s);
}

/// A bumper (or a part made like one) at [pos], facing [x], its top as
/// near [y] as that allows.
_At _xy(Vector3 pos, Vector3 x, Vector3 y, [double s = 1.5]) {
  final ex = x.normalized(), ey = _square(y, ex);
  return _At(pos, ex, ey, ex.cross(ey), s);
}

/// Something made facing +z with its top +y, at [pos], facing [f], its
/// top as near [u] as that allows.
_At _facing(Vector3 pos, Vector3 f, Vector3 u, [double s = 1]) {
  final ez = f.normalized(), ey = _square(u, ez);
  return _At(pos, ey.cross(ez), ey, ez, s);
}

// --------------------------------------------------------------- paint

/// The swatches of the page's own corner (the car pages fill the other
/// three).
enum _Sw { frame, rubber, chrome, steel, glass, eye, fang, coil, trim }

const _swatchColors = <_Sw, int>{
  _Sw.frame: 0xFF26282C,
  _Sw.rubber: 0xFF1B1B1E,
  _Sw.chrome: 0xFFC9CED6,
  _Sw.steel: 0xFF7E848C,
  _Sw.glass: 0xFF9FB8C8,
  _Sw.fang: 0xFFF2F0E8,
};

(double, double) _sw(_Sw s) =>
    (0.5 + (s.index % 4 + 0.5) / 8, 0.5 + (s.index ~/ 4 + 0.5) / 8);

// -------------------------------------------------------- simple shapes

/// A faceted shape lofted through [rings] (each a middle, a half width
/// and a half height), closed at both ends: the frame.
_Geo _loft(List<(Vector3, double, double)> rings, {double chamfer = 0.32}) {
  final g = _Geo(), at = _sw(_Sw.frame);
  final hint = Vector3(1, 0, 0);
  final pts = <List<Vector3>>[];
  for (var i = 0; i < rings.length; i++) {
    final a = rings[math.max(0, i - 1)].$1;
    final c = rings[math.min(rings.length - 1, i + 1)].$1;
    final t = (c - a)..normalize();
    final right = _square(hint, t), up = t.cross(right);
    final (mid, w, h) = rings[i];
    final k = 1 - chamfer;
    pts.add([
      for (final (x, y) in [
        (w, -h * k),
        (w, h * k),
        (w * k, h),
        (-w * k, h),
        (-w, h * k),
        (-w, -h * k),
        (-w * k, -h),
        (w * k, -h),
      ])
        mid + right * x + up * y,
    ]);
  }
  for (var i = 0; i + 1 < rings.length; i++) {
    final inside = (rings[i].$1 + rings[i + 1].$1) / 2.0;
    for (var j = 0; j < 8; j++) {
      final k = (j + 1) % 8;
      g.face([pts[i][j], pts[i][k], pts[i + 1][k], pts[i + 1][j]], inside, at);
    }
  }
  g.face(pts.first, rings[1].$1, at);
  g.face(pts.last, rings[rings.length - 2].$1, at);
  return g;
}

/// A rod from [a] to [b].
_Geo _bar(Vector3 a, Vector3 b, double r, _Sw sw) {
  final g = _Geo(), at = _sw(sw);
  final t = (b - a)..normalize();
  final u = _square(t.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0), t);
  final w = t.cross(u);
  final mid = (a + b) / 2.0;
  Vector3 rim(Vector3 c, int i) {
    final ang = i * math.pi / 3;
    return c + (u * math.cos(ang) + w * math.sin(ang)) * r;
  }

  for (var i = 0; i < 6; i++) {
    g.face([rim(a, i), rim(a, i + 1), rim(b, i + 1), rim(b, i)], mid, at);
  }
  g.face([for (var i = 0; i < 6; i++) rim(a, i)], mid, at);
  g.face([for (var i = 0; i < 6; i++) rim(b, i)], mid, at);
  return g;
}

/// A big tyre on its rim, its middle at the origin, its axle along x.
_Geo _tyre(double r, double w) {
  final g = _Geo();
  const k = 12;
  Vector3 at(double x, double rr, int i) {
    final a = i * math.pi * 2 / k;
    return Vector3(x, math.cos(a) * rr, math.sin(a) * rr);
  }

  final o = Vector3.zero();
  for (var i = 0; i < k; i++) {
    g.face(
      [
        at(-w / 2, r, i),
        at(-w / 2, r, i + 1),
        at(w / 2, r, i + 1),
        at(w / 2, r, i),
      ],
      o,
      _sw(_Sw.rubber),
    );
    for (final x in [-w / 2, w / 2]) {
      g.face(
        [
          at(x, r, i),
          at(x, r, i + 1),
          at(x, r * 0.58, i + 1),
          at(x, r * 0.58, i),
        ],
        o,
        _sw(_Sw.rubber),
      );
    }
  }
  for (final x in [-w / 2 - 0.02, w / 2 + 0.02]) {
    g.face(
      [for (var i = 0; i < k; i++) at(x, r * 0.58, i)],
      o,
      _sw(_Sw.chrome),
    );
  }
  return g;
}

// ------------------------------------------------------------ car parts

/// What each kind of part is made of: the car pieces whose names start
/// so. As it lies on the car (its nose +x, its roof +y, its right side
/// +z): a right door's outside faces +z, a bonnet's top +y, a front
/// bumper +x, a wheel's axle runs along z.
const _kinds = <String, List<String>>{
  'door': ['door.right', 'glass.door.right'],
  'bonnet': ['bonnet'],
  'doorL': ['door.left', 'glass.door.left'],
  'wing': ['wing.right'],
  'wingL': ['wing.left'],
  'quarter': ['quarter.right'],
  'quarterL': ['quarter.left'],
  'bumper': ['bumper.front'],
  'bumperR': ['bumper.rear'],
  'wheel': ['wheel.front.right'],
  'mirror': ['mirror.right'],
  'mirrorL': ['mirror.left'],
};

bool _isOf(String name, List<String> prefixes) =>
    prefixes.any((p) => name == p || name.startsWith('$p.'));

/// The parts bin: three cars (one a paint), their pages side by side on
/// the monster's page.
class _Bin {
  _Bin(List<int> paints, String wear)
    : cars = [
        for (final c in paints)
          buildCarModel(
            CarKit.repair(
              CarDesign(
                name: 'parts',
                parts: {'body': 'hotHatch', 'wear': wear},
                colors: {'paint': c},
              ),
            ),
          ),
      ];
  final List<CarModel> cars;
  final _made = <String, (_Geo, _Geo)>{};

  int get carPage => cars.first.pageSize;

  /// Part [kind] in paint [paint] (0 to 2), its middle at the origin:
  /// what is solid, and what is glass.
  (_Geo, _Geo) part(String kind, int paint) => _made['$kind $paint'] ??= () {
    final names = _kinds[kind]!;
    final solid = _Geo(), glass = _Geo();
    final qx = paint % 2, qy = paint ~/ 2;
    for (final c in cars[paint].pieces) {
      if (!_isOf(c.name, names) || c.stage != 0) continue;
      final clear = c.glass || c.tint != null || c.plastic;
      final g = clear ? glass : solid;
      final m = c.mesh, first = g.p.length ~/ 3;
      for (var i = 0; i * 3 + 2 < m.positions.length; i++) {
        g.p.addAll([
          m.positions[i * 3] + c.position.x,
          m.positions[i * 3 + 1] + c.position.y,
          m.positions[i * 3 + 2] + c.position.z,
        ]);
        g.n.addAll([
          m.normals[i * 3],
          m.normals[i * 3 + 1],
          m.normals[i * 3 + 2],
        ]);
        if (clear) {
          final (u, v) = _sw(_Sw.glass);
          g.uv.addAll([u, v]);
        } else {
          g.uv.addAll([(m.uvs[i * 2] + qx) / 2, (m.uvs[i * 2 + 1] + qy) / 2]);
        }
      }
      for (final i in m.indices) {
        g.idx.add(first + i);
      }
    }
    if (solid.isEmpty) throw StateError('No car part "$kind"');
    final (lo, hi) = solid.box;
    final mid = (lo + hi) / 2.0;
    for (final g in [solid, glass]) {
      for (var i = 0; i + 2 < g.p.length; i += 3) {
        g.p[i] -= mid.x;
        g.p[i + 1] -= mid.y;
        g.p[i + 2] -= mid.z;
      }
    }
    return (solid, glass);
  }();
}

// ----------------------------------------------------------- cat's parts

/// A coil spring round the line from [a] to [b]: a wire of three sides,
/// its radius going from [r0] to [r1].
_Geo _coil(
  Vector3 a,
  Vector3 b,
  double r0,
  double r1,
  _Sw sw, {
  int turns = 5,
  double wire = 0.045,
}) {
  final g = _Geo(), at = _sw(sw);
  final t = (b - a)..normalize();
  final u = _square(t.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0), t);
  final w = t.cross(u);
  final n = turns * 7;
  final len = (b - a).length;
  Vector3 mid(int i) {
    final k = i / n, ang = i * math.pi * 2 / 7, r = r0 + (r1 - r0) * k;
    return a +
        t * (wire + (len - 2 * wire) * k) +
        (u * math.cos(ang) + w * math.sin(ang)) * r;
  }

  List<Vector3> ring(int i) {
    final ang = i * math.pi * 2 / 7;
    final out = u * math.cos(ang) + w * math.sin(ang), c = mid(i);
    return [
      c + out * wire,
      c - out * (wire * 0.5) + t * (wire * 0.87),
      c - out * (wire * 0.5) - t * (wire * 0.87),
    ];
  }

  for (var i = 0; i < n; i++) {
    final p = ring(i), q = ring(i + 1), inside = (mid(i) + mid(i + 1)) / 2.0;
    for (var j = 0; j < 3; j++) {
      final k = (j + 1) % 3;
      // (Two flat halves: the wire twists as it goes round.)
      g.face([p[j], p[k], q[k]], inside, at);
      g.face([p[j], q[k], q[j]], inside, at);
    }
  }
  return g;
}

_Geo _join(List<_Geo> all) {
  final g = _Geo();
  for (final o in all) {
    final first = g.p.length ~/ 3;
    g.p.addAll(o.p);
    g.n.addAll(o.n);
    g.uv.addAll(o.uv);
    g.idx.addAll([for (final i in o.idx) first + i]);
  }
  return g;
}

/// A shock absorber from [a] to [b]: a chrome rod into a steel body, a
/// painted coil round both.
_Geo _shock(Vector3 a, Vector3 b, double r) => _join([
  _bar(a, b, r * 0.3, _Sw.chrome),
  _bar(a + (b - a) * 0.5, b, r * 0.52, _Sw.steel),
  _coil(a + (b - a) * 0.08, a + (b - a) * 0.8, r, r, _Sw.coil),
]);

/// A claw, a tooth: a four-sided spike from [a] to a point at [b].
_Geo _spike(Vector3 a, Vector3 b, double r, _Sw sw) {
  final g = _Geo(), at = _sw(sw);
  final t = (b - a)..normalize();
  final u = _square(Vector3(1, 0, 0), t), w = t.cross(u);
  final foot = [a + u * r, a + w * r, a - u * r, a - w * r];
  final mid = a + (b - a) * 0.3;
  for (var i = 0; i < 4; i++) {
    g.face([foot[i], foot[(i + 1) % 4], b], mid, at);
  }
  g.face(foot, mid, at);
  return g;
}

/// A round headlamp facing +z, its middle at the origin: a chrome bowl
/// and rim, a glowing lens, a dark slit down it.
_Geo _lamp(double r) {
  final g = _Geo();
  const k = 12;
  Vector3 at(double z, double rr, int i) {
    final a = i * math.pi * 2 / k;
    return Vector3(math.cos(a) * rr, math.sin(a) * rr, z);
  }

  final back = Vector3(0, 0, -0.06);
  for (var i = 0; i < k; i++) {
    g.face(
      [
        at(-0.16, r * 0.7, i),
        at(-0.16, r * 0.7, i + 1),
        at(0.04, r, i + 1),
        at(0.04, r, i),
      ],
      back,
      _sw(_Sw.chrome),
    );
    g.face(
      [
        at(0.04, r, i),
        at(0.04, r, i + 1),
        at(0.05, r * 0.84, i + 1),
        at(0.05, r * 0.84, i),
      ],
      back,
      _sw(_Sw.chrome),
    );
    g.face(
      [at(0.05, r * 0.84, i), at(0.05, r * 0.84, i + 1), _v(0, 0, 0.11)],
      back,
      _sw(_Sw.eye),
    );
  }
  g.face(
    [for (var i = 0; i < k; i++) at(-0.16, r * 0.7, i)],
    back,
    _sw(_Sw.steel),
  );
  g.face(
    [
      _v(0, r * 0.74, 0.085),
      _v(r * 0.17, 0, 0.125),
      _v(0, -r * 0.74, 0.085),
      _v(-r * 0.17, 0, 0.125),
    ],
    back,
    _sw(_Sw.rubber),
  );
  return g;
}

/// The biggest flat triangle of [g] on its page: where a cut piece of
/// the same painted metal takes its paint from.
List<(double, double)> _metal(_Geo g) {
  var most = 0.0;
  var out = <(double, double)>[];
  for (var i = 0; i + 2 < g.idx.length; i += 3) {
    final t = [
      for (var k = 0; k < 3; k++)
        (g.uv[g.idx[i + k] * 2], g.uv[g.idx[i + k] * 2 + 1]),
    ];
    final area =
        ((t[1].$1 - t[0].$1) * (t[2].$2 - t[0].$2) -
                (t[2].$1 - t[0].$1) * (t[1].$2 - t[0].$2))
            .abs();
    if (area > most) {
      most = area;
      out = t;
    }
  }
  final cx = (out[0].$1 + out[1].$1 + out[2].$1) / 3;
  final cy = (out[0].$2 + out[1].$2 + out[2].$2) / 3;
  // (Drawn in a little, off the edges.)
  return [for (final (u, v) in out) (cx + (u - cx) * 0.8, cy + (v - cy) * 0.8)];
}

/// An ear cut from a painted panel and bent down its middle, standing on
/// the origin, open to +z: painted behind, bare steel inside.
_Geo _plateEar(List<(double, double)> metal) {
  final g = _Geo();
  final l = _v(-0.3, 0, 0.06), r = _v(0.3, 0, 0.06);
  final f = _v(0, 0, -0.16), t = _v(0, 0.86, -0.06);
  final l2 = _v(-0.2, 0.05, 0.05), r2 = _v(0.2, 0.05, 0.05);
  final f2 = _v(0, 0.05, -0.11), t2 = _v(0, 0.68, -0.03);
  void painted(List<Vector3> pts, Vector3 inside) {
    final first = g.uv.length;
    g.face(pts, inside, (0, 0));
    for (var i = 0; i < 3; i++) {
      g.uv[first + i * 2] = metal[i].$1;
      g.uv[first + i * 2 + 1] = metal[i].$2;
    }
  }

  painted([l, f, t], _v(0, 0.3, 0.3));
  painted([f, r, t], _v(0, 0.3, 0.3));
  // (Its cut edge, turned forward, and the inside.)
  final edge = _v(0, 0.3, -0.5);
  painted([l, l2, t], edge);
  painted([l2, t2, t], edge);
  painted([r, r2, t], edge);
  painted([r2, t2, t], edge);
  g.face([l2, f2, t2], _v(0, 0.3, -1), _sw(_Sw.trim));
  g.face([f2, r2, t2], _v(0, 0.3, -1), _sw(_Sw.trim));
  g.face([l, l2, f2, f], _v(0, 1, 0), _sw(_Sw.steel));
  g.face([r, r2, f2, f], _v(0, 1, 0), _sw(_Sw.steel));
  return g;
}

// --------------------------------------------------------------- layout

/// One part: [geo] (and [glass]) placed by [at], on body joint [joint].
class _Item {
  _Item(
    this.name,
    this.joint,
    this.geo,
    this.at, {
    this.glass,
    this.share,
    this.axle,
    this.radius = 0,
  });
  final String name, joint;
  final _Geo geo;
  final _Geo? glass;
  final _At at;

  /// A plate by the waist: the other body joint it also goes with, and
  /// by how much (0 to 1).
  final (String, double)? share;

  /// A wheel or tyre: the way its axle points, and how big round it is
  /// (it rolls when it falls off).
  final Vector3? axle;
  final double radius;
}

/// Everything it is made of, where it stands at rest.
List<_Item> _layout(_Bin bin, String Function(String slot) opt) {
  final out = <_Item>[];
  const main = 0, second = 1, third = 2;
  final up = _v(0, 1, 0), fwd = _v(0, 0, 1);
  void add(
    String name,
    String joint,
    _Geo g, {
    _At? at,
    (String, double)? share,
    Vector3? axle,
    double radius = 0,
  }) => out.add(
    _Item(
      name,
      joint,
      g,
      at ?? _At.plain(),
      share: share,
      axle: axle,
      radius: radius,
    ),
  );
  void part(
    String name,
    String joint,
    String kind,
    int paint,
    _At at, {
    (String, double)? share,
    Vector3? axle,
    double radius = 0,
  }) {
    final (solid, glass) = bin.part(kind, paint);
    out.add(
      _Item(
        name,
        joint,
        solid,
        at,
        glass: glass.isEmpty ? null : glass,
        share: share,
        axle: axle,
        radius: radius,
      ),
    );
  }

  // The frame: hips and chest, narrow at the waist.
  add(
    'frame_body',
    'body',
    _loft([
      (_v(0, 2.78, -2.5), 0.36, 0.3),
      (_v(0, 2.8, -1.7), 0.6, 0.56),
      (_v(0, 2.88, -0.75), 0.48, 0.46),
      (_v(0, 2.86, -0.15), 0.52, 0.5),
    ]),
  );
  add(
    'frame_chest',
    'chest',
    _loft([
      (_v(0, 2.86, -0.12), 0.54, 0.52),
      (_v(0, 2.82, 0.8), 0.64, 0.62),
      (_v(0, 2.9, 1.6), 0.5, 0.5),
    ]),
  );
  // Down the back: bonnets, each one's front edge under the next.
  for (final (i, (z, y, s)) in const [
    (-2.16, 3.28, 0.86),
    (-1.55, 3.46, 1.02),
    (-0.88, 3.47, 1.0),
    (-0.2, 3.46, 1.04),
    (0.5, 3.52, 1.12),
    (1.22, 3.56, 1.02),
  ].indexed) {
    part(
      'back_$i',
      i < 3 ? 'body' : 'chest',
      'bonnet',
      i == 2 ? second : main,
      _yx(_v(0, y, z), _v(0, 1, i == 0 ? -0.3 : -0.08), fwd, s),
      share: i == 2
          ? ('chest', 0.35)
          : i == 3
          ? ('body', 0.35)
          : null,
    );
  }
  part(
    'rump',
    'body',
    'bumperR',
    third,
    _xy(_v(0, 2.45, -2.54), _v(0, -0.25, -1), up, 0.62),
  );
  // Under it: bumpers for ribs.
  for (final (i, (y, z)) in const [(2.17, 0.75), (2.25, 0.2)].indexed) {
    part(
      'rib_$i',
      'chest',
      'bumperR',
      third,
      _xy(_v(0, y, z), _v(0, -1, 0.1), fwd, 0.8),
    );
  }
  // The breastplate.
  part(
    'breast',
    'chest',
    'bonnet',
    main,
    _yx(_v(0, 2.4, 1.64), _v(0, -0.35, 1), _v(0, -1, -0.3), 0.82),
  );
  // The neck: a big coil spring round a bar.
  final n0 = _v(0, 3.02, 1.7), n1 = _v(0, 3.22, 2.42);
  add('neck_bar', 'neck', _bar(n0, n1, 0.24, _Sw.frame));
  add(
    'neck_spring',
    'neck',
    _coil(n0, n1, 0.37, 0.37, _Sw.steel, turns: 4, wire: 0.07),
  );
  // The head.
  final head = _facing(_v(0, 3.3, 2.86), _v(0, -0.08, 1), up);
  add(
    'skull',
    'head',
    _loft([
      (_v(0, 3.3, 2.42), 0.46, 0.4),
      (_v(0, 3.32, 2.72), 0.62, 0.47),
      (_v(0, 3.28, 3.14), 0.56, 0.4),
      (_v(0, 3.22, 3.26), 0.46, 0.3),
    ]),
  );
  part(
    'crown',
    'head',
    'bonnet',
    main,
    head.then(_yx(_v(0, 0.56, -0.08), _v(0, 1, 0.2), fwd, 0.98)),
  );
  add(
    'muzzle',
    'head',
    _loft([
      (head.point(_v(0, -0.2, 0.36)), 0.32, 0.2),
      (head.point(_v(0, -0.21, 0.66)), 0.24, 0.15),
    ]),
  );
  part(
    'lip',
    'head',
    'bumper',
    third,
    head.then(_xy(_v(0, -0.2, 0.74), fwd, up, 0.4)),
  );
  add(
    'nose',
    'head',
    _spike(
      head.point(_v(0, 0.03, 0.7)),
      head.point(_v(0, -0.13, 0.86)),
      0.13,
      _Sw.trim,
    ),
  );
  part(
    'jaw',
    'jaw',
    'bumperR',
    third,
    head.then(_xy(_v(0, -0.46, 0.6), _v(0, -0.2, 1), up, 0.38)),
  );
  add(
    'jaw_bar',
    'jaw',
    _loft([
      (head.point(_v(0, -0.46, 0.05)), 0.3, 0.06),
      (head.point(_v(0, -0.47, 0.54)), 0.22, 0.06),
    ]),
  );
  for (final sx in [1.0, -1.0]) {
    final s = sx > 0 ? 'L' : 'R', left = sx > 0;
    final side = left ? 'L' : '';
    // (The car's left and right parts, so that every one faces the way
    // it does on a car.)
    _At flank(Vector3 pos, double size, [double lean = 0]) =>
        _zy(pos, _v(-1, -sx * lean, 0), up, size);

    add(
      'eye_$s',
      'head',
      _lamp(0.27),
      at: head.then(
        _facing(_v(sx * 0.33, 0.13, 0.46), _v(sx * 0.28, 0.05, 1), up),
      ),
    );
    part(
      'cheek_$s',
      'head',
      'quarter$side',
      main,
      head.then(flank(_v(sx * 0.69, -0.1, 0.02), 0.56, -0.12)),
    );
    if (opt('ears') == 'mirrors') {
      part(
        'ear_$s',
        'head',
        left ? 'mirrorL' : 'mirror',
        second,
        head.then(
          _xy(
            _v(sx * 0.52, 0.98, -0.16),
            _v(-sx * 0.2, 0, -1),
            _v(0.84, -sx * 0.54, 0),
            4.6,
          ),
        ),
      );
      add(
        'ear_arm_$s',
        'head',
        _bar(
          head.point(_v(sx * 0.42, 0.45, -0.16)),
          head.point(_v(sx * 0.45, 0.72, -0.16)),
          0.07,
          _Sw.frame,
        ),
      );
    } else {
      add(
        'ear_$s',
        'head',
        _plateEar(_metal(bin.part('door', second).$1)),
        at: head.then(
          _zy(
            _v(sx * 0.4, 0.62, -0.12),
            _v(sx * 0.3, 0.1, 1),
            _v(sx * 0.3, 1, -0.05),
            1.1,
          ),
        ),
      );
    }
    // Whiskers: three wiper blades a side.
    for (final (i, (dy, dz)) in const [
      (0.2, 0.05),
      (0.0, 0.1),
      (-0.2, 0.05),
    ].indexed) {
      final a = head.point(_v(sx * 0.27, -0.2 + dy * 0.3, 0.6));
      final b = head.point(_v(sx * 1.2, -0.2 + dy * 1.6, 0.5 + dz));
      add(
        'whisker_${s}_$i',
        'head',
        _join([
          _bar(a, a + (b - a) * 0.55, 0.026, _Sw.steel),
          _bar(a + (b - a) * 0.42, b, 0.036, _Sw.rubber),
        ]),
      );
    }
    add(
      'fang_$s',
      'head',
      _spike(
        head.point(_v(sx * 0.17, -0.28, 0.72)),
        head.point(_v(sx * 0.17, -0.56, 0.76)),
        0.06,
        _Sw.fang,
      ),
    );
    // Ribs: a door a side.
    part(
      'rib_door_$s',
      'chest',
      'door$side',
      second,
      flank(_v(sx * 0.7, 2.68, 0.16), 0.94),
    );
    // Between the back and the sides: a bonnet across each corner.
    for (final (i, (z, y, x)) in const [
      (-1.78, 3.18, 0.62),
      (-0.94, 3.2, 0.62),
      (-0.02, 3.26, 0.68),
      (0.78, 3.3, 0.72),
    ].indexed) {
      part(
        'side_${s}_$i',
        i < 2 ? 'body' : 'chest',
        'bonnet',
        i == 1 ? second : main,
        _yx(
          _v(sx * x, y, z),
          _v(sx * 0.85, 0.6, 0),
          _v(sx * 0.6, -0.85, 0),
          0.62,
        ),
        share: i == 1
            ? ('chest', 0.35)
            : i == 2
            ? ('body', 0.35)
            : null,
      );
    }
    // The shoulder: a tyre under a wing.
    final sh = _v(sx * 1.05, 2.65, 1.3);
    add(
      'shoulder_tyre_$s',
      'blade_$s',
      _tyre(0.5, 0.26),
      at: _At(sh, _v(1, 0, 0), up, fwd),
      axle: _v(1, 0, 0),
      radius: 0.5,
    );
    part(
      'shoulder_wing_$s',
      'blade_$s',
      'wing$side',
      main,
      flank(_v(sx * 1.32, 3.02, 1.32), 1.42, 0.16),
    );
    // The front leg: a bar, a shock absorber, a paw.
    final el = _v(sx * 1.05, 1.6, 0.7), wr = _v(sx, 0.55, 1.3);
    add(
      'upper_arm_$s',
      'shoulder_$s',
      _loft([(sh + (el - sh) * 0.2, 0.15, 0.24), (el, 0.12, 0.15)]),
    );
    part(
      'arm_door_$s',
      'shoulder_$s',
      'door$side',
      second,
      _zy(
        sh + (el - sh) * 0.58 + _v(sx * 0.21, 0, 0),
        _v(-1, 0, 0),
        sh - el,
        0.36,
      ),
    );
    add(
      'elbow_tyre_$s',
      'elbow_$s',
      _tyre(0.24, 0.26),
      at: _At(el, _v(1, 0, 0), up, fwd),
      axle: _v(1, 0, 0),
      radius: 0.24,
    );
    add('fore_shock_$s', 'elbow_$s', _shock(el, wr, 0.2));
    // The haunch: a quarter panel over a tyre, a shock absorber for a
    // shin, a wheel for a hock.
    final hip = _v(sx * 1.05, 2.6, -1.6), kn = _v(sx * 1.09, 1.72, -0.95);
    final hk = _v(sx, 0.95, -2.1);
    add(
      'hip_tyre_$s',
      'hip_$s',
      _tyre(0.5, 0.26),
      at: _At(hip, _v(1, 0, 0), up, fwd),
      axle: _v(1, 0, 0),
      radius: 0.5,
    );
    add(
      'thigh_$s',
      'hip_$s',
      _loft([(hip + (kn - hip) * 0.15, 0.22, 0.4), (kn, 0.14, 0.18)]),
    );
    part(
      'haunch_$s',
      'hip_$s',
      'quarter$side',
      second,
      _zy(
        _v(sx * 1.35, 2.4, -1.42),
        _v(-1, -sx * 0.06, 0),
        _v(0, 0.85, 0.5),
        1.28,
      ),
    );
    add(
      'knee_tyre_$s',
      'knee_$s',
      _tyre(0.25, 0.3),
      at: _At(kn, _v(1, 0, 0), up, fwd),
      axle: _v(1, 0, 0),
      radius: 0.25,
    );
    add('shin_shock_$s', 'knee_$s', _shock(kn, hk, 0.21));
    part(
      'hock_wheel_$s',
      'hock_$s',
      'wheel',
      main,
      _zy(hk, _v(sx, 0, 0), up, 0.86),
      axle: _v(1, 0, 0),
      radius: 0.23,
    );
    for (final (end, top, joint) in [('F', wr, 'wrist'), ('H', hk, 'hock')]) {
      final paw = _v(sx * 1.0, 0, end == 'F' ? 1.5 : -1.75);
      add(
        'foot_bar_$end$s',
        '${joint}_$s',
        _loft([(top, 0.13, 0.13), (_v(paw.x, 0.24, paw.z), 0.14, 0.12)]),
      );
      add(
        'paw_$end$s',
        'paw${end}_$s',
        _loft([
          (paw + _v(0, 0.18, -0.26), 0.24, 0.15),
          (paw + _v(0, 0.2, 0.1), 0.34, 0.18),
          (paw + _v(0, 0.16, 0.44), 0.32, 0.13),
        ]),
      );
      part(
        'paw_top_$end$s',
        'paw${end}_$s',
        'bonnet',
        main,
        _yx(paw + _v(0, 0.35, 0.44), _v(0, 1, 0.3), fwd, 0.54),
      );
      part(
        'toe_$end$s',
        'paw${end}_$s',
        'bumper',
        third,
        _xy(paw + _v(0, 0.17, 0.52), fwd, up, 0.5),
      );
      add(
        'claws_$end$s',
        'paw${end}_$s',
        _join([
          for (final x in [-0.22, 0.0, 0.22])
            _spike(
              paw + _v(x, 0.12, 0.54),
              paw + _v(x, 0.02, 0.74),
              0.045,
              _Sw.fang,
            ),
        ]),
      );
    }
  }
  // The tail.
  final pipes = opt('tail') == 'pipes';
  for (var i = 0; i < junkCatTailLinks; i++) {
    final a = _v(0, 2.85, -2.45 - junkCatTailLink * i);
    final b = a + _v(0, 0, -junkCatTailLink);
    final r = 0.25 - 0.018 * i;
    add(
      'tail_$i',
      'tail_${i + 1}',
      pipes
          ? _join([
              _bar(a, b, r * 0.62, i.isEven ? _Sw.chrome : _Sw.steel),
              // (A clamp round each joint.)
              _bar(
                a + _v(0, 0, 0.07),
                a + _v(0, 0, -0.07),
                r * 0.86,
                i.isEven ? _Sw.coil : _Sw.frame,
              ),
            ])
          : _join([
              _bar(a, b, r * 0.32, _Sw.steel),
              _coil(
                a,
                b,
                r,
                r - 0.018,
                i.isEven ? _Sw.coil : _Sw.chrome,
                turns: 3,
              ),
            ]),
    );
  }
  final end = _v(0, 2.85, -2.45 - junkCatTailLink * junkCatTailLinks);
  add(
    'tail_tip',
    'tail_$junkCatTailLinks',
    _join([
      _bar(end, end + _v(0, 0, -0.34), 0.17, _Sw.chrome),
      _bar(end + _v(0, 0, -0.34), end + _v(0, 0, -0.42), 0.2, _Sw.frame),
    ]),
  );
  return out;
}

// ---------------------------------------------------------------- build

double _hash(int a, int b) {
  var h = (a * 374761393 + b * 668265263) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
}

/// The shortest turn that takes [a] to [b] (both one long).
Quaternion _arc(Vector3 a, Vector3 b) {
  final d = a.dot(b);
  if (d > 0.9999) return Quaternion.identity();
  if (d < -0.9999) {
    final side = _square(
      a.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 0, 1),
      a,
    );
    return Quaternion.axisAngle(side, math.pi);
  }
  return Quaternion.axisAngle(a.cross(b)..normalize(), math.acos(d));
}

/// A part as its moves and its death need it: the body joint it hangs
/// from, where it rests, its corners from there, and the way it is
/// thinnest (so it can lie flat).
class _Loose {
  _Loose(this.joint, this.item, this.rest, this.corners, this.thin);
  final String joint;
  final _Item item;
  final Vector3 rest;
  final List<Vector3> corners;
  final Vector3 thin;

  double low(Quaternion turn) {
    var y = double.infinity;
    for (final c in corners) {
      y = math.min(y, quatTurn(turn, c).y);
    }
    return y;
  }
}

/// [d] as plain data (pure: run it with `runInBackground`).
MonsterModel buildJunkCatModel(
  MonsterDesign d, [
  FacetLook look = FacetLook.ps1,
]) {
  int colour(String id, int start) => 0xFF000000 | (d.colors[id] ?? start);
  final paints = [
    colour('paint', junkCatPaint),
    colour('paint2', junkCatPaint2),
    colour('paint3', junkCatPaint3),
  ];
  String opt(String slot) =>
      d.parts[slot] ?? junkCatSlotStarts[slot] ?? (throw ArgumentError(slot));
  final bin = _Bin(paints, opt('wear'));
  final rig = JunkCatRig();
  final items = _layout(bin, opt);

  // The page: the three cars' pages and a corner of swatches.
  final cp = bin.carPage, size = cp * 2;
  final page = Uint32List(size * size);
  for (var q = 0; q < 3; q++) {
    final src = bin.cars[q].page!;
    final ox = (q % 2) * cp, oy = (q ~/ 2) * cp;
    for (var y = 0; y < cp; y++) {
      page.setRange(
        (oy + y) * size + ox,
        (oy + y) * size + ox + cp,
        src,
        y * cp,
      );
    }
  }
  final cell = cp ~/ 4;
  for (final s in _Sw.values) {
    final c = switch (s) {
      _Sw.eye => colour('eyes', junkCatEyes),
      _Sw.coil || _Sw.trim => paints[2],
      _ => _swatchColors[s]!,
    };
    final ox = cp + (s.index % 4) * cell, oy = cp + (s.index ~/ 4) * cell;
    for (var y = 0; y < cell; y++) {
      page.fillRange((oy + y) * size + ox, (oy + y) * size + ox + cell, c);
    }
  }

  final joints = <MonsterJoint>[
    for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
  ];
  final pieces = <MonsterPiece>[];
  final loose = <_Loose>[];
  final (eu, ev) = _sw(_Sw.eye);
  Mesh mesh(_Geo g, _At at, Vector3 origin) {
    final n = g.p.length ~/ 3;
    final pos = Float32List(n * 3), nor = Float32List(n * 3);
    final col = Uint32List(n);
    for (var i = 0; i < n; i++) {
      final p =
          at.point(_v(g.p[i * 3], g.p[i * 3 + 1], g.p[i * 3 + 2])) - origin;
      final nn = at.dir(_v(g.n[i * 3], g.n[i * 3 + 1], g.n[i * 3 + 2]))
        ..normalize();
      pos[i * 3] = p.x;
      pos[i * 3 + 1] = p.y;
      pos[i * 3 + 2] = p.z;
      nor[i * 3] = nn.x;
      nor[i * 3 + 1] = nn.y;
      nor[i * 3 + 2] = nn.z;
      // (Its headlamps are on: full brightness whichever way they face.)
      final lit = g.uv[i * 2] == eu && g.uv[i * 2 + 1] == ev;
      final shade = lit ? 255 : (facetShade(nn).clamp(0.0, 1.0) * 255).round();
      col[i] = 0xFF000000 | (shade << 16) | (shade << 8) | shade;
    }
    return Mesh(
      positions: pos,
      normals: nor,
      uvs: Float32List.fromList(g.uv),
      indices: Uint32List.fromList(g.idx),
      colors: col,
    );
  }

  for (final it in items) {
    final (lo, hi) = it.geo.box;
    final joint = 'p_${it.name}';
    final origin = it.at.point((lo + hi) / 2.0);
    joints.add(MonsterJoint(joint, it.joint, origin));
    final own = mesh(it.geo, it.at, origin);
    pieces.add(MonsterPiece(it.name, joint, own));
    final corners = <Vector3>[];
    final seen = <(int, int, int)>{};
    void corner(Mesh m) {
      final p = m.positions;
      for (var i = 0; i + 2 < p.length; i += 3) {
        if (seen.add((
          (p[i] * 500).round(),
          (p[i + 1] * 500).round(),
          (p[i + 2] * 500).round(),
        ))) {
          corners.add(_v(p[i], p[i + 1], p[i + 2]));
        }
      }
    }

    corner(own);
    if (it.glass case final g?) {
      final clear = mesh(g, it.at, origin);
      corner(clear);
      pieces.add(MonsterPiece('${it.name}_glass', joint, clear, clear: true));
    }
    loose.add(_Loose(joint, it, origin, corners, it.axle ?? _thinnest(own)));
  }

  final clips = <MonsterClip>[
    for (final mv in junkCatMoves) _bake(rig, mv, loose),
  ];

  Vector3 from(String joint, double x, double y, double z) =>
      _v(x, y, z) - rig.bind[joint]!;
  final model = MonsterModel(
    design: d,
    look: look,
    joints: joints,
    pieces: pieces,
    page: page,
    pageSize: size,
    clips: clips,
    attach: [
      MonsterAttach('core', 'chest', from('chest', 0, 2.8, 0.3)),
      MonsterAttach('chest', 'chest', from('chest', 0, 2.7, 1.8)),
      MonsterAttach('hips', 'body', from('body', 0, 2.8, -1.6)),
      MonsterAttach('back', 'chest', from('chest', 0, 3.75, 0)),
      MonsterAttach('head', 'head', from('head', 0, 3.3, 2.9)),
      MonsterAttach('head_top', 'head', from('head', 0, 4.8, 2.8)),
      MonsterAttach('mouth', 'head', from('head', 0, 2.95, 3.6)),
      MonsterAttach('castPoint', 'head', from('head', 0, 3.0, 4.2)),
      MonsterAttach('feet', 'root', Vector3.zero()),
      MonsterAttach('paw_L', 'pawF_L', from('pawF_L', 1.0, 0.15, 2.2)),
      MonsterAttach('paw_R', 'pawF_R', from('pawF_R', -1.0, 0.15, 2.2)),
      MonsterAttach(
        'tail_tip',
        'tail_$junkCatTailLinks',
        from('tail_$junkCatTailLinks', 0, 2.85, -7.0),
      ),
    ],
    facts: {},
  );
  final (lo, hi) = model.bounds;
  model.facts.addAll({
    'rig': 'junkCat',
    'height': hi.y,
    'width': hi.x - lo.x,
    'length': hi.z - lo.z,
    'sizeClass': 'large',
    // (What its death lets go, all of it: a game can also drop them one
    // by one.)
    'loosePieces': [for (final l in loose) l.joint],
    // (What a game can knock off it part by part.)
    'parts': [
      for (final (id, label, at) in _parts)
        {
          'id': id,
          'label': label,
          'at': at,
          'pieces': [
            for (final l in loose)
              if (_partOf(l.item.joint) == id) l.joint,
          ],
        },
    ],
  });
  return model;
}

/// The way [m] is thinnest: square to the most of its surface.
Vector3 _thinnest(Mesh m) {
  Vector3 at(int i) =>
      _v(m.positions[i * 3], m.positions[i * 3 + 1], m.positions[i * 3 + 2]);
  final ways = <Vector3>[
    for (var i = 0; i + 2 < m.indices.length; i += 3)
      if ((at(m.indices[i + 1]) - at(m.indices[i])).cross(
            at(m.indices[i + 2]) - at(m.indices[i]),
          )
          case final n when n.length > 1e-6)
        n.normalized(),
    // (And every way round, for what has no flat side: claws, a coil.)
    for (var i = 0; i < 80; i++)
      () {
        final y = 1 - (i + 0.5) / 80, a = i * 2.399963;
        final r = math.sqrt(1 - y * y);
        return _v(math.cos(a) * r, y, math.sin(a) * r);
      }(),
  ];
  var best = Vector3(0, 1, 0), least = double.infinity;
  for (final w in ways) {
    var lo = double.infinity, hi = -double.infinity;
    for (var i = 0; i < m.positions.length ~/ 3; i++) {
      final k = at(i).dot(w);
      lo = math.min(lo, k);
      hi = math.max(hi, k);
    }
    if (hi - lo < least - 1e-6) {
      least = hi - lo;
      best = w;
    }
  }
  return best;
}

/// The parts a game can damage: (id, label, the attach point to aim at).
const _parts = <(String, String, String)>[
  ('head', 'Head', 'head'),
  ('chest', 'Chest and shoulders', 'chest'),
  ('hips', 'Hips and back', 'hips'),
  ('tail', 'Tail', 'tail_tip'),
  ('front_L', 'Left front leg', 'paw_L'),
  ('front_R', 'Right front leg', 'paw_R'),
  ('hind_L', 'Left hind leg', 'hips'),
  ('hind_R', 'Right hind leg', 'hips'),
];

String _partOf(String joint) {
  if (joint == 'head' || joint == 'jaw' || joint == 'neck') return 'head';
  if (joint.startsWith('tail')) return 'tail';
  if (joint == 'body') return 'hips';
  for (final s in ['L', 'R']) {
    if (['shoulder_$s', 'elbow_$s', 'wrist_$s', 'pawF_$s'].contains(joint)) {
      return 'front_$s';
    }
    if (['hip_$s', 'knee_$s', 'hock_$s', 'pawH_$s'].contains(joint)) {
      return 'hind_$s';
    }
  }
  return 'chest';
}

/// What each of its slots starts as.
const junkCatSlotStarts = <String, String>{
  'ears': 'plate',
  'tail': 'springs',
  'wear': 'scratched',
};

const junkCatPaint = 0xFF5B2F8E;
const junkCatPaint2 = 0xFFB4DC2C;
const junkCatPaint3 = 0xFFF0876A;
const junkCatEyes = 0xFFFFC23A;

/// Where part [l] is held in frame [f], and turned how.
(Vector3, Quaternion) _held(JunkCatRig rig, _Loose l, CatFrame f) {
  final j = l.item.joint;
  var turn = f.turn[j]!;
  var at = f.at[j]! + quatTurn(turn, l.rest - rig.bind[j]!);
  if (l.item.share case (final other, final w)?) {
    final t2 = f.turn[other]!;
    final at2 = f.at[other]! + quatTurn(t2, l.rest - rig.bind[other]!);
    at = at + (at2 - at) * w;
    turn = quatSlerp(turn, t2, w);
  }
  return (at, turn);
}

/// Pose [p] with its body brought down until every paw on the ground
/// reaches it, and up until nothing that hangs from it is under the
/// ground.
CatFrame _settled(JunkCatRig rig, CatPose p, List<_Loose> loose) {
  var f = rig.frame(p);
  for (var k = 0; k < 30 && f.short > 0.0005; k++) {
    p.body.y -= f.short * 1.1 + 0.001;
    f = rig.frame(p);
  }
  for (var k = 0; k < 4; k++) {
    var y = double.infinity;
    for (final l in loose) {
      final (at, turn) = _held(rig, l, f);
      if (l.item.joint.startsWith('paw')) continue;
      if (at.y < 1.5) y = math.min(y, at.y + l.low(turn));
    }
    if (y >= 0.01) break;
    p.body.y += 0.01 - y;
    f = rig.frame(p);
  }
  return f;
}

const _gravity = 9.8;

/// How a part falls: let go at [go] from [p0] turned [t0], thrown up a
/// little, it drops, bounces twice and lies at [p1] turned [t1]. A round
/// one lands on its rim, rolls on to there and tips over.
class _Fall {
  _Fall(this.l, this.go, this.p0, this.t0, this.up);
  final _Loose l;
  final double go, up;
  final Vector3 p0;
  final Quaternion t0;

  /// Lying: where its middle is and how it is turned.
  Vector3 p1 = Vector3.zero();
  Quaternion t1 = Quaternion.identity();

  /// Round ones: where they first touch down, on their rim turned [rim],
  /// the way they roll and for how long.
  Vector3? touch;
  Quaternion rim = Quaternion.identity();
  Vector3 way = Vector3(0, 0, 1);
  double roll = 0;

  double get _drop => math.max(0.0, p0.y - (touch ?? p1).y);
  double get _hit => math.sqrt(up * up + 2 * _gravity * _drop);
  double get _fly => (up + _hit) / _gravity;
  double get _b1 => 2 * 0.34 * _hit / _gravity;
  double get _b2 => 2 * 0.12 * _hit / _gravity;

  static const _tip = 0.5;

  /// How long from being let go to lying still.
  double get lasts =>
      _fly + _b1 + _b2 + (touch == null ? 0 : math.max(0, roll - _b1) + _tip);

  /// Its middle and its turn [s] seconds after it is let go.
  (Vector3, Quaternion) at(double s) {
    final land = touch ?? p1, flat = touch == null ? t1 : rim;
    final double h;
    var x = s;
    if (x < _fly) {
      h = _drop + up * x - _gravity * x * x / 2;
    } else if ((x -= _fly) < _b1) {
      h = 0.34 * _hit * x - _gravity * x * x / 2;
    } else if ((x -= _b1) < _b2) {
      h = 0.12 * _hit * x - _gravity * x * x / 2;
    } else {
      h = 0;
    }
    if (touch == null) {
      final all = _fly + _b1 + _b2;
      final k = (s / all).clamp(0.0, 1.0);
      final on = 1 - (1 - k) * (1 - k);
      final pos = p0 + (p1 - p0) * on;
      final spun = (s / (_fly + _b1)).clamp(0.0, 1.0);
      final turn = quatSlerp(t0, t1, spun * (2 - spun));
      // (Never under the ground, and riding on whichever corner is
      // lowest as it turns over.)
      pos.y = math.max(land.y + math.max(0.0, h), 0.01 - l.low(turn));
      return (pos, turn);
    }
    final r = l.item.radius;
    if (s < _fly) {
      final k = s / _fly;
      final pos = p0 + (land - p0) * k;
      final turn = quatSlerp(t0, flat, k * (2 - k));
      pos.y = math.max(land.y + h, 0.01 - l.low(turn));
      return (pos, turn);
    }
    // Rolling, slower and slower, then over on its side.
    final whole = lasts - _fly - _tip;
    final k = ((s - _fly) / whole).clamp(0.0, 1.0);
    final far = (p1 - land)..y = 0;
    final gone = far.length * (1 - (1 - k) * (1 - k));
    final axle = quatTurn(flat, l.thin);
    // (The way it turns as it goes [way]: its top forward.)
    final spin = Vector3(0, 1, 0).cross(way).dot(axle) > 0 ? 1.0 : -1.0;
    final rolled = Quaternion.axisAngle(axle * spin, gone / r) * flat;
    final over = ((s - _fly - whole) / _tip).clamp(0.0, 1.0);
    final turn = (Quaternion.axisAngle(way, over * over * math.pi / 2) * rolled)
      ..normalize();
    final pos = land + way * gone;
    pos.y = 0.01 - l.low(turn) + math.max(0.0, h);
    return (pos, turn);
  }
}

/// When part [l] is let go: the tail from its tip, the ears and
/// whiskers, the plates and legs in any order, the frame, the head last.
double _goes(_Loose l, int k) {
  final n = l.item.name, j = l.item.joint;
  if (n == 'tail_tip') return 0.5;
  if (j.startsWith('tail')) {
    return 0.56 + 0.07 * (junkCatTailLinks - int.parse(j.substring(5)));
  }
  if (n.startsWith('whisker')) return 0.7 + 0.35 * _hash(k, 1);
  if (n.startsWith('frame') || n.startsWith('neck')) {
    return 1.8 + 0.15 * _hash(k, 1);
  }
  if (j == 'head' || j == 'jaw') return 1.75 + 0.35 * _hash(k, 1);
  return 0.7 + 1.0 * _hash(k, 1);
}

/// Every part's fall, laid out so that no two end up in each other and
/// nothing rolls through what lies there.
List<_Fall> _falls(JunkCatRig rig, JunkCatMove mv, List<_Loose> loose) {
  final out = <_Fall>[];
  // (The ground taken so far: x and z from and to.)
  final taken = <(double, double, double, double)>[];
  bool free((double, double, double, double) b) {
    for (final o in taken) {
      if (b.$1 < o.$2 && o.$1 < b.$2 && b.$3 < o.$4 && o.$3 < b.$4) {
        return false;
      }
    }
    return true;
  }

  final order = [for (var k = 0; k < loose.length; k++) k];
  // (What rolls first, then the biggest.)
  double span(_Loose l) => l.corners.fold(0.0, (m, c) => math.max(m, c.length));
  order.sort((a, b) {
    final ra = loose[a].item.axle != null, rb = loose[b].item.axle != null;
    if (ra != rb) return ra ? -1 : 1;
    final c = span(loose[b]).compareTo(span(loose[a]));
    return c != 0 ? c : a.compareTo(b);
  });
  const gap = 0.04;
  for (final k in order) {
    final l = loose[k];
    final go = _goes(l, k);
    final f = _settled(rig, mv.pose(go), loose);
    final (p0, t0) = _held(rig, l, f);
    final fall = _Fall(l, go, p0, t0, 0.7 + 1.6 * _hash(k, 2));
    final out0 = Vector3(p0.x, 0, p0.z * 0.7);
    var toward = math.atan2(out0.x, out0.z);
    if (out0.length < 0.25) toward = _hash(k, 3) * math.pi * 2;
    toward += (_hash(k, 4) - 0.5) * 0.9;
    final round = l.item.axle != null;
    final thin = quatTurn(t0, l.thin);
    if (!round) {
      final flat = _arc(thin, Vector3(0, thin.y >= 0 ? 1 : -1, 0)) * t0;
      fall.t1 =
          Quaternion.axisAngle(Vector3(0, 1, 0), (_hash(k, 6) - 0.5) * 2.2) *
                flat
            ..normalize();
    }
    // (Out from under it, as near as there is room.)
    search:
    for (var far = 0.35 + 0.9 * _hash(k, 5); ; far += 0.12) {
      for (final side in const [0.0, 0.3, -0.3, 0.6, -0.6, 0.95, -0.95]) {
        final a = toward + side;
        final way = Vector3(math.sin(a), 0, math.cos(a));
        if (round) {
          // (Its axle level, square to the way it goes.)
          var level = Vector3(way.z, 0, -way.x);
          if (level.dot(thin) < 0) level = -level;
          fall
            ..way = way
            ..rim = ((_arc(thin, level) * t0)..normalize());
          final r = l.item.radius;
          final touch = p0 + way * (0.4 * far);
          touch.y = 0.01 - l.low(fall.rim);
          final roll = 1.0 + 1.7 * _hash(k, 7) + far * 0.6;
          final end = touch + way * roll;
          fall
            ..touch = touch
            ..roll = 0.7 + 0.35 * roll
            ..p1 = end;
          // (Rolled out, then over: it lies beside where it stopped,
          // still turning about its middle.)
          final boxes = <(double, double, double, double)>[
            for (var s = 0.0; s < roll; s += r * 0.6)
              () {
                final c = touch + way * s;
                final w = r * way.x.abs() + 0.2, d = r * way.z.abs() + 0.2;
                return (c.x - w, c.x + w, c.z - d, c.z + d);
              }(),
            (
              end.x - r * 1.1 - gap,
              end.x + r * 1.1 + gap,
              end.z - r * 1.1 - gap,
              end.z + r * 1.1 + gap,
            ),
          ];
          if (!boxes.every(free)) continue;
          taken.addAll(boxes);
          fall.t1 = fall.at(100).$2;
          break search;
        }
        final c = p0 + way * far;
        var x0 = double.infinity, x1 = -double.infinity;
        var z0 = double.infinity, z1 = -double.infinity;
        for (final p in l.corners) {
          final v = quatTurn(fall.t1, p);
          x0 = math.min(x0, v.x);
          x1 = math.max(x1, v.x);
          z0 = math.min(z0, v.z);
          z1 = math.max(z1, v.z);
        }
        final box = (
          c.x + x0 - gap,
          c.x + x1 + gap,
          c.z + z0 - gap,
          c.z + z1 + gap,
        );
        if (!free(box)) continue;
        taken.add(box);
        fall.p1 = Vector3(c.x, 0.01 - l.low(fall.t1), c.z);
        break search;
      }
    }
    out.add(fall);
  }
  return out;
}

MonsterClip _bake(JunkCatRig rig, JunkCatMove mv, List<_Loose> loose) {
  final n = (mv.duration * monsterClipFps).ceil();
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{
    for (final j in rig.joints) j: Float32List((n + 1) * 4),
  };
  final place = Float32List((n + 1) * 3);
  // (Its hips move over its planted paws, and its shoulder blades up
  // and down, in every move.)
  const moving = ['body', 'blade_L', 'blade_R'];
  final places = <String, Float32List>{
    for (final j in moving) j: Float32List((n + 1) * 3),
  };
  final prev = <String, Quaternion>{};
  void turnKey(String j, int i, Quaternion q) {
    final p = prev[j];
    if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
      q.setValues(-q.x, -q.y, -q.z, -q.w);
    }
    prev[j] = q;
    rot[j]!
      ..[i * 4] = q.x
      ..[i * 4 + 1] = q.y
      ..[i * 4 + 2] = q.z
      ..[i * 4 + 3] = q.w;
  }

  void placeKey(String j, int i, Vector3 v) => places[j]!
    ..[i * 3] = v.x
    ..[i * 3 + 1] = v.y
    ..[i * 3 + 2] = v.z;

  final drop = <_Loose, _Fall>{
    if (mv.id == 'ko')
      for (final f in _falls(rig, mv, loose)) f.l: f,
  };
  for (final l in loose) {
    if (l.item.share != null || drop.containsKey(l)) {
      rot[l.joint] = Float32List((n + 1) * 4);
      places[l.joint] = Float32List((n + 1) * 3);
    }
  }
  for (var i = 0; i <= n; i++) {
    final t = math.min(mv.duration, i / monsterClipFps);
    times[i] = t;
    // (A loop's last key is its first.)
    final pose = mv.pose(mv.loop && i == n ? 0 : t);
    final f = _settled(rig, pose, loose);
    place[i * 3] = pose.root.x;
    place[i * 3 + 1] = pose.root.y;
    place[i * 3 + 2] = pose.root.z;
    final turns = rig.local(f);
    for (final j in rig.joints) {
      turnKey(j, i, turns[j]!);
    }
    for (final j in moving) {
      final up = rig.parent[j]!;
      placeKey(j, i, quatTurn(f.turn[up]!.conjugated(), f.at[j]! - f.at[up]!));
    }
    for (final l in loose) {
      if (!places.containsKey(l.joint)) continue;
      final fall = drop[l];
      final (at, turn) = fall != null && t > fall.go
          ? fall.at(t - fall.go)
          : _held(rig, l, f);
      final inv = f.turn[l.item.joint]!.conjugated();
      placeKey(l.joint, i, quatTurn(inv, at - f.at[l.item.joint]!));
      turnKey(l.joint, i, (inv * turn)..normalize());
    }
  }
  return MonsterClip(
    id: mv.id,
    label: mv.label,
    duration: mv.duration,
    loop: mv.loop,
    group: mv.group,
    times: times,
    rotations: rot,
    rootPlace: place,
    events: mv.events,
    rootOffset: mv.rootOffset,
    rootSpeed: mv.rootSpeed,
    places: places,
  );
}
