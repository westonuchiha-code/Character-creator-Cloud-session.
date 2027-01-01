// Scratch: prints the digests of plain faces' pictures.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:character_kit/src/facet/realistic/face_glb.dart';
import 'package:character_kit/src/facet/realistic/face_paint.dart';
import 'package:flutter_test/flutter_test.dart';

String digest(RFaceLook look, RealisticSex sex) {
  final p = RFacePainter.of(look, sex);
  var h = 0xcbf29ce484222325;
  void add(Uint8List b) {
    for (final v in b) {
      h = ((h ^ v) * 0x100000001b3) & 0x7fffffffffffffff;
    }
  }

  for (final (_, parts) in realisticFaceList(FaceSets.small, null, sex)) {
    add(p.picture(parts));
  }
  add(p.bare);
  add(p.browsLayer);
  add(p.atlas());
  add(p.atlas(half: true));
  for (final s in [RMouthSet.mouths, RMouthSet.en, RMouthSet.ja]) {
    add(p.atlas(mouths: s));
  }
  add(p.atlas(mouths: RMouthSet.mouths, half: true));
  return h.toRadixString(16);
}

void main() {
  test('digests', () {
    const m = RealisticSex.male, f = RealisticSex.female;
    final looks = <(String, RFaceLook, RealisticSex)>[
      ('man', RFaceLook.man, m),
      ('woman', RFaceLook.woman, f),
      ('dark', const RFaceLook(head: 21), m),
      ('bare', const RFaceLook(face: 12, shape: 3, age: 0.6), f),
      (
        'changed',
        const RFaceLook(
          head: 25, tone: 30, eyes: 7, lips: 9, nose: 3, brows: 2, //
          beard: RBeard.goatee, moustache: true,
        ),
        m,
      ),
      ('goat', const RFaceLook(head: 20, iris: RIris.goat), m),
      ('android', const RFaceLook(head: 0, iris: RIris.android), f),
    ];
    for (final (n, l, s) in looks) {
      // ignore: avoid_print
      print("DIGEST '$n': '${digest(l, s)}',");
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
