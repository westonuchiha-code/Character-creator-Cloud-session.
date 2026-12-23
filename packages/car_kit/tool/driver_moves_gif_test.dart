// Driver move GIFs: each driver move (driver_moves.dart) played from
// the exported files alone (the car's .glb and the character's .glb with
// its car seats and driver moves, sat with seatGlbCharacter, the move's
// clip applied key by key):
//   driver_<move>.gif   a middle-sized driver (1.75 m) in two bodies
//                       side by side, the glass left out to see in,
//                       three-quarter front from the driver's side
// Run: flutter test tool/driver_moves_gif_test.dart
//        --enable-impeller --enable-flutter-gpu --dart-define=OUT=<dir>
//      (CARS=hotHatch,keiTruck to choose the bodies).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _cars = String.fromEnvironment('CARS', defaultValue: 'hotHatch,keiTruck');
const _bg = 0xFF8C8C90, _floor = 0xFF76767C;
const _cw = 320.0, _ch = 260.0, _label = 0.0;
const _look = RenderOptions(lowRes: 0, wobble: false, fog: false);
const _fov = 14.0;

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  double width = 2400,
  int color = 0xFFF2F2F4,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(color)))
        ..addText(s);
  final p = pb.build()..layout(ui.ParagraphConstraints(width: width));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)))
      as Map<String, Object?>;
}

void _walk(Node n, void Function(Node) f) {
  f(n);
  for (final c in n.children) {
    _walk(c, f);
  }
}

Camera _camera(double yaw, double pitch, double span, Vector3 target) {
  final cam = Camera(yaw: yaw, pitch: pitch, fov: _fov, near: 0.3);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(_fov / 2 * math.pi / 180));
  return cam;
}

final _renderer = GpuRenderer();
final _floorNode = Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: _floor, lit: false, fogged: false),
  layer: -1,
);

Future<ui.Image> _render(Node root, Camera cam) async {
  final scene = Scene(
    sky: _bg,
    fogNear: 150,
    fogFar: 200,
    ambient: 0xFF9098A0,
    sunDirection: Vector3(-0.5, -1, -0.45),
  );
  scene.root
    ..add(_floorNode)
    ..add(root);
  final img = await _renderer.renderImage(
    scene,
    cam,
    _look,
    width: (_cw - 2).round(),
    height: (_ch - _label - 2).round(),
  );
  scene.root.children.clear();
  return img;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
    Directory(_out).createSync(recursive: true);
  });

  test('driver move GIFs', () async {
    final bodies = _cars.split(',');
    final cars = [
      for (final m in plainCars)
        if (bodies.contains(m.body.id)) m,
    ];
    final model = FacetModel.build(keiDesign.toSpec(), FacetLook.ps1);
    final parts = seatedGlbParts(model, cars: cars);
    final glb = exportFacetGlb(
      model,
      clips: parts.clips,
      extras: parts.extras,
      hairVariants: parts.hairVariants,
    );
    final entries = ((_json(glb)['extras']! as Map)['driverMoves']! as List)
        .cast<Map>();
    // Each car with the person sat in it, the glass hidden.
    final scenes = <(CarModel, Node, GltfModel, Vector3)>[];
    for (final m in cars) {
      final carGlb = exportCarGlb(m);
      final car = (await loadGltfModel(carGlb, name: m.body.id)).node;
      _walk(car, (n) {
        n
          ..sortGroup = carSortGroup
          ..sortSlack = carSortSlack;
        final s = n.material;
        if (s != null &&
            (s.clear != null ||
                s.name.contains('glass') ||
                s.name.contains('film'))) {
          n.visible = false;
        }
      });
      final who = await loadGltfModel(glb, name: 'Kei');
      final seat = m.seats.firstWhere((s) => s.driver);
      seatGlbCharacter(
        carGlb: carGlb,
        car: car,
        characterGlb: glb,
        character: who,
        seat: seat.id,
      );
      var at = Vector3.zero();
      car.visit(Matrix4.identity(), (n, world) {
        if (n.name == 'seat_${seat.id}') {
          at = world.transformed3(Vector3.zero());
        }
      });
      scenes.add((m, car, who, at));
    }
    for (final move in DriverMove.values) {
      final frames = (move.duration * driverMoveFps).round() + 6;
      final w = (_cw * scenes.length).round(), h = (_ch + 24).round();
      img.Image? anim;
      for (var f = 0; f < frames; f++) {
        final t = math.min(f / driverMoveFps, move.duration - 1e-4);
        final rec = ui.PictureRecorder();
        final canvas = ui.Canvas(rec);
        canvas.drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF3A3A40),
        );
        for (final (i, (m, car, who, at)) in scenes.indexed) {
          final e = entries.firstWhere(
            (x) => x['body'] == m.body.id && x['move'] == move.id,
          );
          who.animations[e['clip']]?.apply(t);
          updateSkins(car);
          final pic = await _render(
            car,
            _camera(
              at.x < 0 ? -0.5 : 0.5,
              -0.14,
              1.05,
              at + Vector3(0, 0.55, 0.25),
            ),
          );
          canvas.drawImage(pic, ui.Offset(i * _cw + 1, 24), ui.Paint());
          _text(
            canvas,
            '${m.body.label}: ${e['marker']}${[for (final c in (e['conflicts'] as List? ?? const [])) ' - ${(c as Map)['says']}'].join()}',
            i * _cw + 6,
            4,
            size: 11,
            width: _cw - 12,
          );
        }
        final frame = await rec.endRecording().toImage(w, h);
        final rgba = (await frame.toByteData())!.buffer.asUint8List();
        final im = img.Image.fromBytes(
          width: w,
          height: h,
          bytes: rgba.buffer,
          numChannels: 4,
        )..frameDuration = (1000 / driverMoveFps).round();
        if (anim == null) {
          anim = im;
        } else {
          anim.addFrame(im);
        }
      }
      final gif = img.encodeGif(anim!, samplingFactor: 20);
      File('$_out/driver_${move.id}.gif').writeAsBytesSync(gif);
      // ignore: avoid_print
      print('wrote $_out/driver_${move.id}.gif (${gif.length ~/ 1024} KB)');
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
