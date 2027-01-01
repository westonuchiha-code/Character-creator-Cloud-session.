// The Effects screen: opens from the Start menu, lists every library
// effect, plays one and exports one.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/backdrops/backdrop.dart';
import 'package:character_creator/src/effects_page.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/tyre_tracks.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:skid_kit/skid_kit.dart';
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode, Key;

/// The Effects page alone, and its stage painted at a moment.
Future<
  ({
    EffectsPageState page,
    Future<ui.Image> Function(double t) stage,
    Future<ui.Image> Function(double t) backdrop,
  })
>
_openStage(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('fx_stage');
  addTearDown(() => dir.deleteSync(recursive: true));
  final services = (await tester.runAsync(
    () => ShellServices.create(appConfig, root: dir),
  ))!;
  await tester.pumpWidget(
    ShellApp(
      services: services,
      home: (_) => const Scaffold(body: EffectsPage()),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  final page = tester.state<EffectsPageState>(find.byType(EffectsPage));
  const size = Size(192, 192);
  Future<ui.Image> picture(void Function(Canvas) draw) async {
    final rec = ui.PictureRecorder();
    draw(Canvas(rec));
    return (await tester.runAsync(
      () => rec.endRecording().toImage(size.width ~/ 1, size.height ~/ 1),
    ))!;
  }

  return (
    page: page,
    stage: (double t) async {
      page.freezeAt(t);
      await tester.pump();
      final paint = tester.widget<CustomPaint>(
        find.byKey(const Key('fxStage')),
      );
      return picture((c) => paint.painter!.paint(c, size));
    },
    // (It drifts: the same moment is asked of both.)
    backdrop: (double t) => picture(
      (c) => paintBackdrop(c, size, savedBackdrop(services.settings), t: t),
    ),
  );
}

void main() {
  testWidgets('Effects: from the Start menu, listed, played, exported', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('fx_page');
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

    Future<void> real([int ms = 300]) async {
      await tester.runAsync(
        () => Future<void>.delayed(Duration(milliseconds: ms)),
      );
      await tester.pump(const Duration(milliseconds: 50));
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
    expect(find.byType(EffectsPage), findsOneWidget);
    final page = tester.state<EffectsPageState>(find.byType(EffectsPage));

    // Every library effect (and every emote) is in its group.
    final names = page.items.map((i) => i.name).toSet();
    for (final fx in vfxLibrary) {
      expect(names, contains(fx.name));
    }
    for (final n in emoteGlyphs.keys) {
      expect(names, contains('emote_$n'));
    }
    for (final g in effectGroups) {
      expect(page.items.where((i) => i.group == g), isNotEmpty, reason: g);
    }
    expect(find.byKey(const ValueKey('fx heal_sparkles')), findsOneWidget);

    // It plays: its picture is made, then the frame moves.
    for (var i = 0; i < 20 && !page.loaded; i++) {
      await real();
    }
    expect(page.loaded, isTrue);
    expect(find.byKey(const Key('fxStage')), findsOneWidget);

    // The bumpers flip the groups; down picks.
    await press(PadButton.r1);
    await press(PadButton.r1);
    expect(page.group, 2);
    await press(PadButton.down);
    expect(page.at, 1);

    // Export the one picked: PNG + JSON in Effects.
    final name = page.selected.name;
    await tester.runAsync(page.exportSelected);
    final fx = Directory('${dir.path}/exports/Effects');
    expect(File('${fx.path}/$name.png').lengthSync(), greaterThan(100));
    final j = jsonDecode(
      File('${fx.path}/$name.vfx.json').readAsStringSync(),
    ) as Map<String, Object?>;
    expect(j['format'], 'vfx-flipbook/1');
    expect(j['name'], name);
    await tester.pump();
    expect(find.textContaining('Saved'), findsWidgets);

    // It is also kept in the Asset Locker (a sprite with its flipbook
    // description), and not added twice.
    Future<List<AssetInfo>> kept() async => (await tester.runAsync(
      () => services.locker.list(type: AssetType.sprite),
    ))!;
    var inLocker = await kept();
    expect(inLocker.map((a) => a.name), [name]);
    expect(inLocker.single.tags, contains('effect'));
    expect(inLocker.single.extra['vfx'], isA<Map<String, Object?>>());
    expect(page.lockerSaved, 1);
    expect(find.textContaining('Asset Locker'), findsWidgets);
    final bytes = (await tester.runAsync(
      () => services.locker.read(inLocker.single),
    ))!;
    expect(bytes, File('${fx.path}/$name.png').readAsBytesSync());
    await tester.runAsync(page.exportSelected);
    expect((await kept()).length, 1);
    // One that partly glows is kept with its glow picture.
    await tester.runAsync(
      () => page.exportList([
        page.items.firstWhere((i) => i.name == 'backfire_pop_small'),
      ]),
    );
    final pop = (await kept()).firstWhere(
      (a) => a.name == 'backfire_pop_small',
    );
    final popFile = pop.extra['vfx']! as Map;
    expect(popFile['light'], 'mixed');
    expect(
      base64Decode(pop.extra['glowPng']! as String),
      File('${fx.path}/${popFile['glowImage']}').readAsBytesSync(),
    );

    // A fire also writes its rigs (as data that reads back) and the
    // parts' flipbooks they are laid out from.
    final fires = Directory('${dir.path}/fires');
    await tester.runAsync(
      () => page.exportList([
        page.items.firstWhere((i) => i.name == 'fire_engine_medium'),
        page.items.firstWhere((i) => i.name == 'fire_gas_small'),
      ], into: fires),
    );
    for (final rig in [
      ...fireRigsOf('fire_engine_medium'),
      ...fireRigsOf('fire_gas_small'),
    ]) {
      final f = File('${fires.path}/${rig.name}.firerig.json');
      final back = FireRig.fromJson(
        jsonDecode(f.readAsStringSync()) as Map<String, Object?>,
      );
      expect(jsonEncode(back.toJson()), jsonEncode(rig.toJson()));
      for (final c in rig.cards) {
        expect(File('${fires.path}/${c.effect}.vfx.json').existsSync(), isTrue);
      }
    }
    // Fire with smoke in it: its glow picture is written and kept too.
    final side = jsonDecode(
      File('${fires.path}/fire_engine_medium.vfx.json').readAsStringSync(),
    ) as Map;
    expect(side['light'], 'mixed');
    final glow = File('${fires.path}/${side['glowImage']}');
    expect(glow.existsSync(), isTrue);
    expect(fireRigsOf('fire_engine_medium').map((r) => r.seat), [
      'panel',
      'line',
      'point',
    ]);
    expect(fireRigsOf('fire_gas_small').single.seat, 'jet');

    // A racing effect writes the racing rigs that use it, and every
    // flipbook they draw, at the size it was drawn.
    final racing = Directory('${dir.path}/racing');
    await tester.runAsync(
      () => page.exportList([
        page.items.firstWhere((i) => i.name == 'tyre_smoke_medium'),
        page.items.firstWhere((i) => i.name == 'boost_flame_heavy'),
      ], into: racing),
    );
    final racingWritten = [
      ...racingRigsOf('tyre_smoke_medium'),
      ...racingRigsOf('boost_flame_heavy'),
    ];
    expect(racingWritten, isNotEmpty);
    for (final rig in racingWritten) {
      final f = File('${racing.path}/${rig.name}.racingrig.json');
      final back = RacingRig.fromJson(
        jsonDecode(f.readAsStringSync()) as Map<String, Object?>,
      );
      expect(jsonEncode(back.toJson()), jsonEncode(rig.toJson()));
      for (final e in racingRigEffects(rig)) {
        final side = jsonDecode(
          File('${racing.path}/$e.vfx.json').readAsStringSync(),
        ) as Map;
        expect(
          side['frameWidth'],
          exportFrameSize(vfxLibrary.firstWhere((x) => x.name == e)),
        );
      }
    }

    // The energy attacks' pieces (written with "Export all"): in
    // Effects/energy, every file the attack table names, each piece a
    // .glb that loads back with its animations.
    expect(await tester.runAsync(page.exportEnergyPieces), 9);
    final energy = Directory('${fx.path}/$energyFolder');
    final attacks = jsonDecode(
      File('${energy.path}/energy_attacks.json').readAsStringSync(),
    ) as Map<String, Object?>;
    expect(attacks['format'], 'energy-attacks/1');
    expect(
      File('${energy.path}/energy_page.png').lengthSync(),
      greaterThan(100),
    );
    expect(
      (jsonDecode(
        File('${energy.path}/energy_colourways.json').readAsStringSync(),
      ) as Map)['colourways'],
      isNotEmpty,
    );
    for (final piece in energyPieces()) {
      final side = jsonDecode(
        File('${energy.path}/${piece.name}.energy.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(side['format'], 'energy-piece/1', reason: piece.name);
      expect(side['glb'], '${piece.name}.glb');
      final glb = File('${energy.path}/${piece.name}.glb').readAsBytesSync();
      final loaded = (await tester.runAsync(
        () => loadGltfModel(glb, name: piece.name),
      ))!;
      var tris = 0;
      loaded.node.visit(Matrix4.identity(), (n, _) {
        tris += n.mesh?.triangleCount ?? 0;
      });
      expect(tris, side['triangles'], reason: piece.name);
      expect(
        loaded.animations.keys.toSet(),
        (side['animations']! as Map).keys.toSet(),
        reason: piece.name,
      );
    }

    // A tinted smoke goes out under its tint's name.
    await press(PadButton.l1);
    expect(page.selected.tintable, isTrue);
    await press(PadButton.right);
    final smoke = page.selected.name;
    await tester.runAsync(page.exportSelected);
    expect(File('${fx.path}/${smoke}_cyan.png').existsSync(), isTrue);

    // The picture for progress: a spell's cast and impact together.
    await press(PadButton.r1);
    final fire = page.shown.indexWhere((i) => i.name == 'vape_fire_cast');
    expect(fire, isNonNegative);
    for (var i = 0; i < fire; i++) {
      await press(PadButton.down);
    }
    for (var i = 0; i < 20; i++) {
      await real(150);
    }
    page.freezeAt(0.65);
    await tester.pump(const Duration(milliseconds: 100));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first,
    );
    final out = Platform.environment['FX_SHOT'];
    if (out != null) {
      await tester.runAsync(() async {
        final img = await boundary.toImage();
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File(out)
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    // Magic in voxels: Select flips to them, the frames are drawn, and
    // the export is the .voxel.glb, .vox and sidecar (and a Locker model).
    page.freezeAt(0.3);
    await press(PadButton.r1);
    await press(PadButton.r1);
    expect(effectGroups[page.group], 'Magic');
    expect(find.byKey(const Key('viewVoxel')), findsOneWidget);
    await press(PadButton.select);
    expect(page.voxel, isTrue);
    for (var i = 0; i < 40 && !page.loaded; i++) {
      await real(150);
    }
    expect(page.loaded, isTrue);
    final magic = page.selected.name;
    await tester.runAsync(page.exportSelected);
    for (final ext in ['voxel.glb', 'vox', 'voxel.json']) {
      expect(File('${fx.path}/$magic.$ext').existsSync(), isTrue, reason: ext);
    }
    final models = (await tester.runAsync(
      () => services.locker.list(type: AssetType.model),
    ))!;
    expect(models.single.tags, containsAll(['effect', 'voxel']));
    await press(PadButton.select);
    expect(page.voxel, isFalse);

    await press(PadButton.east);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(EffectsPage), findsNothing);
  });

  testWidgets('Effects: a one-shot that has played is gone, not hanging', (
    tester,
  ) async {
    final (:page, :stage, :backdrop) = await _openStage(tester);
    Future<List<int>> bytes(ui.Image i) async =>
        (await tester.runAsync(() => i.toByteData()))!.buffer.asUint8List();
    for (final (name, stays) in [
      ('roar_ring', false),
      ('vape_holy_small', false),
      ('skid_mark', true),
    ]) {
      page.pick(name);
      for (var i = 0; i < 40 && !page.loaded; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      expect(page.loaded, isTrue, reason: name);
      final fx = page.selected.fx!;
      final secs = fx.frames / fx.fps;
      for (final (t, there) in [(secs * 0.5, true), (secs + 0.4, stays)]) {
        final empty = await bytes(await backdrop(t));
        expect(
          await bytes(await stage(t)),
          there ? isNot(empty) : empty,
          reason: '$name at $t',
        );
      }
    }
  });

  test('Blood: every bloody effect in every colour, and the spatter '
      'textures written with them', () {
    final blood = effectItems().where((i) => i.group == 'Blood').toList();
    expect(blood.map((i) => i.name), [for (final fx in bloodEffects) fx.name]);
    expect(effectGroups, contains('Blood'));
    final files = spatterFilesJob(null);
    expect(files.keys, contains(spatterDataFile));
    for (final s in spatterLibrary) {
      expect(files.keys, contains(spatterFile(s)), reason: s.id);
      expect(
        files.keys,
        contains(spatterFile(s, colour: bloodGreen)),
        reason: s.id,
      );
    }
    // (Small: the whole set of pictures under 2 MB.)
    expect(
      files.values.fold<int>(0, (n, f) => n + f.length),
      lessThan(2 * 1024 * 1024),
    );
  });

  testWidgets('Paint: every splatter is in its tab, shown in the colour '
      'picked, and exported with the whole set', (tester) async {
    final it = await _openStage(tester);
    final page = it.page;
    final paint = page.items.where((i) => i.group == 'Paint').toList();
    expect(paint.map((i) => i.name), [
      for (final s in paintLibrary) s.id,
      for (final t in treadPatterns) 'tyre_track_${t.id}',
    ]);
    page.pick('paint_burst_splat');
    final seen = <int>{};
    for (var c = 0; c < 2; c++) {
      for (var i = 0; i < 40 && !page.loaded; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(page.loaded, isTrue);
      final img = await it.stage(0.5);
      final px = (await tester.runAsync(
        () => img.toByteData(format: ui.ImageByteFormat.rawRgba),
      ))!;
      // (The middle of the splat: that colour of paint, and it stays up.)
      final o = (96 * 192 + 96) * 4;
      final got = px.getUint32(o) >>> 8;
      final want = paintColours[page.tintAt];
      expect([want.body, want.light, want.shade, want.shine], contains(got));
      seen.add(got);
      page.setTint(1);
      await tester.pump();
    }
    expect(seen, hasLength(2));
    final dir = Directory.systemTemp.createTempSync('fx_paint');
    addTearDown(() => dir.deleteSync(recursive: true));
    final n = await tester.runAsync(() => page.exportPaintTextures(into: dir));
    expect(n, paintLibrary.length);
    final data = jsonDecode(
      File('${dir.path}/$paintFolder/$paintDataFile').readAsStringSync(),
    ) as Map;
    for (final s in (data['splatters'] as List).cast<Map>()) {
      final files = s['files'] as Map;
      for (final name in [
        files['tint'],
        for (final c in files.values.whereType<Map>()) ...c.values,
      ]) {
        final f = File('${dir.path}/$paintFolder/$name');
        expect(f.existsSync(), isTrue, reason: '$name');
      }
    }
  });

  testWidgets('Mud: every splatter is in its tab, in the four muds, and '
      'exported', (tester) async {
    final page = (await _openStage(tester)).page;
    expect(page.items.where((i) => i.group == 'Mud').map((i) => i.name), [
      for (final s in mudLibrary) s.id,
    ]);
    page.pick('mud_burst_splat');
    expect(page.selected.tints.keys, [for (final c in mudColours) c.name]);
    final dir = Directory.systemTemp.createTempSync('fx_mud');
    addTearDown(() => dir.deleteSync(recursive: true));
    final n = await tester.runAsync(() => page.exportMudTextures(into: dir));
    expect(n, mudLibrary.length);
    final data = jsonDecode(
      File('${dir.path}/$mudFolder/$mudDataFile').readAsStringSync(),
    ) as Map;
    expect(data['format'], 'mud-splatter/1');
    var files = 1;
    for (final s in (data['splatters'] as List).cast<Map>()) {
      for (final f in (s['files'] as Map).values) {
        for (final name in f is Map ? f.values : [f]) {
          files++;
          expect(File('${dir.path}/$mudFolder/$name').existsSync(), isTrue);
        }
      }
    }
    expect(Directory('${dir.path}/$mudFolder').listSync(), hasLength(files));
  });

  testWidgets('Tyre tracks: every tread in mud, paint and snow, exported '
      'and read back', (tester) async {
    final page = (await _openStage(tester)).page;
    page.pick('tyre_track_mudLug');
    expect(page.selected.tints.keys, [
      'mud',
      'mud_black',
      'mud_red',
      'mud_grey',
      for (final c in paintColours) c.name,
      'snow',
      'slush',
    ]);
    final dir = Directory.systemTemp.createTempSync('fx_tracks');
    addTearDown(() => dir.deleteSync(recursive: true));
    final n = await tester.runAsync(() => page.exportTyreTracks(into: dir));
    expect(n, treadPatterns.length);
    final root = Directory('${dir.path}/$tyreTracksFolder');
    final data = jsonDecode(
      File('${root.path}/$tyreTracksFile').readAsStringSync(),
    ) as Map;
    expect(data['format'], 'tyre-tracks/1');
    expect((data['rects'] as Map).keys, [for (final t in treadPatterns) t.id]);
    int hex(Object? v) => int.parse((v! as String).substring(1), radix: 16);
    for (final c in trackColours) {
      final e = (data['colours'] as Map)[c.name] as Map;
      final files = e['files'] as Map;
      for (final kind in ['fresh', 'dried']) {
        final px = await tester.runAsync(() async {
          final img = await decodeImageFromList(
            File('${root.path}/${files[kind]}').readAsBytesSync(),
          );
          expect([img.width, img.height], data['size']);
          return img.toByteData(format: ui.ImageByteFormat.rawRgba);
        });
        final tones = {for (final v in (e[kind] as Map).values) hex(v)};
        // (Each tread's fresh print is there, in this colour alone.)
        for (final t in treadPatterns) {
          final r =
              (((data['rects'] as Map)[t.id] as Map)['print'] as Map)['wet']
                  as List;
          var on = 0;
          for (var y = r[1] as int; y < r[1] + r[3]; y++) {
            for (var x = r[0] as int; x < r[0] + r[2]; x++) {
              final v = px!.getUint32((y * trackWidth + x) * 4);
              if (v & 0xFF == 0) continue;
              on++;
              if (!tones.contains(v >>> 8)) fail('${files[kind]} $x,$y');
            }
          }
          expect(on, greaterThan(300), reason: '${c.name} ${t.id}');
        }
      }
      expect(File('${root.path}/${files['tint']}').existsSync(), isTrue);
    }
    // (The tracks cut in snow, by the ground under it: every set's picture
    // is its layout's size, and holds every tread's marks.)
    final snow = ((data['inSnow'] as Map)['sets'] as Map).cast<String, Map>();
    expect(snow.keys, [
      'snow',
      'slush',
      for (final g in [
        'Asphalt',
        'Concrete',
        'Brick',
        'Wood',
        'Dirt',
        'Grass',
        'Gravel',
        'Sand',
        'Packed',
      ])
        'snow$g',
      'ice',
    ]);
    for (final e in snow.entries) {
      final (size, px) = (await tester.runAsync(() async {
        final img = await decodeImageFromList(
          File('${root.path}/${e.value['file']}').readAsBytesSync(),
        );
        final bytes = await img.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        return ([img.width, img.height], bytes!);
      }))!;
      expect(size, e.value['size'], reason: e.key);
      final rects = (e.value['rects'] as Map).cast<String, Map>();
      expect(rects.keys, [for (final t in treadPatterns) t.id]);
      for (final marks in rects.values) {
        for (final m in marks.values.cast<Map>()) {
          final r = (m['middle'] as List).cast<int>();
          var lit = 0;
          for (var y = r[1]; y < r[1] + r[3]; y++) {
            for (var x = r[0]; x < r[0] + r[2]; x++) {
              if (px.getUint8((y * size[0] + x) * 4 + 3) > 0) lit++;
            }
          }
          expect(lit, greaterThan(200), reason: e.key);
        }
      }
    }
    expect(
      root.listSync(),
      hasLength(
        trackColours.length * 2 + TrackStuff.values.length + snow.length + 1,
      ),
    );
    expect(
      root.listSync().fold<int>(0, (n, f) => n + (f as File).lengthSync()),
      lessThan(7 * 1024 * 1024),
    );
    // (Many pictures: none of them heavy by itself.)
    for (final f in root.listSync().whereType<File>()) {
      if (!f.path.endsWith('.png')) continue;
      expect(f.lengthSync(), lessThan(250 * 1024), reason: f.path);
    }
  });

  test('Field: the field effects, each with a voxel version; exits tint', () {
    final field = effectItems().where((i) => i.group == 'Field').toList();
    expect(field.map((i) => i.name), [
      for (final fx in vfxLibrary)
        if (fieldVoxelEffects.any((f) => f.name == fx.name)) fx.name,
    ]);
    expect(field, hasLength(fieldVoxelEffects.length));
    for (final i in field) {
      expect(EffectsPageState.hasVoxels(i), isTrue, reason: i.name);
      expect(i.tintable, fieldTintable.contains(i.name), reason: i.name);
    }
  });
}
