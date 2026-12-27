// The bending joints of a realistic body, the same as every character's
// (`legBends`: at the hips, knees, ankles, shoulders and elbows, each
// turned part of the way its limb turns): a bent elbow or shoulder stays
// round, where plain skinning between two joints folds it flat. The legs
// keep plain skinning: on the bends a kneeling knee came to a point along
// the floor, where the plain fold leaves it blunt. The body
// is built on the 17 joints (body_shape.dart, ps2_shape.dart); its skin
// is put onto these as it goes on the stage and into the file.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../body.dart' show facetBindJoints;
import '../cloth.dart' show LegBend, legBendWeights, legBends;
import '../mesh.dart' show facetJoints;
import '../spec.dart';
import 'body_glb.dart' show realisticBind;

/// The legs' joints (thigh, shin and foot, both sides).
const _legs = {11, 12, 13, 14, 15, 16};

/// A skin's [joints] and [weights] (four of each to a point, numbers of
/// the 17 joints) with the points that follow two joints of a limb put
/// onto the bends between them (17 + the bend's place in [legBends]).
({Uint16List joints, Float32List weights}) realisticBentSkin(
  List<int> joints,
  List<double> weights,
) {
  final j = Uint16List.fromList(joints), w = Float32List.fromList(weights);
  for (var i = 0; i < j.length; i += 4) {
    final was = [
      for (var k = i; k < i + 4; k++)
        if (weights[k] > 0) (joints[k], weights[k]),
    ];
    if (was.any((e) => _legs.contains(e.$1))) continue;
    final now = legBendWeights(was);
    if (identical(now, was)) continue;
    for (var k = 0; k < 4; k++) {
      j[i + k] = k < now.length ? now[k].$1 : 0;
      w[i + k] = k < now.length ? now[k].$2 : 0;
    }
  }
  return (joints: j, weights: w);
}

/// Where bend [b] is when the skin of [s]'s body is bound (the arms out
/// in an A): the inverse of its place then.
Matrix4 realisticBendInverse(FacetSpec s, LegBend b) {
  final bind = realisticBind(s);
  final at = bind[facetJoints[b.child]]!, up = bind[facetJoints[b.parent]]!;
  return Matrix4.inverted(
    Matrix4.translation(at.at)
      ..rotateZ(up.turn + (at.turn - up.turn) * b.fraction),
  );
}

/// The turn of a bend [fraction] of the way to its limb's own turn [q].
Quaternion realisticBendTurn(Quaternion q, double fraction) {
  final s = q.w < 0 ? -1.0 : 1.0;
  final v = Vector3(q.x * s, q.y * s, q.z * s);
  final l = v.length;
  if (l < 1e-9) return Quaternion.identity();
  final a = math.atan2(l, q.w * s) * fraction;
  v.scale(math.sin(a) / l);
  return Quaternion(v.x, v.y, v.z, math.cos(a));
}

/// A bend on the stage: always its [fraction] of the turn its limb's
/// joint [follows] has.
class RealisticBendNode extends Node {
  RealisticBendNode(LegBend b, this.follows)
    : fraction = b.fraction,
      super(name: b.name);

  final Node follows;
  final double fraction;

  @override
  Vector3 get position => follows.position;

  @override
  Quaternion get rotation => realisticBendTurn(follows.rotation, fraction);
}

/// The bends of the figure on [joints] (by name), each put under its
/// parent, in [legBends]' order.
List<Node> addRealisticBends(Map<String, Node> joints) => [
  for (final b in legBends)
    joints[facetJoints[b.parent]]!.add(
      RealisticBendNode(b, joints[facetJoints[b.child]]!),
    ),
];

/// Where each bend sits in the skeleton (its limb's joint).
Vector3 realisticBendAt(FacetSpec s, LegBend b) =>
    facetBindJoints(s)[facetJoints[b.child]]!;
