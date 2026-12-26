// Our fonts as game files (font_export.dart): every font exported and
// read back the way a game would: the list file, a TrueType file that
// parses and maps the font's characters, a glyph sheet whose metrics
// (.fnt and JSON) point at ink inside the picture. From the Fonts page
// with a controller, and in the Game pack.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/fonts/font_export.dart';
import 'package:character_creator/src/fonts/fonts_page.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/theme.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:font_kit/font_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

/// Reads the fonts in [dir] back from the list file alone; their ids.
Future<List<String>> readBack(Directory dir) async {
  Uint8List read(String name) {
    final f = File('${dir.path}/$name');
    expect(f.existsSync(), isTrue, reason: name);
    return f.readAsBytesSync();
  }

  final list = (jsonDecode(utf8.decode(read(fontsListFile))) as Map)
      .cast<String, Object?>();
  expect(list['kind'], 'fonts');
  expect(list['version'], 1);
  final ids = <String>[];
  for (final f in (list['fonts']! as List).cast<Map>()) {
    final id = f['id'] as String;
    ids.add(id);
    final font = buildFontById(id)!;
    for (final k in ['ttf', 'sheet', 'fnt', 'bmfontJson']) {
      expect(
        read((f[k] as Map)['file'] as String).length,
        (f[k] as Map)['bytes'],
        reason: '$id $k',
      );
    }
    // The TrueType file: whole (checksums), every character mapped, the
    // em the font's cell so dots land on pixels.
    final ttf = TtfFile.parse(read((f['ttf'] as Map)['file'] as String));
    final cmap = ttf.cmap;
    for (final cp in font.codePoints.where((c) => c <= 0xFFFF)) {
      expect(cmap, contains(cp), reason: '$id U+${cp.toRadixString(16)}');
    }
    expect(ttf.unitsPerEm % (f['cellHeight'] as int), 0, reason: id);
    // The sheet: the picture is the size the metrics say.
    final sheet = f['sheet'] as Map;
    final codec = await ui.instantiateImageCodec(read(sheet['file'] as String));
    final img = (await codec.getNextFrame()).image;
    expect(
      (img.width, img.height),
      (sheet['width'], sheet['height']),
      reason: id,
    );
    final px = (await img.toByteData())!;
    final w = img.width, h = img.height;
    img.dispose();
    bool ink(int x, int y) => px.getUint8((y * w + x) * 4 + 3) != 0;
    // The JSON metrics: every glyph's box inside the picture, ink in it
    // where the font has ink, and the font's own advance.
    final bm = jsonDecode(utf8.decode(read('$id.bmfont.json'))) as Map;
    expect((bm['pages'] as List).single, sheet['file']);
    expect((bm['common'] as Map)['lineHeight'], f['lineHeight']);
    expect((bm['common'] as Map)['base'], f['base']);
    final chars = (bm['chars'] as List).cast<Map>();
    expect(chars.length, f['glyphs']);
    expect(chars.length, font.codePoints.length);
    var drawn = 0;
    for (final c in chars) {
      final g = font.glyphs[c['id']]!;
      expect(c['xadvance'], g.advance, reason: '$id ${c['char']}');
      final cw = c['width'] as int, ch = c['height'] as int;
      if (cw == 0) continue;
      final x = c['x'] as int, y = c['y'] as int;
      expect(
        x >= 0 && y >= 0 && x + cw <= w && y + ch <= h,
        isTrue,
        reason: '$id ${c['char']} in the sheet',
      );
      for (var gy = 0; gy < ch; gy++) {
        for (var gx = 0; gx < cw; gx++) {
          if (ink(x + gx, y + gy) != g.ink(gx, gy)) {
            fail('$id ${c['char']}: dot $gx,$gy differs from the font');
          }
        }
      }
      drawn++;
    }
    expect(drawn, greaterThan(50), reason: id);
    // The text metrics: the same glyphs, a line each.
    final fnt = utf8.decode(read('$id.fnt')).split('\n');
    expect(fnt.where((l) => l.startsWith('char id=')).length, chars.length);
    expect(
      fnt.firstWhere((l) => l.startsWith('page')),
      contains('file="${sheet['file']}"'),
    );
    final a = chars.firstWhere((c) => c['char'] == 'A');
    expect(
      fnt,
      contains(
        startsWith(
          'char id=65 x=${a['x']} y=${a['y']} '
          'width=${a['width']} height=${a['height']} ',
        ),
      ),
    );
  }
  return ids;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every font exported reads back as a game reads it', () async {
    final tmp = await Directory.systemTemp.createTemp('fonts');
    addTearDown(() => tmp.delete(recursive: true));
    final files = fontSetJob(null);
    expect(files.length, allFonts.length * 4 + 1);
    for (final e in files.entries) {
      File('${tmp.path}/${e.key}').writeAsBytesSync(e.value);
    }
    expect(await readBack(tmp), [for (final f in allFonts) f.id]);
    // (Small enough for any pack.)
    final total = files.values.fold(0, (a, b) => a + b.length);
    printOnFailure('fonts: $total bytes');
    expect(total, lessThan(4 << 20));
    // The files are font_kit's own exports.
    final dialog = buildFontById('dialog')!;
    expect(files['dialog.ttf'], exportTtf(dialog));
    expect(
      files['dialog.png'],
      exportBmFont(dialog, pageFile: 'dialog.png').png,
    );
  });

  test('a sample line is drawn for each font', () {
    for (final f in allFonts) {
      final png = fontSampleJob((f.id, fontSample(f), 2, 0xFFFFFFFF));
      expect(png.length, greaterThan(100), reason: f.id);
    }
  });

  testWidgets('the Fonts page: one font, then all, controller only', (t) async {
    t.view.physicalSize = const Size(1240, 1080);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final tmp = (await t.runAsync(
      () => Directory.systemTemp.createTemp('fonts_page'),
    ))!;
    final locker = AssetLocker.atDirectory(
      'character_creator',
      Directory('${tmp.path}/locker'),
    );
    await t.pumpWidget(
      MaterialApp(
        theme: Cc.theme(),
        home: PadScope(
          focusFirst: true,
          child: Builder(
            builder: (context) {
              return FontsPage(
                locker: locker,
                place: () async =>
                    (fs: IoLockerFs(tmp), parent: '', shown: 'out'),
                build: (ids) async => fontSetJob(ids),
              );
            },
          ),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pump(const Duration(milliseconds: 30));
    }
    expect(t.takeException(), isNull);
    final state = t.state<FontsPageState>(find.byType(FontsPage));
    for (final f in allFonts.take(3)) {
      expect(find.textContaining(f.name), findsWidgets);
    }

    String? focusedText() {
      final c = FocusManager.instance.primaryFocus?.context;
      if (c == null) return null;
      String? s;
      void look(Element e) {
        if (s != null) return;
        if (e.widget is Text) s = (e.widget as Text).data;
        e.visitChildren(look);
      }

      (c as Element).visitChildren(look);
      return s;
    }

    Future<void> press(PadButton b) async {
      padScopes.last(b);
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
    }

    Future<void> done() async {
      for (var i = 0; i < 200 && state.busy; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump();
      }
      expect(state.busy, isFalse);
    }

    // The cursor starts on Export all; down to the second font, A.
    expect(focusedText(), startsWith('Export all'));
    await press(PadButton.down);
    expect(focusedText(), startsWith(allFonts[0].name));
    await press(PadButton.down);
    expect(focusedText(), startsWith(allFonts[1].name));
    await press(PadButton.south);
    await done();
    expect(state.message, contains('Saved ${allFonts[1].name}'));
    final dir = Directory('${tmp.path}/$fontsFolder');
    expect(await t.runAsync(() => readBack(dir)), [allFonts[1].id]);
    // Back up to Export all, A: all eight, the list file naming each.
    await press(PadButton.up);
    await press(PadButton.up);
    expect(focusedText(), startsWith('Export all'));
    await press(PadButton.south);
    await done();
    expect(state.message, contains('all ${allFonts.length} fonts'));
    expect(await t.runAsync(() => readBack(dir)), [
      for (final f in allFonts) f.id,
    ]);
    expect(t.takeException(), isNull);
    await t.runAsync(() => tmp.delete(recursive: true));
  });

  test('fonts in a game pack: listed, every file there, read back', () async {
    final tmp = await Directory.systemTemp.createTemp('fonts_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Fonts',
      things: const [],
      look: FacetLook.ps1,
      fonts: true,
      buildFonts: (ids) async => fontSetJob(ids),
    );
    final root = '${tmp.path}/${r.folder}';
    final list = jsonDecode(File('$root/pack.json').readAsStringSync()) as Map;
    final fonts = list['fonts'] as Map;
    expect(fonts['file'], 'fonts/fonts.json');
    final files = (fonts['files'] as Map).cast<String, int>();
    expect(files.length, allFonts.length * 4 + 1);
    expect(files, {
      for (final f in Directory('$root/fonts').listSync().whereType<File>())
        'fonts/${f.uri.pathSegments.last}': f.lengthSync(),
    });
    expect(
      await readBack(Directory('$root/fonts')),
      hasLength(allFonts.length),
    );
    // Not asked for: not there.
    final plain = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Plain',
      things: const [],
      look: FacetLook.ps1,
    );
    final p = jsonDecode(
      File('${tmp.path}/${plain.folder}/pack.json').readAsStringSync(),
    ) as Map;
    expect(p.containsKey('fonts'), isFalse);
    expect(
      Directory('${tmp.path}/${plain.folder}/fonts').existsSync(),
      isFalse,
    );
  });
}
