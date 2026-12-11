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

Uint32List _px(Map<String, Object?> over) {
  final d = junoDesign.copyWith(
    face: FaceDesign.fromJson({...junoDesign.face.toJson(), ...over}),
  );
  return paintFaceState(d.toSpec(), const FaceState().quantised, 4);
}

void main() {
  const eyes = ['tall', 'sharp', 'round'];
  test('brow thickness and size change every brow style', () {
    for (final e in eyes) {
      for (final b in <String?>[
        null,
        for (final f in browStyles)
          if (f.id != 'none') f.id,
      ]) {
        final base = {'eyes': e, 'browStyle': ?b};
        for (final (k, lo, hi) in [
          ('browThick', 0.5, 2.0),
          ('browSize', 0.7, 1.4),
        ]) {
          final a = _px({...base, k: lo}), z = _px({...base, k: hi});
          expect(_differ(a, z), greaterThan(0), reason: '$e/$b/$k');
        }
      }
    }
  });
  test('nose width changes every nose style', () {
    for (final e in eyes) {
      for (final n in <String?>[null, for (final f in noseStyles) f.id]) {
        final base = <String, Object?>{'eyes': e, 'noseStyle': ?n};
        final a = _px({...base, 'noseW': 0.5}),
            z = _px({...base, 'noseW': 2.0});
        if (n == 'none') continue; // no nose drawn at all
        expect(_differ(a, z), greaterThan(0), reason: '$e/$n');
      }
    }
  });
}
