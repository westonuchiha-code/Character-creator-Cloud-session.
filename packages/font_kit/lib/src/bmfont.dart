import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'font.dart';

/// A glyph sheet (white dots on a clear PNG) with its BMFont-style metrics,
/// the format most game engines load.
class BmFontExport {
  BmFontExport(this.png, this.json, this.fnt, this.width, this.height);

  /// The sheet picture.
  final Uint8List png;

  /// Metrics in BMFont's JSON layout (info, common, pages, chars, kernings).
  final Map<String, dynamic> json;

  /// The same metrics in BMFont's text (.fnt) layout.
  final String fnt;
  final int width, height;
}

/// Packs every glyph into a sheet [sheetWidth] dots wide (1 dot apart).
/// [pageFile] is the picture's file name the metrics point to.
BmFontExport exportBmFont(
  PixelFont font, {
  int sheetWidth = 256,
  String pageFile = '',
  int padding = 1,
}) {
  final file = pageFile.isEmpty
      ? '${font.name.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.png'
      : pageFile;
  final cps = font.codePoints;
  final pos = <int, (int, int)>{};
  var x = padding, y = padding, rowH = 0;
  for (final cp in cps) {
    final g = font.glyphs[cp]!;
    if (g.width == 0 || g.isBlank) continue;
    if (x + g.width + padding > sheetWidth) {
      x = padding;
      y += rowH + padding;
      rowH = 0;
    }
    pos[cp] = (x, y);
    x += g.width + padding;
    rowH = math.max(rowH, g.height);
  }
  var h = y + rowH + padding;
  // Round the height up to a multiple of 4 (some loaders like that).
  h = (h + 3) & ~3;
  final image = img.Image(width: sheetWidth, height: h, numChannels: 4);
  for (final e in pos.entries) {
    final g = font.glyphs[e.key]!;
    for (var gy = 0; gy < g.height; gy++) {
      for (var gx = 0; gx < g.width; gx++) {
        if (g.ink(gx, gy)) {
          image.setPixelRgba(
            e.value.$1 + gx,
            e.value.$2 + gy,
            255,
            255,
            255,
            255,
          );
        }
      }
    }
  }
  final chars = <Map<String, dynamic>>[];
  for (final cp in cps) {
    final g = font.glyphs[cp]!;
    final p = pos[cp];
    chars.add({
      'id': cp,
      'char': String.fromCharCode(cp),
      'x': p?.$1 ?? 0,
      'y': p?.$2 ?? 0,
      'width': p == null ? 0 : g.width,
      'height': p == null ? 0 : g.height,
      'xoffset': g.left,
      'yoffset': g.top,
      'xadvance': g.advance,
      'page': 0,
      'chnl': 15,
    });
  }
  final kernings = [
    for (final e
        in (font.kerning.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key))))
      {'first': e.key >> 21, 'second': e.key & 0x1FFFFF, 'amount': e.value},
  ];
  final info = {
    'face': font.name,
    'size': font.cellHeight,
    'bold': 0,
    'italic': 0,
    'charset': '',
    'unicode': 1,
    'stretchH': 100,
    'smooth': 0,
    'aa': 1,
    'padding': [0, 0, 0, 0],
    'spacing': [padding, padding],
  };
  final common = {
    'lineHeight': font.lineHeight,
    'base': font.ascent,
    'scaleW': sheetWidth,
    'scaleH': h,
    'pages': 1,
    'packed': 0,
  };
  final json = <String, dynamic>{
    'info': info,
    'common': common,
    'pages': [file],
    'chars': chars,
    'kernings': kernings,
  };
  final fnt = StringBuffer()
    ..writeln(
      'info face="${font.name}" size=${font.cellHeight} bold=0 italic=0 '
      'charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 '
      'spacing=$padding,$padding',
    )
    ..writeln(
      'common lineHeight=${font.lineHeight} base=${font.ascent} '
      'scaleW=$sheetWidth scaleH=$h pages=1 packed=0',
    )
    ..writeln('page id=0 file="$file"')
    ..writeln('chars count=${chars.length}');
  for (final c in chars) {
    fnt.writeln(
      'char id=${c['id']} x=${c['x']} y=${c['y']} width=${c['width']} '
      'height=${c['height']} xoffset=${c['xoffset']} yoffset=${c['yoffset']} '
      'xadvance=${c['xadvance']} page=0 chnl=15',
    );
  }
  fnt.writeln('kernings count=${kernings.length}');
  for (final k in kernings) {
    fnt.writeln(
      'kerning first=${k['first']} second=${k['second']} amount=${k['amount']}',
    );
  }
  return BmFontExport(
    img.encodePng(image),
    json,
    fnt.toString(),
    sheetWidth,
    h,
  );
}

/// [BmFontExport.json] as text.
String bmFontJsonText(BmFontExport e) =>
    const JsonEncoder.withIndent(' ').convert(e.json);
