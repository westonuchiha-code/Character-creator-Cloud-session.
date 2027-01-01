// glTF 2.0 binary (.glb) export of the facet characters, for other engines
// (three.js and friends). The model leaves exactly as it is built here:
// the same faceted triangles (three corners of their own per triangle, one
// flat normal per face), the baked light as COLOR_0, the same texture
// pages, the same 17 joints with Puppet Stage's names and the same skin
// weights. Y up, metres, standing on y = 0, facing +Z (glTF's own way).
//
// Nothing here changes how a character looks or moves; it only writes it.
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart'
    show Clear, Mesh, Quaternion, Vector3, linearChannel, renderLookJson;
import 'package:image/image.dart' as img;

import 'accessories.dart' show buildHairAndAccessories;
import 'attach_points.dart';
import 'bare_body.dart';
import 'body.dart' show HandShape, Tex;
import 'character.dart';
import 'clear.dart';
import 'clothes_fit_markers.dart';
import 'cloth.dart';
import 'drape.dart' show clothFloor;
import 'design.dart';
import 'emotion.dart';
import 'energy_anchors.dart';
import 'equip_pieces.dart';
import 'export_size.dart';
import 'face.dart' show faceStateOf, paintFaceState;
import 'face_sets.dart';
import 'glb_design.dart' show clipsSidecarSuffix, glbClipsSidecarBytes, glbJson;
import 'ground_shadow.dart' show withPersonShadow;
import 'hair.dart' show HairFit;
import 'hand_shapes.dart';
import 'layer.dart' show torsoOutlineAt;
import 'mesh.dart';
import 'gear_fit_markers.dart';
import 'move_fit_markers.dart';
import 'parts.dart';
import 'png_write.dart';
import 'realistic/clip_keys.dart' show exactTurns, shortTurns;
import 'spec.dart';
import 'weapons.dart';

part 'equip_set_export.dart';
part 'equipment_glb_export.dart';
part 'gear_glb_export.dart';
part 'hand_export.dart';
part 'mover_export.dart';
part 'sway_export.dart';

/// One animation baked to keys, ready to write: every joint's rotation
/// and the hips' position at [times] (seconds, ascending, from 0).
class FacetClip {
  FacetClip({
    required this.name,
    required this.times,
    required this.rotations,
    required this.hips,
    this.scales = const {},
    this.attachRotations = const {},
    this.attachTranslations = const {},
    this.extras = const {},
    this.clothFloor = clothFloorDefault,
  });

  /// Where its hanging cloth lies down, up in the character's own space
  /// (the floor; a car's cabin floor for a seated clip). The cloth bones
  /// and leg bends (`cloth.dart`) are solved for every key as written.
  final double clothFloor;

  /// The clip's name in the file (what a game plays it by).
  final String name;
  final Float32List times;

  /// Per joint name (all of [facetJoints]): x, y, z, w per key, unit
  /// quaternions with no sign flips between neighbours.
  final Map<String, Float32List> rotations;

  /// x, y, z per key (the hips' own position: their height changes).
  final Float32List hips;

  /// Per joint name (any of [facetJoints], usually none): x, y, z scale
  /// per key (a hand drawn up into a fist).
  final Map<String, Float32List> scales;

  /// Per attach point name (of [facetAttachNames]): x, y, z, w rotation
  /// per key (a strapped shield's turn on `shield_L`).
  final Map<String, Float32List> attachRotations;

  /// Per node name (the energy origin, [facetEnergyOriginNode]): x, y, z
  /// position per key.
  final Map<String, Float32List> attachTranslations;

  /// Goes into the animation's `extras` (loop flag, beats, jump timings).
  final Map<String, Object?> extras;

  double get duration => times.last;
}

/// Where a clip's hanging cloth lies down unless it says ([clothFloor]).
const clothFloorDefault = clothFloor;

/// What an export contains, besides the bytes (for READMEs and tests).
class FacetGlbInfo {
  const FacetGlbInfo(this.bytes, this.json);
  final Uint8List bytes;

  /// The glTF JSON that went into the file.
  final Map<String, Object?> json;
}

/// The primitives of a character, in the order they are written: the
/// model's parts, the material each uses and the node name it gets.
const facetMaterialOf = {
  'body': 'body',
  'head': 'face',
  'skull': 'body',
  'hair': 'hair',
  'hat': 'body',
  'under': 'body',
  'skirt': 'body',
  'hem': 'body',
  'tail': 'body',
  // (Its darkness is in the baked light.)
  'shade': 'body',
  'acc': 'hair',
  // (Its own page, if anything worn is on it.)
  'gear': 'gear',
  // (Two-sided, on the body's page: the hair's material.)
  'outer': 'hair',
  // (The hair as it is without the hat an equipment export took off.)
  'hairFree': 'hair',
  // (A see-through jacket's trim; its plastic has a material of its own.)
  'plasticTrim': 'hair',
};

/// Writes [model] and [clips] as a .glb. The skin has [facetJoints] as
/// glTF nodes (hips at the top, parents before children); the face
/// material is called `face` and holds the neutral face, to be swapped.
/// [design] (the character's design JSON, as in `<name>.character.json`)
/// goes into the file's extras as `design`, so the .glb alone can be
/// loaded back ([glbDesign]).
///
/// With [swayBones] (the default) long hair and a top's tail hanging
/// below the hips get chains of extra joints after the 17 (see
/// `sway_export.dart`): at rest they change nothing; a game's spring
/// physics can swing them. Listed in the file's `extras.swayChains`.
///
/// With [faces] (the default) every other face picture goes in too, each
/// its own named texture ([facePictures]: blink, the lip-sync mouths, the
/// named faces, every mood), listed in the file's `extras.faces` for a
/// game to swap onto the face material. [faceSets] chooses which mood
/// pictures go in beyond every mood in full and talking (each mood
/// blinking, talking with every lip-sync mouth, at part strengths:
/// [FaceSets]); `extras.faces.timing` says when they change.
///
/// With [bareZones] (for a bare body, `bareBodyDesign`: EXPORTS.md, Bare
/// body) the 'body' part is written cut into its zones
/// ([bareBodyZones]), each its own mesh node `body_<zone>`, listed in
/// `extras.bodyZones`; and the coat's swaying bones are always in it
/// (with [swayBones]), for the coats a game puts on it.
Uint8List exportFacetGlb(
  FacetModel model, {
  List<FacetClip> clips = const [],
  Map<String, Object?> extras = const {},
  Map<String, Object?>? design,
  bool swayBones = true,
  bool faces = true,
  FaceSets faceSets = FaceSets.standard,
  FacePngs? facePngs,
  ClothKeys? clothKeys,
  bool bareZones = false,
  Map<String, Float32List> hairVariants = const {},
  bool hands = true,
  List<FacetColourVariant> colourVariants = const [],
  Map<String, Quaternion> stand = const {},
  bool floatTurns = false,
}) => exportFacetGlbInfo(
  model,
  clips: clips,
  extras: extras,
  design: design,
  swayBones: swayBones,
  faces: faces,
  faceSets: faceSets,
  facePngs: facePngs,
  clothKeys: clothKeys,
  bareZones: bareZones,
  hairVariants: hairVariants,
  hands: hands,
  colourVariants: colourVariants,
  stand: stand,
  floatTurns: floatTurns,
).bytes;

/// With [hairVariants] (name: the hair part's corners, standing, as
/// changed: hair flattened under a car's roof, car_kit's seated
/// exports), each is a hair mesh node of its own, `mesh_hair_<name>`,
/// hidden (`KHR_node_visibility`, and `extras.hairVariant`) for a game
/// to show in the hair's place; they are not in the size and counts.
///
/// Each moving part of what it wears (a propeller, antennae, dangling
/// earrings, loose locs) is a joint of its own at its pivot with its own
/// mesh (`mover_export.dart`); spin and bob are keyed in every clip.
///
/// With [hands] (the default; not with [bareZones]) the hands are taken
/// out of the body and each hand shape ([facetHandShapes]) is a mesh of
/// its own on each side, the model's own shown, the others hidden
/// (`hand_export.dart`), listed in `extras.hands`.
///
/// [facePngs]: the face pictures' PNGs made ahead ([paintFacePngs], on
/// several isolates); used when they were made for this model's spec,
/// look and [faceSets], the same bytes as painting them here.
///
/// [clothKeys]: the clips' cloth keys solved ahead ([solveClothKeys], on
/// several isolates); used when they were solved for this model's spec,
/// the same numbers as solving them here.
///
/// [stand]: how joints are turned when no clip plays (an arm held out for
/// the vape wand in its hand), by name; the skin is bound as ever, every
/// joint unturned, and every clip keys every joint.
///
/// Like [exportFacetGlb], also giving the JSON.
FacetGlbInfo exportFacetGlbInfo(
  FacetModel model, {
  List<FacetClip> clips = const [],
  Map<String, Object?> extras = const {},
  Map<String, Object?>? design,
  bool swayBones = true,
  bool faces = true,
  FaceSets faceSets = FaceSets.standard,
  FacePngs? facePngs,
  ClothKeys? clothKeys,
  bool bareZones = false,
  Map<String, Float32List> hairVariants = const {},
  bool hands = true,
  List<FacetColourVariant> colourVariants = const [],
  Map<String, Quaternion> stand = const {},
  bool floatTurns = false,
}) {
  final b = _Buffers(floatTurns: floatTurns);
  final name = model.spec.name;
  final at = model.bindJoints;
  final nearest = model.look.nearest;

  // ---- nodes: 0 the character, 1..17 the joints, then the mesh nodes.
  const parents = {
    'spine': 'hips',
    'chest': 'spine',
    'neck': 'chest',
    'head': 'neck',
    'upperArmL': 'chest',
    'lowerArmL': 'upperArmL',
    'handL': 'lowerArmL',
    'upperArmR': 'chest',
    'lowerArmR': 'upperArmR',
    'handR': 'lowerArmR',
    'upperLegL': 'hips',
    'lowerLegL': 'upperLegL',
    'footL': 'lowerLegL',
    'upperLegR': 'hips',
    'lowerLegR': 'upperLegR',
    'footR': 'lowerLegR',
  };
  final nodeOf = {for (final (i, j) in facetJoints.indexed) j: i + 1};
  final rootKids = <int>[];
  final nodes = <Map<String, Object?>>[
    {'name': name, 'children': rootKids},
  ];
  final kidsOf = <String, List<int>>{};
  for (final j in facetJoints) {
    final up = parents[j];
    final p = up == null ? at[j]! : at[j]! - at[up]!;
    final kids = <int>[];
    kidsOf[j] = kids;
    nodes.add({
      'name': j,
      'translation': _f32([p.x, p.y, p.z]),
      if (stand[j] case final q?) 'rotation': _f32([q.x, q.y, q.z, q.w]),
    });
    (up == null ? rootKids : kidsOf[up]!).add(nodeOf[j]!);
  }
  // (children lists are filled in as the joints go by; empty ones are
  // dropped below.)
  for (final j in facetJoints) {
    if (kidsOf[j]!.isNotEmpty) nodes[nodeOf[j]!]['children'] = kidsOf[j];
  }

  // ---- what is drawn, part by part (the moving parts at rest).
  // (A bare body's skin in its zones, in the body's place; the ends of
  // its legs on its feet are in them too.)
  final zones = bareZones ? bareBodyZones(model.spec) : null;
  final drawn = {
    for (final e in model.parts.entries)
      if (zones != null && e.key == 'body')
        for (final z in zones.entries) '$bareZonePrefix${z.key}': z.value
      else if (zones == null || e.key != 'hem')
        e.key: e.value,
  };
  // ---- the hands, each shape its own mesh (hand_export.dart), and the
  // moving parts, each its own joint and mesh (mover_export.dart).
  final handSplit = hands && zones == null && drawn['body'] != null
      ? splitFacetHands(model, drawn['body']!)
      : null;
  if (handSplit != null) drawn['body'] = handSplit.$2;
  final handOuts = handSplit?.$1 ?? const <FacetHandMesh>[];
  final movers = _moversOf(model);
  // ---- swaying bones: their joints follow the 17 in the skin.
  // ---- the leg bends, a tail's hinge and the cloth bones (cloth.dart):
  // their joints follow the 17, before the swaying bones.
  final rig = ClothRig.of(model);
  final sway = swayBones
      ? _swayChains(
          drawn,
          at,
          coatFor: bareZones ? model.spec : null,
          start: facetJoints.length + rig.extraCount,
        )
      : const <_SwayChain>[];
  final skinAt = [
    for (final j in facetJoints) at[j]!,
    ...rig.extraBind,
    for (final c in sway) ...c.at,
  ];
  assert(skinAt.length < 256, 'JOINTS_0 is one byte');

  // ---- inverse bind matrices (translations only: the bind pose has no
  // joint rotations).
  final ibm = Float32List(skinAt.length * 16);
  for (final (k, p) in skinAt.indexed) {
    final o = k * 16;
    ibm[o] = 1;
    ibm[o + 5] = 1;
    ibm[o + 10] = 1;
    ibm[o + 15] = 1;
    ibm[o + 12] = -p.x;
    ibm[o + 13] = -p.y;
    ibm[o + 14] = -p.z;
  }
  final ibmAcc = b.accessor(
    b.view(ibm.buffer.asUint8List()),
    _float,
    skinAt.length,
    'MAT4',
  );
  // (The sway joints' nodes come last; they are added to this below.)
  final skinJoints = [for (final j in facetJoints) nodeOf[j]!];
  final skins = [
    {
      'name': '${name}_skin',
      'joints': skinJoints,
      'skeleton': nodeOf['hips']!,
      'inverseBindMatrices': ibmAcc,
    },
  ];

  // ---- textures, materials
  final body = _png(model.bodyPage, model.pageSize, model.pageSize);
  // (Made ahead on several isolates, or painted here: the same bytes.)
  final ready = facePngs != null && facePngs.fits(model, faceSets)
      ? facePngs.pngs
      : null;
  final face =
      ready?.first.$2 ??
      _png(model.faces[FacetFace.neutral]!, model.faceSize, model.faceSize);
  final cutout = _hasTransparency(model.bodyPage);
  final bodyImage = b.view(body);
  final faceImage = b.view(face);
  Map<String, Object?> material(
    String n,
    int texture, {
    bool twoSided = false,
  }) => {
    'name': n,
    'pbrMetallicRoughness': {
      'baseColorTexture': {'index': texture},
      'metallicFactor': 0,
      'roughnessFactor': 1,
    },
    if (twoSided) 'doubleSided': true,
    if (cutout) ...{'alphaMode': 'MASK', 'alphaCutoff': 0.5},
    'extensions': {'KHR_materials_unlit': <String, Object?>{}},
  };
  final materials = [
    material('body', 0),
    material('face', 1),
    material('hair', 0, twoSided: true),
  ];
  final gearPage = model.gearPage;
  final gearImage = gearPage == null
      ? null
      : b.view(_png(gearPage, model.gearSize, model.gearSize));
  if (gearImage != null) materials.add(material('gear', 2, twoSided: true));
  // ---- every other face picture (blink, the lip-sync mouths, the named
  // faces, every mood): the same size and layout as the neutral face,
  // each its own image and texture after the body, neutral face and gear,
  // for a game to put on the face material in the neutral face's place
  // (EXPORTS.md, Faces). Pictures that come out the same (a character
  // with no mouth: every mouth shape) share their bytes in the file.
  final faceViews = <String, int>{};
  final moodSet = faces ? moodFaceSet(faceSets) : null;
  if (moodSet != null) {
    final viewOf = <String, int>{base64.encode(face): faceImage};
    final pngs =
        ready?.skip(1) ??
        [
          for (final (n, argb) in _facePictures(model, moodSet).skip(1))
            (n, _png(argb, model.faceSize, model.faceSize)),
        ];
    for (final (n, png) in pngs) {
      faceViews[n] = viewOf.putIfAbsent(base64.encode(png), () => b.view(png));
    }
  }
  final materialIndex = {'body': 0, 'face': 1, 'hair': 2, 'gear': 3};
  // See-through parts ('clear:<slot>'): their tint over the page the
  // stage shows through it (or plain), blended; extras.clear holds the
  // stage's look (EXPORTS.md, See-through parts).
  for (final key in {
    ...model.parts.keys,
    for (final o in movers)
      if (o.slot != null) 'clear:${o.slot}',
  }) {
    if (!key.startsWith('clear:')) continue;
    final slot = key.substring(6);
    final t = clearTint(model.spec.clear[slot]);
    if (t == null) continue;
    final page = switch (facetClearPage(model.spec, slot)) {
      'gear' when gearImage != null => 'gear',
      'body' => 'body',
      _ => null,
    };
    double ch(int s) => linearChannel((t.color >> s) & 255);
    materialIndex[key] = materials.length;
    materials.add({
      'name': key.replaceFirst(':', '_'),
      'pbrMetallicRoughness': {
        if (page != null) 'baseColorTexture': {'index': page == 'gear' ? 2 : 0},
        'baseColorFactor': [
          ch(16),
          ch(8),
          ch(0),
          t.kind == ClearKind.glass ? 0.3 : 0.45,
        ],
        'metallicFactor': 0,
        'roughnessFactor': t.kind == ClearKind.glass ? 0.05 : 0.2,
      },
      'doubleSided': true,
      'alphaMode': 'BLEND',
      'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      'extras': {'clear': _clearJson(facetClearLook(slot, t), t, page)},
    });
  }
  // A see-through jacket's plastic: its tint over its picture on the
  // body page, blended.
  if (model.parts.containsKey(clearLayerPart)) {
    final t = clearLayerTint(model.spec);
    double ch(int s) => linearChannel((t.color >> s) & 255);
    materialIndex[clearLayerPart] = materials.length;
    materials.add({
      'name': clearLayerPart,
      'pbrMetallicRoughness': {
        'baseColorTexture': {'index': 0},
        'baseColorFactor': [ch(16), ch(8), ch(0), 0.4],
        'metallicFactor': 0,
        'roughnessFactor': 0.2,
      },
      'doubleSided': true,
      'alphaMode': 'BLEND',
      'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      'extras': {'clear': _clearJson(clearLayerLookOf(model.spec), t, 'body')},
    });
  }

  // ---- meshes: one skinned mesh node per part (own name, shared skin).
  final meshes = <Map<String, Object?>>[];
  var vertices = 0, triangles = 0;
  var minY = double.infinity, maxY = -double.infinity;
  // (How far the body reaches out from its middle, x = z = 0: the
  // collision capsule's radius. A tail trails behind; a game's capsule
  // leaves it out.)
  var reach = 0.0;
  // (The whole character's box: EXPORTS.md, Size.)
  final box = ExportBox();
  final hairPart = model.parts['hair'];
  final variantMeshes = <int>{};
  final hiddenHands = <int>{};
  // (A moving part's mesh goes on its own node, below.)
  final moverMesh = <String, int>{};
  // (Each mesh's depth bias, metres: its node's extras.depthBias.)
  final biasOf = <int, double>{};
  for (final (key, fm, changed, variant, mover, hand, wrist) in [
    for (final e in drawn.entries)
      (e.key, e.value, null, null, null, null, null),
    if (hairPart != null)
      for (final v in hairVariants.entries)
        ('hair', hairPart, v.value, v.key, null, null, null),
    for (final o in movers) ('mover', o.mesh, null, null, o, null, null),
    for (final h in handOuts) ('body', h.mesh, null, null, null, h, null),
    // (The balls at the wrists, on the fore arms: [FacetWristBall].)
    for (final w in model.wristBalls)
      ('wrist', _wristMesh(w, at), null, null, null, null, w),
  ]) {
    final entry = MapEntry(key, fm);
    final zone = zones == null || !entry.key.startsWith(bareZonePrefix)
        ? null
        : entry.key.substring(bareZonePrefix.length);
    final m = fm.mesh;
    final n = m.vertexCount;
    final pos = Float32List.fromList(changed ?? m.positions);
    final lo = [double.infinity, double.infinity, double.infinity];
    final hi = [-double.infinity, -double.infinity, -double.infinity];
    for (var i = 0; i < n; i++) {
      for (var a = 0; a < 3; a++) {
        final v = pos[i * 3 + a];
        lo[a] = math.min(lo[a], v);
        hi[a] = math.max(hi[a], v);
      }
    }
    final hidden = hand != null && !hand.shown;
    if (variant == null && !hidden) {
      vertices += n;
      triangles += m.triangleCount;
      minY = math.min(minY, lo[1]);
      maxY = math.max(maxY, hi[1]);
      box.addPositions(pos);
    }
    if (entry.key != 'tail' && variant == null && !hidden) {
      for (var i = 0; i < n; i++) {
        final x = pos[i * 3], z = pos[i * 3 + 2];
        reach = math.max(reach, x * x + z * z);
      }
    }
    if (mover != null) {
      // (A moving part's mesh is in its own node's frame: about its
      // pivot.)
      final pv = mover.mover.pivot;
      for (var a = 0; a < 3; a++) {
        lo[a] = double.infinity;
        hi[a] = -double.infinity;
      }
      for (var i = 0; i < n; i++) {
        for (var a = 0; a < 3; a++) {
          pos[i * 3 + a] -= pv[a];
          lo[a] = math.min(lo[a], pos[i * 3 + a]);
          hi[a] = math.max(hi[a], pos[i * 3 + a]);
        }
      }
    }
    final colours = Uint16List(n * 4);
    final cols = m.colors!;
    for (var i = 0; i < n; i++) {
      colours[i * 4] = _linear[(cols[i] >> 16) & 0xFF];
      colours[i * 4 + 1] = _linear[(cols[i] >> 8) & 0xFF];
      colours[i * 4 + 2] = _linear[cols[i] & 0xFF];
      colours[i * 4 + 3] = 0xFFFF;
    }
    final joints = Uint8List(n * 4);
    final weights = Float32List(n * 4);
    // (On the 17 joints, the leg bends, a tail's hinge and the cloth
    // bones, as the stage skins it.)
    if (mover == null) {
      final (wj, ww) = rig.weightsFor(zone != null ? 'body' : entry.key, fm);
      for (var i = 0; i < n * 4; i++) {
        joints[i] = wj[i];
        weights[i] = ww[i];
      }
    }
    for (var i = 0; i < n && mover == null; i++) {
      // Weights add up to one (to the last bit a float can hold).
      var sum = 0.0;
      for (var k = 0; k < 4; k++) {
        sum += weights[i * 4 + k];
      }
      if ((sum - 1).abs() > 1e-6) {
        for (var k = 0; k < 4; k++) {
          weights[i * 4 + k] /= sum;
        }
      }
    }
    if (sway.isNotEmpty) {
      _swayWeights(
        entry.key,
        pos,
        joints,
        weights,
        sway,
        cloth: fm.cloth,
        own: fm.joints,
      );
    }
    final big = n > 65535;
    final indices = big
        ? m.indices.buffer.asUint8List(
            m.indices.offsetInBytes,
            m.indices.lengthInBytes,
          )
        : (Uint16List.fromList(m.indices).buffer.asUint8List());
    final attrs = <String, Object?>{
      'POSITION': b.accessor(
        b.view(pos.buffer.asUint8List(), target: _arrayBuffer),
        _float,
        n,
        'VEC3',
        min: lo,
        max: hi,
      ),
      'NORMAL': b.accessor(
        b.view(
          Float32List.fromList(m.normals).buffer.asUint8List(),
          target: _arrayBuffer,
        ),
        _float,
        n,
        'VEC3',
      ),
      'TEXCOORD_0': b.accessor(
        b.view(
          Float32List.fromList(m.uvs).buffer.asUint8List(),
          target: _arrayBuffer,
        ),
        _float,
        n,
        'VEC2',
      ),
      'COLOR_0': b.accessor(
        b.view(colours.buffer.asUint8List(), target: _arrayBuffer),
        _ushort,
        n,
        'VEC4',
        normalized: true,
      ),
      if (mover == null) ...{
        'JOINTS_0': b.accessor(
          b.view(joints, target: _arrayBuffer),
          _ubyte,
          n,
          'VEC4',
        ),
        'WEIGHTS_0': b.accessor(
          b.view(weights.buffer.asUint8List(), target: _arrayBuffer),
          _float,
          n,
          'VEC4',
        ),
      },
    };
    // (How much nearer it counts when drawn, as on the stage.)
    biasOf[meshes.length] = mover != null
        ? facetMoverDepthBias(model.spec, mover.mover)
        : wrist != null
        ? wristDepthBias * facetBiasScale(model.spec)
        : facetPartDepthBias(model.spec, zone != null ? 'body' : entry.key);
    if (variant != null) variantMeshes.add(meshes.length);
    if (hidden) hiddenHands.add(meshes.length);
    if (mover != null) moverMesh[mover.node] = meshes.length;
    meshes.add({
      'name': variant != null
          ? 'mesh_hair_$variant'
          : mover != null
          ? 'mesh_${mover.node}'
          : hand != null
          ? hand.meshName
          : wrist != null
          ? 'mesh_wrist_${wrist.side}'
          : zone != null
          ? entry.key
          : 'mesh_${entry.key == 'head' ? 'face' : entry.key.replaceFirst(':', '_')}',
      'primitives': [
        {
          'attributes': attrs,
          'indices': b.accessor(
            b.view(indices, target: _elementBuffer),
            big ? _uint : _ushort,
            m.indices.length,
            'SCALAR',
          ),
          'material':
              (mover == null
                  ? null
                  : materialIndex['clear:${mover.slot}'] ??
                        materialIndex[mover.mover.gear ? 'gear' : 'hair']) ??
              materialIndex[wrist == null ? entry.key : wrist.part] ??
              materialIndex[zone != null
                  ? 'body'
                  : facetMaterialOf[wrist?.part ?? entry.key]!],
          'mode': 4,
        },
      ],
      'extras': mover != null
          ? {'part': 'mover', ..._moverExtras(mover)}
          : hand != null
          ? {
              'part': 'hand',
              'hand': hand.side,
              'handShape': hand.shape.name,
              if (hand.shape.optional) 'optional': true,
              'visible': hand.shown,
            }
          : wrist != null
          ? {'part': 'wrist', 'wrist': wrist.side, 'wears': wrist.part}
          : {'part': entry.key, 'zone': ?zone, 'hairVariant': ?variant},
    });
  }
  for (final (i, mesh) in meshes.indexed) {
    if (moverMesh.containsValue(i)) continue;
    final hidden = variantMeshes.contains(i) || hiddenHands.contains(i);
    nodes.add({
      'name': mesh['name'],
      'mesh': i,
      // (A hidden hand shape on the hidden hands' skin: hand_export.dart.)
      'skin': hiddenHands.contains(i) ? 1 : 0,
      if (hidden)
        'extensions': {
          'KHR_node_visibility': {'visible': false},
        },
      'extras': {
        if (hidden)
          ...variantMeshes.contains(i)
              ? {'hairVariant': true, 'visible': false}
              : {...(mesh['extras']! as Map<String, Object?>)},
        'depthBias': _round(biasOf[i]!),
      },
    });
    rootKids.add(nodes.length - 1);
  }
  // (a hand shape's old name: a hidden node of its own on the same mesh)
  for (final hand in handOuts) {
    for (final old in _oldHandNames.entries) {
      if (hand.shape != old.value) continue;
      final i = meshes.indexWhere((m) => m['name'] == hand.meshName);
      nodes.add({
        'name': 'mesh_hand_${hand.side}_${old.key}',
        'mesh': i,
        'skin': 1,
        'extensions': {
          'KHR_node_visibility': {'visible': false},
        },
        'extras': {
          'part': 'hand',
          'hand': hand.side,
          'handShape': old.key,
          'oldNameOf': old.value.name,
          'visible': false,
          'depthBias': _round(biasOf[i]!),
        },
      });
      rootKids.add(nodes.length - 1);
    }
  }

  // ---- attach points: empty nodes on the joints, after everything else
  // (the joints and meshes keep their numbers).
  final animated = {...nodeOf};
  for (final a in facetAttachPoints(model.spec)) {
    animated[a.name] = nodes.length;
    final q = a.rotation;
    nodes.add({
      'name': a.name,
      'translation': _f32([a.offset.x, a.offset.y, a.offset.z]),
      if (q.w < 1 - 1e-9) 'rotation': _f32([q.x, q.y, q.z, q.w]),
      'extras': {
        'attach': a.name,
        if (a.gearScale != null) 'gearScale': _round(a.gearScale!),
        if (a.name == 'mouth') 'face': mouthHoldFace,
        if (a.mouthBelow != null) 'mouthBelow': _round(a.mouthBelow!),
        if (a.browAbove != null) 'browAbove': _round(a.browAbove!),
      },
    });
    final joint = nodes[nodeOf[a.joint]!];
    ((joint['children'] ??= <int>[]) as List<int>).add(nodes.length - 1);
  }

  // ---- the leg bends, a tail's hinge and the cloth bones: under their
  // parents, keyed in every clip.
  final extraNode = <String, int>{};
  for (final (i, name) in rig.extraNames.indexed) {
    final parentName = rig.extraParents[i];
    final up = nodeOf[parentName] ?? extraNode[parentName]!;
    final from =
        at[parentName] ?? rig.extraBind[rig.extraNames.indexOf(parentName)];
    final p = rig.extraBind[i] - from;
    nodes.add({
      'name': name,
      'translation': _f32([p.x, p.y, p.z]),
      'extras': {
        if (name.startsWith('cloth_')) 'cloth': true,
        if (name.startsWith('bend_')) 'legBend': true,
      },
    });
    final kid = nodes.length - 1;
    extraNode[name] = kid;
    ((nodes[up]['children'] ??= <int>[]) as List<int>).add(kid);
    skinJoints.add(kid);
    animated[name] = kid;
  }

  // ---- swaying bones: chains of joints under their parents, at rest
  // (no clip keys them), after everything else.
  for (final c in sway) {
    var up = nodeOf[c.rule.parent]!;
    var from = at[c.rule.parent]!;
    for (final (k, j) in c.joints.indexed) {
      final p = c.at[k] - from;
      nodes.add({
        'name': j,
        'translation': _f32([p.x, p.y, p.z]),
        'extras': {'sway': true, 'swayChain': c.name},
      });
      final kid = nodes.length - 1;
      ((nodes[up]['children'] ??= <int>[]) as List<int>).add(kid);
      skinJoints.add(kid);
      up = kid;
      from = c.at[k];
    }
  }

  // ---- the moving parts' joints, at their pivots under their joints,
  // then the hand shapes' (hand_export.dart).
  for (final o in movers) {
    final j = facetJoints[o.mover.joint];
    final p = o.mover.pivot - at[j]!;
    nodes.add({
      'name': o.node,
      'mesh': ?moverMesh[o.node],
      'translation': _f32([p.x, p.y, p.z]),
      'extras': {
        ..._moverExtras(o),
        'depthBias': _round(facetMoverDepthBias(model.spec, o.mover)),
      },
    });
    final kid = nodes.length - 1;
    ((nodes[nodeOf[j]!]['children'] ??= <int>[]) as List<int>).add(kid);
    animated[o.node] = kid;
  }
  if (hiddenHands.isNotEmpty) {
    // The hidden hands' skin: the character's, with each hand's and fore
    // arm's joint swapped for one of these at scale 0 at the wrist, so a
    // hidden shape shrinks to the wrist point (hand_export.dart).
    final hiddenJoints = [...skinJoints];
    final hiddenIbm = Float32List.fromList(ibm);
    for (final side in const ['L', 'R']) {
      final hand = 'hand$side', arm = 'lowerArm$side';
      final wrist = at[hand]!;
      for (final (name, up, p) in [
        ('${hand}_hidden', hand, Vector3.zero()),
        ('${arm}_hidden', arm, wrist - at[arm]!),
      ]) {
        nodes.add({
          'name': name,
          'translation': _f32([p.x, p.y, p.z]),
          'scale': [0.0, 0.0, 0.0],
          'extras': {'hiddenHands': side},
        });
        final kid = nodes.length - 1;
        ((nodes[nodeOf[up]!]['children'] ??= <int>[]) as List<int>).add(kid);
        final k = facetJoints.indexOf(up);
        hiddenJoints[k] = kid;
        hiddenIbm[k * 16 + 12] = -wrist.x;
        hiddenIbm[k * 16 + 13] = -wrist.y;
        hiddenIbm[k * 16 + 14] = -wrist.z;
      }
    }
    skins.add({
      'name': '${name}_hiddenHands',
      'joints': hiddenJoints,
      'skeleton': nodeOf['hips']!,
      'inverseBindMatrices': b.accessor(
        b.view(hiddenIbm.buffer.asUint8List()),
        _float,
        skinAt.length,
        'MAT4',
      ),
    });
  }

  // ---- energy origins (energy_anchors.dart): empty nodes on the
  // joints, after every other node (all keep their numbers).
  for (final a in facetEnergyAnchors(model.spec)) {
    animated[a.name] = nodes.length;
    final q = a.rotation;
    nodes.add({
      'name': a.name,
      'translation': _f32([a.offset.x, a.offset.y, a.offset.z]),
      if (q.w < 1 - 1e-9) 'rotation': _f32([q.x, q.y, q.z, q.w]),
      'extras': {'energyOrigin': a.name},
    });
    final joint = nodes[nodeOf[a.joint]!];
    ((joint['children'] ??= <int>[]) as List<int>).add(nodes.length - 1);
  }
  // The one an energy clip keys (where its attack starts and the way it
  // goes): on the hips like the rest (the export standard keeps only the
  // hips and the meshes under the root), at rest before the chest. A
  // game reads its place in the world.
  {
    final core = facetEnergyAnchors(model.spec).last;
    final p = at[core.joint]! + core.offset - at['hips']!;
    animated[facetEnergyOriginNode] = nodes.length;
    nodes.add({
      'name': facetEnergyOriginNode,
      'translation': _f32([p.x, p.y, p.z]),
      'extras': {'energyOrigin': facetEnergyOriginNode, 'keyed': true},
    });
    final hips = nodes[nodeOf['hips']!];
    ((hips['children'] ??= <int>[]) as List<int>).add(nodes.length - 1);
  }

  // The two things carried in both arms (energy_anchors.dart), where a
  // clip has them: on the hips too, at rest where its first key is.
  for (final name in facetCarriedNodes) {
    final first = clips
        .where((c) => c.attachTranslations.containsKey(name))
        .firstOrNull;
    if (first == null) continue;
    animated[name] = nodes.length;
    nodes.add({
      'name': name,
      'translation': _f32(first.attachTranslations[name]!.sublist(0, 3)),
      'rotation': _f32(first.attachRotations[name]!.sublist(0, 4)),
      'extras': {'carried': name, 'keyed': true},
    });
    final hips = nodes[nodeOf['hips']!];
    ((hips['children'] ??= <int>[]) as List<int>).add(nodes.length - 1);
  }

  // ---- the face pictures' textures, by name (the neutral face first).
  final firstFace = gearImage == null ? 2 : 3;
  final faceTextures = <String, int>{
    'face_neutral': 1,
    for (final (k, n) in faceViews.keys.indexed) n: firstFace + k,
  };

  // ---- animations
  final animations = <Map<String, Object?>>[];
  for (final c in clips) {
    animations.add(
      _animation(
        b,
        c,
        animated,
        rig,
        at,
        movers,
        clothKeys != null && identical(clothKeys.spec, model.spec)
            ? clothKeys
            : null,
      ),
    );
  }

  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps character_kit (facet glTF export)',
    },
    // (three.js gives the file's own extras back as gltf.userData.)
    'extras': {
      'character': name,
      'kind': 'character',
      'look': model.look.name,
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'height': _round(maxY - minY),
      ...box.toJson(),
      // A capsule standing on y = 0 round the vertical through x = z = 0
      // (its middle at capsuleHeight / 2): what a game's character
      // controller can use.
      'capsuleRadius': _round(math.sqrt(reach)),
      'capsuleHeight': _round(math.max(maxY - minY, 2 * math.sqrt(reach))),
      'hipsY': _round(model.spec.hipsY),
      'triangles': triangles,
      'vertices': vertices,
      'faceMaterial': 'face',
      if (moodSet != null)
        'faces': _facesExtras(
          faceTextures,
          model.faceSize,
          moodSet,
          faceSets,
          name,
        ),
      'textureSize': model.pageSize,
      'textureSizes': {
        'body': [model.pageSize, model.pageSize],
        'face_neutral': [model.faceSize, model.faceSize],
        if (gearImage != null) 'gear': [model.gearSize, model.gearSize],
        for (final n in faceViews.keys) n: [model.faceSize, model.faceSize],
      },
      'textureFilter': nearest ? 'nearest' : 'linear',
      'render': renderLookJson(nearest: nearest),
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      'joints': facetJoints,
      if (zones != null) 'bodyZones': [...zones.keys],
      if (sway.isNotEmpty || movers.any((o) => !o.keyed))
        'swayChains': [
          for (final c in sway) c.info,
          for (final o in movers)
            if (!o.keyed) _moverChain(o),
        ],
      if (movers.isNotEmpty) 'movers': _moversFileExtras(movers),
      if (handOuts.isNotEmpty) 'hands': _handsFileExtras(model, handOuts),
      ...clothExtras(rig),
      'attachPoints': facetAttachNames,
      'energyOrigins': facetEnergyOrigins,
      'energyOriginNode': facetEnergyOriginNode,
      ...energyFitExtras({
        for (final c in clips)
          if (c.extras['energy'] case final Map<String, Object?> e) c.name: e,
      }),
      'animationFps': 30,
      // (three.js drops an animation's own extras; the file's extras come
      // back as gltf.userData, so the clips' extras are here as well.)
      if (clips.isNotEmpty)
        'clips': {for (final c in clips) c.name: _clipExtras(c)},
      ...extras,
      // (Which clips run the body into itself, and what it carries that is
      // not made for it, which moves its clothes do not suit: EXPORTS.md,
      // Fit markers.)
      if ({
            ...?(extras['fitMarkers'] as Map<String, Object?>?),
            movesFitProfile: ?movesFitFileExtras({
              for (final c in clips)
                if (c.extras['fit'] case final Map<String, Object?> f)
                  c.name: f,
            }),
            bodyUseProfile: ?bodyUseExtras(design),
            clothesFitProfile: ?clothesFitExtras(
              [
                ?FacetParts.topOf(model.spec),
                ?FacetParts.outerOf(model.spec),
                ?FacetParts.bottomOf(model.spec),
                ...FacetParts.accessoriesOf(model.spec),
              ],
              'anime',
              [for (final c in clips) c.name],
            ),
            gearFitProfile: ?animeGearFit({
              if (design?['weapons'] case final Map<String, Object?> held)
                for (final (hand, key) in const [
                  ('R', 'right'),
                  ('L', 'leftHand'),
                ])
                  hand: WeaponDesign.fromJson(held[key]),
            }),
          }
          case final Map<String, Object?> fits when fits.isNotEmpty)
        'fitMarkers': fits,
      // (The lighting look it was shown in: EXPORTS.md, Lighting.)
      if (design?['lighting'] case final String look) 'lighting': look,
      'design': ?design,
    },
    'extensionsUsed': [
      'KHR_materials_unlit',
      if (variantMeshes.isNotEmpty || hiddenHands.isNotEmpty)
        'KHR_node_visibility',
    ],
    'scene': 0,
    'scenes': [
      {
        'name': name,
        'nodes': [0],
      },
    ],
    'nodes': nodes,
    'skins': skins,
    'meshes': meshes,
    'materials': materials,
    'textures': [
      {'sampler': 0, 'source': 0, 'name': 'body'},
      {'sampler': 0, 'source': 1, 'name': 'face_neutral'},
      if (gearImage != null) {'sampler': 0, 'source': 2, 'name': 'gear'},
      for (final (k, n) in faceViews.keys.indexed)
        {'sampler': 0, 'source': firstFace + k, 'name': n},
    ],
    'images': [
      {'name': 'body', 'mimeType': 'image/png', 'bufferView': bodyImage},
      {
        'name': 'face_neutral',
        'mimeType': 'image/png',
        'bufferView': faceImage,
      },
      if (gearImage != null)
        {'name': 'gear', 'mimeType': 'image/png', 'bufferView': gearImage},
      for (final e in faceViews.entries)
        {'name': e.key, 'mimeType': 'image/png', 'bufferView': e.value},
    ],
    'samplers': [
      {
        // PS1: hard texels. Clean: smooth.
        'magFilter': nearest ? 9728 : 9729,
        'minFilter': nearest ? 9728 : 9987,
        'wrapS': 33071,
        'wrapT': 33071,
      },
    ],
    if (animations.isNotEmpty) 'animations': animations,
    'accessors': b.accessors,
    'bufferViews': b.views,
    'buffers': [
      {'byteLength': b.length},
    ],
  };
  if (colourVariants.isNotEmpty) {
    _addColourVariants(json, b, model, colourVariants, moodSet, faceTextures);
    (json['buffers']! as List)[0] = {'byteLength': b.length};
  }
  // (The shadow it stands in, hidden: EXPORTS.md, Shadows under what
  // moves.)
  final file = withPersonShadow(_glb(json, b.bytes()));
  return FacetGlbInfo(file, glbJson(file)!);
}

/// One more set of colours for a character's file
/// ([exportFacetGlbInfo]'s `colourVariants`): [model] is the same
/// character in other colours (the same shape, corner for corner: only
/// its pictures differ), [name] what a game calls it, [design] its
/// design (kept in the file's extras).
class FacetColourVariant {
  const FacetColourVariant(this.name, this.model, {this.design});
  final String name;
  final FacetModel model;
  final Map<String, Object?>? design;
}

/// Whether [a] and [b] have the same shape, corner for corner (their
/// parts' corners, texture places, baked light and triangles): a colour
/// variant must, as only its pictures go in the file.
bool facetSameShape(FacetModel a, FacetModel b) {
  if (a.pageSize != b.pageSize ||
      a.faceSize != b.faceSize ||
      (a.gearPage == null) != (b.gearPage == null) ||
      a.gearSize != b.gearSize) {
    return false;
  }
  if (a.parts.length != b.parts.length) return false;
  bool same<T>(List<T>? x, List<T>? y) {
    if (x == null || y == null) return x == y;
    if (x.length != y.length) return false;
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  for (final e in a.parts.entries) {
    final o = b.parts[e.key];
    if (o == null) return false;
    final m = e.value.mesh, n = o.mesh;
    if (!same(m.positions, n.positions) ||
        !same(m.uvs, n.uvs) ||
        !same(m.indices, n.indices) ||
        !same(m.colors, n.colors)) {
      return false;
    }
  }
  return true;
}

/// The colour variants into [json] (KHR_materials_variants): for each,
/// its body page, face and gear pictures (shared where the same bytes),
/// a copy of every material on them (see-through tints in its colours),
/// and every primitive's mapping to its copy; the first variant is the
/// file's own colours. The variants' face pictures (each mood...) go in
/// only where they differ from the file's own. extras.colourVariants
/// says which textures are each one's.
void _addColourVariants(
  Map<String, Object?> json,
  _Buffers b,
  FacetModel model,
  List<FacetColourVariant> variants,
  MoodFaceSet? moodSet,
  Map<String, int> faceTextures,
) {
  final images = json['images']! as List;
  final textures = json['textures']! as List;
  final materials = json['materials']! as List;
  final baseCount = materials.length;
  // (Pictures by their bytes: one image and texture for the same bytes.)
  final texOf = <String, int>{};
  int texture(String name, Uint8List png) =>
      texOf.putIfAbsent(base64.encode(png), () {
        images.add({
          'name': name,
          'mimeType': 'image/png',
          'bufferView': b.view(png),
        });
        textures.add({'sampler': 0, 'source': images.length - 1, 'name': name});
        return textures.length - 1;
      });
  // (The file's own pictures, so a variant that shares one uses it.)
  final views = json['bufferViews']! as List;
  final all = b.bytes();
  for (final (i, t) in textures.indexed) {
    final img = images[(t as Map)['source']! as int] as Map;
    final v = views[img['bufferView']! as int] as Map;
    final at = v['byteOffset'] as int? ?? 0;
    final bytes = Uint8List.sublistView(
      all,
      at,
      at + (v['byteLength']! as int),
    );
    texOf.putIfAbsent(base64.encode(bytes), () => i);
  }
  final list = <Map<String, Object?>>[
    {'name': model.spec.name, 'textures': _ownTextures(json, faceTextures)},
  ];
  final firstOf = <int>[0];
  for (final (vi, v) in variants.indexed) {
    final vm = v.model;
    if (!facetSameShape(model, vm)) {
      throw ArgumentError('colour variant ${v.name}: not the same shape');
    }
    final tag = 'v${vi + 1}';
    final body = texture(
      '${tag}_body',
      _png(vm.bodyPage, vm.pageSize, vm.pageSize),
    );
    final face = texture(
      '${tag}_face_neutral',
      _png(vm.faces[FacetFace.neutral]!, vm.faceSize, vm.faceSize),
    );
    final gearPage = vm.gearPage;
    final gear = gearPage == null
        ? null
        : texture('${tag}_gear', _png(gearPage, vm.gearSize, vm.gearSize));
    final remap = {0: body, 1: face, 2: ?gear};
    final first = materials.length;
    firstOf.add(first);
    for (final m in materials.sublist(0, baseCount)) {
      final copy = jsonDecode(jsonEncode(m)) as Map<String, Object?>;
      copy['name'] = '${tag}_${copy['name']}';
      final pbr = copy['pbrMetallicRoughness']! as Map<String, Object?>;
      if (pbr['baseColorTexture'] case final Map<String, Object?> t) {
        t['index'] = remap[t['index']] ?? t['index'];
      }
      // (A see-through part's tint in the variant's colours.)
      if ((copy['extras'] as Map?)?['clear']
          case final Map<String, Object?> c) {
        final key = (m as Map)['name'] as String;
        final tint = key == clearLayerPart
            ? clearLayerTint(vm.spec)
            : clearTint(vm.spec.clear[key.substring('clear_'.length)]);
        if (tint != null) {
          double ch(int s) => linearChannel((tint.color >> s) & 255);
          final f = pbr['baseColorFactor']! as List;
          pbr['baseColorFactor'] = [ch(16), ch(8), ch(0), f[3]];
          c['tintId'] = tint.id;
          c['color'] = [
            for (final s in const [16, 8, 0])
              _round(((tint.color >> s) & 255) / 255),
          ];
        }
      }
      materials.add(copy);
    }
    // Its face pictures, where they differ from the file's own.
    final faces = <String, int>{'face_neutral': face};
    if (moodSet != null) {
      for (final (n, argb) in _facePictures(vm, moodSet).skip(1)) {
        faces[n] = texture('${tag}_$n', _png(argb, vm.faceSize, vm.faceSize));
      }
    }
    list.add({
      'name': v.name,
      'textures': {'body': body, 'gear': ?gear, ...faces},
      'design': ?v.design,
    });
  }
  // Every primitive: its material in each variant.
  for (final mesh in json['meshes']! as List) {
    for (final prim in (mesh as Map)['primitives']! as List) {
      final m = (prim as Map)['material'];
      if (m is! int) continue;
      prim['extensions'] = {
        ...?(prim['extensions'] as Map<String, Object?>?),
        'KHR_materials_variants': {
          'mappings': [
            for (final (vi, first) in firstOf.indexed)
              {
                'material': first + m,
                'variants': [vi],
              },
          ],
        },
      };
    }
  }
  json['extensions'] = {
    ...?(json['extensions'] as Map<String, Object?>?),
    'KHR_materials_variants': {
      'variants': [
        for (final v in list) {'name': v['name']},
      ],
    },
  };
  (json['extensionsUsed']! as List).add('KHR_materials_variants');
  (json['extras']! as Map<String, Object?>)['colourVariants'] = list;
}

/// The file's own textures by name, for extras.colourVariants' first.
Map<String, int> _ownTextures(
  Map<String, Object?> json,
  Map<String, int> faceTextures,
) {
  final out = <String, int>{};
  for (final (i, t) in (json['textures']! as List).indexed) {
    final n = (t as Map)['name'] as String?;
    if (n == 'body' || n == 'gear') out[n!] = i;
  }
  return {...out, ...faceTextures};
}

/// A see-through material's extras.clear: how the stage draws it
/// (engine3d's `Surface.clear`), for a game to match (EXPORTS.md,
/// See-through parts).
Map<String, Object?> _clearJson(Clear look, ClearTint t, String? page) => {
  'kind': t.kind.name,
  'tintId': t.id,
  'color': [
    for (final s in const [16, 8, 0]) _round(((t.color >> s) & 255) / 255),
  ],
  'tint': look.tint,
  'cover': look.cover,
  'edge': look.edge,
  'shine': look.shine,
  'page': page,
};

/// [w] in the bind pose, every corner on its fore arm alone (the stage
/// hangs it on the fore arm's joint at the wrist).
FacetMesh _wristMesh(FacetWristBall w, Map<String, Vector3> at) {
  final c = at['hand${w.side}']!;
  final p = Float32List.fromList(w.mesh.positions);
  for (var i = 0; i < p.length; i += 3) {
    p[i] += c.x;
    p[i + 1] += c.y;
    p[i + 2] += c.z;
  }
  final n = w.mesh.vertexCount;
  final joints = Uint16List(n * 4), weights = Float32List(n * 4);
  final arm = facetJoints.indexOf('lowerArm${w.side}');
  for (var i = 0; i < n; i++) {
    joints[i * 4] = arm;
    weights[i * 4] = 1;
  }
  return FacetMesh(
    Mesh(
      positions: p,
      normals: w.mesh.normals,
      uvs: w.mesh.uvs,
      indices: w.mesh.indices,
      colors: w.mesh.colors,
    ),
    joints,
    weights,
  );
}

/// PNG of [argb] pixels (square or not), without an alpha channel if it
/// would be fully opaque anyway. [smallest]: packed both ways a picture
/// of few flat colours may pack best, and the smaller kept (the same
/// pixels either way; it takes twice as long).
Uint8List argbToPng(
  Uint32List argb,
  int width,
  int height, {
  bool smallest = false,
}) => _png(argb, width, height, smallest: smallest);

/// Pictures (their lists of texels) known to be of a few flat colours,
/// for which [argbToPng] tries a palette first ([argbToPalettePng]): the
/// same texels in about half the bytes. Set by what makes the picture.
final fewColours = Expando<bool>('fewColours');

/// [argb] (not premultiplied) as a PNG with a palette: for a picture of
/// a few flat colours (up to 256, clear ones too), a byte a pixel, so it
/// is written quickly and small. Null if it has more colours than that.
Uint8List? argbToPalettePng(Uint32List argb, int width, int height) {
  final index = <int, int>{};
  final image = img.Image(
    width: width,
    height: height,
    numChannels: 4,
    withPalette: true,
    paletteFormat: img.Format.uint8,
  );
  final data = image.toUint8List();
  for (var i = 0; i < argb.length; i++) {
    final c = argb[i];
    var k = index[c];
    if (k == null) {
      if (index.length == 256) return null;
      k = index[c] = index.length;
    }
    data[i] = k;
  }
  final palette = image.palette!;
  for (final e in index.entries) {
    final c = e.key;
    palette.setRgba(
      e.value,
      (c >> 16) & 0xFF,
      (c >> 8) & 0xFF,
      c & 0xFF,
      c >>> 24,
    );
  }
  return img.encodePng(image, level: 9, filter: img.PngFilter.none);
}

/// The lip-sync mouths, from shut to wide open, with the sounds each is
/// for (the eyes and brows at rest). The same five the Creator's Mood
/// page shows and talks with.
const facetLipSync = [
  (FacetFace.mouthClosed, 'M B P, and rest between words'),
  (FacetFace.mouthE, 'E I (teeth showing)'),
  (FacetFace.mouthO, 'O U W (round)'),
  (FacetFace.talk, 'other sounds (half open)'),
  (FacetFace.mouthA, 'A (wide open)'),
];

/// Every face picture of [model] by name (no extension), in the order an
/// export writes them: `face_neutral` first, then `face_blink`, the
/// lip-sync mouths ([facetLipSync]), the other named faces
/// ([FacetFace.expressions]: `face_<name>`), then every [Mood] in full as
/// `mood_<name>` (the Creator's Mood page at 100%), every mood talking as
/// `mood_<name>_talk` ([moodTalkFace]), then the mood pictures of [sets]
/// ([moodFaceSet]): each mood blinking and talking, at part strengths.
List<(String, Uint32List)> facePictures(
  FacetModel model, [
  FaceSets sets = FaceSets.standard,
]) => _facePictures(model, moodFaceSet(sets));

List<(String, Uint32List)> _facePictures(FacetModel model, MoodFaceSet m) => [
  for (final f in _faceOrder) ('face_${f.name}', model.faces[f]!),
  for (final (n, s) in m.pictures) (n, model.paintState(s)),
];

/// [mood] at 100% with the half-open talking mouth ([FacetFace.talk]'s),
/// its eyes, brows and the rest kept: as the Mood page's Talk shows it.
/// A game flips between the mood and this to talk in that mood.
FaceState moodTalkFace(Mood mood) =>
    FaceState.mood(mood, 1).withMouthOf(faceStateOf(FacetFace.talk));

/// [FacetFace.values], neutral, blink and the lip-sync mouths first.
final _faceOrder = [
  FacetFace.neutral,
  FacetFace.blink,
  for (final (f, _) in facetLipSync) f,
  for (final f in FacetFace.values)
    if (f != FacetFace.neutral &&
        f != FacetFace.blink &&
        !facetLipSync.any((l) => l.$1 == f))
      f,
];

/// The named faces in the order every export writes them (neutral,
/// blink and the lip-sync mouths first).
List<FacetFace> get facetFaceOrder => _faceOrder;

/// The file's `extras.faces` (for the other styles' exports: the same
/// map, so a game drives every style's face the same way).
Map<String, Object?> facetFacesExtras(
  Map<String, int> textures,
  int size,
  MoodFaceSet moods,
  FaceSets sets,
  String name,
) => _facesExtras(textures, size, moods, sets, name);

/// The file's `extras.faces`: which texture is which face ([textures]:
/// texture index by picture name, in file order).
Map<String, Object?> _facesExtras(
  Map<String, int> textures,
  int size,
  MoodFaceSet moods,
  FaceSets sets,
  String name,
) => {
  'material': 'face',
  'default': 'face_neutral',
  'size': [size, size],
  'swap':
      "Put textures[faces.textures[<name>]] as the face material's "
      'baseColorTexture (or its image as the face mesh\'s texture): every '
      'face picture has the neutral face\'s size and layout.',
  'blink': 'face_blink',
  'lipSync': [
    for (final (f, sounds) in facetLipSync)
      {'face': 'face_${f.name}', 'sounds': sounds},
  ],
  'expressions': [
    for (final f in FacetFace.expressions)
      if (f != FacetFace.neutral) 'face_${f.name}',
  ],
  'moods': [for (final m in Mood.values) 'mood_${m.name}'],
  // (Each mood's talking picture: flip between the two while it speaks.)
  'moodTalk': {
    for (final m in Mood.values) 'mood_${m.name}': 'mood_${m.name}_talk',
  },
  // (Which sets went in: FaceSets.toJson, and its preset's name.)
  'sets': {...sets.toJson(), 'preset': ?sets.name},
  // Each mood at the strengths it is in, by percent ('100': in full).
  'moodStrengths': moods.strengths,
  // Each mood picture that talks: its own picture for each lip-sync face.
  if (moods.lipSync.isNotEmpty) 'moodLipSync': moods.lipSync,
  // Each mood picture that blinks: one picture per timing.blinkLevels
  // frame.
  if (moods.blink.isNotEmpty) 'moodBlink': moods.blink,
  'timing': faceTimingJson(name),
  'textures': textures,
};

/// Every face picture an export of a model writes, as PNGs in file
/// order (neutral first), made ahead by [paintFacePngs] for
/// [exportFacetGlbInfo]'s `facePngs`.
class FacePngs {
  FacePngs._(this.spec, this.scale, this.sets, this.pngs);

  /// The spec, texture scale and face sets they were made for.
  final FacetSpec spec;
  final int scale;
  final FaceSets sets;

  /// (picture name, PNG bytes), as the export writes them.
  final List<(String, Uint8List)> pngs;

  /// Whether these are [model]'s pictures for [sets].
  bool fits(FacetModel model, FaceSets sets) =>
      identical(spec, model.spec) &&
      scale == model.look.textureScale &&
      jsonEncode(sets.toJson()) == jsonEncode(this.sets.toJson());
}

/// The face pictures of [model] with [sets] (as an export writes them),
/// painted and made PNGs on [workers] isolates at once (the machine's
/// cores, up to 8, by default): the same bytes as one at a time, several
/// times sooner. (A Clean character with the Standard sets has nearly
/// 900 face pictures.)
Future<FacePngs> paintFacePngs(
  FacetModel model,
  FaceSets sets, {
  int? workers,
}) async {
  final spec = model.spec;
  final scale = model.look.textureScale, size = model.faceSize;
  // The named faces are painted with the model; the moods are painted by
  // the workers.
  final named = [
    for (final f in _faceOrder) ('face_${f.name}', model.faces[f]!),
  ];
  final moods = moodFaceSet(sets).pictures;
  final all = named.length + moods.length;
  final n = math.max(
    1,
    math.min(workers ?? math.min(Platform.numberOfProcessors, 8), all),
  );
  final chunks = await Future.wait([
    for (var w = 0; w < n; w++)
      _faceChunk((
        spec: spec,
        scale: scale,
        size: size,
        named: [for (var i = w; i < named.length; i += n) named[i]],
        moods: [for (var i = w; i < moods.length; i += n) moods[i]],
      )),
  ]);
  final byName = {for (final c in chunks) ...c};
  return FacePngs._(spec, scale, sets, [
    for (final (name, _) in named) (name, byName[name]!),
    for (final (name, _) in moods) (name, byName[name]!),
  ]);
}

typedef _FaceJob = ({
  FacetSpec spec,
  int scale,
  int size,
  List<(String, Uint32List)> named,
  List<(String, FaceState)> moods,
});

/// One worker's share of [paintFacePngs], on an isolate of its own.
Future<Map<String, Uint8List>> _faceChunk(_FaceJob job) =>
    Isolate.run(() => _paintFaces(job));

Map<String, Uint8List> _paintFaces(_FaceJob job) => {
  for (final (name, argb) in job.named) name: _png(argb, job.size, job.size),
  for (final (name, state) in job.moods)
    name: _png(
      paintFaceState(job.spec, state.quantised, job.scale),
      job.size,
      job.size,
    ),
};

/// The face pictures of [model] as PNGs by file name (no folder):
/// [facePictures] as `<name>.png` ([sets]: as [facePictures]).
Map<String, Uint8List> facePngs(
  FacetModel model, [
  FaceSets sets = FaceSets.standard,
]) => {
  for (final (n, argb) in facePictures(model, sets))
    '$n.png': _png(argb, model.faceSize, model.faceSize),
};

// -------------------------------------------------------------- internals

const _float = 5126, _ubyte = 5121, _ushort = 5123, _uint = 5125;
const _short = 5122;
const _arrayBuffer = 34962, _elementBuffer = 34963;

/// glTF vertex colours are linear; the engine multiplies the baked light
/// into the (sRGB) texture as it is, so the shade is written decoded:
/// a linear-light renderer then ends up with the same picture. 16 bits a
/// channel (`UNSIGNED_SHORT`, normalized): 8 bits of linear lose dark
/// colours in steps.
final _linear = Uint16List.fromList([
  for (var v = 0; v < 256; v++)
    (65535 *
            (v / 255 <= 0.04045
                ? v / 255 / 12.92
                : math.pow((v / 255 + 0.055) / 1.055, 2.4)))
        .round(),
]);

List<double> _f32(List<double> v) => [
  for (final x in Float32List.fromList(v)) x,
];

double _round(double v) => (v * 10000).round() / 10000;

bool _hasTransparency(Uint32List argb) {
  for (final c in argb) {
    if ((c >>> 24) != 0xFF) return true;
  }
  return false;
}

/// Pictures already packed, by what is in them: the same picture (a
/// shared texture in file after file, a stage's picture in each of its
/// states) is packed once. Packing is most of an export's time, and the
/// same pixels always pack to the same bytes. The oldest go once the
/// packed bytes kept pass [_pngKeptMost].
final _pngKept = <(int, int, int, int, bool, bool), Uint8List>{};
var _pngKeptBytes = 0;
const _pngKeptMost = 48 * 1024 * 1024;

Uint8List _png(Uint32List argb, int w, int h, {bool smallest = false}) {
  // (Two sums of every pixel, each its own way, with the size.)
  var a = 0x9E3779B97F4A7C15, b = 0x51ED270B0B5F3A4D;
  for (final v in argb) {
    a = (a ^ v) * 0x100000001B3;
    b = (b + v) * 0x9FB21C651E98DF25;
    b ^= b >>> 29;
  }
  final key = (w, h, a, b, smallest, fewColours[argb] == true);
  final kept = _pngKept[key];
  if (kept != null) return kept;
  final png = _pngOf(argb, w, h, smallest: smallest);
  _pngKept[key] = png;
  _pngKeptBytes += png.length;
  while (_pngKeptBytes > _pngKeptMost && _pngKept.length > 1) {
    _pngKeptBytes -= _pngKept.remove(_pngKept.keys.first)!.length;
  }
  return png;
}

Uint8List _pngOf(Uint32List argb, int w, int h, {bool smallest = false}) {
  if (smallest) return pngSmallest(argb, w, h);
  if (fewColours[argb] == true) {
    if (argbToPalettePng(argb, w, h) case final small?) return small;
  }
  final opaque = !_hasTransparency(argb);
  final image = img.Image(width: w, height: h, numChannels: opaque ? 3 : 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final c = argb[y * w + x];
      if (opaque) {
        image.setPixelRgb(x, y, (c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF);
      } else {
        image.setPixelRgba(
          x,
          y,
          (c >> 16) & 0xFF,
          (c >> 8) & 0xFF,
          c & 0xFF,
          c >>> 24,
        );
      }
    }
  }
  return img.encodePng(image, level: 9);
}

class _Buffers {
  _Buffers({this.floatTurns = false});

  /// Every joint's turns as floats (what the 16-bit ones are checked
  /// against).
  final bool floatTurns;

  final _data = BytesBuilder(copy: false);
  final views = <Map<String, Object?>>[];
  final accessors = <Map<String, Object?>>[];
  int length = 0;

  Uint8List bytes() => _data.toBytes();

  int view(Uint8List bytes, {int? target}) {
    final pad = (4 - length % 4) % 4;
    if (pad > 0) {
      _data.add(Uint8List(pad));
      length += pad;
    }
    views.add({
      'buffer': 0,
      'byteOffset': length,
      'byteLength': bytes.length,
      'target': ?target,
    });
    _data.add(bytes);
    length += bytes.length;
    return views.length - 1;
  }

  // Animation data: each clip's keys in one view of their own, an
  // accessor apiece (its byteOffset in it), the same keys written once
  // for the whole file (a channel's times, a joint held still).
  final _anim = BytesBuilder(copy: false);
  final _animAccessors = <Map<String, Object?>>[];
  final _animSeen = <String, int>{};

  /// An accessor of float [bytes] ([count] of [type]) among the
  /// animation's keys; the same bytes (and [min], [max]) as one written
  /// before give that one.
  int anim(
    Uint8List bytes,
    int count,
    String type, {
    List<double>? min,
    List<double>? max,
    bool shorts = false,
  }) {
    final key = '$type $shorts $count $min $max ${base64.encode(bytes)}';
    final seen = _animSeen[key];
    if (seen != null) return seen;
    final a = <String, Object?>{
      'byteOffset': _anim.length,
      'componentType': shorts ? _short : _float,
      if (shorts) 'normalized': true,
      'count': count,
      'type': type,
      'min': ?min,
      'max': ?max,
    };
    _anim.add(Uint8List.fromList(bytes));
    _animAccessors.add(a);
    accessors.add(a);
    return _animSeen[key] = accessors.length - 1;
  }

  /// The keys [v] of the joint [name] (null: any other node): turns, but
  /// for the [exactTurns], as normalized 16-bit whole numbers
  /// ([shortTurns]), the rest as floats.
  int animKeys(Float32List v, int count, String type, String? name) =>
      type != 'VEC4' || floatTurns || exactTurns.contains(name)
      ? anim(
          v.buffer.asUint8List(v.offsetInBytes, v.lengthInBytes),
          count,
          type,
        )
      : anim(Uint8List.sublistView(shortTurns(v)), count, type, shorts: true);

  /// Writes the keys [anim] gathered since the last call as one view.
  void endAnim() {
    if (_animAccessors.isEmpty) return;
    final v = view(_anim.takeBytes());
    for (final a in _animAccessors) {
      a['bufferView'] = v;
    }
    _animAccessors.clear();
  }

  int accessor(
    int view,
    int componentType,
    int count,
    String type, {
    List<double>? min,
    List<double>? max,
    bool normalized = false,
  }) {
    accessors.add({
      'bufferView': view,
      'componentType': componentType,
      'count': count,
      'type': type,
      if (normalized) 'normalized': true,
      'min': ?min,
      'max': ?max,
    });
    return accessors.length - 1;
  }
}

Map<String, Object?> _animation(
  _Buffers b,
  FacetClip c,
  Map<String, int> nodeOf,
  ClothRig rig,
  Map<String, Vector3> bind, [
  List<_MoverOut> movers = const [],
  ClothKeys? clothKeys,
  // (An equip piece's own clip: only its cloth bones, [nodeOf] by
  // [clothName] of each of [rig]'s cloth bones it has.)
  bool clothOnly = false,
  String Function(String)? clothName,
  (List<Float32List>, List<Float32List>)? keys,
]) {
  final n = c.times.length;
  assert(n >= 2, '${c.name}: needs at least two keys');
  final ends = Float32List.fromList([0, c.times.last]);
  int? timeAcc, endsAcc;
  int input(bool constant) {
    if (constant) {
      return endsAcc ??= b.anim(
        ends.buffer.asUint8List(),
        2,
        'SCALAR',
        min: [0],
        max: [ends[1].toDouble()],
      );
    }
    return timeAcc ??= b.anim(
      c.times.buffer.asUint8List(c.times.offsetInBytes, n * 4),
      n,
      'SCALAR',
      min: [c.times.first.toDouble()],
      max: [c.times.last.toDouble()],
    );
  }

  bool constant(Float32List v, int w) {
    for (var k = w; k < v.length; k++) {
      if ((v[k] - v[k % w]).abs() > 1e-6) return false;
    }
    return true;
  }

  final samplers = <Map<String, Object?>>[];
  final channels = <Map<String, Object?>>[];
  void channel(
    int node,
    String path,
    Float32List v,
    int w,
    String type, [
    String? joint,
  ]) {
    final flat = constant(v, w);
    final values = flat
        ? Float32List.fromList([...v.take(w), ...v.take(w)])
        : v;
    samplers.add({
      'input': input(flat),
      'output': b.animKeys(values, values.length ~/ w, type, joint),
    });
    channels.add({
      'sampler': samplers.length - 1,
      'target': {'node': node, 'path': path},
    });
  }

  // A channel with only the keys a straight line between them does not
  // give back within [tolerance] (the first and last always kept).
  void thinned(
    int node,
    String path,
    Float32List v,
    int w,
    String type,
    double tolerance,
  ) {
    if (constant(v, w)) {
      channel(node, path, v, w, type);
      return;
    }
    final keep = <int>[0];
    var from = 0;
    for (var k = 2; k < n; k++) {
      // Could [from] .. [k] be one straight line?
      var ok = true;
      final t0 = c.times[from], t1 = c.times[k];
      for (var m = from + 1; m < k && ok; m++) {
        final f = (c.times[m] - t0) / (t1 - t0);
        var err = 0.0;
        for (var a = 0; a < w; a++) {
          final want = v[m * w + a];
          final got = v[from * w + a] + (v[k * w + a] - v[from * w + a]) * f;
          err = math.max(err, (want - got).abs());
        }
        if (err > tolerance) ok = false;
      }
      if (!ok) {
        keep.add(k - 1);
        from = k - 1;
      }
    }
    keep.add(n - 1);
    final times = Float32List.fromList([for (final k in keep) c.times[k]]);
    final values = Float32List(keep.length * w);
    for (final (i, k) in keep.indexed) {
      for (var a = 0; a < w; a++) {
        values[i * w + a] = v[k * w + a];
      }
    }
    samplers.add({
      'input': b.anim(
        times.buffer.asUint8List(),
        times.length,
        'SCALAR',
        min: [times.first.toDouble()],
        max: [times.last.toDouble()],
      ),
      'output': b.animKeys(values, keep.length, type, null),
    });
    channels.add({
      'sampler': samplers.length - 1,
      'target': {'node': node, 'path': path},
    });
  }

  if (clothOnly) {
    final names = rig.extraNames;
    final (rot, pos) = keys ?? _clothKeysOf(rig, bind, c);
    for (var i = 0; i < names.length; i++) {
      if (!names[i].startsWith('cloth_')) continue;
      final node = nodeOf[clothName!(names[i])];
      if (node == null) continue;
      thinned(node, 'rotation', rot[i], 4, 'VEC4', _clothKeyTolerance);
      thinned(node, 'translation', pos[i], 3, 'VEC3', _clothMoveTolerance);
    }
    b.endAnim();
    return {
      'name': c.name,
      'samplers': samplers,
      'channels': channels,
      'extras': {..._clipExtras(c), 'clothOnly': true},
    };
  }
  channel(nodeOf['hips']!, 'translation', c.hips, 3, 'VEC3');
  for (final j in facetJoints) {
    channel(nodeOf[j]!, 'rotation', c.rotations[j]!, 4, 'VEC4', j);
  }
  for (final e in c.scales.entries) {
    channel(nodeOf[e.key]!, 'scale', e.value, 3, 'VEC3');
  }
  for (final e in c.attachRotations.entries) {
    channel(nodeOf[e.key]!, 'rotation', e.value, 4, 'VEC4');
  }
  for (final e in c.attachTranslations.entries) {
    channel(nodeOf[e.key]!, 'translation', e.value, 3, 'VEC3');
  }
  // The leg bends, a tail's hinge and the cloth bones: solved for every
  // key from the pose it keys (cloth.dart, the same solve the stage runs),
  // each channel thinned where a straight line between keys gives the
  // same within [_clothKeyTolerance].
  if (rig.extraCount > 0) {
    final names = rig.extraNames;
    final (rot, pos) = clothKeys?.forClip(c) ?? _clothKeysOf(rig, bind, c);
    for (var i = 0; i < names.length; i++) {
      final node = nodeOf[names[i]]!;
      thinned(node, 'rotation', rot[i], 4, 'VEC4', _clothKeyTolerance);
      thinned(node, 'translation', pos[i], 3, 'VEC3', _clothMoveTolerance);
    }
  }
  // The spinning and bobbing parts (mover_export.dart), on keys of their
  // own.
  _keyMovers(
    movers,
    nodeOf,
    (m) => m.pivot - bind[facetJoints[m.joint]]!,
    c.times.last,
    c.extras['loop'] == true,
    (node, path, times, v, w, type) {
      samplers.add({
        'input': b.anim(
          times.buffer.asUint8List(),
          times.length,
          'SCALAR',
          min: [times.first.toDouble()],
          max: [times.last.toDouble()],
        ),
        'output': b.anim(v.buffer.asUint8List(), v.length ~/ w, type),
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': node, 'path': path},
      });
    },
  );
  b.endAnim();
  return {
    'name': c.name,
    'samplers': samplers,
    'channels': channels,
    'extras': _clipExtras(c),
  };
}

/// The leg bends', a tail's hinge's and the cloth bones' keys of clip [c]
/// (rotations, places; one list per [ClothRig.extraNames]): solved for
/// every key from the pose it keys (cloth.dart, the same solve the stage
/// runs).
(List<Float32List>, List<Float32List>) _clothKeysOf(
  ClothRig rig,
  Map<String, Vector3> bind,
  FacetClip c,
) {
  final n = c.times.length;
  final names = rig.extraNames;
  final rot = [for (final _ in names) Float32List(n * 4)];
  final pos = [for (final _ in names) Float32List(n * 3)];
  for (var k = 0; k < n; k++) {
    final joints = facetJointWorlds(bind, {
      for (final j in facetJoints)
        j: Quaternion(
          c.rotations[j]![k * 4],
          c.rotations[j]![k * 4 + 1],
          c.rotations[j]![k * 4 + 2],
          c.rotations[j]![k * 4 + 3],
        ),
    }, Vector3(c.hips[k * 3], c.hips[k * 3 + 1], c.hips[k * 3 + 2]));
    final worlds = rig.solve(joints, floorY: c.clothFloor);
    final keys = rig.localKeys(joints, worlds);
    for (var i = 0; i < names.length; i++) {
      final (t, q) = keys[i];
      // (no sign flips between neighbours)
      if (k > 0) {
        final o = (k - 1) * 4, r = rot[i];
        if (r[o] * q.x + r[o + 1] * q.y + r[o + 2] * q.z + r[o + 3] * q.w < 0) {
          q
            ..x = -q.x
            ..y = -q.y
            ..z = -q.z
            ..w = -q.w;
        }
      }
      rot[i].setAll(k * 4, [q.x, q.y, q.z, q.w]);
      pos[i].setAll(k * 3, [t.x, t.y, t.z]);
    }
  }
  return (rot, pos);
}

/// Every clip's cloth keys ([_clothKeysOf]) solved ahead, on several
/// isolates ([solveClothKeys]), for [exportFacetGlbInfo]'s `clothKeys`:
/// the same numbers as solving them while writing.
class ClothKeys {
  ClothKeys._(this.spec, this._byClip);

  /// The spec they were solved for.
  final FacetSpec spec;
  final Map<FacetClip, (List<Float32List>, List<Float32List>)> _byClip;

  /// [c]'s keys, if they were solved here.
  (List<Float32List>, List<Float32List>)? forClip(FacetClip c) => _byClip[c];
}

/// [clips]' cloth keys for [model], solved on [workers] isolates at once
/// (the machine's cores, up to 8, by default). A long coat's clips take
/// most of its export's time solving its cloth. Without hanging cloth
/// (only the leg bends: quick) nothing is solved ahead: each isolate
/// would build the figure again for less than it saves.
Future<ClothKeys> solveClothKeys(
  FacetModel model,
  List<FacetClip> clips, {
  int? workers,
}) async {
  final rig = ClothRig.of(model);
  if (rig.grids.isEmpty || clips.isEmpty) {
    return ClothKeys._(model.spec, const {});
  }
  final n = math.max(
    1,
    math.min(workers ?? math.min(Platform.numberOfProcessors, 8), clips.length),
  );
  // (each worker gets every n-th clip, so long and short clips are shared
  // out evenly)
  final spec = model.spec, look = model.look;
  final parts = await Future.wait([
    for (var w = 0; w < n; w++)
      () {
        final mine = [for (var i = w; i < clips.length; i += n) clips[i]];
        return Isolate.run(() => _solveChunk(spec, look, mine));
      }(),
  ]);
  final out = <FacetClip, (List<Float32List>, List<Float32List>)>{};
  for (var w = 0; w < n; w++) {
    var i = w;
    for (final keys in parts[w]) {
      out[clips[i]] = keys;
      i += n;
    }
  }
  return ClothKeys._(model.spec, out);
}

List<(List<Float32List>, List<Float32List>)> _solveChunk(
  FacetSpec spec,
  FacetLook look,
  List<FacetClip> clips,
) {
  final model = FacetModel.build(spec, look);
  final rig = ClothRig.of(model);
  return [for (final c in clips) _clothKeysOf(rig, model.bindJoints, c)];
}

/// A clip's extras as the file has them (on the animation and in the
/// file's `clips`): its own, and where its cloth lies down if not y = 0.
Map<String, Object?> _clipExtras(FacetClip c) => {
  ...c.extras,
  if (c.clothFloor != clothFloorDefault) 'clothFloor': _round(c.clothFloor),
};

/// How far (quaternion parts; about 0.1 degrees) a thinned key of a cloth
/// bone or leg bend may be from the solve, and (metres) a place.
const _clothKeyTolerance = 0.001, _clothMoveTolerance = 0.0003;

/// The file's extras about the cloth bones and leg bends (EXPORTS.md,
/// Cloth): each panel's chains with their swing settings, the shapes the
/// cloth keeps out of, and how the leg bends follow.
Map<String, Object?> clothExtras(ClothRig rig) => {
  if (rig.grids.isNotEmpty)
    'cloth': {
      'baked':
          'Every clip keys every cloth bone: play the clips and the cloth '
          'is where the creator shows it.',
      'panels': [
        for (final g in rig.grids)
          {
            'name': g.panel.name,
            'loop': g.cut.loop,
            'chains': [
              for (var c = 0; c < g.chains; c++)
                {
                  'joints': [for (var k = 0; k < g.rows; k++) g.boneName(c, k)],
                  'parent': 'hips',
                  'lengths': [for (final l in g.down[c]) _round(l)],
                },
            ],
            // (Links across: chain i to chain i + 1, row by row, rest
            // lengths; a loop's last goes back to the first.)
            'across': [
              for (final row in g.across) [for (final l in row) _round(l)],
            ],
            'stiffness': g.cut.stiffness,
            'damping': g.cut.damping,
            'gravity': g.cut.gravity,
            'drag': g.cut.drag,
            'maxStretch': 0.12,
          },
      ],
      'colliders': [
        for (final side in const ['L', 'R']) ...[
          {
            'joint': 'upperLeg$side',
            'to': 'lowerLeg$side',
            'radius': [
              for (final (t, r) in rig.thighProfile) [_round(t), _round(r)],
            ],
          },
          {
            'joint': 'lowerLeg$side',
            'to': 'foot$side',
            'radius': [
              for (final (t, r) in rig.shinProfile) [_round(t), _round(r)],
            ],
          },
          {
            'joint': 'foot$side',
            'from': [for (final v in rig.footCapsule.$1) _round(v)],
            'toPoint': [for (final v in rig.footCapsule.$2) _round(v)],
            'radius': [
              [0, _round(rig.footCapsule.$3)],
              [1, _round(rig.footCapsule.$3)],
            ],
          },
        ],
      ],
      'colliderNote':
          'Capsules along joint to joint (or, for a foot, between two '
          'points in the foot joint\'s own frame); radius [t, metres] along '
          'it. The floor is y = 0 (seated clips: their clothFloor). '
          'Sitting (thighs about level, feet down), what is under the '
          'thighs lies on a seat at their underside.',
    },
  'legBends': facetBendExtras,
};

/// What the file says of the joints that keep a limb round where it bends
/// ([legBends]).
final Map<String, Object?> facetBendExtras = {
  'joints': [
    for (final l in legBends)
      {
        'name': l.name,
        'parent': facetJoints[l.parent],
        'follows': facetJoints[l.child],
        'fraction': l.fraction,
      },
  ],
  'how':
      'At the followed joint, a child of the parent, turned that '
      'fraction of the followed joint\'s own turn (slerp from none). '
      'Keyed in every clip.',
};

Uint8List _glb(Map<String, Object?> json, Uint8List bin) {
  var text = utf8.encode(jsonEncode(json));
  final jsonPad = (4 - text.length % 4) % 4;
  final binPad = (4 - bin.length % 4) % 4;
  final jsonLen = text.length + jsonPad, binLen = bin.length + binPad;
  final total = 12 + 8 + jsonLen + 8 + binLen;
  final out = Uint8List(total);
  final bd = ByteData.sublistView(out);
  bd.setUint32(0, 0x46546C67, Endian.little); // 'glTF'
  bd.setUint32(4, 2, Endian.little);
  bd.setUint32(8, total, Endian.little);
  bd.setUint32(12, jsonLen, Endian.little);
  bd.setUint32(16, 0x4E4F534A, Endian.little); // 'JSON'
  out.setRange(20, 20 + text.length, text);
  for (var i = 0; i < jsonPad; i++) {
    out[20 + text.length + i] = 0x20;
  }
  final o = 20 + jsonLen;
  bd.setUint32(o, binLen, Endian.little);
  bd.setUint32(o + 4, 0x004E4942, Endian.little); // 'BIN\0'
  out.setRange(o + 8, o + 8 + bin.length, bin);
  text = Uint8List(0);
  return out;
}
