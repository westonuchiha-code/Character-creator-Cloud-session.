// Every room picture read from its Pixel Forge file (assets/art, baked
// into art_files.g.dart) is the same texels the code draws.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/src/art_files.dart';
import 'package:room_kit/src/art_files.g.dart';
import 'package:room_kit/src/skater_art.dart';

void main() {
  test('loaded pictures match the code-drawn ones', () {
    roomTextures.length;
    final originals = {
      for (final l in File('assets/art/originals.txt').readAsLinesSync())
        if (l.contains(' ')) l.split(' ')[0]: l.split(' ')[1],
    };
    expect(originals.length, roomArtGenerators.length);
    expect(roomArtGenerators.length, greaterThan(60));
    for (final id in roomArtGenerators.keys) {
      expect(roomArtFiles.containsKey(id), isTrue, reason: '$id has no file');
      final g = roomArtGenerators[id]!;
      final code = g.draw();
      final file = decodeArtFile(id, roomArtFiles[id]!, g.w, g.h);
      // (A file edited in Pixel Forge no longer matches the code: fine.)
      if (artFileHash(roomArtFiles[id]!) != originals[id]) continue;
      expect(file, code, reason: '$id: file texels differ from the code');
      final loaded = roomTextures[id]!;
      for (var i = 0; i < code.length; i++) {
        expect(loaded.clear[i] == 1, code[i] == 0, reason: '$id clear $i');
        if (code[i] != 0) expect(loaded.pixels[i], code[i], reason: id);
      }
    }
  });

  test('every file in assets/art is baked', () {
    final names = Directory('assets/art')
        .listSync()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.pixelforge.json'))
        .map((n) => n.replaceAll('.pixelforge.json', ''))
        .toSet();
    expect(roomArtFiles.keys.toSet(), names);
    for (final n in names) {
      expect(
        File('assets/art/$n.pixelforge.json').readAsStringSync().trim(),
        roomArtFiles[n],
        reason: '$n changed: run tool/bake_art.dart',
      );
    }
  });
}
