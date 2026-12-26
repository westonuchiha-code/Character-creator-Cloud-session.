// Stage 1 of the junkyard boss: a sheet of rough versions for the owner to
// pick from, each a simple but real 3D model put together from the kits'
// own things (car_kit's wrecked bodies, room_kit's street and arcade
// objects) and plain scrap shapes, with a character beside it for scale.
// Front and three-quarter, numbered. Nothing here is the final model.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/boss_sketch_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=ONLY=1,3]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/render.dart' show relaxArms;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart' hide glbJson;

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _only = String.fromEnvironment('ONLY');

/// TURN=true: each version from four sides (two rows of pictures).
const _fourSides = bool.fromEnvironment('TURN');

// Scrap colours.
const _rustDark = 0xFF5E3322;
const _steel = 0xFF7E848C;
const _dark = 0xFF26282C;
const _rubber = 0xFF1B1B1E;
const _yellow = 0xFFE9B31F;
const _chrome = 0xFFC9CED6;
const _red = 0xFFC8362E;
const _teal = 0xFF2FA69A;

const _purple = 0xFF6B3FA0;
const _orange = 0xFFE8752A;
const _cream = 0xFFE9E1C8;

final _surfaces = <int, Surface>{};
Surface _flat(int c) => _surfaces[c] ??= Surface(color: c);
final _glow = <int, Surface>{};
Surface _lamp(int c) => _glow[c] ??= Surface(color: c, lit: false);

Quaternion _turn({double yaw = 0, double up = 0, double roll = 0}) =>
    Quaternion.axisAngle(Vector3(0, 1, 0), yaw) *
    Quaternion.axisAngle(Vector3(1, 0, 0), -up) *
    Quaternion.axisAngle(Vector3(0, 0, 1), roll);

/// [child] moved to ([x], [y], [z]), turned ([yaw] round the upright,
/// [up] nose up, [roll] over to its left) and sized.
Node at(
  Node child, {
  double x = 0,
  double y = 0,
  double z = 0,
  double yaw = 0,
  double up = 0,
  double roll = 0,
  double s = 1,
  Vector3? size,
}) => Node(
  position: Vector3(x, y, z),
  rotation: _turn(yaw: yaw, up: up, roll: roll),
  scale: size ?? Vector3.all(s),
)..add(child);

Node box(double w, double h, double d, int c) =>
    Node(mesh: boxMesh(w, h, d), material: _flat(c));

/// A faceted shape lofted through [rings] (each a middle, a half width
/// and a half height): eight flat sides, the ends closed. [side]: the
/// way its width runs.
Node loft(
  List<(Vector3, double, double)> rings,
  int colour, {
  Vector3? side,
  double chamfer = 0.32,
}) {
  final b = MeshBuilder();
  final hint = side ?? Vector3(1, 0, 0);
  final pts = <List<Vector3>>[];
  final tangents = <Vector3>[];
  for (var i = 0; i < rings.length; i++) {
    final a = rings[math.max(0, i - 1)].$1;
    final c = rings[math.min(rings.length - 1, i + 1)].$1;
    final t = (c - a)..normalize();
    final right = (hint - t * hint.dot(t))..normalize();
    final up = t.cross(right);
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
    tangents.add(t);
  }
  void tri(Vector3 a, Vector3 c, Vector3 d) {
    final n = (c - a).cross(d - a);
    if (n.length2 < 1e-12) return;
    n.normalize();
    final i = b.vertex(a.x, a.y, a.z, n.x, n.y, n.z, 0, 0);
    b
      ..vertex(c.x, c.y, c.z, n.x, n.y, n.z, 1, 0)
      ..vertex(d.x, d.y, d.z, n.x, n.y, n.z, 1, 1)
      ..triangle(i, i + 1, i + 2);
  }

  for (var i = 0; i < rings.length - 1; i++) {
    for (var k = 0; k < 8; k++) {
      final a = pts[i][k], c = pts[i][(k + 1) % 8];
      final d = pts[i + 1][(k + 1) % 8], e = pts[i + 1][k];
      tri(a, c, d);
      tri(a, d, e);
    }
  }
  for (var k = 1; k < 7; k++) {
    tri(pts.first[0], pts.first[k + 1], pts.first[k]);
    tri(pts.last[0], pts.last[k], pts.last[k + 1]);
  }
  return Node(mesh: b.build(), material: _flat(colour));
}

/// A bar of radius [r] from [a] to [b].
Node bar(Vector3 a, Vector3 b, double r, int c) {
  final d = (b - a)..normalize();
  return loft(
    [(a, r, r), (b, r, r)],
    c,
    side: d.x.abs() > 0.8 ? Vector3(0, 0, 1) : null,
  );
}

Node ball(Vector3 at, double r, int c, {bool glow = false}) => Node(
  mesh: sphereMesh(r, segments: 8, rings: 5),
  material: glow ? _lamp(c) : _flat(c),
  position: at,
);

Node _disc(double r, double w, int c, int sides) => Node(
  mesh: cylinderMesh(r, w, segments: sides),
  material: _flat(c),
  position: Vector3(0, -w / 2, 0),
);

/// A tyre lying flat, its middle at the origin (its axle upright), [r]
/// across the tread, [w] wide, with a rim.
Node tyre(double r, double w, {int rim = _steel}) => Node()
  ..add(_disc(r, w, _rubber, 14))
  ..add(_disc(r * 0.58, w * 1.04, rim, 10))
  ..add(_disc(r * 0.2, w * 1.1, _dark, 6));

/// A tyre on its edge at ([x], [y], [z]), its axle across (along x).
Node wheel(
  double x,
  double y,
  double z,
  double r,
  double w, {
  int rim = _steel,
}) => at(
  tyre(r, w, rim: rim),
  x: x,
  y: y,
  z: z,
  roll: math.pi / 2,
);

/// A stack of [n] tyres standing on y = 0.
Node tyreStack(int n, double r, {double w = 0.42}) {
  final out = Node();
  final rnd = math.Random(n * 7 + (r * 10).round());
  for (var i = 0; i < n; i++) {
    out.add(
      at(
        tyre(r, w, rim: i.isEven ? _steel : _rustDark),
        y: w / 2 + i * w,
        x: (rnd.nextDouble() - 0.5) * r * 0.2,
        z: (rnd.nextDouble() - 0.5) * r * 0.2,
      ),
    );
  }
  return out;
}

/// A speaker cabinet [w] x [h] x [d], its front at +z: a woofer and a
/// tweeter (or two woofers), a port, corner caps.
Node speaker(
  double w,
  double h,
  double d, {
  int cone = _dark,
  int ring = _chrome,
}) {
  final out = Node()..add(box(w, h, d, 0xFF2A2B30));
  Node disc(double r, double x, double y, int c, [double t = 0.06]) => Node(
    mesh: cylinderMesh(r, t, segments: 14),
    material: _flat(c),
    position: Vector3(x, y, d / 2),
    rotation: Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2),
  );
  final big = math.min(w, h * 0.62) * 0.4;
  out
    ..add(disc(big * 1.12, 0, -h * 0.16, ring))
    ..add(disc(big, 0, -h * 0.16, cone, 0.1))
    ..add(disc(big * 0.36, 0, -h * 0.16, ring, 0.16))
    ..add(disc(big * 0.42, -w * 0.2, h * 0.3, ring))
    ..add(disc(big * 0.32, -w * 0.2, h * 0.3, cone, 0.1))
    ..add(disc(big * 0.3, w * 0.22, h * 0.3, _dark, 0.1));
  for (final sx in [-1.0, 1.0]) {
    for (final sy in [-1.0, 1.0]) {
      out.add(
        at(
          box(w * 0.1, h * 0.07, d * 0.1, _steel),
          x: sx * w * 0.45,
          y: sy * h * 0.465,
          z: d * 0.46,
        ),
      );
    }
  }
  return out;
}

/// A room object standing on y = 0, facing +z.
Node obj(String id, {String? colourway}) =>
    objectNode(roomObjectType(id)!, colourway: colourway);

final _cars = <String, CarModel>{};

/// What each kind of part is made of: the car pieces whose names start
/// so.
const _kinds = <String, List<String>>{
  'door': ['door.right', 'glass.door.right'],
  'doorL': ['door.left', 'glass.door.left'],
  'bonnet': ['bonnet'],
  'roof': ['roof'],
  'wing': ['wing.right'],
  'wingL': ['wing.left'],
  'quarter': ['quarter.right'],
  'bumper': ['bumper.front'],
  'bumperR': ['bumper.rear'],
  'face': ['panel.front', 'grille', 'light.head', 'lens.head'],
  'hatch': ['hatch', 'glass.hatch'],
  'wheel': ['wheel.front.right'],
  'seat': ['seat.front.left', 'seatbase.front.left', 'seatback.front.left'],
  'pipe': ['chassis.exhaust', 'exhaust'],
  'bedside': ['bed.right'],
  'tailgate': ['tailgate'],
  'screen': ['glass.windscreen'],
};

bool _isOf(String name, List<String> prefixes) =>
    prefixes.any((p) => name == p || name.startsWith('$p.'));

/// One part off a car ([kind]: a door, a bonnet, a bumper...), on its
/// own, its middle at the origin, lying as it does on the car: the
/// car's nose towards +x, its roof +y, its right side +z. So a right
/// door's outside faces +z, a bonnet's and a roof's +y, a front
/// bumper's +x, and a wheel's axle runs along z.
Future<Node> part(
  String kind, {
  String body = 'hotHatch',
  int paint = _cream,
  String wear = 'weathered',
  String stage = 'beatUp',
}) async {
  final names = _kinds[kind]!;
  final key = '$body $paint $wear $stage';
  final m = _cars[key] ??= () {
    var d = CarKit.repair(
      CarDesign(
        name: body,
        parts: {'body': body, 'wear': wear},
        colors: {'paint': paint},
      ),
    );
    d = d.copyWith(damage: {for (final p in damagePartsFor(d)) p.id: stage});
    return buildCarModel(CarKit.repair(d));
  }();
  final c = await instantiateCar(m, lit: true);
  bool keep(Node n) {
    n.children.removeWhere((ch) => !keep(ch));
    return n.children.isNotEmpty || n.mesh != null && _isOf(n.name, names);
  }

  keep(c.root);
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  for (final p in m.pieces) {
    if (!_isOf(p.name, names)) continue;
    final b = p.mesh.bounds;
    for (var k = 0; k < 3; k++) {
      lo[k] = math.min(lo[k], b[k] + p.position[k]);
      hi[k] = math.max(hi[k], b[k + 3] + p.position[k]);
    }
  }
  expect(lo.x, lessThan(1e8), reason: '$body has no $kind');
  c.root.position = -(lo + hi) / 2;
  return Node(name: 'part:$kind:${paint.toRadixString(16).substring(2)}')
    ..add(c.root);
}

Node _framed(
  Node n,
  Vector3 pos,
  Vector3 ex,
  Vector3 ey,
  Vector3 ez,
  double s,
) =>
    Node(position: pos, rotation: _quat(ex, ey, ez), scale: Vector3.all(s))
      ..add(n);

/// The turn that takes x, y and z to [ex], [ey] and [ez].
Quaternion _quat(Vector3 ex, Vector3 ey, Vector3 ez) {
  final tr = ex.x + ey.y + ez.z;
  if (tr > 0) {
    final k = math.sqrt(tr + 1) * 2;
    return Quaternion(
      (ey.z - ez.y) / k,
      (ez.x - ex.z) / k,
      (ex.y - ey.x) / k,
      k / 4,
    );
  } else if (ex.x > ey.y && ex.x > ez.z) {
    final k = math.sqrt(1 + ex.x - ey.y - ez.z) * 2;
    return Quaternion(
      k / 4,
      (ey.x + ex.y) / k,
      (ez.x + ex.z) / k,
      (ey.z - ez.y) / k,
    );
  } else if (ey.y > ez.z) {
    final k = math.sqrt(1 + ey.y - ex.x - ez.z) * 2;
    return Quaternion(
      (ey.x + ex.y) / k,
      k / 4,
      (ez.y + ey.z) / k,
      (ez.x - ex.z) / k,
    );
  }
  final k = math.sqrt(1 + ez.z - ex.x - ey.y) * 2;
  return Quaternion(
    (ez.x + ex.z) / k,
    (ez.y + ey.z) / k,
    k / 4,
    (ex.y - ey.x) / k,
  );
}

/// [n] at [pos], its own z turned to [z] and its y as near [y] as that
/// allows (a door: [z] is the way its outside faces, [y] its top).
Node zy(Node n, Vector3 pos, Vector3 z, Vector3 y, {double s = 1.5}) {
  final ez = z.normalized();
  final ey = (y - ez * y.dot(ez))..normalize();
  return _framed(n, pos, ey.cross(ez), ey, ez, s);
}

/// [n] at [pos], its own y turned to [y] and its x as near [x] as that
/// allows (a bonnet or a roof: [y] is the way its top faces, [x] its
/// front edge).
Node yx(Node n, Vector3 pos, Vector3 y, Vector3 x, {double s = 1.5}) {
  final ey = y.normalized();
  final ex = (x - ey * x.dot(ey))..normalize();
  return _framed(n, pos, ex, ey, ex.cross(ey), s);
}

/// [n] at [pos], its own x turned to [x] and its y as near [y] as that
/// allows (a bumper or a face: [x] is the way it faces, [y] its top).
Node xy(Node n, Vector3 pos, Vector3 x, Vector3 y, {double s = 1.5}) {
  final ex = x.normalized();
  final ey = (y - ex * y.dot(ex))..normalize();
  return _framed(n, pos, ex, ey, ex.cross(ey), s);
}

/// A row of traffic cones as teeth, points down (or up), [n] across
/// [width], at +z.
Node teeth(int n, double width, {bool down = true, double s = 0.8}) {
  final out = Node();
  for (var i = 0; i < n; i++) {
    final x = n == 1 ? 0.0 : -width / 2 + width * i / (n - 1);
    out.add(at(obj('sfCone'), x: x, roll: down ? math.pi : 0, s: s));
  }
  return out;
}

/// A leg of two bars: hip, knee, foot.
Node leg(
  Vector3 hip,
  Vector3 knee,
  Vector3 foot,
  double r,
  int c, {
  int joint = _dark,
}) => Node()
  ..add(bar(hip, knee, r, c))
  ..add(bar(knee, foot, r * 0.8, c))
  ..add(ball(knee, r * 1.6, joint));

typedef Boss = ({
  String name,
  Node root,
  double tall,
  double wide,
  Vector3 person,
  Vector3 mid,
});

Vector3 v(double x, double y, double z) => Vector3(x, y, z);

/// [n] (made facing +z, its top +y) at [pos], facing [f], its top as
/// near [u] as that allows.
Node frame(Node n, Vector3 pos, Vector3 f, Vector3 u, {double s = 1}) {
  final ez = f.normalized();
  final ey = (u - ez * u.dot(ez))..normalize();
  return _framed(n, pos, ey.cross(ez), ey, ez, s);
}

const _x = (1.0, 0.0, 0.0);
Vector3 _v3((double, double, double) t) => Vector3(t.$1, t.$2, t.$3);

/// A head of car parts, facing +z, its middle at the origin (about 2.2
/// wide, 1.7 tall): a lamp-and-grille strip for eyes, a bonnet brow, a
/// second bonnet over the crown, wing cheeks, a bumper jaw, cone teeth.
Future<Node> scrapHead({
  String body = 'hotHatch',
  int paint = _yellow,
  int paint2 = _cream,
}) async {
  final r = Node();
  r.add(loft([(v(0, 0, -0.95), 0.9, 0.62), (v(0, 0, 0.55), 0.8, 0.55)], _dark));
  r.add(
    xy(
      await part('face', body: body, paint: paint),
      v(0, 0.06, 0.92),
      v(0, 0, 1),
      v(0, 1, 0),
    ),
  );
  r.add(
    yx(
      await part('bonnet', body: body, paint: paint),
      v(0, 0.66, 0.32),
      v(0, 0.92, 0.38),
      v(0, -0.38, 1),
    ),
  );
  r.add(
    yx(
      await part('bonnet', body: body, paint: paint2),
      v(0, 0.7, -0.6),
      v(0, 1, -0.12),
      v(0, 0.12, 1),
    ),
  );
  r.add(
    zy(
      await part('wing', body: body, paint: paint2),
      v(-0.9, -0.1, 0.05),
      v(-1, 0, 0),
      v(0, 1, 0),
    ),
  );
  r.add(
    zy(
      await part('wingL', body: body, paint: paint2),
      v(0.9, -0.1, 0.05),
      v(-1, 0, 0),
      v(0, 1, 0),
    ),
  );
  r.add(
    xy(
      await part('bumper', body: body, paint: paint),
      v(0, -0.6, 0.66),
      v(0, -0.25, 1),
      v(0, 1, 0.25),
    ),
  );
  for (var k = -2; k <= 2; k++) {
    r.add(at(obj('sfCone'), x: k * 0.36, y: -0.5, z: 1.02, s: 0.36));
  }
  for (var k = -2; k < 2; k++) {
    r.add(
      at(
        obj('sfCone'),
        x: k * 0.36 + 0.18,
        y: -0.08,
        z: 1.06,
        roll: math.pi,
        s: 0.3,
      ),
    );
  }
  return r;
}

/// A fist of car parts resting on y = 0, its knuckles (four wheels)
/// towards +z, a bonnet over the back of the hand, a door down each
/// side.
Future<Node> scrapFist({int paint = _red, int paint2 = _cream}) async {
  final r = Node();
  r.add(
    loft([
      (v(0, 0.78, -0.8), 0.92, 0.68),
      (v(0, 0.72, 0.62), 0.98, 0.62),
    ], _dark),
  );
  for (final k in [-0.93, -0.31, 0.31, 0.93]) {
    r.add(
      zy(await part('wheel'), v(k, 0.45, 0.95), _v3(_x), v(0, 1, 0), s: 1.7),
    );
  }
  r.add(
    yx(
      await part('bonnet', paint: paint),
      v(0, 1.47, 0.12),
      v(0, 1, 0.22),
      v(0, -0.22, 1),
      s: 1.6,
    ),
  );
  for (final sx in [-1.0, 1.0]) {
    r.add(
      zy(
        await part('door', paint: paint2),
        v(sx * 1.08, 0.8, -0.15),
        v(sx, 0, 0),
        v(0, 1, 0),
        s: 1.15,
      ),
    );
  }
  return r;
}

// ---------------------------------------------------------------- 1
/// A hunched ape in three colours (yellow, teal, cream over a dark
/// frame): a back of lapped roofs under a ridge of cones, bonnet chest
/// plates and shoulder caps, bumper ribs, door-plated arms, fists whose
/// knuckles are wheels.
Future<Boss> ape() async {
  final r = Node();
  Future<Node> pt(String kind, int paint, {String body = 'hotHatch'}) =>
      part(kind, paint: paint, body: body, wear: 'scratched');
  final t = v(0, 0.75, 0.66), nf = v(0, -0.66, 0.75);
  // The frame under the plates.
  r.add(
    loft(
      [
        (v(0, 2.3, -1.9), 1.0, 0.8),
        (v(0, 3.3, -1.5), 1.45, 1.15),
        (v(0, 4.6, -0.5), 2.0, 1.45),
        (v(0, 5.6, 0.6), 2.4, 1.35),
        (v(0, 5.9, 1.6), 1.4, 0.85),
      ],
      _dark,
      chamfer: 0.5,
    ),
  );
  // Down the back, laid on the frame's own faces so that no plate
  // cuts another: a bonnet on the top face and one on each shoulder
  // face, row over row like an armadillo's plates, a spike on every top
  // plate, in one line; on the side faces a quarter panel low and a
  // door high.
  const spine = [
    (2.3, -1.9, 1.0, 0.8),
    (3.3, -1.5, 1.45, 1.15),
    (4.6, -0.5, 2.0, 1.45),
    (5.6, 0.6, 2.4, 1.35),
    (5.9, 1.6, 1.4, 0.85),
  ];
  for (final (i, u) in [0.3, 0.95, 1.55, 2.15, 2.75].indexed) {
    final k = u.floor(), f = u - k;
    final (y0, z0, w0, h0) = spine[k];
    final (y1, z1, w1, h1) = spine[k + 1];
    final mid = v(0, y0 + (y1 - y0) * f, z0 + (z1 - z0) * f);
    final w = w0 + (w1 - w0) * f, h = h0 + (h1 - h0) * f;
    final (ya, za, _, _) = spine[math.max(0, (u - 0.5).floor())];
    final (yb, zb, _, _) = spine[math.min(4, (u + 0.5).floor() + 1)];
    final tg = v(0, yb - ya, zb - za)..normalize();
    final up = tg.cross(v(1, 0, 0));
    const c = 0.5;
    r.add(
      yx(
        await pt('bonnet', _teal),
        mid + up * (h + 0.05),
        up + tg * 0.14,
        tg,
        s: 2 * w * c * 0.9 / 1.24,
      ),
    );
    final face = (1 - c) * math.sqrt(w * w + h * h);
    for (final sx in [-1.0, 1.0]) {
      final n = (v(sx * h, 0, 0) + up * w)..normalize();
      final down = v(sx * w, 0, 0) - up * h;
      final at =
          mid +
          v(sx * w * (1 + c) / 2, 0, 0) +
          up * (h * (1 + c) / 2) +
          n * 0.05;
      r.add(
        yx(
          await pt('bonnet', _cream),
          at,
          n + tg * 0.14,
          down,
          s: face * 0.9 / 0.67,
        ),
      );
      if (i == 1 || i == 3) {
        r.add(
          zy(
            await pt(i == 1 ? 'quarter' : 'door', i == 1 ? _cream : _teal),
            mid + v(sx * (w + 0.06), 0, 0),
            v(sx, 0, 0),
            up,
            s: i == 1 ? 1.15 : 2 * h * c * 0.88 / 1.08,
          ),
        );
      }
    }
    final spike = Node(scale: Vector3(1, 2.1, 1))..add(obj('sfCone'));
    r.add(
      frame(spike, mid + up * (h + 0.1), tg, up - tg * 0.3, s: 0.95 + i * 0.17),
    );
  }
  // The rump: a bumper.
  r.add(
    xy(
      await pt('bumperR', _yellow),
      v(0, 1.75, -2.5),
      v(0, -0.5, -1),
      v(0, 1, -0.5),
      s: 1.5,
    ),
  );
  for (final sx in [-1.0, 1.0]) {
    // The chest: a bonnet a side.
    r.add(
      yx(
        await pt('bonnet', _yellow),
        v(sx * 1.12, 4.95, 1.86),
        v(sx * 0.32, -0.25, 0.9),
        v(0, -1, -0.35),
        s: 1.9,
      ),
    );
  }
  // The belly: bumpers for ribs.
  for (final (i, (y, z)) in [
    (3.95, 1.02),
    (3.4, 0.48),
    (2.85, -0.12),
    (2.4, -0.5),
  ].indexed) {
    r.add(
      xy(
        await pt(i.isEven ? 'bumper' : 'bumperR', _cream),
        v(0, y, z),
        nf,
        t,
        s: 1.6 - i * 0.12,
      ),
    );
  }
  // The neck and head.
  r.add(loft([(v(0, 5.8, 1.5), 0.9, 0.65), (v(0, 5.7, 2.6), 0.8, 0.6)], _dark));
  r.add(
    frame(
      await scrapHead(),
      v(0, 5.7, 3.25),
      v(0, -0.22, 1),
      v(0, 1, 0.22),
      s: 1.2,
    ),
  );
  for (final sx in [-1.0, 1.0]) {
    // The shoulder: a tyre capped by a bonnet.
    r.add(wheel(sx * 3.0, 5.7, 0.7, 1.05, 0.9, rim: _chrome));
    r.add(
      yx(
        await pt('bonnet', _yellow),
        v(sx * 3.2, 6.55, 0.85),
        v(sx * 0.35, 0.85, 0.35),
        v(sx * 0.9, -0.4, 0),
        s: 1.6,
      ),
    );
    // The upper arm: a door down its outside.
    final sh = v(sx * 2.9, 5.6, 0.8), el = v(sx * 3.7, 3.6, 1.4);
    r.add(loft([(sh, 0.52, 0.52), (el, 0.46, 0.46)], _dark));
    final ua = (el - sh).normalized();
    r.add(
      zx(
        await pt('door', _cream),
        (sh + el) / 2.0 + v(sx * 0.52, 0, -0.1),
        v(sx, 0.3, 0),
        -ua,
        s: 1.3,
      ),
    );
    r.add(
      zx(
        await pt('wing', _teal),
        (sh + el) / 2.0 + v(-sx * 0.1, 0.05, 0.58),
        v(0, 0.3, 1),
        -ua,
        s: 1.45,
      ),
    );
    r.add(wheel(sx * 3.75, 3.5, 1.4, 0.72, 0.7, rim: _chrome));
    // The forearm, flaring to the wrist, in three doors.
    r.add(
      loft([
        (v(sx * 3.7, 3.5, 1.4), 0.5, 0.5),
        (v(sx * 3.75, 2.3, 2.5), 0.78, 0.74),
        (v(sx * 3.75, 1.4, 3.2), 0.9, 0.82),
      ], _dark),
    );
    final up = v(0, 0.76, -0.65), top = v(0, 0.65, 0.76);
    final mid = v(sx * 3.75, 2.3, 2.5);
    r.add(
      zy(
        await pt('door', _teal),
        mid + v(sx * 0.92, 0, 0),
        v(sx, 0, 0),
        up,
        s: 1.5,
      ),
    );
    r.add(zy(await pt('door', _cream), mid + top * 0.9, top, up, s: 1.5));
    r.add(
      zy(
        await pt('door', _teal),
        mid + v(-sx * 0.92, 0, 0),
        v(-sx, 0, 0),
        up,
        s: 1.5,
      ),
    );
    r.add(
      loft([
        (v(sx * 3.75, 1.62, 3.03), 1.05, 0.95),
        (v(sx * 3.75, 1.4, 3.22), 1.08, 0.98),
      ], _yellow),
    );
    r.add(
      frame(
        await scrapFist(paint: _yellow, paint2: _cream),
        v(sx * 3.75, 0, 3.95),
        v(-sx * 0.15, 0, 1),
        v(0, 1, 0),
        s: 1.1,
      ),
    );
    // Short bowed legs: a quarter panel on the thigh, a wheel for a
    // knee, a door on the shin, a foot of two wheels behind a bumper.
    final hip = v(sx * 1.0, 2.6, -1.7),
        knee = v(sx * 2.0, 1.6, -1.0),
        ankle = v(sx * 2.0, 0.7, -1.4);
    r.add(
      loft([(hip, 0.7, 0.7), (knee, 0.58, 0.58), (ankle, 0.5, 0.5)], _dark),
    );
    r.add(
      zy(
        await pt('quarter', _teal),
        v(sx * 2.25, 2.2, -1.3),
        v(sx, 0.2, 0.3),
        v(-sx * 0.6, 1, -0.5),
        s: 1.4,
      ),
    );
    r.add(wheel(knee.x, knee.y, knee.z, 0.75, 0.7, rim: _chrome));
    r.add(
      zx(
        await pt('door', _cream),
        (knee + ankle) / 2.0 + v(0, -0.05, 0.6),
        v(0, 0.3, 1),
        knee - ankle,
        s: 0.95,
      ),
    );
    r.add(at(await scrapFoot(_yellow), x: sx * 2.0, z: -1.2, yaw: sx * 0.2));
    // Exhaust stacks.
    r.add(bar(v(sx * 1.15, 6.2, -0.4), v(sx * 1.6, 8.4, -1.4), 0.17, _chrome));
    r.add(bar(v(sx * 1.6, 8.3, -1.4), v(sx * 1.62, 8.7, -1.48), 0.23, _dark));
  }
  return (
    name: 'Knuckle Wrecker',
    root: r,
    tall: 8.7,
    wide: 11.0,
    person: v(6.2, 0, 3.6),
    mid: v(0, 4.0, 0.6),
  );
}

/// A door (or any part made like one) facing [z], its long way [x].
Node zx(Node n, Vector3 pos, Vector3 z, Vector3 x, {double s = 1.5}) =>
    zy(n, pos, z, z.cross(x), s: s);

/// A bumper (or any part made like one) facing [x], its long way [z].
Node xz(Node n, Vector3 pos, Vector3 x, Vector3 z, {double s = 1.5}) =>
    xy(n, pos, x, z.cross(x), s: s);

/// A foot on y = 0, its toes to +z: two wheels behind a bumper.
Future<Node> scrapFoot(int paint, {double s = 1}) async {
  final r = Node();
  for (final dx in [-0.5, 0.5]) {
    r.add(zy(await part('wheel'), v(dx, 0.5, 0), _v3(_x), v(0, 1, 0), s: 1.9));
  }
  r.add(
    xy(
      await part('bumper', paint: paint),
      v(0, 0.36, 0.5),
      v(0, 0, 1),
      v(0, 1, 0),
      s: 0.95,
    ),
  );
  return Node(scale: Vector3.all(s))..add(r);
}

// ---------------------------------------------------------------- 2
/// A centipede: every segment a roof over two doors on a pair of
/// exhaust-pipe legs, rearing up to a bonnet-and-bumper head.
Future<Boss> centipede() async {
  final r = Node();
  final path = [
    v(-6.2, 0.95, 0.6),
    v(-5.0, 0.95, -0.9),
    v(-3.5, 0.95, -1.9),
    v(-1.8, 0.95, -2.0),
    v(-0.3, 0.95, -1.2),
    v(0.8, 1.05, 0.0),
    v(1.5, 1.7, 1.2),
    v(1.6, 3.0, 1.9),
    v(1.2, 4.4, 2.0),
    v(0.5, 5.6, 2.3),
  ];
  final paints = [_teal, _cream, _orange, _purple, _yellow];
  for (var i = 0; i < path.length; i++) {
    final p = path[i];
    final t =
        ((i + 1 < path.length ? path[i + 1] : p) - (i > 0 ? path[i - 1] : p))
            .normalized();
    final ref = v(0, 1, -1.4 * t.y);
    final u = (ref - t * ref.dot(t))..normalize();
    final side = t.cross(u);
    final k = 0.95 + 0.3 * i / path.length;
    r.add(
      loft([
        (p - t * 0.8, 0.62 * k, 0.5 * k),
        (p + t * 0.8, 0.62 * k, 0.5 * k),
      ], _dark),
    );
    if (i + 1 < path.length) {
      r.add(ball((p + path[i + 1]) / 2.0, 0.42 * k, _rustDark));
    }
    final c = paints[i % paints.length], c2 = paints[(i + 2) % paints.length];
    r.add(
      yx(
        await part('roof', paint: c),
        p + u * 0.62 * k,
        u + t * 0.12,
        t,
        s: 1.3 * k,
      ),
    );
    for (final sx in [-1.0, 1.0]) {
      final sd = side * sx;
      r.add(
        zx(
          await part('door', paint: c2),
          p + sd * 0.72 * k - u * 0.05,
          sd + u * 0.25,
          t,
          s: 1.05 * k,
        ),
      );
      final hip = p + sd * 0.6 * k - u * 0.2;
      final knee = hip + sd * 1.25 * k + u * 0.75 * k;
      final foot = hip + sd * 1.9 * k - u * (t.y > 0.4 ? 0.3 : 0.95) + t * 0.3;
      r.add(bar(hip, knee, 0.17 * k, _chrome));
      r.add(zy(await part('wheel'), knee, t, u, s: 1.1 * k));
      r.add(
        xz(
          await part('bumperR', paint: c),
          (knee + foot) / 2.0,
          sd,
          foot - knee,
          s: 1.0 * k,
        ),
      );
    }
    if (t.y > 0.4) {
      r.add(
        xy(
          await part('bumper', paint: _cream),
          p - u * 0.55 * k,
          -u,
          t,
          s: 1.0 * k,
        ),
      );
    }
  }
  // The tail: a pair of bumper pincers.
  for (final sx in [-1.0, 1.0]) {
    r.add(
      xz(
        await part('bumper', paint: _red),
        v(-7.1, 1.3, 1.2 + sx * 0.5),
        v(0, 1, 0),
        v(-0.8, 0.5, 0.8 + sx * 0.5),
        s: 1.3,
      ),
    );
  }
  // The head, and its bumper mandibles.
  final hp = v(0.1, 6.0, 3.3), hf = v(-0.05, -0.3, 1), hu = v(0, 1, 0.3);
  r.add(
    loft([(v(0.5, 5.6, 2.3), 0.6, 0.55), (hp - hf * 0.6, 0.7, 0.55)], _dark),
  );
  r.add(
    frame(await scrapHead(paint: _red, paint2: _yellow), hp, hf, hu, s: 1.15),
  );
  for (final sx in [-1.0, 1.0]) {
    r.add(
      xz(
        await part('bumper', paint: _cream),
        hp + v(sx * 1.35, -0.9, 0.9),
        v(sx, 0, 0.3),
        v(-sx * 0.35, -0.5, 1),
        s: 1.3,
      ),
    );
    r.add(
      bar(
        hp + v(sx * 0.6, 0.9, 0.2),
        hp + v(sx * 1.7, 2.6, 1.0),
        0.06,
        _chrome,
      ),
    );
    r.add(ball(hp + v(sx * 1.7, 2.6, 1.0), 0.16, _red, glow: true));
  }
  return (
    name: 'Pile-up',
    root: r,
    tall: 8.6,
    wide: 13.5,
    person: v(4.6, 0, 3.4),
    mid: v(-1.4, 4.0, 0.5),
  );
}

// ---------------------------------------------------------------- 3
/// An upright giant: a sound system for a chest, door-plated limbs, a
/// traffic light for a club.
Future<Boss> giant() async {
  final r = Node();
  final up = v(0, 1, 0), f = v(0, 0, 1);
  // The chest: a cabinet of speakers in a frame of doors.
  r.add(
    loft([
      (v(0, 3.9, 0), 1.2, 0.8),
      (v(0, 5.0, 0), 1.9, 1.0),
      (v(0, 7.3, 0), 2.1, 1.05),
    ], _rustDark),
  );
  r.add(
    at(speaker(2.5, 2.5, 0.6, cone: _dark, ring: _yellow), y: 6.1, z: 0.95),
  );
  for (final sx in [-1.0, 1.0]) {
    r.add(
      at(
        speaker(0.95, 0.95, 0.5, ring: _chrome),
        x: sx * 0.65,
        y: 4.35,
        z: 0.9,
      ),
    );
    r.add(
      zy(
        await part('door', paint: _purple),
        v(sx * 2.15, 6.2, 0.1),
        v(sx, 0, 0.15),
        up,
        s: 1.9,
      ),
    );
    r.add(
      zy(
        await part('quarter', paint: _teal),
        v(sx * 1.75, 4.5, 0.1),
        v(sx, -0.2, 0.2),
        up,
        s: 1.4,
      ),
    );
    // Over the shoulders: a bonnet, a tyre under it, a horn on top.
    r.add(wheel(sx * 2.9, 7.3, 0, 1.0, 0.85, rim: _chrome));
    r.add(
      yx(
        await part('bonnet', paint: _orange),
        v(sx * 2.9, 8.2, 0.05),
        v(sx * 0.35, 1, 0.1),
        v(sx, -0.35, 0),
        s: 2.0,
      ),
    );
    r.add(
      frame(
        speaker(0.9, 0.9, 0.7, ring: _yellow),
        v(sx * 2.6, 8.95, 0.2),
        v(sx * 0.3, 0.15, 1),
        up,
      ),
    );
  }
  // The back: roofs.
  r.add(
    yx(
      await part('roof', paint: _teal),
      v(0, 6.2, -1.1),
      v(0, 0.1, -1),
      up,
      s: 1.8,
    ),
  );
  r.add(
    yx(
      await part('bonnet', paint: _cream),
      v(0, 7.75, 0.75),
      v(0, 0.75, 0.66),
      v(0, -0.66, 0.75),
      s: 2.2,
    ),
  );
  // The head: small and low between the shoulders.
  r.add(
    frame(
      await scrapHead(body: 'retroCoupe', paint: _teal, paint2: _cream),
      v(0, 8.75, 0.5),
      v(0, -0.12, 1),
      up,
      s: 0.85,
    ),
  );
  // The hips: a bumper belt.
  r.add(loft([(v(0, 3.3, 0), 1.35, 0.8), (v(0, 4.0, 0), 1.2, 0.75)], _dark));
  r.add(
    xy(await part('bumper', paint: _yellow), v(0, 3.65, 0.8), f, up, s: 1.75),
  );
  for (final sx in [-1.0, 1.0]) {
    // The legs: a bonnet on the thigh, a wheel knee, a door shin.
    final hip = v(sx * 0.95, 3.3, 0),
        knee = v(sx * 1.3, 1.95, 0.35),
        ankle = v(sx * 1.4, 0.7, 0);
    r.add(
      loft([(hip, 0.6, 0.6), (knee, 0.5, 0.5), (ankle, 0.45, 0.45)], _dark),
    );
    r.add(
      yx(
        await part('bonnet', paint: _teal),
        (hip + knee) / 2.0 + v(sx * 0.1, 0, 0.62),
        v(0, 0.25, 1),
        knee - hip,
        s: 1.5,
      ),
    );
    r.add(wheel(knee.x, knee.y, knee.z, 0.6, 0.75));
    r.add(
      zx(
        await part('door', paint: _cream),
        (knee + ankle) / 2.0 + v(0, -0.1, 0.5),
        v(0, -0.2, 1),
        knee - ankle,
        s: 1.1,
      ),
    );
    r.add(
      at(
        await scrapFoot(_orange, s: 1.1),
        x: sx * 1.45,
        z: 0.05,
        yaw: sx * 0.15,
      ),
    );
  }
  // The arms: the right hangs to a fist, the left holds a traffic
  // light up as a club.
  Future<void> arm(double sx, Vector3 elbow, Vector3 wrist) async {
    final sh = v(sx * 2.9, 7.2, 0);
    r.add(loft([(sh, 0.5, 0.5), (elbow, 0.45, 0.45)], _dark));
    r.add(wheel(elbow.x, elbow.y, elbow.z, 0.62, 0.7));
    r.add(loft([(elbow, 0.48, 0.48), (wrist, 0.72, 0.72)], _dark));
    final a = (wrist - elbow).normalized();
    final out = v(sx, 0, 0), fw = a.cross(out)..normalize();
    final mid = (elbow + wrist) / 2.0 + a * 0.2;
    r.add(
      zx(
        await part('door', paint: _orange),
        (sh + elbow) / 2.0 + out * 0.55,
        out,
        elbow - sh,
        s: 1.25,
      ),
    );
    r.add(
      zx(await part('door', paint: _teal), mid + out * 0.72, out, a, s: 1.35),
    );
    r.add(
      zx(
        await part('door', paint: _cream),
        mid + fw * 0.72 * sx,
        fw * sx,
        a,
        s: 1.35,
      ),
    );
    r.add(
      zx(
        await part('door', paint: _purple),
        mid - fw * 0.72 * sx,
        fw * -sx,
        a,
        s: 1.35,
      ),
    );
  }

  await arm(1, v(3.7, 5.0, 0.2), v(3.8, 2.9, 0.9));
  r.add(
    frame(
      await scrapFist(paint: _red),
      v(3.8, 2.75, 0.95) - v(0, 1.9, 0) * 0.0,
      v(0, -1, 0.2),
      v(0, 0.2, 1),
      s: 0.95,
    ),
  );
  await arm(-1, v(-4.2, 6.2, 0.6), v(-4.6, 8.0, 1.5));
  r.add(
    frame(
      await scrapFist(paint: _red),
      v(-4.65, 8.2, 1.6),
      v(-0.2, 0.75, 0.6),
      v(0, -0.6, 0.75),
      s: 0.95,
    ),
  );
  r.add(
    frame(
      obj('sfTrafficLight'),
      v(-4.2, 8.6, 4.4),
      v(-0.3, 1, 0.2),
      v(0.25, -0.2, -1),
      s: 1.0,
    ),
  );
  return (
    name: 'Bass Tower',
    root: r,
    tall: 10.4,
    wide: 11.0,
    person: v(5.6, 0, 2.2),
    mid: v(-0.3, 5.1, 0.5),
  );
}

// ---------------------------------------------------------------- 4
/// A vulture: wings feathered in doors and bumpers, a breast of lapped
/// bonnets, a bonnet beak, a ruff of tyres.
Future<Boss> bird() async {
  final r = Node();
  final f = v(0, 0, 1);
  r.add(
    loft([
      (v(0, 3.3, -1.9), 0.7, 0.6),
      (v(0, 4.0, -0.9), 1.4, 1.2),
      (v(0, 4.9, 0.2), 1.6, 1.35),
      (v(0, 5.8, 0.9), 1.0, 0.85),
    ], _rustDark),
  );
  // The breast: bonnets lapped like a pigeon's.
  for (final (i, c) in [_cream, _teal, _cream].indexed) {
    r.add(
      yx(
        await part('bonnet', paint: c),
        v(0, 5.6 - i * 0.85, 1.62 - i * 0.42),
        v(0, 0.25 - i * 0.3, 1),
        v(0, -1, -0.3),
        s: 2.3 - i * 0.2,
      ),
    );
  }
  r.add(
    yx(
      await part('roof', paint: _purple),
      v(0, 5.7, -0.75),
      v(0, 0.8, -0.6),
      v(0, 0.6, 0.8),
      s: 1.9,
    ),
  );
  // The tail: a fan of doors.
  for (final k in [-1.0, 0.0, 1.0]) {
    final d = v(k * 0.55, -0.35, -1);
    r.add(
      zx(
        await part('door', paint: k == 0 ? _orange : _purple),
        v(k * 0.75, 3.1, -2.9),
        v(0, 1, -0.3),
        d,
        s: 1.5,
      ),
    );
  }
  // The neck, a ruff of tyres round its root, and the head.
  r.add(
    loft([
      (v(0, 5.8, 0.9), 0.55, 0.5),
      (v(0, 7.2, 0.9), 0.4, 0.4),
      (v(0, 8.3, 1.6), 0.36, 0.36),
      (v(0, 8.5, 2.6), 0.5, 0.48),
    ], 0xFFB86A5A),
  );
  for (var i = 0; i < 7; i++) {
    final a = i * math.pi * 2 / 7;
    r.add(
      zy(
        await part('wheel'),
        v(
          math.sin(a) * 0.85,
          6.15 + math.cos(a) * 0.12,
          0.9 + math.cos(a) * 0.8,
        ),
        v(math.cos(a), 0, -math.sin(a)),
        v(0, 1, 0),
        s: 1.5,
      ),
    );
  }
  final hp = v(0, 8.45, 2.9);
  r.add(loft([(hp - f * 0.5, 0.55, 0.5), (hp + f * 0.5, 0.5, 0.42)], _dark));
  r.add(
    yx(
      Node(scale: Vector3(1.5, 1, 0.75))
        ..add(await part('bonnet', paint: _red)),
      hp + v(0, 0.5, 0.0),
      v(0, 1, 0.15),
      f,
      s: 1.0,
    ),
  );
  // (The beak: a bonnet over a bonnet, hooked at the tip.)
  r.add(
    yx(
      Node(scale: Vector3(1.7, 1, 0.55))
        ..add(await part('bonnet', paint: _yellow)),
      hp + v(0, -0.05, 1.3),
      v(0, 0.9, 0.42),
      v(0, -0.42, 0.9),
      s: 1.45,
    ),
  );
  r.add(
    yx(
      Node(scale: Vector3(1.6, 1, 0.5))
        ..add(await part('bonnet', paint: _yellow)),
      hp + v(0, -0.5, 1.0),
      v(0, -1, 0.2),
      v(0, 0.2, 1),
      s: 1.0,
    ),
  );
  r.add(
    at(
      obj('sfCone'),
      x: 0,
      y: hp.y - 0.25,
      z: hp.z + 2.4,
      roll: math.pi,
      s: 0.7,
    ),
  );
  for (final sx in [-1.0, 1.0]) {
    r.add(ball(hp + v(sx * 0.52, 0.12, 0.25), 0.17, 0xFFFFD21F, glow: true));
    // The wings, half open: an arm of pipe, doors for the covert
    // feathers, bumpers for the long ones.
    final sh = v(sx * 1.4, 5.7, 0.2),
        el = v(sx * 3.4, 7.1, -0.3),
        tip = v(sx * 6.4, 6.3, -0.5);
    r.add(bar(sh, el, 0.26, _dark));
    r.add(bar(el, tip, 0.2, _dark));
    r.add(wheel(el.x, el.y, el.z, 0.5, 0.5));
    final cols = [_teal, _cream, _purple, _teal, _orange, _cream, _teal];
    for (var i = 0; i < 7; i++) {
      final t = i / 6;
      final root = t < 0.4
          ? sh + (el - sh) * (t / 0.4)
          : el + (tip - el) * ((t - 0.4) / 0.6);
      final d = v(sx * (0.05 + t * 0.6), -1, -0.08).normalized();
      r.add(
        zx(
          await part('door', paint: cols[i]),
          root + d * 0.95 + v(0, 0, 0.12 - i * 0.02),
          v(0, 0, 1),
          d,
          s: 1.65,
        ),
      );
      r.add(
        xz(
          await part(i.isEven ? 'bumper' : 'bumperR', paint: cols[(i + 3) % 7]),
          root + d * 2.7 + v(0, 0, -0.1),
          v(0, 0, 1),
          d,
          s: 1.7 + t * 0.5,
        ),
      );
    }
    // The legs: pipe, a wheel knee, three bumper talons.
    final hip = v(sx * 0.9, 3.7, -0.4),
        knee = v(sx * 1.2, 2.0, 0.3),
        foot = v(sx * 1.3, 0.3, -0.1);
    r.add(bar(hip, knee, 0.3, _dark));
    r.add(bar(knee, foot, 0.28, _yellow));
    r.add(
      zy(
        await part('quarter', paint: _teal),
        (hip + knee) / 2.0 + v(sx * 0.35, 0, 0),
        v(sx, 0, 0),
        hip - knee,
        s: 1.1,
      ),
    );
    r.add(wheel(knee.x, knee.y, knee.z, 0.5, 0.5));
    for (final a in [-0.5, 0.0, 0.5]) {
      final d = v(math.sin(a), 0, math.cos(a));
      r.add(
        xz(
          await part('bumperR', paint: _yellow),
          foot + d * 1.3 + v(0, 0.0, 0),
          v(0, 1, 0),
          d,
          s: 1.9,
        ),
      );
      r.add(
        frame(
          obj('sfCone'),
          foot + d * 2.7 + v(0, 0.05, 0),
          v(0, -1, 0),
          d,
          s: 0.9,
        ),
      );
    }
  }
  return (
    name: 'Scrap Vulture',
    root: r,
    tall: 9.3,
    wide: 13.6,
    person: v(4.4, 0, 2.6),
    mid: v(0, 4.6, 0),
  );
}

// ---------------------------------------------------------------- 5
/// A crab: a shell of lapped bonnets round a roof, bonnet pincers,
/// bumper-shinned legs, lamps on stalks.
Future<Boss> crab() async {
  final r = Node();
  r.add(
    loft([
      (v(0, 2.9, -2.3), 1.6, 0.8),
      (v(0, 3.5, -0.6), 2.9, 1.75),
      (v(0, 3.3, 0.9), 2.7, 1.5),
      (v(0, 2.7, 1.9), 1.7, 0.7),
    ], _rustDark),
  );
  // The shell: a roof on the crown, bonnets lapped round it.
  r.add(
    yx(
      await part('roof', body: 'keiVan', paint: _teal),
      v(0, 5.3, -0.3),
      v(0, 1, 0),
      v(0, 0, 1),
      s: 1.9,
    ),
  );
  final ring = [
    _orange,
    _cream,
    _purple,
    _teal,
    _cream,
    _orange,
    _purple,
    _cream,
  ];
  for (var i = 0; i < 8; i++) {
    final a = (i + 0.5) * math.pi / 4;
    final out = v(math.sin(a), 0, math.cos(a));
    final dir = v(out.x * 0.8, 0.6, out.z * 0.8);
    final pos = v(dir.x * 3.2, 3.5 + dir.y * 2.15, -0.2 + dir.z * 2.75);
    r.add(
      yx(
        await part('bonnet', paint: ring[i]),
        pos,
        v(out.x * 0.8, 0.6, out.z * 0.8),
        out + v(0, -1.3, 0),
        s: 2.2,
      ),
    );
  }
  for (var i = 0; i < 5; i++) {
    r.add(
      at(
        obj('sfCone'),
        x: -1.4 + i * 0.7,
        y: 5.35,
        z: -0.9 - (i - 2).abs() * 0.1,
        s: 0.75,
      ),
    );
  }
  // The face: a lamp strip, a bumper mouth, lamps on stalks.
  r.add(
    xy(
      await part('face', paint: _yellow),
      v(0, 2.75, 2.5),
      v(0, 0, 1),
      v(0, 1, 0),
      s: 1.6,
    ),
  );
  r.add(
    xy(
      await part('bumper', paint: _cream),
      v(0, 2.05, 2.5),
      v(0, -0.3, 1),
      v(0, 1, 0.3),
      s: 1.7,
    ),
  );
  for (var k = -3; k <= 3; k++) {
    r.add(
      at(obj('sfCone'), x: k * 0.36, y: 2.38, z: 2.72, roll: math.pi, s: 0.34),
    );
  }
  for (final sx in [-1.0, 1.0]) {
    final top = v(sx * 0.95, 5.3, 2.5);
    r.add(bar(v(sx * 0.7, 3.4, 2.0), top, 0.09, _chrome));
    r.add(
      xy(
        await part('face', body: 'keiTruck', paint: _red),
        top,
        v(0, -0.1, 1),
        v(0, 1, 0),
        s: 0.6,
      ),
    );
    // The pincers: an arm in doors, a claw of two bonnets and teeth.
    final sh = v(sx * 2.5, 2.7, 1.4),
        el = v(sx * 4.6, 3.3, 2.2),
        wr = v(sx * 4.3, 2.6, 4.2);
    r.add(loft([(sh, 0.5, 0.5), (el, 0.55, 0.55)], _dark));
    r.add(wheel(el.x, el.y, el.z, 0.75, 0.8));
    r.add(loft([(el, 0.55, 0.55), (wr, 0.8, 0.75)], _dark));
    r.add(
      zx(
        await part('door', paint: _teal),
        (sh + el) / 2.0 + v(0, 0.55, 0.1),
        v(0, 1, 0.2),
        el - sh,
        s: 1.5,
      ),
    );
    final a = (wr - el).normalized();
    r.add(
      zx(
        await part('door', paint: _orange),
        (el + wr) / 2.0 + v(0, 0.78, 0),
        v(0, 1, 0),
        a,
        s: 1.6,
      ),
    );
    r.add(
      zx(
        await part('door', paint: _cream),
        (el + wr) / 2.0 + v(sx * 0.78, 0, 0),
        v(sx, 0, 0),
        a,
        s: 1.6,
      ),
    );
    final c = sx < 0 ? 1.25 : 1.0;
    r.add(
      loft([
        (wr, 0.85 * c, 0.8 * c),
        (wr + a * 0.9 * c, 0.9 * c, 0.6 * c),
      ], _dark),
    );
    final hand = wr + a * 0.8 * c;
    r.add(
      yx(
        await part('bonnet', paint: _red),
        hand + a * 1.0 * c + v(0, 0.75 * c, 0),
        v(0, 1, 0) - a * 0.75,
        a + v(0, 0.75, 0),
        s: 2.5 * c,
      ),
    );
    r.add(
      yx(
        await part('bonnet', paint: _red),
        hand + a * 0.8 * c + v(0, -0.6 * c, 0),
        v(0, -1, 0) - a * 0.5,
        a + v(0, -0.5, 0),
        s: 2.0 * c,
      ),
    );
    for (var k = -1; k <= 1; k++) {
      r.add(
        frame(
          obj('sfCone'),
          hand + a * 1.75 * c + v(k * 0.75 * c, 0.42 * c, 0),
          v(0, -1, 0),
          a,
          s: 0.55 * c,
        ),
      );
    }
    // Three legs a side: pipe up to a wheel knee, a bumper shin down.
    for (var i = 0; i < 3; i++) {
      final z = 0.7 - i * 1.25;
      final hip = v(sx * 2.4, 2.6, z);
      final knee = v(
        sx * (4.3 + (i == 1 ? 0.5 : 0)),
        4.3 - i * 0.2,
        z - i * 0.5,
      );
      final foot = v(sx * (5.5 + (i == 1 ? 0.6 : 0)), 0, z - i * 0.9 + 0.3);
      r.add(bar(hip, knee, 0.24, _dark));
      r.add(zy(await part('wheel'), knee, v(0, 0, 1), v(0, 1, 0), s: 2.0));
      r.add(bar(knee, foot, 0.15, _dark));
      final d = foot - knee;
      r.add(
        xz(
          await part('bumper', paint: i == 1 ? _cream : _teal),
          knee + d * 0.5 + v(sx * 0.2, 0, 0),
          v(sx, 0.35, 0),
          d,
          s: 2.2,
        ),
      );
      r.add(
        zx(
          await part('wing', paint: _purple),
          (hip + knee) / 2.0 + v(0, 0.3, 0),
          v(-sx * 0.4, 1, 0),
          knee - hip,
          s: 1.5,
        ),
      );
    }
  }
  return (
    name: 'Bonnet Crab',
    root: r,
    tall: 5.9,
    wide: 13.6,
    person: v(6.6, 0, 3.4),
    mid: v(0, 2.8, 1.0),
  );
}

// ----------------------------------------------------------------

/// CLIP=true: lists the car parts that cut through each other (how
/// many edges of one pass through the other, and how far the deepest
/// pokes out the far side).
const _clip = bool.fromEnvironment('CLIP');

typedef _Tris = ({String name, List<Vector3> p, Vector3 lo, Vector3 hi});

List<_Tris> _partTris(Node root) {
  final out = <_Tris>[];
  void walk(Node n, Matrix4 parent, List<Vector3>? into) {
    final world = parent * n.local;
    var mine = into;
    if (mine == null && n.name.startsWith('part:')) {
      mine = <Vector3>[];
    }
    final m = n.mesh;
    if (mine != null && m != null && n.visible) {
      for (final i in m.indices) {
        mine.add(
          world.transformed3(
            Vector3(
              m.positions[i * 3],
              m.positions[i * 3 + 1],
              m.positions[i * 3 + 2],
            ),
          ),
        );
      }
    }
    for (final c in n.children) {
      walk(c, world, mine);
    }
    if (into == null && mine != null && mine.isNotEmpty) {
      final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
      for (final q in mine) {
        Vector3.min(lo, q, lo);
        Vector3.max(hi, q, hi);
      }
      final c = (lo + hi) / 2.0;
      out.add((
        name:
            '${n.name.substring(5)} @(${c.x.toStringAsFixed(1)}, '
            '${c.y.toStringAsFixed(1)}, ${c.z.toStringAsFixed(1)})',
        p: mine,
        lo: lo,
        hi: hi,
      ));
    }
  }

  walk(root, Matrix4.identity(), null);
  return out;
}

/// How far the edge [a]-[b] pokes through the triangle [t0] [t1] [t2]
/// (the shorter end's distance from its plane), or 0 if it misses.
double _poke(Vector3 a, Vector3 b, Vector3 t0, Vector3 t1, Vector3 t2) {
  final n = (t1 - t0).cross(t2 - t0);
  final len = n.length;
  if (len < 1e-9) return 0;
  n.scale(1 / len);
  final da = (a - t0).dot(n), db = (b - t0).dot(n);
  if (da * db >= 0) return 0;
  final hit = a + (b - a) * (da / (da - db));
  for (final (p, q) in [(t0, t1), (t1, t2), (t2, t0)]) {
    if ((q - p).cross(hit - p).dot(n) < 0) return 0;
  }
  return math.min(da.abs(), db.abs());
}

void _clipReport(Node root) {
  final parts = _partTris(root);
  final lines = <(double, String)>[];
  for (var i = 0; i < parts.length; i++) {
    for (var j = i + 1; j < parts.length; j++) {
      final a = parts[i], b = parts[j];
      if (a.lo.x > b.hi.x ||
          b.lo.x > a.hi.x ||
          a.lo.y > b.hi.y ||
          b.lo.y > a.hi.y ||
          a.lo.z > b.hi.z ||
          b.lo.z > a.hi.z) {
        continue;
      }
      var worst = 0.0, n = 0;
      for (final (e, t) in [(a.p, b.p), (b.p, a.p)]) {
        for (var x = 0; x < e.length; x += 3) {
          for (var y = 0; y < t.length; y += 3) {
            for (var k = 0; k < 3; k++) {
              final d = _poke(
                e[x + k],
                e[x + (k + 1) % 3],
                t[y],
                t[y + 1],
                t[y + 2],
              );
              if (d > 0.03) {
                n++;
                worst = math.max(worst, d);
              }
            }
          }
        }
      }
      if (n > 0) {
        lines.add((
          worst,
          'CLIP ${(worst * 100).round()} cm x$n: ${a.name} / ${b.name}',
        ));
      }
    }
  }
  lines.sort((p, q) => q.$1.compareTo(p.$1));
  // ignore: avoid_print
  print('CLIPS ${lines.length} of ${parts.length} parts');
  for (final l in lines) {
    // ignore: avoid_print
    print(l.$2);
  }
}

Camera _look(Vector3 from, Vector3 to, double fov) {
  final dd = to - from;
  return Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: 0.2,
  )..position = from;
}

final _renderer = GpuRenderer();

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  int color = 0xFFF4F4F6,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            fontFamily: 'Inter',
            fontSize: size,
            fontWeight: ui.FontWeight.w700,
          ),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(color)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Bold.otf',
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    'C:/Windows/Fonts/arialbd.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

void main() {
  test('junkyard boss: rough versions', () async {
    await _fonts();
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    final makers = <Future<Boss> Function()>[ape, centipede, giant, bird, crab];
    final want = _only.isEmpty
        ? [for (var i = 0; i < makers.length; i++) i]
        : [for (final s in _only.split(',')) int.parse(s) - 1];
    const cw = 760.0, ch = 620.0, head = 0.0;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    const rows = _fourSides ? 2 : 1;
    final w = cw * 2, h = head + ch * want.length * rows;
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF14151A),
    );
    final spec = castDesigns.first.toSpec();
    for (final (row, i) in want.indexed) {
      final b = await makers[i]();
      if (_clip) _clipReport(b.root);
      final person = await instantiateFacet(
        FacetModel.build(spec, FacetLook.ps1),
      );
      relaxArms(person);
      person.root.position = b.person;
      final scene =
          Scene(
              sky: 0xFF8FB4D8,
              skyHorizon: 0xFFE9D9B8,
              ambient: 0xFF7C8494,
              sunColor: 0xFFFFF0D8,
              sunDirection: Vector3(-0.5, -1, -0.65),
              fogColor: 0xFFE9D9B8,
              fogNear: 60,
              fogFar: 240,
            )
            ..root.add(
              Node(
                mesh: planeMesh(240, 240),
                material: Surface(color: 0xFF8D8478),
                layer: -1,
              ),
            )
            ..root.add(b.root)
            ..root.add(person.root);
      final span = math.max(b.tall * 1.24, b.wide * 0.98);
      const fov = 30.0;
      final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
      final mid = b.mid;
      for (final (n, yaw)
          in (_fourSides
                  ? [0.0, 0.72, math.pi / 2, math.pi - 0.6]
                  : [0.0, 0.72])
              .indexed) {
        final col = n % 2, sub = n ~/ 2;
        final from =
            mid +
            Vector3(math.sin(yaw) * dist, b.tall * 0.12, math.cos(yaw) * dist);
        final img = await _renderer.renderImage(
          scene,
          _look(from, mid, fov),
          RenderOptions.clean.copyWith(drawDistance: 400),
          width: cw.round(),
          height: ch.round(),
        );
        canvas.drawImage(
          img,
          ui.Offset(col * cw, head + (row * rows + sub) * ch),
          ui.Paint(),
        );
      }
      _text(canvas, '${i + 1}', 18, head + row * rows * ch + 2, size: 92);
      _text(canvas, b.name, 96, head + row * rows * ch + 52, size: 30);
      _text(
        canvas,
        '${b.tall.toStringAsFixed(0)} m tall',
        98,
        head + row * rows * ch + 90,
        size: 18,
        color: 0xFFD8DCE4,
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(0, head + (row + 1) * rows * ch - 3, w, 3),
        ui.Paint()..color = const ui.Color(0xFF14151A),
      );
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/boss_versions${_only.isEmpty ? '' : '_$_only'}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 20)));
}
