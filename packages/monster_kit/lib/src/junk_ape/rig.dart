/// The junkyard ape's skeleton: a body and chest, a head with a jaw, two
/// arms (shoulder, elbow, fist) and two legs (hip, knee, foot), hinged
/// where its wheels are. Its fists and feet are placed (a pose says where
/// each one is) and the elbows and knees follow, so they stay on the
/// ground while the body moves over them. Metres, +Y up, facing +Z, its
/// left +X.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

/// The joints that carry its body (each plate and loose piece has a
/// joint of its own under one of these, so it can fall off).
const junkApeJoints = <(String, String?, (double, double, double))>[
  ('root', null, (0, 0, 0)),
  ('body', 'root', (0, 3.1, -1.5)),
  ('chest', 'body', (0, 4.8, -0.2)),
  ('head', 'chest', (0, 5.75, 2.3)),
  ('jaw', 'head', (0, 5.25, 2.9)),
  ('shoulder_L', 'chest', (3.0, 5.7, 0.7)),
  ('elbow_L', 'shoulder_L', (3.75, 3.5, 1.4)),
  ('fist_L', 'elbow_L', (3.75, 1.4, 3.2)),
  ('shoulder_R', 'chest', (-3.0, 5.7, 0.7)),
  ('elbow_R', 'shoulder_R', (-3.75, 3.5, 1.4)),
  ('fist_R', 'elbow_R', (-3.75, 1.4, 3.2)),
  ('hip_L', 'body', (1.0, 2.6, -1.7)),
  ('knee_L', 'hip_L', (2.0, 1.6, -1.0)),
  ('foot_L', 'knee_L', (2.0, 0.7, -1.4)),
  ('hip_R', 'body', (-1.0, 2.6, -1.7)),
  ('knee_R', 'hip_R', (-2.0, 1.6, -1.0)),
  ('foot_R', 'knee_R', (-2.0, 0.7, -1.4)),
];

/// Where joint [name] rests.
Vector3 junkApeBind(String name) {
  for (final (n, _, (x, y, z)) in junkApeJoints) {
    if (n == name) return Vector3(x, y, z);
  }
  throw ArgumentError(name);
}

/// A pose. Angles in radians: a pitch tips the nose down, a yaw turns to
/// its left, a roll leans to its right. [body] moves the hips from where
/// they rest; each fist and foot is moved from where it rests on the
/// ground (in the monster's own space, so it stays put as the body
/// moves).
class ApePose {
  /// The whole monster's place (a knock back slides it).
  final root = Vector3.zero();
  final body = Vector3.zero();
  double bodyPitch = 0, bodyYaw = 0, bodyRoll = 0;
  double chestPitch = 0, chestYaw = 0, chestRoll = 0;
  double headPitch = 0, headYaw = 0, headRoll = 0;

  /// The jaw dropped open.
  double jaw = 0;
  final fistL = Vector3.zero(), fistR = Vector3.zero();
  double fistPitchL = 0, fistPitchR = 0, fistYawL = 0, fistYawR = 0;

  /// Each fist turned about its own length (a lifted fist lies along
  /// its forearm: this turns the back of the hand round it).
  double fistTwistL = 0, fistTwistR = 0;
  final footL = Vector3.zero(), footR = Vector3.zero();

  /// How far the lump of scrap it throws is out of its chest and in its
  /// right fist (0: stowed inside it; 1: in the fist).
  double lumpHold = 0;
}

Quaternion _turn(double pitch, double yaw, double roll) =>
    Quaternion.axisAngle(Vector3(0, 1, 0), yaw) *
    Quaternion.axisAngle(Vector3(1, 0, 0), pitch) *
    Quaternion.axisAngle(Vector3(0, 0, 1), roll);

/// [v] turned by [q], the way the engine's matrices turn it
/// (`Quaternion.rotated` turns the other way).
Vector3 quatTurn(Quaternion q, Vector3 v) => q.conjugated().rotated(v);

/// The turn that takes x, y and z to [ex], [ey] and [ez].
Quaternion quatFromAxes(Vector3 ex, Vector3 ey, Vector3 ez) {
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

/// From turn [a] to turn [b] by [t] (0 to 1), the short way.
Quaternion quatSlerp(Quaternion a, Quaternion b, double t) {
  var d = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
  final s = d < 0 ? -1.0 : 1.0;
  d = d.abs();
  double ka, kb;
  if (d > 0.9995) {
    ka = 1 - t;
    kb = t;
  } else {
    final th = math.acos(d), sn = math.sin(th);
    ka = math.sin((1 - t) * th) / sn;
    kb = math.sin(t * th) / sn;
  }
  kb *= s;
  return Quaternion(
    a.x * ka + b.x * kb,
    a.y * ka + b.y * kb,
    a.z * ka + b.z * kb,
    a.w * ka + b.w * kb,
  )..normalize();
}

/// The turn that takes the pair ([a1] with [n1] square to it) onto the
/// pair ([a2], [n2]).
Quaternion _pairTurn(Vector3 a1, Vector3 n1, Vector3 a2, Vector3 n2) {
  final c1 = a1.cross(n1), c2 = a2.cross(n2);
  Vector3 col(double x, double y, double z) => a2 * x + n2 * y + c2 * z;
  return quatFromAxes(
    col(a1.x, n1.x, c1.x),
    col(a1.y, n1.y, c1.y),
    col(a1.z, n1.z, c1.z),
  )..normalize();
}

/// Where every body joint is in a pose (the monster's own space, before
/// [ApePose.root]): its place and its turn from rest.
class ApeFrame {
  final at = <String, Vector3>{};
  final turn = <String, Quaternion>{};
}

/// The junkyard ape's skeleton.
class JunkApeRig {
  JunkApeRig() {
    for (final (n, p, (x, y, z)) in junkApeJoints) {
      bind[n] = Vector3(x, y, z);
      parent[n] = p;
    }
  }
  final bind = <String, Vector3>{};
  final parent = <String, String?>{};

  /// Its body joints, parents first.
  List<String> get joints => [for (final (n, _, _) in junkApeJoints) n];

  void _child(ApeFrame f, String joint, Quaternion local) {
    final up = parent[joint]!;
    f.at[joint] = f.at[up]! + quatTurn(f.turn[up]!, bind[joint]! - bind[up]!);
    f.turn[joint] = f.turn[up]! * local;
  }

  /// A limb of two bones from [a] (already placed) through [b] to [c],
  /// its end brought to [target] and turned [end].
  void _limb(
    ApeFrame f,
    String a,
    String b,
    String c,
    Vector3 target,
    Quaternion end,
    double follow,
  ) {
    final up = parent[a]!;
    final root = f.at[up]! + quatTurn(f.turn[up]!, bind[a]! - bind[up]!);
    final u = bind[b]! - bind[a]!, l = bind[c]! - bind[b]!;
    final la = u.length, lb = l.length;
    final n1 = u.cross(l)..normalize();
    final d = target - root;
    final reach = d.length.clamp((la - lb).abs() + 0.02, la + lb - 0.02);
    final dh = d.normalized();
    final x = (la * la - lb * lb + reach * reach) / (2 * reach);
    final h = math.sqrt(math.max(0, la * la - x * x));
    // (The limb keeps bending the way it does at rest, carried round
    // with what it hangs from.)
    final hint = quatTurn(f.turn[up]!, n1);
    var n2 = hint - dh * hint.dot(dh);
    if (n2.length < 1e-4) n2 = n1 - dh * n1.dot(dh);
    n2.normalize();
    final mid = root + dh * x + dh.cross(n2) * h;
    final tip = root + dh * reach;
    f.at[a] = root;
    f.turn[a] = _pairTurn(u.normalized(), n1, (mid - root).normalized(), n2);
    f.at[b] = mid;
    f.turn[b] = _pairTurn(l.normalized(), n1, (tip - mid).normalized(), n2);
    f.at[c] = tip;
    // (A lifted end turns with the limb it is on; a planted one lies as
    // it is put.)
    f.turn[c] = (quatSlerp(Quaternion.identity(), f.turn[b]!, follow) * end)
      ..normalize();
  }

  /// Where every body joint is in pose [p].
  ApeFrame frame(ApePose p) {
    final f = ApeFrame();
    f.at['root'] = Vector3.zero();
    f.turn['root'] = Quaternion.identity();
    f.at['body'] = bind['body']! + p.body;
    f.turn['body'] = _turn(p.bodyPitch, p.bodyYaw, p.bodyRoll);
    _child(f, 'chest', _turn(p.chestPitch, p.chestYaw, p.chestRoll));
    _child(f, 'head', _turn(p.headPitch, p.headYaw, p.headRoll));
    _child(f, 'jaw', _turn(p.jaw, 0, 0));
    for (final (s, fist, pitch, yaw, twist, foot) in [
      ('L', p.fistL, p.fistPitchL, p.fistYawL, p.fistTwistL, p.footL),
      ('R', p.fistR, p.fistPitchR, p.fistYawR, p.fistTwistR, p.footR),
    ]) {
      _limb(
        f,
        'shoulder_$s',
        'elbow_$s',
        'fist_$s',
        bind['fist_$s']! + fist,
        _turn(pitch, yaw, twist),
        (fist.y / 0.9).clamp(0.0, 1.0),
      );
      _limb(
        f,
        'hip_$s',
        'knee_$s',
        'foot_$s',
        bind['foot_$s']! + foot,
        Quaternion.identity(),
        0,
      );
    }
    return f;
  }

  /// Each body joint's turn against its parent in frame [f].
  Map<String, Quaternion> local(ApeFrame f) => {
    for (final j in joints)
      j:
          parent[j] == null
                ? Quaternion.identity()
                : (f.turn[parent[j]]!.conjugated() * f.turn[j]!)
            ..normalize(),
  };
}
