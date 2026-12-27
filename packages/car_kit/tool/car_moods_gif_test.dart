// Car mood GIFs (an experiment, to find the feel): a car acting a mood
// with nothing but what a car has: its body on its springs, its wheels,
// its lamps, its doors and lids, its exhaust.
//   happy.gif, attack.gif, hurt.gif, poisoned.gif, asleep.gif,
//   knocked_out.gif   one car each, 480 x 360, 20 frames a second, looping
//   strip_<mood>.png  every few frames side by side, to read the acting
//
// What is only here, not in the cars:
// - the body moving on its springs: the car's pieces that are not wheels
//   are put under one node, raised, pitched and rolled; each wheel stays
//   on the ground until the body has risen past its travel, then hangs
//   from it. How deep each wheel goes into its arch is checked against
//   car_kit's wheelRoom and printed;
// - each front wheel turned on its own (toe in, toe out);
// - the whole car tipped over as one piece (the knock-out);
// - the ground shadow, the lamps' glow (a soft disc over each lit lamp
//   that faces the camera) and the sleeper's bubble, all drawn flat;
// - the smoke, sparks, bubbles and stars are vfx_kit's flipbooks, drawn
//   as cards at their place in the scene.
// The light baked into the car's colours is not baked again as the body
// moves (it is right for a car standing level).
//
// Run: flutter test tool/car_moods_gif_test.dart
//        --enable-impeller --enable-flutter-gpu --dart-define=OUT=<dir>
//      (ACTS=happy,asleep to choose; STRIPS=<dir> for the strips.)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/wheel_room.dart' show wheelRoom;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:skid_kit/skid_kit.dart' as skid;
import 'package:vfx_kit/vfx_kit.dart' as vfx;

part 'car_moods_glass.dart';
part 'car_moods_more.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _strips = String.fromEnvironment('STRIPS', defaultValue: '');
const _acts = String.fromEnvironment('ACTS', defaultValue: '');
const _fps = 20;
const _w = 480, _h = 360;
const _floor = 0xFF7E7C8A, _line = 0xFF6E6C7A;
const _key = 0xFFFF00FF;
const _look = RenderOptions(lowRes: 0, wobble: false, fog: false);
const _fov = 14.0;

/// How far a wheel hangs below where it stands before it leaves the
/// ground with the body (metres).
const _droop = 0.06;

// ---------------------------------------------------------------- timing

/// How a key is come to from the one before it.
enum E {
  /// Evenly.
  lin,

  /// Slow away, fast in (a fall, a wind-up let go).
  inn,

  /// Fast away, slow in (thrown up, coming to rest).
  out,

  /// Slow at both ends.
  io,

  /// Past it and back (a door flung open).
  back,

  /// Held, then there at once.
  step,
}

typedef K = (double t, double v, E e);

double _ease(E e, double u) => switch (e) {
  E.lin => u,
  E.inn => u * u,
  E.out => 1 - (1 - u) * (1 - u),
  E.io => u * u * (3 - 2 * u),
  E.back => 1 + 2.4 * math.pow(u - 1, 3) + 1.4 * math.pow(u - 1, 2),
  E.step => u < 1 ? 0 : 1,
};

/// The value at [t] of a channel keyed by [ks] (in time order).
double key(double t, List<K> ks) {
  if (t <= ks.first.$1) return ks.first.$2;
  for (var i = 1; i < ks.length; i++) {
    final (t1, v1, e) = ks[i];
    if (t <= t1) {
      final (t0, v0, _) = ks[i - 1];
      return v0 + (v1 - v0) * _ease(e, (t - t0) / (t1 - t0));
    }
  }
  return ks.last.$2;
}

/// A thrown hop: up from 0 at [t0] to [high] and back down at [t0] + [dur].
double hop(double t, double t0, double dur, double high) {
  final u = (t - t0) / dur;
  return u <= 0 || u >= 1 ? 0 : high * 4 * u * (1 - u);
}

/// A spring let go at [t0]: swings [amp] at [hz], dying off by [damp].
/// Starts at 0 going the way of [amp].
double spring(double t, double t0, double amp, double hz, double damp) {
  final a = t - t0;
  return a <= 0
      ? 0
      : amp * math.exp(-damp * a) * math.sin(2 * math.pi * hz * a);
}

double _wave(double t, double period, [double phase = 0]) =>
    math.sin(2 * math.pi * (t / period + phase));

// ------------------------------------------------------------------ pose

/// What a car is doing at one moment.
class Pose {
  /// Where the whole car is on the ground (car space: nose +X, right +Z)
  /// and which way it is turned (radians, to its left is positive); how
  /// far it is off the ground, and tipped over sideways as one piece
  /// (radians, onto its right side is positive).
  double x = 0, z = 0, yaw = 0, y = 0, tip = 0;

  /// The body on its springs: how far it is up over the front axle and
  /// over the rear axle (metres, down is negative), and rolled (radians,
  /// right side down is positive).
  double front = 0, rear = 0, roll = 0;

  /// The front wheels: steered (to the left is positive), and each turned
  /// in toward the other ([toe] positive) or out.
  double steer = 0, toe = 0;

  /// How far the wheels have rolled (radians): front, rear.
  double spinF = 0, spinR = 0;

  /// What is open (0..1 by part id), the lamps, the pop-up lamps' lids.
  final open = <String, double>{};
  CarLights lights = const CarLights(beam: Beam.low);

  /// The sleeper's bubble (its radius, metres; 0 none).
  double bubble = 0;

  /// Each pop-up lamp's own lid (0 shut to 1 up; [lidL] the car's left).
  /// Null: both as [open] says.
  double? lidL, lidR;

  /// An emote bubble over its roof (vfx_kit's emotes), popped up 0..1.
  String? emote;
  double emoteK = 0;

  /// Tears from its lamps (0..1), thrown up in two arcs if [fountain];
  /// colour in its cheeks (0..1).
  double tears = 0, blush = 0;
  bool fountain = false;

  /// Strands holding it to the ground (0..1).
  double web = 0;

  /// The car's colour drained (0..1), then laid over with [tint] by
  /// [tintK].
  double grey = 0, tintK = 0;
  int tint = 0xFFFFFFFF;

  /// Fog over its windscreen (0..1), and seconds since its washers began
  /// (null: no wipers drawn).
  double fog = 0;
  double? wash;

  /// How much of the rubber its driven wheels left is still there (0..1),
  /// laid from [marksFrom] on.
  double marks = 0, marksFrom = 0;

  /// The whole picture lightened (a hit's flash), 0..1.
  double flash = 0;

  /// Both axles together.
  set heave(double v) {
    front += v;
    rear += v;
  }

  /// Rolled on over the ground by [dx] metres (the wheels turn with it).
  void roll_(double dx, double radius) {
    spinF -= dx / radius;
    spinR -= dx / radius;
  }
}

/// A flipbook played once (or round and round) at a place.
class Fx {
  Fx(
    this.fx,
    this.at, {
    this.on = 'nose',
    this.off,
    this.scale = 1,
    this.tint = 0xFFFFFFFF,
    this.behind = false,
    this.drift,
    this.stay = false,
    this.until = double.infinity,
    this.rate = 1,
    this.inside = false,
    this.aim,
  });
  final vfx.VfxEffect fx;

  /// When it starts (seconds).
  final double at;

  /// The point of the car it starts at ('nose', 'roof', 'exhaust',
  /// 'rearWheel', 'mid'; 'ground': the ground under its middle), and how
  /// far from it (along the car as it stands, not as it is tipped).
  final String on;
  final Vector3? off;
  final double scale;
  final int tint;

  /// The car hides it where the car is in front of it.
  final bool behind;

  /// How it moves on after it starts (metres a second, world).
  final Vector3? drift;

  /// It stays on the car (stars round a roof) instead of where it began.
  final bool stay;
  final double until;

  /// In the cabin: seen through its windows only.
  final bool inside;

  /// Which way it points, along the car (an aimed effect, a flame out of
  /// a pipe).
  final Vector3? aim;

  /// How fast it plays.
  final double rate;
}

/// One mood: a car, how long, how it is seen, and the acting.
class Act {
  Act(
    this.name,
    this.body,
    this.paint,
    this.seconds,
    this.pose, {
    this.parts = const {},
    this.fx = const [],
    this.yaw = 0.82,
    this.pitch = -0.2,
    this.span = 3.7,
    this.target,
    this.dissolve = 0,
  });
  final String name, body;
  final int paint;
  final double seconds;
  final Map<String, String> parts;
  final void Function(Pose p, double t, Rig r) pose;
  final List<Fx> fx;
  final double yaw, pitch, span;
  final Vector3? target;

  /// The last frames faded into the first (an act that does not come
  /// back to where it began).
  final int dissolve;
}

// ------------------------------------------------------------------- rig

Mesh _flat(List<(double, double)> pts, {double y = 0}) {
  // A fan round the middle of [pts] (x, z), facing up.
  final n = pts.length;
  final pos = Float32List((n + 1) * 3), nor = Float32List((n + 1) * 3);
  final ix = Uint32List(n * 3);
  var mx = 0.0, mz = 0.0;
  for (final (x, z) in pts) {
    mx += x / n;
    mz += z / n;
  }
  pos[0] = mx;
  pos[2] = mz;
  for (var i = 0; i <= n; i++) {
    nor[i * 3 + 1] = 1;
    pos[i * 3 + 1] = y;
  }
  for (var i = 0; i < n; i++) {
    pos[(i + 1) * 3] = pts[i].$1;
    pos[(i + 1) * 3 + 2] = pts[i].$2;
    ix[i * 3] = 0;
    ix[i * 3 + 1] = 1 + (i + 1) % n;
    ix[i * 3 + 2] = 1 + i;
  }
  return Mesh(
    positions: pos,
    normals: nor,
    uvs: Float32List((n + 1) * 2),
    indices: ix,
  );
}

/// [v] turned by [q], the way a node with that rotation turns its
/// children.
Vector3 _turn(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);

int _mix(int a, int b, double k) {
  int ch(int s) =>
      (((a >> s) & 0xFF) + (((b >> s) & 0xFF) - ((a >> s) & 0xFF)) * k).round();
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// A car set up to act: its body under one node on its springs, its
/// wheels on the ground.
class Rig {
  Rig(this.car) {
    final m = car.model;
    final byName = <String, Node>{};
    final parentOf = <Node, Node>{};
    void walk(Node n) {
      byName[n.name] = n;
      for (final c in n.children) {
        parentOf[c] = n;
        walk(c);
      }
    }

    walk(car.root);
    // (What stands on the ground: the wheels and what turns or stays
    // with them. Everything else is the body.)
    final grounded = <Node>{};
    final wheelPieces = <CarPiece>[];
    for (final p in m.pieces) {
      final n = byName[p.name];
      if (n == null) continue;
      if (p.wheel || p.unsprung || p.kingpin != null || p.ground) {
        grounded.add(n);
        if (!p.ground) _corners.add(_Corner(p, n));
        if (p.wheel) wheelPieces.add(p);
      }
    }
    final hubs = [for (final p in wheelPieces) p.position];
    xF = hubs.map((h) => h.x).reduce(math.max);
    xR = hubs.map((h) => h.x).reduce(math.min);
    hubY = hubs.first.y;
    radius = hubY;
    track = hubs.map((h) => h.z.abs()).reduce(math.max) * 2;
    final parent =
        car.root.children.length == 1 &&
            car.root.children.first.name == 'car.lean'
        ? car.root.children.first
        : car.root;
    for (final n in [...parent.children]) {
      if (grounded.contains(n)) continue;
      parent.children.remove(n);
      sprung.add(n);
    }
    parent.add(sprung);
    // How far each wheel can rise into its arch.
    for (final c in _corners.where((c) => c.piece.wheel)) {
      final mine = [
        for (final p in wheelPieces)
          if ((p.position - c.piece.position).length < 0.05) p,
      ];
      c.room = wheelRoom(mine, m.pieces).outer;
    }
    room = _corners
        .where((c) => c.piece.wheel)
        .map((c) => c.room)
        .reduce(math.min);
    // Points of the car the effects start from.
    final ex = m.mounts.all
        .whereType<PointMount>()
        .where((p) => p.kind == MountKind.exhaust)
        .firstOrNull;
    final b = m.body;
    final seat = byName['seat_${m.driverSeat.id}']?.position;
    final roofX = seat?.x ?? (b.id == 'keiTruck' ? b.length * 0.22 : 0.0);
    for (final (name, at) in [
      ('exhaust', ex?.at ?? Vector3(-b.length / 2, 0.25, -0.4)),
      ('nose', Vector3(b.length / 2, 0.5, 0)),
      ('roof', Vector3(roofX, b.height, 0)),
      ('rearWheel', Vector3(xR, 0.05, 0)),
      ('mid', Vector3(0, b.height * 0.5, 0)),
    ]) {
      points[name] = sprung.add(Node(name: 'point.$name', position: at));
    }
    for (final p in m.pieces) {
      final l = p.lamp, n = byName[p.name];
      if (l == null || n == null || p.mesh.positions.isEmpty) continue;
      if (!const {
        LampKind.head,
        LampKind.high,
        LampKind.indicator,
        LampKind.tail,
        LampKind.reverse,
        LampKind.fog,
      }.contains(l.kind)) {
        continue;
      }
      final ps = p.mesh.positions;
      final mid = Vector3.zero();
      for (var i = 0; i + 2 < ps.length; i += 3) {
        mid.add(Vector3(ps[i], ps[i + 1], ps[i + 2]));
      }
      mid.scale(3 / ps.length);
      lamps.add((
        l,
        n.add(Node(name: 'point.${p.name}', position: mid)),
        p.position.x + mid.x > 0,
      ));
    }
    // Each side's pop-up lamp pieces: moved on their one lid by hand, so
    // that one can shut without the other.
    for (final p in m.pieces) {
      final n = byName[p.name];
      if (p.mover != 'lamps' || n == null || p.mesh.positions.isEmpty) continue;
      final z =
          n.position.z +
          [
                for (var i = 2; i < p.mesh.positions.length; i += 3)
                  p.mesh.positions[i],
              ].reduce((a, b) => a + b) /
              (p.mesh.positions.length / 3);
      _lid = parentOf[n];
      _lids.add((n, n.position.clone(), n.rotation.clone(), z > 0));
    }
    // Its eyes, from the nose: the middle of each side's head lamps.
    for (final z in const [-1.0, 1.0]) {
      final sum = Vector3.zero();
      var n = 0;
      for (final p in m.pieces) {
        if (p.lamp?.kind != LampKind.head || p.position.x < 0) continue;
        final ps = p.mesh.positions;
        for (var i = 0; i + 2 < ps.length; i += 3) {
          final v = p.position + Vector3(ps[i], ps[i + 1], ps[i + 2]);
          if (v.z * z <= 0) continue;
          sum.add(v);
          n++;
        }
      }
      eyes[z] = n == 0
          ? Vector3(0, 0.1, z * b.width * 0.32)
          : sum / n.toDouble() - Vector3(b.length / 2, 0.5, 0);
    }
    stage.add(car.root);
    // The shadow on the ground under it.
    List<(double, double)> blob(double k) => [
      for (var i = 0; i < 28; i++)
        () {
          final a = i / 28 * 2 * math.pi;
          final c = math.cos(a), s = math.sin(a);
          double sq(double v) => v.sign * math.pow(v.abs(), 0.55);
          return (
            sq(c) * b.length / 2 * 1.0 * k,
            sq(s) * b.width / 2 * 1.04 * k,
          );
        }(),
    ];
    for (final (i, k) in [1.1, 0.98, 0.84].indexed) {
      shadow.add(
        Node(
          name: 'shadow.$i',
          mesh: _flat(blob(k), y: 0.002 + i * 0.001),
          material: Surface(
            color: _mix(_floor, 0xFF1C1C26, 0.28 + i * 0.2),
            lit: false,
            fogged: false,
            doubleSided: true,
          ),
          layer: -1,
        ),
      );
    }
  }

  final Car car;

  /// The pop-up lamps' one lid, and each piece on it: where it is on the
  /// lid, and whether it is the right one's.
  Node? _lid;
  final _lids = <(Node, Vector3, Quaternion, bool)>[];

  /// How the whole car is turned on the ground, as posed.
  Quaternion turned = Quaternion.identity();

  /// The ground under its middle, as posed.
  Vector3 where = Vector3.zero();

  /// Each lamp that shines: what it is, a point at its middle, and
  /// whether it faces forward.
  final lamps = <(CarLamp, Node, bool)>[];
  final stage = Node(name: 'stage');
  final sprung = Node(name: 'sprung');
  final shadow = Node(name: 'shadow');
  final points = <String, Node>{};
  final eyes = <double, Vector3>{};
  late final screen = _Screen(car.model);
  final _corners = <_Corner>[];
  late final double xF, xR, hubY, radius, track, room;
  double get wheelbase => xF - xR;

  /// The deepest any wheel went into its arch in the act, against its
  /// room (metres; positive: room to spare).
  double spare = double.infinity;

  void apply(Pose p) {
    // The whole car: turned, and tipped about its middle so that its
    // lowest edge is on the ground.
    final body = car.model.body;
    turned = Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw);
    where = Vector3(p.x, 0, p.z);
    final rot = turned * Quaternion.axisAngle(Vector3(1, 0, 0), p.tip);
    final si = math.sin(p.tip).abs(), co = math.cos(p.tip).abs();
    final middle = body.width / 2 * si + body.height / 2 * co + p.y;
    stage
      ..rotation = rot
      ..position =
          Vector3(p.x, middle, p.z) -
          _turn(rot, Vector3(0, body.height / 2, 0));
    shadow
      ..position = Vector3(p.x, 0, p.z)
      ..rotation = turned;
    // The body: up by the mean of the two axles, pitched by their
    // difference, about the middle of the wheelbase at hub height.
    final pitch = math.atan2(p.front - p.rear, wheelbase);
    final q =
        Quaternion.axisAngle(Vector3(0, 0, 1), pitch) *
        Quaternion.axisAngle(Vector3(1, 0, 0), p.roll);
    final c = Vector3((xF + xR) / 2, hubY, 0);
    final up = Vector3(0, (p.front + p.rear) / 2, 0);
    // (Down on its stops: no wheel goes further into its arch than there
    // is room for, however low the act asks.)
    var over = 0.0;
    for (final cn in _corners.where((c) => c.piece.wheel)) {
      final home = cn.piece.position;
      over = math.max(over, -cn.room - (_turn(q, home - c) + c + up - home).y);
    }
    up.y += over;
    sprung
      ..rotation = q
      ..position = c - _turn(q, c) + up;
    final high = math.max(0.0, (p.front + p.rear) / 2) + p.y;
    final double small = 1 - math.min(0.2, high * 0.3);
    shadow.scale = Vector3(
      small,
      1,
      small * (body.width * co + body.height * si) / body.width,
    );
    for (final cn in _corners) {
      final home = cn.piece.position;
      // (How far the body has moved over this wheel.)
      final rise = (_turn(q, home - c) + c + up - home).y;
      final lift = math.max(0.0, rise - _droop);
      if (cn.piece.wheel && lift == 0) {
        spare = math.min(spare, cn.room + rise);
      }
      final front = home.x > 0;
      var at = home.clone();
      var turn = Quaternion.identity();
      if (cn.piece.kingpin case final k?) {
        final a = p.steer + (home.z > 0 ? p.toe : -p.toe);
        final d = home - k;
        final co = math.cos(a), si = math.sin(a);
        at = k + Vector3(d.x * co + d.z * si, d.y, d.z * co - d.x * si);
        turn = Quaternion.axisAngle(Vector3(0, 1, 0), a);
      }
      cn.node
        ..position = at + Vector3(0, lift, 0)
        ..rotation = cn.piece.wheel
            ? turn *
                  Quaternion.axisAngle(cn.piece.axle, front ? p.spinF : p.spinR)
            : turn;
    }
    final lid = _lid;
    if (lid != null && p.lidL != null && p.lidR != null) {
      (Vector3, Quaternion) at(double v) {
        car.pose = CarPose({'lamps': v});
        return (lid.position.clone(), lid.rotation.clone());
      }

      final left = at(p.lidL!), right = at(p.lidR!);
      // (What is behind the lids is drawn while they are up.)
      p.open['lamps'] = math.max(p.lidL!, p.lidR!);
      car.pose = CarPose(p.open, p.lights);
      final back = lid.rotation.conjugated();
      for (final (n, home, turn, isRight) in _lids) {
        final (at, q) = isRight ? right : left;
        n
          ..position = _turn(back, at + _turn(q, home) - lid.position)
          ..rotation = back * q * turn;
      }
    } else {
      for (final (n, home, turn, _) in _lids) {
        n
          ..position = home.clone()
          ..rotation = turn.clone();
      }
      car.pose = CarPose(p.open, p.lights);
    }
  }

  /// Where the point [name] of the car is in the scene, as posed.
  Vector3 at(String name, [Vector3? off]) {
    if (name == 'ground') {
      // (Under the car's middle, whichever way up it is.)
      return where + _turn(turned, off ?? Vector3.zero());
    }
    var out = Vector3.zero();
    final want = points[name]!;
    stage.visit(Matrix4.identity(), (n, world) {
      if (identical(n, want)) {
        out = world.transformed3(Vector3.zero());
      }
    });
    if (off != null) {
      // (Offsets are along the car as it stands on the ground.)
      out += _turn(turned, off);
    }
    return out;
  }
}

extension on Node {
  /// How far up the lid is that this lamp's point is on (1: on none).
  double parentLid(Rig rig, Pose p) {
    for (final (n, _, _, isRight) in rig._lids) {
      if (identical(n, this) || n.children.contains(this)) {
        return (isRight ? p.lidR : p.lidL) ?? 1;
      }
    }
    return 1;
  }
}

class _Corner {
  _Corner(this.piece, this.node);
  final CarPiece piece;
  final Node node;
  double room = 0.5;
}

// ---------------------------------------------------------------- acting
//
// Each act is written the way a body is animated: a wind-up before every
// move, the move itself fast, then the weight arriving late (the body
// goes on down after the wheels have stopped, and swings back up past
// level before it rests).

/// The engine ticking over: a tremble too small to read as a move.
void _idle(Pose p, double t) {
  p.heave = 0.0025 * _wave(t, 0.1);
  p.roll += 0.0015 * _wave(t, 0.1, 0.25);
}

// HAPPY (Hot Hatch): a dog greeting you. It bows (nose down, tail up),
// then rocks nose and tail in turn, getting higher; then wags (rolling
// side to side, wheels swinging, lamps winking left and right); then one
// jump off all four.
void _happy(Pose p, double t, Rig r) {
  _idle(p, t);
  // (The rocking: each landing throws the other end up.)
  const f1 = 0.24, r1 = 0.52, f2 = 0.82, r2 = 1.12, wag0 = 1.46, wag1 = 2.2;
  const j0 = 2.26, j1 = 2.42, jLand = 2.76;
  // The bow before the first hop.
  p.front += key(t, [
    (0, 0, E.io),
    (0.14, -0.08, E.out),
    (f1, -0.09, E.lin),
    (f1 + 0.04, 0, E.out),
  ]);
  p.rear += key(t, [(0, 0, E.io), (0.2, 0.035, E.io), (f1 + 0.1, 0, E.io)]);
  p.front += hop(t, f1, 0.28, 0.25) + hop(t, f2, 0.3, 0.34);
  p.rear += hop(t, r1, 0.3, 0.24) + hop(t, r2, 0.32, 0.29);
  // (The end that is down is pushed into its springs as the other goes.)
  p.rear += -hop(t, f1, 0.2, 0.05) - hop(t, f2, 0.2, 0.06);
  p.front += -hop(t, r1, 0.2, 0.05) - hop(t, r2, 0.2, 0.05);
  for (final land in [f1 + 0.28, f2 + 0.3]) {
    p.front += spring(t, land, -0.065, 3.6, 9);
  }
  for (final land in [r1 + 0.3, r2 + 0.32]) {
    p.rear += spring(t, land, -0.06, 3.6, 9);
  }
  // The wag.
  final wag = key(t, [
    (wag0, 0, E.lin),
    (wag0 + 0.12, 1, E.out),
    (wag1 - 0.15, 1, E.lin),
    (wag1, 0, E.io),
  ]);
  final sw = math.sin(2 * math.pi * 3.6 * (t - wag0));
  p.roll += 0.078 * wag * sw;
  p.steer = 0.45 * wag * math.sin(2 * math.pi * 3.6 * (t - wag0) - 0.9);
  p.z += 0.045 * wag * math.sin(2 * math.pi * 3.6 * (t - wag0) - 0.5);
  p.yaw += 0.035 * wag * math.sin(2 * math.pi * 3.6 * (t - wag0) - 0.5);
  // The jump: down, off the ground, the body arriving after the wheels.
  p.heave = key(t, [
    (wag1 - 0.05, 0, E.io),
    (j0 + 0.04, -0.03, E.io),
    (j1, -0.09, E.out),
    (j1 + 0.03, 0, E.out),
  ]);
  p.heave = hop(t, j1, jLand - j1, 0.4);
  p.heave = spring(t, jLand, -0.085, 3.4, 9);
  p.front += hop(t, j1, jLand - j1, 0.07);
  // Lamps: wide awake; high beam at the top of each hop, a wink a side
  // through the wag.
  final top = [
    f1 + 0.14,
    f2 + 0.15,
    (j1 + jLand) / 2,
  ].any((a) => (t - a).abs() < 0.09);
  p.open['lamps'] = 1;
  p.lights = CarLights(
    beam: top ? Beam.high : Beam.low,
    indicate: wag > 0.3
        ? (sw > 0 ? Indicate.right : Indicate.left)
        : Indicate.off,
    fogs: top,
  );
}

// ATTACK (Kei Truck): a bull. It backs off and rears (nose up, sat on
// its rear springs), paws the ground (rear wheels spinning, smoke), lamps
// up to high; charges with its front wheels off the ground; stops dead on
// the target (nose down, tail kicked up into the air); bounces off it,
// and backs away to its mark with its reversing lamps on.
const _aStart = -0.6, _aBack = -0.95, _aHit = 0.62;
void _attack(Pose p, double t, Rig r) {
  _idle(p, t);
  const coil = 0.5, go = 0.88, hit = 1.06, off = 1.5, home0 = 1.7;
  const home1 = 2.6;
  final x = key(t, [
    (0.1, _aStart, E.io),
    (coil, _aBack, E.io),
    (go, _aBack - 0.04, E.lin),
    (hit, _aHit, E.inn),
    (hit + 0.16, _aHit - 0.3, E.out),
    (off, _aHit - 0.33, E.io),
    (home0, _aHit - 0.33, E.lin),
    (home1, _aStart, E.io),
  ]);
  p.x = x;
  // (The front wheels roll with the ground; the rear ones spin up as it
  // paws, then bite.)
  p.spinF = -(x - _aStart) / r.radius;
  p.spinR =
      p.spinF -
      key(t, [(coil - 0.05, 0, E.lin), (go, 30, E.inn), (hit, 38, E.out)]);
  // Rearing back, then the charge with the nose up, then onto its nose.
  p.rear += key(t, [
    (0.1, 0, E.io),
    (coil, -0.04, E.io),
    (go, -0.05, E.lin),
    (hit, -0.035, E.lin),
    (hit + 0.02, 0, E.lin),
  ]);
  p.rear += hop(t, hit, 0.4, 0.36) + spring(t, hit + 0.4, -0.05, 3.2, 7);
  p.front += key(t, [
    (0.1, 0, E.io),
    (coil, 0.07, E.io),
    (go - 0.06, 0.085, E.lin),
    (go + 0.07, 0.22, E.out),
    (hit - 0.03, 0.17, E.lin),
    (hit + 0.04, -0.05, E.inn),
    (hit + 0.42, 0.02, E.io),
    (hit + 0.62, 0, E.io),
  ]);
  // Pawing: the engine's kick rocks it on each blip.
  for (final blip in [0.4, 0.58, 0.74]) {
    p.roll += spring(t, blip, 0.03, 7, 9);
  }
  p.roll +=
      key(t, [(coil, 0, E.lin), (go, 1, E.lin), (go + 0.05, 0, E.lin)]) *
      0.008 *
      _wave(t, 0.1);
  // Backing home: a dip as it sets off, a nod as it stops.
  p.front += spring(t, home0, -0.02, 1.6, 5) + spring(t, home1, 0.03, 2.6, 7);
  p.rear += spring(t, home1, -0.03, 2.6, 7);
  p.flash = key(t, [
    (hit - 0.001, 0, E.step),
    (hit, 0.5, E.step),
    (hit + 0.1, 0, E.lin),
  ]);
  p.lights = CarLights(
    beam: t > 0.34 && t < off ? Beam.high : Beam.low,
    fogs: t > 0.34 && t < off,
    brake: t >= hit && t < off,
    reverse: (t > 0.12 && t < coil) || (t > home0 && t < home1),
  );
}

// HURT (Hot Hatch): hit on the nose. It is knocked back on locked
// wheels with its nose thrown up, shuts its eyes (the pop-up lamps snap
// down, lights out) and turns its face away; cowers low and shaking;
// then peeps (lids half up), opens them, creeps back to its mark and
// shakes itself off.
void _hurt(Pose p, double t, Rig r) {
  const hit = 0.15, peep = 1.1, wake = 1.36, back0 = 1.46, back1 = 2.15;
  if (t < hit || t > wake) _idle(p, t);
  const far = 0.62;
  final x = key(t, [
    (hit, 0, E.step),
    (hit + 0.32, -far, E.out),
    (back0, -far, E.lin),
    (back1, 0, E.io),
  ]);
  p.x = x;
  // (Wheels locked while it slides; they roll it home.)
  p.spinF = p.spinR =
      -key(t, [(back0, 0, E.lin), (back1, far, E.io)]) / r.radius;
  p.yaw = key(t, [
    (hit, 0, E.step),
    (hit + 0.26, 0.3, E.out),
    (peep, 0.27, E.io),
    (back0, 0.2, E.io),
    (back1, 0, E.io),
  ]);
  p.z = key(t, [
    (hit, 0, E.step),
    (hit + 0.3, -0.12, E.out),
    (back0, -0.12, E.lin),
    (back1, 0, E.io),
  ]);
  // Nose thrown up and back down hard; the tail sat on.
  p.front += hop(t, hit, 0.26, 0.2) + spring(t, hit + 0.26, -0.07, 3.6, 7);
  p.rear += -hop(t, hit, 0.2, 0.07) + spring(t, hit + 0.2, 0.03, 3.2, 7);
  p.roll += spring(t, hit, -0.06, 2.8, 5);
  // Cowering: down at the nose, shivering, until it dares look.
  final cower = key(t, [
    (hit + 0.3, 0, E.lin),
    (hit + 0.48, 1, E.out),
    (peep, 1, E.lin),
    (wake + 0.14, 0, E.io),
  ]);
  p.front += -0.075 * cower;
  p.rear += -0.035 * cower;
  p.roll +=
      0.016 *
      cower *
      _wave(t, 0.1) *
      key(t, [(hit + 0.3, 1, E.lin), (peep, 0.3, E.lin)]);
  p.steer = key(t, [
    (hit, 0, E.step),
    (hit + 0.2, -0.5, E.out),
    (back0, -0.45, E.io),
    (back1 - 0.1, 0, E.io),
  ]);
  // Shaking it off, home again.
  p.roll +=
      key(t, [
        (back1 - 0.14, 0, E.lin),
        (back1, 1, E.lin),
        (back1 + 0.25, 0, E.lin),
      ]) *
      0.045 *
      math.sin(2 * math.pi * 5 * (t - back1));
  // The eyes.
  final lids = key(t, [
    (hit, 1, E.step),
    (hit + 0.08, 0, E.lin),
    (peep, 0, E.lin),
    (peep + 0.1, 0.4, E.out),
    (wake - 0.05, 0.4, E.lin),
    (wake + 0.05, 1, E.back),
  ]);
  p.open['lamps'] = lids.clamp(0.0, 1.0);
  final lit = t < hit || t > wake;
  p.lights = CarLights(
    beam: lit ? Beam.low : Beam.off,
    brake: t >= hit && t < hit + 0.5,
  );
  p.flash = key(t, [
    (hit - 0.001, 0, E.step),
    (hit, 0.55, E.step),
    (hit + 0.12, 0, E.lin),
  ]);
}

// POISONED (Kei Truck): seasick. It hangs low and knock-kneed (front
// wheels turned in), swimming round slowly, its lamps guttering; then
// draws itself up and back, and heaves forward twice, tail in the air,
// coughing green out of its nose; and sags back, shivering.
void _poisoned(Pose p, double t, Rig r) {
  const T = 4.0, gulp = 2.0, heave1 = 2.42, heave2 = 2.86, done = 3.5;
  // The sag, and the slow swim round.
  p.front += -0.02;
  p.rear += -0.008;
  p.toe = 0.3 + 0.04 * _wave(t, T / 2);
  final swim = key(t, [
    (0, 1, E.lin),
    (gulp, 1, E.lin),
    (heave1, 0.15, E.io),
    (done, 0.4, E.io),
    (T, 1, E.io),
  ]);
  p.roll += swim * (0.042 * _wave(t, T) + 0.012 * _wave(t, T / 2, 0.2));
  final nod = swim * 0.016 * _wave(t, T, 0.25);
  p.front += nod;
  p.rear -= nod * 0.6;
  p.z += swim * 0.075 * _wave(t, T, 0.08);
  p.yaw += swim * 0.05 * _wave(t, T, 0.33);
  p.steer = 0.07 * _wave(t, T, 0.1);
  // The retch: up and back, then thrown forward, twice.
  final back =
      key(t, [
        (gulp, 0, E.io),
        (heave1 - 0.04, 1, E.io),
        (heave1 + 0.07, 0, E.inn),
      ]) +
      key(t, [
        (heave1 + 0.18, 0, E.io),
        (heave2 - 0.03, 0.6, E.io),
        (heave2 + 0.07, 0, E.inn),
      ]);
  p.front += 0.075 * back;
  p.rear += -0.035 * back;
  p.x += -0.13 * back;
  for (final (h, k) in [(heave1, 1.0), (heave2, 0.65)]) {
    p.front += k * (-hop(t, h, 0.3, 0.035) + spring(t, h + 0.3, 0.015, 2.2, 5));
    p.rear += k * hop(t, h + 0.02, 0.32, 0.2);
    p.x += k * hop(t, h, 0.42, 0.16);
  }
  // Shivering after it.
  p.roll +=
      key(t, [
        (heave2 + 0.2, 0, E.lin),
        (heave2 + 0.35, 1, E.lin),
        (done + 0.3, 0, E.lin),
      ]) *
      0.01 *
      _wave(t, 0.1);
  // Lamps guttering: mostly dim, dropping out, shut tight in the retch.
  final f = (t * _fps).round();
  const gutter = [1, 1, 0, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 1, 1, 0, 1, 1, 1, 1];
  final shut = t > gulp + 0.25 && t < done - 0.3;
  p.lights = CarLights(
    beam: !shut && gutter[f % gutter.length] == 1 ? Beam.low : Beam.parking,
  );
}

// ASLEEP (Hot Hatch): eyes shut (pop-up lamps down), slumped on its
// springs to one side with its wheels flopped over, breathing: the body
// fills slowly, nose first, holds, and sinks; a bubble at its nose swells
// as it breathes out and shrinks as it breathes in. Once a breath its
// lids flutter (a dream).
void _asleep(Pose p, double t, Rig r) {
  const T = 4.0;
  final breath = key(t, [
    (0, 0, E.io),
    (1.5, 1, E.io),
    (1.85, 1, E.lin),
    (3.5, 0, E.io),
    (T, 0, E.lin),
  ]);
  p.front += -0.07 + 0.06 * breath;
  p.rear += -0.045 + 0.022 * breath;
  p.roll += 0.035 - 0.012 * breath;
  p.steer = 0.36 + spring(t, 2.72, 0.06, 3, 6);
  // (The bubble lags the breath a little.)
  final out =
      1 -
      key(t, [
        (0, 0, E.io),
        (0.12, 0, E.lin),
        (1.6, 1, E.io),
        (1.95, 1, E.lin),
        (3.6, 0, E.io),
        (T, 0, E.lin),
      ]);
  p.bubble = 0.04 + 0.19 * out + 0.005 * _wave(t, 0.5);
  final flutter = key(t, [
    (2.6, 0, E.lin),
    (2.68, 0.24, E.out),
    (2.78, 0.04, E.io),
    (2.86, 0.16, E.out),
    (3.0, 0, E.io),
  ]);
  p.open['lamps'] = flutter;
  p.lights = CarLights.off;
}

// KNOCKED OUT (Kei Truck): a heavy hit throws it up and back, turning
// over; it comes down on its side, bounces, teeters toward its roof and
// back, and lies there: lamps dead, the wheels in the air running down
// and the front ones flopped over, steaming, stars going round over it.
const _koSide = -1.0;
void _knockedOut(Pose p, double t, Rig r) {
  const hit = 0.2, land = 0.82, land2 = 1.1, still = 2.3;
  if (t < hit) _idle(p, t);
  p.x = key(t, [
    (hit, 0, E.step),
    (land, -0.8, E.lin),
    (land2, -1.0, E.out),
    (land2 + 0.3, -1.05, E.out),
  ]);
  p.z = key(t, [(hit, 0, E.step), (land, -0.1, E.lin), (land2, -0.14, E.out)]);
  p.yaw = key(t, [
    (hit, 0, E.step),
    (land, -0.2, E.lin),
    (land2, -0.28, E.out),
    (land2 + 0.5, -0.3, E.out),
  ]);
  p.y = hop(t, hit, land - hit, 0.52) + hop(t, land, land2 - land, 0.13);
  // Over onto its side: past it toward the roof, back toward its wheels,
  // and to rest.
  const q = math.pi / 2;
  p.tip =
      _koSide *
      (key(t, [
        (hit, 0, E.step),
        (hit + 0.1, 0.12, E.out),
        (land, q * 0.96, E.lin),
        (land2 + 0.12, q * 1.22, E.out),
        (land2 + 0.5, q * 0.86, E.io),
        (land2 + 0.82, q * 1.07, E.io),
        (land2 + 1.06, q * 0.97, E.io),
        (still, q, E.io),
      ]));
  // (In the air the wheels hang from it.)
  final air = key(t, [(hit, 0, E.step), (hit + 0.1, 1, E.out)]);
  p.heave = _droop * air;
  p.front += hop(t, hit, 0.3, 0.05);
  // Wheels: still turning from the throw, running down; the front ones
  // flop over as it lands and swing.
  p.spinF = p.spinR = -key(t, [(hit, 0, E.step), (still + 1.6, 16, E.out)]);
  p.steer =
      key(t, [(land, 0, E.lin), (land + 0.25, 0.5, E.back)]) +
      spring(t, land2 + 0.12, -0.14, 1.6, 2.2);
  // Lamps: out with the hit, one last flicker, then dead.
  final on = t < hit || (t > 2.7 && t < 2.8) || (t > 2.9 && t < 2.95);
  p.lights = CarLights(beam: on ? Beam.low : Beam.off);
  p.flash = key(t, [
    (hit - 0.001, 0, E.step),
    (hit, 0.6, E.step),
    (hit + 0.1, 0, E.lin),
  ]);
}

const _green = 0xFF9CE060, _dark = 0xFF8A8890, _dust = 0xFFD8CCB8;

final _all = <Act>[..._first, ..._more];

final _first = <Act>[
  Act(
    'happy',
    'hotHatch',
    0xFFF2C81E,
    3.1,
    _happy,
    parts: const {'headlights': 'popUp'},
    span: 3.3,
    target: Vector3(0, 0.78, 0),
  ),
  Act(
    'attack',
    'keiTruck',
    0xFFD8432A,
    3.0,
    _attack,
    yaw: 0.5,
    span: 4.1,
    target: Vector3(0.35, 0.85, 0),
    fx: [
      for (final (i, at) in [0.4, 0.58, 0.74].indexed)
        Fx(
          vfx.smokePuff,
          at,
          on: 'exhaust',
          off: Vector3(-0.15, 0.05, 0),
          behind: true,
          scale: 0.7 + i * 0.12,
          tint: _dark,
          drift: Vector3(-0.5, 0.25, 0),
        ),
      for (var i = 0; i < 6; i++)
        Fx(
          vfx.smokePuff,
          0.54 + i * 0.065,
          on: 'rearWheel',
          off: Vector3(-0.3 - i * 0.03, 0.1, i.isEven ? 0.55 : -0.55),
          behind: i.isOdd,
          scale: 0.75 + i * 0.1,
          tint: _dust,
          drift: Vector3(-0.9, 0.2, 0),
        ),
      Fx(vfx.hitSpark, 1.06, off: Vector3(0.12, 0.05, 0), scale: 1.5),
      Fx(vfx.bluntHeavy, 1.06, off: Vector3(0.2, 0.05, 0), scale: 0.5),
    ],
  ),
  Act(
    'hurt',
    'hotHatch',
    0xFFF2C81E,
    2.5,
    _hurt,
    parts: const {'headlights': 'popUp'},
    span: 3.4,
    target: Vector3(-0.25, 0.7, 0),
    fx: [
      Fx(vfx.hitSpark, 0.15, off: Vector3(0.05, 0.05, 0.25), scale: 1.4),
      Fx(vfx.bluntHeavy, 0.15, off: Vector3(0.1, 0.05, 0.25), scale: 0.42),
    ],
  ),
  Act(
    'poisoned',
    'keiTruck',
    0xFFD8432A,
    4.0,
    _poisoned,
    span: 3.5,
    target: Vector3(0.05, 0.95, 0),
    fx: [
      Fx(
        vfx.poisonBubbles,
        0,
        on: 'roof',
        off: Vector3(-0.1, 0.25, 0),
        scale: 1.25,
        stay: true,
      ),
      for (final (at, s) in [(2.48, 1.0), (2.6, 0.8), (2.92, 0.75)])
        Fx(
          vfx.smokePuff,
          at,
          off: Vector3(0.12, -0.12, 0.1),
          scale: s,
          tint: _green,
          drift: Vector3(0.55, 0.05, 0.1),
        ),
    ],
  ),
  Act(
    'asleep',
    'hotHatch',
    0xFFF2C81E,
    4.0,
    _asleep,
    parts: const {'headlights': 'popUp'},
    span: 3.0,
    target: Vector3(0.1, 0.62, 0),
    fx: [
      Fx(
        vfx.smokePuff,
        1.95,
        on: 'exhaust',
        off: Vector3(-0.12, 0.1, 0),
        behind: true,
        scale: 0.6,
        drift: Vector3(-0.15, 0.12, 0),
        rate: 0.5,
      ),
    ],
  ),
  Act(
    'knocked_out',
    'keiTruck',
    0xFFD8432A,
    4.4,
    _knockedOut,
    dissolve: 7,
    span: 4.0,
    target: Vector3(-0.55, 1.0, 0),
    fx: [
      Fx(vfx.hitSpark, 0.2, off: Vector3(0.1, 0.1, 0), scale: 1.8),
      Fx(vfx.bluntHeavy, 0.2, off: Vector3(0.2, 0.1, 0), scale: 0.6),
      for (final (at, s) in [(0.82, 1.3), (0.86, 1.1), (1.1, 0.9)])
        Fx(
          vfx.smokePuff,
          at,
          on: 'ground',
          off: Vector3(s > 1.2 ? 0.9 : -0.9, 0.1, 0.5),
          scale: s,
          tint: _dust,
        ),
      Fx(
        vfx.stunStars,
        1.9,
        on: 'ground',
        off: Vector3(0.75, 1.95, 0),
        scale: 1.7,
        stay: true,
      ),
      for (var i = 0; i < 6; i++)
        Fx(
          vfx.smokePuff,
          1.5 + i * 0.45,
          on: 'ground',
          off: Vector3(i.isEven ? 0.5 : 0.1, 1.3, 0.2),
          scale: 0.75,
          drift: Vector3(0, 0.45, 0),
          rate: 0.6,
        ),
    ],
  ),
];

// --------------------------------------------------------------- drawing

final _renderer = GpuRenderer();

Node _ground() {
  final n = Node(name: 'ground');
  n.add(
    Node(
      name: 'floor',
      mesh: planeMesh(60, 60, split: 30),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -3,
    ),
  );
  // Seams a metre and a half apart: the car's travel reads against them.
  final seam = Surface(
    color: _line,
    lit: false,
    fogged: false,
    doubleSided: true,
  );
  for (var i = -8; i <= 8; i++) {
    final a = i * 1.5 + 0.75;
    for (final across in [false, true]) {
      const half = 0.012, far = 14.0;
      n.add(
        Node(
          name: 'seam',
          mesh: _flat([
            across ? (-far, a - half) : (a - half, -far),
            across ? (far, a - half) : (a + half, -far),
            across ? (far, a + half) : (a + half, far),
            across ? (-far, a + half) : (a - half, far),
          ], y: 0.001),
          material: seam,
          layer: -2,
        ),
      );
    }
  }
  return n;
}

final _groundNode = _ground();

Future<Uint8List> _shot(
  List<Node> nodes,
  Camera cam, {
  int sky = _floor,
}) async {
  final scene = Scene(
    sky: sky,
    fogNear: 150,
    fogFar: 200,
    ambient: 0xFF9098A0,
    sunDirection: Vector3(-0.5, -1, -0.45),
  );
  for (final n in nodes) {
    scene.root.add(n);
  }
  final image = await _renderer.renderImage(
    scene,
    cam,
    _look,
    width: _w,
    height: _h,
  );
  scene.root.children.clear();
  return (await image.toByteData())!.buffer.asUint8List();
}

final _cards = <(String, int), ui.Image>{};
final _books = <String, List<vfx.FxImage>>{};

/// Frame [k] of [fx] as a picture (premultiplied, as the canvas wants).
Future<ui.Image> _card(vfx.VfxEffect fx, int k) async {
  if (_cards[(fx.name, k)] case final c?) return c;
  final f = (_books[fx.name] ??= vfx.renderFrames(fx, size: 96, room: true))[k];
  final px = Uint32List(f.width * f.height);
  for (var i = 0; i < px.length; i++) {
    final a = f.rgba[i * 4 + 3];
    int pm(int c) => (c * a + 127) ~/ 255;
    px[i] =
        a << 24 |
        pm(f.rgba[i * 4]) << 16 |
        pm(f.rgba[i * 4 + 1]) << 8 |
        pm(f.rgba[i * 4 + 2]);
  }
  return _cards[(fx.name, k)] = await imageFromArgb(px, f.width, f.height);
}

final _emotes = <(String, int), ui.Image>{};

/// The emote [name], as far up as [k] (0..1) says.
Future<ui.Image> _emote(String name, double k) async {
  final frame = k > 0.9
      ? 3
      : k > 0.55
      ? 1
      : 0;
  if (_emotes[(name, frame)] case final c?) return c;
  const n = vfx.emoteSize;
  final sheet = vfx.emoteSheet(vfx.emoteSprite(name));
  final px = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = (y * sheet.width + frame * n + x) * 4, a = sheet.rgba[i + 3];
      int pm(int c) => (c * a + 127) ~/ 255;
      px[y * n + x] =
          a << 24 |
          pm(sheet.rgba[i]) << 16 |
          pm(sheet.rgba[i + 1]) << 8 |
          pm(sheet.rgba[i + 2]);
    }
  }
  return _emotes[(name, frame)] = await imageFromArgb(px, n, n);
}

Future<ui.Image> _toImage(Uint8List rgba) async {
  final px = Uint32List(_w * _h);
  for (var i = 0; i < px.length; i++) {
    final a = rgba[i * 4 + 3];
    int pm(int c) => (c * a + 127) ~/ 255;
    px[i] =
        a << 24 |
        pm(rgba[i * 4]) << 16 |
        pm(rgba[i * 4 + 1]) << 8 |
        pm(rgba[i * 4 + 2]);
  }
  return imageFromArgb(px, _w, _h);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    if (_strips.isNotEmpty) Directory(_strips).createSync(recursive: true);
  });

  test('car mood GIFs', () async {
    final want = _acts.isEmpty ? null : _acts.split(',');
    final rigs = <String, Rig>{};
    for (final act in _all) {
      if (want != null && !want.contains(act.name)) continue;
      final rig = rigs['${act.body} ${act.parts}'] ??= Rig(
        await instantiateCar(
          buildCarModel(
            CarKit.repair(
              CarDesign(
                name: act.body,
                parts: {'body': act.body, ...act.parts},
                colors: {'paint': act.paint},
              ),
            ),
          ),
        ),
      );
      rig.spare = double.infinity;
      final b = rig.car.model.body;
      final cam = CarShot(
        act.target ?? Vector3(0, b.height * 0.5 + 0.02, 0),
        act.span,
        act.pitch,
        act.yaw,
      ).camera(fov: _fov);
      final view = cam.view;
      final focal = _h / 2 / math.tan(_fov * math.pi / 360);
      (double, double, double) project(Vector3 p) {
        final c = view.transformed3(p.clone());
        return (_w / 2 + c.x / -c.z * focal, _h / 2 - c.y / -c.z * focal, -c.z);
      }

      final frames = (act.seconds * _fps).round();
      final loops = act.dissolve == 0;
      Pose poseAt(double t) {
        final p = Pose();
        act.pose(p, t, rig);
        return p;
      }

      // Where each effect starts: the car's point as it is then.
      final starts = <Fx, Vector3>{};
      for (final f in act.fx) {
        rig.apply(poseAt(f.at));
        starts[f] = rig.at(f.on, f.off);
      }
      final pictures = <Uint8List>[];
      for (var k = 0; k < frames; k++) {
        final t = k / _fps;
        final pose = poseAt(t);
        rig.apply(pose);
        final base = await _shot([
          _groundNode,
          if (pose.marks > 0)
            await _marks(rig, poseAt, pose.marksFrom, t, pose.marks),
          rig.shadow,
          rig.stage,
        ], cam);
        // The cards showing now, far ones first.
        final showing = <(Fx, ui.Image, Vector3)>[];
        for (final f in act.fx) {
          var age = t - f.at;
          // (One with an end has gone out by the time the act comes round.)
          if (loops && age < 0 && f.until.isInfinite) age += act.seconds;
          if (age < 0 || t > f.until) continue;
          final n = (age * f.fx.fps * f.rate).floor();
          if (!f.fx.loop && n >= f.fx.frames) continue;
          final at = f.stay
              ? rig.at(f.on, f.off)
              : starts[f]! + (f.drift ?? Vector3.zero()) * age;
          showing.add((f, await _card(f.fx, n % f.fx.frames), at));
        }
        showing.sort((a, b) => project(b.$3).$3.compareTo(project(a.$3).$3));
        ui.Image? mask;
        if (showing.any((s) => s.$1.behind) ||
            pose.blush > 0 ||
            pose.grey > 0 ||
            pose.tintK > 0) {
          // (The car alone on a colour no car has: where it is, it hides
          // what is behind it.)
          final alone = await _shot([rig.stage], cam, sky: _key);
          final m = Uint8List(alone.length);
          for (var i = 0; i < alone.length; i += 4) {
            final isKey =
                alone[i] > 240 && alone[i + 1] < 16 && alone[i + 2] > 240;
            m[i + 3] = isKey ? 0 : 255;
          }
          mask = await _toImage(m);
          // (Its colour: drained, then laid over.)
          for (var i = 0; i < m.length; i += 4) {
            if (m[i + 3] == 0) continue;
            final l = 0.3 * base[i] + 0.59 * base[i + 1] + 0.11 * base[i + 2];
            for (final (c, shift) in const [(0, 16), (1, 8), (2, 0)]) {
              final v = base[i + c] + (l - base[i + c]) * pose.grey;
              final over = ((pose.tint >> shift) & 0xFF) * (0.45 + l / 340);
              base[i + c] = (v + (over - v) * pose.tintK).round().clamp(0, 255);
            }
          }
        }
        final rec = ui.PictureRecorder();
        final canvas = ui.Canvas(rec);
        final whole = ui.Rect.fromLTWH(0, 0, _w.toDouble(), _h.toDouble());
        canvas.drawImage(await _toImage(base), ui.Offset.zero, ui.Paint());
        void draw((Fx, ui.Image, Vector3) s) {
          final (f, card, at) = s;
          final (sx, sy, depth) = project(at);
          final side = f.fx.frameMetres * f.scale * focal / depth;
          final dst = ui.Rect.fromLTWH(
            sx - f.fx.framePivotX * side,
            sy - f.fx.framePivotY * side,
            side,
            side,
          );
          canvas.save();
          if (f.aim case final aim?) {
            final (tx, ty, _) = project(at + _turn(rig.turned, aim) * 0.3);
            canvas
              ..translate(sx, sy)
              ..rotate(
                math.atan2(ty - sy, tx - sx) +
                    (f.fx.aimDegrees ?? 0) * math.pi / 180,
              )
              ..translate(-sx, -sy);
          }
          canvas.drawImageRect(
            card,
            ui.Rect.fromLTWH(
              0,
              0,
              card.width.toDouble(),
              card.height.toDouble(),
            ),
            dst,
            ui.Paint()
              ..filterQuality = ui.FilterQuality.none
              ..blendMode = f.fx.blend == vfx.BlendMode.additive
                  ? ui.BlendMode.plus
                  : ui.BlendMode.srcOver
              ..colorFilter = ui.ColorFilter.mode(
                ui.Color(f.tint),
                ui.BlendMode.modulate,
              ),
          );
          canvas.restore();
        }

        if (mask != null) {
          canvas.saveLayer(whole, ui.Paint());
          showing.where((s) => s.$1.behind).forEach(draw);
          canvas.drawImage(
            mask,
            ui.Offset.zero,
            ui.Paint()..blendMode = ui.BlendMode.dstOut,
          );
          canvas.restore();
        }
        // What is behind its glass, and what is on it.
        if (showing.any((s) => s.$1.inside)) {
          _inside(canvas, await rig.glassMask(cam), () {
            showing.where((s) => s.$1.inside).forEach(draw);
          });
        }
        if (pose.fog > 0 || pose.wash != null) {
          final glass = await rig.glassMask(cam, screenOnly: true);
          _inside(canvas, glass, () {
            if (pose.fog > 0) _drawFog(canvas, rig, project, t, pose.fog);
            if (pose.wash case final a?) _drawWater(canvas, rig, project, a);
          });
          if (pose.fog > 0) _drawBillows(canvas, rig, project, t);
          if (pose.wash case final a?) _drawJets(canvas, rig, project, a);
        }
        showing.where((s) => !s.$1.behind && !s.$1.inside).forEach(draw);
        // The lamps' glow: what makes them read as eyes. Only those
        // that face the camera.
        final worlds = <Node, Vector3>{};
        rig.stage.visit(Matrix4.identity(), (n, world) {
          if (n.name.startsWith('point.light')) {
            worlds[n] = world.transformed3(Vector3.zero());
          }
        });
        for (final (lamp, node, forward) in rig.lamps) {
          final level = pose.lights.level(lamp);
          if (level == LampLevel.off) continue;
          if (lamp.kind == LampKind.tail && level != LampLevel.full) continue;
          final lid = node.parentLid(rig, pose);
          if (lid < 0.12) continue;
          final at = worlds[node];
          if (at == null) continue;
          final facing = _turn(
            rig.stage.rotation,
            Vector3(forward ? 1 : -1, 0, 0),
          );
          final to = (cam.position - at)..normalize();
          if (facing.dot(to) < 0.25) continue;
          final (gx, gy, depth) = project(at);
          final (size, colour) = switch (lamp.kind) {
            LampKind.head => (level == LampLevel.full ? 0.36 : 0.2, 0xFFFFF6D8),
            LampKind.high => (0.3, 0xFFFFFFFF),
            LampKind.indicator => (0.2, 0xFFFFA820),
            LampKind.tail => (0.2, 0xFFFF3020),
            LampKind.fog => (0.16, 0xFFFFE8A0),
            _ => (0.14, 0xFFFFFFFF),
          };
          final pr = size * (0.55 + 0.45 * lid) * focal / depth;
          final c = ui.Offset(gx, gy);
          canvas.drawCircle(
            c,
            pr,
            ui.Paint()
              ..blendMode = ui.BlendMode.plus
              ..shader = ui.Gradient.radial(
                c,
                pr,
                [
                  ui.Color(colour).withValues(alpha: 0.85),
                  ui.Color(colour).withValues(alpha: 0.28),
                  ui.Color(colour).withValues(alpha: 0),
                ],
                [0, 0.35, 1],
              ),
          );
        }
        if (pose.bubble > 0.005) {
          // The sleeper's bubble: out of one side of its nose, clear of
          // the car, so that it is seen against the ground.
          final r = pose.bubble;
          final nostril = Vector3(-0.02, -0.1, 0.36);
          final (nx, ny, _) = project(rig.at('nose', nostril));
          final (bx, by, depth) = project(
            rig.at(
              'nose',
              nostril + Vector3(0.62, 0.42, 0.66).normalized() * (r + 0.03),
            ),
          );
          final pr = r * focal / depth;
          final wob = 1 + 0.035 * math.sin(t * 9);
          final c = ui.Offset(bx, by);
          final oval = ui.Rect.fromCenter(
            center: c,
            width: pr * 2 * wob,
            height: pr * 2 / wob,
          );
          canvas.drawLine(
            ui.Offset(nx, ny),
            c,
            ui.Paint()
              ..strokeWidth = 2.4
              ..color = const ui.Color(0xD0A8DCFF),
          );
          canvas.drawOval(
            oval,
            ui.Paint()
              ..shader = ui.Gradient.radial(
                c,
                pr * 1.05,
                const [
                  ui.Color(0x309CD8FF),
                  ui.Color(0x669CD8FF),
                  ui.Color(0xD078C4FF),
                ],
                const [0, 0.7, 1],
              ),
          );
          canvas.drawOval(
            oval,
            ui.Paint()
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 1.4
              ..color = const ui.Color(0xF0E4F6FF),
          );
          canvas.drawOval(
            ui.Rect.fromCenter(
              center: ui.Offset(bx - pr * 0.4, by - pr * 0.42),
              width: pr * 0.5,
              height: pr * 0.3,
            ),
            ui.Paint()..color = const ui.Color(0xF0FFFFFF),
          );
        }
        final size = rig.car.model.body;
        for (final z in const [-1.0, 1.0]) {
          final eye = rig.eyes[z]!;
          // Colour in its cheeks, under each lamp.
          if (pose.blush > 0) {
            final (cx, cy, depth) = project(
              rig.at('nose', eye + Vector3(0.05, -0.17, z * 0.07)),
            );
            final pr = 0.17 * focal / depth;
            final c = ui.Offset(cx, cy);
            canvas.saveLayer(whole, ui.Paint());
            canvas.drawOval(
              ui.Rect.fromCenter(center: c, width: pr * 2.1, height: pr * 1.3),
              ui.Paint()
                ..color = const ui.Color(0xFFFF5C8C)
                    .withValues(alpha: 0.62 * pose.blush.clamp(0.0, 1.0)),
            );
            // (On the car only.)
            canvas.drawImage(
              mask!,
              ui.Offset.zero,
              ui.Paint()..blendMode = ui.BlendMode.dstIn,
            );
            canvas.restore();
          }
          // Tears: drops one after another, down its face or thrown up.
          if (pose.tears > 0) {
            final n = (2 + 6 * pose.tears).round();
            for (var i = 0; i < n; i++) {
              // (Each falls four times in the act, so that it loops.)
              final u = (t / _t4 * (pose.fountain ? 5 : 4) + i / n) % 1.0;
              final out = pose.fountain
                  ? Vector3(
                      0.05 + 0.35 * u,
                      0.1 + 1.5 * u - 2.4 * u * u,
                      z * 0.8 * u,
                    )
                  : Vector3(0.07, 0.04 - 0.55 * u * u, z * 0.05 * u);
              final (dx, dy, depth) = project(rig.at('nose', eye + out));
              final pr =
                  (pose.fountain ? 0.075 : 0.045 + 0.02 * pose.tears) *
                  focal /
                  depth;
              final path = ui.Path()
                ..moveTo(dx, dy - pr * 2.1)
                ..quadraticBezierTo(dx + pr * 1.3, dy, dx, dy + pr)
                ..quadraticBezierTo(dx - pr * 1.3, dy, dx, dy - pr * 2.1);
              canvas
                ..drawPath(path, ui.Paint()..color = const ui.Color(0xFF58B4FF))
                ..drawPath(
                  path,
                  ui.Paint()
                    ..style = ui.PaintingStyle.stroke
                    ..strokeWidth = 1.2
                    ..color = const ui.Color(0xFFE4F6FF),
                );
            }
          }
        }
        if (pose.web > 0) {
          // Strands from its edges down to pegs that do not move.
          final x = size.length / 2, w = size.width / 2, h = size.height;
          for (final (i, (from, to)) in [
            (Vector3(x * 0.9, h * 0.45, w * 0.8), Vector3(x + 0.7, 0, w + 0.5)),
            (Vector3(x * 0.9, h * 0.45, -w * 0.8), Vector3(x + 0.6, 0, -w)),
            (Vector3(x * 0.3, h * 0.9, w * 0.7), Vector3(x * 0.6, 0, w + 0.9)),
            (Vector3(-x * 0.2, h * 0.95, w * 0.7), Vector3(-x * 0.1, 0, w + 1)),
            (
              Vector3(-x * 0.7, h * 0.6, w * 0.8),
              Vector3(-x - 0.3, 0, w + 0.7),
            ),
            (Vector3(-x, h * 0.5, 0), Vector3(-x - 1.0, 0, 0.1)),
          ].indexed) {
            final (ax, ay, _) = project(
              rig.at('mid', from - Vector3(0, h * 0.5, 0)),
            );
            final (bx, by, _) = project(to);
            for (final (off, wide) in const [
              (0.0, 3.0),
              (7.0, 1.6),
              (-6.0, 1.6),
            ]) {
              canvas.drawPath(
                ui.Path()
                  ..moveTo(ax + off * 0.4, ay)
                  ..quadraticBezierTo(
                    (ax + bx) / 2,
                    (ay + by) / 2 + 12 + i % 3 * 4,
                    bx + off,
                    by,
                  ),
                ui.Paint()
                  ..style = ui.PaintingStyle.stroke
                  ..strokeWidth = wide
                  ..color = const ui.Color(0xE8F4F4FF),
              );
            }
          }
        }
        if (pose.emote != null && pose.emoteK > 0.05) {
          final card = await _emote(pose.emote!, pose.emoteK);
          final (ex, ey, _) = project(rig.at('roof', Vector3(0, 0.12, 0)));
          const side = 96.0, n = vfx.emoteSize;
          final left = ex - vfx.emoteAnchorX * side / n;
          final top = math.max(2.0, ey - vfx.emoteAnchorY * side / n);
          canvas.drawImageRect(
            card,
            const ui.Rect.fromLTWH(0, 0, 24, 24),
            ui.Rect.fromLTWH(
              left.roundToDouble(),
              top.roundToDouble(),
              side,
              side,
            ),
            ui.Paint()..filterQuality = ui.FilterQuality.none,
          );
        }
        if (pose.flash > 0) {
          canvas.drawRect(
            whole,
            ui.Paint()
              ..color = ui.Color.fromARGB(
                (pose.flash.clamp(0.0, 1.0) * 255).round(),
                255,
                255,
                255,
              ),
          );
        }
        final frame = await rec.endRecording().toImage(_w, _h);
        pictures.add((await frame.toByteData())!.buffer.asUint8List());
      }
      // An act that does not end where it began fades into its start.
      for (var i = 0; i < act.dissolve; i++) {
        final k = (i + 1) / (act.dissolve + 1);
        final a = pictures[frames - act.dissolve + i], z = pictures.first;
        for (var j = 0; j < a.length; j++) {
          a[j] = (a[j] + (z[j] - a[j]) * k).round();
        }
      }
      img.Image? anim;
      for (final px in pictures) {
        final im = img.Image.fromBytes(
          width: _w,
          height: _h,
          bytes: px.buffer,
          numChannels: 4,
        )..frameDuration = (1000 / _fps).round();
        if (anim == null) {
          anim = im;
        } else {
          anim.addFrame(im);
        }
      }
      final gif = img.encodeGif(
        anim!,
        samplingFactor: 10,
        dither: img.DitherKernel.none,
      );
      File('$_out/${act.name}.gif').writeAsBytesSync(gif);
      // ignore: avoid_print
      print(
        'wrote $_out/${act.name}.gif (${gif.length ~/ 1024} KB, $frames '
        'frames; ${b.label}: arch room ${rig.room.toStringAsFixed(3)} m, '
        'least to spare ${rig.spare.toStringAsFixed(3)} m)',
      );
      if (_strips.isNotEmpty) {
        // Every [step]th frame, half size, in rows of eight.
        final step = math.max(1, (frames / 32).ceil());
        final picks = [for (var k = 0; k < frames; k += step) k];
        const cols = 8;
        final sw = _w ~/ 2, sh = _h ~/ 2;
        final sheet = img.Image(
          width: sw * cols,
          height: sh * (picks.length / cols).ceil(),
        );
        for (final (i, k) in picks.indexed) {
          final small = img.copyResize(
            img.Image.fromBytes(
              width: _w,
              height: _h,
              bytes: pictures[k].buffer,
              numChannels: 4,
            ),
            width: sw,
            height: sh,
            interpolation: img.Interpolation.average,
          );
          img.compositeImage(
            sheet,
            small,
            dstX: (i % cols) * sw,
            dstY: (i ~/ cols) * sh,
          );
        }
        File('$_strips/strip_${act.name}.png')
            .writeAsBytesSync(img.encodePng(sheet));
      }
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}
