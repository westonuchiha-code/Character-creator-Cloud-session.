import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_forge/src/library.dart';
import 'package:pixel_kit/pixel_kit.dart';

void main() {
  test('a sprite file on disk opens and saves back', () async {
    final dir = Directory.systemTemp.createTempSync('pf');
    final path = '${dir.path}/deck.pixelforge.json';
    final s = Sprite.blank(3, 2)..cel(0, 0)[4] = 0xFFFF0000;
    await saveSpriteFile(s, path);
    final back = await openSpriteFile(path);
    expect(back.width, 3);
    expect(back.cel(0, 0)[4], 0xFFFF0000);
    back.cel(0, 0)[0] = 0xFF00FF00;
    await saveSpriteFile(back, path);
    expect((await openSpriteFile(path)).cel(0, 0)[0], 0xFF00FF00);
    dir.deleteSync(recursive: true);
  });
}
