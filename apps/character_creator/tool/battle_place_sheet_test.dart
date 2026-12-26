// Review sheets of room_kit's ready-made battle places (battlePlaces:
// the desert road, the town street, the great hall), one a place
// (`place_<name>.png`): through its battle camera with the junkyard ape
// on the huge enemy's spot, the same in the PS1 look with a post on each
// of the group's spots, from above, from the party's eyes, from behind
// the enemies, and the parked vehicle's ground (a box its size).
// PLACE=<part of a name> draws only that one.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/battle_place_sheet_test.dart --dart-define=OUT=../../review/boss
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/rooms/room_stage.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighting_kit/lighting_kit.dart' show shadowImage;
import 'package:monster_kit/monster_kit.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '../../review/boss');
const _place = String.fromEnvironment('PLACE');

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
  test('the battle places', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      await l.load();
    }
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    final renderer = GpuRenderer();
    for (final d in battlePlaces) {
      if (!d.name.toLowerCase().contains(_place.toLowerCase())) continue;
      final b = d.battle!;
      final ape = await instantiateMonster(
        buildMonsterModel(MonsterKit.repair(junkApeType.start)),
      );
      ape.pose('battleIdle', 0.3);
      final (hx, hy, hz) = battleSpotAt(d, b.huge!);
      ape.root
        ..position = Vector3(hx, hy, hz)
        ..rotation = Quaternion.axisAngle(
          Vector3(0, 1, 0),
          battleFacing(b, b.huge!, party: false),
        );
      final shade = MonsterShadow(ape, await shadowImage());
      Node posts(List<BattleSpot> spots, int colour, double h) {
        final n = Node(name: 'posts');
        for (final s in spots) {
          final (x, y, z) = battleSpotAt(d, s);
          n.add(
            Node(
              mesh: boxMesh(0.5, h, 0.3),
              material: Surface(color: colour, lit: false),
            )..position = Vector3(x, y + h / 2, z),
          );
        }
        return n;
      }

      final party = posts(b.party, 0xFFE8457A, 1.75);
      final group = posts(b.enemies, 0xFF3A7CF0, 2.4);
      final car = Node(name: 'vehicle');
      for (final v in b.vehicles.cast<BattleParking>()) {
        car.add(
          Node(
              mesh: boxMesh(1.7, 1.45, 4.2),
              material: Surface(color: 0xFF30B8A0, lit: false),
            )
            ..position = Vector3(v.x, groundHeight(d, v.x, v.z) + 0.73, v.z)
            ..rotation = Quaternion.axisAngle(
              Vector3(0, 1, 0),
              v.turn * math.pi / 180,
            ),
        );
      }
      final cam = battleCameraOf(d, b);
      final (yaw, pitch) = cam.yawPitch;
      final battle = Camera(yaw: yaw, pitch: pitch, fov: cam.fov, near: 0.05)
        ..position = Vector3(cam.position.$1, cam.position.$2, cam.position.$3);
      final (px, _, pz) = battleSpotAt(d, b.party[1]);
      final toEnemy = (Vector3(hx, 0, hz) - Vector3(px, 0, pz)).normalized();
      final side = Vector3(-toEnemy.z, 0, toEnemy.x);
      final top = d.outdoor ? 40.0 : d.height - 0.3;
      final v0 = b.vehicles.cast<BattleParking>().first;
      final views = <(String, Camera, RenderOptions, bool)>[
        (
          'the battle camera: one huge enemy',
          battle,
          RenderOptions.clean,
          true,
        ),
        (
          'the battle camera, PS1 look: a small group',
          battle,
          RenderOptions(),
          false,
        ),
        (
          'from above',
          d.outdoor
              ? _look(Vector3(18, top, 34), Vector3(0, 0, 0), 50)
              : _look(
                  Vector3(17, top, d.depthM / 2 - 1),
                  Vector3(-6, 0, -4),
                  78,
                ),
          RenderOptions.clean,
          true,
        ),
        (
          'from the party',
          _look(
            Vector3(px, 1.7, pz) - toEnemy * 3 + side * 1.5,
            Vector3(hx, 4.5, hz),
            64,
          ),
          RenderOptions.clean,
          true,
        ),
        (
          'from behind the enemies',
          _look(
            Vector3(hx, 4.5, hz) + toEnemy * 9 - side * 5,
            Vector3(px, 1.5, pz),
            60,
          ),
          RenderOptions.clean,
          false,
        ),
        (
          'the parked vehicle',
          _look(
            Vector3(v0.x, 2.6, v0.z) - toEnemy * 2 + side * 8,
            Vector3(v0.x, 1.0, v0.z) + toEnemy * 6,
            62,
          ),
          RenderOptions.clean,
          true,
        ),
      ];
      const cw = 800, ch = 560, cols = 2;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      final (near, far) = roomFogRange(d);
      final v = await instantiateRoom(buildRoomModel(d));
      final scene = roomScene()
        ..fogNear = near
        ..fogFar = far
        ..sky = d.sky
        ..fogColor = d.sky;
      scene.root
        ..add(v.root)
        ..add(party)
        ..add(car)
        ..add(shade.root)
        ..add(ape.root)
        ..add(group);
      v.light(scene);
      for (final (i, (name, c, o, huge)) in views.indexed) {
        ape.root.visible = huge;
        shade.root.visible = huge;
        group.visible = !huge;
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
              ..addText('${d.name}: $name');
        final p = pb.build()..layout(const ui.ParagraphConstraints(width: 700));
        canvas.drawParagraph(p, at + const ui.Offset(8, 6));
      }
      final rows = (views.length / cols).ceil();
      final img = await rec.endRecording().toImage(cw * cols, ch * rows);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      final slug = d.name.toLowerCase().replaceAll(' ', '_');
      File('$_out/place_$slug.png').writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('MISSED ${d.name}: ${battlePlacesMissed[d.name] ?? {}}');
    }
  }, timeout: Timeout.none);
}
