// Where a figure's cloth lies down, how round its legs are (for the
// cloth to stay out of them), and the skin every part of a character is
// drawn with: plain linear skinning on its 17 joints and the extra ones
// cloth.dart solves (the leg bends, a tail's hinge, the cloth bones), the
// same as a game gets from the exported file.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'cloth.dart';
import 'mesh.dart';
import 'spec.dart';

/// How a hanging piece of clothing of [spec] lies on the legs and the
/// floor: from [topY] (the hips, bind pose) down; the legs as round as
/// their rings (trousers and all), [thigh] from hip (0) to knee (1) and
/// [shin] from knee (0) to ankle (1), each (place, round).
class FacetDrape {
  const FacetDrape({
    required this.topY,
    required this.thigh,
    required this.shin,
    this.waist = (0.0, 0.0, 0.0, 0.0),
    List<(double, double)>? thighEased,
    List<(double, double)>? shinEased,
  }) : thighEased = thighEased ?? thigh,
       shinEased = shinEased ?? shin;

  /// [thigh] and [shin] with no step along them ([_eased]).
  final List<(double, double)> thighEased, shinEased;

  factory FacetDrape.of(FacetSpec spec) {
    final thigh = <(double, double)>[], shin = <(double, double)>[];
    for (final r in spec.leg) {
      final out = math.max(r.rx, r.rz) + math.sqrt(r.x * r.x + r.z * r.z);
      if (r.t <= 1.0) thigh.add((r.t.clamp(0.0, 1.0), out));
      if (r.t >= 1.0) shin.add(((r.t - 1).clamp(0.0, 1.0), out));
    }
    thigh.sort((a, b) => a.$1.compareTo(b.$1));
    shin.sort((a, b) => a.$1.compareTo(b.$1));
    // The body round the hips (half its width, front, back, its middle's
    // z): where hanging cloth comes down from.
    TorsoRing? hip;
    for (final r in spec.torso) {
      if (hip == null ||
          (r.y - spec.hipsY).abs() < (hip.y - spec.hipsY).abs()) {
        hip = r;
      }
    }
    return FacetDrape(
      topY: spec.hipsY,
      thigh: thigh,
      shin: shin,
      thighEased: _eased(thigh, spec.hipsY - spec.kneeY),
      shinEased: _eased(shin, spec.kneeY - spec.ankleY),
      waist: hip == null ? (0, 0, 0, 0) : (hip.w, hip.front, hip.back, hip.z),
    );
  }

  /// [profile] along a bone [length] long with no step in it (a trouser's
  /// edge, a flared hem over a boot): past its wide side it narrows no
  /// faster than one to one, never narrower than it is. Over a step, a
  /// hair's move would throw cloth by the step's height.
  static List<(double, double)> _eased(
    List<(double, double)> profile,
    double length,
  ) {
    if (profile.length < 2) return profile;
    // (where two rings lie at one place, the wider)
    double width(double t) {
      var r = round(profile, t);
      for (final (t1, r1) in profile) {
        r = math.max(r, r1 - (t - t1).abs() * length);
      }
      return r;
    }

    final at = <double>{for (final (t, _) in profile) t};
    for (final (t, r) in profile) {
      for (var i = 1; i < profile.length; i++) {
        final (t0, r0) = profile[i - 1];
        final (t1, r1) = profile[i];
        if (t1 - t0 < 1e-9) continue;
        final slope = (r1 - r0) / (t1 - t0);
        // (where narrowing from t meets the line from ring to ring)
        for (final way in [length, -length]) {
          final fall = way + slope;
          if (fall.abs() < 1e-9) continue;
          final x = (r + way * t - r0 + slope * t0) / fall;
          if (x > t0 && x < t1 && (x - t) * way > 0) at.add(x);
        }
      }
    }
    final out = <(double, double)>[];
    for (final t in at.toList()..sort()) {
      if (out.isNotEmpty && t - out.last.$1 < 1e-6) continue;
      out.add((t, width(t)));
    }
    // (none that lies on the line between its neighbours)
    for (var i = out.length - 2; i > 0; i--) {
      final (t0, r0) = out[i - 1];
      final (t1, r1) = out[i + 1];
      final (t, r) = out[i];
      if ((r - (r0 + (r1 - r0) * (t - t0) / (t1 - t0))).abs() < 1e-6) {
        out.removeAt(i);
      }
    }
    return out;
  }

  final double topY;

  /// (half width, front, back, middle z) of the body round the hips.
  final (double, double, double, double) waist;
  final List<(double, double)> thigh, shin;

  /// How round [profile] ([thigh] or [shin]) is at [t] (0 to 1).
  static double round(List<(double, double)> profile, double t) {
    if (profile.isEmpty) return 0;
    if (t <= profile.first.$1) return profile.first.$2;
    for (var i = 1; i < profile.length; i++) {
      final (t1, r1) = profile[i];
      if (t <= t1) {
        final (t0, r0) = profile[i - 1];
        final f = t1 - t0 < 1e-9 ? 1.0 : (t - t0) / (t1 - t0);
        return r0 + (r1 - r0) * f;
      }
    }
    return profile.last.$2;
  }
}

/// Where hanging cloth lies down by default, in the character's own
/// space: the floor under its feet.
const clothFloor = 0.003;

/// Sets where hanging cloth lies down ([FacetSkin.floorY]) on every part
/// under [root] (a character's root): [y] up in its own space. Seated in
/// a car it is the cabin floor, not the road; [clothFloor] puts it back.
void setClothFloor(Node root, double y) {
  final skin = root.skin;
  if (skin is FacetSkin) skin.floorY = y;
  for (final c in root.children) {
    setClothFloor(c, y);
  }
}

/// A character's cloth as it is being drawn: its rig ([ClothRig]), the
/// nodes its extra joints are (not in the scene: the skins put their
/// places in each frame), and the floor its cloth lies on. One per
/// character, shared by every part's [FacetSkin]: the cloth is solved
/// once a frame.
class ClothState {
  ClothState(this.rig, this.joints)
    : extras = [for (final n in rig.extraNames) Node(name: n)];
  final ClothRig rig;

  /// The 17 joints, in [facetJoints] order.
  final List<Node> joints;
  final List<Node> extras;

  /// Where hanging cloth lies down, up in the character's own space
  /// ([setClothFloor]).
  double floorY = clothFloor;

  Map<Node, Matrix4>? _last;

  /// Every extra joint's place (character space) from the last solve,
  /// and the 17 joints it was solved for (character space).
  List<Matrix4> placed = const [], lastJoints = const [];

  /// The pose [j] as an exported clip keys it: each joint's own turn and
  /// the hips' place in single precision, put together as the export
  /// does ([facetJointWorlds]). The stage and the file then solve the
  /// cloth from the very same numbers at a key and place it the same,
  /// even where it could go either side of a leg. A figure not built the
  /// usual way (its joints not where their turns put them) keeps [j].
  List<Matrix4> _asKeyed(List<Matrix4> j) {
    final f = Float32List(4);
    final turns = <String, Quaternion>{};
    for (var i = 0; i < joints.length; i++) {
      final q = Quaternion.copy(joints[i].rotation)..normalize();
      f
        ..[0] = q.x
        ..[1] = q.y
        ..[2] = q.z
        ..[3] = q.w;
      turns[facetJoints[i]] = Quaternion(f[0], f[1], f[2], f[3]);
    }
    final h = joints[FJ.hips].position;
    f
      ..[0] = h.x
      ..[1] = h.y
      ..[2] = h.z;
    final keyed = facetJointWorlds(
      rig.bindJoints,
      turns,
      Vector3(f[0], f[1], f[2]),
    );
    for (var i = 0; i < j.length; i++) {
      for (var e = 0; e < 16; e++) {
        if ((keyed[i].storage[e] - j[i].storage[e]).abs() > 1e-3) return j;
      }
    }
    return keyed;
  }

  /// Solves the cloth for the pose in [worlds] (once per [worlds]) and
  /// puts the extra joints' places in it.
  void pose(Matrix4 meshWorld, Map<Node, Matrix4> worlds) {
    if (identical(worlds, _last)) return;
    _last = worlds;
    final inv = Matrix4.inverted(meshWorld);
    final j = [
      for (final n in joints)
        inv * (worlds[n] ?? Matrix4.identity()) as Matrix4,
    ];
    placed = rig.solve(lastJoints = _asKeyed(j), floorY: floorY);
    for (var i = 0; i < extras.length; i++) {
      worlds[extras[i]] = meshWorld * placed[i] as Matrix4;
    }
  }
}

/// A part of a character skinned on its 17 joints and its extra ones
/// (the leg bends, a tail's hinge, the cloth bones: cloth.dart), placed
/// by [cloth] each frame: plain linear skinning, exactly as a game skins
/// the exported file.
class FacetSkin extends Skin {
  FacetSkin({
    required this.cloth,
    required super.jointIndices,
    required super.weights,
    required super.mesh,
    this.part = '',
  }) : super(
         joints: [...cloth.joints, ...cloth.extras],
         inverseBind: [
           for (final n in facetJoints)
             Matrix4.translation(-cloth.rig.bindJoints[n]!),
           for (final p in cloth.rig.extraBind) Matrix4.translation(-p),
         ],
       );

  final ClothState cloth;

  /// The model's part it skins ('body', 'skirt' ...).
  final String part;

  /// Where hanging cloth lies down ([ClothState.floorY]).
  double get floorY => cloth.floorY;
  set floorY(double y) => cloth.floorY = y;

  /// Whether vertex [i] follows a cloth bone.
  bool onCloth(int i) {
    final first =
        facetJoints.length +
        cloth.rig.extraCount -
        cloth.rig.grids.fold(0, (n, g) => n + g.chains * g.rows);
    for (var k = 0; k < 4; k++) {
      if (weights[i * 4 + k] > 0 && jointIndices[i * 4 + k] >= first) {
        return true;
      }
    }
    return false;
  }

  @override
  void update(Mesh mesh, Matrix4 meshWorld, Map<Node, Matrix4> worlds) {
    cloth.pose(meshWorld, worlds);
    super.update(mesh, meshWorld, worlds);
  }
}
