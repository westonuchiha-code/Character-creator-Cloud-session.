// Cloth markers of a realistic character (EXPORTS.md, Cloth markers): how
// well its skirt works in each of its moves, in its .glb as every
// character's are, by the same measure (cloth_markers.dart), on the
// clips and the cloth's keys as the file has them.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';

import '../cloth_markers.dart';
import '../realistic_moves.dart';

/// The file extras (`clothMarkers`) of [body] in the moves [clips], its
/// skirt's keys in each [keys]; nothing without a skirt.
Map<String, Object?> realisticClothMarkers(
  RealisticBody body,
  List<FacetClip> clips,
  List<SkirtClothKeys> keys,
) {
  final skirt = body.skirt;
  if (skirt == null || clips.isEmpty) return const {};
  final rig = realisticRig(body), root = rig.root;
  final nodes = <String, Node>{};
  root.visit(Matrix4.identity(), (n, _) => nodes[n.name] = n);
  // The skirt on its cloth bones, as the file has it.
  final names = skirt.rig.extraNames, rest = skirt.rig.extraBind;
  final at = facetBindJoints(body.spec);
  final bones = <Node>[];
  for (var i = legBends.length; i < names.length; i++) {
    final up = skirt.rig.extraParents[i], k = names.indexOf(up);
    final n = Node(
      name: names[i],
      position: rest[i] - (k < 0 ? at[up]! : rest[k]),
    );
    nodes[up]!.add(n);
    nodes[names[i]] = n;
    bones.add(n);
  }
  final p = skirt.mesh;
  final mesh = Mesh(
    positions: Float32List.fromList(p.pos),
    normals: Float32List.fromList(p.nor),
    uvs: Float32List.fromList(p.uv),
    indices: Uint32List.fromList(p.idx),
  );
  root.add(
    Node(name: 'skin:skirt', mesh: mesh)
      ..skin = Skin(
        joints: [
          for (final j in facetJoints) nodes[j]!,
          for (final b in legBends) nodes[b.name]!,
          ...bones,
        ],
        inverseBind: [
          for (final j in facetJoints) Matrix4.translation(-at[j]!),
          for (final v in rest) Matrix4.translation(-v),
        ],
        jointIndices: Uint16List.fromList(p.joints),
        weights: Float32List.fromList(p.weights),
        mesh: mesh,
      ),
  );
  final size = body.spec.hipsY / FacetCharacter.liftRef;
  // (The lining is painted under the outside in the skirt's picture.)
  final under = LowSkirtBody.outside.height / LowSkirtBody.pictureH;
  final measure = ClothMeasure(
    ClothCheck.on(
      root,
      size: size,
      grids: skirt.rig.grids,
      outside: (m, a, b, c) =>
          [a, b, c].every((v) => m.uvs[v * 2 + 1] < under + 1e-3),
    ),
    stand: at['hips']!.y,
  );
  final found = <String, Object?>{};
  for (final (i, c) in clips.indexed) {
    final (turns, places) = keys[i];
    final m = measure.move(c.duration, (t) {
      // (At the file's own key nearest that moment.)
      var k = 0;
      for (var i = 1; i < c.times.length; i++) {
        if ((c.times[i] - t).abs() < (c.times[k] - t).abs()) k = i;
      }
      Quaternion q(Float32List v) =>
          Quaternion(v[k * 4], v[k * 4 + 1], v[k * 4 + 2], v[k * 4 + 3]);
      Vector3 v3(Float32List v) =>
          Vector3(v[k * 3], v[k * 3 + 1], v[k * 3 + 2]);
      for (final j in facetJoints) {
        nodes[j]!.rotation = q(c.rotations[j]!);
      }
      nodes['hips']!.position = v3(c.hips);
      for (final (i, b) in bones.indexed) {
        b
          ..rotation = q(turns[i])
          ..position = v3(places[i]);
      }
      updateSkins(root);
    });
    if (m != null) found[c.name] = m;
  }
  return clothMarkersBlock(found, [for (final c in clips) c.name], size: size);
}
