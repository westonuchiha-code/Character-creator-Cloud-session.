// A room in both of its looks (RoomStyle: normal over realistic), from
// the same camera, as the Room Creator builds and lights it, with a
// non-anime character in both.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/room_style_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=ONLY=kitchen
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
const _only = String.fromEnvironment('ONLY');

class _Shot {
  const _Shot(
    this.file,
    this.title,
    this.room,
    this.who, {
    required this.stand,
    required this.facing,
    required this.look,
    required this.yaw,
    required this.pitch,
    required this.dist,
  });
  final String file, title;
  final RoomDesign room;
  final RealisticDesign who;
  final Vector3 stand, look;
  final double facing, yaw, pitch, dist;
}

Future<void> _font() async {
  final l = FontLoader('Inter');
  for (final p in [
    '/usr/share/fonts/opentype/inter/Inter-Bold.otf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ]) {
    final f = File(p);
    if (!f.existsSync()) continue;
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    break;
  }
  await l.load();
}

void _text(ui.Canvas c, String s, double x, double y, double size) {
  final b =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2EEE4)))
        ..addText(s);
  c.drawParagraph(
    b.build()..layout(const ui.ParagraphConstraints(width: 1300)),
    ui.Offset(x, y),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final shots = [
    _Shot(
      'kitchen',
      'Farmhouse kitchen',
      farmKitchenRoom,
      RealisticDesign.dressed(sex: RealisticSex.female),
      stand: Vector3(-1.35, 0, 0.75),
      facing: 25,
      look: Vector3(0.1, 0.85, -0.5),
      yaw: 0.3,
      pitch: -0.22,
      dist: 4.6,
    ),
    _Shot(
      'yard',
      'Loading yard',
      loadingYardArea,
      RealisticDesign.dressed(),
      stand: Vector3(0.4, 0, 1.9),
      facing: 20,
      look: Vector3(1.6, 1.35, -1.5),
      yaw: 0.35,
      pitch: -0.1,
      dist: 7.2,
    ),
    // (Every other ready-made room, from inside its front corner:
    // ONLY=palace_hall. Not without being asked for by name.)
    for (final d
        in _only.isEmpty
            ? const <RoomDesign>[]
            : [...jrpgRooms, townStreetsSample, snowTownSample, forestSample])
      _Shot(
        d.name.toLowerCase().replaceAll(' ', '_'),
        d.name,
        d,
        RealisticDesign.dressed(),
        stand: Vector3(
          d.width * RoomDesign.cell * 0.12,
          0,
          d.depth * RoomDesign.cell * 0.2,
        ),
        facing: 20,
        look: Vector3(0, 1.0, 0),
        yaw: 0.5,
        pitch: -0.3,
        dist:
            math.min(d.depth * RoomDesign.cell, d.width * RoomDesign.cell) *
                0.62 +
            1.6,
      ),
  ];
  for (final s in shots) {
    if (_only.isNotEmpty && _only != s.file) continue;
    test('both looks: ${s.file}', () async {
      await _font();
      expect(await GpuRenderer.prepare(), isTrue);
      final r = GpuRenderer();
      Directory(_out).createSync(recursive: true);
      final glb = realisticGlbJob((s.who.toJson(), const [], false, 512));
      const w = 1200, h = 900;
      final cam = Camera(yaw: s.yaw, pitch: s.pitch, fov: 50, near: 0.05);
      cam.position = s.look - cam.forward * s.dist;
      final pics = <ui.Image>[];
      for (final after in [false, true]) {
        final d = s.room.copyWith(
          style: after ? RoomStyle.realistic : RoomStyle.normal,
        );
        final watch = Stopwatch()..start();
        final model = buildRoomModel(d);
        var tris = 0;
        for (final p in model.root.all) {
          tris += p.mesh?.triangleCount ?? 0;
        }
        // ignore: avoid_print
        print('${s.file} ${d.style.name}: $tris triangles, ${watch.elapsed}');
        final view = await instantiateRoom(model);
        view.cutaway(cam.forward);
        view.root.find('ceiling')?.visible = true;
        final (near, far) = roomFogRange(d);
        final look = RenderOptions.clean.copyWith(
          drawDistance: math.max(far, 60),
        );
        if (d.outdoor) view.skyAt(cam.position, look.drawDistance);
        final scene = d.outdoor
            ? Scene(
                sky: d.sky,
                ambient: outdoorLight(d).$1,
                sunDirection: roomSunDirection,
                sunColor: outdoorLight(d).$2,
                fogNear: near,
                fogFar: far,
              )
            : Scene(
                sky: 0xFF24222C,
                ambient: 0xFF6A6C74,
                sunDirection: Vector3(-0.3, -1, -0.5),
                sunColor: 0xFFE8E2D6,
                fogNear: 60,
                fogFar: 90,
              );
        scene.root.add(view.root);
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
        pics.add(await r.renderImage(scene, cam, look, width: w, height: h));
        r.clearCache();
        view.dispose();
      }
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawRect(
          const ui.Rect.fromLTWH(0, 0, 1200, 1900),
          ui.Paint()..color = const ui.Color(0xFF1E1E22),
        );
      for (final (i, p) in pics.indexed) {
        _text(
          c,
          '${s.title}: ${RoomStyle.values[i].label.toLowerCase()}',
          16,
          i * 950 + 8,
          30,
        );
        c.drawImage(p, ui.Offset(0, i * 950 + 50), ui.Paint());
      }
      final img = await rec.endRecording().toImage(1200, 1900);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/${s.file}.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }
}
