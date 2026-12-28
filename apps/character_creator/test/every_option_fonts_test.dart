// Every option of the Fonts page reaches its files: each font picked by
// itself is exported as the page does and read back (every character in
// the .ttf drawn as the font has it, the sheet and its metrics dot for
// dot), its files are the ones "Export all" writes, and no two fonts are
// drawn alike. A new font is covered the day it is added.
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/fonts/font_export.dart';
import 'package:character_creator/src/fonts/fonts_page.dart';
import 'package:character_creator/src/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_kit/font_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'font_export_test.dart' show readBack;

void main() {
  testWidgets('every font by itself', (t) async {
    final tmp = Directory.systemTemp.createTempSync('fonts_every');
    addTearDown(() => tmp.deleteSync(recursive: true));
    late Directory into;
    await t.pumpWidget(
      MaterialApp(
        theme: Cc.theme(),
        home: FontsPage(
          locker: AssetLocker.atDirectory(
            'character_creator',
            Directory('${tmp.path}/locker'),
          ),
          place: () async => (fs: IoLockerFs(into), parent: '', shown: 'out'),
          build: (ids) async => fontSetJob(ids),
        ),
      ),
    );
    final page = t.state<FontsPageState>(find.byType(FontsPage));
    final all = fontSetJob(null);
    final drawn = <String, String>{};
    for (final f in allFonts) {
      into = Directory('${tmp.path}/${f.id}')..createSync();
      await t.runAsync(() => page.export([f.id]));
      expect(page.message, startsWith('Saved ${f.name}'));
      final dir = Directory('${into.path}/$fontsFolder');
      expect(await t.runAsync(() => readBack(dir)), [f.id]);
      final files = [
        for (final e in dir.listSync().cast<File>()) e.uri.pathSegments.last,
      ];
      expect(files, hasLength(5), reason: '$files');
      for (final name in files) {
        if (name == fontsListFile) continue;
        expect(
          File('${dir.path}/$name').readAsBytesSync(),
          all[name],
          reason: name,
        );
      }
      // The .ttf's letters: an outline wherever the font has ink.
      final font = buildFontById(f.id)!;
      final ttf = TtfFile.parse(
        File('${dir.path}/${f.id}.ttf').readAsBytesSync(),
      );
      final cmap = ttf.cmap;
      for (final cp in font.codePoints.where((c) => c <= 0xFFFF)) {
        final g = font.glyphs[cp]!;
        var ink = false;
        for (var y = 0; y < g.height && !ink; y++) {
          for (var x = 0; x < g.width && !ink; x++) {
            ink = g.ink(x, y);
          }
        }
        expect(
          ttf.outline(cmap[cp]!).isNotEmpty,
          ink,
          reason: '${f.id} U+${cp.toRadixString(16)}',
        );
      }
      final look = [
        for (final c in 'AGRSaegr0123'.codeUnits) '${ttf.outline(cmap[c]!)}',
      ].join();
      expect(drawn[look], isNull, reason: '${f.id} is drawn as ${drawn[look]}');
      drawn[look] = f.id;
    }
  });
}
