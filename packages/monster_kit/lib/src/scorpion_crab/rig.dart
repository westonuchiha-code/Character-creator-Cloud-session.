/// The scorpion / crab's skeleton: a body joint, the back, the tail's
/// joints (five segments and the tip, a whip's three, a spike's one),
/// per claw an arm, forearm, hand and moving finger, stalk eyes, feelers,
/// and three joints a leg. Legs stand by solving for where their feet
/// are (so one move fits every body and leg count), as the spider's do;
/// claws take angles, kept their own side of the middle in every pose.
///
/// Bind pose: standing at rest, no joint turned (the joints' frames are
/// the world's; EXPORTS.md, "Skeleton").
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../spider/rig.dart' show LegAngles, LegCommand, turnBy;
import '../spider/spec.dart' show LegSpec;
import 'spec.dart';

/// One moment of a move.
class ScPose {
  ScPose({
    Vector3? offset,
    this.yaw = 0,
    this.pitch = 0,
    this.roll = 0,
    this.backPitch = 0,
    this.backYaw = 0,
    this.tailCurl = 0,
    this.tailYaw = 0,
    this.tailStrike = 0,
    this.clawL,
    this.clawR,
    this.clawWeight = 0,
    this.openL = 0,
    this.openR = 0,
    this.eyeFold = 0,
    this.feelers = 0,
    this.feelerWave = 0,
    Map<String, LegCommand>? legs,
  }) : offset = offset ?? Vector3.zero(),
       legs = legs ?? {};

  /// The body joint moved from where it stands at rest (world).
  final Vector3 offset;

  /// The body turned (radians): about up (+ to its left), its front up,
  /// rolled (+ its left side down).
  final double yaw, pitch, roll;

  /// The back raised at its end, and swung (+ to its left).
  final double backPitch, backYaw;

  /// The tail curled further (radians over the whole tail; negative:
  /// straighter), swung (+ to its left), and its last joints struck
  /// forward (radians).
  double tailCurl;
  final double tailYaw, tailStrike;

  /// Where the claws go ([clawR] mirrors [clawL] if null), by
  /// [clawWeight] from where they rest; how far each opens (0 shut, 1
  /// wide).
  final ClawAngles? clawL, clawR;
  final double clawWeight, openL, openR;

  /// Stalk eyes folded down (0 up .. 1 down), feelers raised (radians)
  /// and swung.
  final double eyeFold, feelers, feelerWave;

  /// By leg ([LegSpec.suffix]); a leg left out stands where it rests.
  final Map<String, LegCommand> legs;
}

Vector3 _hdir(double yaw, int side) =>
    Vector3(side * math.sin(yaw), 0, math.cos(yaw));

Vector3 _dir(double yaw, int side, double rise) =>
    _hdir(yaw, side) * math.cos(rise) + Vector3(0, math.sin(rise), 0);

/// A rotation taking (x, y, z) to ([a], [b], a x b).
Matrix4 _frame(Vector3 a, Vector3 b) {
  final c = a.cross(b);
  return Matrix4(
    a.x,
    a.y,
    a.z,
    0,
    b.x,
    b.y,
    b.z,
    0,
    c.x,
    c.y,
    c.z,
    0,
    0,
    0,
    0,
    1,
  );
}

Quaternion _quat(Matrix4 m) =>
    Quaternion.fromRotation(m.getRotation())..normalize();

/// A segment's turn in body space from (yaw0, rise0) to (yaw, rise).
Matrix4 _turn(int side, double yaw, double rise, double yaw0, double rise0) {
  final d = _dir(yaw, side, rise);
  final n = _hdir(yaw, side).cross(Vector3(0, 1, 0))..normalize();
  final d0 = _dir(yaw0, side, rise0);
  final n0 = _hdir(yaw0, side).cross(Vector3(0, 1, 0))..normalize();
  final m0 = _frame(d0, n0)..transpose();
  return _frame(d, n) * m0;
}

/// The skeleton and how it poses.
class ScorpionCrabRig {
  ScorpionCrabRig(this.spec) {
    _setUp();
  }
  final ScorpionCrabSpec spec;

  /// Joint names, parents first.
  final joints = <String>[];
  final parent = <String, String?>{};

  /// Where each joint is at rest (world).
  final bind = <String, Vector3>{};

  /// Where each foot rests (world), and each leg's resting angles.
  final restFoot = <String, Vector3>{};
  final restAngles = <String, LegAngles>{};

  /// The tail's joint names, root first.
  final tailJoints = <String>[];

  Vector3 get bodyRest => Vector3(0, spec.height, 0);

  void _add(String name, String? up, Vector3 at) {
    joints.add(name);
    parent[name] = up;
    bind[name] = at;
  }

  void _setUp() {
    final body = bodyRest;
    _add('body', null, body);
    final back = spec.backJoint;
    if (back != null) _add('back', 'body', body + back);
    final tail = spec.tail;
    if (tail != null) {
      var up = spec.tailParent;
      final n = tail.kind == 'curled' || tail.kind == 'straight'
          ? tail.points.length - 2
          : tail.points.length - 1;
      for (var i = 0; i < n; i++) {
        final name = TailSpec.jointName(i);
        _add(name, up, body + tail.points[i]);
        tailJoints.add(name);
        up = name;
      }
      if (n == tail.points.length - 2) {
        _add('tailTip', up, body + tail.points[n]);
        tailJoints.add('tailTip');
      }
    }
    for (final e in spec.stalks) {
      _add('eye${e.suffix}', 'body', body + e.base);
    }
    for (final f in spec.feelers) {
      final name = spec.feelerKind == 'whips' ? 'whip' : 'antenna';
      _add('$name${f.suffix}', 'body', body + f.base);
    }
    for (final f in spec.whipTips) {
      _add('whipTip${f.suffix}', 'whip${f.suffix}', body + f.base);
    }
    for (final c in spec.claws) {
      final p = c.points(c.rest);
      final s = c.suffix;
      _add('arm$s', 'body', body + p.shoulder);
      _add('fore$s', 'arm$s', body + p.elbow);
      _add('hand$s', 'fore$s', body + p.wrist);
      _add('finger$s', 'hand$s', body + p.moving.first);
    }
    for (final l in spec.legs) {
      final hipW = body + l.hip;
      final drop = hipW.y - l.lengths[2] * math.cos(l.footTilt);
      final want = l.reach * (l.lengths[0] + l.lengths[1]);
      final across = math.sqrt(
        math.max(
          want * want - drop * drop,
          math.pow(0.3 * (l.lengths[0] + l.lengths[1]), 2).toDouble(),
        ),
      );
      final reach = across + l.lengths[2] * math.sin(l.footTilt);
      final foot = hipW + _hdir(l.restYaw, l.side) * reach;
      foot.y = l.toeLift;
      restFoot[l.suffix] = foot;
      final a = solve(l, foot - body);
      restAngles[l.suffix] = a;
      final p = legPoints(l, a);
      _add('thigh${l.suffix}', 'body', body + p[0]);
      _add('shin${l.suffix}', 'thigh${l.suffix}', body + p[1]);
      _add('foot${l.suffix}', 'shin${l.suffix}', body + p[2]);
    }
  }

  /// The angles that put [l]'s foot at [foot] (body space, from the body
  /// joint), its knee up. Out of reach, the leg stretches toward it.
  LegAngles solve(LegSpec l, Vector3 foot) {
    final r = foot - l.hip;
    final across = math.sqrt(r.x * r.x + r.z * r.z);
    final yaw = across < 1e-6 ? l.restYaw : math.atan2(l.side * r.x, r.z);
    final (l1, l2, l3) = (l.lengths[0], l.lengths[1], l.lengths[2]);
    final b = l.footTilt;
    var ax = across - l3 * math.sin(b), ay = r.y + l3 * math.cos(b);
    var d = math.sqrt(ax * ax + ay * ay);
    final lo = (l1 - l2).abs() * 1.05 + 1e-6, hi = (l1 + l2) * 0.999;
    if (d < 1e-9) {
      ax = lo;
      ay = 0;
      d = lo;
    }
    if (d < lo && ay.abs() < lo) {
      ax = math.sqrt(lo * lo - ay * ay);
      d = lo;
    }
    final dc = d.clamp(lo, hi);
    final th = math.atan2(ay, ax);
    final cosA = ((l1 * l1 + dc * dc - l2 * l2) / (2 * l1 * dc)).clamp(
      -1.0,
      1.0,
    );
    final a1 = th + math.acos(cosA);
    final kx = l1 * math.cos(a1), ky = l1 * math.sin(a1);
    final tx = ax / d * dc, ty = ay / d * dc;
    final a2 = math.atan2(ty - ky, tx - kx);
    return LegAngles(yaw, a1, a2, -(math.pi / 2 - b));
  }

  /// Hip, knee, ankle and toe of [l] at [a] (body space).
  List<Vector3> legPoints(LegSpec l, LegAngles a) {
    final hip = l.hip.clone();
    final knee = hip + _dir(a.yaw, l.side, a.thigh) * l.lengths[0];
    final ankle = knee + _dir(a.yaw, l.side, a.shin) * l.lengths[1];
    final toe = ankle + _dir(a.yaw, l.side, a.foot) * l.lengths[2];
    return [hip, knee, ankle, toe];
  }

  /// The body's turn for [p].
  Quaternion bodyTurn(ScPose p) =>
      Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw) *
      Quaternion.axisAngle(Vector3(1, 0, 0), -p.pitch) *
      Quaternion.axisAngle(Vector3(0, 0, 1), p.roll);

  /// Each leg's angles in [p].
  Map<String, LegAngles> legAngles(ScPose p) {
    final turn = bodyTurn(p);
    final inv = turn.conjugated();
    final at = bodyRest + p.offset;
    final out = <String, LegAngles>{};
    for (final l in spec.legs) {
      final c = p.legs[l.suffix];
      final foot = c?.foot ?? restFoot[l.suffix]!;
      var a = solve(l, turnBy(inv, foot - at));
      if (c != null && c.angles != null && c.weight > 0) {
        a = a.lerp(c.angles!, c.weight.clamp(0.0, 1.0));
      }
      out[l.suffix] = a;
    }
    return out;
  }

  /// Whether its legs in [p] keep out of its arms, its back and each
  /// other (one made of stones: its parts are thick).
  bool legsClear(ScPose p) {
    final angles = legAngles(p);
    for (final side in const [1, -1]) {
      final ways = [
        for (final l in spec.legs)
          if (l.side == side) angles[l.suffix]!.yaw,
      ];
      final rest = [
        for (final l in spec.legs)
          if (l.side == side) l.restYaw,
      ];
      if (ways.first < rest.first - 0.1 || ways.last > rest.last + 0.14) {
        return false;
      }
      for (var i = 0; i + 1 < ways.length; i++) {
        if (ways[i + 1] - ways[i] < (rest[i + 1] - rest[i]) * 0.75) {
          return false;
        }
      }
    }
    return true;
  }

  /// Claw [c]'s angles in [p]: from rest toward the pose's, kept its own
  /// side of the middle.
  ClawAngles clawAngles(ClawSpec c, ScPose p) {
    final want = c.side > 0 ? p.clawL : (p.clawR ?? p.clawL);
    if (want == null || p.clawWeight <= 0) return c.rest;
    final a = c.rest.lerp(want, p.clawWeight.clamp(0.0, 1.0));
    return c.safe(a, spec.handGap * spec.u);
  }

  /// Every joint's turn against its parent, and the body joint's place,
  /// for [p]: what a scene's nodes (or a clip's keys) take.
  (Vector3, Map<String, Quaternion>) local(ScPose p) {
    final out = <String, Quaternion>{};
    out['body'] = bodyTurn(p);
    if (spec.backJoint != null) {
      out['back'] =
          Quaternion.axisAngle(Vector3(0, 1, 0), p.backYaw) *
          Quaternion.axisAngle(Vector3(1, 0, 0), p.backPitch);
    }
    final n = tailJoints.length;
    for (final (i, j) in tailJoints.indexed) {
      final last = i >= n - 3 ? p.tailStrike / 3 : 0.0;
      out[j] =
          Quaternion.axisAngle(Vector3(0, 1, 0), p.tailYaw / n) *
          Quaternion.axisAngle(Vector3(1, 0, 0), p.tailCurl / n + last);
    }
    for (final e in spec.stalks) {
      out['eye${e.suffix}'] =
          Quaternion.axisAngle(Vector3(0, 0, 1), -e.side * p.eyeFold * 0.3) *
          Quaternion.axisAngle(Vector3(1, 0, 0), p.eyeFold * 1.1);
    }
    final wave = p.feelerWave;
    for (final f in spec.feelers) {
      final name = spec.feelerKind == 'whips' ? 'whip' : 'antenna';
      out['$name${f.suffix}'] =
          Quaternion.axisAngle(Vector3(0, 1, 0), f.side * wave) *
          Quaternion.axisAngle(Vector3(1, 0, 0), -p.feelers);
    }
    for (final f in spec.whipTips) {
      out['whipTip${f.suffix}'] =
          Quaternion.axisAngle(Vector3(0, 1, 0), -f.side * wave * 0.6) *
          Quaternion.axisAngle(Vector3(1, 0, 0), -p.feelers * 0.5);
    }
    for (final c in spec.claws) {
      final s = c.suffix;
      final rest = c.rest, a = clawAngles(c, p);
      final m = [
        for (var k = 0; k < 3; k++)
          _turn(
            c.side,
            a.segment(k).$1,
            a.segment(k).$2,
            rest.segment(k).$1,
            rest.segment(k).$2,
          ),
      ];
      final inv0 = m[0].clone()..transpose();
      final inv1 = m[1].clone()..transpose();
      out['arm$s'] = _quat(m[0]);
      out['fore$s'] = _quat(inv0 * m[1]);
      out['hand$s'] = _quat(inv1 * m[2]);
      final open = c.side > 0 ? p.openL : p.openR;
      final hinge = c.points(rest).hinge;
      out['finger$s'] = Quaternion.axisAngle(hinge, open.clamp(0.0, 1.0) * 0.6);
    }
    final angles = legAngles(p);
    for (final l in spec.legs) {
      final rest = restAngles[l.suffix]!, a = angles[l.suffix]!;
      final t = _turn(l.side, a.yaw, a.thigh, rest.yaw, rest.thigh);
      final s = _turn(l.side, a.yaw, a.shin, rest.yaw, rest.shin);
      final f = _turn(l.side, a.yaw, a.foot, rest.yaw, rest.foot);
      final tInv = t.clone()..transpose();
      final sInv = s.clone()..transpose();
      out['thigh${l.suffix}'] = _quat(t);
      out['shin${l.suffix}'] = _quat(tInv * s);
      out['foot${l.suffix}'] = _quat(sInv * f);
    }
    return (bodyRest + p.offset, out);
  }

  /// Every joint's world matrix in [p].
  Map<String, Matrix4> world(ScPose p) {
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
