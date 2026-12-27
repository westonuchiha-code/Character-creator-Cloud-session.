// Review sheet of the scrapyard (room_kit's junkyardSample), the boss
// battle place, with the junkyard ape on its enemy spot: through the
// battle camera (clean and the PS1 look), from above, and from the
// party's eyes; MOVE=<clip> poses the ape (default battleIdle).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/boss_place_sheet_test.dart --dart-define=OUT=../../review/boss
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/rooms/room_stage.dart';
import 'package:car_kit/car_kit.dart' show attachRoomCars;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighting_kit/lighting_kit.dart' show shadowImage;
import 'package:monster_kit/monster_kit.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '../../review/boss');
const _move = String.fromEnvironment('MOVE', defaultValue: 'battleIdle');
const _time = String.fromEnvironment('TIME', defaultValue: '0.3');

Camera _look(Vector3 from, Vector3 to, double fov) {
  final d = to - from;
  return Camera(
    yaw: math.atan2(-d.x, -d.z),
    pitch: math.asin(d.y / d.length),
    fov: fov,
    near: 0.1,
  )..position = from;
}

void main() {
  test('the scrapyard with its boss', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      await l.load();
    }
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    final d = junkyardSample;
    final b = d.battle!;
    final ape = await instantiateMonster(
      buildMonsterModel(MonsterKit.repair(junkApeType.start)),
    );
    ape.pose(_move, double.parse(_time));
    final spot = b.enemies.single;
    final (ex, ey, ez) = battleSpotAt(d, spot);
    ape.root
      ..position = Vector3(ex, ey, ez)
      ..rotation = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        battleFacing(b, spot, party: false),
      );
    final shade = MonsterShadow(ape, await shadowImage());
    // (The party's spots: a post a person's height on each.)
    final posts = Node(name: 'party');
    for (final s in b.party) {
      final (x, y, z) = battleSpotAt(d, s);
      posts.add(
        Node(
          mesh: boxMesh(0.5, 1.75, 0.3),
          material: Surface(color: 0xFFE8457A, lit: false),
        )..position = Vector3(x, y + 0.875, z),
      );
    }
    final cam = battleCameraOf(d, b);
    final (yaw, pitch) = cam.yawPitch;
    final battle = Camera(yaw: yaw, pitch: pitch, fov: cam.fov, near: 0.05)
      ..position = Vector3(cam.position.$1, cam.position.$2, cam.position.$3);
    final near = b.closeCamera!;
    final views = <(String, Camera, RenderOptions)>[
      ('the battle camera', battle, RenderOptions.clean),
      ('the battle camera, PS1 look', battle, RenderOptions()),
      (
        'the closer battle camera',
        _look(
          Vector3(near.position.$1, near.position.$2, near.position.$3),
          Vector3(near.aim.$1, near.aim.$2, near.aim.$3),
          near.fov,
        ),
        RenderOptions.clean,
      ),
      (
        'from above',
        _look(Vector3(26, 46, 44), Vector3(0, 0, -1), 50),
        RenderOptions.clean,
      ),
      (
        'from the party',
        _look(Vector3(-2.5, 1.7, 12.5), Vector3(0, 5, -9), 62),
        RenderOptions.clean,
      ),
      (
        'from behind the boss',
        _look(Vector3(-9, 9, -24), Vector3(0, 2, 4), 55),
        RenderOptions.clean,
      ),
      (
        'the way in',
        _look(Vector3(14, 3.2, 31), Vector3(-2, 2.5, 8), 55),
        RenderOptions.clean,
      ),
      (
        'two of the wrecks, by the way in',
        _look(Vector3(-8, 2.4, 29), Vector3(-15, 0.8, 14), 45),
        RenderOptions.clean,
      ),
      (
        'the wreck behind the boss',
        _look(Vector3(5, 2.2, -18.5), Vector3(1.5, 0.8, -25), 50),
        RenderOptions.clean,
      ),
    ];
    const cw = 800, ch = 560, cols = 2;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final (fogNear, far) = roomFogRange(d);
    final v = await instantiateRoom(buildRoomModel(d));
    await attachRoomCars(v, d);
    final scene = roomScene()
      ..fogNear = fogNear
      ..fogFar = far
      ..sky = d.sky
      ..fogColor = d.sky;
    scene.root
      ..add(v.root)
      ..add(shade.root)
      ..add(ape.root)
      ..add(posts);
    v.light(scene);
    final renderer = GpuRenderer();
    for (final (i, (name, c, o)) in views.indexed) {
      final img = await renderer.renderImage(
        scene,
        c,
        o.drawDistance >= far ? o : o.copyWith(drawDistance: far),
        width: cw,
        height: ch,
      );
      final at = ui.Offset((i % cols) * cw + 0.0, (i ~/ cols) * ch + 0.0);
      canvas.drawImage(img, at, ui.Paint());
      final pb =
          ui.ParagraphBuilder(
              ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 15),
            )
            ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFFFFF)))
            ..addText(name);
      final p = pb.build()..layout(const ui.ParagraphConstraints(width: 700));
      canvas.drawParagraph(p, at + const ui.Offset(8, 6));
    }
    final rows = (views.length / cols).ceil();
    final img = await rec.endRecording().toImage(cw * cols, ch * rows);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/place.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: Timeout.none);
}
