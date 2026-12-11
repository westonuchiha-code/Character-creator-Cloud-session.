// Writes the code-drawn room pictures that have no Pixel Forge file yet
// into assets/art/ (a new object's pictures), adds them to originals.txt
// and their colours to room_art.palette.json, leaving every existing file
// (and your edits) alone; then run tool/bake_art.dart:
//   flutter test tool/export_new_art_test.dart
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_kit/pixel_kit.dart' as pk;
import 'package:room_kit/src/art_files.dart';
import 'package:room_kit/src/skater_art.dart';

void main() {
  test('export the new room pictures', () {
    final dir = Directory('assets/art');
    roomTextures.length; // builds every texture, which registers the generators
    final ids = [
      for (final id in roomArtGenerators.keys)
        if (!File('${dir.path}/$id.pixelforge.json').existsSync()) id,
    ]..sort();
    final palFile = File('${dir.path}/room_art.palette.json');
    final pal = pk.Palette.fromJson(jsonDecode(palFile.readAsStringSync()));
    final colours = [...pal.colors];
    final originals = StringBuffer();
    for (final id in ids) {
      final g = roomArtGenerators[id]!;
      final s = pk.Sprite.blank(g.w, g.h);
      s.layers.first.name = id;
      final px = g.draw();
      s.cel(0, 0).setAll(0, px);
      for (final c in px) {
        if (pk.alphaOf(c) > 0 && !colours.contains(c)) colours.add(c);
      }
      final text = jsonEncode(s.toJson());
      File('${dir.path}/$id.pixelforge.json').writeAsStringSync(text);
      originals.writeln('$id ${artFileHash(text)}');
    }
    File('${dir.path}/originals.txt')
        .writeAsStringSync(originals.toString(), mode: FileMode.append);
    palFile.writeAsStringSync(
      jsonEncode(pk.Palette(pal.name, colours).toJson()),
    );
    print('wrote ${ids.length} new pictures');
  });
}
