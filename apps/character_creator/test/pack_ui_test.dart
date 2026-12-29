// The Game UI kit in the game pack: the themes and racing HUD styles
// ticked go in `ui/` as the Game UI page writes them, with `ui.json`;
// read back from the pack the way a game would.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/game_pack_page.dart';
import 'package:character_creator/src/theme.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a theme and a racing style packed: listed, read back', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_ui');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'UI',
      things: const [],
      look: FacetLook.ps1,
      uiThemes: ['parchment'],
      uiStyles: ['lcd'],
      buildUi: (job) async => packUiJob(job),
    );
    final root = '${tmp.path}/${r.folder}';
    final pack = jsonDecode(File('$root/pack.json').readAsStringSync()) as Map;
    final entry = pack['ui'] as Map;
    expect(entry['file'], 'ui/ui.json');
    expect(entry['themes'], ['parchment']);
    expect(entry['racingStyles'], ['lcd']);
    // Every file of ui/ is listed with its size, and nothing else.
    final files = (entry['files'] as Map).cast<String, int>();
    expect(files, {
      for (final f in Directory('$root/ui').listSync().whereType<File>())
        'ui/${f.uri.pathSegments.last}': f.lengthSync(),
    });
    // A game: the list file, then each piece's picture and description.
    final list =
        jsonDecode(File('$root/${entry['file']}').readAsStringSync()) as Map;
    expect(list['kind'], 'game_ui');
    final pieces = (list['pieces'] as List).cast<Map>();
    final want = uiKitPieces(themes: ['parchment'], styles: ['lcd']);
    expect([for (final p in pieces) p['name']], [for (final p in want) p.name]);
    final groups = {for (final p in pieces) p['group']};
    expect(groups, containsAll(['Arrows', 'Windows', 'Icons', racingGroup]));
    for (final p in pieces) {
      final side = jsonDecode(
        File('$root/ui/${p['sidecar']}').readAsStringSync(),
      ) as Map;
      expect(side['format'], 'ui-piece/1');
      expect(side['image'], p['image']);
      final codec = await ui.instantiateImageCodec(
        File('$root/ui/${p['image']}').readAsBytesSync(),
      );
      final img = (await codec.getNextFrame()).image;
      expect(
        (img.width, img.height),
        (
          (side['frameWidth'] as int) * (side['frameCount'] as int),
          side['frameHeight'],
        ),
        reason: '${p['name']}',
      );
      img.dispose();
    }
    // The racing HUD's index came with its pieces; the theme's palette
    // with the themed ones.
    expect(files, contains('ui/${list['racingHud']}'));
    expect(files, contains('ui/ui_parchment.palette.json'));
    // The pieces are the Game UI page's own files.
    final arrow = want.firstWhere((p) => p.group == 'Arrows');
    expect(
      File('$root/ui/${arrow.name}.png').readAsBytesSync(),
      pieceFiles(arrow)['${arrow.name}.png'],
    );
  });

  test('the touch controls of a style alone packed, read back', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_ui');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Touch',
      things: const [],
      look: FacetLook.ps1,
      uiTouch: ['arcade'],
      buildUi: (job) async => packUiJob(job),
    );
    final root = '${tmp.path}/${r.folder}';
    Map read(String f) =>
        jsonDecode(File('$root/$f').readAsStringSync()) as Map;
    final entry = read('pack.json')['ui'] as Map;
    expect(entry['racingStyles'], isEmpty);
    expect(entry['touchStyles'], ['arcade']);
    final list = read(entry['file'] as String);
    expect(list['touchStyles'], ['arcade']);
    expect(
      {for (final p in (list['pieces'] as List).cast<Map>()) p['id']},
      {for (final s in touchSpecs) 'arcade_${s.kind}'},
    );
    // Their places: the style's layout.
    final style = (read('ui/${list['racingHud']}')['styles'] as List)
        .cast<Map>()
        .firstWhere((s) => s['id'] == 'arcade');
    for (final l in (style['layout'] as List).cast<Map>()) {
      if (l['touch'] == null) continue;
      final side = read('ui/${l['id']}.ui.json');
      expect(side['frameNames'], contains(l['frame']));
      expect(File('$root/ui/${side['image']}').existsSync(), isTrue);
    }
  });

  test('nothing ticked: no ui folder, no ui key', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_ui');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Plain',
      things: const [],
      look: FacetLook.ps1,
    );
    final root = '${tmp.path}/${r.folder}';
    final pack = jsonDecode(File('$root/pack.json').readAsStringSync()) as Map;
    expect(pack.containsKey('ui'), isFalse);
    expect(Directory('$root/ui').existsSync(), isFalse);
  });

  testWidgets('the page: places, fonts and Game UI tick boxes pack with '
      'nothing saved', (t) async {
    t.view.physicalSize = const Size(1240, 1080);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final tmp = (await t.runAsync(
      () => Directory.systemTemp.createTemp('pack_ui_page'),
    ))!;
    final locker = AssetLocker.atDirectory(
      'character_creator',
      Directory('${tmp.path}/locker'),
    );
    final out = Directory('${tmp.path}/out')..createSync();
    await t.pumpWidget(
      MaterialApp(
        theme: Cc.theme(),
        home: GamePackPage(
          locker: locker,
          look: FacetLook.ps1,
          place: () async => (fs: IoLockerFs(out), parent: '', shown: 'out'),
        ),
      ),
    );
    final state = t.state<GamePackPageState>(find.byType(GamePackPage));
    await t.runAsync(state.reload);
    await t.pump();
    expect(t.takeException(), isNull);
    // Nothing saved, and nothing ticked: the button waits.
    expect(state.anything, isFalse);
    expect(find.textContaining('Nothing saved'), findsOneWidget);
    // Each tick box is there (scrolled down to, in the page's order)
    // and ticks.
    for (final key in [
      'pack fonts',
      'pack place Sunny Court',
      'pack place Echo Cave',
      'pack ui ${uiThemes.first.id}',
      'pack hud ${racingStyles.last.id}',
      'pack touch ${racingStyles.first.id}',
    ]) {
      final box = find.byKey(ValueKey(key));
      await t.scrollUntilVisible(
        box,
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(box);
      await t.pump();
      expect(t.widget<CheckboxListTile>(box).value, isTrue, reason: key);
    }
    expect(state.withFonts, isTrue);
    expect(state.anything, isTrue);
    expect(
      state.picked,
      containsAll([
        GamePackPageState.placeId('Echo Cave'),
        GamePackPageState.uiThemeId(uiThemes.first.id),
        GamePackPageState.uiStyleId(racingStyles.last.id),
        GamePackPageState.uiTouchId(racingStyles.first.id),
      ]),
    );
    expect(t.takeException(), isNull);
    await t.runAsync(() => tmp.delete(recursive: true));
  });
}
