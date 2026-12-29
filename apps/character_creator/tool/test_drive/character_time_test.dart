// Where a character's export time goes, step by step, one step at a
// time (a debug run: a released app is faster, the shares are alike).
//
//   cd apps/character_creator && flutter test
//     tool/test_drive/character_time_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:car_kit/car_kit.dart' show seatedGlbParts;
import 'package:character_creator/src/blood_layer.dart';
import 'package:character_creator/src/cloth_markers.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/shoe_markers.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

/// Someone in a long skirt: hanging cloth takes steps of its own.
CharacterDesign _hana() => CharacterDesign.fromJson(
  jsonDecode(
    File('exports/random_cast/08_hana.character.json').readAsStringSync(),
  ),
);

void main() {
  test('a character export, step by step', () async {
    // (the first one also warms the code up)
    for (final d in [junoDesign, _hana()]) {
      final w = Stopwatch()..start();
      final out = <String>[];
      T step<T>(String name, T Function() f) {
        w.reset();
        final r = f();
        out.add('$name ${(w.elapsedMilliseconds / 1000).toStringAsFixed(1)}');
        return r;
      }

      final json = d.toJson();
      final m = step('figure', () => buildModelJob((json, 4)));
      final clips = step('moves', () => glbClips(m));
      final seats = step('seats', () => seatedGlbParts(m));
      final shoes = step('shoe markers', () => shoeMarkers(d));
      final cloth = step(
        'cloth markers',
        () => clothMarkers(m, glbMoveIds(), mini: d.body == 'kid'),
      );
      w.reset();
      final faces = await paintFacePngs(m, FaceSets.standard);
      out.add('faces ${(w.elapsedMilliseconds / 1000).toStringAsFixed(1)}');
      w.reset();
      final keys = await solveClothKeys(m, [...clips, ...seats.clips]);
      out.add('cloth ${(w.elapsedMilliseconds / 1000).toStringAsFixed(1)}');
      final glb = step(
        'file',
        () => exportFacetGlb(
          m,
          design: json,
          clips: [...clips, ...seats.clips],
          extras: {...seats.extras, ...shoes, ...cloth},
          hairVariants: seats.hairVariants,
          facePngs: faces,
          clothKeys: keys,
        ),
      );
      step('blood', () => characterBloodGlb(glb, d));
      // ignore: avoid_print
      print('@@ ${d.name}: ${out.join(', ')}');
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
