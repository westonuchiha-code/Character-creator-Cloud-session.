// Review sheets of popped tyres (parts/tyres.dart, wheels.dart), read back
// from the exported .glb and switched there as a game would
// (CarGlbSwitches.setTyre, settled on its tyres by settleOnTyres):
//   MODE=cars: every body with its front right tyre flat and its rear
//     right on the bare rim, from the front right corner and from the
//     back right corner.
//   MODE=wheels: close-ups of every rim (on the street tyre) and every
//     tyre (on the 5-spoke rim), each good, flat and on the bare rim.
//   MODE=all: both.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/tyre_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=all
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/export_designs.dart';

const _bg = 0xFF8C8C90, _floor = 0xFF5E5E64;
const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _mode = String.fromEnvironment('MODE', defaultValue: 'all');

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1800));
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

/// The blended materials of a read-back file drawn see-through, sorted as
/// the creator sorts a car's.
void _blend(Node n) {
  n
    ..sortGroup = carSortGroup
    ..sortSlack = carSortSlack;
  for (final s in [n.material, ...?n.parts?.map((p) => p.$3)]) {
    if (s == null) continue;
    final clear = switch (s.name) {
      'glass' => carGlass,
      'lens' => carLens,
      'film' => carFilm,
      'plastic' => Clear.plastic,
      _ => null,
    };
    if (clear != null) {
      s
        ..clear = clear
        ..doubleSided = true
        ..color = s.color | 0xFF000000;
    }
  }
  for (final c in n.children) {
    _blend(c);
  }
}

final _renderer = GpuRenderer();
final _floorNode = Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: _floor, lit: false, fogged: false),
  layer: -1,
);

/// A car read from its file, its switches, and a node holding it leant
/// on its tyres (as a game gives its car's node the lean).
class _Read {
  _Read(this.holder, this.sw, this.json);
  final Node holder;
  final CarGlbSwitches sw;
  final Map<String, Object?> json;

  /// Shows [states] and settles the car on them.
  TyreLean set(Map<String, TyreState> states) {
    sw.tyres = states;
    final lean = sw.settleOnTyres();
    holder
      ..position = Vector3(0, -lean.down, 0)
      ..rotation = lean.turn;
    return lean;
  }

  /// [wheel]'s hub in the file's axes, before the lean.
  Vector3 hub(String wheel) {
    final t = (json['extras'] as Map)['tyres'] as Map;
    final h = (((t['wheels'] as Map)[wheel] as Map)['hub'] as List).cast<num>();
    return Vector3(h[0].toDouble(), h[1].toDouble(), h[2].toDouble());
  }
}

Future<_Read> _read(CarDesign d) async {
  final glb = exportCarGlb(buildCarModel(d));
  final root = (await loadGltfModel(glb, name: d.name)).node;
  _blend(root);
  final holder = Node(name: 'lean')..add(root);
  return _Read(holder, CarGlbSwitches(root, glb), glbJson(glb)!);
}

/// [root] drawn into the cell at ([x], [y]): looking from [from] at
/// [target] (the file's axes: nose +Z, right side -X).
Future<void> _draw(
  ui.Canvas canvas,
  Node root,
  double x,
  double y,
  double w,
  double h, {
  required Vector3 from,
  required Vector3 target,
  double fov = 14,
}) async {
  final scene =
      Scene(
          sky: _bg,
          fogNear: 150,
          fogFar: 200,
          ambient: 0xFF9098A0,
          sunDirection: Vector3(-0.5, -1, -0.45),
        )
        ..root.add(_floorNode)
        ..root.add(root);
  final dd = target - from;
  final cam = Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: 0.2,
  )..position = from;
  final img = await _renderer.renderImage(
    scene,
    cam,
    const RenderOptions(fog: false),
    width: w.round(),
    height: h.round(),
  );
  canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
  scene.root.children.clear();
}

Future<void> _save(ui.PictureRecorder rec, double w, double h, String n) async {
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$n').writeAsBytesSync(png!.buffer.asUint8List());
}

ui.Canvas _start(ui.PictureRecorder rec, double w, double h) {
  final c = ui.Canvas(rec);
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFF3A3A40),
  );
  return c;
}

String _mm(double m) => '${(m * 1000).round()} mm';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  bool on(String m) => _mode == 'all' || _mode == m;
  // (Painted, a different colourway on each body.)
  CarDesign design(String b) {
    final ways = CarKit.colorwaysFor(b);
    final i = carBodies.indexWhere((x) => x.id == b);
    return CarKit.repair(ways[i % ways.length].applyTo(plainCar(b)));
  }

  test('tyre sheet: cars', skip: !on('cars'), () async {
    const cw = 420.0, ch = 270.0, head = 70.0, label = 20.0;
    final w = cw * 3, rows = (carBodies.length / 3).ceil();
    final h = head + rows * (3 * ch + label);
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Popped tyres: front right flat, rear right on the bare rim, every '
      'body',
      12,
      8,
      size: 18,
    );
    _text(
      c,
      'Each car is its .glb read back by engine3d, switched there '
      '(CarGlbSwitches.setTyre) and settled on its tyres as a game would '
      '(settleOnTyres: the body leant, each wheel let down by its share). '
      'Front right corner, back right corner, then straight on from the '
      'front, low (the lean onto the right side).',
      12,
      36,
    );
    for (final (i, b) in carBodies.indexed) {
      final x = (i % 3) * cw, y = head + (i ~/ 3) * (3 * ch + label);
      final r = await _read(design(b.id));
      r.set({'front.right': TyreState.flat, 'rear.right': TyreState.rim});
      final t = ((r.json['extras'] as Map)['tyres'] as Map)['wheels'] as Map;
      final fr = ((t['front.right'] as Map)['drop'] as Map)['flat'] as num;
      final rr = ((t['rear.right'] as Map)['drop'] as Map)['rim'] as num;
      _text(
        c,
        '${b.label}: flat drops ${_mm(fr.toDouble())}, bare rim '
        '${_mm(rr.toDouble())}',
        x + 8,
        y,
      );
      // (From the front right corner, then the back right: the file's
      // right side is -X.)
      final aim = Vector3(0, b.height * 0.4, 0);
      final far = b.length * 1.15 / 2 / math.tan(7 * math.pi / 180);
      for (final (k, dir) in [
        Vector3(-1, 0.45, 1),
        Vector3(-1, 0.45, -1),
        Vector3(0, 0.08, 1),
      ].indexed) {
        await _draw(
          c,
          r.holder,
          x,
          y + label + k * ch,
          cw - 2,
          ch - 2,
          from: aim + dir.normalized() * far,
          target: aim,
        );
      }
    }
    await _save(rec, w, h, 'tyres_cars.png');
  });

  test('tyre sheet: wheels', skip: !on('wheels'), () async {
    const cw = 230.0, ch = 190.0, head = 70.0, left = 130.0, gap = 30.0;
    final rims = [for (final r in RimStyle.values) (r, TyreKind.street)];
    final tyres = [for (final t in TyreKind.values) (RimStyle.spoke5, t)];
    final rows = math.max(rims.length, tyres.length);
    final w = 2 * (left + 3 * cw) + gap, h = head + rows * ch;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Popped tyres close up: every rim (street tyre) and every tyre '
      '(5-spoke rim), good, flat and bare rim',
      12,
      8,
      size: 18,
    );
    _text(
      c,
      'The Hot Hatch\'s front right wheel from its .glb, switched and '
      'settled on its tyres as a game would.',
      12,
      36,
    );
    for (final (g, list) in [rims, tyres].indexed) {
      final ox = g * (left + 3 * cw + gap);
      for (final (k, s) in TyreState.values.indexed) {
        _text(c, s.label, ox + left + k * cw + 8, head - 18);
      }
      for (final (row, (rim, tyre)) in list.indexed) {
        final y = head + row * ch;
        _text(c, g == 0 ? rim.label : tyre.label, ox + 8, y + ch / 2 - 8);
        final d = CarKit.repair(
          design('hotHatch')
              .withPart('rim', rim.name)
              .withPart('tyre', tyre.name),
        );
        final r = await _read(d);
        for (final (k, s) in TyreState.values.indexed) {
          final lean = r.set({'front.right': s});
          final hub = r.hub('front.right');
          final at = lean.move(hub) - Vector3(0, 0.02, 0);
          await _draw(
            c,
            r.holder,
            ox + left + k * cw,
            y,
            cw - 2,
            ch - 2,
            // (Out on its right side, a little ahead and above.)
            from: at + Vector3(-2.7, 0.3, 0.8),
            target: at,
            fov: 20,
          );
        }
      }
    }
    await _save(rec, w, h, 'tyres_wheels.png');
  });
}
