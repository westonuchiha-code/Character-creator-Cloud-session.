// Writes Dialog's files: dart run tool/export_dialog.dart <folder>
import 'dart:convert';
import 'dart:io';

import 'package:font_kit/font_kit.dart';

void main(List<String> args) {
  final dir = Directory(args.isEmpty ? '.' : args.first)
    ..createSync(recursive: true);
  final font = buildDialogFont();
  File('${dir.path}/Dialog.ttf').writeAsBytesSync(exportTtf(font));
  final bm = exportBmFont(font, pageFile: 'Dialog.png');
  File('${dir.path}/Dialog.png').writeAsBytesSync(bm.png);
  File('${dir.path}/Dialog.fnt').writeAsStringSync(bm.fnt);
  File('${dir.path}/Dialog.bmfont.json').writeAsStringSync(bmFontJsonText(bm));
  File(
    '${dir.path}/Dialog.font.json',
  ).writeAsStringSync(const JsonEncoder.withIndent(' ').convert(font.toJson()));
  stdout.writeln('Wrote Dialog.* to ${dir.path}');
}
