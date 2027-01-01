// The later effect groups (Driving...) in the creator: each its own
// group on the Effects screen reached with a controller, exported and
// read back, and in the game pack with the tyre smoke's colours.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/effects_page.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode, Key;

Future<ui.Image> _decode(List<int> png) async {
  final codec = await ui.instantiateImageCodec(Uint8List.fromList(png));
  return (await codec.getNextFrame()).image;
}

void main() {
  test('each later group holds its effects; tyre smoke takes colours', () {
    for (final g in moreEffectGroups.entries) {
      expect(effectGroups, contains(g.key));
      final items = effectItems().where((i) => i.group == g.key).toList();
      expect(items.map((i) => i.name), g.value.map((e) => e.name));
    }
    expect(effectGroups.last, moreEffectGroups.keys.last);
    final smoke = effectItems()
        .where((i) => i.name.startsWith('tyre_smoke'))
        .toList();
    expect(smoke, hasLength(4));
    for (final i in smoke) {
      expect(i.tintable, isTrue);
      expect(i.tints.keys, ['white', ...tyreSmokeTints.keys]);
    }
  });

  testWidgets('every later group: reached with the pad, each effect shown, one '
      'exported and read back', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('fx_more');
    addTearDown(() => dir.deleteSync(recursive: true));
    Exports.folderOverride = Directory('${dir.path}/exports');
    addTearDown(() => Exports.folderOverride = null);
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final factory = ModelFactory(inline: true);
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: false),
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: CharacterLibrary(services.storage)..loaded = true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final home = tester.state<CreatorHomeState>(find.byType(CreatorHome));
    Future<void> press(PadButton b) async {
      home.handlePad(b);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
    }

    // Start, down to Effects, A.
    await press(PadButton.start);
    for (
      var i = 0;
      i < 30 && find.byType(EffectsPage).evaluate().isEmpty;
      i++
    ) {
      final c = FocusManager.instance.primaryFocus?.context;
      String? t;
      void look(Element e) {
        if (t == null && e.widget is Text) t = (e.widget as Text).data;
        e.visitChildren(look);
      }

      (c as Element?)?.visitChildren(look);
      if (t == 'Effects') {
        await press(PadButton.south);
        break;
      }
      await press(PadButton.down);
    }
    await tester.pump(const Duration(milliseconds: 100));
    final page = tester.state<EffectsPageState>(find.byType(EffectsPage));
    final out = Directory('${dir.path}/exports/Effects');
    Map<String, Object?> read(String name) =>
        jsonDecode(File('${out.path}/$name.vfx.json').readAsStringSync())
            as Map<String, Object?>;

    // LB from the first group wraps to the last; on back through each.
    for (final g in moreEffectGroups.entries.toList().reversed) {
      await press(PadButton.l1);
      expect(effectGroups[page.group], g.key);
      expect(page.shown.map((i) => i.name), g.value.map((e) => e.name));
      for (var i = 1; i < g.value.length; i++) {
        await press(PadButton.down);
        expect(page.selected.name, g.value[i].name);
      }
      for (var i = 0; i < 40 && !page.loaded; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(page.loaded, isTrue);
      // A clean look: Select shows it, and exporting writes both looks.
      if (g.key == 'Hits') {
        page.pick('blunt_heavy');
        await tester.pump(const Duration(milliseconds: 60));
        expect(page.clean, isFalse, reason: 'its own look is the default');
        await press(PadButton.select);
        expect(page.inClean(page.selected), isTrue);
        for (var i = 0; i < 100 && !page.loaded; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(page.loaded, isTrue);
        await tester.runAsync(page.exportSelected);
        expect(read('blunt_heavy')['looks'], {'clean': 'blunt_heavy_clean'});
        expect(read('blunt_heavy')['effect'], containsPair('pixelScale', 2));
        final c = read('blunt_heavy_clean');
        expect(c['lookOf'], 'blunt_heavy');
        final img = (await tester.runAsync(
          () => _decode(
            File('${out.path}/blunt_heavy_clean.png').readAsBytesSync(),
          ),
        ))!;
        expect(img.width, 256 * (c['columns'] as int));
        await press(PadButton.select);
        expect(page.clean, isFalse);
        page.pick(g.value.last.name);
        await tester.pump(const Duration(milliseconds: 60));
      }
      // The last of the group exported: the sheet is as big as its
      // description says.
      final fx = g.value.last;
      await tester.runAsync(page.exportSelected);
      final j = read(fx.name);
      expect(j['frameCount'], fx.frames);
      expect(j['anchor'], fx.anchorName);
      final img = (await tester.runAsync(
        () => _decode(File('${out.path}/${fx.name}.png').readAsBytesSync()),
      ))!;
      expect(img.width, (j['frameWidth'] as int) * (j['columns'] as int));
      expect(img.height, (j['frameHeight'] as int) * (j['rows'] as int));
    }

    await press(PadButton.east);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(EffectsPage), findsNothing);
  });

  test('an effect packed on its own brings its clean look', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_clean');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Clean',
      things: const [],
      effects: const ['blunt_heavy', 'claw_light'],
      look: FacetLook.ps1,
      buildEffect: (n) async => packEffectJob(n),
    );
    expect(r.failed, isEmpty);
    final files = {
      for (final f in Directory('${tmp.path}/Clean/effects').listSync())
        f.uri.pathSegments.last,
    };
    expect(files, {
      for (final n in ['blunt_heavy', 'blunt_heavy_clean', 'claw_light']) ...[
        '$n.png',
        '$n.vfx.json',
      ],
    });
  });

  test('the game pack carries every one, and the tyre smoke in every '
      'colour; they read back', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_more');
    addTearDown(() => tmp.delete(recursive: true));
    final all = [for (final (n, _) in allPackEffects()) n];
    final byName = {
      for (final fx in moreEffects) fx.name: fx,
      for (final (fx, _) in moreVariants()) fx.name: fx,
    };
    final names = byName.keys.toList();
    expect(all, containsAll(names));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'More',
      things: const [],
      effects: names,
      look: FacetLook.ps1,
      buildEffect: (n) async => packEffectJob(n),
    );
    expect(r.failed, isEmpty);
    final list = jsonDecode(
      File('${tmp.path}/More/$packListFile').readAsStringSync(),
    ) as Map;
    final listed = <Map>[];
    void find(Object? o) {
      if (o is Map) {
        if (o['kind'] == 'effect') listed.add(o);
        o.values.forEach(find);
      } else if (o is List) {
        o.forEach(find);
      }
    }

    find(list);
    expect({for (final t in listed) t['name']}, names.toSet());
    for (final t in listed) {
      final png = File('${tmp.path}/More/${t['file']}');
      final side = File(
        '${tmp.path}/More/${((t['sidecars'] as Map)['vfx'] as Map)['file']}',
      );
      expect(png.lengthSync(), t['bytes'], reason: '${t['name']}');
      final j = jsonDecode(side.readAsStringSync()) as Map<String, Object?>;
      final fx = byName[t['name']]!;
      expect(j['name'], fx.name);
      expect(j['frameCount'], fx.frames);
      expect(j['frameWidth'], exportFrameSize(fx));
      final back = VfxEffect.fromJson(
        (j['effect'] as Map).cast<String, Object?>(),
      );
      expect(back.emitters, hasLength(fx.emitters.length));
      final img = await _decode(png.readAsBytesSync());
      expect(
        img.width,
        exportFrameSize(fx) * (j['columns'] as int),
        reason: fx.name,
      );
      expect(
        (j['columns'] as int) * (j['rows'] as int),
        greaterThanOrEqualTo(fx.frames),
      );
      expect(img.height, exportFrameSize(fx) * (j['rows'] as int));
    }
    final red = jsonDecode(
      utf8.decode(packEffectJob('tyre_smoke_heavy_red').json),
    ) as Map;
    expect(red['tint'], '#FFFF4040');
  });
}
