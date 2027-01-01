// The wasteland effects in the creator: their own group on the Effects
// screen reached with a controller, recoloured, exported and read back,
// and in the game pack in every colour.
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
  test('Wasteland: its own group, every wasteland effect, three tintable', () {
    final items = effectItems().where((i) => i.group == 'Wasteland').toList();
    expect(items.map((i) => i.name), wastelandEffects.map((e) => e.name));
    expect(effectGroups, contains('Wasteland'));
    for (final i in items) {
      expect(i.tintable, wastelandTintable.contains(i.name), reason: i.name);
      if (i.tintable) {
        expect(i.tints.keys, ['as made', ...shootingTints.keys]);
      }
    }
    expect(items.where((i) => i.tintable), hasLength(3));
  });

  testWidgets('Wasteland: reached with the pad, tinted, exported, read back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('fx_waste');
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

    // LB from the first group wraps to the last ones: back to Wasteland.
    for (
      var i = 0;
      i < effectGroups.length && effectGroups[page.group] != 'Wasteland';
      i++
    ) {
      await press(PadButton.l1);
    }
    expect(effectGroups[page.group], 'Wasteland');
    expect(page.shown.map((i) => i.name), wastelandEffects.map((e) => e.name));

    // Down to every one of them; each plays (its picture gets made).
    for (var i = 1; i < wastelandEffects.length; i++) {
      await press(PadButton.down);
      expect(page.selected.name, wastelandEffects[i].name);
    }
    for (var i = 0; i < 40 && !page.loaded; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(page.loaded, isTrue);

    // The last (the strike from the sky) exported: the sheet is as big
    // as its description says, with the time the blast starts.
    expect(page.selected.name, 'sky_strike');
    await tester.runAsync(page.exportSelected);
    final out = Directory('${dir.path}/exports/Effects');
    Map<String, Object?> read(String name) =>
        jsonDecode(File('${out.path}/$name.vfx.json').readAsStringSync())
            as Map<String, Object?>;
    final j = read('sky_strike');
    expect(j['anchor'], 'feet');
    expect(j['travelSeconds'], skyStrike.travelSeconds);
    final img = (await tester.runAsync(
      () => _decode(File('${out.path}/sky_strike.png').readAsBytesSync()),
    ))!;
    expect(img.width, (j['frameWidth'] as int) * (j['columns'] as int));
    expect(img.height, (j['frameHeight'] as int) * (j['rows'] as int));
    expect(j['frameWidth'], exportFrameSize(skyStrike));

    // Up to the acid eating at metal; right changes its colour; that one
    // exports under its colour's name, a loop without a seam.
    while (page.selected.name != 'acid_corrode') {
      await press(PadButton.up);
    }
    expect(page.selected.tintable, isTrue);
    await press(PadButton.right);
    await press(PadButton.right);
    expect(page.tint, shootingTints['red']);
    await tester.runAsync(page.exportSelected);
    final red = read('acid_corrode_red');
    expect(red['tint'], '#FFFF5030');
    expect(red['loop'], isTrue);
    expect(red['seamless'], isTrue);
    expect(
      File('${out.path}/acid_corrode_red.png').lengthSync(),
      greaterThan(100),
    );

    // The sandstorm is a tile, like rain.
    while (page.selected.name != 'sandstorm') {
      await press(PadButton.up);
    }
    await tester.runAsync(page.exportSelected);
    expect((read('sandstorm')['tile'] as Map)['metres'], [2.0, 2.0]);
    expect(read('sandstorm')['seamless'], isTrue);

    await press(PadButton.east);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(EffectsPage), findsNothing);
  });

  test('the game pack carries every wasteland effect in every colour, and '
      'they read back', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_waste');
    addTearDown(() => tmp.delete(recursive: true));
    final all = [for (final (n, _) in allPackEffects()) n];
    final names = [
      for (final fx in wastelandEffects) fx.name,
      for (final fx in wastelandVariants()) fx.name,
    ];
    expect(all, containsAll(names));
    expect(names, hasLength(15 + 3 * shootingTints.length));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Waste',
      things: const [],
      effects: names,
      look: FacetLook.ps1,
      buildEffect: (n) async => packEffectJob(n),
    );
    expect(r.failed, isEmpty);
    final list = jsonDecode(
      File('${tmp.path}/Waste/$packListFile').readAsStringSync(),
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
    expect([for (final t in listed) t['name']], names);
    final byName = {
      for (final fx in [...wastelandEffects, ...wastelandVariants()])
        fx.name: fx,
    };
    for (final t in listed) {
      final png = File('${tmp.path}/Waste/${t['file']}');
      final side = File(
        '${tmp.path}/Waste/${((t['sidecars'] as Map)['vfx'] as Map)['file']}',
      );
      expect(png.lengthSync(), t['bytes'], reason: '${t['name']}');
      final j = jsonDecode(side.readAsStringSync()) as Map<String, Object?>;
      final fx = byName[t['name']]!;
      expect(j['name'], fx.name);
      expect(j['anchor'], fx.anchorName);
      expect(j['frameCount'], fx.frames);
      expect(j['frameWidth'], exportFrameSize(fx));
      expect(j['travelSeconds'], fx.travelSeconds);
      // The description rebuilds the effect.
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
  });
}
