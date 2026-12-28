// A MOCK-UP: the farmhouse kitchen and the loading yard, each as it is
// today over the same place in a natural look (realistic_rooms_mockup/),
// from the same camera, with a non-anime character in both.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_rooms_mockup_test.dart --dart-define=OUT=/some/dir \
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

import 'realistic_rooms_mockup/natural_look.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/mockup');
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
    required this.light,
  });
  final String file, title;
  final RoomDesign room;
  final RealisticDesign who;
  final Vector3 stand, look;
  final double facing, yaw, pitch, dist;
  final NaturalLight light;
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

int _c(Vector3 v) =>
    0xFF000000 |
    (v.x * 255).round().clamp(0, 255) << 16 |
    (v.y * 255).round().clamp(0, 255) << 8 |
    (v.z * 255).round().clamp(0, 255);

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
      light: NaturalLight(
        sun: Vector3(1, -0.62, 0.12),
        sunColour: Vector3(1.0, 0.84, 0.6),
        sky: Vector3(0.86, 0.85, 0.84),
        bounce: Vector3(0.72, 0.66, 0.58),
        lamp: 0.7,
        reach: 0.9,
      ),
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
      light: NaturalLight(
        sun: Vector3(-0.75, -0.8, -0.55),
        sunColour: Vector3(0.86, 0.76, 0.6),
        sky: Vector3(0.6, 0.64, 0.7),
        bounce: Vector3(0.42, 0.4, 0.37),
        reach: 2.6,
      ),
    ),
  ];
  for (final s in shots) {
    if (_only.isNotEmpty && _only != s.file) continue;
    test('mock-up: ${s.file}', () async {
      await _font();
      expect(await GpuRenderer.prepare(), isTrue);
      final r = GpuRenderer();
      Directory(_out).createSync(recursive: true);
      final glb = realisticGlbJob((s.who.toJson(), const [], false, 512));
      const w = 1200, h = 900;
      final cam = Camera(yaw: s.yaw, pitch: s.pitch, fov: 50, near: 0.05);
      cam.position = s.look - cam.forward * s.dist;
      final d = s.room;
      final pics = <ui.Image>[];
      for (final after in [false, true]) {
        final model = buildRoomModel(d);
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
                sky: after ? 0xFFB0B4B4 : d.sky,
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
        if (after) {
          final watch = Stopwatch()..start();
          final n = await makeNatural(
            view,
            model,
            cam.forward,
            s.light,
            figure: s.stand,
          );
          // ignore: avoid_print
          print(
            '${s.file}: $n triangles once cut for the light, ${watch.elapsed}',
          );
          scene
            ..ambient = _c(
              (s.light.sky + s.light.bounce) * (d.outdoor ? 0.45 : 0.36),
            )
            ..sunDirection = s.light.sun
            ..sunColor = _c(s.light.sunColour * (d.outdoor ? 1.0 : 0.3));
          if (!d.outdoor) scene.sky = 0xFFC9CCC6;
        }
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
          '${s.title}: ${i == 0 ? 'today' : 'natural look'}',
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
