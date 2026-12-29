// Pictures of a gallery: doors, windows, torches and pictures on the
// wall over a deck, over those of the floor below.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/gallery_sheet_test.dart --dart-define=OUT=some/dir
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// A hall with a gallery round two sides.
RoomDesign galleryHall() {
  RoomOpening op(
    String id,
    String style,
    RoomWall wall,
    int at, {
    int level = 1,
    int? width,
    double? tall,
    double? sill,
    String? tint,
    bool open = false,
    int? light,
  }) => RoomOpening.of(id, openingStyle(style), wall, at).copyWith(
    level: level,
    width: width,
    tall: () => tall,
    sillAt: () => sill,
    tint: () => tint,
    open: open,
    light: () => light,
  );
  var d = repairRoom(
    RoomDesign(
      name: 'Gallery',
      width: 28,
      depth: 22,
      height: 6.6,
      floor: 'dgRuinFlags',
      walls: 'dgRuinCourses',
      decks: const [
        RoomDeck(
          id: 'deck1',
          x: 0,
          z: 0,
          width: 28,
          depth: 5,
          height: 3,
          stairs: [RoomStair(id: 'st', side: RoomWall.front, at: 20, width: 4)],
        ),
        RoomDeck(id: 'deck2', x: 0, z: 5, width: 4, depth: 17, height: 3),
      ],
      openings: [
        op('a', 'plank', RoomWall.back, 4, open: true),
        op('a0', 'entry', RoomWall.back, 4, level: 0),
        op(
          'b',
          'tallColoured',
          RoomWall.back,
          10,
          width: 5,
          tall: 2.8,
          sill: 0.8,
          light: 0xFFFFD890,
        ),
        op('b0', 'archway', RoomWall.back, 11, level: 0),
        op('c', 'archway', RoomWall.back, 20),
        op(
          'e',
          'tallPointed',
          RoomWall.left,
          8,
          width: 4,
          tall: 2.8,
          sill: 0.8,
          light: 0xFFFFD890,
        ),
        op('f', 'plank', RoomWall.left, 15),
      ],
    ),
  );
  for (final (t, x, z, turn, level) in [
    ('dwTorch', 8, 0, 0, 1),
    ('dwTorch', 17, 0, 0, 1),
    ('dwTorch', 8, 0, 0, 0),
    ('dc_pink_tag', 0, 2, 1, 1),
  ]) {
    final (next, why) = placeObject(d, t, x, z, turn, level: level);
    if (next == null) throw StateError('$t: $why');
    d = next;
  }
  return d;
}

/// A hall 14 by 9 m with a gallery round two sides in one set of styles.
RoomDesign styledGallery(
  String? columns,
  String? arches,
  String? rail, {
  int? trim,
  double height = 3,
}) {
  RoomDeck deck(String id, int x, int z, int w, int dd, [RoomStair? s]) =>
      RoomDeck(
        id: id,
        x: x,
        z: z,
        width: w,
        depth: dd,
        height: height,
        columns: columns,
        arches: arches,
        rail: rail,
        trim: trim,
        stairs: [?s],
      );
  return repairRoom(
    RoomDesign(
      name: 'Styles',
      width: 28,
      depth: 18,
      height: 6.4,
      floor: 'dgRuinFlags',
      walls: 'dgRuinCourses',
      decks: [
        deck(
          'k1',
          0,
          0,
          28,
          5,
          const RoomStair(id: 'st', side: RoomWall.front, at: 21, width: 4),
        ),
        deck('k2', 0, 5, 4, 13),
      ],
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/gallery');

  test('sheet', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer.enabled ? GpuRenderer() : Renderer();
    const w = 760, h = 560;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final d = galleryHall();
    final v = await instantiateRoom(buildRoomModel(d));
    for (final (i, (at, yaw, pitch, clean)) in [
      (Vector3(3.4, 2.2, 5.0), 0.35, 0.02, false),
      (Vector3(-0.6, 3.2, 4.8), 0.1, 0.02, true),
      (Vector3(-1.5, 4.5, -3.2), 0.2, -0.05, true),
      (Vector3(5.6, 5.4, 4.6), 0.9, -0.3, false),
    ].indexed) {
      final scene = Scene(
        sky: 0xFF2A2834,
        ambient: 0xFF6A6C74,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: 0xFFE8E2D6,
        fogNear: 60,
        fogFar: 90,
      )..root.add(v.root);
      v.light(scene);
      final cam = Camera(yaw: yaw, pitch: pitch, fov: 64, near: 0.05)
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
      scene.root.children.remove(v.root);
    }
    v.dispose();
    final img = await rec.endRecording().toImage(2 * w, 2 * h);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/gallery.png').writeAsBytesSync(Uint8List.sublistView(b!));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('styles', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer.enabled ? GpuRenderer() : Renderer();
    const w = 760, h = 520;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (i, (d, clean)) in [
      (styledGallery('pier', 'round', 'banister'), true),
      (styledGallery('round', 'pointed', 'banister', trim: 0xFFE8A0B0), false),
      (styledGallery('twisted', 'low', 'iron', trim: 0xFF3CA8A0), true),
      (styledGallery('blocks', null, 'iron'), false),
      (styledGallery('round', null, 'banister', height: 2.4), true),
      (styledGallery(null, 'round', null), false),
    ].indexed) {
      final v = await instantiateRoom(buildRoomModel(d));
      final scene = Scene(
        sky: 0xFF2A2834,
        ambient: 0xFF6A6C74,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: 0xFFE8E2D6,
        fogNear: 60,
        fogFar: 90,
      )..root.add(v.root);
      final at = Vector3(1.6, 2.3, 4.2);
      final cam = Camera(yaw: 0.25, pitch: 0.0, fov: 72, near: 0.05)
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
    final img = await rec.endRecording().toImage(2 * w, 3 * h);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/styles.png').writeAsBytesSync(Uint8List.sublistView(b!));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
