// Pictures and numbers for the skater bedroom (the owner's concept pack):
// every skater object checked against a depth-buffered drawing (wrong
// pixels per 10000, coplanar area) and drawn from four sides, the room
// at the Creator's camera and from the doorway with Juno by the bed.
//
//   flutter test tool/skater_sheet_test.dart --dart-define=OUT=some/dir \
//     [--dart-define=PART=progress|objects|room|all]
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
Camera creatorCam(RoomDesign d, {double yaw = 0.75, double pitch = -0.6}) {
  const fov = 40.0;
  final k = math.tan(fov / 2 * math.pi / 180);
  final span = math.max(d.widthM, d.depthM);
  final dist = span * 1.1 / 2 / k + span * 0.25;
  final c = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.05);
  c.position = Vector3(0, d.height * 0.3, 0) - c.forward * dist;
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/skater');
  const part = String.fromEnvironment('PART', defaultValue: 'all');
  bool want(String p) => part == 'all' || part == p;
  final r = Renderer();

  /// Draws [scene] from [cam] into a [w]×[h] cell of [canvas] at ([x],
  /// [y]): its wrong pixels per 10000 back.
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
      ui.Paint()..color = const ui.Color(0xFF8C8C96),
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

  Future<void> save(ui.PictureRecorder rec, int w, int h, String name) async {
    final img = await rec.endRecording().toImage(w, h);
    Directory(out).createSync(recursive: true);
    await _png(img, '$out/$name');
    img.dispose();
  }

  test('skater objects: checked and drawn', () async {
    if (!want('objects')) return;
    final types = [
      for (final t in roomObjects)
        if (t.id.startsWith('sk')) t,
    ];
    final report = StringBuffer();
    const cell = 220, cols = 8;
    final rows = (types.length / 2).ceil();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (i, t) in types.indexed) {
      for (final s in [
        {'on': true, 'open': false},
        if (t.tags.swap != null) {'on': true, 'alt': true},
        if (t.tags.light != null) {'on': false},
      ]) {
        final n = objectNode(t, state: s);
        final sub = FlushSubject(
          'obj:${t.id} $s',
          flushScene()..root.add(n),
          n,
        );
        final res = checkSubject(sub);
        report.writeln(res);
      }
      final n = objectNode(t);
      final scene = flushScene()..root.add(n);
      final b = visibleBounds(n)!;
      for (var k = 0; k < 4; k++) {
        final at = (i * 4 + k);
        shoot(
          canvas,
          scene,
          flushCamera(b, 0.6 + k * math.pi / 2, k.isEven ? -0.45 : -0.2),
          (at % cols) * cell.toDouble(),
          (at ~/ cols) * cell.toDouble(),
          cell,
        );
      }
    }
    await save(rec, cols * cell, rows * cell, 'skater_objects.png');
    Directory(out).createSync(recursive: true);
    File('$out/skater_objects.txt').writeAsStringSync(report.toString());
    // ignore: avoid_print
    print(report);
  }, timeout: const Timeout(Duration(minutes: 20)));

  Future<(Scene, RoomView)> roomScene(RoomDesign d) async {
    final v = await instantiateRoom(buildRoomModel(d));
    final scene = Scene(
      sky: 0xFF8C8C96,
      ambient: 0xFF8A8494,
      sunDirection: Vector3(-0.3, -1, -0.5),
      sunColor: 0xFFE8E2D6,
      fogNear: 60,
      fogFar: 90,
    )..root.add(v.root);
    v.light(scene);
    return (scene, v);
  }

  test('progress: the room finishes and the bed', () async {
    if (!want('progress')) return;
    var d = skaterBedroomSample.copyWith(objects: const []);
    d = placeObject(d, 'skBed', 0, 0, 0).$1!;
    d = placeObject(d, 'skRug', 2, 3, 0).$1!;
    final (scene, v) = await roomScene(d);
    const size = 640;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final cam = creatorCam(d);
    v.cutaway(cam.forward);
    final a = shoot(canvas, scene, cam, 0, 0, size);
    final bed = Camera(yaw: 0.5, pitch: -0.35, fov: 40, near: 0.05);
    final (bx, bz) = d.cellCentre(0.5, 1.5);
    bed.position = Vector3(bx, 0.5, bz) - bed.forward * 2.6;
    v.cutaway(bed.forward);
    final b = shoot(canvas, scene, bed, size.toDouble(), 0, size);
    await save(rec, size * 2, size, 'skater_progress.png');
    // ignore: avoid_print
    print('progress: creator $a, bed $b wrong/10k');
    v.dispose();
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the skater bedroom: creator camera and doorway', () async {
    if (!want('room')) return;
    final d = skaterBedroomSample;
    final (scene, v) = await roomScene(d);
    // Juno beside the bed.
    final juno = await instantiateFacet(FacetModel.build(junoDesign.toSpec()));
    final (jx, jz) = d.cellCentre(2, 2.2);
    juno.root.position = Vector3(jx, 0, jz);
    juno.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), -2.2);
    scene.root.add(juno.root);
    const size = 720;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final cam = creatorCam(d);
    v.cutaway(cam.forward);
    final a = shoot(canvas, scene, cam, 0, 0, size);
    // The doorway (the left wall's door), eye height, looking in.
    final (dx, dz) = d.cellCentre(0.2, 6);
    final door = Camera(yaw: -0.5, pitch: -0.2, fov: 62, near: 0.05);
    door.position = Vector3(dx, 1.45, dz);
    v.cutawayAt(door.position);
    final b = shoot(canvas, scene, door, size.toDouble(), 0, size);
    // The other corner and from above.
    final c2 = creatorCam(d, yaw: -0.8, pitch: -0.5);
    v.cutaway(c2.forward);
    final c = shoot(canvas, scene, c2, 0, size.toDouble(), size);
    final c3 = creatorCam(d, yaw: 2.4, pitch: -0.7);
    v.cutaway(c3.forward);
    final e = shoot(canvas, scene, c3, size.toDouble(), size.toDouble(), size);
    await save(rec, size * 2, size * 2, 'skater_room.png');
    final res = checkSubject(
      FlushSubject(
        'room:${d.name}',
        scene,
        v.root,
        prepare: (cam) => v.cutaway(cam.forward),
      ),
    );
    // ignore: avoid_print
    print(
      'room: creator $a, door $b, corner $c, back $e wrong/10k; $res; '
      '${d.objects.length} objects',
    );
    v.dispose();
  }, timeout: const Timeout(Duration(minutes: 20)));
}
