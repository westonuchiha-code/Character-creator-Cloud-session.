// Review sheets of the outdoor terrain (the Room Creator's Terrain page):
//
// * screen_desktop.png, screen_phone.png: the Room Creator on the
//   Terrain page, sculpting (the brush on the ground), on a 1920×1080
//   desktop and a 1080×2400 phone.
// * landscape.png: a hillside sculpted and painted with the brushes
//   (hills, a ridge, a hollow, a terrace, weathered) and dressed with
//   the nature set and a bench, from above and from walking height
//   (the walk's fog), clean look and PS1 look.
// * blend.png: close looks at the ground where grounds meet (grass,
//   meadow, dirt path, sand, gravel), and a wide field low down: no
//   visible repeat.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/terrain_sheet_test.dart --dart-define=OUT=../../review/outdoor
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_stage.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: '../../review/outdoor');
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

/// The hillside, made with the Terrain page's brushes as a person would:
/// a big hill, a ridge along the back, a hollow, a terrace, smoothed and
/// weathered; meadow on the hill, a dirt path winding across, sand in
/// the hollow, gravel on the terrace; then trees, bushes, rocks,
/// flowers and a bench.
RoomDesign hillside() {
  final c = RoomController(
    const RoomDesign(
      name: 'Hillside',
      width: 120,
      depth: 120,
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

  void stroke(
    TerrainTool tool,
    List<(double, double)> pts,
    double size,
    int k, {
    String? ground,
  }) {
    c.setTool(tool: tool, size: size, strength: k, ground: ground);
    var first = true;
    for (var s = 0; s + 1 < pts.length; s++) {
      final (ax, az) = pts[s];
      final (bx, bz) = pts[s + 1];
      final n =
          (math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az)) /
                  (size / 3))
              .ceil();
      for (var i = 0; i <= n; i++) {
        c.sculptAt(
          ax + (bx - ax) * i / n,
          az + (bz - az) * i / n,
          stroke: !first,
        );
        first = false;
      }
    }
    c.endStroke();
  }

  // The land.
  dab(TerrainTool.raise, -14, -12, 14, 10, times: 8);
  stroke(
    TerrainTool.raise,
    [(-28, -24), (-5, -26), (20, -22), (28, -27)],
    9,
    8,
  );
  stroke(
    TerrainTool.raise,
    [(-28, -24), (-5, -26), (20, -22), (28, -27)],
    9,
    8,
  );
  dab(TerrainTool.lower, 14, 13, 7, 10, times: 3);
  dab(TerrainTool.raise, 16, -6, 6, 10, times: 2);
  for (final (x, z) in [(-14.0, -12.0), (0.0, -20.0), (16.0, -16.0)]) {
    dab(TerrainTool.smooth, x, z, 14, 10, times: 2);
  }
  c.setTool(tool: TerrainTool.flatten, size: 5, strength: 10);
  c.sculptAt(16, -6);
  c.sculptAt(17, -5, stroke: true);
  c.endStroke();
  c.erodeTerrain();
  // The paint.
  dab(TerrainTool.paint, -14, -12, 13, 6, ground: 'phMeadow', times: 2);
  dab(TerrainTool.paint, 4, -24, 10, 5, ground: 'phMeadow');
  stroke(
    TerrainTool.paint,
    [(-29, 22), (-16, 14), (-2, 10), (8, 2), (14, -4), (24, -12), (29, -14)],
    1.8,
    9,
    ground: 'phDirt',
  );
  dab(TerrainTool.paint, 14, 13, 6, 9, ground: 'phSand', times: 2);
  dab(TerrainTool.paint, 16, -6, 4, 9, ground: 'phGravel', times: 2);
  // The things (each where it fits).
  void put(String type, int x, int z, [int turn = 0]) {
    final (d, _) = placeObject(c.design, type, x, z, turn);
    if (d != null) c.set(d);
  }

  for (final (t, x, z) in [
    ('ntTreeRound', 22, 30),
    ('ntTreeSpread', 34, 22),
    ('ntTreePine', 14, 14),
    ('ntTreePine', 20, 10),
    ('ntTreeTall', 46, 18),
    ('ntTreeCypress', 70, 8),
    ('ntTreePine', 84, 10),
    ('ntTreeRound', 96, 20),
    ('ntTreeSpread', 100, 70),
    ('ntTreePalm', 78, 92),
    ('ntTreeRound', 20, 80),
    ('ntTreeTall', 8, 98),
    ('ntBushRound', 40, 40),
    ('ntBushWide', 60, 60),
    ('ntBushBerry', 26, 54),
    ('ntBushCone', 88, 48),
    ('ntHedge', 70, 30),
    ('ntRockBoulder', 50, 30),
    ('ntRockFlat', 64, 82),
    ('ntRockPile', 30, 70),
    ('ntRockTall', 56, 12),
    ('ntRockSmall', 80, 76),
    ('ntReeds', 80, 84),
    ('ntReeds', 92, 90),
    ('ntGrassTall', 44, 66),
    ('ntGrassTuft', 52, 70),
    ('ntFern', 32, 36),
    ('ntDaisies', 36, 60),
    ('ntTulips', 64, 50),
    ('ntSunflower', 104, 40),
    ('bench', 92, 46),
  ]) {
    put(t, x, z);
  }
  return c.design;
}

/// A camera at walking height (1.6 m over the ground) at room-space
/// ([x], [z]), turned [yaw], tilted [pitch].
Camera walker(RoomDesign d, double x, double z, double yaw, double pitch) =>
    Camera(yaw: yaw, pitch: pitch, fov: 60, near: 0.05)
      ..position = Vector3(x, groundHeight(d, x, z) + 1.6, z);

/// A camera looking at ([x], [z]) on the ground from [dist] back.
Camera looking(
  RoomDesign d,
  double x,
  double z,
  double yaw,
  double pitch,
  double dist, {
  double fov = 45,
}) {
  final c = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.05);
  c.position = Vector3(x, groundHeight(d, x, z), z) - c.forward * dist;
  return c;
}

Future<ui.Image> render(
  RoomView v,
  RoomDesign d,
  Camera cam,
  RenderOptions o, {
  bool walk = false,
  int w = 640,
  int h = 400,
}) async {
  final (near, far) = walk ? roomWalkFogRange(d) : roomFogRange(d);
  final scene = roomScene()
    ..fogNear = near
    ..fogFar = far
    ..sky = d.sky
    ..fogColor = d.sky;
  scene.root.add(v.root);
  v.light(scene);
  final r = GpuRenderer();
  final img = await r.renderImage(scene, cam, o, width: w, height: h);
  scene.root.children.remove(v.root);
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
  late RoomDesign land;
  setUpAll(() {
    land = hillside();
    // ignore: avoid_print
    print(
      'hillside: ${land.objects.length} things, '
      'heights ${land.terrain!.span}, grounds ${land.terrain!.grounds}',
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
      final dir = Directory.systemTemp.createTempSync('terrain_shots');
      final services = (await tester.runAsync(() async {
        await _fonts();
        await GpuRenderer.prepare();
        return ShellServices.create(appConfig, root: dir);
      }))!;
      final ctl = RoomController(land)
        ..setTool(tool: TerrainTool.raise, size: 6, strength: 5)
        ..cursorX = 50
        ..cursorZ = 40;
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
                  (c) => c.id == 'terrain',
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
      r.startSculpting();
      r.cam.zoom(1.6);
      await wait(200);
      final b = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('s')),
      );
      await tester.runAsync(() async {
        final img = await b.toImage(pixelRatio: dpr > 1 ? 1.5 : 1);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(out).createSync(recursive: true);
        File('$out/terrain_screen_$screen.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
      expect(r.sculpting, isTrue);
      await tester.pumpWidget(const SizedBox());
      dir.deleteSync(recursive: true);
    }, timeout: const Timeout(Duration(minutes: 8)));
  }

  testWidgets('landscape and blend sheets', (tester) async {
    await tester.runAsync(() async {
      await _fonts();
      await GpuRenderer.prepare();
      final d = land;
      final v = await instantiateRoom(buildRoomModel(d));
      final tris = () {
        var n = 0;
        for (final p in buildRoomModel(d).root.all) {
          n += p.mesh?.triangleCount ?? 0;
        }
        return n;
      }();
      const clean = RenderOptions.clean;
      const ps1 = RenderOptions();
      final pics = <(String, ui.Image)>[
        (
          'From above (clean) · $tris triangles, ${d.objects.length} things',
          await render(v, d, looking(d, 0, 0, 0.6, -0.75, 80), clean),
        ),
        (
          'From above, the other side (PS1 look)',
          await render(v, d, looking(d, 0, 0, 3.6, -0.6, 48), ps1),
        ),
        (
          'Walking height, up the path to the hill (clean, walk fog)',
          await render(
            v,
            d,
            walker(d, -27, 24, -0.35, 0.02),
            clean,
            walk: true,
          ),
        ),
        (
          'Walking height, down to the hollow (PS1 look, walk fog)',
          await render(v, d, walker(d, -12, -8, -2.3, -0.12), ps1, walk: true),
        ),
        (
          'Walking height, along the ridge (clean, walk fog)',
          await render(
            v,
            d,
            walker(d, -26, -16, -1.9, -0.05),
            clean,
            walk: true,
          ),
        ),
        (
          'Walking height, the terrace bench (clean, walk fog)',
          await render(v, d, walker(d, 24, 1, 0.75, -0.06), clean, walk: true),
        ),
      ];
      await sheet('terrain_landscape.png', pics);
      final blend = <(String, ui.Image)>[
        (
          'Dirt path through grass and meadow, close (clean)',
          await render(v, d, looking(d, -9, 12, 0.4, -0.8, 7), clean),
        ),
        (
          'Same place (PS1 look)',
          await render(v, d, looking(d, -9, 12, 0.4, -0.8, 7), ps1),
        ),
        (
          'Sand in the hollow meets grass (clean)',
          await render(v, d, looking(d, 14, 13, 2.2, -0.7, 12), clean),
        ),
        (
          'Gravel terrace and the path (clean)',
          await render(v, d, looking(d, 15, -4, -0.6, -0.75, 10), clean),
        ),
        (
          'A big grass field low down: no repeat (clean)',
          await render(v, d, walker(d, 22, 26, 0.75, -0.12), clean),
        ),
        (
          'The field from above, 40 m across (clean)',
          await render(v, d, looking(d, 14, 16, 0.3, -1.25, 34), clean),
        ),
      ];
      await sheet('terrain_blend.png', blend);
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
