// The moves on a realistic body (character_kit's realistic style): its
// skeleton is every character's (the same 17 joints), so every move is
// baked for it exactly as for the base set's characters (glb_moves.dart:
// the move files are only read), on its own skinned shape, so the moves
// that give the arms room from the body and place the hands measure this
// body and not a cartoon's.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';

import 'glb_moves.dart';
import 'moves/moves_remix.dart' show rigSpecs;
import 'moves/rig.dart';

/// A skeleton of [body]'s joints with its skin on it (one mesh,
/// `skin:body`, as the base set's rigs have theirs), for the moves to be
/// played on.
Character realisticRig(RealisticBody body) {
  final at = facetBindJoints(body.spec);
  final root = Node(name: 'actor');
  final joints = <String, Node>{};
  for (final name in facetJoints) {
    final up = realisticJointParents[name];
    final n = Node(
      name: name,
      position: up == null ? at[name]! : at[name]! - at[up]!,
    );
    (up == null ? root : joints[up]!).add(n);
    joints[name] = n;
  }
  // The skin as one mesh. It is made with the arms out in an A (its
  // shoulders and hips are shaped so); the joints here stand as every
  // character's do, arms straight down, so a move's turns mean on it
  // what they mean on any other. The moves measure the body as it is
  // bound (how long a hand is, where its palm lies, how thick an arm):
  // so it is bound here as the joints stand, not in the A.
  final skin = body.skin;
  final bind = realisticBind(body.spec);
  final down = [
    for (final j in facetJoints)
      Matrix4.translation(at[j]!)..multiply(Matrix4.fromList(bind[j]!.inverse)),
  ];
  final pos = Float32List(skin.pos.length);
  final nor = Float32List(skin.nor.length);
  for (var v = 0; v < pos.length ~/ 3; v++) {
    final p = Vector3(
      skin.pos[v * 3],
      skin.pos[v * 3 + 1],
      skin.pos[v * 3 + 2],
    );
    final n = Vector3(
      skin.nor[v * 3],
      skin.nor[v * 3 + 1],
      skin.nor[v * 3 + 2],
    );
    final q = Vector3.zero(), m = Vector3.zero();
    for (var k = v * 4; k < v * 4 + 4; k++) {
      final w = skin.weights[k];
      if (w == 0) continue;
      final turn = down[skin.joints[k]];
      q.add(turn.transformed3(p.clone()) * w);
      m.add(turn.rotated3(n.clone()) * w);
    }
    m.normalize();
    pos.setAll(v * 3, [q.x, q.y, q.z]);
    nor.setAll(v * 3, [m.x, m.y, m.z]);
  }
  final mesh = Mesh(
    positions: pos,
    normals: nor,
    uvs: skin.uv,
    indices: skin.idx,
  );
  root.add(
    Node(name: 'skin:body', mesh: mesh)
      ..skin = Skin(
        joints: [for (final j in facetJoints) joints[j]!],
        inverseBind: [
          for (final j in facetJoints) Matrix4.translation(-at[j]!),
        ],
        jointIndices: skin.joints,
        weights: skin.weights,
        mesh: mesh,
      ),
  );
  final rig = Character(
    'human',
    root,
    joints,
    const {},
    body.spec.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  rigSpecs[rig] = body.spec;
  return rig;
}

/// Move [id] baked for [rig] (a [realisticRig]) as a named animation, as
/// every character's are (`bakeGlbClip`).
FacetClip bakeRealisticClip(String id, Character rig) => bakeGlbClip(id, rig);
