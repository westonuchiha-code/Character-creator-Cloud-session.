// Flat face pages by age (a quick look while tuning): each base, ages
// 0-4, the page 6x.
//   flutter test tool/age_flat_test.dart --dart-define=OUT=/some/dir
import 'dart:io';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/face.dart' show paintFaceState;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const over = String.fromEnvironment('FACE');
  const mood = String.fromEnvironment('MOOD');
  test('flat ages', () {
    const k = 6, n = 64 * k;
    final bases = [junoDesign, keiDesign, boDesign];
    final sheet = img.Image(width: n * 5, height: n * bases.length);
    final extra = <String, Object?>{
      for (final kv in over.isEmpty ? <String>[] : over.split('+'))
        kv.split('=')[0]: double.tryParse(kv.split('=')[1]) ?? kv.split('=')[1],
    };
    final look = mood.isEmpty
        ? const FaceState()
        : FaceState.mood(Mood.values.byName(mood));
    for (final (j, d) in bases.indexed) {
      for (var a = 0; a < 5; a++) {
        final s = d
            .copyWith(
              face: FaceDesign.fromJson({
                ...d.face.toJson(),
                ...extra,
                'age': a,
              }),
            )
            .toSpec();
        final px = paintFaceState(s, look.quantised, k);
        for (var y = 0; y < n; y++) {
          for (var x = 0; x < n; x++) {
            final c = px[y * n + x];
            // (The page's pixels are ARGB.)
            sheet.setPixelRgb(
              a * n + x,
              j * n + y,
              (c >> 16) & 255,
              (c >> 8) & 255,
              c & 255,
            );
          }
        }
      }
    }
    Directory(out).createSync(recursive: true);
    File('$out/age_flat.png').writeAsBytesSync(img.encodePng(sheet));
  });
}
