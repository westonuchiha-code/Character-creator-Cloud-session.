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

  test('a chosen part of the kit: every theme and style is the whole kit', () {
    final all = uiKitPieces(
      themes: [for (final t in uiThemes) t.id],
      styles: [for (final s in racingStyles) s.id],
    );
    expect(
      {for (final p in all) p.name},
      {for (final p in allUiPieces()) p.name},
    );
    expect({for (final p in all) p.name}.length, all.length);
    // One theme: its themed pieces and the plain ones, no racing HUD.
    final ps1 = uiKitPieces(themes: ['ps1']);
    expect(ps1.any((p) => p.group == racingGroup), isFalse);
    expect(ps1.any((p) => p.theme?.id == 'ps1'), isTrue);
    expect(ps1.any((p) => p.theme == null), isTrue);
    expect(ps1.every((p) => p.theme == null || p.theme!.id == 'ps1'), isTrue);
    // One racing style: only racing HUD pieces.
    final sim = uiKitPieces(styles: ['sim']);
    expect(sim, isNotEmpty);
    expect(sim.every((p) => p.group == racingGroup), isTrue);
    expect(uiKitPieces(), isEmpty);
  });

  test('the files in memory are the files exportPiece writes', () {
    final dir = Directory.systemTemp.createTempSync('game_ui');
    addTearDown(() => dir.deleteSync(recursive: true));
    final files = uiKitFiles(themes: ['neon'], styles: ['retro']);
    exportUiKit(
      dir.path,
      pieces: uiKitPieces(themes: ['neon'], styles: ['retro']),
    );
    final onDisk = {
      for (final f in dir.listSync().whereType<File>())
        f.uri.pathSegments.last: f.readAsBytesSync(),
    };
    expect(files.keys.toSet(), {...onDisk.keys, uiKitListFile});
    for (final e in onDisk.entries) {
      expect(files[e.key], e.value, reason: e.key);
    }
    // The list file names every piece and its files.
    final list = jsonDecode(utf8.decode(files[uiKitListFile]!)) as Map;
    expect(list['kind'], 'game_ui');
    expect(list['themes'], ['neon']);
    expect(list['racingStyles'], ['retro']);
    expect(list['racingHud'], racingHudIndexFile);
    for (final p in (list['pieces'] as List).cast<Map>()) {
      expect(files, contains(p['image']));
      final side = jsonDecode(utf8.decode(files[p['sidecar']]!)) as Map;
      expect(side['format'], 'ui-piece/1');
      expect(side['name'], p['name']);
      if (p['editable'] != null) expect(files, contains(p['editable']));
    }
  });

  test('information, saved things, Start and Select in the files', () {
    final files = uiKitFiles(themes: ['ps1']);
    Map side(String id) =>
        jsonDecode(utf8.decode(files['$id.ui.json']!)) as Map;
    for (final id in ['icon_about', 'icon_saved']) {
      expect((side(id)['frameWidth'], side(id)['frameHeight']), (16, 16));
      expect(side(id)['group'], 'Icons');
    }
    for (final id in ['start_button', 'select_button']) {
      expect(side(id)['frameNames'], ['up', 'pressed']);
      expect(side(id)['group'], 'Prompts');
    }
    // Told apart, from each other and from the plain pill.
    final looks = {
      for (final id in [
        'icon_about', 'icon_saved', 'icon_save', 'start_button', //
        'select_button', 'pill',
      ])
        base64Encode(files['$id.png']!),
    };
    expect(looks, hasLength(6));
  });
}
