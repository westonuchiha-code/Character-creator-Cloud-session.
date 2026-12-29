// Puts the sheet of skin marks into the code (skin_marks.g.dart): the
// painted one (skin_marks.png) when it is here, else the stand-in.
//   dart run tool/skin_marks/embed.dart
import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;

void main() {
  const at = 'tool/skin_marks';
  final own = File('$at/skin_marks.png');
  final from = own.existsSync() ? own : File('$at/skin_marks_stand_in.png');
  final sheet = img.decodePng(from.readAsBytesSync())!;
  if (sheet.width != 256 || sheet.height != 256 || sheet.numChannels != 4) {
    throw StateError('${from.path} is not 256 x 256 with clear round it');
  }
  final text = base64Encode(img.encodePng(sheet, level: 9));
  final b = StringBuffer()
    ..writeln('// The skin marks: 4 x 4, each 64 px, clear round them.')
    ..writeln('// (Made by tool/skin_marks/embed.dart from ')
    ..writeln('// ${from.uri.pathSegments.last}.)')
    ..writeln('const skinMarksPng =');
  for (var i = 0; i < text.length; i += 76) {
    final end = i + 76 >= text.length;
    b.writeln(
      "    '${text.substring(i, end ? text.length : i + 76)}'"
      "${end ? ';' : ''}",
    );
  }
  File('lib/src/facet/realistic/skin_marks.g.dart')
      .writeAsStringSync(b.toString().replaceAll('from \n', 'from\n'));
  stdout.writeln('from ${from.path}');
}
