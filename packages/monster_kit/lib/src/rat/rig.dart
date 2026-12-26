/// The rat's skeleton: the body (at the hips) with the chest on it (the
/// back bends between them), the head (jaw, ears) on the chest, four legs
/// of three bones and a tail of five. A pose sets the left side's turns;
/// the right side mirrors its own pose, so one move fits every build,
/// leg and size.
///
/// Bind pose: standing on all fours, facing +Z, no joint turned (the
/// joints' frames are the world's; EXPORTS.md, "Skeleton").
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../bat/rig.dart' show mirrorTurn;
import 'spec.dart';

/// One leg's pose (its own side's turns, mirrored for the right).
class RatLegPose {
  const RatLegPose({
    this.swing = 0,
    this.spread = 0,
    this.bend = 0,
    this.foot = 0,
    this.sole,
    this.held = 0,
  });

  /// Swung forward (+) at the hip or shoulder, out to its side (+); the
  /// knee or elbow bent further (+: a front paw comes up and forward, a
  /// hind foot back and up); the toes turned up (+) or pointed (-).
  final double swing, spread, bend, foot;

  /// A planted paw ([RatRig.reach]): the turn that keeps it lying as it
  /// lies on its spot, and how firmly it is held to it (0..1).
  final Quaternion? sole;
  final double held;

  RatLegPose lerp(RatLegPose o, double t) => RatLegPose(
    swing: swing + (o.swing - swing) * t,
    spread: spread + (o.spread - spread) * t,
    bend: bend + (o.bend - bend) * t,
    foot: foot + (o.foot - foot) * t,
    sole: o.sole ?? sole,
    held: held + (o.held - held) * t,
  );

  RatLegPose operator +(RatLegPose o) => RatLegPose(
    swing: swing + o.swing,
    spread: spread + o.spread,
    bend: bend + o.bend,
    foot: foot + o.foot,
    sole: sole ?? o.sole,
    held: held + o.held,
  );
}

/// One moment of a move.
class RatPose {
  RatPose({
    Vector3? offset,
    this.yaw = 0,
    this.pitch = 0,
    this.roll = 0,
    this.spine = 0,
    this.spineYaw = 0,
    this.spineRoll = 0,
    this.headPitch = 0,
    this.headYaw = 0,
    this.headRoll = 0,
    this.jaw = 0,
    this.ears = 0,
    this.earsRight,
    this.frontL = const RatLegPose(),
    RatLegPose? frontR,
    this.hindL = const RatLegPose(),
    RatLegPose? hindR,
    this.tailLift = 0,
    this.tailSway = 0,
    this.tailWave = 0,
    this.tailPhase = 0,
  }) : offset = offset ?? Vector3.zero(),
       frontR = frontR ?? frontL,
       hindR = hindR ?? hindL;

  /// The body joint (the hips) moved from where it stands at rest.
  final Vector3 offset;

  /// The body turned about the hips: about up (+ to its left), its nose
  /// up (+), rolled (+ its left side down).
  final double yaw, pitch, roll;

  /// The back bent at the chest: the front half up (+) or down (-), and
  /// turned to its left (+), and twisted against the hips (+ its left
  /// side down).
  final double spine, spineYaw, spineRoll;

  /// The head: nose up (+), turned to its left (+), tilted.
  final double headPitch, headYaw, headRoll;

  /// The jaw open (0 shut .. 1 wide); the ears pricked forward (+) or
  /// laid back (-), the right one [earsRight] if it differs.
  final double jaw, ears;
  final double? earsRight;

  final RatLegPose frontL, frontR, hindL, hindR;

  /// The tail raised (+), swung to its left (+), and a wave along it of
  /// [tailWave] radians a joint at [tailPhase].
  final double tailLift, tailSway, tailWave, tailPhase;

  RatPose lerp(RatPose o, double t) {
    double f(double a, double b) => a + (b - a) * t;
    return RatPose(
      offset: offset + (o.offset - offset) * t,
      yaw: f(yaw, o.yaw),
      pitch: f(pitch, o.pitch),
      roll: f(roll, o.roll),
      spine: f(spine, o.spine),
      spineYaw: f(spineYaw, o.spineYaw),
      spineRoll: f(spineRoll, o.spineRoll),
      headPitch: f(headPitch, o.headPitch),
      headYaw: f(headYaw, o.headYaw),
      headRoll: f(headRoll, o.headRoll),
      jaw: f(jaw, o.jaw),
      ears: f(ears, o.ears),
      earsRight: f(earsRight ?? ears, o.earsRight ?? o.ears),
      frontL: frontL.lerp(o.frontL, t),
      frontR: frontR.lerp(o.frontR, t),
      hindL: hindL.lerp(o.hindL, t),
      hindR: hindR.lerp(o.hindR, t),
      tailLift: f(tailLift, o.tailLift),
      tailSway: f(tailSway, o.tailSway),
      tailWave: f(tailWave, o.tailWave),
      tailPhase: f(tailPhase, o.tailPhase),
    );
  }

  /// This pose with [o]'s turns added to it.
  RatPose operator +(RatPose o) => RatPose(
    offset: offset + o.offset,
    yaw: yaw + o.yaw,
    pitch: pitch + o.pitch,
    roll: roll + o.roll,
    spine: spine + o.spine,
    spineYaw: spineYaw + o.spineYaw,
    spineRoll: spineRoll + o.spineRoll,
    headPitch: headPitch + o.headPitch,
    headYaw: headYaw + o.headYaw,
    headRoll: headRoll + o.headRoll,
    jaw: jaw + o.jaw,
    ears: ears + o.ears,
    earsRight: (earsRight ?? ears) + (o.earsRight ?? o.ears),
    frontL: frontL + o.frontL,
    frontR: frontR + o.frontR,
    hindL: hindL + o.hindL,
    hindR: hindR + o.hindR,
    tailLift: tailLift + o.tailLift,
    tailSway: tailSway + o.tailSway,
    tailWave: tailWave + o.tailWave,
    tailPhase: tailPhase + o.tailPhase,
  );

  /// This pose with some of it otherwise.
  RatPose copyWith({
    Vector3? offset,
    double? yaw,
    double? pitch,
    double? roll,
    double? spine,
    double? spineYaw,
    double? spineRoll,
    double? headPitch,
    double? headYaw,
    double? headRoll,
    RatLegPose? frontL,
    RatLegPose? frontR,
    RatLegPose? hindL,
    RatLegPose? hindR,
    double? tailLift,
  }) => RatPose(
    offset: (offset ?? this.offset).clone(),
    yaw: yaw ?? this.yaw,
    pitch: pitch ?? this.pitch,
    roll: roll ?? this.roll,
    spine: spine ?? this.spine,
    spineYaw: spineYaw ?? this.spineYaw,
    spineRoll: spineRoll ?? this.spineRoll,
    headPitch: headPitch ?? this.headPitch,
    headYaw: headYaw ?? this.headYaw,
    headRoll: headRoll ?? this.headRoll,
    jaw: jaw,
    ears: ears,
    earsRight: earsRight,
    frontL: frontL ?? this.frontL,
    frontR: frontR ?? this.frontR,
    hindL: hindL ?? this.hindL,
    hindR: hindR ?? this.hindR,
    tailLift: tailLift ?? this.tailLift,
    tailSway: tailSway,
    tailWave: tailWave,
    tailPhase: tailPhase,
  );
}

Quaternion _axis(Vector3 a, double angle) =>
    Quaternion.axisAngle(a.normalized(), angle);

final _x = Vector3(1, 0, 0), _y = Vector3(0, 1, 0), _z = Vector3(0, 0, 1);

/// The rat's skeleton and how it poses.
class RatRig {
  RatRig(this.spec) {
    _setUp();
  }
  final RatSpec spec;

  /// Joint names, parents first.
  final joints = <String>[];
  final parent = <String, String?>{};

  /// Where each joint is at rest (world).
  final bind = <String, Vector3>{};

  Vector3 get bodyRest => Vector3(0, spec.standHeight, 0);

  static const sides = ['L', 'R'];
  static const tailJoints = ['tail1', 'tail2', 'tail3', 'tail4', 'tail5'];

  void _add(String name, String? up, Vector3 at) {
    joints.add(name);
    parent[name] = up;
    bind[name] = at;
  }

  static Vector3 mirror(Vector3 v) => Vector3(-v.x, v.y, v.z);

  void _setUp() {
    final s = spec, body = bodyRest;
    _add('body', null, body);
    _add('chest', 'body', body + s.chestJoint);
    _add('head', 'chest', body + s.headJoint);
    _add('jaw', 'head', body + s.jawJoint);
    _add('earL', 'head', body + s.ear.base);
    _add('earR', 'head', body + mirror(s.ear.base));
    for (final side in sides) {
      Vector3 at(Vector3 v) => body + (side == 'L' ? v : mirror(v));
      _add('arm$side', 'chest', at(s.front.top));
      _add('forearm$side', 'arm$side', at(s.front.mid));
      _add('hand$side', 'forearm$side', at(s.front.low));
    }
    for (final side in sides) {
      Vector3 at(Vector3 v) => body + (side == 'L' ? v : mirror(v));
      _add('thigh$side', 'body', at(s.hind.top));
      _add('shin$side', 'thigh$side', at(s.hind.mid));
      _add('foot$side', 'shin$side', at(s.hind.low));
    }
    for (var i = 0; i < tailJoints.length; i++) {
      _add(
        tailJoints[i],
        i == 0 ? 'body' : tailJoints[i - 1],
        body + s.tailPoints[i],
      );
    }
  }

  /// A left front leg's turns for [l].
  Map<String, Quaternion> frontTurns(RatLegPose l) => {
    'arm': _axis(_z, l.spread) * _axis(_x, -l.swing),
    'forearm': _axis(_x, -l.bend),
    'hand': _paw(l, _axis(_x, -l.foot)),
  };

  /// A left hind leg's turns for [l].
  Map<String, Quaternion> hindTurns(RatLegPose l) => {
    'thigh': _axis(_z, l.spread) * _axis(_x, -l.swing),
    'shin': _axis(_x, l.bend),
    'foot': _paw(l, _axis(_x, -l.foot - l.bend * 0.5)),
  };

  static Quaternion _paw(RatLegPose l, Quaternion own) {
    final sole = l.sole;
    if (sole == null || l.held <= 0) return own;
    if (l.held >= 1) return sole;
    // (The short way round between them.)
    final dot =
        own.x * sole.x + own.y * sole.y + own.z * sole.z + own.w * sole.w;
    final a = 1 - l.held, b = dot < 0 ? -l.held : l.held;
    return Quaternion(
      own.x * a + sole.x * b,
      own.y * a + sole.y * b,
      own.z * a + sole.z * b,
      own.w * a + sole.w * b,
    )..normalize();
  }

  /// The turns that put a paw's joint ([hind] or front, on the [left] or
  /// right) at [target], turned [lie] (both world), its hip or shoulder carried by [up] (the body's or the
  /// chest's world matrix); and how far short of it the leg stays when it
  /// cannot reach (world; zero when it does).
  (RatLegPose, Vector3) reach(
    Matrix4 up,
    Vector3 target,
    Quaternion lie, {
    required bool hind,
    required bool left,
  }) {
    final leg = hind ? spec.hind : spec.front;
    final parentAt = hind ? Vector3.zero() : spec.chestJoint;
    final v1 = leg.mid - leg.top, v2 = leg.low - leg.mid;
    // Into the hip's own space, on the left side.
    final inv = Matrix4.inverted(up);
    Vector3 side(Vector3 v) => left ? v : mirror(v);
    final g = side(inv.transformed3(target)) - (leg.top - parentAt);
    // The knee (or elbow): bent until the paw is as far off as it must.
    final a = v1.y * v2.y + v1.z * v2.z, b = v1.z * v2.y - v1.y * v2.z;
    final r = math.sqrt(a * a + b * b), phi = math.atan2(b, a);
    final need = ((g.length2 - v1.length2 - v2.length2) / 2 - v1.x * v2.x) / r;
    final open = math.acos(need.clamp(-1.0, 1.0));
    // (It folds the way it does at rest.)
    final turn = phi + (phi.isNegative ? open : -open);
    final low =
        v1 +
        Vector3(
          v2.x,
          v2.y * math.cos(turn) - v2.z * math.sin(turn),
          v2.y * math.sin(turn) + v2.z * math.cos(turn),
        );
    // The hip: out to its side, then swung to it.
    final flat = low.y * low.y + low.z * low.z;
    final k = g.length2 > low.length2 ? low.length / g.length : 1.0;
    final z = (g.z * k).clamp(-math.sqrt(flat), math.sqrt(flat));
    final y = -math.sqrt(math.max(0, flat - z * z));
    double wrap(double v) => math.atan2(math.sin(v), math.cos(v));
    final swing = -wrap(math.atan2(z, y) - math.atan2(low.z, low.y));
    final spread = wrap(math.atan2(g.y, g.x) - math.atan2(y, low.x));
    final bend = hind ? turn : -turn;
    final hipTurn = _axis(_z, spread) * _axis(_x, -swing);
    // The sole, kept lying the way it lay.
    final here = Quaternion.fromRotation(inv.getRotation()) * lie;
    final sole =
        (hipTurn * _axis(_x, turn)).conjugated() *
        (left ? here : mirrorTurn(here));
    final got = Matrix4.compose(
      Vector3.zero(),
      hipTurn,
      Vector3.all(1),
    ).transformed3(low);
    final miss = up.getRotation().transformed(side(g - got));
    return (
      RatLegPose(swing: swing, spread: spread, bend: bend, sole: sole, held: 1),
      miss,
    );
  }

  /// Every joint's turn against its parent, and the body joint's place,
  /// for [p]: what a scene's nodes (or a clip's keys) take.
  (Vector3, Map<String, Quaternion>) local(RatPose p) {
    final out = <String, Quaternion>{};
    out['body'] = _axis(_y, p.yaw) * _axis(_x, -p.pitch) * _axis(_z, p.roll);
    out['chest'] =
        _axis(_y, p.spineYaw) * _axis(_x, -p.spine) * _axis(_z, p.spineRoll);
    out['head'] =
        _axis(_y, p.headYaw) * _axis(_x, -p.headPitch) * _axis(_z, p.headRoll);
    out['jaw'] = _axis(_x, p.jaw.clamp(0.0, 1.2) * 0.7);
    final e = spec.ear;
    // (Dumbo ears sit low on the sides: they flick, they don't prick.)
    final ek = spec.earKind == 'dumbo' ? 0.35 : 0.55;
    out['earL'] = _axis(e.across, p.ears * ek);
    out['earR'] = mirrorTurn(_axis(e.across, (p.earsRight ?? p.ears) * ek));
    for (final (side, l) in [('L', p.frontL), ('R', p.frontR)]) {
      for (final en in frontTurns(l).entries) {
        out['${en.key}$side'] = side == 'L' ? en.value : mirrorTurn(en.value);
      }
    }
    for (final (side, l) in [('L', p.hindL), ('R', p.hindR)]) {
      for (final en in hindTurns(l).entries) {
        out['${en.key}$side'] = side == 'L' ? en.value : mirrorTurn(en.value);
      }
    }
    // (The tail's root keeps it off the ground as the body rears up.)
    final rootLift = math.max(0.0, p.pitch) * 0.9;
    for (var i = 0; i < tailJoints.length; i++) {
      final k = i == 0 ? 1.0 : 0.55;
      out[tailJoints[i]] =
          _axis(
            _y,
            -p.tailSway * k + p.tailWave * math.sin(p.tailPhase - i * 0.9),
          ) *
          _axis(_x, p.tailLift * k + (i == 0 ? rootLift : 0));
    }
    return (bodyRest + p.offset, out);
  }

  /// Every joint's world matrix in [p].
  Map<String, Matrix4> world(RatPose p) {
    final (at, turns) = local(p);
    final out = <String, Matrix4>{};
    for (final j in joints) {
      final up = parent[j];
      final pos = up == null ? at : bind[j]! - bind[up]!;
      final m = Matrix4.compose(
        pos,
        turns[j] ?? Quaternion.identity(),
        Vector3.all(1),
      );
      out[j] = up == null ? m : out[up]! * m;
    }
    return out;
  }
}
