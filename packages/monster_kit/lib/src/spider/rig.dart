/// The spider's skeleton: a body joint, the abdomen (and its fan), the
/// jaws and feelers, and three joints a leg (thigh, shin, foot) for any
/// number of legs. Legs stand by solving for where their feet are (so one
/// move fits every body and leg count), or take set angles.
///
/// Bind pose: the spider standing at rest, no joint turned (the joints'
/// frames are the world's; EXPORTS.md, "Skeleton").
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'spec.dart';

/// A leg's angles, in body space: [yaw] round from straight ahead (its
/// foot's way, radians), and each segment's rise above level ([thigh],
/// [shin], [foot]; negative points down).
class LegAngles {
  const LegAngles(this.yaw, this.thigh, this.shin, this.foot);
  final double yaw, thigh, shin, foot;

  LegAngles lerp(LegAngles o, double t) => LegAngles(
    yaw + (o.yaw - yaw) * t,
    thigh + (o.thigh - thigh) * t,
    shin + (o.shin - shin) * t,
    foot + (o.foot - foot) * t,
  );

  /// These angles moved by [d] each (yaw, thigh, shin, foot).
  LegAngles plus(double y, double a, double b, double c) =>
      LegAngles(yaw + y, thigh + a, shin + b, foot + c);
}

/// What a leg does in a pose: its foot goes to [foot] (world, the
/// standing spider's ground), or, by [weight], it takes [angles].
class LegCommand {
  const LegCommand(this.foot, {this.angles, this.weight = 0});
  final Vector3 foot;
  final LegAngles? angles;
  final double weight;
}

/// One moment of a move.
class SpiderPose {
  SpiderPose({
    Vector3? offset,
    this.yaw = 0,
    this.pitch = 0,
    this.roll = 0,
    this.abdomenPitch = 0,
    this.abdomenYaw = 0,
    this.jaws = 0,
    this.palps = 0,
    this.palpsRight,
    this.fan = 0,
    Map<String, LegCommand>? legs,
  }) : offset = offset ?? Vector3.zero(),
       legs = legs ?? {};

  /// The body joint moved from where it stands at rest (world).
  final Vector3 offset;

  /// The body turned (radians): about up (+ to its left), its front up,
  /// rolled (+ its left side down).
  final double yaw, pitch, roll;

  /// The abdomen raised at its back, and swung (+ to its left).
  final double abdomenPitch, abdomenYaw;

  /// Jaws open (0 shut .. 1 wide), feelers raised (radians; the right
  /// one [palpsRight] if it differs), the fan raised (0 down .. 1 up).
  final double jaws, palps, fan;
  final double? palpsRight;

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

/// [v] turned by [q] the way a node's rotation turns it.
/// (vector_math's `Quaternion.rotated` turns the other way.)
Vector3 turnBy(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);

Quaternion _quat(Matrix4 m) =>
    Quaternion.fromRotation(m.getRotation())..normalize();

/// The spider's skeleton and how it poses.
class SpiderRig {
  SpiderRig(this.spec) {
    _setUp();
  }
  final SpiderSpec spec;

  /// Joint names, parents first.
  final joints = <String>[];
  final parent = <String, String?>{};

  /// Where each joint is at rest (world).
  final bind = <String, Vector3>{};

  /// Where each foot rests (world), and each leg's resting angles.
  final restFoot = <String, Vector3>{};
  final restAngles = <String, LegAngles>{};

  Vector3 get bodyRest => Vector3(0, spec.height, 0);

  /// A feeler leg's angles at rest.
  static const feelerAngles = LegAngles(0.3, 0.6, 0.3, 0.12);

  /// Palps point forward and down at rest.
  Vector3 palpDir(int side) =>
      Vector3(side * 0.22, spec.palpKind == 'long' ? -0.75 : -0.55, 0.8)
        ..normalize();

  void _add(String name, String? up, Vector3 at) {
    joints.add(name);
    parent[name] = up;
    bind[name] = at;
  }

  void _setUp() {
    final body = bodyRest;
    _add('body', null, body);
    final ab = body + spec.abdomenJoint;
    _add('abdomen', 'body', ab);
    if (spec.fan) _add('fan', 'abdomen', ab + spec.fanHinge);
    _add('jawL', 'body', body + spec.jawLeft);
    _add('jawR', 'body', body + _mirror(spec.jawLeft));
    final palp = spec.palpLeft;
    if (palp != null) {
      for (final side in const [1, -1]) {
        final s = side > 0 ? 'L' : 'R';
        final at = body + (side > 0 ? palp : _mirror(palp));
        _add('palp$s', 'body', at);
        _add('palpTip$s', 'palp$s', at + palpDir(side) * spec.palpLength);
      }
    }
    for (final l in spec.legs) {
      final hipW = body + l.hip;
      final LegAngles a;
      if (l.feeler) {
        a = feelerAngles;
      } else {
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
        a = solve(l, foot - body);
      }
      restAngles[l.suffix] = a;
      if (l.feeler) {
        restFoot[l.suffix] = body + legPoints(l, a)[3]
          ..y = 0;
      }
      final p = legPoints(l, a);
      _add('thigh${l.suffix}', 'body', body + p[0]);
      _add('shin${l.suffix}', 'thigh${l.suffix}', body + p[1]);
      _add('foot${l.suffix}', 'shin${l.suffix}', body + p[2]);
    }
  }

  static Vector3 _mirror(Vector3 v) => Vector3(-v.x, v.y, v.z);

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
      // Too close to bend that far: the foot slides out along the ground
      // rather than through it.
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

  /// A segment's turn in body space (from its rest way).
  Matrix4 _segment(LegSpec l, LegAngles a, LegAngles rest, int k) {
    double rise(LegAngles x) => switch (k) {
      0 => x.thigh,
      1 => x.shin,
      _ => x.foot,
    };
    final d = _dir(a.yaw, l.side, rise(a));
    final n = _hdir(a.yaw, l.side).cross(Vector3(0, 1, 0))..normalize();
    final d0 = _dir(rest.yaw, l.side, rise(rest));
    final n0 = _hdir(rest.yaw, l.side).cross(Vector3(0, 1, 0))..normalize();
    final m0 = _frame(d0, n0)..transpose();
    return _frame(d, n) * m0;
  }

  /// The body's turn for [p].
  Quaternion bodyTurn(SpiderPose p) =>
      Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw) *
      Quaternion.axisAngle(Vector3(1, 0, 0), -p.pitch) *
      Quaternion.axisAngle(Vector3(0, 0, 1), p.roll);

  /// Each leg's angles in [p].
  Map<String, LegAngles> legAngles(SpiderPose p) {
    final turn = bodyTurn(p);
    final inv = turn.conjugated();
    final at = bodyRest + p.offset;
    final out = <String, LegAngles>{};
    for (final l in spec.legs) {
      final rest = restAngles[l.suffix]!;
      final c = p.legs[l.suffix];
      var a = rest;
      if (!l.feeler) {
        final foot = c?.foot ?? restFoot[l.suffix]!;
        a = solve(l, turnBy(inv, foot - at));
      }
      if (c != null && c.angles != null && c.weight > 0) {
        a = a.lerp(c.angles!, c.weight.clamp(0.0, 1.0));
      }
      out[l.suffix] = a;
    }
    return out;
  }

  /// Every joint's turn against its parent, and the body joint's place,
  /// for [p]: what a scene's nodes (or a clip's keys) take.
  (Vector3, Map<String, Quaternion>) local(SpiderPose p) {
    final out = <String, Quaternion>{};
    out['body'] = bodyTurn(p);
    out['abdomen'] =
        Quaternion.axisAngle(Vector3(0, 1, 0), p.abdomenYaw) *
        Quaternion.axisAngle(Vector3(1, 0, 0), p.abdomenPitch);
    if (spec.fan) {
      out['fan'] = Quaternion.axisAngle(Vector3(1, 0, 0), p.fan * 1.25);
    }
    final o = p.jaws.clamp(0.0, 1.2);
    out['jawL'] =
        Quaternion.axisAngle(Vector3(0, 0, 1), o * 0.45) *
        Quaternion.axisAngle(Vector3(1, 0, 0), -o * 0.35);
    out['jawR'] =
        Quaternion.axisAngle(Vector3(0, 0, 1), -o * 0.45) *
        Quaternion.axisAngle(Vector3(1, 0, 0), -o * 0.35);
    if (spec.palpLeft != null) {
      for (final (s, lift) in [
        ('L', p.palps),
        ('R', p.palpsRight ?? p.palps),
      ]) {
        out['palp$s'] = Quaternion.axisAngle(Vector3(1, 0, 0), -lift);
        out['palpTip$s'] = Quaternion.axisAngle(Vector3(1, 0, 0), -lift * 0.6);
      }
    }
    final angles = legAngles(p);
    for (final l in spec.legs) {
      final rest = restAngles[l.suffix]!, a = angles[l.suffix]!;
      final t = _segment(l, a, rest, 0);
      final s = _segment(l, a, rest, 1);
      final f = _segment(l, a, rest, 2);
      final tInv = t.clone()..transpose();
      final sInv = s.clone()..transpose();
      out['thigh${l.suffix}'] = _quat(t);
      out['shin${l.suffix}'] = _quat(tInv * s);
      out['foot${l.suffix}'] = _quat(sInv * f);
    }
    return (bodyRest + p.offset, out);
  }

  /// Every joint's world matrix in [p].
  Map<String, Matrix4> world(SpiderPose p) {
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
