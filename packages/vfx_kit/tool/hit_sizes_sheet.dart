// The hits in their sizes, at one scale (80 screen pixels a metre), each
// at its fullest frames beside a grey bar a person (1.75 m) tall.
//   dart run tool/hit_sizes_sheet.dart <out.png> [effect_name,...]
import 'dart:io';
import 'dart:math' as math;

import 'package:vfx_kit/vfx_kit.dart';

void main(List<String> args) {
  final only = args.length > 1 ? args[1].split(',') : null;
  final hits = [
    for (final fx in vfxLibrary)
      if (hitMetres.containsKey(fx.name) &&
          (only == null || only.contains(fx.name)))
        fx,
  ];
  const ppm = 80, cell = 200, cols = 13;
  final sheet = FxImage(cell * cols, cell * hits.length);
  for (var i = 0; i < sheet.width * sheet.height; i++) {
    sheet.rgba.setAll(i * 4, const [44, 52, 76, 255]);
  }
  void put(int x, int y, List<int> c, double a) {
    if (x < 0 || y < 0 || x >= sheet.width || y >= sheet.height) return;
    final o = (y * sheet.width + x) * 4;
    for (var k = 0; k < 3; k++) {
      sheet.rgba[o + k] = (sheet.rgba[o + k] * (1 - a) + c[k] * a).round();
    }
  }

  for (final (row, fx) in hits.indexed) {
    for (var y = 0; y < 1.75 * ppm; y++) {
      for (var x = 0; x < 14; x++) {
        put(20 + x, row * cell + 30 + y, const [130, 130, 130], 1);
      }
    }
    final all = [fx, for (final s in HitSize.values) sizedHit(fx, s)];
    for (final (v, e) in all.indexed) {
      final frames = renderFrames(e, size: drawnFrameSize(e), room: true);
      for (var f = 0; f < 3; f++) {
        final im = frames[1 + f * math.max(1, (e.frames - 3) ~/ 4)];
        final side = (e.frameMetres * ppm).round();
        final ox = (1 + v * 3 + f) * cell + cell ~/ 2 - side ~/ 2;
        final oy = row * cell + cell ~/ 2 - side ~/ 2;
        for (var y = 0; y < side; y++) {
          for (var x = 0; x < side; x++) {
            final s =
                (y * im.height ~/ side * im.width + x * im.width ~/ side) * 4;
            put(
              ox + x,
              oy + y,
              im.rgba.sublist(s, s + 3),
              im.rgba[s + 3] / 255,
            );
          }
        }
      }
    }
  }
  File(args[0]).writeAsBytesSync(encodePng(sheet));
}
