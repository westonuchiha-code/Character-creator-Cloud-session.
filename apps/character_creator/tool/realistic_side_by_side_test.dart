// The same room in the realistic look twice, a non-anime man in both:
// left with the cartoon style's objects, right with the realistic
// style's ([ObjectStyle]) in their places.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_side_by_side_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/room_style');

/// A room: its cells, finishes, what stands where (cell x, z, turn; the
/// cartoon style's types), the camera and where the man stands.
typedef _Room = ({
  String file,
  RoomDesign shell,
  List<(String, int, int, int)> things,
  Vector3 look,
  double yaw,
  double pitch,
  double dist,
  Vector3 stand,
  double facing,
});

final _rooms = <_Room>[
  (
    file: 'bedsit',
    shell: const RoomDesign(
      name: 'Bedsit',
      width: 12,
      depth: 9,
      height: 2.6,
      floor: 'phBoardFloor',
      walls: 'whitePlaster',
      ceiling: 'whitePlaster',
      style: RoomStyle.realistic,
    ),
    things: [
      ('ktFridge', 0, 0, 0),
      ('ktRange', 2, 0, 0),
      ('tvStand', 5, 0, 0),
      ('tv', 5, 0, 0),
      ('bed', 9, 0, 0),
    ],
    look: Vector3(0.12, 0.98, -1.2),
    yaw: 0.1,
    pitch: -0.24,
    dist: 4.55,
    stand: Vector3(1.22, 0, -1.0),
    facing: 15,
  ),
  (
    file: 'sitting',
    shell: const RoomDesign(
      name: 'Sitting room',
      width: 13,
      depth: 9,
      height: 2.6,
      floor: 'phBoardFloor',
      walls: 'whitePlaster',
      ceiling: 'whitePlaster',
      style: RoomStyle.realistic,
    ),
    things: [
      ('ktSink', 0, 0, 0),
      ('wardrobe', 3, 0, 0),
      ('sofa', 6, 0, 0),
      ('floorLamp', 10, 0, 0),
      ('plant', 12, 0, 0),
      ('armchair', 10, 3, 3),
      ('chair', 2, 3, 1),
    ],
    look: Vector3(0.05, 0.9, -1.0),
    yaw: 0.1,
    pitch: -0.27,
    dist: 4.9,
    stand: Vector3(-0.35, 0, -0.75),
    facing: 15,
  ),
  (
    file: 'lab',
    shell: const RoomDesign(
      name: 'Laboratory',
      width: 15,
      depth: 10,
      height: 2.8,
      floor: 'phBoardFloor',
      walls: 'whitePlaster',
      ceiling: 'whitePlaster',
      style: RoomStyle.realistic,
    ),
    things: [
      ('lbTank', 0, 0, 0),
      ('lbGenerators', 6, 0, 0),
      ('lbDesk', 11, 0, 0),
      ('table', 8, 4, 0),
      ('reRatCage', 8, 4, 0),
      ('reCage', 10, 4, 0),
    ],
    look: Vector3(0.3, 0.95, -1.1),
    yaw: 0.1,
    pitch: -0.24,
    dist: 6.3,
    stand: Vector3(-1.5, 0, -0.4),
    facing: 15,
  ),
  (
    file: 'store',
    shell: const RoomDesign(
      name: 'General store',
      width: 13,
      depth: 10,
      height: 2.8,
      floor: 'phBoardFloor',
      walls: 'whitePlaster',
      ceiling: 'whitePlaster',
      style: RoomStyle.realistic,
    ),
    things: [
      ('twGondola', 0, 0, 0),
      ('twGondola', 3, 0, 0),
      ('twMagRack', 7, 0, 0),
      ('twCheckout', 8, 4, 0),
      ('hlFruitCrate', 1, 4, 0),
      ('hlFruitCrate', 3, 4, 0),
    ],
    look: Vector3(0.1, 0.9, -1.0),
    yaw: 0.1,
    pitch: -0.27,
    dist: 5.3,
    stand: Vector3(1.75, 0, -1.25),
    facing: 5,
  ),
  // (The counter from the side of whoever serves.)
  (
    file: 'counter',
    shell: const RoomDesign(
      name: 'Counter',
      width: 8,
      depth: 8,
      height: 2.8,
      floor: 'phBoardFloor',
      walls: 'whitePlaster',
      ceiling: 'whitePlaster',
      style: RoomStyle.realistic,
    ),
    things: [('twCheckout', 2, 3, 2)],
    look: Vector3(-0.2, 0.95, -0.2),
    yaw: 0.35,
    pitch: -0.45,
    dist: 2.1,
    stand: Vector3(1.6, 0, -1.2),
    facing: -30,
  ),
];

/// [r] with everything the realistic style has a version of in it.
RoomDesign _filled(_Room r, {required bool realistic}) {
  var d = r.shell;
  for (final (type, x, z, turn) in r.things) {
    final t = roomObjectType(type)!;
    // (Made in the realistic style alone.)
    if (t.isRealistic && !realistic) continue;
    final other = otherStylesOf(t)[ObjectStyle.realistic]?.first.id;
    final (next, problem) = placeObject(
      d,
      realistic ? other ?? type : type,
      x,
      z,
      turn,
    );
    if (next == null) throw StateError('$type at $x, $z: $problem');
    d = next;
  }
  return d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final s in _rooms) {
    test('side by side: ${s.file}', () async {
      final f = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
      if (f.existsSync()) {
        await (FontLoader(
              'S',
            )..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
            .load();
      }
      expect(await GpuRenderer.prepare(), isTrue);
      final r = GpuRenderer();
      Directory(_out).createSync(recursive: true);
      final glb = realisticGlbJob((
        RealisticDesign.dressed().toJson(),
        const [],
        false,
        512,
      ));
      const w = 1100, h = 900;
      final cam = Camera(yaw: s.yaw, pitch: s.pitch, fov: 50, near: 0.05);
      cam.position = s.look - cam.forward * s.dist;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawColor(const ui.Color(0xFF1E1E22), ui.BlendMode.src);
      for (final (i, real) in [false, true].indexed) {
        final d = _filled(s, realistic: real);
        final view = await instantiateRoom(buildRoomModel(d));
        view.cutaway(cam.forward);
        final scene = Scene(
          sky: 0xFF1C1B1E,
          ambient: 0xFF55565C,
          sunDirection: Vector3(-0.4, -1, -0.45),
          sunColor: 0xFFD8CEBC,
          fogNear: 60,
          fogFar: 90,
        )..root.add(view.root);
        view.light(scene);
        final who = (await loadGltfModel(glb, name: 'who')).node;
        hangArms(who, 9);
        who
          ..position = s.stand.clone()
          ..rotation = Quaternion.axisAngle(
            Vector3(0, 1, 0),
            s.facing * math.pi / 180,
          );
        scene.root.add(who);
        final p = await r.renderImage(
          scene,
          cam,
          RenderOptions.clean,
          width: w,
          height: h,
        );
        c.drawImage(p, ui.Offset(i * (w + 10.0), 44), ui.Paint());
        final text = ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'S', fontSize: 26),
        )..addText(real ? 'New: realistic style' : 'Old: cartoon style');
        c.drawParagraph(
          text.build()..layout(const ui.ParagraphConstraints(width: 900)),
          ui.Offset(i * (w + 10.0) + 10, 6),
        );
        r.clearCache();
        view.dispose();
      }
      final img = await rec.endRecording().toImage(w * 2 + 10, h + 44);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/side_by_side_${s.file}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
