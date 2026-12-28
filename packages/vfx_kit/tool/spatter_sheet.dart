// Numbered contact sheets of the blood spatter textures (spatter.dart),
// one a group, in large type.
//   dart run tool/spatter_sheet.dart <out dir> [colour] [dried] [from <number>]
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

FxImage sheet(List<Spatter> list, BloodTones colour, bool dried, int ground) {
  // (Big ones at twice their size.)
  final scale = list.any((s) => s.width > 128) ? 4 : 3;
  const pad = 14, cols = 5;
  // (A cell takes a 128 picture; a 64 one is drawn in its middle.)
  final cell = 128 * scale + pad;
  final rows = (list.length / cols).ceil();
  final img = FxImage(cols * cell + pad, rows * cell + pad);
  _rect(img, 0, 0, img.width, img.height, 0x26262C);
  for (final (i, s) in list.indexed) {
    final cx = pad + (i % cols) * cell, cy = pad + (i ~/ cols) * cell;
    _rect(img, cx, cy, 128 * scale, 128 * scale, ground);
    final pic = renderSpatter(s, colour, dried: dried);
    // (Every picture as big as the cell lets it be: a 64 one twice the
    // size of a 128 one's texels.)
    final sc = 128 * scale ~/ (s.width > s.height ? s.width : s.height);
    final ox = cx + (128 * scale - s.width * sc) ~/ 2;
    final oy = cy + (128 * scale - s.height * sc) ~/ 2;
    for (var y = 0; y < s.height * sc; y++) {
      for (var x = 0; x < s.width * sc; x++) {
        final o = ((y ~/ sc) * s.width + x ~/ sc) * 4;
        final a = pic.rgba[o + 3] / 255;
        if (a == 0) continue;
        final d = ((oy + y) * img.width + ox + x) * 4;
        for (var k = 0; k < 3; k++) {
          img.rgba[d + k] = (pic.rgba[o + k] * a + img.rgba[d + k] * (1 - a))
              .round();
        }
      }
    }
    _number(img, cx + 8, cy + 8, s.number, 5);
  }
  return img;
}

void main(List<String> args) {
  final out = args.isNotEmpty ? args[0] : '.';
  final colour = bloodColour(args.length > 1 ? args[1] : 'red');
  final dried = args.length > 2 && args[2] == 'dried';
  Directory(out).createSync(recursive: true);
  // (`from <number>`: one sheet of the spatters from that number on.)
  final from = args.indexOf('from');
  if (from >= 0) {
    final n = int.parse(args[from + 1]);
    final list = [
      for (final s in spatterLibrary)
        if (s.number >= n) s,
    ];
    final name = 'spatter_from_${n}_${colour.name}.png';
    File('$out/$name')
        .writeAsBytesSync(encodePng(sheet(list, colour, dried, 0x8A8A84)));
    stdout.writeln(name);
    return;
  }
  for (final g in SpatterGroup.values) {
    final list = [
      for (final s in spatterLibrary)
        if (s.group == g) s,
    ];
    if (list.isEmpty) continue;
    final name = 'spatter_${g.name}_${colour.name}${dried ? '_dried' : ''}.png';
    File('$out/$name')
        .writeAsBytesSync(encodePng(sheet(list, colour, dried, 0x8A8A84)));
    stdout.writeln('$name: ${list.first.number}-${list.last.number}');
  }
}
