/// The bat's skeleton: body, head (jaw, ears), each wing's arm, forearm,
/// hand and three fingers of two bones, hips, legs and a tail of three.
/// A pose sets the left side's turns; the right side mirrors its own
/// pose, so one move fits both, every body and every wing.
///
/// Bind pose: flying level with the wings spread flat, no joint turned
/// (the joints' frames are the world's; EXPORTS.md, "Skeleton").
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'spec.dart';

/// One wing's pose (its own side's turns, mirrored for the right).
class WingPose {
  const WingPose({
    this.flap = 0,
    this.sweep = 0,
    this.twist = 0,
    this.fold = 0,
    this.close = 0,
    this.curl = 0,
  });

  /// Raised at the shoulder (radians, + up), swept forward (+), its
  /// front edge tipped up (+).
  final double flap, sweep, twist;

  /// 0 spread .. 1 folded against the body (elbow, wrist and fingers).
  final double fold;

  /// Fingers drawn together (on top of [fold]).
  final double close;

  /// The hand turned about the forearm (+ the fingers down and in: a
  /// wing wrapped round the body).
  final double curl;

  WingPose lerp(WingPose o, double t) => WingPose(
    flap: flap + (o.flap - flap) * t,
    sweep: sweep + (o.sweep - sweep) * t,
    twist: twist + (o.twist - twist) * t,
    fold: fold + (o.fold - fold) * t,
    close: close + (o.close - close) * t,
    curl: curl + (o.curl - curl) * t,
  );
}

/// One leg's pose.
class BatLegPose {
  const BatLegPose({
    this.raise = 0,
    this.spread = 0,
    this.knee = 0,
    this.toe = 0,
  });

  /// The thigh swung up (+) and out (+), the knee bent (+ down), the toes
  /// curled.
  final double raise, spread, knee, toe;

  BatLegPose lerp(BatLegPose o, double t) => BatLegPose(
    raise: raise + (o.raise - raise) * t,
    spread: spread + (o.spread - spread) * t,
    knee: knee + (o.knee - knee) * t,
    toe: toe + (o.toe - toe) * t,
  );
}

/// One moment of a move.
class BatPose {
  BatPose({
    Vector3? offset,
    this.yaw = 0,
    this.pitch = 0,
    this.roll = 0,
    this.headPitch = 0,
    this.headYaw = 0,
    this.headRoll = 0,
    this.jaw = 0,
    this.ears = 0,
    this.earsRight,
    this.left = const WingPose(),
    WingPose? right,
    this.legL = const BatLegPose(),
    BatLegPose? legR,
    this.tailCurl = 0,
    this.tailSway = 0,
  }) : offset = offset ?? Vector3.zero(),
       right = right ?? left,
       legR = legR ?? legL;

  /// The body joint moved from where it flies at rest (world).
  final Vector3 offset;

  /// The body turned: about up (+ to its left), its nose up (+), rolled
  /// (+ its left side up).
  final double yaw, roll;
  double pitch;

  /// The head: nose up (+), turned to its left (+), tilted.
  final double headPitch, headYaw, headRoll;

  /// The jaw open (0 shut .. 1 wide); the ears tipped forward (+) or
  /// laid back (-), the right one [earsRight] if it differs.
  final double jaw;
  double ears;
  final double? earsRight;

  final WingPose left, right;
  final BatLegPose legL, legR;

  /// The tail curled down (+ each joint), and swung to its left (+).
  final double tailCurl, tailSway;

  /// Turned further about up and rolled further.
  BatPose turned({double yaw = 0, double roll = 0}) => BatPose(
    offset: offset,
    yaw: this.yaw + yaw,
    pitch: pitch,
    roll: this.roll + roll,
    headPitch: headPitch,
    headYaw: headYaw,
    headRoll: headRoll,
    jaw: jaw,
    ears: ears,
    earsRight: earsRight,
    left: left,
    right: right,
    legL: legL,
    legR: legR,
    tailCurl: tailCurl,
    tailSway: tailSway,
  );

  BatPose lerp(BatPose o, double t) {
    double f(double a, double b) => a + (b - a) * t;
    return BatPose(
      offset: offset + (o.offset - offset) * t,
      yaw: f(yaw, o.yaw),
      pitch: f(pitch, o.pitch),
      roll: f(roll, o.roll),
      headPitch: f(headPitch, o.headPitch),
      headYaw: f(headYaw, o.headYaw),
      headRoll: f(headRoll, o.headRoll),
      jaw: f(jaw, o.jaw),
      ears: f(ears, o.ears),
      earsRight: f(earsRight ?? ears, o.earsRight ?? o.ears),
      left: left.lerp(o.left, t),
      right: right.lerp(o.right, t),
      legL: legL.lerp(o.legL, t),
      legR: legR.lerp(o.legR, t),
      tailCurl: f(tailCurl, o.tailCurl),
      tailSway: f(tailSway, o.tailSway),
    );
  }
}

Quaternion _axis(Vector3 a, double angle) =>
    Quaternion.axisAngle(a.normalized(), angle);

final _x = Vector3(1, 0, 0), _y = Vector3(0, 1, 0), _z = Vector3(0, 0, 1);

/// The right side's turn for the left side's [q] (mirrored across x = 0).
Quaternion mirrorTurn(Quaternion q) => Quaternion(q.x, -q.y, -q.z, q.w);

/// The bat's skeleton and how it poses.
class BatRig {
  BatRig(this.spec) {
    _setUp();
  }
  final BatSpec spec;

  /// Joint names, parents first.
  final joints = <String>[];
  final parent = <String, String?>{};

  /// Where each joint is at rest (world).
  final bind = <String, Vector3>{};

  Vector3 get bodyRest => Vector3(0, spec.flyHeight, 0);

  /// The left wing's bones' ways at rest (body space): upper arm and
  /// forearm, and each finger's angle back from straight out (radians).
  late final Vector3 armDir, forearmDir;
  late final Map<int, double> fingerAngle;

  static const sides = ['L', 'R'];

  void _add(String name, String? up, Vector3 at) {
    joints.add(name);
    parent[name] = up;
    bind[name] = at;
  }

  static Vector3 mirror(Vector3 v) => Vector3(-v.x, v.y, v.z);

  /// A left side's [v] as it is on [side].
  static Vector3 onSide(String side, Vector3 v) =>
      side == 'L' ? v.clone() : mirror(v);

  void _setUp() {
    final s = spec, body = bodyRest;
    _add('body', null, body);
    _add('head', 'body', body + s.headJoint);
    _add('jaw', 'head', body + s.jawJoint);
    _add('earL', 'head', body + s.ear.base);
    _add('earR', 'head', body + mirror(s.ear.base));
    final w = s.wing;
    for (final side in sides) {
      Vector3 at(Vector3 v) => body + (side == 'L' ? v : mirror(v));
      _add('arm$side', 'body', at(w.shoulder));
      _add('forearm$side', 'arm$side', at(w.elbow));
      _add('hand$side', 'forearm$side', at(w.wrist));
      for (final f in const [3, 4, 5]) {
        _add('finger$f$side', 'hand$side', at(w.wrist));
        _add('finger${f}tip$side', 'finger$f$side', at(w.knuckle[f]!));
      }
    }
    _add('hips', 'body', body + s.hips);
    final l = s.leg;
    for (final side in sides) {
      Vector3 at(Vector3 v) => body + (side == 'L' ? v : mirror(v));
      _add('thigh$side', 'hips', at(l.hip));
      _add('shin$side', 'thigh$side', at(l.knee));
      _add('foot$side', 'shin$side', at(l.ankle));
    }
    _add('tail1', 'hips', body + s.tailPoints[0]);
    _add('tail2', 'tail1', body + s.tailPoints[1]);
    _add('tail3', 'tail2', body + s.tailPoints[2]);
    armDir = (w.elbow - w.shoulder).normalized();
    forearmDir = (w.wrist - w.elbow).normalized();
    double back(Vector3 v) => math.atan2(-v.z, v.x);
    fingerAngle = {
      for (final f in const [3, 4, 5]) f: back(w.knuckle[f]! - w.wrist),
    };
  }

  /// The body's turn for [p].
  Quaternion bodyTurn(BatPose p) =>
      Quaternion.axisAngle(_y, p.yaw) *
      Quaternion.axisAngle(_x, -p.pitch) *
      Quaternion.axisAngle(_z, p.roll);

  /// A left wing's joints' turns for [w].
  Map<String, Quaternion> wingTurns(WingPose w) {
    final fold = w.fold.clamp(0.0, 1.2);
    final close = math.max(fold, w.close).clamp(0.0, 1.0);
    final out = <String, Quaternion>{
      'arm':
          _axis(_z, w.flap) *
          _axis(_y, -w.sweep + fold * 0.95) *
          _axis(armDir, w.twist),
      'forearm': _axis(_y, -fold * 2.05),
      'hand': _axis(forearmDir, w.curl) * _axis(_y, fold * 2.45),
    };
    final a3 = fingerAngle[3]!;
    for (final f in const [3, 4, 5]) {
      // (Each finger closes onto the long front one; their tips fold.)
      out['finger$f'] = _axis(_y, -(fingerAngle[f]! - a3) * close);
      out['finger${f}tip'] = _axis(_y, fold * (0.55 - 0.1 * (f - 3)));
    }
    return out;
  }

  /// A left leg's joints' turns for [l].
  Map<String, Quaternion> legTurns(BatLegPose l) => {
    'thigh': _axis(_y, -l.spread) * _axis(_x, l.raise),
    'shin': _axis(_x, l.knee),
    'foot': _axis(_x, l.toe),
  };

  /// Every joint's turn against its parent, and the body joint's place,
  /// for [p]: what a scene's nodes (or a clip's keys) take.
  (Vector3, Map<String, Quaternion>) local(BatPose p) {
    final out = <String, Quaternion>{};
    out['body'] = bodyTurn(p);
    out['head'] =
        _axis(_y, p.headYaw) * _axis(_x, -p.headPitch) * _axis(_z, p.headRoll);
    out['jaw'] = _axis(_x, p.jaw.clamp(0.0, 1.2) * 0.75);
    final e = spec.ear;
    // (Joined ears are one piece across the head: they barely move.)
    final ek = spec.earKind == 'joined' ? 0.25 : 1.0;
    out['earL'] = _axis(e.across, -p.ears * 0.6 * ek);
    out['earR'] = mirrorTurn(
      _axis(e.across, -(p.earsRight ?? p.ears) * 0.6 * ek),
    );
    for (final (side, w) in [('L', p.left), ('R', p.right)]) {
      for (final en in wingTurns(w).entries) {
        out['${en.key}$side'] = side == 'L' ? en.value : mirrorTurn(en.value);
      }
    }
    for (final (side, l) in [('L', p.legL), ('R', p.legR)]) {
      for (final en in legTurns(l).entries) {
        out['${en.key}$side'] = side == 'L' ? en.value : mirrorTurn(en.value);
      }
    }
    for (final (i, j) in const ['tail1', 'tail2', 'tail3'].indexed) {
      out[j] =
          _axis(_y, p.tailSway * (i == 0 ? 1 : 0.6)) *
          _axis(_x, p.tailCurl * (0.7 + 0.3 * i));
    }
    return (bodyRest + p.offset, out);
  }

  /// Every joint's world matrix in [p].
  Map<String, Matrix4> world(BatPose p) {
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
