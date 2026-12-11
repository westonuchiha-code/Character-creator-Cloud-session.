// Options layered on a chosen shape (pupils, highlights, under-eye,
// lashes, iris colour on each eye shape; brow colour on each brow; lips
// and lip colour on each mouth) must each show on that shape, or the
// shape must say it has nothing for them (eyes without a pupil).
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/face.dart' show paintFaceState;
import 'package:flutter_test/flutter_test.dart';

int _differ(Uint32List a, Uint32List b) {
  var n = 0;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) n++;
  }
  return n;
}

typedef _Opt = (String, Map<String, Object?>, int?);

void main() {
  final neutral = const FaceState().quantised;
  // (Juno, and a random body: its spec is rebuilt for its proportions,
  // which once dropped the pupil.)
  final bases = {'Juno': junoDesign, 'Random': CharacterDesign.random(17)};

  Uint32List px(CharacterDesign d, Map<String, Object?> f, int? eye) =>
      paintFaceState(
        d
            .copyWith(
              face: FaceDesign.fromJson({...d.face.toJson(), ...f}),
              colors: eye == null ? null : {...d.colors, ColorChannel.eye: eye},
            )
            .toSpec(),
        neutral,
        1,
      );

  /// Every two options of each row differ on [shape], on every base.
  void differ(Map<String, Object?> shape, Map<String, List<_Opt>> rows) {
    for (final MapEntry(key: bn, value: b) in bases.entries) {
      for (final MapEntry(key: row, value: os) in rows.entries) {
        final all = [
          for (final o in os) px(b, {...shape, ...o.$2}, o.$3),
        ];
        for (var i = 0; i < os.length; i++) {
          for (var j = i + 1; j < os.length; j++) {
            expect(
              _differ(all[i], all[j]),
              greaterThanOrEqualTo(3),
              reason: '$bn $shape $row: ${os[i].$1} vs ${os[j].$1}',
            );
          }
        }
      }
    }
  }

  group('a part switched off', () {
    final offs = <String, Map<String, Object?>>{
      'eyes': {'eyes': 'none'},
      'brows': {'browStyle': 'none'},
      'nose': {'noseStyle': 'none'},
      'mouth': {'mouthStyle': 'none', 'lips': 'full'},
      'all': {
        'eyes': 'none',
        'browStyle': 'none',
        'noseStyle': 'none',
        'mouthStyle': 'none',
      },
    };
    CharacterDesign off(CharacterDesign d, Map<String, Object?> f) =>
        d.copyWith(face: FaceDesign.fromJson({...d.face.toJson(), ...f}));

    test('builds, saves and loads, in every mood, face and word', () {
      for (final MapEntry(key: what, value: f) in offs.entries) {
        for (final b in [junoDesign, keiDesign, CharacterDesign.random(17)]) {
          final d = off(b, f);
          expect(d.validate(), isEmpty, reason: what);
          final back = CharacterDesign.fromJson(d.toJson());
          expect(back.toJson(), d.toJson(), reason: what);
          expect(FacetModel.build(back.toSpec()).faces, isNotEmpty);
          final spec = d.toSpec();
          for (final m in Mood.values) {
            paintFaceState(spec, FaceState.mood(m).quantised, 1);
          }
          for (final ff in FacetFace.values) {
            paintFaceState(spec, faceStateOf(ff).quantised, 1);
          }
          for (final ms in MouthShape.values) {
            paintFaceState(spec, neutral.copyWith(mouth: ms), 1);
          }
        }
      }
    });

    test('draws none of it, and nothing stray, as it moves', () {
      // (No mouth: every mouth shape, talking too, is the same face.)
      final mute = off(junoDesign, offs['mouth']!).toSpec();
      final rest = paintFaceState(mute, neutral, 1);
      for (final ms in MouthShape.values) {
        expect(
          _differ(paintFaceState(mute, neutral.copyWith(mouth: ms), 1), rest),
          0,
          reason: '$ms',
        );
      }
      // (No eyes: a blink is the same face; no brows: none drawn.)
      final blind = off(junoDesign, offs['eyes']!).toSpec();
      expect(
        _differ(
          paintFaceState(blind, faceStateOf(FacetFace.blink).quantised, 1),
          paintFaceState(blind, neutral, 1),
        ),
        0,
      );
      for (final (what, f) in [
        ('eyes', offs['eyes']!),
        ('brows', offs['brows']!),
        ('mouth', offs['mouth']!),
      ]) {
        expect(
          _differ(
            paintFaceState(off(junoDesign, f).toSpec(), neutral, 1),
            paintFaceState(junoDesign.toSpec(), neutral, 1),
          ),
          greaterThan(6),
          reason: what,
        );
      }
      expect(eyesHavePupil('none'), isFalse);
      // (A random face never comes without them.)
      for (var seed = 0; seed < 200; seed++) {
        final f = CharacterDesign.random(seed).face;
        expect(f.eyes, isNot('none'));
        expect(f.browStyle, isNot('none'));
        expect(f.mouthStyle, isNot('none'));
      }
    });
  });

  test('a random body keeps the pupil it was given', () {
    final d = CharacterDesign.random(17);
    final f = FaceDesign.fromJson({...d.face.toJson(), 'pupil': 'star'});
    expect(d.copyWith(face: f).toSpec().head.pupil, 'star');
  });

  test('every eye shape shows every pupil, light, under-eye, lash and '
      'iris colour, or has no pupil', () {
    for (final e in FacetParts.inSlot(PartSlot.eyes)) {
      // (No eyes: nothing on them shows; see "a part switched off".)
      if (e.id == noEyes.id) continue;
      differ(
        {'eyes': e.id},
        {
          if (eyesHavePupil(e.id))
            'pupil': [
              ('own', {'pupil': null}, null),
              for (final s in pupilStyles) (s.id, {'pupil': s.id}, null),
            ],
          'highlight': [
            ('own', {'highlight': null}, null),
            for (final s in highlightStyles) (s.id, {'highlight': s.id}, null),
          ],
          'under': [
            for (final s in underEyeStyles) (s.id, {'under': s.id}, null),
          ],
          'lashStyle': [
            ('off', {'lashes': false}, null),
            for (final s in lashStyles)
              if (s.id != 'none')
                (s.id, {'lashes': true, 'lashStyle': s.id}, null),
          ],
          'lashColor': [
            ('line', {'lashes': true, 'lashStyle': 'natural'}, null),
            (
              'red',
              {'lashes': true, 'lashStyle': 'natural', 'lashColor': 0xFFE02020},
              null,
            ),
          ],
          'iris': [
            for (final c in irisColors.take(3))
              (c.$1, <String, Object?>{}, c.$2),
          ],
        },
      );
    }
    // (Dot eyes really have nothing a pupil style changes.)
    expect(eyesHavePupil('chibiDot'), isFalse);
    final b = junoDesign;
    expect(
      _differ(
        px(b, {'eyes': 'chibiDot'}, null),
        px(b, {'eyes': 'chibiDot', 'pupil': 'star'}, null),
      ),
      0,
    );
  });

  test('every piercing shows each jewel material, and a colour', () {
    for (final (key, jewelKey, list) in [
      ('noseStyle', 'noseJewel', noseStyles),
      ('browStyle', 'browJewel', browStyles),
      ('mouthStyle', 'mouthJewel', mouthStyles),
    ]) {
      for (final f in list) {
        if (f.piercing == null) continue;
        differ(
          {key: f.id},
          {
            'material': [
              for (final m in JewelMaterial.values)
                (m.name, {jewelKey: Jewel(m).toJson()}, null),
            ],
            'colour': [
              (
                'own',
                {jewelKey: const Jewel(JewelMaterial.plastic).toJson()},
                null,
              ),
              (
                'blue',
                {
                  jewelKey: const Jewel(
                    JewelMaterial.plastic,
                    0xFF2040E0,
                  ).toJson(),
                },
                null,
              ),
            ],
          },
        );
      }
    }
  });

  test('every brow takes its colour; every mouth its lips and lip colour', () {
    for (final br in [null, ...plainBrowStyles.map((s) => s.id)]) {
      differ(
        {'browStyle': br},
        {
          'browColor': [
            ('hair', {'browColor': null}, null),
            ('red', {'browColor': 0xFFE02020}, null),
          ],
        },
      );
    }
    for (final m in [null, ...plainMouthStyles.map((s) => s.id)]) {
      differ(
        {'mouthStyle': m},
        {
          'lips': [
            ('none', {'lips': null}, null),
            for (final s in lipStyles) (s.id, {'lips': s.id}, null),
          ],
          'lipColor': [
            ('rose', {'lips': 'full', 'lipColor': null}, null),
            ('blue', {'lips': 'full', 'lipColor': 0xFF2040E0}, null),
          ],
        },
      );
    }
  });
}
