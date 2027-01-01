// Every face in the export: a character's .glb carries its neutral face
// on the face material and every other face picture (blink, the lip-sync
// mouths, the named faces, every mood) as named textures, listed in the
// file's extras.faces. Read back from the file and checked picture by
// picture against the painted faces, on every body (and its sizes'
// ends), every look and cast characters with different faces.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// The .glb's JSON and binary chunk.
(Map<String, Object?>, Uint8List) _chunks(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final jsonLen = bd.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(glb.sublist(20, 20 + jsonLen)),
  ) as Map<String, Object?>;
  final o = 20 + jsonLen;
  final binLen = bd.getUint32(o, Endian.little);
  // (The shadow it stands in is checked in the app's ground_shadow_test.dart.)
  return (glbJsonWithoutShadow(json), glb.sublist(o + 8, o + 8 + binLen));
}

/// The bytes of image [i].
Uint8List _imageBytes(Map<String, Object?> json, Uint8List bin, int i) {
  final im = (json['images'] as List)[i] as Map;
  final v = (json['bufferViews'] as List)[im['bufferView'] as int] as Map;
  final off = (v['byteOffset'] as int?) ?? 0;
  return bin.sublist(off, off + (v['byteLength'] as int));
}

/// The characters to check, by label.
List<(String, CharacterDesign)> _characters() {
  CharacterDesign withFace(CharacterDesign d, Map<String, Object?> f) =>
      d.copyWith(face: FaceDesign.fromJson({...d.face.toJson(), ...f}));
  CharacterDesign cast(String name) =>
      castDesigns.firstWhere((d) => d.name == name);
  return [
    for (final d in facetBaseDesigns) ...[
      (d.body, d),
      (
        '${d.body} small',
        d.copyWith(
          proportions: const Proportions(
            height: Proportions.min,
            head: Proportions.max,
            build: Proportions.min,
          ),
        ),
      ),
      (
        '${d.body} big',
        d.copyWith(
          proportions: const Proportions(
            height: Proportions.max,
            head: Proportions.min,
            build: Proportions.max,
          ),
        ),
      ),
    ],
    // Cast: glasses and a flat mouth; a cat mouth and freckles; a fang
    // and stripes; a scar and big glasses; a full beard.
    for (final n in ['Root', 'Ginger', 'Volt', 'Redline', 'Hush']) (n, cast(n)),
    (
      'mask',
      keiDesign.copyWith(
        accessories: {
          ...keiDesign.accessories,
          PartSlot.face: 'mask_face_pleated',
        },
      ),
    ),
    ('no mouth', withFace(junoDesign, {'mouthStyle': 'none'})),
    ('no eyes', withFace(boDesign, {'eyes': noEyes.id})),
  ];
}

/// Checks the faces of one export against [model]'s own pictures.
Future<void> _check(String why, FacetModel model) async {
  final plain = exportFacetGlbInfo(model, faces: false);
  final info = exportFacetGlbInfo(model);
  final (json, bin) = _chunks(info.bytes);
  final extras = json['extras'] as Map;
  final faces = extras['faces'] as Map;
  final textures = (faces['textures'] as Map).cast<String, int>();
  final pictures = facePictures(model);
  final size = model.faceSize;

  // Every picture, in order, named and listed.
  expect(textures.keys.toList(), [for (final (n, _) in pictures) n]);
  expect(faces['material'], 'face', reason: why);
  expect(faces['default'], 'face_neutral', reason: why);
  expect(faces['size'], [size, size], reason: why);
  expect(textures.keys, contains(faces['blink']), reason: why);
  final lip = (faces['lipSync'] as List).cast<Map>();
  expect(
    [for (final l in lip) l['face']],
    [
      'face_mouthClosed',
      'face_mouthE',
      'face_mouthO',
      'face_talk',
      'face_mouthA',
    ],
  );
  final moods = (faces['moods'] as List).cast<String>();
  expect(moods, [for (final m in Mood.values) 'mood_${m.name}']);
  // Every mood has its talking picture.
  final talk = (faces['moodTalk'] as Map).cast<String, String>();
  expect(talk.keys.toList(), moods, reason: why);
  for (final e in talk.entries) {
    expect(e.value, '${e.key}_talk', reason: why);
    expect(textures, contains(e.value), reason: '$why ${e.value}');
  }
  final named = (faces['expressions'] as List).cast<String>();
  expect(named, hasLength(FacetFace.expressions.length - 1));
  for (final n in [...named, ...moods, for (final l in lip) l['face']]) {
    expect(textures, contains(n), reason: '$why $n');
  }

  // The face material still shows the neutral face.
  final mats = (json['materials'] as List).cast<Map>();
  final faceMat = mats.firstWhere((m) => m['name'] == 'face');
  final tex =
      ((faceMat['pbrMetallicRoughness'] as Map)['baseColorTexture']
          as Map)['index'];
  expect(tex, textures['face_neutral'], reason: why);

  // Each texture is its picture, named the same, the right size and
  // exactly the pixels the Creator paints for it.
  final texList = (json['textures'] as List).cast<Map>();
  final images = (json['images'] as List).cast<Map>();
  // Every name once (face_thinking and mood_thinking are two faces).
  for (final list in [texList, images]) {
    final names = [for (final t in list) t['name']];
    expect(names.toSet(), hasLength(names.length), reason: why);
  }
  final sizes = (extras['textureSizes'] as Map).cast<String, List>();
  for (final (n, argb) in pictures) {
    final t = texList[textures[n]!];
    expect(t['name'], n, reason: why);
    final source = t['source'] as int;
    expect(images[source]['name'], n, reason: why);
    expect(sizes[n], [size, size], reason: '$why $n');
    final png = img.decodePng(_imageBytes(json, bin, source))!;
    expect([png.width, png.height], [size, size], reason: '$why $n');
    for (var y = 0; y < size; y += 1) {
      for (var x = 0; x < size; x += 1) {
        final c = argb[y * size + x];
        final p = png.getPixel(x, y);
        final a = png.numChannels == 4 ? p.a.toInt() : 255;
        if ((c >>> 24) == 0 && a == 0) continue;
        if (p.r.toInt() != (c >> 16) & 0xFF ||
            p.g.toInt() != (c >> 8) & 0xFF ||
            p.b.toInt() != c & 0xFF ||
            a != c >>> 24) {
          fail('$why $n: pixel $x,$y differs');
        }
      }
    }
  }
  expect(sizes.keys.toSet(), {for (final im in images) im['name']});

  // Nothing else changed: the meshes, materials and the first pictures
  // are as they were without the faces.
  final (pj, _) = _chunks(plain.bytes);
  expect(jsonEncode(json['meshes']), jsonEncode(pj['meshes']));
  expect(jsonEncode(json['materials']), jsonEncode(pj['materials']));
  expect(jsonEncode(json['nodes']), jsonEncode(pj['nodes']));
  final pImages = (pj['images'] as List).cast<Map>();
  for (final (i, im) in pImages.indexed) {
    expect(images[i]['name'], im['name'], reason: why);
  }

  // engine3d still loads it.
  final loaded = await loadGltfModel(info.bytes, name: 'x');
  var tris = 0;
  loaded.node.visit(Matrix4.identity(), (n, _) {
    tris += n.mesh?.triangleCount ?? 0;
  });
  expect(tris, model.triangleCount + model.wristTriangles, reason: why);

  // ignore: avoid_print
  print(
    '$why ${model.look.name}: ${plain.bytes.length} -> '
    '${info.bytes.length} bytes (+${info.bytes.length - plain.bytes.length})',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (why, d) in _characters()) {
    test('$why: every face in the export', () async {
      await _check(why, FacetModel.build(d.toSpec()));
    });
  }

  for (final look in FacetLook.values) {
    test('${look.name}: every face in the export', () async {
      await _check('slim', FacetModel.build(junoDesign.toSpec(), look));
    });
  }

  test('pictures that come out the same share their bytes', () {
    final d = junoDesign.copyWith(
      face: FaceDesign.fromJson({
        ...junoDesign.face.toJson(),
        'mouthStyle': 'none',
      }),
    );
    final info = exportFacetGlbInfo(FacetModel.build(d.toSpec()));
    final images = (glbJsonWithoutShadow(info.json)['images'] as List)
        .cast<Map>();
    final viewOf = {for (final im in images) im['name']: im['bufferView']};
    // (No mouth: the mouth shapes that leave the brows alone are the
    // neutral face; the open ones raise the brows alike.)
    for (final n in ['face_mouthE', 'face_mouthClosed']) {
      expect(viewOf[n], viewOf['face_neutral'], reason: n);
    }
    expect(viewOf['face_mouthA'], viewOf['face_talk']);
    expect(viewOf['face_mouthA'], isNot(viewOf['face_neutral']));
    // A mood still has its own picture.
    expect(viewOf['mood_anger'], isNot(viewOf['face_neutral']));
  });

  test('every mood talking: its own face with the talking mouth', () {
    for (final d in facetBaseDesigns) {
      final model = FacetModel.build(d.toSpec());
      final pngs = facePngs(model);
      final same = <String>[];
      for (final m in Mood.values) {
        final mood = pngs['mood_${m.name}.png']!;
        final talk = pngs['mood_${m.name}_talk.png']!;
        if (base64.encode(mood) == base64.encode(talk)) same.add(m.name);
        // The eyes and brows are the mood's own: the talking picture
        // only changes the mouth (nothing above the eyes' lower edge and the nose).
        final a = model.paintState(FaceState.mood(m, 1));
        final b = model.paintState(moodTalkFace(m));
        final h = d.toSpec().head;
        final mouthTop = math.min(
          (64 - (h.eyeY - h.eyeH) * 64).floor(),
          (64 - h.noseY * 64).floor() - 3,
        );
        for (var y = 0; y < mouthTop; y++) {
          for (var x = 0; x < 64; x++) {
            expect(b[y * 64 + x], a[y * 64 + x], reason: '${m.name} $x,$y');
          }
        }
      }
      // (A mood whose own mouth is the talking one already, at most.)
      expect(same.length, lessThan(3), reason: '${d.body}: $same');
    }
  });

  test('the mouths and moods differ from the neutral face', () {
    final model = FacetModel.build(junoDesign.toSpec());
    final pngs = facePngs(model);
    for (final n in [
      'face_blink',
      'face_mouthA',
      'face_mouthO',
      'face_mouthE',
      'face_talk',
      'mood_joy',
      'mood_anger',
      'mood_sadness',
    ]) {
      expect(pngs['$n.png'], isNot(pngs['face_neutral.png']), reason: n);
    }
  });
}
