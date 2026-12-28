/// Builds the junkyard dog: every part of it a car part doing a job that
/// suits its shape (doors for ribs, a wing and a wheel for a shoulder, a
/// quarter panel and a wheel for a haunch, coil-over shocks in its legs,
/// a tyre for a collar, door mirrors for ears, an exhaust for a tail),
/// built round an engine. Every one is a piece of its own on a joint of
/// its own, so its death can take all of it apart: each part is let go,
/// falls, bounces, rolls or skids and comes to rest on the ground.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart'
    show CarDesign, CarKit, CarModel, buildCarModel;
import 'package:character_kit/facet.dart' show FacetLook, facetShade;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../junk_ape/rig.dart' show ApeFrame, quatSlerp, quatTurn;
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

/// A place, a turn and a size for a shape: its own x, y and z turned to
/// [ex], [ey] and [ez], [s] times its size along each, at [pos].
class _At {
  _At(this.pos, this.ex, this.ey, this.ez, this.s);
  _At.plain()
    : pos = Vector3.zero(),
      ex = Vector3(1, 0, 0),
      ey = Vector3(0, 1, 0),
      ez = Vector3(0, 0, 1),
      s = Vector3.all(1);
  final Vector3 pos, ex, ey, ez, s;

  Vector3 point(Vector3 v) =>
      pos + ex * (v.x * s.x) + ey * (v.y * s.y) + ez * (v.z * s.z);

  /// Which way a face that faces [n] ends up facing.
  Vector3 facing(Vector3 n) =>
      (ex * (n.x / s.x) + ey * (n.y / s.y) + ez * (n.z / s.z))..normalize();
}

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

Vector3 _square(Vector3 v, Vector3 to) => (v - to * v.dot(to))..normalize();

/// A car part (as it lies on the car: its nose +x, its roof +y, its
/// right side +z) at [pos], its nose end pointing [nose], its top as
/// near [up] as that allows; [long], [tall] and [wide] times its size.
_At _car(
  Vector3 pos,
  Vector3 nose,
  Vector3 up,
  double long,
  double tall,
  double wide,
) {
  final ex = nose.normalized(), ey = _square(up, ex);
  return _At(pos, ex, ey, ex.cross(ey), _v(long, tall, wide));
}

/// A shape made facing +z with its top +y, at [pos], facing [f], its top
/// as near [u] as that allows.
_At _facing(Vector3 pos, Vector3 f, Vector3 u, [double s = 1]) {
  final ez = f.normalized(), ey = _square(u, ez);
  return _At(pos, ey.cross(ez), ey, ez, Vector3.all(s));
}

// --------------------------------------------------------------- paint

/// The swatches of the page's own corner (the car pages fill the other
/// three); the last three are the paints, flat.
enum _Sw {
  frame,
  rubber,
  chrome,
  steel,
  cone,
  coneBand,
  glass,
  glow,
  burnt,
  tooth,
  paint,
  paint2,
  paint3,
}

const _swatchColors = <_Sw, int>{
  _Sw.frame: 0xFF2C2F35,
  _Sw.rubber: 0xFF1D1D21,
  _Sw.chrome: 0xFFC9CED6,
  _Sw.steel: 0xFF7E848C,
  _Sw.cone: 0xFFE8752A,
  _Sw.coneBand: 0xFFF2F0E8,
  _Sw.glass: 0xFF9FB8C8,
  _Sw.glow: 0xFFFFC23A,
  _Sw.burnt: 0xFF5A4A44,
  _Sw.tooth: 0xFFF4F1E4,
};

(double, double) _sw(_Sw s) =>
    (0.5 + (s.index % 4 + 0.5) / 8, 0.5 + (s.index ~/ 4 + 0.5) / 8);

// -------------------------------------------------------- simple shapes

/// A faceted shape lofted through [rings] (each a middle, a half width
/// and a half height), closed at both ends: the frame.
_Geo _loft(
  List<(Vector3, double, double)> rings, {
  double chamfer = 0.32,
  _Sw sw = _Sw.frame,
}) {
  final g = _Geo(), at = _sw(sw);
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

/// A rod from [a] to [b], [r] thick at one end and [r2] at the other.
_Geo _bar(Vector3 a, Vector3 b, double r, _Sw sw, {double? r2, int k = 6}) {
  final g = _Geo(), at = _sw(sw);
  final t = (b - a)..normalize();
  final u = _square(t.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0), t);
  final w = t.cross(u);
  final mid = (a + b) / 2.0;
  Vector3 rim(Vector3 c, double rr, int i) {
    final ang = (i + 0.5) * math.pi * 2 / k;
    return c + (u * math.cos(ang) + w * math.sin(ang)) * rr;
  }

  final e = r2 ?? r;
  for (var i = 0; i < k; i++) {
    g.face(
      [rim(a, r, i), rim(a, r, i + 1), rim(b, e, i + 1), rim(b, e, i)],
      mid,
      at,
    );
  }
  g.face([for (var i = 0; i < k; i++) rim(a, r, i)], mid, at);
  if (e > 1e-4) g.face([for (var i = 0; i < k; i++) rim(b, e, i)], mid, at);
  return g;
}

/// [parts] as one shape.
_Geo _join(List<_Geo> parts) {
  final g = _Geo();
  for (final o in parts) {
    final first = g.p.length ~/ 3;
    g.p.addAll(o.p);
    g.n.addAll(o.n);
    g.uv.addAll(o.uv);
    g.idx.addAll([for (final i in o.idx) first + i]);
  }
  return g;
}

/// A box from [lo] to [hi].
_Geo _box(Vector3 lo, Vector3 hi, _Sw sw) {
  final g = _Geo(), mid = (lo + hi) / 2.0;
  Vector3 c(int i) => _v(
    i & 1 == 0 ? lo.x : hi.x,
    i & 2 == 0 ? lo.y : hi.y,
    i & 4 == 0 ? lo.z : hi.z,
  );
  for (final f in const [
    [0, 1, 3, 2],
    [4, 5, 7, 6],
    [0, 1, 5, 4],
    [2, 3, 7, 6],
    [0, 2, 6, 4],
    [1, 3, 7, 5],
  ]) {
    g.face([for (final i in f) c(i)], mid, _sw(sw));
  }
  return g;
}

/// A coil spring from [a] to [b], [r] round, of wire [wire] thick, with
/// [turns] turns.
_Geo _spring(Vector3 a, Vector3 b, double r, double wire, int turns, _Sw sw) {
  final g = _Geo(), at = _sw(sw);
  final t = (b - a)..normalize();
  final u = _square(t.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0), t);
  final w = t.cross(u);
  const k = 6;
  final n = turns * k;
  Vector3 out(int i) {
    final ang = i * math.pi * 2 / k;
    return u * math.cos(ang) + w * math.sin(ang);
  }

  Vector3 mid(int i) => a + (b - a) * (i / n) + out(i) * r;
  List<Vector3> ring(int i) => [
    mid(i) + out(i) * wire,
    mid(i) + t * (wire * 0.9) - out(i) * (wire * 0.6),
    mid(i) - t * (wire * 0.9) - out(i) * (wire * 0.6),
  ];
  for (var i = 0; i < n; i++) {
    final p = ring(i), q = ring(i + 1), c = (mid(i) + mid(i + 1)) / 2.0;
    for (var j = 0; j < 3; j++) {
      final m = (j + 1) % 3;
      g.face([p[j], p[m], q[m], q[j]], c, at);
    }
  }
  return g;
}

/// A coil-over shock from [a] to [b]: a steel damper in a painted
/// spring, a plate at each end.
_Geo _shock(Vector3 a, Vector3 b, double r, _Sw paint) {
  final d = b - a;
  return _join([
    _bar(a, b, r * 0.42, _Sw.chrome, k: 5),
    _bar(a, a + d * 0.12, r * 1.15, _Sw.frame),
    _bar(a + d * 0.88, b, r * 1.15, _Sw.frame),
    _spring(a + d * 0.14, a + d * 0.86, r * 0.82, r * 0.26, 4, paint),
  ]);
}

/// A tyre, its middle at the origin, its axle along z, [r] round, [w]
/// wide, its hole [hole] round.
_Geo _tyre(double r, double w, double hole) {
  final g = _Geo();
  const k = 12;
  Vector3 at(double z, double rr, int i) {
    final a = i * math.pi * 2 / k;
    return Vector3(math.cos(a) * rr, math.sin(a) * rr, z);
  }

  for (var i = 0; i < k; i++) {
    final c = (at(0, (r + hole) / 2, i) + at(0, (r + hole) / 2, i + 1)) / 2.0;
    final h = w / 2, s = w * 0.32, e = r * 0.92;
    void f(double z0, double r0, double z1, double r1, _Sw sw) => g.face(
      [at(z0, r0, i), at(z0, r0, i + 1), at(z1, r1, i + 1), at(z1, r1, i)],
      c,
      _sw(sw),
    );
    f(-s, r, s, r, _Sw.rubber);
    f(s, r, h, e, _Sw.frame);
    f(-s, r, -h, e, _Sw.frame);
    f(h, e, h, hole, _Sw.rubber);
    f(-h, e, -h, hole, _Sw.rubber);
    f(-h, hole, h, hole, _Sw.frame);
  }
  return g;
}

/// A traffic cone standing on the origin, [h] tall.
_Geo _cone(double h) {
  final g = _Geo();
  const k = 6, foot = 0.2, r0 = 0.15, r1 = 0.035;
  final mid = Vector3(0, h / 2, 0);
  final c = _sw(_Sw.cone), band = _sw(_Sw.coneBand);
  g.face(
    [
      _v(-foot, 0, -foot),
      _v(foot, 0, -foot),
      _v(foot, 0, foot),
      _v(-foot, 0, foot),
    ],
    mid,
    c,
  );
  g.face(
    [
      _v(-foot, 0.04, -foot),
      _v(foot, 0.04, -foot),
      _v(foot, 0.04, foot),
      _v(-foot, 0.04, foot),
    ],
    Vector3(0, -1, 0),
    c,
  );
  Vector3 at(double f, int i) {
    final a = i * math.pi * 2 / k, r = r0 + (r1 - r0) * f;
    return Vector3(math.cos(a) * r, 0.04 + (h - 0.04) * f, math.sin(a) * r);
  }

  const cuts = [0.0, 0.3, 0.45, 0.6, 0.75, 1.0];
  for (var b = 0; b + 1 < cuts.length; b++) {
    for (var i = 0; i < k; i++) {
      g.face(
        [
          at(cuts[b], i),
          at(cuts[b], i + 1),
          at(cuts[b + 1], i + 1),
          at(cuts[b + 1], i),
        ],
        mid,
        b.isOdd ? band : c,
      );
    }
  }
  g.face([for (var i = 0; i < k; i++) at(1, i)], mid, c);
  return g;
}

// ------------------------------------------------------------ car parts

/// What each kind of part is made of: the car pieces whose names start
/// so. As it lies on the car (its nose +x, its roof +y, its right side
/// +z): a right door's outside faces +z, a bonnet's top +y, a front
/// bumper +x, a wheel's axle runs along z.
const _kinds = <String, List<String>>{
  'doorL': ['door.left', 'glass.door.left'],
  'doorR': ['door.right', 'glass.door.right'],
  'bonnet': ['bonnet'],
  'wingL': ['wing.left'],
  'wingR': ['wing.right'],
  'quarterL': ['quarter.left'],
  'quarterR': ['quarter.right'],
  'bumper': ['bumper.front'],
  'tail': ['panel.rear', 'light.tail', 'lens.tail'],
  'mirrorL': ['mirror.left'],
  'mirrorR': ['mirror.right'],
  'wheel': ['wheel.front.right'],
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
      if (kind.startsWith('wing') || kind.startsWith('quarter')) {
        // (These are bare skins on the car: given a dark inside, for when
        // they come off.)
        final n = g.p.length ~/ 3;
        final (u, v) = _sw(_Sw.frame);
        g.p.addAll(g.p.sublist(first * 3));
        g.n.addAll([for (final x in g.n.sublist(first * 3)) -x]);
        for (var i = first; i < n; i++) {
          g.uv.addAll([u, v]);
        }
        for (var i = 0; i + 2 < m.indices.length; i += 3) {
          g.idx.addAll([
            n + m.indices[i],
            n + m.indices[i + 2],
            n + m.indices[i + 1],
          ]);
        }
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

// --------------------------------------------------------------- layout

/// One part of the dog: [geo] (and [glass]) placed by [at], on body joint
/// [joint].
class _Item {
  _Item(
    this.name,
    this.joint,
    this.geo,
    this.at, {
    required double go,
    this.glass,
    this.lit,
    this.share,
    this.axle,
    this.push = 1,
    this.pop = 1,
    this.face,
  }) : go = go < 0.7 ? go : 0.7 + (go - 0.7) * 1.5;
  final String name, joint;
  final _Geo geo;
  final _Geo? glass;
  final _At at;

  /// When its death lets it go (seconds): the small loose ends first,
  /// then, slower, what holds it up.
  final double go;

  /// What of it glows: drawn at full brightness whichever way it faces.
  final _Geo? lit;

  /// The other body joint it also goes with, and by how much (0 to 1).
  final (String, double)? share;

  /// A wheel: the way its axle points, and how round it is. It rolls
  /// away, slows and tips over.
  final (Vector3, double)? axle;

  /// A panel: the way its painted side faces.
  final Vector3? face;

  /// How hard it is thrown out and up when it lets go (1: as most are).
  final double push, pop;
}

/// Everything it is made of, where it stands at rest.
List<_Item> _layout(_Bin bin, String Function(String slot) opt) {
  final out = <_Item>[];
  const one = 0, two = 1, three = 2;
  final y = _v(0, 1, 0), z = _v(0, 0, 1);
  void part(
    String name,
    String joint,
    String kind,
    int paint,
    _At at,
    double go, {
    (String, double)? share,
    (Vector3, double)? axle,
    double push = 1,
    double pop = 1,
  }) {
    final (solid, glass) = bin.part(kind, paint);
    out.add(
      _Item(
        name,
        joint,
        solid,
        at,
        go: go,
        glass: glass.isEmpty ? null : glass,
        share: share,
        axle: axle,
        push: push,
        pop: pop,
        face: switch (kind) {
          'bonnet' => at.ey,
          'doorR' || 'wingR' || 'quarterR' => at.ez,
          'doorL' || 'wingL' || 'quarterL' => -at.ez,
          _ => null,
        },
      ),
    );
  }

  void made(
    String name,
    String joint,
    _Geo g,
    double go, {
    _At? at,
    _Geo? lit,
    (String, double)? share,
    (Vector3, double)? axle,
    double push = 1,
    double pop = 1,
  }) => out.add(
    _Item(
      name,
      joint,
      g,
      at ?? _At.plain(),
      go: go,
      lit: lit,
      share: share,
      axle: axle,
      push: push,
      pop: pop,
    ),
  );

  // The engine in its chest: a block, a painted rocker cover, a sump, a
  // pulley at the front and an exhaust manifold a side.
  made(
    'engine',
    'chest',
    _join([
      _box(_v(-0.12, 0.66, -0.06), _v(0.12, 0.92, 0.36), _Sw.steel),
      _box(_v(-0.085, 0.92, -0.04), _v(0.085, 0.98, 0.34), _Sw.paint2),
      _box(_v(-0.09, 0.58, 0.04), _v(0.09, 0.66, 0.32), _Sw.frame),
      _bar(_v(0, 0.74, 0.36), _v(0, 0.74, 0.4), 0.09, _Sw.frame, k: 8),
      _bar(_v(0, 0.74, 0.4), _v(0, 0.74, 0.41), 0.045, _Sw.chrome),
      for (final sx in [1.0, -1.0])
        for (final zz in [0.02, 0.13, 0.24])
          _bar(
            _v(sx * 0.11, 0.93, zz),
            _v(sx * 0.128, 0.82, zz - 0.03),
            0.024,
            _Sw.burnt,
            k: 4,
          ),
    ]),
    1.2,
    push: 0.1,
    pop: 0,
  );
  // The waist: a prop shaft in a big spring, nothing round it.
  made(
    'prop_shaft',
    'body',
    _join([_bar(_v(0, 0.83, 0.02), _v(0, 0.82, -0.62), 0.05, _Sw.steel)]),
    1.5,
    share: ('chest', 0.5),
    push: 0.4,
  );
  made(
    'tank',
    'body',
    _loft([
      (_v(0, 0.82, -0.3), 0.08, 0.075),
      (_v(0, 0.82, -0.37), 0.13, 0.125),
      (_v(0, 0.82, -0.55), 0.13, 0.12),
      (_v(0, 0.83, -0.62), 0.1, 0.08),
    ], sw: _Sw.steel),
    1.44,
    push: 0.3,
    pop: 0,
  );
  // (A silencer slung under it: the tuck of its belly.)
  made(
    'silencer',
    'body',
    _join([
      _bar(_v(0, 0.66, 0.02), _v(0, 0.71, -0.06), 0.03, _Sw.burnt),
      _bar(_v(0, 0.705, -0.05), _v(0, 0.735, -0.3), 0.075, _Sw.steel, k: 8),
      _bar(_v(0, 0.735, -0.3), _v(0, 0.75, -0.37), 0.03, _Sw.burnt),
    ]),
    1.34,
    share: ('chest', 0.5),
  );
  made(
    'waist_spring',
    'body',
    _spring(_v(0, 0.83, -0.03), _v(0, 0.82, -0.31), 0.095, 0.022, 4, _Sw.paint),
    1.42,
    share: ('chest', 0.5),
    pop: 1.5,
  );

  // Down its back: a bonnet over the shoulders, a small one over the
  // waist, one over the hips; a tail panel, lamps and all, behind.
  part(
    'back_shoulders',
    'chest',
    'bonnet',
    one,
    _car(_v(0, 1.0, 0.19), _v(0, 0.16, 1), y, 0.62, 0.55, 0.34),
    1.12,
  );
  part(
    'back_waist',
    'body',
    'bonnet',
    three,
    _car(_v(0, 0.945, -0.15), _v(0, 0.06, 1), y, 0.4, 0.4, 0.2),
    1.3,
    share: ('chest', 0.5),
  );
  part(
    'back_hips',
    'body',
    'bonnet',
    one,
    _car(_v(0, 0.945, -0.47), _v(0, -0.02, -1), y, 0.58, 0.55, 0.27),
    1.36,
  );
  part(
    'tail_panel',
    'body',
    'tail',
    three,
    _car(_v(0, 0.86, -0.63), _v(0, -0.12, 1), y, 0.5, 0.42, 0.2),
    1.22,
  );
  // The breast: a bonnet stood on its nose, a bumper under it.
  part(
    'breast_top',
    'chest',
    'bonnet',
    one,
    _car(_v(0, 0.83, 0.425), _v(0, -1, -0.12), z, 0.4, 0.5, 0.26),
    0.9,
    push: 1.3,
  );
  part(
    'breast_low',
    'chest',
    'bumper',
    two,
    _car(_v(0, 0.655, 0.375), _v(0, -0.35, 1), y, 0.45, 0.5, 0.2),
    0.98,
  );

  // The neck: a ribbed hose, with a tyre for a collar.
  final n0 = _v(0, 0.9, 0.34), n1 = _v(0, 1.22, 0.66);
  final nd = (n1 - n0).normalized();
  made(
    'neck',
    'neck',
    _join([
      _loft([
        for (final (i, r) in [0.12, 0.13, 0.1, 0.12, 0.09, 0.105, 0.08].indexed)
          (n0 + (n1 - n0) * (i / 6), r, r),
      ]),
      // (A hose clip.)
      _bar(
        n0 + (n1 - n0) * 0.74,
        n0 + (n1 - n0) * 0.8,
        0.114,
        _Sw.chrome,
        k: 8,
      ),
    ]),
    1.24,
    push: 0.5,
  );
  final collarAt = n0 + (n1 - n0) * 0.48;
  final tyre = _tyre(0.19, 0.1, 0.105);
  final cAt = _facing(collarAt, nd, y);
  made('collar', 'neck', tyre, 1.02, at: cAt, axle: (nd, 0.19), push: 1.1);
  if (opt('collar') == 'spiked') {
    for (var i = 0; i < 7; i++) {
      final a = (i - 3) * math.pi / 4.2 + math.pi / 2;
      final d = cAt.ex * math.cos(a) + cAt.ey * math.sin(a);
      made(
        'collar_cone_$i',
        'neck',
        _cone(0.62),
        0.55 + 0.07 * i,
        at: _facing(collarAt + d * 0.185, nd, d, 0.21),
        pop: 1.6,
      );
    }
  }

  // The head: a dark skull and a long muzzle, a bonnet for a crown and
  // another down the nose, wings for cheeks, headlamps under the brow,
  // an oil filter for a nose, a bumper for a jaw.
  final hc = _v(0, 1.23, 0.7);
  made(
    'skull',
    'head',
    _join([
      _loft([
        (_v(0, 1.23, 0.56), 0.085, 0.08),
        (_v(0, 1.24, 0.66), 0.115, 0.1),
        (_v(0, 1.23, 0.79), 0.095, 0.085),
        (_v(0, 1.2, 0.85), 0.07, 0.06),
        (_v(0, 1.187, 1.05), 0.055, 0.046),
      ]),
      for (final sx in [1.0, -1.0]) ...[
        _bar(
          _v(sx * 0.046, 1.165, 1.03),
          _v(sx * 0.05, 1.095, 1.045),
          0.016,
          _Sw.tooth,
          r2: 0,
          k: 4,
        ),
        for (final zz in [0.97, 0.915, 0.86])
          _bar(
            _v(sx * 0.052, 1.16, zz),
            _v(sx * 0.054, 1.115, zz),
            0.013,
            _Sw.tooth,
            r2: 0,
            k: 4,
          ),
      ],
    ]),
    1.16,
    push: 1.2,
  );
  part(
    'crown',
    'head',
    'bonnet',
    one,
    _car(_v(0, 1.335, 0.7), _v(0, -0.22, 1), y, 0.4, 0.4, 0.2),
    0.86,
    pop: 1.4,
  );
  part(
    'nose_bonnet',
    'head',
    'bonnet',
    two,
    _car(_v(0, 1.255, 0.95), _v(0, -0.2, 1), y, 0.4, 0.4, 0.115),
    1.06,
  );
  made(
    'nose',
    'head',
    _bar(_v(0, 1.21, 1.04), _v(0, 1.2, 1.105), 0.05, _Sw.rubber),
    0.7,
    push: 1.5,
  );
  made(
    'jaw',
    'jaw',
    _join([
      _loft([
        (_v(0, 1.15, 0.63), 0.06, 0.04),
        (_v(0, 1.11, 0.72), 0.07, 0.045),
        (_v(0, 1.085, 0.86), 0.06, 0.034),
        (_v(0, 1.08, 1.0), 0.048, 0.026),
      ]),
      for (final sx in [1.0, -1.0]) ...[
        _bar(
          _v(sx * 0.03, 1.1, 1.0),
          _v(sx * 0.034, 1.155, 1.012),
          0.014,
          _Sw.tooth,
          r2: 0,
          k: 4,
        ),
        for (final zz in [0.94, 0.885])
          _bar(
            _v(sx * 0.038, 1.1, zz),
            _v(sx * 0.04, 1.14, zz),
            0.011,
            _Sw.tooth,
            r2: 0,
            k: 4,
          ),
      ],
    ]),
    0.62,
  );
  part(
    'jaw_bumper',
    'jaw',
    'bumper',
    one,
    _car(_v(0, 1.06, 0.92), _v(0, -0.08, 1), y, 1.15, 0.24, 0.1),
    0.66,
  );

  for (final sx in [1.0, -1.0]) {
    final s = sx > 0 ? 'L' : 'R', x = _v(sx, 0, 0);
    final late = sx > 0 ? 0.0 : 0.09;
    part(
      'cheek_$s',
      'head',
      'wing$s',
      three,
      _car(
        hc + _v(sx * 0.115, -0.03, 0.03),
        _v(-sx * 0.2, -0.12, 1),
        y,
        0.28,
        0.3,
        0.3,
      ),
      0.94 + late,
    );
    // An eye: a round headlamp, looking out from under the crown.
    final eye = _v(sx * 0.078, 1.268, 0.815);
    final look = _v(sx * 0.42, 0.02, 1).normalized();
    made(
      'eye_$s',
      'head',
      _bar(eye - look * 0.05, eye, 0.045, _Sw.chrome, k: 8),
      0.5 + late * 3,
      lit: _bar(eye, eye + look * 0.008, 0.035, _Sw.glow, k: 8),
      push: 1.4,
      pop: 1.6,
    );
    // An ear.
    final foot = _v(sx * 0.09, 1.34, 0.63);
    switch (opt('ears')) {
      case 'mirrors':
        part(
          'ear_$s',
          'ear_$s',
          'mirror$s',
          two,
          _car(
            foot + _v(sx * 0.03, 0.085, 0),
            _v(sx * 0.1, 0, -1),
            x * (sx * -1.0) + y * 0.25,
            0.9,
            0.95,
            1.25,
          ),
          0.42 + late * 2,
          pop: 1.7,
        );
      case 'cones':
        made(
          'ear_$s',
          'ear_$s',
          _cone(0.7),
          0.42 + late * 2,
          at: _facing(foot, z, _v(sx * 0.25, 1, -0.1), 0.3),
          pop: 1.7,
        );
    }

    // The ribs: a door a side, its window over the engine.
    part(
      'door_$s',
      'chest',
      'door$s',
      two,
      _car(
        _v(sx * 0.168, 0.79, 0.1),
        _v(sx * 0.1, 0.06, 1),
        _v(sx * 0.15, 1, 0),
        0.38,
        0.38,
        0.35,
      ),
      0.8 + late,
      push: 1.2,
    );
    // The shoulder: a wing over a wheel.
    final sh = _v(sx * 0.25, 0.8, 0.34);
    part(
      'shoulder_wing_$s',
      'shoulder_$s',
      'wing$s',
      three,
      _car(sh + _v(sx * 0.035, 0.06, 0.0), _v(0, -0.45, 1), y, 0.36, 0.5, 0.3),
      0.72 + late,
      push: 1.3,
    );
    part(
      'shoulder_wheel_$s',
      'shoulder_$s',
      'wheel',
      one,
      _car(sh + _v(sx * 0.02, 0, 0), sx > 0 ? -z : z, y, 0.42, 0.42, 0.5),
      1.0 + late,
      axle: (x, 0.112),
      push: 1.3,
    );
    // The front leg: a shock, a hub, a dark bar with a bonnet for a
    // shin guard, a paw.
    final el = _v(sx * 0.255, 0.54, 0.17), wr = _v(sx * 0.255, 0.21, 0.27);
    made(
      'front_shock_$s',
      'shoulder_$s',
      _shock(sh + x * 0.012, el + x * 0.012, 0.05, _Sw.paint),
      1.08 + late,
    );
    made(
      'elbow_disc_$s',
      'elbow_$s',
      _bar(el - x * 0.045, el + x * 0.045, 0.06, _Sw.steel, k: 8),
      1.12 + late,
      axle: (x, 0.06),
    );
    made(
      'forearm_$s',
      'elbow_$s',
      _bar(el, wr, 0.045, _Sw.frame, r2: 0.034),
      1.1 + late,
    );
    final fa = (wr - el).normalized();
    final front = _square(z, fa);
    part(
      'front_guard_$s',
      'elbow_$s',
      'bonnet',
      one,
      _car(el + (wr - el) * 0.54 + front * 0.045, fa, front, 0.3, 0.35, 0.1),
      0.96 + late,
    );
    made(
      'wrist_disc_$s',
      'wrist_$s',
      _bar(wr - x * 0.046, wr + x * 0.046, 0.05, _Sw.steel, k: 8),
      1.13 + late,
      axle: (x, 0.05),
    );
    void paw(String name, String joint, Vector3 top, Vector3 at, double go) {
      made(
        name,
        joint,
        _join([
          _bar(top, at, 0.036, _Sw.steel, r2: 0.045),
          _loft([
            (at + _v(0, -0.012, -0.055), 0.052, 0.046),
            (at + _v(0, -0.01, 0.03), 0.07, 0.05),
            (at + _v(0, -0.03, 0.1), 0.062, 0.03),
          ], sw: _Sw.rubber),
          for (final dx in [-0.042, 0.0, 0.042])
            _bar(
              at + _v(dx, -0.035, 0.09),
              at + _v(dx * 1.1, -0.045, 0.145),
              0.015,
              _Sw.tooth,
              r2: 0.004,
              k: 4,
            ),
        ]),
        go,
      );
    }

    paw(
      'front_paw_$s',
      'paw_front_$s',
      wr,
      _v(sx * 0.255, 0.06, 0.31),
      1.14 + late,
    );

    // The haunch: a quarter panel down the thigh over a wheel.
    final hip = _v(sx * 0.2, 0.78, -0.45);
    final kn = _v(sx * 0.236, 0.52, -0.27);
    final hk = _v(sx * 0.236, 0.3, -0.64);
    part(
      'haunch_$s',
      'hip_$s',
      'quarter$s',
      two,
      _car(
        hip + _v(sx * 0.065, -0.03, 0.07),
        _v(0, -0.75, 0.66),
        _v(0, 0.66, 0.75),
        0.27,
        0.4,
        0.4,
      ),
      1.26 + late,
      share: ('body', 0.5),
      push: 1.3,
    );
    part(
      'hip_wheel_$s',
      'hip_$s',
      'wheel',
      one,
      _car(hip + _v(sx * 0.02, 0, 0), sx > 0 ? -z : z, y, 0.56, 0.56, 0.55),
      1.48 + late,
      axle: (x, 0.149),
      push: 1.4,
    );
    made(
      'thigh_$s',
      'hip_$s',
      _bar(hip, kn, 0.055, _Sw.frame, r2: 0.045),
      1.5 + late,
    );
    made(
      'knee_disc_$s',
      'knee_$s',
      _bar(kn - x * 0.045, kn + x * 0.045, 0.062, _Sw.steel, k: 8),
      1.46 + late,
      axle: (x, 0.062),
    );
    made(
      'back_shock_$s',
      'knee_$s',
      _shock(kn, hk, 0.052, _Sw.paint),
      1.52 + late,
    );
    final paw0 = _v(sx * 0.236, 0.06, -0.55);
    made(
      'hock_disc_$s',
      'hock_$s',
      _bar(hk - x * 0.04, hk + x * 0.04, 0.05, _Sw.steel, k: 8),
      1.58 + late,
      axle: (x, 0.05),
    );
    paw('back_paw_$s', 'paw_back_$s', hk, paw0, 1.6 + late);
    final bone = (paw0 - hk).normalized(), fore = _square(z, bone);
    part(
      'back_guard_$s',
      'hock_$s',
      'bonnet',
      one,
      _car(
        hk + (paw0 - hk) * 0.52 + fore * 0.045,
        bone,
        fore,
        0.22,
        0.3,
        0.085,
      ),
      1.4 + late,
    );
  }

  // The tail.
  final t1 = _v(0, 0.94, -0.64), t2 = _v(0, 1.03, -0.83);
  final t3 = _v(0, 1.2, -0.95), t4 = _v(0, 1.4, -0.98);
  switch (opt('tail')) {
    case 'exhaust':
      made('tail_a', 'tail_1', _bar(t1, t2, 0.034, _Sw.burnt), 0.78);
      made('tail_b', 'tail_2', _bar(t2, t3, 0.034, _Sw.chrome), 0.5, pop: 1.4);
      made(
        'tail_c',
        'tail_3',
        _join([
          _bar(t3, t4, 0.034, _Sw.chrome, r2: 0.05),
          _bar(t4, t4 + (t4 - t3) * 0.12, 0.056, _Sw.frame),
        ]),
        0.3,
        pop: 1.6,
      );
    case 'aerial':
      made('tail_a', 'tail_1', _bar(t1, t2, 0.026, _Sw.frame), 0.78);
      made('tail_b', 'tail_2', _bar(t2, t3, 0.014, _Sw.chrome), 0.5, pop: 1.4);
      made(
        'tail_c',
        'tail_3',
        _join([
          _bar(t3, t4 + _v(0, 0.1, 0.02), 0.01, _Sw.chrome),
          _bar(
            t4 + _v(0, 0.07, 0.02),
            t4 + _v(0, 0.14, 0.02),
            0.04,
            _Sw.paint,
            k: 6,
          ),
        ]),
        0.3,
        pop: 1.6,
      );
    case 'spring':
      made(
        'tail_a',
        'tail_1',
        _spring(t1, t2, 0.05, 0.016, 3, _Sw.paint),
        0.78,
      );
      made(
        'tail_b',
        'tail_2',
        _spring(t2, t3, 0.042, 0.014, 3, _Sw.paint),
        0.5,
        pop: 1.4,
      );
      made(
        'tail_c',
        'tail_3',
        _spring(t3, t4, 0.034, 0.012, 3, _Sw.paint),
        0.3,
        pop: 1.6,
      );
  }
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
/// from, its middle at rest, every corner of it from there, and the way
/// it is thinnest (so it can lie flat).
class _Loose {
  _Loose(this.item, this.joint, this.rest, this.hull, this.thin);
  final _Item item;
  final String joint;
  final Vector3 rest;
  final List<Vector3> hull;
  final Vector3 thin;

  /// How far under its middle its lowest corner is, turned by [q].
  double drop(Quaternion q) {
    var y = double.infinity;
    for (final c in hull) {
      y = math.min(y, quatTurn(q, c).y);
    }
    return -y;
  }

  /// How far out along the ground it reaches, turned by [q].
  double reach(Quaternion q) {
    var d = 0.0;
    for (final c in hull) {
      final v = quatTurn(q, c);
      d = math.max(d, v.x * v.x + v.z * v.z);
    }
    return math.sqrt(d);
  }
}

/// [d] as plain data (pure: run it with `runInBackground`).
MonsterModel buildJunkDogModel(
  MonsterDesign d, [
  FacetLook look = FacetLook.ps1,
]) {
  int colour(String id, int start) => 0xFF000000 | (d.colors[id] ?? start);
  final paints = [
    colour('paint', junkDogPaint),
    colour('paint2', junkDogPaint2),
    colour('paint3', junkDogPaint3),
  ];
  String opt(String slot) =>
      d.parts[slot] ?? junkDogSlotStarts[slot] ?? (throw ArgumentError(slot));
  final bin = _Bin(paints, opt('wear'));
  final rig = JunkDogRig();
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
      _Sw.paint => paints[0],
      _Sw.paint2 => paints[1],
      _Sw.paint3 => paints[2],
      _ => _swatchColors[s]!,
    };
    final ox = cp + (s.index % 4) * cell, oy = cp + (s.index ~/ 4) * cell;
    for (var y = 0; y < cell; y++) {
      page.fillRange((oy + y) * size + ox, (oy + y) * size + ox + cell, c);
    }
  }

  // Joints and pieces.
  final joints = <MonsterJoint>[
    for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
  ];
  final pieces = <MonsterPiece>[];
  final loose = <_Loose>[];
  Mesh mesh(_Geo g, _At at, Vector3 origin, {bool bright = false}) {
    final n = g.p.length ~/ 3;
    final pos = Float32List(n * 3), nor = Float32List(n * 3);
    final col = Uint32List(n);
    for (var i = 0; i < n; i++) {
      final p =
          at.point(_v(g.p[i * 3], g.p[i * 3 + 1], g.p[i * 3 + 2])) - origin;
      final nn = at.facing(_v(g.n[i * 3], g.n[i * 3 + 1], g.n[i * 3 + 2]));
      pos[i * 3] = p.x;
      pos[i * 3 + 1] = p.y;
      pos[i * 3 + 2] = p.z;
      nor[i * 3] = nn.x;
      nor[i * 3 + 1] = nn.y;
      nor[i * 3 + 2] = nn.z;
      final shade = bright
          ? 255
          : (facetShade(nn).clamp(0.0, 1.0) * 255).round();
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
    final joint = 'p_${it.name}';
    final (lo, hi) = it.geo.box;
    final origin = it.at.point((lo + hi) / 2.0);
    joints.add(MonsterJoint(joint, it.joint, origin));
    final ext = Vector3(
      (hi.x - lo.x) * it.at.s.x,
      (hi.y - lo.y) * it.at.s.y,
      (hi.z - lo.z) * it.at.s.z,
    );
    pieces.add(MonsterPiece(it.name, joint, mesh(it.geo, it.at, origin)));
    if (it.glass case final g?) {
      pieces.add(
        MonsterPiece(
          '${it.name}_glass',
          joint,
          mesh(g, it.at, origin),
          clear: true,
        ),
      );
    }
    if (it.lit case final g?) {
      pieces.add(
        MonsterPiece(
          '${it.name}_glow',
          joint,
          mesh(g, it.at, origin, bright: true),
        ),
      );
    }
    final seen = <(int, int, int)>{};
    final hull = <Vector3>[];
    for (final g in [it.geo, ?it.glass, ?it.lit]) {
      for (var i = 0; i + 2 < g.p.length; i += 3) {
        final p = it.at.point(_v(g.p[i], g.p[i + 1], g.p[i + 2])) - origin;
        if (seen.add((
          (p.x * 1e4).round(),
          (p.y * 1e4).round(),
          (p.z * 1e4).round(),
        ))) {
          hull.add(p);
        }
      }
    }
    loose.add(
      _Loose(
        it,
        joint,
        origin,
        hull,
        ext.x <= ext.y && ext.x <= ext.z
            ? it.at.ex
            : ext.y <= ext.z
            ? it.at.ey
            : it.at.ez,
      ),
    );
  }

  final clips = <MonsterClip>[
    for (final mv in junkDogMoves) _bake(rig, mv, loose),
  ];

  Vector3 from(String joint, double x, double y, double z) =>
      _v(x, y, z) - rig.bind[joint]!;
  final attach = <MonsterAttach>[
    MonsterAttach('core', 'chest', from('chest', 0, 0.8, 0.15)),
    MonsterAttach('chest', 'chest', from('chest', 0, 0.78, 0.46)),
    MonsterAttach('hips', 'body', from('body', 0, 0.85, -0.45)),
    MonsterAttach('back', 'chest', from('chest', 0, 1.06, 0.1)),
    MonsterAttach('head', 'head', from('head', 0, 1.25, 0.72)),
    MonsterAttach('head_top', 'head', from('head', 0, 1.4, 0.68)),
    MonsterAttach('mouth', 'head', from('head', 0, 1.13, 1.02)),
    MonsterAttach('castPoint', 'head', from('head', 0, 1.13, 1.16)),
    MonsterAttach('feet', 'root', Vector3.zero()),
    MonsterAttach(
      'claw_L',
      'paw_front_L',
      from('paw_front_L', 0.255, 0.03, 0.44),
    ),
    MonsterAttach(
      'claw_R',
      'paw_front_R',
      from('paw_front_R', -0.255, 0.03, 0.44),
    ),
    MonsterAttach('tail_tip', 'tail_3', from('tail_3', 0, 1.42, -0.98)),
  ];

  final model = MonsterModel(
    design: d,
    look: look,
    joints: joints,
    pieces: pieces,
    page: page,
    pageSize: size,
    clips: clips,
    attach: attach,
    facts: {},
  );
  final (lo, hi) = model.bounds;
  model.facts.addAll({
    'rig': 'junkDog',
    'boss': false,
    'height': hi.y,
    'width': hi.x - lo.x,
    'length': hi.z - lo.z,
    'sizeClass': 'large',
    // (What its death lets go: a game can also drop them one by one.)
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

/// The parts a game can damage: (id, label, the attach point to aim at).
const _parts = <(String, String, String)>[
  ('head', 'Head and collar', 'head'),
  ('body', 'Body', 'core'),
  ('tail', 'Tail', 'tail_tip'),
  ('leg_front_L', 'Left front leg', 'claw_L'),
  ('leg_front_R', 'Right front leg', 'claw_R'),
  ('leg_back_L', 'Left back leg', 'hips'),
  ('leg_back_R', 'Right back leg', 'hips'),
];

String _partOf(String j) {
  if (j.startsWith('tail')) return 'tail';
  if (['neck', 'head', 'jaw', 'ear_L', 'ear_R'].contains(j)) return 'head';
  final s = j.substring(j.length - 1);
  if (['shoulder_$s', 'elbow_$s', 'wrist_$s', 'paw_front_$s'].contains(j)) {
    return 'leg_front_$s';
  }
  if (['hip_$s', 'knee_$s', 'hock_$s', 'paw_back_$s'].contains(j)) {
    return 'leg_back_$s';
  }
  return 'body';
}

/// What each of its slots starts as.
const junkDogSlotStarts = <String, String>{
  'ears': 'mirrors',
  'collar': 'tyre',
  'tail': 'exhaust',
  'wear': 'scratched',
};

const junkDogPaint = 0xFFF0503C;
const junkDogPaint2 = 0xFF4FC3B0;
const junkDogPaint3 = 0xFFF3E3B8;

// ---------------------------------------------------------------- moves

/// Where part [l] is held in frame [f], and turned how: on its body
/// joint, taking part of the bend of the one it shares with.
(Vector3, Quaternion) _held(JunkDogRig rig, _Loose l, ApeFrame f) {
  final up = l.item.joint;
  var turn = f.turn[up]!;
  var at = f.at[up]! + quatTurn(turn, l.rest - rig.bind[up]!);
  if (l.item.share case (final other, final w)?) {
    final t2 = f.turn[other]!;
    final at2 = f.at[other]! + quatTurn(t2, l.rest - rig.bind[other]!);
    at = at + (at2 - at) * w;
    turn = quatSlerp(turn, t2, w);
  }
  return (at, turn);
}

/// Pose [p] with its paws, and then its body, lifted until nothing on it
/// is under the ground. [held]: whether a
/// part is still on it.
ApeFrame _aboveGround(
  JunkDogRig rig,
  DogPose p,
  List<_Loose> loose,
  bool Function(_Loose l) held,
) {
  // (A paw tipped onto its toes is lifted until they clear the ground.)
  for (final (i, joint) in const [
    'paw_front_L',
    'paw_front_R',
    'paw_back_L',
    'paw_back_R',
  ].indexed) {
    final paw = p.paws[i];
    if (paw.pitch == 0) continue;
    final turn = Quaternion.axisAngle(Vector3(1, 0, 0), paw.pitch);
    for (final l in loose) {
      if (l.item.joint != joint) continue;
      final off = quatTurn(turn, l.rest - rig.bind[joint]!);
      final y = rig.bind[joint]!.y + paw.at.y + off.y - l.drop(turn);
      if (y < 0) paw.at.y -= y;
    }
  }
  var f = rig.frame(p);
  for (var k = 0; k < 6; k++) {
    var y = double.infinity;
    for (final l in loose) {
      if (l.item.joint.startsWith('paw') || !held(l)) continue;
      final (at, turn) = _held(rig, l, f);
      y = math.min(y, at.y - l.drop(turn));
    }
    if (y >= _clear || y == double.infinity) break;
    p.body.y += _clear - y;
    f = rig.frame(p);
  }
  return f;
}

/// How far off the ground a part lies (so the two never flicker).
const _clear = 0.004;

/// One part's fall, worked out from when it lets go: it is thrown a
/// little out and up, drops, bounces lower each time, skids and settles
/// flat with a rattle; a wheel lands on its tread, rolls off, slows and
/// tips over onto its side.
class _Fall {
  _Fall(this.l, this.k, this.p0, this.t0, Vector3 v0, double floor) {
    final it = l.item;
    final wheel = it.axle != null;
    vy = v0.y * 0.5 + (0.5 + 1.1 * _hash(k, 2)) * it.pop;
    speed = (0.35 + 0.75 * _hash(k, 5)) * it.push * (wheel ? 1.9 : 1);
    // Out from the middle of the dog, a little to one side.
    final o = _v(p0.x * 1.6, 0, p0.z - 0.05);
    if (o.length < 0.05) o.setValues(_hash(k, 3) - 0.5, 0, 0.2);
    o.normalize();
    final way = Quaternion.axisAngle(
      Vector3(0, 1, 0),
      (_hash(k, 4) - 0.5) * 1.3,
    );
    out = quatTurn(way, o);
    if (wheel) {
      // (A wheel goes off nearly the way it was facing.)
      final a = quatTurn(t0, it.axle!.$1);
      final f = _square(_v(-a.z, 0, a.x), _v(0, 1, 0));
      final sign = f.dot(o) >= 0 ? 1.0 : -1.0;
      out = quatTurn(
        Quaternion.axisAngle(Vector3(0, 1, 0), (_hash(k, 4) - 0.5) * 0.9),
        f * sign,
      );
      out = (out + o * 0.35)..normalize();
    }
    // Which way up it ends: flat, turned a little.
    final thin = quatTurn(t0, l.thin);
    // (Most panels come down painted side up.)
    final face = it.face == null ? null : quatTurn(t0, it.face!);
    final up = face == null || _hash(k, 11) < 0.2 ? thin : face;
    final flat =
        _arc(up, Vector3(0, face != null || up.y >= 0 ? 1 : -1, 0)) * t0;
    t1 =
        Quaternion.axisAngle(Vector3(0, 1, 0), (_hash(k, 6) - 0.5) * 2.2) * flat
          ..normalize();
    _run(wheel);
    p1 = p0 + out * (speed * _far);
  }

  static const _dt = 1 / 240;
  final _Loose l;
  final int k;
  final Vector3 p0;
  final Quaternion t0;
  late final double vy, speed;
  late Vector3 out, p1;
  late final Quaternion t1;
  late final double _far;

  /// How high it is off the ground, and how far along, every [_dt].
  final _high = <double>[], _along = <double>[];

  /// When it first lands and when it stops bouncing.
  double hits = -1, settles = 0;

  void _run(bool wheel) {
    var c = p0.y - l.drop(t0) - _clear, v = vy, sp = 1.0, d = 0.0;
    c = math.max(0, c);
    final e = wheel ? 0.5 : 0.32 + 0.12 * _hash(k, 7);
    var down = false;
    var t = 0.0;
    while (sp > 0 && t < 4) {
      _high.add(c);
      _along.add(d);
      if (!down) {
        v -= 9.8 * _dt;
        c += v * _dt;
        if (c <= 0 && v < 0) {
          c = 0;
          if (hits < 0) hits = t;
          sp *= wheel ? 0.92 : 0.6;
          v = -v * e;
          if (v < 0.4) {
            down = true;
            settles = t;
          }
        }
      } else {
        sp -= (wheel ? 0.62 + 0.4 * _hash(k, 10) : 3.2) * _dt;
      }
      d += math.max(0, sp) * _dt;
      t += _dt;
    }
    _high.add(0);
    _along.add(d);
    _far = d;
  }

  double get lasts => (_high.length - 1) * _dt;

  double _read(List<double> v, double t) {
    final x = (t / _dt).clamp(0.0, v.length - 1.0);
    final i = math.min(v.length - 2, x.floor());
    return v[i] + (v[i + 1] - v[i]) * (x - i);
  }

  /// Where it is [t] seconds after it let go.
  (Vector3, Quaternion) at(double t) {
    final along = _read(_along, t) / _far;
    final to = p1 - p0;
    Quaternion turn;
    if (l.item.axle case (final axle, final r)?) {
      final way = _v(to.x, 0, to.z)..normalize();
      final side = Vector3(0, 1, 0).cross(way);
      final a = quatTurn(t0, axle);
      final s = a.dot(side) >= 0 ? 1.0 : -1.0;
      // (It straightens up onto its tread as it drops.)
      final up = _ease(t / math.max(0.12, hits));
      final stood = quatSlerp(t0, _arc(a, side * s) * t0, up);
      final far = math.sqrt(to.x * to.x + to.z * to.z) * along;
      // (As it runs out of speed it topples, faster and faster, and
      // rattles flat.)
      final tips = lasts - 0.12, k = ((t - tips) / 0.42).clamp(0.0, 1.0);
      final late = math.max(0.0, t - tips - 0.42);
      final lean =
          math.pi / 2 * k * k * k -
          (late > 0
              ? 0.16 * math.exp(-7 * late) * math.sin(22 * late).abs()
              : 0);
      final sway = 0.07 * math.sin(5 * t + this.k) * (1 - k) * up;
      final over = _hash(this.k, 8) < 0.5 ? -1.0 : 1.0;
      turn =
          Quaternion.axisAngle(way, (lean + sway) * over) *
          Quaternion.axisAngle(side, far / r) *
          stood;
    } else {
      final s = math.min(1.0, t / math.max(0.15, settles));
      turn = quatSlerp(t0, t1, s * (2 - s) * 0.35 + _ease(s) * 0.65);
      final flat = _v(to.x, 0, to.z);
      if (flat.length > 1e-4) {
        final side = Vector3(0, 1, 0).cross(flat.normalized());
        // (Small parts turn right over once on the way.)
        if (l.reach(t1) < 0.16 && _hash(k, 9) < 0.7) {
          turn = Quaternion.axisAngle(side, math.pi * 2 * (s * (2 - s))) * turn;
        }
        // (It lands on an edge and rattles flat.)
        final late = t - settles;
        if (late > 0) {
          final w = 0.2 * math.exp(-6.5 * late) * math.sin(26 * late);
          turn = Quaternion.axisAngle(side, w) * turn;
        }
      }
    }
    turn.normalize();
    final p = p0 + to * along;
    p.y = _clear + _read(_high, t) + l.drop(turn);
    return (p, turn);
  }

  static double _ease(double t) {
    final x = t.clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }
}

/// Moves where the parts of [falls] end up apart until none lies in
/// another.
void _spread(List<_Fall> falls) {
  final r = [for (final f in falls) f.l.reach(f.at(20).$2) * 0.82];
  for (var pass = 0; pass < 120; pass++) {
    var moved = false;
    for (var i = 0; i < falls.length; i++) {
      for (var j = i + 1; j < falls.length; j++) {
        final a = falls[i], b = falls[j];
        final d = _v(b.p1.x - a.p1.x, 0, b.p1.z - a.p1.z);
        final gap = r[i] + r[j] - d.length;
        if (gap <= 0.002) continue;
        moved = true;
        if (d.length < 1e-4) d.setValues(_hash(i, j) - 0.5, 0, 0.3);
        d.normalize();
        // (The big ones stay put, the small ones make room.)
        final wa = r[j] / (r[i] + r[j]);
        a.p1 = a.p1 - d * (gap * wa * 0.6);
        b.p1 = b.p1 + d * (gap * (1 - wa) * 0.6);
      }
    }
    if (!moved) break;
  }
}

MonsterClip _bake(JunkDogRig rig, DogMove mv, List<_Loose> loose) {
  final n = (mv.duration * monsterClipFps).ceil();
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{
    for (final j in rig.joints) j: Float32List((n + 1) * 4),
  };
  final place = Float32List((n + 1) * 3);
  // (Its hips move over its planted paws in every move.)
  final places = <String, Float32List>{'body': Float32List((n + 1) * 3)};
  final prev = <String, Quaternion>{};
  void turnKey(String j, int i, Quaternion q) {
    final p = prev[j];
    if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
      q.setValues(-q.x, -q.y, -q.z, -q.w);
    }
    prev[j] = q;
    rot[j]!.setAll(i * 4, [q.x, q.y, q.z, q.w]);
  }

  final falls = mv.id == 'ko';
  for (final l in loose) {
    if (falls || l.item.share != null) {
      rot[l.joint] = Float32List((n + 1) * 4);
      places[l.joint] = Float32List((n + 1) * 3);
    }
  }
  ApeFrame at(double t) =>
      _aboveGround(rig, mv.pose(t), loose, (l) => !falls || t <= l.item.go);
  final drop = <_Loose, _Fall>{};
  if (falls) {
    for (final (k, l) in loose.indexed) {
      final go = l.item.go;
      final (p0, t0) = _held(rig, l, at(go));
      final (pb, _) = _held(rig, l, at(math.max(0, go - 0.05)));
      drop[l] = _Fall(l, k, p0, t0, (p0 - pb) / 0.05, 0);
    }
    _spread(drop.values.toList());
  }

  for (var i = 0; i <= n; i++) {
    final t = math.min(mv.duration, i / monsterClipFps);
    times[i] = t;
    // (A loop's last key is its first.)
    final u = mv.loop && i == n ? 0.0 : t;
    final f = at(u), root = mv.pose(u).root;
    place.setAll(i * 3, [root.x, root.y, root.z]);
    final hips = f.at['body']!;
    places['body']!.setAll(i * 3, [hips.x, hips.y, hips.z]);
    final turns = rig.local(f);
    for (final j in rig.joints) {
      turnKey(j, i, turns[j]!);
    }
    for (final l in loose) {
      final o = places[l.joint];
      if (o == null) continue;
      final up = f.at[l.item.joint]!, upTurn = f.turn[l.item.joint]!;
      var (p, turn) = _held(rig, l, f);
      if (drop[l] case final fall? when t > l.item.go) {
        (p, turn) = fall.at(t - l.item.go);
      }
      final inv = upTurn.conjugated();
      final lp = quatTurn(inv, p - up);
      o.setAll(i * 3, [lp.x, lp.y, lp.z]);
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
