// Review sheets of the shooting effects at the size they are exported
// at: each effect a row of frames, over a dark and over a bright
// background.   dart run tool/shooting_sheet.dart <out dir> [names] [tints]
import 'dart:io';
import 'dart:math' as math;

import 'package:vfx_kit/vfx_kit.dart';

FxImage sheet(List<VfxEffect> list, int bg, {int maxFrames = 10}) {
  const gap = 3;
  final rows = <(List<FxImage>, int)>[];
  var w = 0, h = gap;
  for (final fx in list) {
    final n = exportFrameSize(fx);
    final all = renderFrames(fx, size: n);
    final k = math.min(maxFrames, all.length);
    final pick = [
      for (var i = 0; i < k; i++)
        all[(i * (all.length - 1) / math.max(1, k - 1)).round()],
    ];
    final scale = n <= 96 ? 2 : 1;
    rows.add((pick, scale));
    w = math.max(w, gap + k * (n * scale + gap));
    h += n * scale + gap;
  }
  final out = FxImage(w, h);
  final br = (bg >> 16) & 0xFF, bgc = (bg >> 8) & 0xFF, bb = bg & 0xFF;
  for (var i = 0; i < out.rgba.length; i += 4) {
    out.rgba
      ..[i] = br * 3 ~/ 4
      ..[i + 1] = bgc * 3 ~/ 4
      ..[i + 2] = bb * 3 ~/ 4
      ..[i + 3] = 255;
  }
  var y0 = gap;
  for (final (pick, scale) in rows) {
    final n = pick.first.width;
    for (final (c, f) in pick.indexed) {
      final x0 = gap + c * (n * scale + gap);
      for (var y = 0; y < n * scale; y++) {
        for (var x = 0; x < n * scale; x++) {
          final s = ((y ~/ scale) * n + x ~/ scale) * 4;
          final a = f.rgba[s + 3] / 255;
          final o = ((y0 + y) * out.width + x0 + x) * 4;
          out.rgba[o] = (f.rgba[s] * a + br * (1 - a)).round();
          out.rgba[o + 1] = (f.rgba[s + 1] * a + bgc * (1 - a)).round();
          out.rgba[o + 2] = (f.rgba[s + 2] * a + bb * (1 - a)).round();
        }
      }
    }
    y0 += n * scale + gap;
  }
  return out;
}

void main(List<String> a) {
  final dir = a.isEmpty ? 'build/shooting' : a[0];
  final names = a.length > 1 && a[1] != 'all' ? a[1].split(',') : null;
  final list = [
    for (final fx
        in a.length > 2
            ? [...shootingVariants(), ...wastelandVariants()]
            : [...shootingEffects, ...wastelandEffects, ...moreEffects])
      if (names == null || names.any((n) => fx.name.startsWith(n))) fx,
  ];
  Directory(dir).createSync(recursive: true);
  final tag = names == null ? '' : '_${names.first}';
  File('$dir/shooting${tag}_dark.png')
      .writeAsBytesSync(encodePng(sheet(list, 0xFF1C1C28)));
  File('$dir/shooting${tag}_bright.png')
      .writeAsBytesSync(encodePng(sheet(list, 0xFFB8D0E8)));
  stdout.writeln(
    list
        .map((e) => '${e.name} ${exportFrameSize(e)}px x${e.frames}')
        .join('\n'),
  );
}
