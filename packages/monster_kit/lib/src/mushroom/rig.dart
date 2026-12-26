/// The walking mushroom's skeleton: the stem's foot (`body`, the root),
/// its middle (`stem`, where the arms are) and its top (`neck`: it nods
/// and tips), with the cap's own joint on that (`cap`: it spins there,
/// the stem's skin not twisting with it); a veil's joint and a joint per
/// baby mushroom on the cap; per arm an upper arm, forearm and hand; per
/// leg a thigh, shin and foot. The stem's skin follows `body`, `stem`
/// and `neck`, so it bends, and the `stem` and `neck` joints move along
/// it as well as turn, so it squashes and stretches. Legs stand by solving for where their feet
/// are (one move fits every stem, leg type and count), feet flat on the
/// ground whatever the body does; arms take angles, kept clear of the
/// body, the cap and a veil.
///
/// Bind pose: standing at rest, no joint turned (the joints' frames are
/// the world's; EXPORTS.md, "Skeleton").
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'spec.dart';

/// What a leg does in a pose: its foot moved by [offset] from where it
/// rests (world), tipped toe-down by [pitch]; or, by [carried], it goes
/// with the body (a jump, a fall), its ankle moved by [local] in the
/// body's frame.
class LegStep {
  LegStep({Vector3? offset, this.pitch = 0, this.carried = 0, Vector3? local})
    : offset = offset ?? Vector3.zero(),
      local = local ?? Vector3.zero();
  final Vector3 offset, local;
  final double pitch, carried;
}

/// One moment of a move.
class MushPose {
  MushPose({
    Vector3? offset,
    this.yaw = 0,
    this.lean = 0,
    this.roll = 0,
    this.bend = 0,
    this.sway = 0,
    this.nod = 0,
    this.tip = 0,
    this.twist = 0,
    this.squash = 0,
    this.armL = ArmPose.rest,
    this.armR,
    this.veil = 0,
    this.wobble = 0,
    this.wobblePhase = 0,
    Map<String, LegStep>? legs,
  }) : offset = offset ?? Vector3.zero(),
       legs = legs ?? {};

  /// The body joint moved from where it stands at rest (world).
  final Vector3 offset;

  /// The whole mushroom turned (radians): about up (+ to its left),
  /// leant forward (+), rolled to its left (+).
  final double yaw, lean, roll;

  /// The stem bent at its middle: forward (+), to its left (+).
  final double bend, sway;

  /// The cap nodded forward (+), tipped to its left (+), and spun on
  /// its neck to its left (+).
  final double nod, tip, twist;

  /// The stem squashed shorter (+, a share of its height) or stretched.
  final double squash;

  /// The arms ([armR] the same as [armL] if null).
  final ArmPose armL;
  final ArmPose? armR;

  /// A veil swung forward (radians), and what is on the cap wobbling
  /// ([wobble] radians at [wobblePhase]).
  final double veil, wobble, wobblePhase;

  /// By leg ([MushLeg.suffix]); a leg left out stands where it rests.
  final Map<String, LegStep> legs;

  /// This with its arms held [extra] further out from its sides.
  MushPose armsOut(double extra) {
    ArmPose out(ArmPose a) =>
        ArmPose(raise: a.raise + extra, swing: a.swing, bend: a.bend);
    return MushPose(
      offset: offset,
      yaw: yaw,
      lean: lean,
      roll: roll,
      bend: bend,
      sway: sway,
      nod: nod,
      tip: tip,
      twist: twist,
      squash: squash,
      armL: out(armL),
      armR: out(armR ?? armL),
      veil: veil,
      wobble: wobble,
      wobblePhase: wobblePhase,
      legs: legs,
    );
  }

  /// This with every lean, bend, nod and tip [k] of what it is.
  MushPose softened(double k) => MushPose(
    offset: offset,
    yaw: yaw,
    lean: lean * k,
    roll: roll * k,
    bend: bend * k,
    sway: sway * k,
    nod: nod * k,
    tip: tip * k,
    twist: twist,
    squash: squash,
    armL: armL,
    armR: armR,
    veil: veil,
    wobble: wobble,
    wobblePhase: wobblePhase,
    legs: legs,
  );

  /// This with its lean, roll and the body's move over the ground [k] of
  /// what they are.
  MushPose eased(double k) => MushPose(
    offset: Vector3(offset.x * k, offset.y, offset.z * k),
    yaw: yaw,
    lean: lean * k,
    roll: roll * k,
    bend: bend,
    sway: sway,
    nod: nod,
    tip: tip,
    twist: twist,
    squash: squash,
    armL: armL,
    armR: armR,
    veil: veil,
    wobble: wobble,
    wobblePhase: wobblePhase,
    legs: legs,
  );
}

Vector3 _turned(Quaternion q, Vector3 v) => mushTurned(q, v);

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

/// A leg solved: where its knee and ankle are (the body's frame, from
/// the body joint) and each segment's turn from rest there.
class LegSolve {
  LegSolve(this.knee, this.ankle, this.thigh, this.shin, this.foot);
  final Vector3 knee, ankle;
  final Matrix4 thigh, shin, foot;
}

/// The skeleton and how it poses.
class MushroomRig {
  MushroomRig(this.spec) {
    _setUp();
  }
  final MushroomSpec spec;

  /// Joint names, parents first.
  final joints = <String>[];
  final parent = <String, String?>{};

  /// Where each joint is at rest (world).
  final bind = <String, Vector3>{};

  final _restFrames = <String, (Matrix4, Matrix4, Matrix4)>{};

  /// The baby mushrooms' joints.
  final sprouts = <String>[];

  Vector3 get bodyRest => Vector3(0, spec.y0, 0);

  void _add(String name, String? up, Vector3 at) {
    joints.add(name);
    parent[name] = up;
    bind[name] = at;
  }

  void _setUp() {
    final s = spec;
    _add('body', null, bodyRest);
    _add('stem', 'body', Vector3(0, s.yMid, 0));
    _add('neck', 'stem', s.capJoint);
    _add('cap', 'neck', s.capJoint);
    if (s.hemY != null) _add('veil', 'neck', s.capJoint);
    if (s.topper == 'sprouts') {
      for (final (i, (t, a)) in s.topperSpots.indexed) {
        final name = 'sprout${i + 1}';
        _add(name, 'cap', s.capAt(t, a));
        sprouts.add(name);
      }
    }
    for (final a in s.arms) {
      final (elbow, wrist, _) = a.points(ArmPose.rest);
      final x = a.suffix;
      _add('arm$x', 'stem', a.shoulder);
      _add('fore$x', 'arm$x', elbow);
      _add('hand$x', 'fore$x', wrist);
    }
    for (final l in s.legs) {
      final r = _solveRaw(
        l,
        l.restAnkle - bodyRest,
        l.pole,
        l.toe,
        Vector3(0, 1, 0),
        0,
      );
      _restFrames[l.suffix] = r.$3;
      final x = l.suffix;
      _add('thigh$x', 'body', l.hip);
      _add('shin$x', 'thigh$x', bodyRest + r.$1);
      _add('foot$x', 'shin$x', bodyRest + r.$2);
    }
  }

  /// Knee, ankle and the three segments' frames for [l] with its ankle
  /// at [ankle] (the body's frame), its knee toward [pole], its foot
  /// along [toe] on a ground whose up is [up], tipped by [pitch].
  (Vector3, Vector3, (Matrix4, Matrix4, Matrix4)) _solveRaw(
    MushLeg l,
    Vector3 ankle,
    Vector3 pole,
    Vector3 toe,
    Vector3 up,
    double pitch,
  ) {
    final hip = l.hip - bodyRest;
    var d = ankle - hip;
    var len = d.length;
    if (len < 1e-9) {
      d = Vector3(0, -1, 0);
      len = 1e-9;
    }
    final dir = d / len;
    final lo = (l.l1 - l.l2).abs() * 1.05 + 1e-6, hi = l.total * 0.999;
    final reach = len.clamp(lo, hi).toDouble();
    var n = dir.cross(pole);
    if (n.length < 1e-6) n = dir.cross(Vector3(0, 0, 1));
    if (n.length < 1e-6) n = dir.cross(Vector3(1, 0, 0));
    n.normalize();
    final toward = n.cross(dir);
    final a = (l.l1 * l.l1 + reach * reach - l.l2 * l.l2) / (2 * reach);
    final h = math.sqrt(math.max(0.0, l.l1 * l.l1 - a * a));
    final knee = hip + dir * a + toward * h;
    final end = hip + dir * reach;
    final d1 = (knee - hip).normalized(), d2 = (end - knee).normalized();
    var t = toe - up * toe.dot(up);
    if (t.length < 1e-6) t = Vector3(0, 0, 1) - up * up.z;
    t.normalize();
    final across = up.cross(t)..normalize();
    final tipped = t * math.cos(pitch) - up * math.sin(pitch);
    return (knee, end, (_frame(d1, n), _frame(d2, n), _frame(tipped, across)));
  }

  /// The body's turn for [p].
  Quaternion bodyTurn(MushPose p) =>
      Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw) *
      Quaternion.axisAngle(Vector3(1, 0, 0), p.lean) *
      Quaternion.axisAngle(Vector3(0, 0, 1), -p.roll);

  /// Leg [l] in [p].
  LegSolve solve(MushLeg l, MushPose p) {
    final turn = bodyTurn(p);
    final inv = turn.conjugated();
    final at = bodyRest + p.offset;
    final step = p.legs[l.suffix];
    final planted = _turned(
      inv,
      l.restAnkle + (step?.offset ?? Vector3.zero()) - at,
    );
    final k = (step?.carried ?? 0).clamp(0.0, 1.0).toDouble();
    final carried = l.restAnkle - bodyRest + (step?.local ?? Vector3.zero());
    final ankle = planted + (carried - planted) * k;
    final upW = _turned(inv, Vector3(0, 1, 0));
    final up = (upW + (Vector3(0, 1, 0) - upW) * k).normalized();
    final toeW = _turned(
      inv,
      _turned(Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw), l.toe),
    );
    final toe = (toeW + (l.toe - toeW) * k).normalized();
    final r = _solveRaw(l, ankle, l.pole, toe, up, step?.pitch ?? 0);
    final rest = _restFrames[l.suffix]!;
    Matrix4 from(Matrix4 now, Matrix4 was) => now * (was.clone()..transpose());
    return LegSolve(
      r.$1,
      r.$2,
      from(r.$3.$1, rest.$1),
      from(r.$3.$2, rest.$2),
      from(r.$3.$3, rest.$3),
    );
  }

  /// Whether every leg reaches where [p] puts its foot.
  bool _inReach(MushPose p) {
    final turn = bodyTurn(p).conjugated();
    final at = bodyRest + p.offset;
    for (final l in spec.legs) {
      final step = p.legs[l.suffix];
      final planted = _turned(
        turn,
        l.restAnkle + (step?.offset ?? Vector3.zero()) - at,
      );
      final k = (step?.carried ?? 0).clamp(0.0, 1.0).toDouble();
      final carried = l.restAnkle - bodyRest + (step?.local ?? Vector3.zero());
      final ankle = planted + (carried - planted) * k;
      final len = (ankle - (l.hip - bodyRest)).length;
      if (len > l.total * 0.999 || len < (l.l1 - l.l2).abs() * 1.05 + 1e-6) {
        return false;
      }
    }
    return true;
  }

  /// [p], or as near it as its legs reach (short legs let the body lean
  /// and shift less): feet stay where they are put.
  MushPose reachable(MushPose p) {
    if (_inReach(p)) return p;
    for (var k = 9; k >= 0; k--) {
      final q = p.eased(k / 10);
      if (_inReach(q)) return q;
    }
    return p.eased(0);
  }

  /// Arm [a] in [p]: kept clear of the body, the cap and a veil.
  ArmPose armPose(MushArm a, MushPose p) =>
      spec.safeArm(a, a.side > 0 ? p.armL : (p.armR ?? p.armL));

  /// How far the `stem` and `neck` joints move along the stem for [p]'s
  /// squash.
  (double, double) squashOf(MushPose p) {
    final s = spec;
    final all = -p.squash.clamp(-0.4, 0.6) * (s.yTop - s.y0);
    final k = (s.yMid - s.y0) / (s.yTop - s.y0);
    return (all * k, all * (1 - k));
  }

  /// Every joint's turn against its parent, the body joint's place and
  /// the place of each joint that moves on its parent, for [p]: what a
  /// scene's nodes (or a clip's keys) take.
  (Vector3, Map<String, Quaternion>, Map<String, Vector3>) local(MushPose p) {
    p = reachable(p);
    final s = spec;
    final out = <String, Quaternion>{};
    Quaternion rx(double a) => Quaternion.axisAngle(Vector3(1, 0, 0), a);
    Quaternion ry(double a) => Quaternion.axisAngle(Vector3(0, 1, 0), a);
    Quaternion rz(double a) => Quaternion.axisAngle(Vector3(0, 0, 1), a);
    out['body'] = bodyTurn(p);
    out['stem'] = rx(p.bend) * rz(-p.sway);
    out['neck'] = rx(p.nod) * rz(-p.tip);
    out['cap'] = ry(p.twist);
    if (s.hemY != null) {
      out['veil'] = rz(0.5 * p.tip) * rx(-0.5 * p.nod + p.veil);
    }
    for (final (i, j) in sprouts.indexed) {
      out[j] =
          rx(p.wobble * math.sin(p.wobblePhase + i * 2.1)) *
          rz(p.wobble * math.cos(p.wobblePhase + i * 1.7));
    }
    for (final a in s.arms) {
      final q = armPose(a, p);
      final (upper, fore) = a.turns(q);
      out['arm${a.suffix}'] = upper;
      out['fore${a.suffix}'] = fore;
      out['hand${a.suffix}'] = rx(-0.3 * q.bend);
    }
    for (final l in s.legs) {
      final r = solve(l, p);
      final tInv = r.thigh.clone()..transpose();
      final sInv = r.shin.clone()..transpose();
      out['thigh${l.suffix}'] = _quat(r.thigh);
      out['shin${l.suffix}'] = _quat(tInv * r.shin);
      out['foot${l.suffix}'] = _quat(sInv * r.foot);
    }
    final (dStem, dCap) = squashOf(p);
    return (
      bodyRest + p.offset,
      out,
      {
        'stem': bind['stem']! - bind['body']! + Vector3(0, dStem, 0),
        'neck': bind['neck']! - bind['stem']! + Vector3(0, dCap, 0),
      },
    );
  }

  /// Every joint's world matrix in [p].
  Map<String, Matrix4> world(MushPose p) {
    final (at, turns, places) = local(p);
    final out = <String, Matrix4>{};
    for (final j in joints) {
      final up = parent[j];
      final pos = up == null ? at : places[j] ?? bind[j]! - bind[up]!;
      final m = Matrix4.compose(
        pos,
        turns[j] ?? Quaternion.identity(),
        Vector3.all(1),
      );
      out[j] = up == null ? m : out[up]! * m;
    }
    return out;
  }

  /// Wilted by [k] (0 to 1): sat on the ground, the stem gone soft and
  /// bent over forward, the cap hanging, a veil hanging from it.
  MushPose wilted(double k, double squash) => MushPose(
    offset: Vector3(0, -spec.yLow, 0),
    lean: 0.3 * k,
    bend: 1.15 * k,
    nod: 0.95 * k,
    squash: squash,
    veil: -0.75 * k,
  );

  double? _wilt;

  /// How far it can wilt (0 to 1: bent over forward, sat on the ground)
  /// before its cap is on the ground.
  double get wilt => _wilt ??= () {
    final s = spec;
    const n = 12;
    final capAt = bind['cap']!;
    final pts = [
      for (var i = 0; i < n; i++) s.rimAt(2 * math.pi * i / n) - capAt,
      for (final (t, a) in const [
        (0.0, 0.0),
        (0.5, 0.0),
        (0.5, 1.0),
        (0.5, -1.0),
      ])
        s.capAt(t, a) - capAt,
    ];
    final hem = [
      if (s.hemY != null)
        for (var i = 0; i < n; i++)
          mushAt(s.hemR, 2 * math.pi * i / n, s.hemY!) - capAt,
    ];
    double low(double k) {
      final w = world(wilted(k, 0.14));
      var lo = double.infinity;
      for (final p in pts) {
        lo = math.min(lo, w['cap']!.transformed3(p).y);
      }
      for (final p in hem) {
        lo = math.min(lo, w['veil']!.transformed3(p).y);
      }
      return lo;
    }

    if (low(1) >= 0) return 1.0;
    var a = 0.0, b = 1.0;
    for (var i = 0; i < 20; i++) {
      final m = (a + b) / 2;
      if (low(m) >= 0.01 * s.u) {
        a = m;
      } else {
        b = m;
      }
    }
    return a;
  }();
}
