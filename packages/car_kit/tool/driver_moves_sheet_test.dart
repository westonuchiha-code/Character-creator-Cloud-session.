// Driver move sheets: each driver move (driver_moves.dart) played from
// the exported files alone (the car's .glb and the character's .glb with
// its car seats and driver moves, sat with seatGlbCharacter, the move's
// clip applied key by key), in a few bodies at a few sizes, five moments
// of the move a row:
//   driver_<move>.png   one sheet a move: rows of car and person
// Run: flutter test tool/driver_moves_sheet_test.dart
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

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _cars = String.fromEnvironment(
  'CARS',
  defaultValue: 'hotHatch,keiTruck,roadster',
);
const _bg = 0xFF8C8C90, _floor = 0xFF76767C;
const _cw = 300.0, _ch = 250.0, _label = 30.0, _rowLabel = 150.0;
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

/// The Kei body [h] metres tall (its height slider).
CharacterDesign _kei(double h) {
  var k = h / keiDesign.toSpec().height;
  for (var i = 0; i < 4; i++) {
    k *=
        h /
        keiDesign.copyWith(proportions: Proportions(height: k)).toSpec().height;
  }
  return keiDesign.copyWith(proportions: Proportions(height: k));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
    Directory(_out).createSync(recursive: true);
  });

  test('driver move sheets', () async {
    final bodies = _cars.split(',');
    final cars = [
      for (final m in plainCars)
        if (bodies.contains(m.body.id)) m,
    ];
    final people = [
      (
        'Bo (child), ${boDesign.toSpec().height.toStringAsFixed(2)} m',
        boDesign,
      ),
      ('Kei, ${keiDesign.toSpec().height.toStringAsFixed(2)} m', keiDesign),
      ('Kei, 1.92 m', _kei(1.92)),
    ];
    final files = <(String, Uint8List)>[];
    for (final (label, d) in people) {
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final parts = seatedGlbParts(model, cars: cars);
      files.add((
        label,
        exportFacetGlb(
          model,
          clips: parts.clips,
          extras: parts.extras,
          hairVariants: parts.hairVariants,
        ),
      ));
    }
    for (final move in DriverMove.values) {
      const cols = 5;
      final rows = cars.length * people.length;
      final w = _rowLabel + cols * _cw, h = 70 + rows * _ch;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFF3A3A40),
      );
      _text(canvas, 'Driver move: ${move.label} (${move.id})', 10, 8, size: 20);
      _text(
        canvas,
        'From the exported files: each person\'s .glb sat in the car\'s '
        '.glb (seatGlbCharacter), the clip carDrive_<body>_${move.id} played '
        'at the key moments shown. Left: the marker the file gives a game '
        '(green, yellow, red) with its conflicts, and how much of the move '
        'is made.',
        10,
        38,
        width: w - 20,
      );
      var row = 0;
      for (final m in cars) {
        final carGlb = exportCarGlb(m);
        for (final (label, glb) in files) {
          final y = 70 + row * _ch;
          row++;
          final car = (await loadGltfModel(carGlb, name: m.body.id)).node;
          _walk(car, (n) {
            n
              ..sortGroup = carSortGroup
              ..sortSlack = carSortSlack;
          });
          final who = await loadGltfModel(glb, name: label);
          final seat = m.seats.firstWhere((s) => s.driver);
          seatGlbCharacter(
            carGlb: carGlb,
            car: car,
            characterGlb: glb,
            character: who,
            seat: seat.id,
          );
          final entry = ((_json(glb)['extras']! as Map)['driverMoves']! as List)
              .cast<Map>()
              .firstWhere(
                (x) => x['body'] == m.body.id && x['move'] == move.id,
              );
          final marker = entry['marker']! as String;
          _text(
            canvas,
            '${m.body.label}\n$label\n'
            '${marker.toUpperCase()} (amount ${entry['amount']})\n'
            '${[for (final c in (entry['conflicts'] as List? ?? const [])) (c as Map)['says']].join('; ')}',
            8,
            y + 8,
            width: _rowLabel - 12,
            size: 10,
            color: switch (marker) {
              'green' => 0xFF90E090,
              'yellow' => 0xFFFFE060,
              _ => 0xFFFF7060,
            },
          );
          final anim = who.animations[entry['clip']];
          var at = Vector3.zero();
          car.visit(Matrix4.identity(), (n, world) {
            if (n.name == 'seat_${seat.id}') {
              at = world.transformed3(Vector3.zero());
            }
          });
          final moments = switch (move) {
            DriverMove.leanLeft ||
            DriverMove.leanRight => [0.0, 0.3, 0.6, 0.95, 1.4],
            DriverMove.lookBackLeft ||
            DriverMove.lookBackRight => [0.0, 0.45, 0.9, 1.25, 1.8],
            DriverMove.throwOut => [0.0, 0.45, 0.6, 0.8, 1.6],
            DriverMove.spinOut => [0.0, 0.13, 0.33, 0.6, 1.6],
            DriverMove.celebrate => [0.0, 0.38, 0.54, 0.7, 2.0],
          };
          for (var i = 0; i < cols; i++) {
            final t = math.min(moments[i], move.duration - 1e-4);
            final x = _rowLabel + i * _cw;
            _text(canvas, '${t.toStringAsFixed(2)} s', x + 6, y + 6);
            anim?.apply(t);
            updateSkins(car);
            final img = await _render(
              car,
              _camera(
                at.x < 0 ? -0.75 : 0.75,
                -0.18,
                1.25,
                at + Vector3(0, 0.5, 0.2),
              ),
            );
            canvas.drawImage(img, ui.Offset(x + 1, y + _label), ui.Paint());
          }
        }
      }
      final img = await rec.endRecording().toImage(w.round(), h.round());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/driver_${move.id}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('wrote $_out/driver_${move.id}.png');
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
