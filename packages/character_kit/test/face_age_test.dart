// The face's age (FaceDesign.age, face_age.dart): saved in the design
// (old saves have none and paint as before), every step paints more on
// every base, skin tone, mood and word, under beards and make-up, and
// the exported .glb carries it: the design reads back with its age and
// every face picture in the file is the aged one.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/face.dart' show paintFaceState;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

CharacterDesign _aged(CharacterDesign d, int age, [Map<String, Object?>? f]) =>
    d.copyWith(
      face: FaceDesign.fromJson({...d.face.toJson(), ...?f, 'age': age}),
    );

int _differ(Uint32List a, Uint32List b) {
  var n = 0;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) n++;
  }
  return n;
}

void main() {
  final neutral = const FaceState().quantised;

  test('old saves have no age and are unchanged by it', () {
    for (final d in [...facetBaseDesigns, ...castDesigns.take(12)]) {
      if (d.face.age != 0) continue;
      expect(d.face.toJson().keys, isNot(contains('age')), reason: d.name);
      final again = CharacterDesign.fromJson(
        jsonDecode(jsonEncode(d.toJson())),
      );
      expect(again.face.age, 0);
      expect(again.toSpec().head.age, 0);
    }
  });

  test('age is saved, clamped and checked', () {
    final d = _aged(junoDesign, 3);
    expect(d.face.toJson()['age'], 3);
    final again = CharacterDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
    expect(again.face.age, 3);
    expect(again.toSpec().head.age, 3);
    expect(again.validate(), isEmpty);
    expect(FaceDesign.fromJson({'age': 99}).age, faceAges.length - 1);
    expect(FaceDesign.fromJson({'age': -2}).age, 0);
    expect(FaceDesign.fromJson({'age': 'old'}).age, 0);
    expect(faceAges, hasLength(5));
  });

  test('every step paints more, on every base and skin tone', () {
    for (final base in facetBaseDesigns) {
      for (final tone in skinTones) {
        final d = base.copyWith(
          colors: {...base.colors, ColorChannel.skin: tone.color}
            ..remove(ColorChannel.skinShade),
        );
        final young = paintFaceState(d.toSpec(), neutral, 1);
        var last = 0;
        for (var a = 1; a < faceAges.length; a++) {
          final n = _differ(
            young,
            paintFaceState(_aged(d, a).toSpec(), neutral, 1),
          );
          expect(n, greaterThan(last), reason: '${base.name} ${tone.id} $a');
          last = n;
        }
      }
    }
  });

  test('age shows in every mood, word and named face', () {
    final states = <(String, FaceState)>[
      for (final m in Mood.values) (m.name, FaceState.mood(m)),
      for (final f in FacetFace.values) (f.name, faceStateOf(f)),
    ];
    for (final base in facetBaseDesigns) {
      final young = base.toSpec(), old = _aged(base, 4).toSpec();
      for (final (name, st) in states) {
        final q = st.quantised;
        expect(
          _differ(paintFaceState(young, q, 1), paintFaceState(old, q, 1)),
          greaterThan(20),
          reason: '${base.name} $name',
        );
      }
    }
  });

  test('age goes with beards, marks, make-up and odd faces', () {
    final withs = <String, Map<String, Object?>>{
      for (final b in beardStyles) 'beard ${b.id}': {'beard': b.id},
      for (final m in faceMarks)
        'mark ${m.id}': {
          'marks': [m.id],
        },
      for (final u in underEyeStyles) 'under ${u.id}': {'under': u.id},
      for (final l in lipStyles) 'lips ${l.id}': {'lips': l.id},
      'one eye': {'eyeLayout': 'one'},
      'three eyes': {'eyeLayout': 'three'},
      'no eyes': {'eyes': noEyes.id},
      'no mouth': {'mouthStyle': 'none'},
      'small': {'mouthSize': 0.6, 'browY': 0.06, 'eyeTilt': 1.0},
    };
    for (final base in facetBaseDesigns) {
      for (final MapEntry(key: why, value: f) in withs.entries) {
        final young = _aged(base, 0, f), old = _aged(base, 4, f);
        expect(old.validate(), isEmpty, reason: why);
        expect(
          _differ(
            paintFaceState(young.toSpec(), neutral, 1),
            paintFaceState(old.toSpec(), neutral, 1),
          ),
          greaterThan(12),
          reason: '${base.name} $why',
        );
      }
    }
  });

  test('the exported .glb carries the age: design and every face', () {
    for (final base in facetBaseDesigns) {
      final d = _aged(base, 3);
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final glb = exportFacetGlbInfo(model, design: d.toJson()).bytes;
      // The design reads back out of the file with its age.
      final back = CharacterDesign.fromJson(glbDesign(glb));
      expect(back.face.age, 3, reason: base.name);
      // Every face picture in the file is the aged one, pixel for pixel,
      // and none is the young face's.
      final json = glbJson(glb)!;
      final bd = ByteData.sublistView(glb);
      final o = 20 + bd.getUint32(12, Endian.little);
      final bin = glb.sublist(o + 8);
      final textures =
          (((json['extras'] as Map)['faces'] as Map)['textures'] as Map)
              .cast<String, int>();
      final young = {
        for (final (n, px) in facePictures(
          FacetModel.build(base.toSpec(), FacetLook.ps1),
        ))
          n: px,
      };
      final size = model.faceSize;
      for (final (n, argb) in facePictures(model)) {
        final source =
            ((json['textures'] as List)[textures[n]!] as Map)['source'] as int;
        final im = (json['images'] as List)[source] as Map;
        final v = (json['bufferViews'] as List)[im['bufferView'] as int] as Map;
        final off = (v['byteOffset'] as int?) ?? 0;
        final png = img.decodePng(
          bin.sublist(off, off + (v['byteLength'] as int)),
        )!;
        var same = 0, youngDiffer = 0;
        for (var y = 0; y < size; y++) {
          for (var x = 0; x < size; x++) {
            final c = argb[y * size + x];
            final p = png.getPixel(x, y);
            final rgb = (p.r.toInt() << 16) | (p.g.toInt() << 8) | p.b.toInt();
            if (rgb == c & 0xFFFFFF) same++;
            if (rgb != young[n]![y * size + x] & 0xFFFFFF) youngDiffer++;
          }
        }
        expect(same, size * size, reason: '${base.name} $n');
        expect(youngDiffer, greaterThan(20), reason: '${base.name} $n');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
