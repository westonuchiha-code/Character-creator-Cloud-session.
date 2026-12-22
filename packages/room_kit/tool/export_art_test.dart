// Writes every code-drawn room picture as a Pixel Forge file into
// assets/art/ (one `<id>.pixelforge.json` each, plus room_art.palette.json),
// then run tool/bake_art.dart. Only needed to regenerate from the code:
//   flutter test tool/export_art_test.dart
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_kit/pixel_kit.dart' as pk;
import 'package:room_kit/src/art_files.dart';
import 'package:room_kit/src/skater_art.dart';

void main() {
  test('export the room pictures', () {
    final dir = Directory('assets/art')..createSync(recursive: true);
    final all = <int, int>{};
    final originals = StringBuffer();
    roomTextures.length; // builds every texture, which registers the generators
    final ids = roomArtGenerators.keys.toList()..sort();
    for (final id in ids) {
      final g = roomArtGenerators[id]!;
      final s = pk.Sprite.blank(g.w, g.h);
      s.layers.first.name = id;
      final px = g.draw();
      s.cel(0, 0).setAll(0, px);
      for (final c in px) {
        if (pk.alphaOf(c) > 0) all[c] = (all[c] ?? 0) + 1;
      }
      final text = jsonEncode(s.toJson());
      File('${dir.path}/$id.pixelforge.json').writeAsStringSync(text);
      originals.writeln('$id ${artFileHash(text)}');
    }
    File('${dir.path}/originals.txt').writeAsStringSync(originals.toString());
    final colours = all.keys.toList()
      ..sort((a, b) => all[b]!.compareTo(all[a]!));
    File('${dir.path}/room_art.palette.json').writeAsStringSync(
      jsonEncode(pk.Palette('Room art colours', colours).toJson()),
    );
    print('wrote ${ids.length} pictures, ${colours.length} colours');
  });
}
