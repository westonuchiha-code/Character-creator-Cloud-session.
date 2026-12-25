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
    if ((top as TopPart).isOuter) {
      // (Armour over a top, and glass armour, is always closed: no open
      // one.)
      for (final open in top.overTop || top.glass ? [false] : [true, false]) {
        add(
          'jacket ${top.id}${open ? ' (open)' : ''}',
          equipPiece(d.copyWith(outer: top.id, outerOpen: open), pieceOuter),
        );
      }
    }
  }
  for (final b in FacetParts.fitting(PartSlot.bottom, d.body)) {
    add('bottoms ${b.id}', equipPiece(d.copyWith(bottom: b.id), pieceBottoms));
    // (Plates that come in glass: in glass too.)
    if ((b as BottomPart).buildGlass != null) {
      add(
        'bottoms ${b.id} (glass)',
        equipPiece(
          d
              .copyWith(bottom: b.id)
              .withClear(CharacterDesign.bottomClear, clearTint('glass.clear')),
          pieceBottoms,
        ),
      );
    }
  }
  // Each coat with a skirt of its own, cut over each of the bottoms (as
  // an equip set has it for them: `overBottoms`): checked against those
  // bottoms ([bottomsPartner]), and its own file against all the rest.
  for (final coat in FacetParts.fitting(PartSlot.top, d.body)) {
    if (!(coat as TopPart).hangsOverLegs) continue;
    for (final b in FacetParts.fitting(PartSlot.bottom, d.body)) {
      if (equipPiece(d.copyWith(bottom: b.id), pieceBottoms) == null) continue;
      final worn = d.copyWith(bottom: b.id);
      add(
        'top ${coat.id} $cutOver ${b.id}',
        equipPiece(worn.copyWith(top: coat.id), pieceTop, overBottom: b.id),
      );
      for (final open in [true, false]) {
        add(
          'jacket ${coat.id}${open ? ' (open)' : ''} $cutOver ${b.id}',
          equipPiece(
            worn.copyWith(outer: coat.id, outerOpen: open),
            pieceOuter,
            overBottom: b.id,
          ),
        );
      }
    }
  }
  for (final s in FacetParts.fitting(PartSlot.socks, d.body)) {
    add(
      'socks ${s.id}',
      equipPiece(d.copyWith(socks: s.id, bottom: 'under_boxers'), pieceSocks),
    );
  }
  // A hood under each jacket (open and zipped), over its collar, and
  // that jacket as it is over the top with the hood: checked against
  // each other only ([hoodPartner]).
  final jackets = [
    for (final j in FacetParts.fitting(PartSlot.top, d.body))
      if ((j as TopPart).isOuter && !j.isClear) j.id,
  ];
  for (final top in FacetParts.fitting(PartSlot.top, d.body)) {
    if ((top as TopPart).hood == null) continue;
    for (final j in jackets) {
      if (j == top.id) continue;
      for (final open in [true, false]) {
        final worn = d.copyWith(top: top.id, outer: j, outerOpen: open);
        final hood = equipPiece(worn, pieceHood);
        final jacket = equipPiece(worn, pieceOuter);
        if (hood == null || jacket == null) continue;
        final over = '$j${open ? ' (open)' : ''}';
        add('jacket $over $hoodWith ${top.id}', jacket);
        add('hood ${top.id} over $over', hood);
      }
    }
  }
  // Under armour worn over a top the top is its sleeves (as the creator
  // has it: the armour is its body): each top's sleeves under each
  // armour, checked against that armour only ([sleevesPartner]).
  for (final j in FacetParts.fitting(PartSlot.top, d.body)) {
    if (!(j as TopPart).overTop) continue;
    for (final top in FacetParts.fitting(PartSlot.top, d.body)) {
      if (top.id == j.id || (top as TopPart).isClear) continue;
      add(
        'sleeves ${top.id} under ${j.id}',
        equipPiece(
          d.copyWith(top: top.id, outer: j.id, outerOpen: false),
          pieceTop,
        ),
      );
    }
  }
  return out;
}

/// For a top's sleeves under armour (`TopPart.overTop`), the name of that
/// armour: the one garment they are checked against (null for the rest).
String? sleevesPartner(String name) {
  final m = RegExp(r'^sleeves (\S+) under (.+)$').firstMatch(name);
  return m == null ? null : 'jacket ${m[2]}';
}

/// How a coat cut over some bottoms is named (`<coat> cut over <id>`).
const cutOver = 'cut over';

/// For a coat cut over some bottoms: the coat's own name and those
/// bottoms' id (null for the rest).
(String, String)? bottomsPartner(String name) {
  final m = RegExp('^(.+) $cutOver (\\S+)\$').firstMatch(name);
  return m == null ? null : (m[1]!, m[2]!);
}

/// How a jacket checked against the hood over its collar is named
/// (`jacket <id>[ (open)] with <top>`): see [hoodPartner].
const hoodWith = 'with hood of';

/// For a hood over a jacket's collar ([pieceHood]), the name of that
/// jacket, as it is over the top with the hood: the one garment the hood
/// is checked against (null for the rest).
String? hoodPartner(String name) {
  final m = RegExp(r'^hood (\S+) over (.+)$').firstMatch(name);
  return m == null ? null : 'jacket ${m[2]} $hoodWith ${m[1]}';
}

/// Whether [name] is a jacket made to check a hood against
/// ([hoodPartner]): checked against nothing else.
bool isHoodPartner(String name) => name.contains(' $hoodWith ');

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

/// Garments with a hood: under a jacket the hood lies over its collar
/// (owner, 2026-12-17), a piece of its own ([pieceHood]); the top's own
/// hood is left off then (`EquipPiece.hoodTriangles`), so it is not
/// looked for under a jacket.
/// (character_kit's list: the equip set marks them too.)
const hoodParts = equipHoodParts;

/// How far (metres) in from a garment's open edges (hems, cuffs,
/// collars, an open front) what is under it may come out from beneath
/// it.
const openEdgeBand = 0.02;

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
    // (The moves give the arms room from all that is on the rig when the
    // first is built (spacing.dart): built before the coats cut over
    // bottoms go on it, so they do not change how the rest is posed.)
    final on = <int, Node>{
      for (final (i, g) in garments.indexed)
        if (bottomsPartner(g.$1) == null) i: skinned(g.$4),
    };
    poseRig(rig, 'walk', 0);
    nodes = [for (final (i, g) in garments.indexed) on[i] ?? skinned(g.$4)];
  }

  final List<FitPiece> garments;
  late final FacetModel model;
  late final Character rig;
  late final List<Node> ordered;
  late final List<Matrix4> inverse;
  late final Map<String, FacetMesh> zones;
  late final Map<String, Node> zoneNodes;

  late final List<Node> nodes;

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
    // (Not the plates across its hems: no cloth.)
    Uint32List.sublistView(
      garments[i].$4.mesh.indices,
      0,
      (garments[i].$4.mesh.triangleCount - garments[i].$5.shadeTriangles) * 3,
    ),
    garments[i].$4.joints,
    garments[i].$4.weights,
    rimWithin: openEdgeBand,
  );

  /// Garment [i]'s points as posed now (its cloth: not the plates
  /// across its hems; [hood] false: nor its hood, as under a jacket).
  PosedPoints points(int i, {bool hood = true}) {
    final p = garments[i].$5;
    final (h0, h1) = hood ? (0, 0) : p.hoodRange;
    return PosedPoints(
      nodes[i].mesh!.positions,
      garments[i].$4.joints,
      garments[i].$4.weights,
      nodes[i].mesh!.normals,
      only: (c) =>
          c ~/ 3 < garments[i].$4.mesh.triangleCount - p.shadeTriangles &&
          (c ~/ 3 < h0 || c ~/ 3 >= h1),
      zoneOf: (c) => garments[i].$5.triangleZones[c ~/ 3],
    );
  }

  /// The bare body's zones' points as posed now.
  Map<String, PosedPoints> zonePoints() => {
    for (final e in zones.entries)
      e.key: PosedPoints(
        zoneNodes[e.key]!.mesh!.positions,
        e.value.joints,
        e.value.weights,
        zoneNodes[e.key]!.mesh!.normals,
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
    // (Out of a sleeve the hand comes, through the end it closes with.)
    final sleeved = garments[i].$5.slot != pieceBottoms;
    for (final e in zp.entries) {
      if (garments[i].$3.contains(e.key)) continue;
      if (sleeved && e.key.startsWith('hand')) continue;
      r += pokeThrough(s, e.value, collect: collect);
    }
    return r;
  }

  /// How garment [k] ([under]: its points) comes through garment [i]
  /// (not where [i] covers all over: hidden there).
  PokeResult through(
    int i,
    int k,
    PosedSurface s,
    PosedPoints under, {
    List<Vector3>? collect,
    Map<String?, int>? byZone,
  }) => pokeThrough(
    s,
    under,
    skip: {...garments[i].$5.covers},
    collect: collect,
    byZone: byZone,
  );
}
