// The Realistic Character Creator's work off the UI thread: a realistic
// design (character_kit's realistic style) built, its moves baked for its
// own body (realistic_moves.dart) and written as a .glb. The preview is
// that very file read back, so what the screen shows is what exports.
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetClip, gunInfo, realisticSole;
import 'package:character_kit/realistic.dart';

import '../blood_layer.dart';
import '../held_props.dart' show glbPropSet, realisticPropFiles;
import '../glb_moves.dart' show glbMoveIds;
import '../moves/moves_ground.dart' show groundClipSet, groundIds;
import '../realistic_moves.dart';
import 'realistic_cloth_markers.dart';

/// A realistic .glb to make: the design's JSON, the move ids to bake,
/// whether every face picture goes in, and the pictures' size.
typedef RealisticGlbJob = (
  Map<String, Object?> design,
  List<String> moves,
  bool faces,
  int picture,
);

/// The move ids a realistic export carries: the same as every
/// character's ([all]: every human move, the dances too).
/// [design]: whose (a gun in its right hand brings the gun moves).
List<String> realisticMoveIds({
  bool all = false,
  Map<String, Object?>? design,
}) {
  final held = design == null
      ? null
      : RealisticDesign.fromJson(design).rightHand;
  return glbMoveIds(all: all, gun: held == null ? null : gunInfo(held));
}

/// What the preview plays.
const realisticPreviewMove = 'idle';

/// Builds [job]'s design, bakes its moves and exports it (top level, for
/// `runInBackground`).
Uint8List realisticGlbJob(RealisticGlbJob job) {
  final d = RealisticDesign.fromJson(job.$1);
  final body = RealisticBody.build(d);
  final clips = <FacetClip>[];
  if (job.$2.isNotEmpty) {
    final rig = realisticRig(body);
    for (final id in job.$2) {
      clips.add(bakeRealisticClip(id, rig));
    }
  }
  final skirt = body.skirt;
  final cloth = skirt == null
      ? null
      : [for (final c in clips) skirtClothKeys(skirt, c)];
  return bloodyGlb(
    exportRealisticBody(
      d,
      clips: clips,
      faces: job.$3,
      picture: job.$4,
      // (In the export, not in the page's own pictures.)
      extras: job.$3 && cloth != null
          ? realisticClothMarkers(body, clips, cloth)
          : const {},
      clothKeys: cloth,
      clipSet: {
        // (the held props the clips show, each a .glb of its own)
        ...glbPropSet(job.$2),
        // (which clips to mix on a slope or stairs)
        if (job.$2.any(groundIds.contains)) 'ground': groundClipSet(),
      },
    ).glb,
    worn: d.blood,
    sole: realisticSole(body),
    step: stepOf(d.spec),
  );
}

/// The preview's file: the body with its idle, small pictures, the face
/// at rest only.
Uint8List realisticPreviewJob(Map<String, Object?> design) =>
    realisticGlbJob((design, const [realisticPreviewMove], false, 512));

/// The small picture of an option: the body standing, no moves.
Uint8List realisticThumbJob(Map<String, Object?> design) =>
    realisticGlbJob((design, const [], false, 256));

/// The picture of a ready-made one with a gun: the body holding it ready.
const realisticReadyMove = 'gunReady';
Uint8List realisticReadyJob(Map<String, Object?> design) =>
    realisticGlbJob((design, const [realisticReadyMove], false, 256));

/// The export: every game move baked ([all]: the dances too), every face
/// picture, full-size pictures.
Uint8List realisticExportJob((Map<String, Object?>, bool) job) =>
    realisticGlbJob((
      job.$1,
      realisticMoveIds(all: job.$2, design: job.$1),
      true,
      1024,
    ));

/// The props the export's clips show ([all]: every move's), each as
/// `(file name suffix, bytes)` (held_props.dart).
List<(String, Uint8List)> realisticPropsJob((Map<String, Object?>, bool) job) =>
    realisticPropFiles(
      RealisticDesign.fromJson(job.$1),
      realisticMoveIds(all: job.$2, design: job.$1),
    );
