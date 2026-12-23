// The painted look's texture pages beside the base set's own (master
// list 10n): body and face pages of a few characters, as PNGs.
//
//   flutter test tool/painted_pages_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/face.dart' show paintFaceState;
import 'package:character_kit/src/facet/paint.dart' show paintBody;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/painted');
const _names = String.fromEnvironment('WHO', defaultValue: 'Juno,Cola,Lima');

void _put(img.Image to, Uint32List px, int n, int x0, int y0) {
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final c = px[y * n + x];
      to.setPixelRgb(x0 + x, y0 + y, (c >> 16) & 255, (c >> 8) & 255, c & 255);
    }
  }
}

void main() {
  test('painted pages', () {
    Directory(_out).createSync(recursive: true);
    for (final name in _names.split(',')) {
      final d = [
        ...facetBaseDesigns,
        ...castDesigns,
      ].firstWhere((d) => d.name == name);
      const k = 4;
      final sw = Stopwatch()..start();
      final plain = d.toSpec();
      final painted = d.copyWith(style: FacetStyle.painted).toSpec();
      final sheet = img.Image(width: 512 * 2 + 256 * 2, height: 512);
      _put(sheet, paintBody(plain, k), 512, 0, 0);
      final t0 = sw.elapsedMilliseconds;
      _put(sheet, paintBody(painted, k), 512, 512, 0);
      final t1 = sw.elapsedMilliseconds;
      _put(sheet, paintFaceState(plain, FaceState.neutral, k), 256, 1024, 0);
      final t2 = sw.elapsedMilliseconds;
      _put(sheet, paintFaceState(painted, FaceState.neutral, k), 256, 1280, 0);
      final t3 = sw.elapsedMilliseconds;
      _put(
        sheet,
        paintFaceState(plain, FaceState.mood(Mood.values[3]), k),
        256,
        1024,
        256,
      );
      _put(
        sheet,
        paintFaceState(painted, FaceState.mood(Mood.values[3]), k),
        256,
        1280,
        256,
      );
      File('$_out/pages_$name.png').writeAsBytesSync(img.encodePng(sheet));
      // ignore: avoid_print
      print(
        '$name: body $t0 ms, painted ${t1 - t0} ms; '
        'face ${t2 - t1} ms, painted ${t3 - t2} ms',
      );
    }
  });
}
