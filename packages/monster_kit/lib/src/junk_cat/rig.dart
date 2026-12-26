/// The junkyard cat's skeleton: hips and chest hinged at the waist, a
/// neck, a head with a jaw, a tail of seven links, and four legs that
/// stand on their toes (a shoulder that slides up and down on its blade,
/// elbow, wrist, paw; hip, knee, hock, paw). A pose says where each paw
/// is and the leg follows, so a paw on the ground stays where it is while
/// the body moves over it. Metres, +Y up, facing +Z, its left +X.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../junk_ape/rig.dart' show quatFromAxes, quatTurn;

/// How many links its tail has, and how long each is.
const junkCatTailLinks = 7, junkCatTailLink = 0.6;

/// The joints that carry its body (every part has a joint of its own
/// under one of these, so it can fall off).
final junkCatJoints = <(String, String?, (double, double, double))>[
  ('root', null, (0, 0, 0)),
  ('body', 'root', (0, 2.75, -1.6)),
  ('chest', 'body', (0, 2.85, -0.1)),
  ('neck', 'chest', (0, 3.0, 1.6)),
  ('head', 'neck', (0, 3.2, 2.4)),
  ('jaw', 'head', (0, 3.02, 2.75)),
  for (var i = 0; i < junkCatTailLinks; i++)
    (
      'tail_${i + 1}',
      i == 0 ? 'body' : 'tail_$i',
      (0, 2.85, -2.45 - junkCatTailLink * i),
    ),
  for (final (s, x) in [('L', 1.0), ('R', -1.0)]) ...[
    ('blade_$s', 'chest', (x * 1.05, 2.65, 1.3)),
    ('shoulder_$s', 'blade_$s', (x * 1.05, 2.65, 1.3)),
    ('elbow_$s', 'shoulder_$s', (x * 1.05, 1.6, 0.7)),
    ('wrist_$s', 'elbow_$s', (x * 1.0, 0.55, 1.3)),
    ('pawF_$s', 'wrist_$s', (x * 1.0, 0, 1.5)),
    ('hip_$s', 'body', (x * 1.05, 2.6, -1.6)),
    ('knee_$s', 'hip_$s', (x * 1.09, 1.72, -0.95)),
    ('hock_$s', 'knee_$s', (x * 1.0, 0.95, -2.1)),
    ('pawH_$s', 'hock_$s', (x * 1.0, 0, -1.75)),
  ],
];

/// One leg in a pose.
class CatLeg {
  /// The paw moved from where it rests on the ground (in the monster's
  /// own space).
  final at = Vector3.zero();

  /// The wrist or hock tipped forward over the paw.
  double heel = 0;

  /// The paw's own turn: its toes down, and turned to its left.
  double toes = 0, yaw = 0;
}

/// A pose. Angles in radians: a pitch tips the nose down (and the tail
/// up), a yaw turns to its left, a roll leans to its right.
class CatPose {
  /// The whole monster's place (a pounce carries it).
  final root = Vector3.zero();

  /// The hips, moved from where they rest.
  final body = Vector3.zero();
  double bodyPitch = 0, bodyYaw = 0, bodyRoll = 0;
  double chestPitch = 0, chestYaw = 0, chestRoll = 0;
  double neckPitch = 0, neckYaw = 0;
  double headPitch = 0, headYaw = 0, headRoll = 0;

  /// The jaw dropped open.
  double jaw = 0;

  /// The shoulder blades pushed up past the back (metres).
  double bladeL = 0, bladeR = 0;
  final frontL = CatLeg(), frontR = CatLeg();
  final hindL = CatLeg(), hindR = CatLeg();

  /// The tail: how it leaves the body, how much each link bends up from
  /// the last, how much each bends to its left, and a wave down it.
  double tailLift = -0.35, tailCurl = 0.16, tailSway = 0;
  double tailWave = 0, tailPhase = 0;
}

Quaternion catTurn(double pitch, double yaw, double roll) =>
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

/// Where every body joint is in a pose (the monster's own space, before
/// [CatPose.root]): its place and its turn from rest.
class CatFrame {
  final at = <String, Vector3>{};
  final turn = <String, Quaternion>{};

  /// How far short of its place the worst paw on the ground falls
  /// (metres; 0: every one reaches).
  double short = 0;
}

/// The junkyard cat's skeleton.
class JunkCatRig {
  JunkCatRig() {
    for (final (n, p, (x, y, z)) in junkCatJoints) {
      bind[n] = Vector3(x, y, z);
      parent[n] = p;
    }
  }
  final bind = <String, Vector3>{};
  final parent = <String, String?>{};

  /// Its body joints, parents first.
  late final joints = [for (final (n, _, _) in junkCatJoints) n];

  void _child(CatFrame f, String joint, Quaternion local, [Vector3? by]) {
    final up = parent[joint]!;
    f.at[joint] =
        f.at[up]! +
        quatTurn(
          f.turn[up]!,
          bind[joint]! - bind[up]! + (by ?? Vector3.zero()),
        );
    f.turn[joint] = (f.turn[up]! * local)..normalize();
  }

  /// A leg: two bones from [a] through [b] to [c], then the foot bone to
  /// the paw [d], which stands where [leg] says.
  void _leg(CatFrame f, String a, String b, String c, String d, CatLeg leg) {
    final up = parent[a]!;
    final root = f.at[up]! + quatTurn(f.turn[up]!, bind[a]! - bind[up]!);
    final paw = catTurn(leg.toes, leg.yaw, 0);
    // (A tipped paw is held up until none of it is under the ground.)
    var under = 0.0;
    for (final z in [-0.32, 0.74]) {
      under = math.min(under, quatTurn(paw, Vector3(0, 0, z)).y);
    }
    final place = bind[d]! + leg.at;
    place.y = math.max(place.y, -under);
    final foot = catTurn(leg.heel, leg.yaw, 0);
    final target = place - quatTurn(foot, bind[d]! - bind[c]!);
    final u = bind[b]! - bind[a]!, l = bind[c]! - bind[b]!;
    final la = u.length, lb = l.length;
    final n1 = u.cross(l)..normalize();
    final to = target - root;
    final most = la + lb - 0.02;
    if (leg.at.y < 0.02) f.short = math.max(f.short, to.length - most);
    final reach = to.length.clamp((la - lb).abs() + 0.02, most);
    final dh = to.normalized();
    final x = (la * la - lb * lb + reach * reach) / (2 * reach);
    final h = math.sqrt(math.max(0, la * la - x * x));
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
    f.turn[c] = foot;
    f.at[d] = tip + quatTurn(foot, bind[d]! - bind[c]!);
    f.turn[d] = paw;
  }

  /// Where every body joint is in pose [p].
  CatFrame frame(CatPose p) {
    final f = CatFrame();
    f.at['root'] = Vector3.zero();
    f.turn['root'] = Quaternion.identity();
    f.at['body'] = bind['body']! + p.body;
    f.turn['body'] = catTurn(p.bodyPitch, p.bodyYaw, p.bodyRoll);
    _child(f, 'chest', catTurn(p.chestPitch, p.chestYaw, p.chestRoll));
    _child(f, 'neck', catTurn(p.neckPitch, p.neckYaw, 0));
    _child(f, 'head', catTurn(p.headPitch, p.headYaw, p.headRoll));
    _child(f, 'jaw', catTurn(p.jaw, 0, 0));
    for (var i = 1; i <= junkCatTailLinks; i++) {
      _child(
        f,
        'tail_$i',
        catTurn(
          i == 1 ? p.tailLift : p.tailCurl,
          p.tailSway + p.tailWave * math.sin(p.tailPhase - i * 0.8),
          0,
        ),
      );
    }
    for (final (s, blade, front, hind) in [
      ('L', p.bladeL, p.frontL, p.hindL),
      ('R', p.bladeR, p.frontR, p.hindR),
    ]) {
      _child(f, 'blade_$s', Quaternion.identity(), Vector3(0, blade, 0));
      _leg(f, 'shoulder_$s', 'elbow_$s', 'wrist_$s', 'pawF_$s', front);
      _leg(f, 'hip_$s', 'knee_$s', 'hock_$s', 'pawH_$s', hind);
    }
    return f;
  }

  /// Each body joint's turn against its parent in frame [f].
  Map<String, Quaternion> local(CatFrame f) => {
    for (final j in joints)
      j:
          parent[j] == null
                ? Quaternion.identity()
                : (f.turn[parent[j]]!.conjugated() * f.turn[j]!)
            ..normalize(),
  };
}
