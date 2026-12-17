// What the poke-through check (test/equip_fit_test.dart) and its sheet
// (tool/equip_fit_sheet_test.dart) share: the bases, the poses, the
// garments, and a base's rig with them skinned on it.
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart' show facetRig;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart' show Character;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

/// Every body at small, its own and big size, and one with every slider
/// at either end.
final equipBases = <(String, CharacterDesign)>[
  for (final (body, name) in const [
    ('slim', 'Small frame'),
    ('lean', 'Large frame'),
    ('kid', 'Mini frame'),
  ])
    for (final (size, p) in const [
      ('small', Proportions(height: 0.88, build: 0.88)),
      ('', Proportions()),
      ('big', Proportions(height: 1.1, build: 1.15)),
    ])
      (
        size.isEmpty ? name : '$name, $size',
        facetBaseDesigns
            .firstWhere((d) => d.body == body)
            .copyWith(proportions: p),
      ),
  (
    'Extreme sliders, tall',
    keiDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.max,
        head: Proportions.min,
        legs: Proportions.max,
        shoulders: Proportions.max,
        build: Proportions.min,
      ),
      tweaks: const BodyTweaks(
        torsoWidth: 1,
        torsoLength: 1,
        hips: -1,
        armWidth: -1,
        armLength: 1,
        hands: 1,
        legWidth: -1,
        feet: 1,
        neckLength: 1,
        neckWidth: -1,
      ),
    ),
  ),
  (
    'Extreme sliders, short',
    boDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.min,
        head: Proportions.max,
        legs: Proportions.min,
        shoulders: Proportions.min,
        build: Proportions.max,
      ),
      tweaks: const BodyTweaks(
        torsoWidth: -1,
        torsoLength: -1,
        hips: 1,
        armWidth: 1,
        armLength: -1,
        hands: -1,
        legWidth: 1,
        feet: -1,
        neckLength: -1,
        neckWidth: 1,
      ),
    ),
  ),
];

/// The game's moves the check poses each body in, and how far through
/// each (0..1): walking, running, fighting, magic, being hit, going
/// down, winning.
const equipPoses = <(String?, double)>[
  (null, 0),
  ('walk', 0.25),
  ('walk', 0.75),
  ('run', 0.3),
  ('attack', 0.5),
  ('swordCut', 0.5),
  ('kick', 0.5),
  ('castMagic', 0.6),
  ('guard', 0.5),
  ('hitHeavy', 0.4),
  ('victory', 0.6),
  ('ko', 0.95),
];

/// A piece to check: its name, layer, the zones it hides, its skinned
/// mesh, and the piece.
typedef FitPiece = (String, int, List<String>, FacetMesh, EquipPiece);

/// The garments checked on [d]: every top, every jacket open and zipped,
/// every bottom, every pair of socks of its own.
List<FitPiece> fitGarments(CharacterDesign d) {
  final out = <FitPiece>[];
  void add(String name, EquipPiece? p) {
    if (p != null) out.add((name, p.layer, p.hides, p.mesh, p));
  }

  for (final top in FacetParts.fitting(PartSlot.top, d.body)) {
    add('top ${top.id}', equipPiece(d.copyWith(top: top.id), pieceTop));
    if ((top as TopPart).isOuter && !top.isClear) {
      for (final open in [true, false]) {
        add(
          'jacket ${top.id}${open ? ' (open)' : ''}',
          equipPiece(d.copyWith(outer: top.id, outerOpen: open), pieceOuter),
        );
      }
    }
  }
  for (final b in FacetParts.fitting(PartSlot.bottom, d.body)) {
    add('bottoms ${b.id}', equipPiece(d.copyWith(bottom: b.id), pieceBottoms));
  }
  for (final s in FacetParts.fitting(PartSlot.socks, d.body)) {
    add(
      'socks ${s.id}',
      equipPiece(d.copyWith(socks: s.id, bottom: 'under_boxers'), pieceSocks),
    );
  }
  return out;
}

/// Poses [rig] in move [id] at [at] of its length (null: standing as
/// built).
void poseRig(Character rig, String? id, double at) {
  for (final j in rig.joints.values) {
    j.rotation = Quaternion.identity();
  }
  if (id == null) return;
  final m = moveById(id)!;
  Animator({m.id: buildClip(m, rig)})
    ..play(m.id, fade: 0, from: m.duration * at)
    ..update(0);
}

/// What the check leaves to the equip plan's step 4 (the tricky ones)
/// under garment [g]: the neck, where collars, necklines and hoods meet;
/// under a top or a jacket, the thighs, that a long hem or a coat's
/// tails do not follow yet (a top's tail front follows the hips); under
/// a see-through jacket (cut zipped for now), everything.
Set<String>? leftToStep4(FitPiece g) {
  if (g.$5.part case TopPart(isClear: true)) return null;
  return {
    'neck',
    if (g.$5.slot == pieceTop || g.$5.slot == pieceOuter) ...[
      'thighL',
      'thighR',
    ],
  };
}

/// A base's rig with its bare body's zones and [garments] skinned on it,
/// to pose and look through.
class FitScene {
  FitScene(CharacterDesign d, this.garments) {
    final bare = bareBodyDesign(d, Underclothes.boxerShorts);
    model = FacetModel.build(bare.toSpec(), FacetLook.ps1);
    rig = facetRig(model);
    final at = model.bindJoints;
    ordered = [for (final n in facetJoints) rig.joints[n]!];
    inverse = [for (final n in facetJoints) Matrix4.translation(-at[n]!)];
    zones = bareBodyZones(model.spec);
    zoneNodes = {for (final e in zones.entries) e.key: skinned(e.value)};
    zoneRims = {
      for (final e in zones.entries)
        e.key: rimTriangles(
          e.value.mesh.positions,
          e.value.mesh.normals,
          e.value.mesh.indices,
        ),
    };
    nodes = [for (final g in garments) skinned(g.$4)];
    rims = [
      for (final g in garments)
        rimTriangles(g.$4.mesh.positions, g.$4.mesh.normals, g.$4.mesh.indices),
    ];
  }

  final List<FitPiece> garments;
  late final FacetModel model;
  late final Character rig;
  late final List<Node> ordered;
  late final List<Matrix4> inverse;
  late final Map<String, FacetMesh> zones;
  late final Map<String, Node> zoneNodes;

  /// Each zone's triangles at its edges (where it meets the zone next to
  /// it: a wrist, an ankle, a garment's hem over it).
  late final Map<String, Uint8List> zoneRims;
  late final List<Node> nodes;

  /// Each garment's triangles at its open edges (`rimTriangles`).
  late final List<Uint8List> rims;

  /// [fm] skinned on the rig (a node of its own under its root).
  Node skinned(FacetMesh fm) {
    final mesh = Mesh(
      positions: Float32List.fromList(fm.mesh.positions),
      normals: Float32List.fromList(fm.mesh.normals),
      uvs: fm.mesh.uvs,
      indices: fm.mesh.indices,
      colors: fm.mesh.colors,
    );
    final n = Node(mesh: mesh, sortGroup: facetSortGroup)
      ..skin = Skin(
        joints: ordered,
        inverseBind: inverse,
        jointIndices: fm.joints,
        weights: fm.weights,
        mesh: mesh,
      );
    rig.root.add(n);
    return n;
  }

  /// Posed in move [id] at [t] of it.
  void pose(String? id, double t) {
    poseRig(rig, id, t);
    updateSkins(rig.root);
  }

  /// Garment [i] as it is posed now, to look through.
  PosedSurface surface(int i) => PosedSurface(
    nodes[i].mesh!.positions,
    nodes[i].mesh!.normals,
    garments[i].$4.mesh.indices,
    garments[i].$4.joints,
    garments[i].$4.weights,
  );

  /// Garment [i]'s points as posed now, but at its open edges (a hem,
  /// a cuff, a collar coming out from under what is over it: the equip
  /// plan's step 4).
  PosedPoints points(int i) => PosedPoints(
    nodes[i].mesh!.positions,
    garments[i].$4.joints,
    garments[i].$4.weights,
    nodes[i].mesh!.normals,
    only: (c) => rims[i][c ~/ 3] == 0,
    zoneOf: (c) => garments[i].$5.triangleZones[c ~/ 3],
  );

  /// The bare body's zones' points as posed now, but at their edges
  /// (skin coming out from under a hem or a cuff: the equip plan's step
  /// 4).
  Map<String, PosedPoints> zonePoints() => {
    for (final e in zones.entries)
      e.key: PosedPoints(
        zoneNodes[e.key]!.mesh!.positions,
        e.value.joints,
        e.value.weights,
        zoneNodes[e.key]!.mesh!.normals,
        only: (c) => zoneRims[e.key]![c ~/ 3] == 0,
      ),
  };

  /// The body that shows under garment [i]: its zones' points but those
  /// it hides.
  PokeResult bodyThrough(
    int i,
    PosedSurface s,
    Map<String, PosedPoints> zp, {
    List<Vector3>? collect,
  }) {
    var r = PokeResult.none;
    for (final e in zp.entries) {
      final step4 = leftToStep4(garments[i]);
      if (step4 == null) return PokeResult.none;
      if (garments[i].$3.contains(e.key) || step4.contains(e.key)) continue;
      r += pokeThrough(s, e.value, collect: collect);
    }
    return r;
  }

  /// How garment [k] (under) comes through garment [i].
  PokeResult through(
    int i,
    PosedSurface s,
    PosedPoints under, {
    List<Vector3>? collect,
    Map<String?, int>? byZone,
  }) => switch (leftToStep4(garments[i])) {
    null => PokeResult.none,
    final step4 => pokeThrough(
      s,
      under,
      skip: {...garments[i].$5.covers, ...step4},
      collect: collect,
      byZone: byZone,
    ),
  };
}
