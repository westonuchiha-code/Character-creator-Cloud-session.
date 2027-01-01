// The eyes that came with a blink and glances of their own, and the
// parts sent with them, read back from the exported file; other faces'
// files stay as they were; and the main man.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

img.Image _picture(Uint8List glb, Map<String, Object?> json, int image) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final v =
      (json['bufferViews']! as List)[((json['images']! as List)[image]
                  as Map)['bufferView']
              as int]
          as Map;
  final at = 20 + len + 8 + (v['byteOffset'] as int? ?? 0);
  return img.decodePng(
    Uint8List.sublistView(glb, at, at + (v['byteLength'] as int)),
  )!;
}

void main() {
  const own = RFaceArt.tones;

  test('a design keeps its parts, the sent ones too', () {
    const f = RFaceLook(
      head: 24,
      tone: 14,
      nose: own,
      eyes: own,
      lips: own,
      brows: own, //
    );
    expect(RFaceLook.fromJson(f.toJson()), f);
    expect(f.eyesMove, isTrue);
    expect(f.copyWith(iris: () => RIris.cat).eyesMove, isFalse);
    expect(const RFaceLook(head: 24, eyes: 3).eyesMove, isFalse);
  });

  for (final sex in RealisticSex.values) {
    test('${sex.label}: the blink and the glances are in the file', () {
      final d = mainPerson(sex).copyWith(
        face: const RFaceLook(
          head: 24,
          tone: 14,
          nose: own,
          eyes: own,
          lips: own,
          brows: own, //
        ),
      );
      final glb = exportRealisticBody(
        d,
        picture: 512,
        faceSets: FaceSets.small,
      ).glb;
      final j = _json(glb);
      final extras = j['extras']! as Map;
      final face = (extras['design'] as Map)['face'] as Map;
      for (final k in ['nose', 'eyes', 'lips', 'brows']) {
        expect(face[k], own, reason: k);
      }
      final faces = extras['faces'] as Map;
      final textures = (faces['textures'] as Map).cast<String, int>();
      final eyes = (faces['eyes'] as Map).cast<String, String>();
      expect(eyes, hasLength(realisticEyeNames.length + 7));
      for (final n in realisticEyeMoves) {
        expect(textures, contains(eyes[n]), reason: n);
      }
      final chain = (faces['blinkChain'] as List).cast<String>();
      expect(chain, hasLength(9));
      // (Each step is a picture of its own; down and up by the same.)
      expect({for (final c in chain) textures[c]}, hasLength(5));
      expect(textures, containsPair('face_blink', textures['eyes_closed']));
      // Every direction, and rest, its own picture; and the picture
      // itself: what moves is the eyes, nothing else on the face.
      final looks = [
        'eyes_neutral',
        for (final n in eyes.keys)
          if (n.startsWith('look')) 'eyes_$n',
      ];
      expect(looks, hasLength(9));
      expect({for (final n in looks) textures[n]}, hasLength(9));
      final rest = _picture(glb, j, textures['eyes_neutral']!);
      for (final n in [...looks.skip(1), ...chain.skip(1).take(4)]) {
        final p = _picture(glb, j, textures[n]!);
        expect((p.width, p.height), (rest.width, rest.height));
        // (The picture is stored chin up: the eyes lie in one band of it.)
        var moved = 0, elsewhere = 0;
        for (var y = 0; y < p.height; y++) {
          for (var x = 0; x < p.width; x++) {
            final a = p.getPixel(x, y), b = rest.getPixel(x, y);
            if ((a.r - b.r).abs() + (a.g - b.g).abs() > 24) {
              moved++;
              if (y < p.height * 0.66 || y > p.height * 0.82) elsewhere++;
            }
          }
        }
        expect(moved, greaterThan(8), reason: n);
        expect(elsewhere, 0, reason: n);
      }
      final layers = (faces['layers'] as Map)['textures'] as Map;
      expect(layers, contains('atlas_eyes_more'));
    });
  }

  test('a face with other eyes has the file it had', () {
    final glb = exportRealisticBody(
      RealisticDesign.dressed(),
      picture: 256,
      faceSets: FaceSets.small,
    ).glb;
    final faces = (_json(glb)['extras']! as Map)['faces'] as Map;
    expect(faces['eyes'], hasLength(realisticEyeNames.length));
    expect(faces['blinkChain'], hasLength(5));
    expect(
      (faces['layers'] as Map)['textures'],
      isNot(contains('atlas_eyes_more')),
    );
  });

  test('the main man is the cast’s, and stands in for the man', () {
    expect(mainMan(name: 'Milo').toJson(), castPeople['milo']!().toJson());
    expect(mainPerson(RealisticSex.male).toJson(), mainMan().toJson());
    expect(mainPerson(RealisticSex.female).sex, RealisticSex.female);
  });
}
