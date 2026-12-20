// Pictures and numbers for the kitchen / garage pack's surfaces: the new
// finishes as swatches, a room with each door and window style, the
// decals, and the depth-buffer check of every new shell and decal.
//
//   flutter test tool/surfaces_sheet_test.dart --dart-define=OUT=some/dir \
//     [--dart-define=PART=measure|progress|final|all]
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/flush_subjects.dart';

Future<void> _png(ui.Image img, String path) async {
  final b = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(Uint8List.sublistView(b!));
}

/// The Creator's corner camera on [d] (room_stage.dart's RoomCam).
Camera creatorCam(
  RoomDesign d, {
  double yaw = 0.75,
  double pitch = -0.6,
  double zoom = 1,
}) {
  const fov = 40.0;
  final k = math.tan(fov / 2 * math.pi / 180);
  final span = math.max(d.widthM, d.depthM);
  final dist = (span * 1.1 / 2 / k + span * 0.25) / zoom;
  final c = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.05);
  c.position = Vector3(0, d.height * 0.3, 0) - c.forward * dist;
  return c;
}

/// The doors room: every door style, two decals on the walls, the
/// splat and spill on the floor.
RoomDesign doorsRoom() {
  RoomOpening op(String s, RoomWall w, int at) =>
      RoomOpening.of('o$s', openingStyle(s), w, at);
  var d = RoomDesign(
    name: 'Doors',
    width: 16,
    depth: 12,
    height: 2.8,
    floor: 'pkConcrete',
    walls: 'pkPaintedBrick',
    ceiling: 'pkCorrugated',
    openings: [
      op('shutter', RoomWall.back, 1),
      op('entry', RoomWall.back, 9),
      op('plank', RoomWall.back, 12),
      op('porthole', RoomWall.left, 2).copyWith(open: true),
      op('steel', RoomWall.left, 6),
      op('slatted', RoomWall.left, 9).copyWith(open: true, swingIn: false),
    ],
  );
  d = d.withOpening(d.opening('oshutter')!.copyWith(lift: 0.5));
  for (final (t, x, z, turn) in [
    ('dc_pink_tag', 15, 2, 3),
    ('dc_cyan_tag', 15, 7, 3),
    ('dc_crack', 11, 0, 0),
    ('dc_teal_drip', 7, 0, 0),
    ('dc_splat', 6, 5, 0),
    ('dc_spill', 9, 8, 0),
  ]) {
    final (next, why) = placeObject(d, t, x, z, turn);
    if (next == null) throw StateError('$t: $why');
    d = next;
  }
  return d;
}

/// The windows room: every window style, sticker bombs and a drip.
RoomDesign windowsRoom() {
  RoomOpening op(String s, RoomWall w, int at) =>
      RoomOpening.of('o$s', openingStyle(s), w, at);
  var d = RoomDesign(
    name: 'Windows',
    width: 16,
    depth: 12,
    height: 2.6,
    floor: 'pkLinoleum',
    walls: 'pkKitchenBorder',
    ceiling: 'skaterPlaster',
    openings: [
      op('taped', RoomWall.back, 1),
      op('slider', RoomWall.back, 5),
      op('factory', RoomWall.back, 10),
      op('round', RoomWall.left, 1),
      op('glassBlock', RoomWall.left, 4),
      op('arch', RoomWall.left, 7),
      RoomOpening.of('door', openingStyle('entry'), RoomWall.left, 10),
    ],
  );
  for (final (t, x, z, turn) in [
    ('dc_stickers', 8, 0, 0),
    ('dc_stickers_alt', 14, 0, 0),
    ('dc_pink_drip', 15, 4, 3),
  ]) {
    final (next, why) = placeObject(d, t, x, z, turn);
    if (next == null) throw StateError('$t: $why');
    d = next;
  }
  return d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/surfaces');
  const part = String.fromEnvironment('PART', defaultValue: 'all');
  bool want(String p) => part == 'all' || part == p;
  final r = Renderer();

  double shoot(
    ui.Canvas canvas,
    Scene scene,
    Camera cam,
    double x,
    double y,
    int size,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()));
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF2A2834),
    );
    final f = flushFrame(
      r,
      scene,
      cam,
      size,
      canvas: canvas,
      options: const RenderOptions(fog: false, wobble: false),
    );
    canvas.restore();
    return f.per10k;
  }

  Future<(Scene, RoomView)> roomScene(RoomDesign d) async {
    final v = await instantiateRoom(buildRoomModel(d));
    final scene = Scene(
      sky: 0xFF2A2834,
      ambient: 0xFF8A8494,
      sunDirection: Vector3(-0.3, -1, -0.5),
      sunColor: 0xFFE8E2D6,
      fogNear: 60,
      fogFar: 90,
    )..root.add(v.root);
    v.light(scene);
    return (scene, v);
  }

  /// Every finish as a swatch (2×2 repeats' worth of a 4 m tile is too
  /// small: one repeat, [s] pixels), the pack's first.
  void swatches(ui.Canvas canvas, double y0, int s, int cols) {
    final list = [
      ...packFinishes,
      for (final f in roomFinishes)
        if (!packFinishes.contains(f)) f,
    ];
    final paint = ui.Paint();
    for (final (i, f) in list.indexed) {
      final px = f.pixels();
      final n = f.size;
      final ox = (i % cols) * (s + 8) + 8.0, oy = y0 + (i ~/ cols) * (s + 8);
      final k = s / n;
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          paint.color = ui.Color(px[y * n + x]);
          canvas.drawRect(
            ui.Rect.fromLTWH(ox + x * k, oy + y * k, k + 0.3, k + 0.3),
            paint,
          );
        }
      }
      if (i < packFinishes.length) {
        canvas.drawRect(
          ui.Rect.fromLTWH(ox - 3, oy - 3, s + 6.0, 3),
          paint..color = const ui.Color(0xFFFF5AA8),
        );
      }
    }
  }

  test('measure: every new shell and decal against a depth buffer', () async {
    if (!want('measure')) return;
    final report = StringBuffer();
    for (final s in objectSubjects()) {
      if (!s.name.startsWith('obj:dc_')) continue;
      final res = checkSubject(s);
      report.writeln(res);
      // ignore: avoid_print
      print(res);
    }
    final styles = {for (final s in openingStyles) s.id};
    for (final (name, d) in shellDesigns()) {
      final parts = name.split(':');
      if (!styles.contains(parts[1]) && !parts[2].startsWith('pk')) continue;
      final s = await roomSubject(name, d);
      final res = checkSubject(s);
      report.writeln(res);
      // ignore: avoid_print
      print(res);
      s.dispose?.call();
    }
    for (final d in [doorsRoom(), windowsRoom()]) {
      final s = await roomSubject('room:${d.name}', d);
      report.writeln(checkSubject(s));
      s.dispose?.call();
    }
    // ignore: avoid_print
    print(report);
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('progress: finishes and the doors room', () async {
    if (!want('progress')) return;
    const w = 1280, h = 500 + 640;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, w + 0.0, h + 0.0),
      ui.Paint()..color = const ui.Color(0xFF1E1A2A),
    );
    swatches(canvas, 8, 112, 10);
    final d = doorsRoom();
    final (scene, v) = await roomScene(d);
    final cam = creatorCam(d);
    v.cutaway(cam.forward);
    shoot(canvas, scene, cam, 0, 500, 640);
    final cam2 = creatorCam(d, yaw: -0.8, pitch: -0.5);
    v.cutaway(cam2.forward);
    shoot(canvas, scene, cam2, 640, 500, 640);
    final img = await rec.endRecording().toImage(w, h);
    Directory(out).createSync(recursive: true);
    await _png(img, '$out/surfaces_progress.png');
    v.dispose();
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('final: swatches, every door and window, decals, inside', () async {
    if (!want('final')) return;
    const w = 1440, cell = 720, top = 340, h = top + 4 * cell;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, w + 0.0, h + 0.0),
      ui.Paint()..color = const ui.Color(0xFF1E1A2A),
    );
    swatches(canvas, 8, 96, 13);
    final juno = await instantiateFacet(FacetModel.build(junoDesign.toSpec()));
    var y = top + 0.0;
    for (final d in [doorsRoom(), windowsRoom()]) {
      final (scene, v) = await roomScene(d);
      // Juno by a door for scale.
      final (jx, jz) = d.cellCentre(10, 1.5);
      juno.root.position = Vector3(jx, 0, jz);
      juno.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), 0.4);
      scene.root.add(juno.root);
      final views = [
        creatorCam(d),
        creatorCam(d, yaw: -0.8, pitch: -0.5),
        creatorCam(d, yaw: 0.3, pitch: -0.3, zoom: 1.8),
      ];
      for (final (i, cam) in views.indexed) {
        v.cutaway(cam.forward);
        shoot(
          canvas,
          scene,
          cam,
          (i % 2) * cell + 0.0,
          y + (i ~/ 2) * cell,
          cell,
        );
      }
      // Inside, looking up at the ceiling and the far corner.
      final inside = Camera(yaw: 0.75, pitch: 0.3, fov: 62, near: 0.05);
      inside.position = Vector3(d.widthM * 0.4, 1.6, d.depthM * 0.4);
      v.cutawayAt(inside.position);
      shoot(canvas, scene, inside, cell + 0.0, y + cell, cell);
      scene.root.children.remove(juno.root);
      y += 2.0 * cell;
      v.dispose();
    }
    final img = await rec.endRecording().toImage(w, h);
    Directory(out).createSync(recursive: true);
    await _png(img, '$out/surfaces.png');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('presets: the kitchen and the garage with the pack surfaces', () async {
    if (!want('presets')) return;
    const cell = 720;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (i, d) in [kitchenSample, garageSample].indexed) {
      final (scene, v) = await roomScene(d);
      for (final (j, cam) in [
        creatorCam(d),
        creatorCam(d, yaw: 2.6, pitch: -0.5),
      ].indexed) {
        v.cutaway(cam.forward);
        shoot(canvas, scene, cam, j * cell + 0.0, i * cell + 0.0, cell);
      }
      v.dispose();
    }
    final img = await rec.endRecording().toImage(2 * cell, 2 * cell);
    Directory(out).createSync(recursive: true);
    await _png(img, '$out/surfaces_presets.png');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
