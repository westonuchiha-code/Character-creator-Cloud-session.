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

// Scrap colours.
const _rust = 0xFF8E4B2A;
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
const _blue = 0xFF2F62B8;
const _lime = 0xFF9BC53D;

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

/// A wreck of [body], its middle at the origin, its nose at +z.
Future<Node> car(
  String body,
  int paint, {
  String stage = 'wrecked',
  int? paint2,
  List<String> spare = const [],
}) async {
  final key = '$body $paint $stage $paint2 $spare';
  final m = _cars[key] ??= () {
    var d = CarKit.repair(
      CarDesign(
        name: body,
        parts: {'body': body},
        colors: {'paint': paint, 'paint2': ?paint2},
      ),
    );
    d = d.copyWith(
      damage: {
        for (final p in damagePartsFor(d))
          if (!spare.any(p.id.startsWith)) p.id: stage,
      },
    );
    return buildCarModel(CarKit.repair(d));
  }();
  final c = await instantiateCar(m, lit: true);
  final b = m.bounds;
  c.root.position = Vector3(
    -(b[0] + b[3]) / 2,
    -(b[1] + b[4]) / 2,
    -(b[2] + b[5]) / 2,
  );
  // (A car's nose is at +x.)
  return Node(rotation: Quaternion.axisAngle(Vector3(0, 1, 0), -math.pi / 2))
    ..add(c.root);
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

// ---------------------------------------------------------------- 1
/// A hunched ape that walks on whole cars for fists.
Future<Boss> ape() async {
  final r = Node();
  // The trunk, hunched forward, a van welded down its back.
  r.add(
    loft([
      (v(0, 2.3, -1.9), 1.1, 0.9),
      (v(0, 3.3, -1.5), 1.6, 1.3),
      (v(0, 4.6, -0.5), 2.2, 1.6),
      (v(0, 5.6, 0.6), 2.6, 1.5),
      (v(0, 5.9, 1.6), 1.5, 0.9),
    ], _rust),
  );
  r.add(
    at(
      await car('keiVan', _teal, paint2: _cream),
      y: 5.25,
      z: -1.25,
      up: 0.78,
      s: 1.3,
    ),
  );
  r.add(at(obj('sfBarricade'), y: 3.9, z: 1.05, up: -0.75, s: 1.0));
  // Head: a roadster's nose, low between the shoulders, a jaw of cones.
  r.add(
    loft([(v(0, 5.7, 1.5), 1.0, 0.75), (v(0, 5.6, 2.7), 0.85, 0.6)], _rustDark),
  );
  r.add(
    at(
      await car('roadster', _yellow, spare: ['headlight']),
      y: 5.75,
      z: 3.1,
      up: -0.3,
      s: 0.92,
    ),
  );
  r.add(
    loft([
      (v(0, 4.6, 2.3), 0.78, 0.24),
      (v(0, 4.25, 3.5), 0.75, 0.22),
      (v(0, 4.2, 4.3), 0.62, 0.17),
    ], _steel),
  );
  r.add(at(teeth(5, 1.0, down: false, s: 0.5), y: 4.32, z: 4.15));
  r.add(at(teeth(4, 0.85, s: 0.42), y: 4.92, z: 4.35, up: -0.3));
  // Chest plates and a belt of tyres.
  for (final sx in [-1.0, 1.0]) {
    r.add(
      loft([
        (v(sx * 1.25, 5.35, 1.75), 1.05, 0.2),
        (v(sx * 1.1, 4.3, 1.45), 0.95, 0.2),
        (v(sx * 0.8, 3.6, 0.75), 0.6, 0.18),
      ], sx < 0 ? _teal : _cream),
    );
    r.add(wheel(sx * 1.55, 2.75, -1.35, 0.62, 0.5));
  }
  r.add(wheel(0, 2.6, -0.95, 0.7, 0.6, rim: _chrome));
  for (final sx in [-1.0, 1.0]) {
    // Shoulder tyre, upper arm, elbow, a flared forearm in a vending
    // machine's shell, a hatchback for a fist.
    r.add(wheel(sx * 3.0, 5.7, 0.7, 1.15, 0.9, rim: _chrome));
    r.add(
      loft([
        (v(sx * 2.9, 5.6, 0.8), 0.6, 0.6),
        (v(sx * 3.7, 3.6, 1.4), 0.5, 0.5),
      ], _rustDark),
    );
    r.add(wheel(sx * 3.75, 3.5, 1.4, 0.75, 0.7));
    r.add(
      loft([
        (v(sx * 3.7, 3.5, 1.4), 0.55, 0.55),
        (v(sx * 3.75, 2.3, 2.5), 0.85, 0.8),
        (v(sx * 3.75, 1.3, 3.3), 1.0, 0.9),
      ], _steel),
    );
    r.add(
      loft([
        (v(sx * 3.75, 1.75, 2.93), 1.0, 0.92),
        (v(sx * 3.75, 1.5, 3.14), 1.04, 0.95),
      ], _yellow),
    );
    r.add(
      at(
        obj('grVending'),
        x: sx * 4.55,
        y: 0.9,
        z: 3.0,
        yaw: sx * math.pi / 2,
        roll: -sx * 0.75,
        s: 1.25,
      ),
    );
    r.add(
      at(
        await car('hotHatch', sx < 0 ? _red : _orange, stage: 'damaged'),
        x: sx * 3.75,
        y: 0.62,
        z: 4.0,
        yaw: -sx * 0.18,
        s: 0.82,
      ),
    );
    // Short bowed legs on tyre feet.
    r.add(
      loft([
        (v(sx * 1.0, 2.6, -1.7), 0.75, 0.75),
        (v(sx * 2.0, 1.6, -1.0), 0.62, 0.62),
        (v(sx * 2.0, 0.6, -1.4), 0.55, 0.55),
      ], _rustDark),
    );
    r.add(wheel(sx * 2.05, 1.6, -1.0, 0.8, 0.7));
    r.add(at(tyreStack(2, 0.95, w: 0.4), x: sx * 2.0, z: -1.2));
    // Exhaust stacks.
    r.add(bar(v(sx * 0.9, 5.9, -0.6), v(sx * 1.3, 8.0, -1.5), 0.19, _chrome));
    r.add(bar(v(sx * 1.3, 7.9, -1.5), v(sx * 1.32, 8.25, -1.56), 0.24, _dark));
  }
  r.add(at(obj('sfSignRoad'), x: 0, y: 6.0, z: -2.2, up: 0.5, s: 0.9));
  return (
    name: 'Knuckle Wrecker',
    root: r,
    tall: 8.4,
    wide: 11.0,
    person: v(6.2, 0, 3.6),
    mid: v(0, 3.9, 1.0),
  );
}

// ---------------------------------------------------------------- 2
/// A centipede of wrecked cars on jointed legs, its front reared.
Future<Boss> centipede() async {
  final r = Node();
  const bodies = [
    'retroCoupe',
    'keiVan',
    'hotHatch',
    'tallWagon',
    'keiTruck',
    'microVan',
    'roadster',
  ];
  const paints = [_red, _cream, _purple, _yellow, _teal, _orange, _blue];
  final p = [
    v(0, 5.4, 3.6),
    v(0, 3.9, 1.6),
    v(0.5, 2.2, -0.7),
    v(1.9, 1.55, -3.2),
    v(3.8, 1.55, -5.5),
    v(4.0, 1.55, -8.4),
    v(2.0, 1.55, -10.7),
  ];
  // What holds them together: a spine through every car.
  r.add(loft([for (final c in p) (c + v(0, -0.15, 0), 0.55, 0.5)], _rustDark));
  for (var i = 0; i < p.length; i++) {
    final a = p[math.max(0, i - 1)], b = p[math.min(p.length - 1, i + 1)];
    final d = a - b;
    var yaw = math.atan2(d.x, d.z);
    var up = math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z));
    if (i == 0) (yaw, up) = (0, -0.38);
    r.add(
      at(
        await car(
          bodies[i],
          paints[i],
          spare: i == 0 ? ['headlight'] : const [],
        ),
        x: p[i].x,
        y: p[i].y,
        z: p[i].z,
        yaw: yaw,
        up: up,
        s: 0.9,
      ),
    );
    final side = v(math.cos(yaw), 0, -math.sin(yaw));
    for (final sx in [-1.0, 1.0]) {
      if (i == 1 || i == 2 && false) {
        // The reared part: its legs held up as claws.
        final hip = p[i] + side * (sx * 0.7);
        final knee = p[i] + v(sx * 2.3, 0.9, 1.3);
        final tip = p[i] + v(sx * 1.5, -0.9, 2.6);
        r.add(leg(hip, knee, tip, 0.17, _yellow));
        r.add(
          at(obj('sfCone'), x: tip.x, y: tip.y, z: tip.z, up: -2.2, s: 0.6),
        );
      } else if (i > 1) {
        final hip = p[i] + side * (sx * 0.7) + v(0, -0.2, 0);
        final swing = (i.isEven ? 0.6 : -0.6) * sx;
        final knee = p[i] + side * (sx * 2.5) + v(0, 1.6, swing * 0.5);
        final foot = p[i] + side * (sx * 3.4) + v(0, -p[i].y, swing);
        r.add(leg(hip, knee, foot, 0.17, _yellow));
        r.add(at(tyre(0.4, 0.3), x: foot.x, y: 0.15, z: foot.z));
      }
    }
    if (i > 1 && i < p.length - 1) {
      r.add(
        at(
          obj(i.isEven ? 'sfSignRoad' : 'sfSignBlade'),
          x: p[i].x,
          y: p[i].y + 0.45,
          z: p[i].z,
          yaw: yaw,
          s: 0.85,
        ),
      );
    }
  }
  // The head: mandibles, feelers with lamps, teeth.
  final h = p[0];
  for (final sx in [-1.0, 1.0]) {
    r.add(
      loft([
        (h + v(sx * 0.7, -0.75, 0.9), 0.24, 0.24),
        (h + v(sx * 1.8, -1.6, 1.9), 0.2, 0.2),
        (h + v(sx * 1.2, -2.3, 2.9), 0.14, 0.14),
        (h + v(sx * 0.35, -2.5, 3.3), 0.05, 0.05),
      ], _yellow),
    );
    r.add(
      bar(h + v(sx * 0.5, 0.5, 0.6), h + v(sx * 1.3, 1.6, 1.7), 0.06, _dark),
    );
    r.add(ball(h + v(sx * 1.3, 1.6, 1.7), 0.24, 0xFFFFD75A, glow: true));
  }
  r.add(
    at(teeth(4, 0.9, s: 0.42), x: h.x, y: h.y - 0.95, z: h.z + 1.15, up: -0.38),
  );
  // The tail: a traffic light held up like a sting.
  final t = p.last;
  r.add(bar(t + v(-0.8, 0.2, -0.8), t + v(-2.2, 2.4, -1.4), 0.18, _rustDark));
  r.add(
    at(
      obj('sfTrafficLight'),
      x: t.x - 2.2,
      y: t.y + 0.6,
      z: t.z - 1.4,
      roll: 0.5,
      yaw: 2.2,
      s: 0.6,
    ),
  );
  return (
    name: 'Pile-up',
    root: r,
    tall: 8.4,
    wide: 15.5,
    person: v(-3.6, 0, 2.4),
    mid: v(1.2, 3.3, -3.0),
  );
}

// ---------------------------------------------------------------- 3
/// An upright giant whose chest is a sound system.
Future<Boss> giant() async {
  final r = Node();
  for (final sx in [-1.0, 1.0]) {
    // Legs: a thigh, a knee tyre, a shin of tyres behind an arcade
    // cabinet, a wide foot.
    r.add(
      loft([
        (v(sx * 1.3, 3.7, 0), 0.8, 0.8),
        (v(sx * 1.5, 2.1, 0.1), 0.7, 0.7),
      ], _steel),
    );
    r.add(wheel(sx * 1.5, 2.1, 0.15, 0.95, 1.0, rim: _chrome));
    r.add(at(tyreStack(4, 0.8, w: 0.46), x: sx * 1.5, z: -0.25));
    r.add(at(obj('grArcade'), x: sx * 1.5, z: 0.55, s: 1.05));
    r.add(at(box(1.7, 0.45, 2.6, _yellow), x: sx * 1.5, y: 0.22, z: 0.6));
    r.add(at(box(1.74, 0.2, 0.5, _dark), x: sx * 1.5, y: 0.3, z: 1.75));
  }
  // Hips.
  r.add(at(box(4.5, 0.9, 2.0, _steel), y: 3.5));
  r.add(at(obj('sfBarricade'), y: 3.05, z: 1.05, s: 1.1));
  // Chest: four cabinets, a sub in the middle, a roll cage round it.
  r.add(at(speaker(2.3, 2.1, 1.7, cone: _orange), x: -1.2, y: 5.1, z: 0.25));
  r.add(at(speaker(2.3, 2.1, 1.7, cone: _orange), x: 1.2, y: 5.1, z: 0.25));
  r.add(at(speaker(2.0, 1.5, 1.6), x: -1.4, y: 6.95, z: 0.1, roll: 0.06));
  r.add(at(speaker(2.0, 1.5, 1.6), x: 1.4, y: 6.95, z: 0.1, roll: -0.06));
  r.add(
    at(speaker(1.2, 1.2, 0.5, cone: _purple, ring: _yellow), y: 6.1, z: 1.15),
  );
  for (final sx in [-1.0, 1.0]) {
    r.add(bar(v(sx * 2.45, 3.9, 1.15), v(sx * 2.5, 7.85, 0.95), 0.1, _yellow));
    r.add(
      bar(v(sx * 2.45, 3.9, -0.75), v(sx * 2.5, 7.85, -0.75), 0.1, _yellow),
    );
    r.add(bar(v(sx * 2.5, 7.85, 0.95), v(sx * 2.5, 7.85, -0.75), 0.1, _yellow));
  }
  r.add(bar(v(-2.5, 7.85, 0.95), v(2.5, 7.85, 0.95), 0.1, _yellow));
  // Head: a boombox, an aerial.
  r.add(at(obj('obBoombox'), y: 7.9, z: 0.3, s: 5.2));
  r.add(bar(v(1.3, 9.2, 0.2), v(2.2, 11.4, -0.2), 0.05, _chrome));
  for (final sx in [-1.0, 1.0]) {
    // Shoulder tyres with a traffic light each for a horn; arms: a
    // vending machine for a forearm, a barrel for a fist.
    r.add(wheel(sx * 3.15, 7.25, 0.2, 1.0, 0.9, rim: _chrome));
    r.add(
      at(
        obj('sfTrafficLight'),
        x: sx * 3.0,
        y: 7.9,
        z: -0.3,
        yaw: sx * 0.5,
        roll: -sx * 0.3,
        s: 0.42,
      ),
    );
    r.add(
      loft([
        (v(sx * 3.2, 7.2, 0.2), 0.5, 0.5),
        (v(sx * 4.3, 5.2, 0.6), 0.45, 0.45),
      ], _rust),
    );
    r.add(wheel(sx * 4.3, 5.2, 0.6, 0.7, 0.75));
    r.add(
      at(
        obj('grVending'),
        x: sx * 4.35,
        y: 2.7,
        z: 0.7,
        up: 0.06,
        roll: sx * 0.05,
        s: 1.3,
      ),
    );
    r.add(at(obj('tkBarrel'), x: sx * 4.35, y: 1.45, z: 0.75, s: 1.45));
    r.add(at(teeth(3, 0.9, s: 0.5), x: sx * 4.35, y: 1.5, z: 0.75));
  }
  // A mast on the back.
  r.add(bar(v(-1.6, 7.6, -0.9), v(-1.9, 10.6, -1.2), 0.07, _steel));
  r.add(at(obj('sfSignRoad'), x: -1.9, y: 8.5, z: -1.2, s: 0.8));
  return (
    name: 'Bass Tower',
    root: r,
    tall: 11.6,
    wide: 11.0,
    person: v(6.0, 0, 2.2),
    mid: v(0, 5.4, 0),
  );
}

// ---------------------------------------------------------------- 4
/// A tow-truck bird: a truck body on two tall legs, a crane neck, wings
/// of street signs.
Future<Boss> bird() async {
  final r = Node();
  r.add(
    at(
      await car('keiTruck', _yellow, paint2: _dark, stage: 'damaged'),
      y: 5.0,
      z: -0.2,
      up: 0.5,
      s: 1.35,
    ),
  );
  // A keel under the truck, so it is a body and not a truck on sticks.
  r.add(
    loft([
      (v(0, 5.6, 1.6), 0.7, 0.5),
      (v(0, 4.3, 0.2), 1.0, 0.8),
      (v(0, 3.9, -1.6), 0.8, 0.6),
      (v(0, 4.4, -2.8), 0.3, 0.25),
    ], _rustDark),
  );
  for (final sx in [-1.0, 1.0]) {
    // Legs: a drumstick, back-kneed, three cone claws and a spur.
    final hip = v(sx * 1.0, 4.3, -0.7);
    final knee = v(sx * 1.4, 2.5, -2.3);
    final ankle = v(sx * 1.4, 0.4, -0.2);
    r.add(loft([(hip, 0.7, 0.7), (knee, 0.3, 0.3)], _rust));
    r.add(bar(knee, ankle, 0.2, _steel));
    r.add(ball(knee, 0.4, _yellow));
    r.add(wheel(hip.x * 1.5, hip.y, hip.z, 0.65, 0.5));
    for (final (dx, dz) in [
      (0.0, 1.7),
      (sx * 1.0, 1.3),
      (-sx * 0.8, 1.3),
      (0.0, -1.1),
    ]) {
      final toe = ankle + v(dx, -0.25, dz);
      r.add(bar(ankle, toe, 0.14, _yellow));
      r.add(at(obj('sfCone'), x: toe.x, z: toe.z, s: 0.55));
    }
    // Wings: an arm, and a fan of signs for feathers, half open.
    final shoulder = v(sx * 1.1, 5.8, 0.3), wrist = v(sx * 3.6, 7.2, -0.9);
    r.add(
      loft(
        [(shoulder, 0.35, 0.35), (wrist, 0.22, 0.22)],
        _rust,
        side: v(0, 0, 1),
      ),
    );
    for (var i = 0; i < 7; i++) {
      final f = i / 6;
      final root = shoulder + (wrist - shoulder) * (0.15 + f * 0.85);
      r.add(
        at(
          obj(i.isEven ? 'sfSignBlade' : 'sfSignRoad'),
          x: root.x,
          y: root.y,
          z: root.z,
          roll: -sx * (math.pi - 0.25 - f * 0.75),
          up: 0.25 + f * 0.2,
          s: 1.05 + f * 0.35,
        ),
      );
    }
  }
  // The neck: a crane boom of two rails and braces, in an S.
  final pts = [v(0, 6.1, 1.3), v(0, 7.9, 2.7), v(0, 9.7, 2.6), v(0, 10.7, 3.6)];
  for (var i = 0; i < pts.length - 1; i++) {
    for (final sx in [-1.0, 1.0]) {
      r.add(
        bar(
          pts[i] + v(sx * 0.42, 0, 0),
          pts[i + 1] + v(sx * 0.42, 0, 0),
          0.11,
          _yellow,
        ),
      );
    }
    for (var k = 0; k < 3; k++) {
      final a = pts[i] + (pts[i + 1] - pts[i]) * (k / 3);
      final b = pts[i] + (pts[i + 1] - pts[i]) * ((k + 1) / 3);
      r.add(
        bar(
          a + v(k.isEven ? -0.4 : 0.4, 0, 0),
          b + v(k.isEven ? 0.4 : -0.4, 0, 0),
          0.05,
          _dark,
        ),
      );
    }
    r.add(ball(pts[i], 0.3, _dark));
  }
  // The head: a cab block, a cone beak, lamp eyes, the tow hook.
  final hd = pts.last + v(0, 0.3, 0.5);
  r.add(
    loft([
      (hd + v(0, 0.1, -0.9), 0.6, 0.55),
      (hd + v(0, 0, 0.1), 0.72, 0.6),
      (hd + v(0, -0.35, 1.0), 0.5, 0.35),
    ], _yellow),
  );
  r.add(
    loft([
      (hd + v(0, -0.3, 0.8), 0.42, 0.3),
      (hd + v(0, -1.0, 2.3), 0.2, 0.14),
      (hd + v(0, -1.7, 2.9), 0.03, 0.03),
    ], _orange),
  );
  r.add(
    loft([
      (hd + v(0, -0.7, 0.6), 0.34, 0.14),
      (hd + v(0, -1.3, 2.0), 0.14, 0.07),
    ], _rustDark),
  );
  for (final sx in [-1.0, 1.0]) {
    r.add(ball(hd + v(sx * 0.68, 0.2, 0.25), 0.26, 0xFFFF5A3A, glow: true));
    r.add(
      bar(hd + v(sx * 0.3, 0.5, -0.6), hd + v(sx * 0.8, 1.3, -1.5), 0.06, _red),
    );
  }
  r.add(bar(hd + v(0, -0.5, -0.5), hd + v(0, -2.0, -0.4), 0.04, _dark));
  r.add(
    at(
      tyre(0.32, 0.1, rim: _dark),
      x: hd.x,
      y: hd.y - 2.2,
      z: hd.z - 0.4,
      up: math.pi / 2,
    ),
  );
  // Tail: three sign posts.
  for (final a in [-0.45, 0.0, 0.45]) {
    r.add(at(obj('sfSignPost'), y: 4.5, z: -2.6, yaw: a, up: 1.95, s: 1.15));
  }
  return (
    name: 'Tow Vulture',
    root: r,
    tall: 12.2,
    wide: 12.5,
    person: v(3.8, 0, 2.6),
    mid: v(0, 5.6, 0.3),
  );
}

// ---------------------------------------------------------------- 5
/// A crab under a shipping container, one great claw of two cars.
Future<Boss> crab() async {
  final r = Node();
  // The shell: a container across its back, tipped up behind, junk on
  // top.
  r.add(
    at(
      obj('inContainer'),
      y: 2.1,
      z: -1.2,
      yaw: math.pi / 2,
      roll: 0.1,
      s: 1.2,
    ),
  );
  r.add(
    at(
      await car('microVan', _cream, paint2: _red),
      x: -1.6,
      y: 6.0,
      z: -1.4,
      yaw: 0.5,
      roll: 0.08,
      s: 1.0,
    ),
  );
  r.add(at(tyreStack(3, 0.8), x: 1.8, y: 5.3, z: -1.3));
  r.add(at(obj('sfSignRoad'), x: 3.0, y: 5.2, z: -1.6, roll: -0.25, s: 1.0));
  // An underbelly.
  r.add(
    loft(
      [
        (v(-3.4, 2.0, -1.0), 1.3, 0.5),
        (v(0, 1.7, -0.8), 1.7, 0.7),
        (v(3.4, 2.0, -1.0), 1.3, 0.5),
      ],
      _rustDark,
      side: v(0, 0, 1),
    ),
  );
  // The face: a 4x4's front peering out from under it.
  r.add(
    at(
      await car(
        'kei4x4',
        _lime,
        paint2: _dark,
        stage: 'damaged',
        spare: ['headlight'],
      ),
      y: 1.75,
      z: 1.0,
      up: 0.1,
      s: 1.25,
    ),
  );
  r.add(at(teeth(6, 1.5, s: 0.42), y: 1.3, z: 3.05));
  for (final sx in [-1.0, 1.0]) {
    // Eyes: traffic lights on stalks.
    r.add(
      at(
        obj('sfTrafficLight'),
        x: sx * 0.8,
        y: 2.5,
        z: 1.3,
        yaw: sx * 0.35,
        roll: -sx * 0.28,
        s: 0.5,
      ),
    );
    // Legs: three a side, knees high.
    for (var i = 0; i < 3; i++) {
      final z = 0.2 - i * 1.3;
      final hip = v(sx * 3.7, 2.7, z);
      final knee = v(sx * (5.9 + i * 0.2), 4.9 - i * 0.3, z - i * 0.4);
      final foot = v(sx * (7.2 + i * 0.3), 0, z - 0.3 - i * 1.1);
      r.add(loft([(hip, 0.4, 0.4), (knee, 0.3, 0.3)], _rust, side: v(0, 0, 1)));
      r.add(
        loft(
          [
            (knee, 0.3, 0.3),
            (foot + v(0, 0.5, 0), 0.16, 0.16),
            (foot, 0.03, 0.03),
          ],
          _rust,
          side: v(0, 0, 1),
        ),
      );
      r.add(ball(knee, 0.48, _yellow));
    }
  }
  // The claws: two cars for jaws, on a thick arm.
  Future<void> claw(
    double sx,
    double s,
    String upper,
    String lower,
    int c1,
    int c2,
  ) async {
    final sh = v(sx * 2.6, 2.4, 0.6);
    final el = v(sx * 4.6, 3.3, 2.6);
    final wr = v(sx * 3.9, 2.5, 4.4);
    r.add(loft([(sh, 0.5 * s, 0.5 * s), (el, 0.45 * s, 0.45 * s)], _rust));
    r.add(loft([(el, 0.45 * s, 0.45 * s), (wr, 0.7 * s, 0.7 * s)], _steel));
    r.add(wheel(el.x, el.y, el.z, 0.85 * s, 0.8 * s, rim: _chrome));
    r.add(wheel(wr.x, wr.y, wr.z, 1.0 * s, 1.2 * s));
    r.add(
      at(
        await car(upper, c1),
        x: wr.x,
        y: wr.y + 0.95 * s,
        z: wr.z + 1.7 * s,
        up: 0.2,
        yaw: -sx * 0.12,
        s: 1.1 * s,
      ),
    );
    r.add(
      at(
        await car(lower, c2),
        x: wr.x,
        y: wr.y - 0.75 * s,
        z: wr.z + 1.6 * s,
        up: -0.12,
        roll: math.pi,
        yaw: -sx * 0.12,
        s: 1.0 * s,
      ),
    );
    r.add(
      at(
        teeth(3, 0.9 * s, down: false, s: 0.45 * s),
        x: wr.x,
        y: wr.y - 0.5 * s,
        z: wr.z + 3.0 * s,
      ),
    );
  }

  await claw(1, 1, 'gullwingCoupe', 'retroCoupe', _red, _orange);
  await claw(-1, 0.6, 'roadster', 'roadster', _blue, _purple);
  return (
    name: 'Container Crab',
    root: r,
    tall: 7.4,
    wide: 13.5,
    person: v(-5.6, 0, 6.2),
    mid: v(0, 3.0, 1.2),
  );
}

// ----------------------------------------------------------------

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
    final w = cw * 2, h = head + ch * want.length;
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF14151A),
    );
    final spec = castDesigns.first.toSpec();
    for (final (row, i) in want.indexed) {
      final b = await makers[i]();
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
      for (final (col, yaw) in [0.0, 0.72].indexed) {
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
        canvas.drawImage(img, ui.Offset(col * cw, head + row * ch), ui.Paint());
      }
      _text(canvas, '${i + 1}', 18, head + row * ch + 2, size: 92);
      _text(canvas, b.name, 96, head + row * ch + 52, size: 30);
      _text(
        canvas,
        '${b.tall.toStringAsFixed(0)} m tall',
        98,
        head + row * ch + 90,
        size: 18,
        color: 0xFFD8DCE4,
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(0, head + (row + 1) * ch - 3, w, 3),
        ui.Paint()..color = const ui.Color(0xFF14151A),
      );
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/boss_versions${_only.isEmpty ? '' : '_$_only'}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 20)));
}
