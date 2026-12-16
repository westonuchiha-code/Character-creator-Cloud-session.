// Review sheets of the battle set-up (the Room Creator's Battle page):
//
// * battle_screen_desktop.png, battle_screen_phone.png: the Room Creator
//   on the Battle page, looking through the battle camera, the spots on
//   the ground (moving one on the desktop).
// * battle_settings.png: an outdoor setting (a sculpted meadow with the
//   far backdrop: hills and trees by day, a treeline at sunset, far
//   hills at dusk) and an indoor one (the big hall), each from its
//   battle camera, with Character Creator characters on the party's
//   spots and spiders and a bat on the enemies'; clean and PS1 looks.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/battle_setting_sheet_test.dart \
//     --dart-define=OUT=../../review/battle_settings
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_stage.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:pad_input/pad_input.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment(
  'OUT',
  defaultValue: '../../review/battle_settings',
);
const flutterRoot = String.fromEnvironment(
  'FLUTTER_ROOT',
  defaultValue: '/opt/flutter',
);

Future<void> _fonts() async {
  final icons =
      '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf';
  for (final (fam, files) in [
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    ('MaterialIcons', [icons]),
    (
      'Roboto',
      ['$flutterRoot/bin/cache/artifacts/material_fonts/roboto-regular.ttf'],
    ),
    ('Inter', ['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']),
  ]) {
    final l = FontLoader(fam);
    for (final f in files) {
      if (!File(f).existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

/// A meadow for a battle, made with the Terrain page's brushes: gentle
/// rises round a flat middle, a dirt patch where the fight is, meadow
/// and gravel, trees and rocks round the sides; then a battle set up.
RoomDesign meadow() {
  final c = RoomController(
    const RoomDesign(
      name: 'Meadow',
      width: 80,
      depth: 64,
      floor: 'grass',
      outdoor: true,
    ),
  )..makeTerrain();
  void dab(
    TerrainTool tool,
    double x,
    double z,
    double size,
    int k, {
    String? ground,
    int times = 1,
  }) {
    c.setTool(tool: tool, size: size, strength: k, ground: ground);
    for (var i = 0; i < times; i++) {
      c.sculptAt(x, z);
    }
  }

  dab(TerrainTool.raise, -14, -12, 10, 10, times: 3);
  dab(TerrainTool.raise, 15, -13, 9, 10, times: 2);
  dab(TerrainTool.raise, -16, 12, 8, 8, times: 2);
  dab(TerrainTool.raise, 16, 13, 7, 8, times: 2);
  dab(TerrainTool.smooth, 0, 0, 16, 10, times: 2);
  dab(TerrainTool.flatten, 0, 0, 6, 10, times: 2);
  dab(TerrainTool.paint, 0, 0, 7, 6, ground: 'phDirt', times: 2);
  dab(TerrainTool.paint, -14, -12, 9, 6, ground: 'phMeadow', times: 2);
  dab(TerrainTool.paint, 16, 13, 6, 6, ground: 'phMeadow');
  dab(TerrainTool.paint, 9, -4, 3, 7, ground: 'phGravel');
  void put(String type, int x, int z) {
    final (d, _) = placeObject(c.design, type, x, z, 0);
    if (d != null) c.set(d);
  }

  for (final (t, x, z) in [
    ('ntTreePine', 6, 6),
    ('ntTreeRound', 18, 4),
    ('ntTreeSpread', 64, 6),
    ('ntTreePine', 72, 14),
    ('ntTreeTall', 4, 40),
    ('ntTreeRound', 74, 44),
    ('ntTreePine', 30, 4),
    ('ntBushRound', 14, 20),
    ('ntBushWide', 60, 22),
    ('ntRockBoulder', 22, 14),
    ('ntRockTall', 58, 12),
    ('ntRockPile', 66, 54),
    ('ntGrassTall', 26, 26),
    ('ntDaisies', 52, 40),
    ('ntFern', 10, 52),
  ]) {
    put(t, x, z);
  }
  c.setUpBattle();
  return c.design;
}

/// The big hall with a battle set up in it, its ground kept clear.
RoomDesign hall() {
  // (Along from the middle, clear of the hall's desk.)
  final b = RoomBattle.standard(bigHallSample);
  BattleSpot along(BattleSpot s) => BattleSpot(s.x + 6, s.z + 2);
  final spots = [
    for (final s in [...b.party, ...b.enemies]) along(s),
  ];
  // (The fight's ground kept clear: the hall's chairs and plants within
  // 1.5 m of a spot moved out of it, as a person would.)
  bool near(PlacedObject o) {
    final (x, _, z, _) = objectPlacement(bigHallSample, o);
    return spots.any(
      (s) => (s.x - x) * (s.x - x) + (s.z - z) * (s.z - z) < 1.5 * 1.5,
    );
  }

  final keep = [
    for (final o in bigHallSample.objects)
      if (!near(o) &&
          !bigHallSample.objects.any((p) => p.id == o.on && near(p)))
        o,
  ];
  return repairRoom(
    bigHallSample.copyWith(
      objects: keep,
      battle: () => b.copyWith(
        party: [for (final s in b.party) along(s)],
        enemies: [for (final s in b.enemies) along(s)],
      ),
    ),
  );
}

/// The people on the party's spots and the monsters on the enemies',
/// each facing the other side.
Future<Node> cast(RoomDesign d) async {
  final b = d.battle!;
  final root = Node(name: 'cast');
  final people = castDesigns.take(b.party.length).toList();
  for (final (i, s) in b.party.indexed) {
    final spec = people[i % people.length].toSpec();
    final ch = await instantiateFacet(FacetModel.build(spec, FacetLook.ps1));
    relaxArms(ch);
    final (x, y, z) = battleSpotAt(d, s);
    ch.root
      ..position = Vector3(x, y, z)
      ..rotation = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        battleFacing(b, s, party: true),
      );
    root.add(ch.root);
  }
  final spider = spiderType.presets.firstWhere((m) => m.name == 'Wolf Hunter');
  final jewel = spiderType.presets.firstWhere((m) => m.name == 'Jewel Orb');
  final bat = batType.presets.firstWhere((m) => m.name == 'Leaf-nosed Bat');
  final foes = [spider, bat, jewel, spider, bat, jewel];
  for (final (i, s) in b.enemies.indexed) {
    // (Battle-sized, with the Monster Creator's own Size slider at its
    // biggest: a spider 3 m across its legs, a bat of 4 m wingspan.)
    final f = foes[i % foes.length];
    final big = f.copyWith(
      sizes: {...f.sizes, 'size': f.type == 'bat' ? 4.0 : 3.0},
    );
    final m = await instantiateMonster(
      buildMonsterModel(MonsterKit.repair(big)),
    );
    final id = m.clips.containsKey('battleIdle') ? 'battleIdle' : 'idle';
    m.pose(id, 0.3);
    final (x, y, z) = battleSpotAt(d, s);
    m.root
      ..position = Vector3(x, y, z)
      ..rotation = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        battleFacing(b, s, party: false),
      );
    root.add(m.root);
  }
  return root;
}

/// The battle camera of [d] as an engine3d camera.
Camera battleCam(RoomDesign d) {
  final b = battleCameraOf(d, d.battle!);
  final (yaw, pitch) = b.yawPitch;
  return Camera(
    position: Vector3(b.position.$1, b.position.$2, b.position.$3),
    yaw: yaw,
    pitch: pitch,
    fov: b.fov,
    near: 0.05,
  );
}

Future<ui.Image> render(
  RoomDesign d,
  Node people,
  RenderOptions o, {
  int w = 640,
  int h = 400,
}) async {
  final v = await instantiateRoom(buildRoomModel(d));
  final (near, far) = roomFogRange(d);
  final scene = roomScene()
    ..fogNear = near
    ..fogFar = far
    // (Indoors the editor's own background: the fog's colour.)
    ..sky = d.outdoor ? d.sky : roomScene().fogColor
    ..fogColor = d.outdoor ? d.sky : roomScene().fogColor;
  scene.root
    ..add(v.root)
    ..add(people);
  v.light(scene);
  final r = GpuRenderer();
  final cam = battleCam(d);
  final img = await r.renderImage(
    scene,
    cam,
    o.drawDistance >= far ? o : o.copyWith(drawDistance: far),
    width: w,
    height: h,
  );
  scene.root.children
    ..remove(v.root)
    ..remove(people);
  return img;
}

Future<void> sheet(
  String name,
  List<(String, ui.Image)> pics, {
  int cols = 2,
  int cw = 640,
  int ch = 400,
}) async {
  const top = 26;
  final rows = (pics.length / cols).ceil();
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawRect(
      Rect.fromLTWH(0, 0, cols * cw + 0.0, rows * (ch + top) + 0.0),
      Paint()..color = const Color(0xFF24222C),
    );
  for (final (k, (label, img)) in pics.indexed) {
    final x = (k % cols) * cw + 0.0, y = (k ~/ cols) * (ch + top) + 0.0;
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width + 0.0, img.height + 0.0),
      Rect.fromLTWH(x, y + top, cw + 0.0, ch + 0.0),
      Paint()..filterQuality = FilterQuality.none,
    );
    final pb =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 14),
          )
          ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2EEE4)))
          ..addText(label);
    final p = pb.build()..layout(ui.ParagraphConstraints(width: cw - 12.0));
    c.drawParagraph(p, ui.Offset(x + 8, y + 5));
  }
  final img = await rec.endRecording().toImage(cols * cw, rows * (ch + top));
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(out).createSync(recursive: true);
  File('$out/$name').writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  late RoomDesign field;
  setUpAll(() {
    field = meadow();
    // ignore: avoid_print
    print(
      'meadow: ${field.objects.length} things, '
      'heights ${field.terrain!.span}',
    );
  });

  for (final (screen, size, dpr) in [
    ('desktop', const Size(1920, 1080), 1.0),
    ('phone', const Size(1080, 2400), 2.625),
  ]) {
    testWidgets('screen $screen', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('battle_shots');
      final services = (await tester.runAsync(() async {
        await _fonts();
        await GpuRenderer.prepare();
        return ShellServices.create(appConfig, root: dir);
      }))!;
      final d = screen == 'desktop' ? field : hall();
      final ctl = RoomController(d);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('s'),
          child: ShellApp(
            services: services,
            home: (_) => CreatorApp(
              home: CreatorHome(
                sfx: Sfx(enabled: false),
                library: CharacterLibrary(services.storage)..loaded = true,
                startCategory: roomCategories.indexWhere(
                  (c) => c.id == 'battle',
                ),
                startSubject: SubjectKind.rooms,
                roomController: ctl,
              ),
            ),
          ),
        ),
      );
      final r = tester.state<RoomHomeState>(find.byType(RoomHome));
      Future<void> wait(int n) async {
        for (var i = 0; i < n; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 12)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      r.padKindOverride = PadKind.xbox;
      r.setInputMode(InputMode.pad);
      await wait(60);
      r.lookThroughBattle();
      if (screen == 'desktop') {
        // (Moving the second enemy: picked up, the cursor a little away.)
        final s = ctl.design.battle!.enemies[1];
        ctl
          ..cursorX = ((s.x + d.widthM / 2) / RoomDesign.cell).floor()
          ..cursorZ = ((s.z + d.depthM / 2) / RoomDesign.cell).floor();
        r.startSpotting();
        ctl.spotAction();
        ctl.moveCursor(0, -3);
      }
      await wait(200);
      final b = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('s')),
      );
      await tester.runAsync(() async {
        final img = await b.toImage(pixelRatio: dpr > 1 ? 1.5 : 1);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(out).createSync(recursive: true);
        File('$out/battle_screen_$screen.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
      expect(r.cam.battleView, isTrue);
      await tester.pumpWidget(const SizedBox());
      dir.deleteSync(recursive: true);
    }, timeout: const Timeout(Duration(minutes: 8)));
  }

  testWidgets('battle settings sheet', (tester) async {
    await tester.runAsync(() async {
      await _fonts();
      await GpuRenderer.prepare();
      const clean = RenderOptions.clean;
      const ps1 = RenderOptions();
      final day = field;
      final sunset = field.copyWith(
        sky: 0xFFF0A070,
        battle: () => field.battle!.copyWith(backdrop: BattleBackdrop.treeline),
      );
      final dusk = field.copyWith(
        sky: 0xFF5A6A9A,
        battle: () => field.battle!.copyWith(backdrop: BattleBackdrop.hills),
      );
      final indoor = hall();
      final out = <(String, ui.Image)>[];
      for (final (label, d, o) in [
        ('Outdoors, hills and trees (clean)', day, clean),
        ('Outdoors, hills and trees (PS1 look)', day, ps1),
        ('Outdoors at sunset, treeline (clean)', sunset, clean),
        ('Outdoors at dusk, far hills (clean)', dusk, clean),
        ('Indoors, the big hall (clean)', indoor, clean),
        ('Indoors, the big hall (PS1 look)', indoor, ps1),
      ]) {
        final people = await cast(d);
        out.add(('$label · battle camera', await render(d, people, o)));
      }
      await sheet('battle_settings.png', out);
      // ignore: avoid_print
      print(
        'cameras: outdoor ${battleCameraOf(day, day.battle!).toJson()}, '
        'indoor ${battleCameraOf(indoor, indoor.battle!).toJson()}; '
        'backdrop radii ${backdropRadii(day)} '
        '(${math.max(day.widthM, day.depthM)} m)',
      );
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
