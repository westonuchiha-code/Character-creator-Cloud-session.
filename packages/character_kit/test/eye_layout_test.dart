import 'dart:convert';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/face.dart'
    show paintFaceState, thirdEyeAt;
import 'package:flutter_test/flutter_test.dart';

CharacterDesign _with(CharacterDesign d, Map<String, Object?> over) =>
    d.copyWith(face: FaceDesign.fromJson({...d.face.toJson(), ...over}));

int _hash(List<int> px) => Object.hashAll(px);

void main() {
  final shapes = FacetParts.inSlot(PartSlot.eyes)
      .where((e) => e.id != 'none')
      .map((e) => e.id)
      .toList();

  final looks = <String, FaceState>{
    'neutral': FaceState.neutral,
    'blink': faceStateOf(FacetFace.blink),
    'talk': faceStateOf(FacetFace.talk),
    'mouthO': faceStateOf(FacetFace.mouthO),
    'winkLeft': faceStateOf(FacetFace.winkLeft),
    'laughing': faceStateOf(FacetFace.laughing),
    'crying': faceStateOf(FacetFace.crying),
    for (final m in Mood.values) m.name: FaceState.mood(m),
  };

  group('eye layouts', () {
    test('old saves load as Two, and Two saves nothing new', () {
      final d = CharacterDesign.fromJson(
        jsonDecode(jsonEncode(junoDesign.toJson())),
      );
      expect(d.face.eyeLayout, EyeLayout.two);
      expect(d.face.monoBrow, MonoBrow.centred);
      final j = junoDesign.face.toJson();
      for (final k in [
        'eyeLayout',
        'monoBrow',
        'thirdEye',
        'thirdEyeColor',
        'thirdPupil',
      ]) {
        expect(j.containsKey(k), isFalse, reason: k);
      }
    });

    test('layouts go to JSON and back unchanged', () {
      for (final over in <Map<String, Object?>>[
        {'eyeLayout': 'one'},
        {'eyeLayout': 'one', 'monoBrow': 'meeting'},
        {'eyeLayout': 'three'},
        {
          'eyeLayout': 'three',
          'thirdEye': 'catEye',
          'thirdEyeColor': 0xFFD83A3A,
          'thirdPupil': 'slit',
        },
      ]) {
        final d = _with(keiDesign, over);
        expect(d.validate(), isEmpty, reason: '$over');
        final back = CharacterDesign.fromJson(
          jsonDecode(jsonEncode(d.toJson())),
        );
        expect(jsonEncode(back.toJson()), jsonEncode(d.toJson()));
        for (final e in over.entries) {
          expect(back.face.toJson()[e.key], e.value, reason: e.key);
        }
        // (And through the model's measures and back.)
        final again = FaceDesign.of(back.toSpec().head);
        expect(again.eyeLayout, back.face.eyeLayout);
        expect(again.monoBrow, back.face.monoBrow);
        expect(again.thirdEye, back.face.thirdEye);
        expect(again.thirdEyeColor, back.face.thirdEyeColor);
        expect(again.thirdPupil, back.face.thirdPupil);
      }
    });

    test('unknown layouts read as Two; a missing third eye is named', () {
      final f = FaceDesign.fromJson({'eyeLayout': 'seven', 'monoBrow': 'x'});
      expect(f.eyeLayout, EyeLayout.two);
      expect(f.monoBrow, MonoBrow.centred);
      final bad = _with(junoDesign, {
        'eyeLayout': 'three',
        'thirdEye': 'nope',
        'thirdPupil': 'nope',
      });
      expect(bad.validate(), contains('No third eye "nope"'));
      expect(bad.validate(), contains('No pupil style "nope"'));
    });

    test('a random face is always Two', () {
      for (var seed = 0; seed < 60; seed++) {
        expect(
          CharacterDesign.random(seed).face.eyeLayout,
          EyeLayout.two,
          reason: '$seed',
        );
      }
    });

    for (final layout in [EyeLayout.one, EyeLayout.three]) {
      test('${layout.name}: every eye shape paints in every mood', () {
        for (final shape in shapes) {
          final d = _with(junoDesign, {
            'eyeLayout': layout.name,
            'eyes': shape,
            if (layout == EyeLayout.three) 'thirdEye': shapes.first,
          });
          expect(d.validate(), isEmpty, reason: shape);
          final s = d.toSpec();
          final two = _with(junoDesign, {'eyes': shape}).toSpec();
          final rest = _hash(paintFaceState(s, FaceState.neutral, 1));
          // (Not the pair's face, and the eyes move with the moods.)
          expect(
            rest,
            isNot(_hash(paintFaceState(two, FaceState.neutral, 1))),
            reason: shape,
          );
          expect(
            _hash(paintFaceState(s, faceStateOf(FacetFace.blink), 1)),
            isNot(rest),
            reason: '$shape blink',
          );
          for (final l in looks.entries) {
            expect(
              paintFaceState(s, l.value.quantised, 1).length,
              64 * 64,
              reason: '$shape ${l.key}',
            );
          }
        }
      });
    }

    test('one: both brow choices, with a pierced brow, paint differently', () {
      final pics = {
        for (final b in MonoBrow.values)
          _hash(
            paintFaceState(
              _with(keiDesign, {
                'eyeLayout': 'one',
                'monoBrow': b.name,
              }).toSpec(),
              FaceState.neutral,
              1,
            ),
          ),
      };
      expect(pics.length, MonoBrow.values.length);
      final pierced = _with(keiDesign, {
        'eyeLayout': 'one',
        'browStyle': 'browBarbell',
      });
      if (pierced.validate().isEmpty) {
        paintFaceState(pierced.toSpec(), FaceState.neutral, 1);
      }
    });

    test('a middle eye is the same both sides, in every shape and mood', () {
      // (Texel columns 31 - k and 32 + k mirror about the middle.)
      for (final layout in [EyeLayout.one, EyeLayout.three]) {
        for (final shape in shapes) {
          final d = _with(keiDesign, {
            'eyeLayout': layout.name,
            'thirdEye': shape,
            if (layout == EyeLayout.one) 'eyes': shape,
          });
          final h = d.toSpec().head;
          final (cy, w, ht) = layout == EyeLayout.one
              ? (h.eyeY, h.eyeW * oneEyeScale, h.eyeH * oneEyeScale)
              : thirdEyeAt(h);
          final y0 = ((1 - cy - ht * 0.5) * 64).floor();
          final y1 = ((1 - cy + ht * 0.5) * 64).ceil();
          final half = (w * 0.5 * 64).ceil();
          for (final st in [
            FaceState.neutral,
            faceStateOf(FacetFace.blink),
            FaceState.mood(Mood.anger),
            FaceState.mood(Mood.joy),
          ]) {
            final px = paintFaceState(d.toSpec(), st.quantised, 1);
            for (var y = y0; y < y1; y++) {
              for (var k = 0; k < half; k++) {
                expect(
                  px[y * 64 + 31 - k],
                  px[y * 64 + 32 + k],
                  reason: '${layout.name} $shape row $y, $k from the middle',
                );
              }
            }
          }
        }
      }
    });

    test('three: the third eye has its own shape, colour and pupil', () {
      final base = _with(keiDesign, {'eyeLayout': 'three'});
      final rest = _hash(paintFaceState(base.toSpec(), FaceState.neutral, 1));
      for (final over in <Map<String, Object?>>[
        {'thirdEye': 'catEye'},
        {'thirdEyeColor': 0xFFD83A3A},
        {'thirdPupil': 'star'},
      ]) {
        final d = _with(base, over);
        expect(d.validate(), isEmpty);
        expect(
          _hash(paintFaceState(d.toSpec(), FaceState.neutral, 1)),
          isNot(rest),
          reason: '$over',
        );
      }
    });

    test('a built character runs its moods in every layout', () async {
      for (final layout in EyeLayout.values) {
        final c = await buildFacet(
          _with(boDesign, {'eyeLayout': layout.name}).toSpec(),
        );
        for (final m in [Mood.joy, Mood.anger, Mood.sadness]) {
          await c.setFaceState(FaceState.mood(m));
        }
        await c.setFaceState(faceStateOf(FacetFace.blink));
        c.dispose();
      }
    });
  });
}
