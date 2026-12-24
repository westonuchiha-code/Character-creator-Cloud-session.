// What the paintbrush moves' test (test/brush_moves_test.dart) and their
// sheets (tool/brush_moves_sheet_test.dart) share: the brushes, and a
// base's exported .glb with its brush clips, read back with the brush's
// own .glb on its grip_R.
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart' show gearBigness;
import 'package:character_creator/src/moves/moves_brush.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

/// The brushes the moves are checked with: the shortest and the longest
/// held in one hand, a wide flat one, and the two staff brushes.
const brushKit = <(String, WeaponDesign)>[
  ('hand brush', WeaponDesign('flatBrush')),
  ('fan brush', WeaponDesign('fanBrush')),
  ('ink brush', WeaponDesign('inkBrush')),
  ('giant brush', WeaponDesign('giantBrush')),
  ('mop staff', WeaponDesign('mopStaff')),
];

/// A character's export with its brush clips, read back.
class BrushExport {
  BrushExport(
    this.design,
    this.spec,
    this.glb,
    this.model,
    this.brush,
    this.info,
    this.clipExtras,
  );
  final CharacterDesign design;
  final FacetSpec spec;
  final Uint8List glb;

  /// The character's .glb read back, and the brush's own .glb on its
  /// `grip_R`, scaled as a game scales it.
  final GltfModel model;
  final Node brush;
  final BrushInfo info;

  /// Each brush clip's extras, as the file has them.
  final Map<String, Map<String, Object?>> clipExtras;

  Node node(String name) => model.node.find(name)!;

  /// The character posed at [t] of clip [id]; returns each node's place.
  Map<String, Matrix4> pose(String id, double t) {
    final clip = model.animations[id]!;
    clip.apply(t >= clip.duration ? clip.duration - 1e-4 : t);
    final out = <String, Matrix4>{};
    model.node.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
    return out;
  }
}

/// The brush move ids a brush of [size] plays.
List<String> brushIdsFor(BrushSize size) => [
  for (final id in glbMoveIds(loadout: Loadout.sword, brush: size))
    if (brushPaint.containsKey(id)) id,
];

/// [base] holding [brush], exported with only its brush clips (each
/// baked as every export bakes it, on the figure with the brush in its
/// fist), and read back.
Future<BrushExport> exportWithBrush(
  CharacterDesign base,
  WeaponDesign brush,
) async {
  final design = base.withWeapon(WeaponCarry.rightHand, brush);
  final job = (design.toJson(), FacetLook.ps1.index);
  final model = buildModelJob(job);
  final held = buildWeaponModel(brush)!;
  final info = brushInfo(brush)!;
  final rig = facetRig(model, skinned: true, rightHand: held);
  final glb = exportFacetGlb(
    model,
    design: design.toJson(),
    clips: [
      for (final id in brushIdsFor(info.size))
        bakeGlbClip(
          id,
          rig,
          sword: true,
          loadout: Loadout.sword,
          use: gameClips[id],
          bigRight: gearBigness(held),
          handShapes: {'L': model.handL.name, 'R': model.handR.name},
        ),
    ],
    extras: glbClipSet(
      all: false,
      sword: true,
      shield: false,
      loadout: Loadout.sword,
      brush: info.size,
    ),
  );
  final loaded = await loadGltfModel(glb, name: 'figure');
  final node = (await loadGltfModel(exportGearGlb(brush)!, name: 'brush')).node
    ..scale = Vector3.all(weaponScale(model.spec));
  loaded.node.find('grip_R')!.children.add(node);
  final json = glbJson(glb)!;
  return BrushExport(design, model.spec, glb, loaded, node, info, {
    for (final a in (json['animations']! as List).cast<Map>())
      a['name'] as String: (a['extras'] as Map).cast<String, Object?>(),
  });
}
