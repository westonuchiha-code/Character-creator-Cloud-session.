// A realistic body as a .glb a game loads: the whole figure on the
// skeleton every character has (the same 17 joints by name, so every
// move plays), its skin cut into the bare body's zones (each its own
// mesh, for a game to hide under what it puts on), its underwear as
// pieces of their own, the attach points, and any baked moves.
//
// The skin is bound with the arms held out in an A: the file's joints
// rest in that pose (the arms' joints turned [realisticBindArm] degrees
// out), and a move's rotations mean what they mean on every character
// (none: the arms straight down).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Matrix4, Quaternion, Vector3;
import 'package:image/image.dart' as img;

import '../attach_points.dart';
import '../body.dart' show facetBindJoints;
import '../cloth.dart' show legBends;
import '../clothes_fit_markers.dart' show clothesFitExtras, clothesFitProfile;
import '../energy_anchors.dart' show facetCarriedNodes;
import '../face_sets.dart';
import '../glb_design.dart' show glbJson;
import '../gltf_export.dart'
    show FacetClip, facetBendExtras, facetFacesExtras, gearName;
import '../ground_shadow.dart' show withPersonShadow;
import '../mesh.dart' show facetJoints;
import '../move_fit_markers.dart' show bodyUseExtras, bodyUseProfile;
import '../parts.dart' show ColorChannel, PartSlot;
import '../spec.dart';
import 'beard_fit.dart';
import 'body_bends.dart';
import 'body_figure.dart';
import 'face_art.dart';
import 'body_paint.dart';
import 'body_shape.dart';
import 'clip_keys.dart';
import 'low_panels.dart';
import 'low_shoe_panels.dart';
import 'low_top_panels.dart';
import 'low_skirt.dart';
import 'body_spec.dart';
import 'face_glb.dart';
import 'face_paint.dart';
import 'head_glb.dart' show RBin, rPng;
import 'ps2_paint.dart';
import 'ps2_shape.dart';
import 'skin_mark_places.dart';

const _parents = {
  'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck', //
  'upperArmL': 'chest', 'lowerArmL': 'upperArmL', 'handL': 'lowerArmL',
  'upperArmR': 'chest', 'lowerArmR': 'upperArmR', 'handR': 'lowerArmR',
  'upperLegL': 'hips', 'lowerLegL': 'upperLegL', 'footL': 'lowerLegL',
  'upperLegR': 'hips', 'lowerLegR': 'upperLegR', 'footR': 'lowerLegR',
};

/// The parent of each joint of the skeleton (the hips have none).
Map<String, String> get realisticJointParents => _parents;

/// How a joint stands when the skin is bound: where it is, and how far
/// it is turned about the axis out of the chest (radians: the arms'
/// joints, held out in an A; every other joint none).
class RealisticBindJoint {
  const RealisticBindJoint(this.at, this.turn);
  final Vector3 at;
  final double turn;

  /// The matrix that takes a bound corner into this joint's own space
  /// (a glTF inverse bind matrix, column by column).
  List<double> get inverse {
    final c = math.cos(turn), s = math.sin(turn);
    // (The turn undone, then the joint's place taken away.)
    final x = -(c * at.x + s * at.y), y = -(-s * at.x + c * at.y);
    return [c, -s, 0, 0, s, c, 0, 0, 0, 0, 1, 0, x, y, -at.z, 1];
  }
}

/// The turn of the left upper arm's joint in the bind pose (the right's
/// is the other way), radians about +Z.
const realisticBindTurn = realisticBindArm * math.pi / 180;

/// [s]'s joints as the skin is bound to them: the skeleton's own places
/// ([facetBindJoints]), the arms swung out from the shoulders.
Map<String, RealisticBindJoint> realisticBind(FacetSpec s) {
  final at = facetBindJoints(s);
  final out = <String, RealisticBindJoint>{};
  for (final j in facetJoints) {
    final side = j.endsWith('L') ? 1.0 : -1.0;
    if (!j.contains('Arm') && !j.startsWith('hand')) {
      out[j] = RealisticBindJoint(at[j]!, 0);
      continue;
    }
    final a = side * realisticBindTurn;
    final from = at['upperArm${j.substring(j.length - 1)}']!;
    final d = at[j]! - from;
    out[j] = RealisticBindJoint(
      Vector3(
        from.x + d.x * math.cos(a) - d.y * math.sin(a),
        from.y + d.x * math.sin(a) + d.y * math.cos(a),
        from.z + d.z,
      ),
      a,
    );
  }
  return out;
}

/// How far up the head from the chin (head heights) the painted lips meet.
const _mouthUp = 0.2;

/// Where a realistic body's attach points are: the same names on the
/// same joints as every character's ([facetAttachNames]), set on this
/// body's own head.
///
/// [low]: the low-poly figure's; what its hands hold goes by the hands as
/// they are drawn, blocks bigger than the measures of the body they are on.
List<AttachPoint> realisticAttachPoints(
  FacetSpec s,
  RealisticSex sex, [
  int? whole,
  Ps2Model? low,
]) {
  final at = facetBindJoints(s);
  final form = RForm.of(sex, whole);
  final head = at['head']!;
  // A place on the head as modelled, on this body's head.
  Vector3 onHead(V3 p, [double out = 0]) {
    final k = s.head.height / form.f.headH;
    return Vector3(
          (p.$1 + out * p.$1.sign) * k,
          s.chinY + (p.$2 - form.f.chinY) * k,
          p.$3 * k,
        ) -
        head;
  }

  final lobe = form.headPoint(90, 0.3).$1;
  final own = {
    'head_top': onHead((0, form.f.height, form.f.headZ)),
    'face': onHead(form.headPoint(0, 0.53).$1),
    'mouth': onHead(form.headPoint(0, _mouthUp).$1),
    'ear_L': onHead((lobe.$1, lobe.$2, form.f.headZ - 0.012), 0.004),
    'ear_R': onHead((-lobe.$1, lobe.$2, form.f.headZ - 0.012), 0.004),
  };
  return [
    for (final a in facetAttachPoints(s))
      if (low != null && a.name.startsWith('grip_'))
        AttachPoint(
          a.name,
          a.joint,
          a.offset,
          a.rotation,
          gearScale: ps2HeldScale(low, s),
        )
      else
        own[a.name] == null
            ? a
            : AttachPoint(
                a.name,
                a.joint,
                own[a.name]!,
                a.rotation,
                gearScale: a.name == 'mouth' && low != null
                    ? ps2HeldScale(low, s)
                    : a.gearScale,
                mouthBelow: a.mouthBelow,
                // (Its painted brows, a share of its head.)
                browAbove: a.browAbove == null ? null : s.head.height * 0.06,
              ),
  ];
}

// A PNG of [rgba] without its alpha (a face picture covers all of it).
Uint8List _pngRgb(Uint8List rgba, int w, int h) {
  final rgb = Uint8List(w * h * 3);
  for (var i = 0; i < w * h; i++) {
    rgb[i * 3] = rgba[i * 4];
    rgb[i * 3 + 1] = rgba[i * 4 + 1];
    rgb[i * 3 + 2] = rgba[i * 4 + 2];
  }
  return img.encodePng(
    img.Image.fromBytes(width: w, height: h, bytes: rgb.buffer, numChannels: 3),
    level: 9,
  );
}

/// Names a hand shape had in older files (as on every character).
const _oldHandNames = {'claw': 'cup'};

// The file's extras about the low-poly figure's hands, laid out as every
// character's (hand_export.dart), with the shapes to try named too.
Map<String, Object?> _lowHandsExtras(Map<String, String> held) => {
  'shapes': [
    for (final h in ps2HandShapes)
      if (!h.optional && !h.tryOut) h.name,
  ],
  'optional': [
    for (final h in ps2HandShapes)
      if (h.optional) h.name,
  ],
  'tryOuts': [
    for (final h in ps2HandShapes)
      if (h.tryOut) h.name,
  ],
  'oldNames': _oldHandNames,
  // (A hand that carries something: closed round it.)
  'default': {'L': 'open', 'R': 'open', ...held},
  for (final side in const ['L', 'R'])
    side: {
      for (final h in ps2HandShapes) h.name: 'mesh_hand_${side}_${h.name}',
      for (final old in _oldHandNames.keys) old: 'mesh_hand_${side}_$old',
    },
  'holds': {
    for (final h in ps2HandShapes)
      if (h.holds != null) h.name: h.holds,
  },
  'skin': 0,
  'hiddenSkin': 1,
  'how':
      'Show one shape per side and hide the others: a shown shape\'s mesh '
      'node visible and on skin 0 (the character\'s), a hidden one\'s '
      'node hidden (KHR_node_visibility) and on skin 1 (hiddenSkin: the '
      'same joints, the hand\'s and fore arm\'s swapped for nodes at '
      'scale 0, so it shrinks to the wrist even where visibility is not '
      'read). As written, the default shapes show. The shapes in optional '
      'are gesture hands no clip uses, and those in tryOuts are extra '
      'shapes: a game can leave them out. Each clip says the hands it is '
      'posed for in its extras.hands ({L, R}); a clip without it uses the '
      'default. The hands are never animated.',
};

/// What a realistic body's export holds.
class RealisticBodyExport {
  RealisticBodyExport(this.glb, this.json, this.body);

  /// The file.
  final Uint8List glb;

  /// Its JSON.
  final Map<String, Object?> json;

  /// What was written.
  final RealisticBody body;
}

/// [design]'s body, exported, with [clips] as its animations (baked for
/// this very body: the app's `bakeRealisticClip`). [paintedLight]: the
/// light is the painted one only, as the era did it, and the materials
/// take none of the game's. [pictures]: its pictures, if already painted
/// (for this body and stubble); [picture]: their size otherwise (1024;
/// 512 for a console of the time).
///
/// Its face is a mesh of its own (`body_face`) on the `face` material,
/// whose picture is the face at rest; with [faces] every other face
/// picture goes in too, each a named texture to put there in its place,
/// under the very names every character's export has (blink, the
/// lip-sync mouths, the named faces, every mood: [faceSets] as there),
/// then the realistic style's own eyes, mouths and speech mouths, and
/// the layers they are made of; `extras.faces` says which is which.
///
/// The keys of a move that the ones round them give back are left out
/// (clip_keys.dart); [everyKey]: all are written as baked, to check that.
/// [extras]: what the caller knows of it, into the file's own extras.
/// [clothKeys]: the skirt's keys in each of [clips] (`skirtClothKeys`), if
/// already solved.
RealisticBodyExport exportRealisticBody(
  RealisticDesign design, {
  List<FacetClip> clips = const [],
  bool faces = true,
  FaceSets faceSets = FaceSets.standard,
  bool paintedLight = true,
  int picture = 1024,
  int fine = 2,
  RealisticPictures? pictures,
  bool everyKey = false,
  bool shadow = true,
  Map<String, Object?> extras = const {},
  List<SkirtClothKeys>? clothKeys,
  Map<String, Object?> clipSet = const {},
}) {
  final body = RealisticBody.build(design);
  final s = body.spec, look = design.paintedFace;
  // The low-poly figure: one piece, one small picture.
  final low = body.ps2;
  // (Under clear plastic: the figure as it is beneath it.)
  final inside = low?.inside;
  final marks = inside == null ? null : SkinMarkPlaces.of(design, inside);
  Ps2Picture paintLow({bool openJacket = false, bool openShoe = false}) =>
      Ps2Picture.of(
        inside!,
        look,
        size: picture >= 512 ? 512 : 256,
        abs: design.shape.abs,
        tone: design.shape.tone,
        bust: design.tweaks.bust,
        marks: marks,
        openJacket: openJacket,
        openShoe: openShoe,
      );
  final lowPicture = low == null ? null : paintLow();
  final sided = lowPicture?.right != null;
  final pics = low != null
      ? null
      : pictures != null &&
            pictures.sex == design.sex &&
            pictures.stubble == design.stubble &&
            pictures.face == design.face
      ? pictures
      : RealisticPictures.paint(
          design.sex,
          size: picture,
          fine: fine,
          stubble: design.stubble,
          face: design.face,
        );
  final held = low == null ? const <String, String>{} : design.heldHands;
  final bind = realisticBind(s);
  final bin = RBin();
  final images = [
    if (lowPicture != null)
      {
        'name': 'body',
        'mimeType': 'image/png',
        'bufferView': bin.image(
          _pngRgb(lowPicture.whole, lowPicture.width, lowPicture.size),
        ),
      },
    if (pics != null)
      {
        'name': 'skin',
        'mimeType': 'image/png',
        'bufferView': bin.image(rPng(pics.skin, pics.size, pics.size)),
      },
    if (pics != null && body.worn.isNotEmpty)
      {
        'name': 'under',
        'mimeType': 'image/png',
        'bufferView': bin.image(rPng(pics.under, pics.size, pics.size)),
      },
  ];
  Map<String, Object?> material(String name, int texture, {bool cut = false}) =>
      {
        'name': name,
        'pbrMetallicRoughness': {
          'baseColorFactor': [1, 1, 1, 1],
          'baseColorTexture': {'index': texture},
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        if (cut) ...{'alphaMode': 'MASK', 'alphaCutoff': 0.5},
        if (paintedLight)
          'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      };
  // (Clear plastic: its picture's alpha is how much of it shows.)
  Map<String, Object?> clearFilm(Map<String, Object?> made) => made
    ..remove('alphaCutoff')
    ..['alphaMode'] = 'BLEND'
    ..['extras'] = {
      'clear': {
        'kind': 'plastic',
        'tint': 1.0,
        'cover': 1.0,
        'edge': 0.0,
        'shine': 0.5,
      },
    };
  // ---- the face's pictures: the face at rest, then every other, each
  // its own image and texture (ones that come out the same share one).
  final painter = RFacePainter.of(look, design.sex);
  // (The low-poly figure's are the same faces, laid round its own head
  // as its picture is: a small piece of it.)
  final laid = low == null
      ? null
      : Ps2FacePictures.of(low, look, size: lowPicture!.size, marks: marks);
  final side = laid?.side ?? RFacePainter.size;
  final faceTextures = <String, int>{};
  final moodSet = faces ? moodFaceSet(faceSets) : null;
  {
    final seen = <Uint8List, int>{};
    final list = faces
        ? realisticFaceList(faceSets, moodSet, design.sex, design.face.eyesMove)
        : [('face_neutral', RFaceParts.rest)];
    for (final (name, parts) in list) {
      final px = painter.picture(parts);
      faceTextures[name] = seen.putIfAbsent(px, () {
        images.add({
          'name': name,
          'mimeType': 'image/png',
          'bufferView': bin.image(_pngRgb(laid?.picture(px) ?? px, side, side)),
        });
        return images.length - 1;
      });
    }
  }
  // The layers the pictures are made of (for a game that lays any eyes
  // with any mouth itself), in this face's own colours.
  final layers = <String, int>{};
  if (faces) {
    void layer(String name, Uint8List px, int w) {
      images.add({
        'name': name,
        'mimeType': 'image/png',
        'bufferView': bin.image(rPng(px, w, w)),
      });
      layers[name] = images.length - 1;
    }

    Uint8List tile(Uint8List px) => laid?.layer(px) ?? px;
    Uint8List tiles(Uint8List px) => laid?.atlas(px) ?? px;
    layer('layer_bare', laid?.picture(painter.bare) ?? painter.bare, side);
    layer('layer_brows', tile(painter.browsLayer), side);
    final over = painter.overLayer;
    if (over != null) layer('layer_over', tile(over), side);
    layer('atlas_eyes', tiles(painter.atlas()), side * 4);
    if (design.face.eyesMove) {
      layer('atlas_eyes_more', tiles(painter.atlas(more: true)), side * 4);
    }
    for (final (name, set) in const [
      ('mouths', RMouthSet.mouths),
      ('en', RMouthSet.en),
      ('ja', RMouthSet.ja),
    ]) {
      layer('atlas_$name', tiles(painter.atlas(mouths: set)), side * 4);
    }
  }
  final faceMaterial = body.worn.isNotEmpty ? 2 : 1;
  final materials = [
    if (low != null) ...[
      material('body', 0),
      material('face', faceTextures['face_neutral']!),
    ],
    if (low == null) ...[
      material('skin', 0),
      if (body.worn.isNotEmpty) material('under', 1, cut: true),
      material('face', faceTextures['face_neutral']!),
    ],
  ];
  final gearMaterial = <RPage, int>{};
  if (design.face.glasses && low == null) {
    gearMaterial[RPage.glasses] = materials.length;
    images.add({
      'name': 'glasses',
      'mimeType': 'image/png',
      'bufferView': bin.image(
        rPng(
          RFacePainter.glassesPicture,
          RFacePainter.glassesSize,
          RFacePainter.glassesSize,
        ),
      ),
    });
    materials.add({
      ...material('glasses', images.length - 1),
      'alphaMode': 'MASK',
      'alphaCutoff': 0.4,
      'doubleSided': true,
    });
  }

  // What is worn in the accessory slots: each its own picture and
  // material.
  final accessoryMaterial = <RPart, int>{};
  for (final a in body.accessories) {
    accessoryMaterial[a.part] = materials.length;
    images.add({
      'name': 'accessory_${a.part.name.substring(5)}',
      'mimeType': 'image/png',
      'bufferView': bin.image(rPng(a.picture, a.width, a.height)),
    });
    materials.add({
      ...material('accessory_${a.part.name.substring(5)}', images.length - 1),
      'alphaMode': 'MASK',
      'alphaCutoff': 0.4,
      'doubleSided': true,
    });
  }

  // The skirt: a picture and a material of its own.
  final skirt = body.skirt;
  final skirtMaterial = materials.length;
  if (skirt != null) {
    final picture = body.skirtPicture;
    final open = picture == null && (skirt.part.paint as LowSkirtPaint).open;
    final film = picture == null && (skirt.part.paint as LowSkirtPaint).clear;
    final p = picture == null
        ? LowSkirtPicture.of(low!, skirt, look, size: lowPicture!.size)
        : LowPanelPicture.skirt(
            skirt,
            picture,
            size: lowPicture!.size * 2,
            color:
                design.colors[ColorChannel.bottom] ??
                skirt.part.own[ColorChannel.bottom],
          );
    images.add({
      'name': 'skirt',
      'mimeType': 'image/png',
      'bufferView': bin.image(
        open || film
            ? rPng(p.rgba, p.width, p.height)
            : _pngRgb(p.rgba, p.width, p.height),
      ),
    });
    materials.add(
      film
          ? clearFilm(material('skirt', images.length - 1))
          : material('skirt', images.length - 1, cut: open),
    );
  }

  // Trousers in a picture of the design's own: a picture and a material.
  final panel = body.trousers;
  final panelMaterial = materials.length;
  if (panel != null) {
    final on = low!.wear.at(PartSlot.bottom)!;
    final p = LowPanelPicture.of(
      low,
      body.panelPicture!,
      size: lowPicture!.size * 2,
      color: design.colors[ColorChannel.bottom] ?? on.own[ColorChannel.bottom],
    );
    images.add({
      'name': 'bottom',
      'mimeType': 'image/png',
      'bufferView': bin.image(_pngRgb(p.rgba, p.size, p.size)),
    });
    materials.add(material('bottom', images.length - 1));
  }

  // A top in a picture: the same. (Where it has no cloth the figure's own
  // paint shows through.)
  final topPiece = body.topPiece;
  final topMaterial = materials.length;
  if (topPiece != null) {
    final on = low!.wear.at(PartSlot.top)!;
    final p = lowTopPicture(
      low,
      LowTopStrip.of(body.topPicture!),
      (low.top.shape?.gap ?? const []).isEmpty
          ? lowPicture!
          : paintLow(openJacket: true),
      size: lowPicture!.size * 2,
      color: design.colors[ColorChannel.top] ?? on.own[ColorChannel.top],
    );
    images.add({
      'name': 'top',
      'mimeType': 'image/png',
      'bufferView': bin.image(_pngRgb(p.rgba, p.size, p.size)),
    });
    materials.add(material('top', images.length - 1));
  }

  // Shoes in a picture: the same (where it has no shoe, the foot).
  final shoePiece = body.shoePiece;
  final shoeMaterial = materials.length;
  if (shoePiece != null) {
    final on = low!.wear.at(PartSlot.shoes)!;
    final p = lowShoePicture(
      low,
      LowShoeStrip.of(body.shoePicture!),
      paintLow(openShoe: true),
      size: lowPicture!.size,
      color: design.colors[ColorChannel.shoe] ?? on.own[ColorChannel.shoe],
    );
    images.add({
      'name': 'shoes',
      'mimeType': 'image/png',
      'bufferView': bin.image(_pngRgb(p.rgba, p.size, p.size)),
    });
    materials.add(material('shoes', images.length - 1));
  }

  // The clear plastic it has on: a picture and a material of its own.
  final filmMaterial = materials.length;
  if (body.film != null) {
    final size = lowPicture!.size;
    images.add({
      'name': 'film',
      'mimeType': 'image/png',
      'bufferView': bin.image(
        rPng(lowFilmPicture(low!, design.face, size), size, size),
      ),
    });
    materials.add(
      clearFilm(material('film', images.length - 1))..['doubleSided'] = true,
    );
  }

  // The hair and the hat: each a picture and a material of its own.
  final headMaterial = <RPart, int>{};
  for (final p in body.headgear) {
    var on = 0;
    if (p.page == RPage.gear) {
      // (All of it on one, but for what would lie over something there.)
      int at(RPart p) =>
          low!.gearPages.indexWhere((l) => l.any((s) => s.name == p.slot));
      on = at(p);
      final first = headMaterial.keys.where(
        (o) => o.page == p.page && at(o) == on,
      );
      if (first.isNotEmpty) {
        headMaterial[p] = headMaterial[first.first]!;
        continue;
      }
    }
    final pic = LowHeadPicture.of(low!, p.page, look, gear: on);
    final called = p.page == RPage.gear
        ? 'gear${on == 0 ? '' : '${on + 1}'}'
        : p.name;
    final glass = p.page == RPage.frame || p.page == RPage.lens;
    // (Glasses and a beard: small, a quarter of the figure's picture.)
    final size = lowPicture!.size ~/ (glass || p.page == RPage.beard ? 2 : 1);
    headMaterial[p] = materials.length;
    if (p.page != RPage.lens) {
      images.add({
        'name': called,
        'mimeType': 'image/png',
        'bufferView': bin.image(
          pic.open
              ? rPng(pic.at(size), size, size)
              : _pngRgb(pic.at(size), size, size),
        ),
      });
    }
    final made = material(called, images.length - 1, cut: pic.open);
    // (A beard: where its far edge stands off the chin its inside is seen,
    // not what is behind the character.)
    if (glass || p.page == RPage.gear || p.page == RPage.beard) {
      made['doubleSided'] = true;
    }
    if (pic.film) clearFilm(made)['doubleSided'] = true;
    if (pic.cover < 1) {
      (made['pbrMetallicRoughness']! as Map)['baseColorFactor'] = [
        1, 1, 1, pic.cover, //
      ];
      made['alphaMode'] = 'BLEND';
      made['extras'] = {
        'clear': {
          'kind': p.page == RPage.lens ? 'glass' : 'plastic',
          'tint': 0.95,
          'cover': p.page == RPage.lens
              ? pic.cover * pic.cover * 0.85
              : pic.cover * 0.5,
          'edge': 0.05,
          'shine': 0.3,
        },
      };
    }
    materials.add(made);
  }

  // ---- the skeleton: node 0 the figure, then the 17 joints in the
  // skeleton's order.
  final at = facetBindJoints(s);
  final nodes = <Map<String, Object?>>[
    {
      'name': design.name,
      'children': <int>[1 + facetJoints.indexOf('hips')],
    },
  ];
  final nodeOf = <String, int>{};
  List<double> v3(Vector3 v) => [v.x, v.y, v.z];
  for (final j in facetJoints) {
    final up = _parents[j];
    nodeOf[j] = nodes.length;
    final turn = up != null && bind[j]!.turn != bind[up]!.turn
        ? bind[j]!.turn - bind[up]!.turn
        : 0.0;
    nodes.add({
      'name': j,
      'translation': v3(up == null ? at[j]! : at[j]! - at[up]!),
      // (The bind pose: the arms out in an A.)
      if (turn != 0) 'rotation': [0, 0, math.sin(turn / 2), math.cos(turn / 2)],
    });
  }
  for (final j in facetJoints) {
    final up = _parents[j];
    if (up == null) continue;
    ((nodes[nodeOf[up]!]['children'] ??= <int>[]) as List<int>).add(nodeOf[j]!);
  }
  // The bends (`legBends`): each at its limb's joint, turned part of the
  // way it turns, so a knee or an elbow bends round.
  final bendNodes = <int>[];
  for (final b in legBends) {
    final child = facetJoints[b.child], up = facetJoints[b.parent];
    final turn = (bind[child]!.turn - bind[up]!.turn) * b.fraction;
    bendNodes.add(nodes.length);
    nodes.add({
      'name': b.name,
      'translation': v3(at[child]! - at[up]!),
      if (turn != 0) 'rotation': [0, 0, math.sin(turn / 2), math.cos(turn / 2)],
      'extras': {'legBend': true},
    });
    ((nodes[nodeOf[up]!]['children'] ??= <int>[]) as List<int>).add(
      bendNodes.last,
    );
  }
  // The skirt's cloth bones, after the bends (`cloth.dart`).
  final clothNodes = <int>[];
  if (skirt != null) {
    final names = skirt.rig.extraNames, rest = skirt.rig.extraBind;
    final here = {...nodeOf};
    for (var i = legBends.length; i < names.length; i++) {
      final up = skirt.rig.extraParents[i];
      final k = names.indexOf(up);
      here[names[i]] = nodes.length;
      clothNodes.add(nodes.length);
      nodes.add({
        'name': names[i],
        'translation': v3(rest[i] - (k < 0 ? at[up]! : rest[k])),
        'extras': {'cloth': true},
      });
      ((nodes[here[up]!]['children'] ??= <int>[]) as List<int>).add(
        clothNodes.last,
      );
    }
  }
  final inverse = bin.floats(
    [
      for (final j in facetJoints) ...bind[j]!.inverse,
      for (final b in legBends) ...realisticBendInverse(s, b).storage,
      if (skirt != null)
        for (final v in skirt.rig.extraBind.skip(legBends.length))
          ...Matrix4.translation(-v).storage,
    ],
    'MAT4',
    target: null,
  );

  // ---- the pieces
  final meshes = <Map<String, Object?>>[];
  final triangles = <String, int>{};
  var vertices = 0;
  var lo = Vector3(1e9, 1e9, 1e9), hi = Vector3(-1e9, -1e9, -1e9);
  // The low-poly figure's hands: every shape a piece of its own on each
  // side (`ps2_hands.dart`), the open ones shown, the others hidden, as
  // on every character (hand_export.dart; EXPORTS.md, Hands).
  final hands = inside?.handParts(s, sided: sided) ?? const [];
  final handOf = {for (final h in hands) h.part: h};
  var shownTriangles = 0;
  // The skin's joints some corner follows (a bend none does has no keys).
  final followed = <int>{};
  for (final p in [
    if (low != null) ...[
      inside!.part(
        s,
        hands: false,
        face: false,
        trousers: panel == null,
        top: topPiece == null,
        shoes: shoePiece == null,
        sided: sided,
        shape: design.shape,
        tweaks: design.tweaks,
      ),
      low.facePart(s, shape: design.shape, tweaks: design.tweaks),
    ] else
      ...body.parts,
    ?body.film,
    ?skirt?.mesh,
    ?panel,
    ?topPiece,
    ?shoePiece,
    ...body.headgear,
    for (final h in hands) h.part,
  ]) {
    if (p.triangles == 0) continue;
    final hand = handOf[p];
    final hidden =
        hand != null && hand.shape.name != (held[hand.side] ?? 'open');
    for (var i = 0; i < p.count && !hidden; i++) {
      final v = Vector3(p.pos[i * 3], p.pos[i * 3 + 1], p.pos[i * 3 + 2]);
      lo = Vector3(
        math.min(lo.x, v.x),
        math.min(lo.y, v.y),
        math.min(lo.z, v.z),
      );
      hi = Vector3(
        math.max(hi.x, v.x),
        math.max(hi.y, v.y),
        math.max(hi.z, v.z),
      );
    }
    final worn = p.page == RPage.under;
    final skin = p.page == RPage.skirt
        ? (
            joints: Uint16List.fromList(p.joints),
            weights: Float32List.fromList(p.weights),
          )
        : realisticBentSkin(p.joints, p.weights);
    followed.addFollowed(skin.joints, skin.weights);
    meshes.add({
      'name': p.name,
      'primitives': [
        {
          'attributes': {
            'POSITION': bin.floats(p.pos, 'VEC3', bounds: true),
            'NORMAL': bin.floats(p.nor, 'VEC3'),
            'TEXCOORD_0': bin.floats(p.uv, 'VEC2'),
            'JOINTS_0': bin.shorts(skin.joints, 'VEC4', target: 34962),
            'WEIGHTS_0': bin.floats(skin.weights, 'VEC4'),
          },
          'indices': bin.shorts(p.idx, 'SCALAR', target: 34963),
          'material': switch (p.page) {
            RPage.face => faceMaterial,
            RPage.glasses => gearMaterial[p.page]!,
            RPage.accessory => accessoryMaterial[p]!,
            RPage.under => 1,
            RPage.skirt => skirtMaterial,
            RPage.panel => panelMaterial,
            RPage.top => topMaterial,
            RPage.shoe => shoeMaterial,
            RPage.film => filmMaterial,
            RPage.hair ||
            RPage.beard ||
            RPage.hat ||
            RPage.frame ||
            RPage.lens ||
            RPage.gear => headMaterial[p]!,
            RPage.skin => 0,
          },
        },
      ],
    });
    final wear = worn
        ? body.worn.firstWhere((w) => 'wear_${w.id}' == p.name)
        : null;
    final gear = p.page == RPage.glasses;
    final acc = p.page == RPage.accessory
        ? body.accessories.firstWhere((a) => identical(a.part, p))
        : null;
    nodes.add({
      'name': p.name,
      'mesh': meshes.length - 1,
      // (A hidden hand shape: on the hidden hands' skin.)
      'skin': hidden ? 1 : 0,
      if (hidden)
        'extensions': {
          'KHR_node_visibility': {'visible': false},
        },
      'extras': {
        if (p.zone != null) 'zone': p.zone,
        if (hand != null) ...{
          'part': 'hand',
          'hand': hand.side,
          'handShape': hand.shape.name,
          if (hand.shape.optional) 'optional': true,
          if (hand.shape.tryOut) 'tryOut': true,
          if (hidden) 'visible': false,
        },
        // (The glasses: a piece of their own, to hide or swap.)
        if (gear) ...{'gear': p.page.name, 'slot': p.slot, 'depthBias': 0.03},
        // (A skirt: a piece of its own, to hide or swap.)
        if (p.page == RPage.skirt) ...{
          'wear': skirt!.part.id,
          'slot': p.slot,
          'label': skirt.part.label,
          'hangs': true,
          if (body.skirtPicture != null) 'template': 'skirt',
        },
        // (Trousers in a picture of their own: put another picture laid out
        // as `template` on them to change them.)
        if (p.page == RPage.panel) ...{
          'wear': low!.wear.bottom.id,
          'slot': p.slot,
          'label': low.wear.bottom.label,
          'template': 'trousers',
        },
        // (Clear plastic over what is worn: a piece of its own, to hide.)
        if (p.page == RPage.film) ...{
          'wear': low!.wear.parts[PartSlot.values.byName(p.slot!)]!.id,
          'slot': p.slot,
          'label': low.wear.parts[PartSlot.values.byName(p.slot!)]!.label,
          'clear': true,
          'depthBias': 0.01,
        },
        if (p.page == RPage.top) ...{
          'wear': low!.wear.top.id,
          'slot': p.slot,
          'label': low.wear.top.label,
          'template': 'top',
        },
        if (p.page == RPage.shoe) ...{
          'wear': low!.wear.shoes.id,
          'slot': p.slot,
          'label': low.wear.shoes.label,
          'template': LowShoeStrip.of(body.shoePicture!).scale == 1
              ? 'shoe'
              : 'boot',
        },
        // (Hair and a hat: the same.)
        if (headMaterial.containsKey(p)) ...{
          'wear': low!.wear.at(PartSlot.values.byName(p.slot!))!.id,
          'slot': p.slot,
          'label': low.wear.at(PartSlot.values.byName(p.slot!))!.label,
          'depthBias': switch (p.page) {
            RPage.hat => 0.03,
            // (On the hair or the hat; else the hair falls over the arms.)
            RPage.frame => low.glasses!.up ? 0.034 : 0.02,
            RPage.lens => low.glasses!.up ? 0.032 : 0.018,
            _ => 0.02,
          },
        },
        // (An accessory: a piece of its own, to hide or swap.)
        if (acc != null) ...{
          'accessory': acc.id,
          'slot': acc.slot,
          'label': acc.label,
          if (acc.covers.isNotEmpty) 'covers': acc.covers,
          'depthBias': 0.03,
        },
        if (wear != null) ...{
          'wear': wear.id,
          'slot': wear.slot,
          'label': wear.label,
          'covers': wear.zones,
          // (Drawn after the skin it lies on, where triangles are
          // sorted and not depth-tested.)
          'depthBias': 0.02,
        },
      },
    });
    (nodes[0]['children']! as List<int>).add(nodes.length - 1);
    triangles[p.name] = p.triangles;
    if (!hidden) {
      shownTriangles += p.triangles;
      vertices += p.count;
    }
    // (A shape's old name: a hidden node of its own on the same mesh.)
    if (hand != null) {
      for (final old in _oldHandNames.entries) {
        if (old.value != hand.shape.name) continue;
        nodes.add({
          'name': 'mesh_hand_${hand.side}_${old.key}',
          'mesh': meshes.length - 1,
          'skin': 1,
          'extensions': {
            'KHR_node_visibility': {'visible': false},
          },
          'extras': {
            'part': 'hand',
            'hand': hand.side,
            'handShape': old.key,
            'oldNameOf': old.value,
            'visible': false,
          },
        });
        (nodes[0]['children']! as List<int>).add(nodes.length - 1);
      }
    }
  }

  // ---- the hidden hands' skin: the figure's own, with each hand's and
  // fore arm's joint swapped for a node at scale 0 at the wrist, so a
  // hidden shape shrinks to the wrist point even where visibility is
  // not read (as on every character).
  final hiddenJoints = [for (final j in facetJoints) nodeOf[j]!];
  final hiddenInverse = [for (final j in facetJoints) ...bind[j]!.inverse];
  if (hands.isNotEmpty) {
    for (final side in const ['L', 'R']) {
      final hand = 'hand$side', arm = 'lowerArm$side';
      final wrist = bind[hand]!.at;
      for (final (name, up, p) in [
        ('${hand}_hidden', hand, Vector3.zero()),
        ('${arm}_hidden', arm, at[hand]! - at[arm]!),
      ]) {
        nodes.add({
          'name': name,
          'translation': v3(p),
          'scale': [0.0, 0.0, 0.0],
          'extras': {'hiddenHands': side, 'wrist': v3(wrist)},
        });
        ((nodes[nodeOf[up]!]['children'] ??= <int>[]) as List<int>).add(
          nodes.length - 1,
        );
        final k = facetJoints.indexOf(up);
        hiddenJoints[k] = nodes.length - 1;
        hiddenInverse.setRange(k * 16, k * 16 + 16, [
          1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, //
          -wrist.x, -wrist.y, -wrist.z, 1,
        ]);
      }
    }
  }

  // ---- attach points: empty nodes on the joints.
  final animated = {...nodeOf};
  for (final a in realisticAttachPoints(
    s,
    design.sex,
    design.face.outline,
    low,
  )) {
    animated[a.name] = nodes.length;
    final q = a.rotation;
    nodes.add({
      'name': a.name,
      'translation': v3(a.offset),
      if (q.w < 1 - 1e-9) 'rotation': [q.x, q.y, q.z, q.w],
      'extras': {
        'attach': a.name,
        'gearScale': ?a.gearScale,
        if (a.name == 'mouth') 'face': mouthHoldFace,
        'mouthBelow': ?a.mouthBelow,
        'browAbove': ?a.browAbove,
      },
    });
    ((nodes[nodeOf[a.joint]!]['children'] ??= <int>[]) as List<int>).add(
      nodes.length - 1,
    );
  }

  // The two things carried in both arms, where a clip has them
  // (facetCarriedNodes): on the hips, at rest where its first key is.
  for (final name in facetCarriedNodes) {
    final first = clips
        .where((c) => c.attachTranslations.containsKey(name))
        .firstOrNull;
    if (first == null) continue;
    animated[name] = nodes.length;
    nodes.add({
      'name': name,
      'translation': [...first.attachTranslations[name]!.take(3)],
      'rotation': [...first.attachRotations[name]!.take(4)],
      'extras': {'carried': name, 'keyed': true},
    });
    ((nodes[nodeOf['hips']!]['children'] ??= <int>[]) as List<int>).add(
      nodes.length - 1,
    );
  }

  // ---- the moves
  final animations = <Map<String, Object?>>[];
  final keys = ClipKeys(bin, everyKey: everyKey);
  // (Which of them put an arm through its beard: EXPORTS.md, Fit markers.)
  final beardFit = clips.isEmpty
      ? null
      : BeardFit.of(body, [
          for (final h in hands)
            if (h.shape.name == 'open') h.part,
        ]);
  final clipExtras = {
    for (final c in clips)
      c.name: {
        ...c.extras,
        if (beardFit != null) 'beardFit': beardFit.measure(c),
      },
  };
  for (final c in clips) {
    final samplers = <Map<String, Object?>>[];
    final channels = <Map<String, Object?>>[];
    void channel(
      int node,
      String path,
      List<double> v,
      String type, {
      bool exact = false,
    }) {
      samplers.add(keys.sampler(c.times, v, type, exact: exact));
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': node, 'path': path},
      });
    }

    channel(nodeOf['hips']!, 'translation', c.hips, 'VEC3');
    for (final j in facetJoints) {
      channel(
        nodeOf[j]!,
        'rotation',
        c.rotations[j]!,
        'VEC4',
        exact: exactTurns.contains(j),
      );
    }
    for (final (i, b) in legBends.indexed) {
      if (!everyKey && !followed.contains(facetJoints.length + i)) continue;
      final q = c.rotations[facetJoints[b.child]]!;
      final v = <double>[];
      for (var k = 0; k < q.length; k += 4) {
        final t = realisticBendTurn(
          Quaternion(q[k], q[k + 1], q[k + 2], q[k + 3]),
          b.fraction,
        );
        // (the shorter way from the key before)
        final n = v.length;
        final back =
            n > 0 &&
            v[n - 4] * t.x + v[n - 3] * t.y + v[n - 2] * t.z + v[n - 1] * t.w <
                0;
        v.addAll(back ? [-t.x, -t.y, -t.z, -t.w] : [t.x, t.y, t.z, t.w]);
      }
      channel(bendNodes[i], 'rotation', v, 'VEC4');
    }
    if (skirt != null) {
      final (turns, places) =
          clothKeys?[animations.length] ?? skirtClothKeys(skirt, c);
      for (final (i, node) in clothNodes.indexed) {
        channel(node, 'rotation', turns[i], 'VEC4');
        channel(node, 'translation', places[i], 'VEC3');
      }
    }
    for (final e in c.scales.entries) {
      channel(nodeOf[e.key]!, 'scale', e.value, 'VEC3');
    }
    for (final e in c.attachRotations.entries) {
      final n = animated[e.key];
      if (n != null) channel(n, 'rotation', e.value, 'VEC4');
    }
    for (final e in c.attachTranslations.entries) {
      final n = animated[e.key];
      if (n != null) channel(n, 'translation', e.value, 'VEC3');
    }
    keys.end();
    animations.add({
      'name': c.name,
      'samplers': samplers,
      'channels': channels,
      'extras': clipExtras[c.name],
    });
  }

  double r(double v) => (v * 10000).round() / 10000;
  final json = <String, Object?>{
    'asset': {'version': '2.0', 'generator': 'character_kit realistic body'},
    if (paintedLight || hands.isNotEmpty)
      'extensionsUsed': [
        if (paintedLight) 'KHR_materials_unlit',
        if (hands.isNotEmpty) 'KHR_node_visibility',
      ],
    'scene': 0,
    'scenes': [
      {
        'name': design.name,
        'nodes': [0],
      },
    ],
    'nodes': nodes,
    'meshes': meshes,
    'skins': [
      {
        'name': design.name,
        'joints': [
          for (final j in facetJoints) nodeOf[j]!,
          ...bendNodes,
          ...clothNodes,
        ],
        'skeleton': nodeOf['hips']!,
        'inverseBindMatrices': inverse,
      },
      if (hands.isNotEmpty)
        {
          'name': '${design.name}_hiddenHands',
          'joints': hiddenJoints,
          'skeleton': nodeOf['hips']!,
          'inverseBindMatrices': bin.floats(
            hiddenInverse,
            'MAT4',
            target: null,
          ),
        },
    ],
    'materials': materials,
    'textures': [
      for (var i = 0; i < images.length; i++)
        {'source': i, 'sampler': 0, 'name': images[i]['name']},
    ],
    'samplers': [
      {'magFilter': 9729, 'minFilter': 9987, 'wrapS': 33071, 'wrapT': 33071},
    ],
    'images': images,
    if (animations.isNotEmpty) 'animations': animations,
    'accessors': bin.accessors,
    'bufferViews': bin.views,
    'extras': {
      'character': design.name,
      'kind': 'character',
      'style': 'realistic',
      'model': RealisticDesign.model,
      // The low-poly figure: its clothes are its skin (one mesh,
      // `body`, on one picture, `body`), its hands mittens.
      if (low != null && lowPicture != null) ...{
        'look': 'lowPoly',
        'outfit': low.outfit.name,
        // What it has on: a part to a slot (the base set's slot names),
        // each with its colours by channel ('#RRGGBB').
        'clothes': [
          for (final p in low.wear.parts.values)
            {
              'slot': p.slot.name,
              'id': p.id,
              'label': p.label,
              // (Under a loose sleeve or a long top: worn, but not in
              // the file.)
              if (p.slot == PartSlot.wrists &&
                      p.cut is! LowGloveCut &&
                      low.top.coversWrists ||
                  p.slot == PartSlot.waist && !low.gear.containsKey(p.slot))
                'covered': true,
              'colors': {
                for (final ch in p.channels) ch: _hex(low.wear.colorOf(p, ch)),
              },
            },
        ],
        'handStyle': 'mitten',
        // The marks painted on its skin, each with its place at rest.
        if (marks != null) 'skinMarks': marks.extras(),
        'hands': _lowHandsExtras(held),
        'texture': {
          'material': 'body',
          'size': [lowPicture.width, lowPicture.size],
          // (The right arm, leg and hand have the same pieces, this far
          // to the right: a mark on one of them is on that one alone.)
          if (sided) 'rightSide': lowPicture.size,
          // Where each part is in the picture (x, y, width, height, in
          // texels): the face is the middle of `head`.
          'pieces': {
            for (final sh in [...low.sheets, ...low.handPaint])
              if (!sh.twin)
                sh.name: [
                  for (final v in [sh.rect.x, sh.rect.y, sh.rect.w, sh.rect.h])
                    (v * lowPicture.size / PAtlas.size).round(),
                ],
          },
        },
      },
      'body': design.sex.name,
      // What it carries: each a .glb of its own (the Weapon Creator's), to
      // hang on the attach node named, scaled by that node's `gearScale`.
      if (design.emptyHanded != design)
        'carried': {
          for (final (slot, on, w) in [
            ('rightHand', 'grip_R', design.rightHand),
            ('leftArm', 'shield_L', design.leftArm),
            ('leftHand', 'grip_L', design.leftHand),
          ])
            if (w != null)
              slot: {
                'attach': on,
                'gear': gearName(w),
                'type': w.type,
                'weaponKind': w.weaponTypeOf?.kind.name,
                'hand': ?held[on.substring(5)],
              },
        },
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'height': r(hi.y - lo.y),
      'min': [r(lo.x), r(lo.y), r(lo.z)],
      'max': [r(hi.x), r(hi.y), r(hi.z)],
      'hipsY': r(s.hipsY),
      // (What is shown: the hidden hand shapes are not counted.)
      'triangles': shownTriangles,
      'vertices': vertices,
      'pieces': triangles,
      'joints': facetJoints,
      // (What the body is meant for, which moves its clothes do not suit,
      // and which put an arm through the beard it wears: EXPORTS.md, Fit
      // markers.)
      if ({
            bodyUseProfile: ?bodyUseExtras(design.toJson()),
            clothesFitProfile: ?clothesFitExtras(
              design.wear?.parts.values ?? const [],
              design.sex.name,
              [for (final c in clips) c.name],
            ),
            if (beardFit != null)
              beardFitProfile: BeardFit.fileExtras(
                body.ps2!.wear.at(PartSlot.beard)!.id,
                {
                  for (final e in clipExtras.entries)
                    e.key: e.value['beardFit']! as Map<String, Object?>,
                },
              ),
          }
          case final Map<String, Object?> fits when fits.isNotEmpty)
        'fitMarkers': fits,
      'legBends': {
        ...facetBendExtras,
        'keyed': [
          for (final (i, b) in legBends.indexed)
            if (followed.contains(facetJoints.length + i)) b.name,
        ],
        'how':
            'At the followed joint, a child of the parent, turned that '
            'fraction of the followed joint\'s own turn (slerp from none). '
            'Those in keyed have keys in every clip; no skin in this file '
            'follows the others, so they have none.',
      },
      // The skirt's chains, what they keep out of, how a turn lifts them.
      if (skirt != null) 'cloth': skirt.extras,
      ...extras,
      // How the skin is bound: the arms held out from straight down by
      // this many degrees (the joints rest so; a move's rotations are
      // from straight down, as on every character).
      'bindPose': {'arms': 'A', 'degrees': realisticBindArm},
      // The skin's zones (each the mesh `body_<zone>`): a game hides the
      // ones a garment covers.
      'bodyZones': body.zones,
      // What it wears: each a mesh of its own (`wear_<id>`), on the
      // `under` picture, to hide or swap.
      'wear': [
        for (final w in body.worn)
          {
            'id': w.id,
            'node': 'wear_${w.id}',
            'slot': w.slot,
            'label': w.label,
            'covers': w.zones,
          },
      ],
      // The face: the mesh `body_face` on the `face` material; put
      // another of the face pictures on it to change the expression.
      'faceMaterial': 'face',
      'faces': {
        if (moodSet != null)
          ...facetFacesExtras(
            faceTextures,
            side,
            moodSet,
            faceSets,
            design.name,
          )
        else ...{
          'material': 'face',
          'default': 'face_neutral',
          'size': [side, side],
          'textures': faceTextures,
        },
        'node': 'body_face',
        // The whole head the face starts from, and how old it looks
        // (young, adult, older, elderly: a marker for a game).
        if (design.face.head != null)
          'head': {
            'index': design.face.head,
            'age': RFaceArt.headAges[design.face.head!].name,
          },
        if (moodSet != null) ...{
          ...realisticFaceSetsJson(design.sex, design.face.eyesMove),
          // The pictures' layers, each laid out as the face's picture
          // is: `bare` (the face with no eyes, mouth or brows), an eyes
          // tile, a mouth tile, `brows`, then `over` (what is worn on
          // it). The atlases are 4 x 4 tiles of the face's size, in the
          // order of `eyes`, `mouths` and `speech` (`atlas_eyes_more`:
          // the eyes after the 16, of a face that has them).
          'layers': {
            'order': ['bare', 'mouth', 'eyes', 'brows', 'over'],
            'tile': [side, side],
            'textures': layers,
          },
        },
      },
      'attachPoints': facetAttachNames,
      'textureSize': lowPicture?.width ?? pics!.size,
      'paintedLight': paintedLight,
      'animationFps': 30,
      if (clips.isNotEmpty) 'clips': clipExtras,
      if (clipSet.isNotEmpty) 'clipSet': clipSet,
      'design': design.toJson(),
    },
  };
  while (bin.bytes.length % 4 != 0) {
    bin.bytes.addByte(0);
  }
  final data = bin.bytes.toBytes();
  json['buffers'] = [
    {'byteLength': data.length},
  ];
  final text = utf8.encode(jsonEncode(json)).toList();
  while (text.length % 4 != 0) {
    text.add(0x20);
  }
  final total = 12 + 8 + text.length + 8 + data.length;
  final out = BytesBuilder();
  void u32(int v) => out.add(
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List(),
  );
  u32(0x46546C67);
  u32(2);
  u32(total);
  u32(text.length);
  u32(0x4E4F534A);
  out.add(text);
  u32(data.length);
  u32(0x004E4942);
  out.add(data);
  if (!shadow) return RealisticBodyExport(out.toBytes(), json, body);
  // (The shadow it stands in, hidden: EXPORTS.md, Shadows under what
  // moves.)
  final file = withPersonShadow(out.toBytes());
  return RealisticBodyExport(file, glbJson(file)!, body);
}

/// The design a realistic body's .glb was made from (its extras), or
/// null if [glb] is not one.
RealisticDesign? realisticGlbDesign(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  if (glb.length < 20 || d.getUint32(0, Endian.little) != 0x46546C67) {
    return null;
  }
  final len = d.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + len)));
  final extras = j is Map ? j['extras'] : null;
  final design = extras is Map ? extras['design'] : null;
  if (!RealisticDesign.isRealistic(design)) return null;
  return RealisticDesign.fromJson((design as Map).cast<String, Object?>());
}

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
