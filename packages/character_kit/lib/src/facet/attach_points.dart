// Attach points: where a game hangs things on a character. Each is an
// empty node in the character's .glb, a child of a joint, so it follows
// every move (apps/character_creator/EXPORTS.md, "Attach points").
//
// grip_R carries a weapon .glb's `grip` node and shield_L a shield's
// `strap` node exactly where the Creator draws them (attachWeapon uses
// the same offsets): a game parents the gear's root to the attach node
// and scales it by the node's `gearScale`.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'body.dart' show cupHandSkin, facetBindJoints, headOutline;
import 'spec.dart';
import 'wardrobe/earrings.dart' show earLobe;
import 'weapons.dart';

/// One attach point: an empty node [name] on joint [joint], at [offset]
/// from it (bind pose, metres), turned by [rotation]. [gearScale]: how
/// much to scale gear put on it (a weapon by the hand, a shield by the
/// fore arm); null where nothing is sized to the character.
class AttachPoint {
  const AttachPoint(
    this.name,
    this.joint,
    this.offset,
    this.rotation, {
    this.gearScale,
    this.mouthBelow,
    this.browAbove,
  });
  final String name, joint;
  final Vector3 offset;
  final Quaternion rotation;
  final double? gearScale;

  /// The face's: how far straight under it the mouth is, and over it the
  /// brows, metres.
  final double? mouthBelow, browAbove;
}

/// The front of [s]'s face between its eyes.
Vector3 facetFacePoint(FacetSpec s) => Vector3(
  0,
  s.chinY + s.head.eyeY * s.head.height,
  headOutline(s, s.head.eyeY).$2,
);

/// How far under [facetFacePoint] the mouth is, metres.
double facetMouthBelow(FacetSpec s) =>
    (s.head.eyeY - s.head.mouthY) * s.head.height;

/// How far over [facetFacePoint] the brows are, metres.
double facetBrowAbove(FacetSpec s) =>
    (s.head.eyeH * 0.78 + s.head.browY) * s.head.height;

/// The face picture that holds something in the mouth: the teeth of the
/// top row over it, the lips drawn back (every face style, and in every
/// mood as `mood_<name>_mouthE`). On the `mouth` node as `extras.face`.
const mouthHoldFace = 'face_mouthE';

/// The attach point names, in the order they are written.
const facetAttachNames = [
  'grip_R',
  'grip_L',
  'back',
  'hip_R',
  'hip_L',
  'head_top',
  'shield_L',
  // Equipment (EXPORTS.md, Equipment): what is worn comes off and goes
  // back on these; armour pieces go on them too.
  'face',
  'ear_L',
  'ear_R',
  'shoulder_L',
  'shoulder_R',
  'forearm_L',
  'forearm_R',
  'hand_L',
  'hand_R',
  'waist',
  // What is held in the mouth (a slice of toast, a flower stem, a letter).
  'mouth',
];

/// The joint (a [facetJoints] name) each attach point is on.
const facetAttachJoint = {
  'grip_R': 'handR',
  'grip_L': 'handL',
  'back': 'chest',
  'hip_R': 'hips',
  'hip_L': 'hips',
  'head_top': 'head',
  'shield_L': 'lowerArmL',
  'face': 'head',
  'ear_L': 'head',
  'ear_R': 'head',
  'shoulder_L': 'upperArmL',
  'shoulder_R': 'upperArmR',
  'forearm_L': 'lowerArmL',
  'forearm_R': 'lowerArmR',
  'hand_L': 'handL',
  'hand_R': 'handR',
  'waist': 'hips',
  'mouth': 'head',
};

/// [s]'s attach points, in [facetAttachNames] order.
List<AttachPoint> facetAttachPoints(FacetSpec s) {
  final at = facetBindJoints(s);
  // A held grip leans swordSeat in the fist (as the Creator holds one):
  // +Z along the grip, the way a held blade points; +Y up the fore arm.
  final seat = Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat);
  final none = Quaternion.identity();
  final k = weaponScale(s);

  // Between the shoulder blades: on the back of the chest, a little below
  // the shoulders.
  final backY = s.chestY + (s.shoulderY - s.chestY) * 0.4;
  final chestRing = _ringNear(s, backY);
  final back = Vector3(0, backY, chestRing.z - chestRing.back);
  // On the sides of the hips, at the hip joint's height.
  final hipRing = _ringNear(s, s.hipsY);
  Vector3 hip(double side) => Vector3(side * hipRing.w, s.hipsY, hipRing.z);
  final face = facetFacePoint(s);

  return [
    AttachPoint('grip_R', 'handR', swordGripOffset(s), seat, gearScale: k),
    AttachPoint(
      'grip_L',
      'handL',
      swordGripOffset(s, left: true),
      seat,
      gearScale: k,
    ),
    AttachPoint('back', 'chest', back - at['chest']!, none),
    AttachPoint('hip_R', 'hips', hip(-1) - at['hips']!, none),
    AttachPoint('hip_L', 'hips', hip(1) - at['hips']!, none),
    AttachPoint(
      'head_top',
      'head',
      Vector3(0, s.height, s.headZ) - at['head']!,
      none,
    ),
    AttachPoint(
      'shield_L',
      'lowerArmL',
      shieldStrapOffset(s),
      none,
      gearScale: shieldScale(s),
    ),
    // The bridge of the nose, on the face at the eyes' height: glasses
    // and masks.
    AttachPoint(
      'face',
      'head',
      face - at['head']!,
      none,
      mouthBelow: facetMouthBelow(s),
      browAbove: facetBrowAbove(s),
    ),
    AttachPoint('ear_L', 'head', earLobe(s, 1) - at['head']!, none),
    AttachPoint('ear_R', 'head', earLobe(s, -1) - at['head']!, none),
    // On top of the shoulder joint: shoulder pads.
    for (final (side, j) in [('L', 'upperArmL'), ('R', 'upperArmR')])
      AttachPoint('shoulder_$side', j, Vector3(0, s.arm.first.rx, 0), none),
    // Half way down the fore arm, on its axis: bracelets, gauntlets.
    for (final (side, j, h) in [
      ('L', 'lowerArmL', 'handL'),
      ('R', 'lowerArmR', 'handR'),
    ])
      AttachPoint('forearm_$side', j, (at[h]! - at[j]!) * 0.5, none),
    // The wrist joint itself: rings, gloves.
    AttachPoint('hand_L', 'handL', Vector3.zero(), none),
    AttachPoint('hand_R', 'handR', Vector3.zero(), none),
    // The front of the hips, in the middle: a bum bag, a buckle.
    AttachPoint(
      'waist',
      'hips',
      Vector3(0, s.hipsY, hipRing.z + hipRing.front) - at['hips']!,
      none,
    ),
    // The lips, on the face's own surface: what is held in the mouth. Sized
    // as in the hand, so a thing stays the same on its way there.
    AttachPoint(
      'mouth',
      'head',
      Vector3(
            0,
            s.chinY + s.head.mouthY * s.head.height,
            headOutline(s, s.head.mouthY).$2,
          ) -
          at['head']!,
      none,
      gearScale: k,
    ),
  ];
}

/// The torso ring nearest height [y] (the widest of those as near: a hem
/// has two at one height).
TorsoRing _ringNear(FacetSpec s, double y) {
  var best = s.torso.first;
  var d = double.infinity;
  for (final r in s.torso) {
    final e = (r.y - y).abs();
    if (e < d - 1e-6 || ((e - d).abs() <= 1e-6 && r.w > best.w)) {
      best = r;
      d = math.min(d, e);
    }
  }
  return best;
}

/// The attach points of a figure built to be posed, by its root node: what
/// a move needs to know of where its hands hold and its ears are.
final attachPointsOf = Expando<List<AttachPoint>>('attach points');

/// The cup hand ([HandShape.cup]) of such a figure, by its root node: the
/// points of its skin on side `L` or `R`, from the hand's joint (bind
/// pose).
final cupHandOf = Expando<List<Vector3> Function(String side)>('cup hand');

/// Notes both for the figure of [s] under [root].
void noteFigure(Node root, FacetSpec s) {
  attachPointsOf[root] = facetAttachPoints(s);
  cupHandOf[root] = (side) => cupHandSkin(s, side == 'L' ? 1 : -1);
}
