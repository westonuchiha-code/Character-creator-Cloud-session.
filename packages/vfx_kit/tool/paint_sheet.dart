// One numbered sheet of the paint splatter textures (paint_library.dart),
// or of the mud ones (mud_splat.dart), the colours taking turns.
//   dart run tool/paint_sheet.dart <out dir> [mud] [dried] [cols] [from] [to]
import 'dart:io';

import 'package:vfx_kit/vfx_kit.dart';

const _digits = {
  '0': ['111', '101', '101', '101', '111'],
  '1': ['010', '110', '010', '010', '111'],
  '2': ['111', '001', '111', '100', '111'],
  '3': ['111', '001', '111', '001', '111'],
  '4': ['101', '101', '111', '001', '001'],
  '5': ['111', '100', '111', '001', '111'],
  '6': ['111', '100', '111', '101', '111'],
  '7': ['111', '001', '010', '010', '010'],
  '8': ['111', '101', '111', '101', '111'],
  '9': ['111', '101', '111', '001', '111'],
};

void _rect(FxImage img, int x, int y, int w, int h, int rgb) {
  for (var yy = y; yy < y + h; yy++) {
    for (var xx = x; xx < x + w; xx++) {
      if (xx < 0 || yy < 0 || xx >= img.width || yy >= img.height) continue;
      final o = (yy * img.width + xx) * 4;
      img.rgba
        ..[o] = (rgb >> 16) & 0xFF
        ..[o + 1] = (rgb >> 8) & 0xFF
        ..[o + 2] = rgb & 0xFF
        ..[o + 3] = 255;
    }
  }
}

void _number(FxImage img, int x, int y, int n, int px) {
  final s = '$n';
  _rect(img, x - px, y - px, s.length * 4 * px + px, 7 * px, 0x101014);
  for (var i = 0; i < s.length; i++) {
    final g = _digits[s[i]]!;
    for (var r = 0; r < 5; r++) {
      for (var c = 0; c < 3; c++) {
        if (g[r][c] == '1') {
          _rect(img, x + (i * 4 + c) * px, y + r * px, px, px, 0xFFF04A);
        }
      }
    }
  }
}

void main(List<String> args) {
  final out = args.isNotEmpty ? args[0] : '.';
  final dried = args.contains('dried');
  final library = args.contains('mud') ? mudLibrary : paintLibrary;
  final colours = args.contains('mud') ? mudColours : paintColours;
  final nums = [for (final a in args.skip(1)) ?int.tryParse(a)];
  final cols = nums.isNotEmpty ? nums[0] : 8;
  final from = nums.length > 1 ? nums[1] : 1;
  final to = nums.length > 2 ? nums[2] : library.length;
  final list = library.sublist(from - 1, to);
  const side = 256, pad = 10;
  const cell = side + pad;
  // (A wide picture takes two cells, twice the size.)
  final at = <(int, int)>[];
  var c = 0, r = 0;
  for (final s in list) {
    final n = s.width > s.height && s.width == 256 ? 2 : 1;
    if (c + n > cols) {
      c = 0;
      r++;
    }
    at.add((c, r));
    c += n;
  }
  final img = FxImage(cols * cell + pad, (r + 1) * cell + pad);
  _rect(img, 0, 0, img.width, img.height, 0x26262C);
  for (final (i, s) in list.indexed) {
    final cx = pad + at[i].$1 * cell, cy = pad + at[i].$2 * cell;
    final wide = s.width > s.height && s.width == 256;
    final cw = wide ? side + cell : side;
    _rect(img, cx, cy, cw, side, 0x8A8A84);
    final pic = renderPaint(
      s,
      colours[(s.number * 3) % colours.length],
      dried: dried,
    );
    final sc = wide ? 2 : side ~/ (s.width > s.height ? s.width : s.height);
    final ox = cx + (cw - s.width * sc) ~/ 2;
    final oy = cy + (side - s.height * sc) ~/ 2;
    for (var y = 0; y < s.height * sc; y++) {
      for (var x = 0; x < s.width * sc; x++) {
        final o = ((y ~/ sc) * s.width + x ~/ sc) * 4;
        if (pic.rgba[o + 3] == 0) continue;
        final d = ((oy + y) * img.width + ox + x) * 4;
        img.rgba.setRange(d, d + 3, pic.rgba, o);
      }
    }
    _number(img, cx + 7, cy + 7, s.number, 4);
  }
  Directory(out).createSync(recursive: true);
  final name =
      '${args.contains('mud') ? 'mud' : 'paint'}_${from}_$to${dried ? '_dried' : ''}.png';
  File('$out/$name').writeAsBytesSync(encodePng(img));
  stdout.writeln('$name ${img.width} x ${img.height}');
}
