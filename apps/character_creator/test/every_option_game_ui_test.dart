// Every option of the Game UI page reaches its files: each piece in each
// theme, and the racing HUD in each style (the Retro Pixel one in each of
// its themes), exported as the page does and read back: the picture is
// the piece dot for dot, its description fits it, no file is written over
// by another piece's, every file one names is there, and a theme or a
// style is one to see. "Export all" writes every one of them too. A new
// piece, theme or style is covered the day it is added.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/game_ui_page.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'every_option_effects_test.dart' show filesNamed, readPng;

void main() {
  testWidgets('every piece in every theme and style', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('ui_every');
    addTearDown(() => dir.deleteSync(recursive: true));
    Exports.folderOverride = Directory('${dir.path}/exports');
    addTearDown(() => Exports.folderOverride = null);
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => const Scaffold(body: GameUiPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final page = tester.state<GameUiPageState>(find.byType(GameUiPage));

    final problems = <String>[];
    final written = <String, (UiPiece, Uint8List)>{};
    // (A themed piece's pictures: what theme each is.)
    final looks = <String, Map<String, String>>{};
    // (Each racing style's pictures, together.)
    final styles = <String, List<int>>{};
    final folder = (await tester.runAsync(GameUiPageState.folder))!;
    for (var g = 0; g < uiGroups.length; g++) {
      page.group = g;
      for (var s = 0; s < (page.racing ? racingStyles.length : 1); s++) {
        if (page.racing) page.styleAt = s;
        for (var t = 0; t < page.themes.length; t++) {
          page.themeAt = t;
          final list = page.shown;
          final at = '${uiGroups[g]}, ${page.style.id}, ${page.theme.id}';
          expect(list, isNotEmpty, reason: at);
          for (final p in list) {
            final done = written[p.name];
            // (Its own colours: the same piece in every theme.)
            if (done != null && identical(done.$1, p)) continue;
            await tester.runAsync(() async {
              expect(await page.exportList([p]), 1);
              final what = '${p.name} ($at)';
              final png = File('${folder.path}/${p.name}.png');
              final bytes = png.readAsBytesSync();
              if (done != null && !listEquals(done.$2, bytes)) {
                problems.add('$what: another piece has its file');
              }
              written[p.name] = (p, bytes);
              final (w, h, px) = await readPng(png);
              final sheet = p.sheet;
              if (w != sheet.w || h != sheet.h) {
                problems.add('$what: $w x $h, not ${sheet.w} x ${sheet.h}');
                return;
              }
              for (var i = 0; i < w * h; i++) {
                final c = sheet.px[i], a = c >>> 24;
                if (px[i * 4 + 3] != a ||
                    (a == 255 &&
                        (px[i * 4] != (c >> 16 & 255) ||
                            px[i * 4 + 1] != (c >> 8 & 255) ||
                            px[i * 4 + 2] != (c & 255)))) {
                  problems.add(
                    '$what: its picture differs at ${i % w}, '
                    '${i ~/ w}',
                  );
                  break;
                }
              }
              if (!px.indexed.any((e) => e.$1 % 4 == 3 && e.$2 > 0)) {
                problems.add('$what: nothing drawn');
              }
              final j = jsonDecode(
                File('${folder.path}/${p.name}.ui.json').readAsStringSync(),
              ) as Map;
              final frames = j['frameCount'] as int;
              if ((j['frameWidth'] as int) * frames != w ||
                  j['frameHeight'] != h ||
                  j['theme'] != p.theme?.id) {
                problems.add('$what: its description does not fit it');
              }
              for (final k in [
                'frameNames',
                'glyphs',
                'glyphWidths',
                'frameDurationsMs',
              ]) {
                final v = j[k];
                if (v != null && (v as List).length != frames) {
                  problems.add('$what: ${v.length} $k for $frames frames');
                }
              }
              for (final f in filesNamed(j)) {
                if (!File('${folder.path}/$f').existsSync()) {
                  problems.add('$what: names $f, not there');
                }
              }
              final look = base64Encode(px);
              if (p.theme != null) {
                final same = looks.putIfAbsent(p.id, () => {})[look];
                if (same != null) problems.add('$what looks as in $same');
                looks[p.id]![look] = p.theme!.id;
              }
              if (page.racing) (styles[page.style.id] ??= []).addAll(bytes);
            });
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
    expect(styles.keys, [for (final s in racingStyles) s.id]);
    expect(
      {for (final b in styles.values) base64Encode(b)},
      hasLength(racingStyles.length),
      reason: 'two styles alike',
    );
    // The racing HUD's list names every style, and files that are there.
    final hud = jsonDecode(
      File('${folder.path}/$racingHudIndexFile').readAsStringSync(),
    );
    for (final f in filesNamed(hud)) {
      expect(File('${folder.path}/$f').existsSync(), isTrue, reason: f);
    }
    // Export all: every piece the page offers.
    expect({for (final p in allUiPieces()) p.name}, written.keys.toSet());
    // ignore: avoid_print
    print('${written.length} pieces read back');
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
