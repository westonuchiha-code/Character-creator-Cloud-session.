import 'dart:convert';
import 'dart:io';

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:pixel_kit/pixel_kit.dart';
import 'package:test/test.dart';

void main() {
  test('every piece builds, every group has pieces, names are unique', () {
    final all = allUiPieces();
    final names = all.map((p) => p.name).toSet();
    expect(names.length, all.length, reason: 'unique file names');
    for (final t in uiThemes) {
      final groups = uiPieces(t).map((p) => p.group).toSet();
      expect(groups, containsAll(uiGroups), reason: t.id);
    }
    for (final p in all) {
      expect(p.frames, isNotEmpty, reason: p.name);
      for (final f in p.frames) {
        expect((f.w, f.h), (p.width, p.height), reason: p.name);
        expect(
          f.px.any((c) => alphaOf(c) != 0),
          isTrue,
          reason: '${p.name} has ink',
        );
      }
      final names = p.frameNames;
      if (names != null) expect(names.length, p.frames.length, reason: p.name);
      if (p.kind == UiKind.glyphs) {
        expect(p.glyphs!.length, p.frames.length, reason: p.name);
        expect(p.glyphWidths!.length, p.frames.length, reason: p.name);
      }
      if (p.kind == UiKind.animation) {
        expect(p.durationsMs!.length, p.frames.length, reason: p.name);
      }
      final s = p.slice;
      if (s != null) {
        expect(s.left + s.right, lessThan(p.width), reason: p.name);
        expect(s.top + s.bottom, lessThanOrEqualTo(p.height), reason: p.name);
        // The demo stretches without trouble.
        expect(p.demo.first.w, p.demoSize!.$1, reason: p.name);
      }
    }
  });

  test('every piece exports: PNG strip, ui.json, Pixel Forge sprite', () {
    final dir = Directory.systemTemp.createTempSync('game_ui');
    addTearDown(() => dir.deleteSync(recursive: true));
    final pieces = [
      for (final t in uiThemes.take(2)) ...themedPieces(t),
      ...plainPieces(),
    ];
    expect(exportUiKit(dir.path, pieces: pieces), pieces.length);
    for (final p in pieces) {
      final side = jsonDecode(
        File('${dir.path}/${p.name}.ui.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(side['format'], 'ui-piece/1');
      expect(side['frameCount'], p.frames.length);
      expect(side['image'], '${p.name}.png');
      final png = File('${dir.path}/${p.name}.png').readAsBytesSync();
      expect(png.sublist(1, 4), 'PNG'.codeUnits);
      final sprite = Sprite.fromJson(
        jsonDecode(
          File('${dir.path}/${p.name}.pixelforge.json').readAsStringSync(),
        ),
      );
      expect(sprite.frames.length, p.frames.length);
      expect(sprite.flatten(0), p.frames.first.px, reason: p.name);
    }
    for (final t in uiThemes.take(2)) {
      expect(File('${dir.path}/ui_${t.id}.palette.json').existsSync(), isTrue);
    }
  });
}
