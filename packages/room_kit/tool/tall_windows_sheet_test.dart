// Pictures of the tall windows and the light windows throw in: a hall
// with every shape, the glass patterns, a gallery the light falls on,
// a low room, and the older windows lit.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/tall_windows_sheet_test.dart --dart-define=OUT=some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomOpening _w(
  String id,
  String style,
  RoomWall wall,
  int at, {
  int? width,
  double? tall,
  double? sill,
  String? glass,
  String? tint,
  int? light,
  double power = 1,
}) => RoomOpening.of(id, openingStyle(style), wall, at).copyWith(
  width: width,
  tall: () => tall,
  sillAt: () => sill,
  glass: () => glass,
  tint: () => tint,
  light: () => light,
  power: power,
);

/// A hall 14 by 12 m, 7 m high, every shape on it.
RoomDesign tallHall() => repairRoom(
  RoomDesign(
    name: 'Hall',
    width: 28,
    depth: 24,
    height: 7,
    floor: 'dgRuinFlags',
    walls: 'dgRuinCourses',
    openings: [
      _w(
        'w1',
        'tallPointed',
        RoomWall.back,
        2,
        width: 4,
        tall: 5,
        sill: 1,
        light: 0xFFFFF4E0,
      ),
      _w(
        'w2',
        'tallRound',
        RoomWall.back,
        9,
        width: 9,
        sill: 1.8,
        glass: 'grooves',
        tint: 'arcade',
        light: 0xFFFFF4E0,
      ),
      _w(
        'w3',
        'tallPointed',
        RoomWall.back,
        21,
        width: 4,
        tall: 5,
        sill: 1,
        light: 0xFFFFF4E0,
      ),
      _w(
        'w4',
        'tallColoured',
        RoomWall.left,
        2,
        width: 5,
        tall: 5.4,
        light: 0xFFFFD890,
        power: 1.25,
      ),
      _w(
        'w5',
        'tallColoured',
        RoomWall.left,
        9,
        width: 5,
        tall: 5.4,
        glass: 'sunrise',
        tint: 'sunset',
        light: 0xFFFFD890,
        power: 1.25,
      ),
      _w(
        'w6',
        'tallLeaded',
        RoomWall.left,
        16,
        width: 5,
        tall: 5.4,
        light: 0xFFFFD890,
        power: 1.25,
      ),
    ],
  ),
);

/// Every glass pattern, a tint each.
RoomDesign glassHall() => repairRoom(
  RoomDesign(
    name: 'Glass',
    width: 38,
    depth: 14,
    height: 5,
    floor: 'dgRuinFlags',
    walls: 'dgRuinCourses',
    openings: [
      for (final (i, g) in windowGlass.indexed)
        _w(
          'g$i',
          i.isEven ? 'tallColoured' : 'tallPointed',
          RoomWall.back,
          2 + i * 5,
          width: 4,
          tall: 3.8,
          sill: 0.8,
          glass: g.$1,
          tint: windowTints[i].$1,
          light: 0xFFFFF4E0,
        ),
    ],
  ),
);

/// A low room, older windows lit, a deck in the light.
RoomDesign lowRoom({int? light = 0xFFFF9A5A}) => repairRoom(
  RoomDesign(
    name: 'Low',
    width: 16,
    depth: 12,
    height: 3.6,
    floor: 'dgRuinFlags',
    walls: 'dgRuinCourses',
    decks: const [
      RoomDeck(id: 'deck1', x: 2, z: 3, width: 5, depth: 6, height: 1),
    ],
    openings: [
      _w('a', 'round', RoomWall.back, 7, light: light),
      _w('b', 'factory', RoomWall.back, 11, light: light),
      _w(
        'c',
        'tallLeaded',
        RoomWall.left,
        4,
        width: 4,
        tall: 2,
        sill: 1.4,
        tint: 'lagoon',
        light: light,
      ),
    ],
  ),
);

/// A narrow passage: the light reaches the far wall.
RoomDesign passage() => repairRoom(
  RoomDesign(
    name: 'Passage',
    width: 24,
    depth: 7,
    height: 6,
    floor: 'dgRuinFlags',
    walls: 'dgRuinCourses',
    openings: [
      for (var i = 0; i < 3; i++)
        _w(
          'p$i',
          'tallPointed',
          RoomWall.back,
          2 + i * 7,
          width: 4,
          tall: 4.4,
          sill: 1.2,
          glass: windowGlass[i + 1].$1,
          tint: windowTints[i + 2].$1,
          light: 0xFF9AB8FF,
        ),
      RoomOpening.of('door', openingStyle('plank'), RoomWall.front, 10),
    ],
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/windows');

  test('sheet', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer.enabled ? GpuRenderer() : Renderer();
    const w = 760, h = 560;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    Future<void> shot(
      int i,
      RoomDesign d,
      Vector3 at,
      double yaw,
      double pitch, {
      bool clean = false,
      double fov = 62,
    }) async {
      final v = await instantiateRoom(buildRoomModel(d));
      final scene = Scene(
        sky: 0xFF2A2834,
        ambient: 0xFF6A6C74,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: 0xFFE8E2D6,
        fogNear: 60,
        fogFar: 90,
      )..root.add(v.root);
      v.light(scene);
      final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.05)
        ..position = at;
      v.cutawayAt(at);
      final img = await r.renderImage(
        scene,
        cam,
        clean ? RenderOptions.clean : const RenderOptions(fog: false),
        width: w,
        height: h,
      );
      canvas.drawImage(
        img,
        ui.Offset((i % 2) * w + 0.0, (i ~/ 2) * h + 0.0),
        ui.Paint(),
      );
      v.dispose();
    }

    final hall = tallHall();
    await shot(0, hall, Vector3(4.5, 2.6, 5.4), math.pi * 0.2, 0.02);
    await shot(
      1,
      hall,
      Vector3(5.2, 3.4, 4.5),
      math.pi * 0.36,
      -0.12,
      clean: true,
    );
    final g = glassHall();
    await shot(2, g, Vector3(-4.6, 2.4, 3.2), 0, 0, clean: true, fov: 70);
    await shot(3, g, Vector3(4.6, 2.4, 3.2), 0, 0, fov: 70);
    await shot(4, lowRoom(), Vector3(3.2, 2.9, 2.4), 0.95, -0.4);
    await shot(5, passage(), Vector3(5, 2.6, -1.1), 2.1, -0.05);
    final img = await rec.endRecording().toImage(2 * w, 3 * h);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/tall_windows.png').writeAsBytesSync(Uint8List.sublistView(b!));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
