// Writes every font's files: dart run tool/export_fonts.dart <folder>
// (<id>.ttf, <id>.png glyph sheet, .fnt, .bmfont.json, .font.json)
import 'dart:convert';
import 'dart:io';

import 'package:font_kit/font_kit.dart';

void main(List<String> args) {
  final dir = Directory(args.isEmpty ? '.' : args.first)
    ..createSync(recursive: true);
  for (final info in allFonts) {
    final font = info.build();
    final n = font.name;
    File('${dir.path}/$n.ttf').writeAsBytesSync(exportTtf(font, family: n));
    final bm = exportBmFont(font, pageFile: '$n.png');
    File('${dir.path}/$n.png').writeAsBytesSync(bm.png);
    File('${dir.path}/$n.fnt').writeAsStringSync(bm.fnt);
    File('${dir.path}/$n.bmfont.json').writeAsStringSync(bmFontJsonText(bm));
    File('${dir.path}/$n.font.json').writeAsStringSync(
      const JsonEncoder.withIndent(' ').convert(font.toJson()),
    );
    stdout.writeln('$n: ${font.glyphs.length} glyphs');
  }
  stdout.writeln('Wrote ${allFonts.length} fonts to ${dir.path}');
}
