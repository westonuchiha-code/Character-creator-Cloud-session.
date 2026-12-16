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
  });

  /// Swung forward (+) at the hip or shoulder, out to its side (+); the
  /// knee or elbow bent further (+: a front paw comes up and forward, a
  /// hind foot back and up); the toes turned up (+) or pointed (-).
  final double swing, spread, bend, foot;

  RatLegPose lerp(RatLegPose o, double t) => RatLegPose(
    swing: swing + (o.swing - swing) * t,
    spread: spread + (o.spread - spread) * t,
    bend: bend + (o.bend - bend) * t,
    foot: foot + (o.foot - foot) * t,
  );

  RatLegPose operator +(RatLegPose o) => RatLegPose(
    swing: swing + o.swing,
    spread: spread + o.spread,
    bend: bend + o.bend,
    foot: foot + o.foot,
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
  /// turned to its left (+).
  final double spine, spineYaw;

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
    'hand': _axis(_x, -l.foot),
  };

  /// A left hind leg's turns for [l].
  Map<String, Quaternion> hindTurns(RatLegPose l) => {
    'thigh': _axis(_z, l.spread) * _axis(_x, -l.swing),
    'shin': _axis(_x, l.bend),
    'foot': _axis(_x, -l.foot - l.bend * 0.5),
  };

  /// Every joint's turn against its parent, and the body joint's place,
  /// for [p]: what a scene's nodes (or a clip's keys) take.
  (Vector3, Map<String, Quaternion>) local(RatPose p) {
    final out = <String, Quaternion>{};
    out['body'] = _axis(_y, p.yaw) * _axis(_x, -p.pitch) * _axis(_z, p.roll);
    out['chest'] = _axis(_y, p.spineYaw) * _axis(_x, -p.spine);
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
