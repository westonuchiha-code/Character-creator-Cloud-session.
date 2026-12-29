// Gun moves: what a character does with one of the Weapon Creator's guns
// in the right hand (character_kit's weapons_gun.dart).
//
//   gunReady     standing with it, not aiming (loop): a short gun low
//                before the hips, a long one across the chest, muzzle up
//   gunAim       aiming straight ahead (loop, a breath)
//   gunFire      one shot from the aim and back to it: the kick, and a
//                pump worked by the left hand
//   gunFireHold  a gun that goes on while the trigger is held (loop)
//   gunHit, gunHitHeavy, gunHurt, gunKnockedBack
//                being hit, from gunReady and back to it
//   gunEmpty     the trigger pulled on an empty gun: a click, a look down
//
// The keys here are the body. The gun is put where each move wants it on
// the figure the clip is built for and for the gun it holds ([gunHolds];
// hand_place.dart solves the arms), so any gun made of any parts is held
// by its own grip and second place, and kicks as its own file says
// (`extras.gun.shot`). The clips meet: gunAim, gunFire, gunFireHold and
// gunEmpty all start and end in the same aim.
import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show GunInfo, GunLoad, gunOfMesh, gunSwing, gunTwinApart, swordSeat;
import 'package:engine3d/engine3d.dart';

import 'moves.dart';
import 'moves_jrpg.dart' show jrpgMoves, readyStance;
import 'moves_more.dart' show lerpPose;
import 'moves_remix.dart' show remixMoves;

part 'moves_gun_first.dart';
part 'moves_gun_hits.dart';
part 'moves_gun_reload.dart';

/// When the shots of a move go off (seconds), and its click.
const gunFireAt = 0.06, gunClickAt = 0.16;

/// How many shots a turn of gunFireHold is.
const gunHoldShots = 4;

/// gunFireHold's shots: the gun's own `every` apart, as near as the
/// loop's length allows.
const gunHoldEvery = 0.1;

/// The gun in a figure's right hand, at the figure's own size (metres).
class HeldGun {
  HeldGun(
    this.grip,
    this.seat,
    this.scale,
    this.info,
    this.size, [
    this.mesh,
    this.out = 0,
    this.bearer,
  ]);

  /// Who carries it ([gunBearer]), and where their chest was at the start.
  final (Node root, Node chest)? bearer;
  Matrix4? chestStart;

  /// How much further ahead and up a broad figure, or one with a belly,
  /// carries a long one when it is not aiming ([gunLeftOff]), in reaches.
  final double out;

  /// Its shape (none: an empty hand).
  final Mesh? mesh;

  /// How far its highest point (its sights) is over the grip's middle,
  /// square to the way it shoots, metres. (Not what stands beside the line
  /// of sight, as a jar of rounds at its left: the eye looks past it.)
  late final double top = () {
    final m = mesh, up = aim.cross(Vector3(1, 0, 0))..normalize();
    if (m == null) return 0.12 * scale;
    var best = 0.0;
    for (var i = 0; i < m.vertexCount; i++) {
      if (m.positions[i * 3].abs() > 0.022) continue;
      final v = Vector3(
        m.positions[i * 3],
        m.positions[i * 3 + 1],
        m.positions[i * 3 + 2],
      ).dot(up);
      if (v > best) best = v;
    }
    return best * scale;
  }();

  /// How far its hindmost point (its stock) is behind the grip's middle,
  /// against the way it shoots, metres.
  late final double behind = () {
    final m = mesh, a = aim;
    if (m == null) return 0.05 * scale;
    var best = 0.0;
    for (var i = 0; i < m.vertexCount; i++) {
      final v = -Vector3(
        m.positions[i * 3],
        m.positions[i * 3 + 1],
        m.positions[i * 3 + 2],
      ).dot(a);
      if (v > best) best = v;
    }
    return best * scale;
  }();

  /// Whether it has a stock to put to the shoulder.
  bool get stocked => behind > 0.15 * scale;

  /// The middle of the fist, in the hand joint's frame, and how the gun is
  /// turned in it.
  final Vector3 grip;
  final Quaternion seat;
  final double scale, size;
  final GunInfo? info;

  /// The way it shoots, in its own axes.
  Vector3 get aim =>
      info?.aim.normalized() ??
      Vector3(0, -math.cos(swordSeat), math.sin(swordSeat));

  /// Where the left hand holds it, from the grip in its own axes (none: a
  /// gun with no place for it).
  Vector3? get second => info?.second == null ? null : info!.second! * scale;

  /// Where that place is with the pump [k] of the way back (0 to 1): it
  /// goes with the hand.
  Vector3? secondAt(double k) {
    final at = second, pump = info?.moves['pump'];
    if (at == null || pump == null || k == 0) return at;
    return at + pump.axis * (pump.amount * k * scale);
  }

  bool get upright => info?.secondUpright ?? false;

  /// Where the left hand goes round the right one.
  Vector3 get cupped => Vector3(0.042, -0.012, -0.012) * size;

  /// The gun turned so its left is [side], its top [up] and it shoots
  /// along [ahead] (square to each other).
  Quaternion turnTo(Vector3 side, Vector3 up, Vector3 ahead) {
    Quaternion of(Vector3 x, Vector3 y, Vector3 z) => Quaternion.fromRotation(
      Matrix4(
        x.x,
        x.y,
        x.z,
        0, //
        y.x,
        y.y,
        y.z,
        0,
        z.x,
        z.y,
        z.z,
        0,
        0,
        0,
        0,
        1,
      ).getRotation(),
    )..normalize();
    final a = aim, left = Vector3(1, 0, 0);
    return (of(side, up, ahead) * of(left, a.cross(left), a).conjugated())
      ..normalize();
  }
}

/// What the right hand joint [hand] holds, for a figure [size] times
/// Juno's (an empty hand: a pistol as it would be held).
HeldGun heldGun(Node hand, double size) {
  for (final n in hand.children) {
    final mesh = n.mesh;
    if (mesh == null || n.skin != null || !n.name.startsWith('weapon')) {
      continue;
    }
    return HeldGun(
      n.position.clone(),
      n.rotation.clone(),
      n.scale.x,
      gunOfMesh(mesh),
      size,
      mesh,
      gunOut[hand] ?? 0,
      gunBearer[hand],
    );
  }
  return HeldGun(
    Vector3(0.025 * size, -0.09 * size, 0.003),
    Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat),
    size.clamp(0.7, 1.2),
    null,
    size,
  );
}

/// [HeldGun.out] for the figure whose right hand joint it is.
final gunOut = Expando<double>();

/// How far the left hand is from its place on the gun at most, metres, in
/// a [clip] that holds it all along: 0 for a gun with no such place.
double gunLeftOff(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  double size,
) {
  final right = joints['handR'], left = joints['handL'];
  if (right == null || left == null) return 0;
  final gun = heldGun(right, size), second = gun.second;
  if (second == null) return 0;
  var most = 0.0;
  for (var i = 0; i < 8; i++) {
    clip.apply(clip.duration * i / 8);
    final at = <Node, Matrix4>{};
    root.visit(Matrix4.identity(), (n, w) => at[n] = w.clone());
    final held = at[right]!
      ..multiply(Matrix4.compose(gun.grip, gun.seat, Vector3.all(1)));
    final spot = held.transformed3(second.clone());
    final fist = at[left]!.transformed3(
      Vector3(-gun.grip.x, gun.grip.y, gun.grip.z),
    );
    most = math.max(most, (spot - fist).length);
  }
  return most;
}

/// The figure a gun move is solved on.
class GunFigure {
  GunFigure({
    required this.reach,
    required this.size,
    required this.restR,
    required this.restL,
    required this.gun,
    Vector3? eye,
  }) : eye = eye ?? (restR + restL) * 0.5 + Vector3(0, 0.22, 0.09) * size;

  /// Shoulder to wrist, and the figure's size (1: Juno's).
  final double reach, size;

  /// The shoulders as it stands at rest (+x its left, +y up, +z ahead).
  final Vector3 restR, restL;

  /// Between its eyes, as it stands at rest.
  final Vector3 eye;
  final HeldGun gun;

  /// Half the shoulders' width, in reaches.
  double get hx => restL.x / reach;

  /// A point by the figure at rest: [x] from its middle, [y] from its
  /// shoulders' height, [z] ahead of them, in reaches.
  Vector3 at(double x, double y, double z) =>
      Vector3(x * reach, restR.y + y * reach, restR.z + z * reach);

  /// A gun held with the other hand out along it.
  bool get long => gun.second != null;
}

/// Where a gun move wants the gun at one moment: the middle of its grip
/// and the way it points (the figure's own axes, metres), its top towards
/// [up]; [poleR], [poleL]: where the elbows point.
class GunPose {
  GunPose(
    this.grip,
    this.aim, {
    Vector3? up,
    this.pump = 0,
    this.left,
    this.poleR,
    this.poleL,
  }) : up = up ?? Vector3(0, 1, 0);
  final Vector3 grip, aim, up;
  final Vector3? poleR, poleL;

  /// How far back the pump is under the left hand, 0 to 1.
  final double pump;

  /// Where the left hand is, when it is not just holding the gun.
  final GunLeft? left;
}

typedef GunHold = GunPose Function(double t, GunFigure f);

/// How a gun move's clip came out on its figure (hand_place.dart):
/// whether the left hand is on the gun, and the furthest either hand was
/// left from its place (metres).
class GunSolve {
  GunSolve({required this.leftOn});
  final bool leftOn;
  double rightOff = 0, leftOff = 0;
}

/// Each built gun clip's [GunSolve].
final gunSolved = Expando<GunSolve>();

/// Whether [gun] plays gun move [id] (none: no gun, no gun move).
bool gunPlays(String id, GunInfo? gun) =>
    gun != null &&
    (isGunReload(id)
        ? gunReloadIds[gun.reload.kind]!.contains(id)
        : id != 'gunFireHold' || gun.shot.auto);

// ------------------------------------------------------ where it goes

double _ease(double u) {
  final c = u.clamp(0.0, 1.0);
  return c * c * (3 - 2 * c);
}

/// The aim: a gun with a stock out from the shoulder, the stock beside the
/// cheek and its sights up to the eye; a short gun without one out before
/// the eyes in both hands; a long one without one level before the chest. (A long gun's grip well ahead of
/// the shoulder, so the arm is not folded up.)
GunPose _aimed(
  GunFigure f, {
  double climb = 0,
  double back = 0,
  double y = 0,
  double pump = 0,
}) {
  final a = climb * math.pi / 180;
  final aim = Vector3(0, math.sin(a), math.cos(a));
  final grip = f.gun.stocked
      ? f.at(
          -f.hx * 0.62,
          -0.05 + y,
          (f.gun.behind / f.reach + 0.22).clamp(0.7, 0.79),
        )
      : !f.long
      ? f.at(-f.hx * 0.12, 0.13 + y, 0.82)
      : f.at(-f.hx * 0.5, -0.4 + y, 0.68);
  // (A long gun's elbow out, clear of a thick coat.)
  final elbow = f.long || f.gun.stocked ? Vector3(-1, -0.95, 0.05) : null;
  return GunPose(grip - Vector3(0, 0, back), aim, pump: pump, poleR: elbow);
}

/// How far the kick of a shot [age] seconds old is up, 0 to 1.
double _kick(GunFigure f, double age) {
  final s = f.gun.info?.shot;
  final up = s?.up ?? 0.06, end = s?.settle ?? 0.2;
  if (age <= 0 || age >= end) return 0;
  return age < up
      ? math.sin(age / up * math.pi / 2)
      : 0.5 + 0.5 * math.cos((age - up) / (end - up) * math.pi);
}

/// Where the pump is [age] seconds after a shot, by the gun's own file.
double _pump(GunFigure f, double age) {
  final keys = f.gun.info?.shot.parts['pump'];
  return keys == null ? 0 : _along(keys, age);
}

/// The keys [keys] at [age], straight lines between.
double _along(List<(double, double)> keys, double age) {
  if (age <= keys.first.$1) return keys.first.$2;
  for (var i = 1; i < keys.length; i++) {
    final (a, from) = keys[i - 1];
    final (b, to) = keys[i];
    if (age < b) return from + (to - from) * (age - a) / (b - a);
  }
  return keys.last.$2;
}

GunPose _shot(GunFigure f, double kick, {double pump = 0}) => _aimed(
  f,
  pump: pump,
  climb: kick * (f.gun.info?.shot.climb ?? 14),
  back: kick * (f.gun.info?.shot.back ?? 0.02) * f.gun.scale,
  y: kick * 0.02,
);

/// Where each gun move puts the gun (hand_place.dart).
final gunHolds = <String, GunHold>{
  'gunReady': (t, f) {
    final b = 0.012 * math.sin(t / 2.4 * 2 * math.pi);
    return f.long
        ? GunPose(
            f.at(-f.hx * 0.75, -0.62 + b + f.gun.out, 0.36 + f.gun.out),
            Vector3(0.62, 0.62, 0.5),
            up: Vector3(-0.3, 0.7, 0.2),
          )
        : GunPose(f.at(-f.hx * 0.2, -0.56 + b, 0.56), Vector3(0.1, -0.75, 0.6));
  },
  'gunAim': (t, f) => _aimed(f, y: 0.006 * math.sin(t / 2.4 * 2 * math.pi)),
  'gunFire': (t, f) {
    final pump = _pump(f, t - gunFireAt);
    // (The gun dips and rocks a little as the pump is worked.)
    return _shot(f, _kick(f, t - gunFireAt) - 0.12 * pump, pump: pump);
  },
  'gunFireHold': (t, f) {
    var k = 0.0;
    for (var i = -2; i < gunHoldShots; i++) {
      k = math.max(k, _kick(f, t - i * gunHoldEvery));
    }
    return _shot(f, k);
  },
  'gunEmpty': (t, f) {
    // (The dip of a trigger pulled for a kick that does not come, then the
    // gun tipped over to look at it, and back.)
    final dip = t < gunClickAt
        ? _ease(t / gunClickAt)
        : 1 - _ease((t - gunClickAt) / 0.14);
    final look = _ease((t - 0.34) / 0.2) - _ease((t - 0.8) / 0.25);
    final p = _aimed(f, climb: -3 * dip + 10 * look, y: -0.1 * look);
    return GunPose(
      p.grip - Vector3(0, 0, 0.02 * f.reach * look),
      p.aim,
      up: Vector3(0.45 * look, 1, 0),
      poleR: p.poleR,
    );
  },
  for (final ids in gunReloadIds.values)
    for (final id in ids) id: (t, f) => _loading(id, t, f),
  for (final id in _gunHits.keys) id: (t, f) => _hitHold(id, t, f),
};

// ------------------------------------------------------------ the body

/// The body over the stance's feet: [turn] degrees round (+: the right
/// shoulder forward), bent [bend] ahead, the face to the front.
Pose _body({
  double turn = 0,
  double bend = 4,
  double nod = 0,
  double tilt = 0,
}) => {
  ...readyStance(),
  'spine': (bend * 0.6, turn * 0.42, 0),
  'chest': (bend * 0.4, turn * 0.58, 0),
  'neck': (-bend * 0.3 + nod * 0.3, -turn * 0.38, tilt * 0.4),
  'head': (-bend * 0.4 + nod * 0.7, -turn * 0.62, tilt * 0.6),
  'handL': (0, 0, 0),
  'handR': (0, 0, 0),
};

/// A gun move [d] long: the body leaning [lean] into it, keyed thirty
/// times a second (as a .glb clip is baked, so the gun is where it was
/// solved at every key).
Move _move(String id, String label, double d, Pose Function(double t) at) {
  final n = (d * 30).round();
  return Move(id, label, d, loop: _loops.contains(id), [
    for (var i = 0; i <= n; i++) (i == n ? d : i / 30, at(i / 30)),
  ]);
}

const _loops = {
  'gunReady', 'gunAim', 'gunFireHold', 'gunReloadShell', //
  'fpIdle', 'fpAim', 'fpFireHold', 'fpAimFireHold', 'fpReloadShell',
};

// (Turned a little side on, the gun's shoulder back.)
Pose _aimBody([double jolt = 0, double nod = 0]) =>
    _body(turn: -14, bend: 6 - 4 * jolt, nod: 1 + nod - 2 * jolt, tilt: 0);

Pose _readyBody(double b) => _body(turn: -8, bend: 3 + 0.6 * b, nod: 1);

final gunMoves = <Move>[
  _move(
    'gunReady',
    'Gun: ready (loop; gun)',
    2.4,
    (t) => _readyBody(math.sin(t / 2.4 * 2 * math.pi)),
  ),
  _move('gunAim', 'Gun: aim (loop; gun)', 2.4, (t) => _aimBody()),
  _move('gunFire', 'Gun: one shot (once; gun)', 0.8, (t) {
    final a = t - gunFireAt;
    return _aimBody(
      a <= 0 ? 0 : (a < 0.06 ? a / 0.06 : 1 - _ease((a - 0.06) / 0.25)),
    );
  }),
  _move(
    'gunFireHold',
    'Gun: trigger held (loop; automatic gun)',
    gunHoldShots * gunHoldEvery,
    (t) => _aimBody(0.45 + 0.15 * math.sin(t / gunHoldEvery * 2 * math.pi)),
  ),
  _move('gunEmpty', 'Gun: empty, a click (once; gun)', 1.1, (t) {
    final look = _ease((t - 0.34) / 0.2) - _ease((t - 0.8) / 0.25);
    return _aimBody(0, 16 * look);
  }),
  ..._reloadMoves,
  ..._hitMoves,
];
