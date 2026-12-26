/// The junkyard dog's skeleton: hips and chest with a narrow waist
/// between, a neck, a head with a jaw and two ears, a tail in three, and
/// four legs of four joints (a hind leg bends forward at the knee and
/// back at the hock, as a dog's does). Its paws are placed (a pose says
/// where each one is) and the legs follow, so they stay on the ground
/// while the body moves over them. Metres, +Y up, facing +Z, its left
/// +X.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../junk_ape/rig.dart' show ApeFrame, quatFromAxes, quatTurn;

/// The joints that carry its body (every part of it is on a joint of its
/// own under one of these, so all of it can fall off).
const junkDogJoints = <(String, String?, (double, double, double))>[
  ('root', null, (0, 0, 0)),
  ('body', 'root', (0, 0.82, -0.42)),
  ('chest', 'body', (0, 0.84, 0)),
  ('neck', 'chest', (0, 0.92, 0.4)),
  ('head', 'neck', (0, 1.2, 0.62)),
  ('jaw', 'head', (0, 1.13, 0.68)),
  ('ear_L', 'head', (0.09, 1.33, 0.62)),
  ('ear_R', 'head', (-0.09, 1.33, 0.62)),
  ('tail_1', 'body', (0, 0.94, -0.64)),
  ('tail_2', 'tail_1', (0, 1.03, -0.83)),
  ('tail_3', 'tail_2', (0, 1.2, -0.95)),
  ('shoulder_L', 'chest', (0.25, 0.8, 0.34)),
  ('elbow_L', 'shoulder_L', (0.255, 0.54, 0.17)),
  ('wrist_L', 'elbow_L', (0.255, 0.21, 0.27)),
  ('paw_front_L', 'wrist_L', (0.255, 0.06, 0.31)),
  ('shoulder_R', 'chest', (-0.25, 0.8, 0.34)),
  ('elbow_R', 'shoulder_R', (-0.255, 0.54, 0.17)),
  ('wrist_R', 'elbow_R', (-0.255, 0.21, 0.27)),
  ('paw_front_R', 'wrist_R', (-0.255, 0.06, 0.31)),
  ('hip_L', 'body', (0.2, 0.78, -0.45)),
  ('knee_L', 'hip_L', (0.236, 0.52, -0.27)),
  ('hock_L', 'knee_L', (0.236, 0.3, -0.64)),
  ('paw_back_L', 'hock_L', (0.236, 0.06, -0.55)),
  ('hip_R', 'body', (-0.2, 0.78, -0.45)),
  ('knee_R', 'hip_R', (-0.236, 0.52, -0.27)),
  ('hock_R', 'knee_R', (-0.236, 0.3, -0.64)),
  ('paw_back_R', 'hock_R', (-0.236, 0.06, -0.55)),
];

/// One paw in a pose: moved from where it rests on the ground (in the
/// dog's own space), and tipped toes down by [pitch].
class DogPaw {
  final at = Vector3.zero();
  double pitch = 0;

  void set(double x, double y, double z, [double tip = 0]) {
    at.setValues(x, y, z);
    pitch = tip;
  }
}

/// A pose. Angles in radians: a pitch tips the nose down, a yaw turns to
/// its left, a roll leans to its right. [body] moves the hips from where
/// they rest.
class DogPose {
  /// The whole dog's place (a leap or a knock back moves it).
  final root = Vector3.zero();
  final body = Vector3.zero();
  double bodyPitch = 0, bodyYaw = 0, bodyRoll = 0;
  double chestPitch = 0, chestYaw = 0, chestRoll = 0;
  double neckPitch = 0, neckYaw = 0;
  double headPitch = 0, headYaw = 0, headRoll = 0;

  /// The jaw dropped open.
  double jaw = 0;

  /// The ears laid back (1: flat).
  double ears = 0;

  /// The tail raised (radians, down when less than 0), and swung to its
  /// left.
  double tailUp = 0, tailWag = 0;
  final frontL = DogPaw(), frontR = DogPaw();
  final backL = DogPaw(), backR = DogPaw();

  List<DogPaw> get paws => [frontL, frontR, backL, backR];
}

/// Pose [a] to pose [b] by [k] (0 to 1).
DogPose mixDogPose(DogPose a, DogPose b, double k) {
  double m(double x, double y) => x + (y - x) * k;
  final out = DogPose()
    ..bodyPitch = m(a.bodyPitch, b.bodyPitch)
    ..bodyYaw = m(a.bodyYaw, b.bodyYaw)
    ..bodyRoll = m(a.bodyRoll, b.bodyRoll)
    ..chestPitch = m(a.chestPitch, b.chestPitch)
    ..chestYaw = m(a.chestYaw, b.chestYaw)
    ..chestRoll = m(a.chestRoll, b.chestRoll)
    ..neckPitch = m(a.neckPitch, b.neckPitch)
    ..neckYaw = m(a.neckYaw, b.neckYaw)
    ..headPitch = m(a.headPitch, b.headPitch)
    ..headYaw = m(a.headYaw, b.headYaw)
    ..headRoll = m(a.headRoll, b.headRoll)
    ..jaw = m(a.jaw, b.jaw)
    ..ears = m(a.ears, b.ears)
    ..tailUp = m(a.tailUp, b.tailUp)
    ..tailWag = m(a.tailWag, b.tailWag);
  out.root.setFrom(a.root + (b.root - a.root) * k);
  out.body.setFrom(a.body + (b.body - a.body) * k);
  final pa = a.paws, pb = b.paws, po = out.paws;
  for (var i = 0; i < 4; i++) {
    po[i].at.setFrom(pa[i].at + (pb[i].at - pa[i].at) * k);
    po[i].pitch = m(pa[i].pitch, pb[i].pitch);
  }
  return out;
}

Quaternion _turn(double pitch, double yaw, double roll) =>
    Quaternion.axisAngle(Vector3(0, 1, 0), yaw) *
    Quaternion.axisAngle(Vector3(1, 0, 0), pitch) *
    Quaternion.axisAngle(Vector3(0, 0, 1), roll);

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

/// The junkyard dog's skeleton.
class JunkDogRig {
  JunkDogRig() {
    for (final (n, p, (x, y, z)) in junkDogJoints) {
      bind[n] = Vector3(x, y, z);
      parent[n] = p;
    }
  }
  final bind = <String, Vector3>{};
  final parent = <String, String?>{};

  /// Its body joints, parents first.
  List<String> get joints => [for (final (n, _, _) in junkDogJoints) n];

  void _child(ApeFrame f, String joint, Quaternion local) {
    final up = parent[joint]!;
    f.at[joint] = f.at[up]! + quatTurn(f.turn[up]!, bind[joint]! - bind[up]!);
    f.turn[joint] = f.turn[up]! * local;
  }

  /// A leg: [a] (on a joint already placed), [b], [c] and the paw [d],
  /// brought to where [paw] puts it.
  void _leg(ApeFrame f, String a, String b, String c, String d, DogPaw paw) {
    final up = parent[a]!;
    final root = f.at[up]! + quatTurn(f.turn[up]!, bind[a]! - bind[up]!);
    final tip = _turn(paw.pitch, 0, 0);
    final pastern = quatTurn(tip, bind[c]! - bind[d]!);
    final target = bind[d]! + paw.at + pastern;
    final u = bind[b]! - bind[a]!, l = bind[c]! - bind[b]!;
    final la = u.length, lb = l.length;
    final n1 = u.cross(l)..normalize();
    final to = target - root;
    final reach = to.length.clamp((la - lb).abs() + 0.01, la + lb - 0.004);
    final dh = to.normalized();
    final x = (la * la - lb * lb + reach * reach) / (2 * reach);
    final h = math.sqrt(math.max(0, la * la - x * x));
    // (It keeps bending the way it does at rest, carried round with what
    // it hangs from.)
    final hint = quatTurn(f.turn[up]!, n1);
    var n2 = hint - dh * hint.dot(dh);
    if (n2.length < 1e-4) n2 = n1 - dh * n1.dot(dh);
    n2.normalize();
    final mid = root + dh * x + dh.cross(n2) * h;
    final end = root + dh * reach;
    f.at[a] = root;
    f.turn[a] = _pairTurn(u.normalized(), n1, (mid - root).normalized(), n2);
    f.at[b] = mid;
    f.turn[b] = _pairTurn(l.normalized(), n1, (end - mid).normalized(), n2);
    f.at[c] = end;
    f.turn[c] = tip;
    f.at[d] = end - pastern;
    f.turn[d] = tip;
  }

  /// Where every body joint is in pose [p] (before [DogPose.root]).
  ApeFrame frame(DogPose p) {
    final f = ApeFrame();
    f.at['root'] = Vector3.zero();
    f.turn['root'] = Quaternion.identity();
    f.at['body'] = bind['body']! + p.body;
    f.turn['body'] = _turn(p.bodyPitch, p.bodyYaw, p.bodyRoll);
    _child(f, 'chest', _turn(p.chestPitch, p.chestYaw, p.chestRoll));
    _child(f, 'neck', _turn(p.neckPitch, p.neckYaw, 0));
    _child(f, 'head', _turn(p.headPitch, p.headYaw, p.headRoll));
    _child(f, 'jaw', _turn(p.jaw, 0, 0));
    _child(f, 'ear_L', _turn(-0.9 * p.ears, 0, -0.25 * p.ears));
    _child(f, 'ear_R', _turn(-0.9 * p.ears, 0, 0.25 * p.ears));
    for (final (i, k) in [0.6, 0.45, 0.45].indexed) {
      _child(f, 'tail_${i + 1}', _turn(p.tailUp * k, p.tailWag * k, 0));
    }
    for (final (s, front, back) in [
      ('L', p.frontL, p.backL),
      ('R', p.frontR, p.backR),
    ]) {
      _leg(f, 'shoulder_$s', 'elbow_$s', 'wrist_$s', 'paw_front_$s', front);
      _leg(f, 'hip_$s', 'knee_$s', 'hock_$s', 'paw_back_$s', back);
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
