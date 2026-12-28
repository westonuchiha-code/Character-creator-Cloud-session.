// No exported effect picture is wider than every graphics chip takes
// (4096 pixels), and the frames laid in rows for it are the frames drawn.
import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('every sheet fits; a long one read back from its rows', () {
    final dir = Directory.systemTemp.createTempSync('sheets');
    addTearDown(() => dir.deleteSync(recursive: true));
    var wrapped = 0;
    for (final fx in {...vfxLibrary, ...trailEffects, ...wreckEffects}) {
      final size = exportFrameSize(fx);
      final side = sidecar(fx);
      final cols = side['columns']! as int, rows = side['rows']! as int;
      expect(cols * size, lessThanOrEqualTo(maxSheetWidth), reason: fx.name);
      expect(cols * rows, greaterThanOrEqualTo(fx.frames), reason: fx.name);
      expect(cols * (rows - 1), lessThan(fx.frames), reason: fx.name);
      if (rows == 1) continue;
      wrapped++;
      exportEffect(fx, dir.path);
      final j = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect((j['columns'], j['rows']), (cols, rows));
      final png = img.decodePng(
        File('${dir.path}/${fx.name}.png').readAsBytesSync(),
      )!;
      expect((png.width, png.height), (cols * size, rows * size));
      final frames = renderFrames(fx, size: drawnFrameSize(fx), room: true);
      for (final (k, f) in frames.indexed) {
        var wrong = 0;
        for (var y = 0; y < size; y++) {
          for (var x = 0; x < size; x++) {
            final p = png.getPixel(k % cols * size + x, k ~/ cols * size + y);
            final at = (y * size + x) * 4;
            if (p.a != f.rgba[at + 3] || p.r != f.rgba[at]) wrong++;
          }
        }
        expect(wrong, 0, reason: '${fx.name} frame $k');
      }
    }
    expect(wrapped, greaterThan(10));
  });
}
