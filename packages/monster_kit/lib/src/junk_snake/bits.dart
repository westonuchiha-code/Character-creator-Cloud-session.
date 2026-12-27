/// What the junkyard snake is made with: flat-faced shapes, and car parts
/// out of the Car Creator (as the junkyard ape's are).
library;

import 'dart:math' as math;

import 'package:car_kit/car_kit.dart'
    show CarDesign, CarKit, CarModel, buildCarModel;
import 'package:engine3d/engine3d.dart';

// ------------------------------------------------------------ geometry

/// Flat faces, each with its own corners, in some space.
class JunkGeo {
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
class JunkAt {
  JunkAt(this.pos, this.ex, this.ey, this.ez, [this.s = 1]);
  JunkAt.plain()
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
  JunkAt then(JunkAt child) => JunkAt(
    point(child.pos),
    dir(child.ex),
    dir(child.ey),
    dir(child.ez),
    s * child.s,
  );
}

Vector3 vec(double x, double y, double z) => Vector3(x, y, z);

Vector3 squareTo(Vector3 v, Vector3 to) => (v - to * v.dot(to))..normalize();

/// A door (or a part made like one) at [pos], its outside facing [z],
/// its top as near [y] as that allows.
JunkAt facingZ(Vector3 pos, Vector3 z, Vector3 y, [double s = 1.5]) {
  final ez = z.normalized(), ey = squareTo(y, ez);
  return JunkAt(pos, ey.cross(ez), ey, ez, s);
}

/// A bonnet (or a part made like one) at [pos], its top facing [y], its
/// front edge as near [x] as that allows.
JunkAt topY(Vector3 pos, Vector3 y, Vector3 x, [double s = 1.5]) {
  final ey = y.normalized(), ex = squareTo(x, ey);
  return JunkAt(pos, ex, ey, ex.cross(ey), s);
}

/// A bumper (or a part made like one) at [pos], facing [x], its top as
/// near [y] as that allows.
JunkAt facingX(Vector3 pos, Vector3 x, Vector3 y, [double s = 1.5]) {
  final ex = x.normalized(), ey = squareTo(y, ex);
  return JunkAt(pos, ex, ey, ex.cross(ey), s);
}

/// Something made facing +z with its top +y, at [pos], facing [f], its
/// top as near [u] as that allows.
JunkAt facingFront(Vector3 pos, Vector3 f, Vector3 u, [double s = 1]) {
  final ez = f.normalized(), ey = squareTo(u, ez);
  return JunkAt(pos, ey.cross(ez), ey, ez, s);
}

// --------------------------------------------------------------- paint

/// The swatches of the page's own corner (the car pages fill the other
/// three): the frame, rubber, chrome, a wheel's steel, a red lead,
/// glass, a lit lamp, a tyre's tread.
enum JunkSw { frame, rubber, chrome, steel, red, glass, glow, tread }

const junkSwatches = <JunkSw, int>{
  JunkSw.frame: 0xFF26282C,
  JunkSw.rubber: 0xFF1B1B1E,
  JunkSw.chrome: 0xFFC9CED6,
  JunkSw.steel: 0xFF7E848C,
  JunkSw.red: 0xFFD22B3A,
  JunkSw.tread: 0xFF2C2C31,
  JunkSw.glass: 0xFF9FB8C8,
  JunkSw.glow: 0xFFFF9A1F,
};

(double, double) junkSw(JunkSw s) =>
    (0.5 + (s.index % 4 + 0.5) / 8, 0.5 + (s.index ~/ 4 + 0.5) / 8);

// -------------------------------------------------------- simple shapes

/// A faceted shape lofted through [rings] (each a middle, a half width
/// and a half height), closed at both ends: the frame.
JunkGeo junkLoft(
  List<(Vector3, double, double)> rings, {
  double chamfer = 0.32,
}) {
  final g = JunkGeo(), at = junkSw(JunkSw.frame);
  final hint = Vector3(1, 0, 0);
  final pts = <List<Vector3>>[];
  for (var i = 0; i < rings.length; i++) {
    final a = rings[math.max(0, i - 1)].$1;
    final c = rings[math.min(rings.length - 1, i + 1)].$1;
    final t = (c - a)..normalize();
    final right = squareTo(hint, t), up = t.cross(right);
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
JunkGeo junkBar(Vector3 a, Vector3 b, double r, JunkSw sw) {
  final g = JunkGeo(), at = junkSw(sw);
  final t = (b - a)..normalize();
  final u = squareTo(t.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0), t);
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
JunkGeo junkTyre(double r, double w) {
  final g = JunkGeo();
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
      junkSw(i.isEven ? JunkSw.rubber : JunkSw.tread),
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
        junkSw(JunkSw.rubber),
      );
    }
  }
  for (final x in [-w / 2 - 0.02, w / 2 + 0.02]) {
    g.face(
      [for (var i = 0; i < k; i++) at(x, r * 0.58, i)],
      o,
      junkSw(JunkSw.chrome),
    );
  }
  return g;
}

// ------------------------------------------------------------ car parts

/// What each kind of part is made of: the car pieces whose names start
/// so. As it lies on the car (its nose +x, its roof +y, its right side
/// +z): a right door's outside faces +z, a bonnet's top +y, a front
/// bumper +x, a wheel's axle runs along z.
const junkKinds = <String, List<String>>{
  'door': ['door.right', 'glass.door.right'],
  'bonnet': ['bonnet'],
  'wing': ['wing.right'],
  'wingL': ['wing.left'],
  'quarter': ['quarter.right'],
  'bumper': ['bumper.front'],
  'bumperR': ['bumper.rear'],
  'face': ['panel.front', 'grille', 'light.head', 'lens.head'],
  'wheel': ['wheel.front.right'],
};

bool _isOf(String name, List<String> prefixes) =>
    prefixes.any((p) => name == p || name.startsWith('$p.'));

/// The parts bin: three cars (one a paint), their pages side by side on
/// the monster's page.
class JunkBin {
  JunkBin(List<int> paints, String wear)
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
  final _made = <String, (JunkGeo, JunkGeo)>{};

  int get carPage => cars.first.pageSize;

  /// Part [kind] in paint [paint] (0 to 2), its middle at the origin:
  /// what is solid, and what is glass.
  (JunkGeo, JunkGeo) part(String kind, int paint) =>
      _made['$kind $paint'] ??= () {
        final names = junkKinds[kind]!;
        final solid = JunkGeo(), glass = JunkGeo();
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
              final (u, v) = junkSw(JunkSw.glass);
              g.uv.addAll([u, v]);
            } else {
              g.uv.addAll([
                (m.uvs[i * 2] + qx) / 2,
                (m.uvs[i * 2 + 1] + qy) / 2,
              ]);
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
