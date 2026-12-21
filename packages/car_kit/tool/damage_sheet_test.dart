// Review sheets of the cars' damage stages (damage/damage.dart), read back
// from the exported .glb and switched there as a game would
// (CarGlbSwitches.damage):
//   MODE=whole: every body at every stage (good, beat up, damaged,
//     wrecked), from the front corner and from the back corner.
//   MODE=parts: every part's four stages on one body (BODY=hotHatch),
//     each part alone, then mixed stages on one car, on every body.
//   KIT=1: the bodies kitted (test/export_designs.dart's kittedCar).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/damage_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=whole
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/export_designs.dart';

const _bg = 0xFF8C8C90, _floor = 0xFF76767C;

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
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

/// [root] (a car read from its file: nose +Z) drawn into the cell at
/// ([x], [y]), seen from [yaw] (0: its front right corner... as the
/// creator's 'full' shot).
Future<void> _draw(
  ui.Canvas canvas,
  Node root,
  double x,
  double y,
  double w,
  double h,
  double yaw,
  double height, {
  double span = 2.5,
  Vector3? target,
  bool file = true,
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
  const fov = 14.0;
  // (The file's nose is +Z: a quarter turn from the creator's.)
  final cam = Camera(
    yaw: file ? yaw - math.pi / 2 : yaw,
    pitch: -0.3,
    fov: fov,
    near: 0.4,
  );
  final t = target ?? Vector3(0, height * 0.45, 0);
  cam.position =
      t - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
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

class _Read {
  _Read(this.root, this.sw, this.glb);
  final Node root;
  final CarGlbSwitches sw;
  final Uint8List glb;
}

Future<_Read> _read(CarDesign d) async {
  final glb = exportCarGlb(buildCarModel(d));
  final root = (await loadGltfModel(glb, name: d.name)).node;
  _blend(root);
  return _Read(root, CarGlbSwitches(root, glb), glb);
}

Future<void> _save(
  ui.PictureRecorder rec,
  double w,
  double h,
  String name,
) async {
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/$name').writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const mode = String.fromEnvironment('MODE', defaultValue: 'whole');
  const kit = bool.fromEnvironment('KIT');
  // (Painted, a different colourway on each body, so scrapes to bare
  // metal show.)
  CarDesign design(String b) {
    final d = kit ? kittedCar(b) : plainCar(b);
    final ways = CarKit.colorwaysFor(b);
    final i = carBodies.indexWhere((x) => x.id == b);
    return CarKit.repair(ways[i % ways.length].applyTo(d));
  }

  setUpAll(GpuRenderer.prepare);

  test('damage sheet: whole cars', skip: mode != 'whole', () async {
    await _fonts();
    const cw = 360.0, ch = 240.0, head = 70.0, left = 150.0;
    final stages = DamageStage.values;
    // (Each stage as the creator draws it, front and back; then the .glb
    // read back and switched to each stage, from the front.)
    final rows = [
      for (final s in stages) ...[(s, false, false), (s, true, false)],
      for (final s in stages.skip(1)) (s, false, true),
    ];
    final w = left + cw * carBodies.length, h = head + rows.length * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      canvas,
      'Cars: damage stages, every body${kit ? ' (kitted)' : ''}',
      12,
      8,
      size: 18,
    );
    _text(
      canvas,
      'Every part of each body at one stage, as the creator draws it (GPU '
      'renderer), front and back corner; last rows: the .glb read back by '
      'engine3d and switched there (CarGlbSwitches.damage).',
      12,
      34,
    );
    for (final (col, b) in carBodies.indexed) {
      _text(canvas, b.label, left + col * cw + 8, head - 18);
      final r = await _read(design(b.id));
      final parts = damagePartsOf(b.id);
      for (final (row, (stage, behind, file)) in rows.indexed) {
        final y = head + row * ch;
        if (col == 0) {
          _text(
            canvas,
            '${stage.label}${behind ? ', behind' : ''}${file ? ': .glb' : ''}',
            10,
            y + ch / 2 - 8,
          );
        }
        Car? car;
        if (file) {
          r.sw.damage = {for (final p in parts) p.id: stage};
        } else {
          car = await instantiateCar(
            buildCarModel(damageAll(design(b.id), stage)),
          );
        }
        await _draw(
          canvas,
          car?.root ?? r.root,
          left + col * cw,
          y,
          cw - 2,
          ch - 2,
          behind ? -3 * math.pi / 4 : math.pi / 4,
          b.height,
          file: file,
        );
        car?.dispose();
      }
    }
    await _save(rec, w, h, 'damage_whole${kit ? '_kitted' : ''}.png');
  });

  test('damage sheet: parts', skip: mode != 'parts', () async {
    await _fonts();
    const body = String.fromEnvironment('BODY', defaultValue: 'hotHatch');
    const cw = 330.0, ch = 230.0, head = 70.0, left = 190.0;
    final b = carBody(body)!;
    final parts = damagePartsOf(body);
    final w = left + cw * 4, h = head + parts.length * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      canvas,
      'Cars: each part\'s damage stages, ${b.label}${kit ? ' (kitted)' : ''}',
      12,
      8,
      size: 18,
    );
    _text(
      canvas,
      'As the creator draws it (baked light), only that part damaged. '
      'The .glb carries every stage (damage_whole.png reads them back).',
      12,
      34,
    );
    for (final (i, s) in DamageStage.values.indexed) {
      _text(canvas, s.label, left + i * cw + 8, head - 18);
    }
    final groups = damageGroups(buildCarModel(design(body)).undamaged, body);
    for (final (row, part) in parts.indexed) {
      final y = head + row * ch;
      _text(canvas, part.label, 10, y + ch / 2 - 8);
      // Seen face on to the part, a little from its front, its middle in
      // the middle (the file's axes: nose +Z, right side -X).
      final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
      final out = Vector3.zero();
      for (final p in groups[part.id] ?? const <CarPiece>[]) {
        final m = p.mesh;
        for (var i = 0; i < m.vertexCount; i++) {
          final v = Vector3(
            m.positions[i * 3],
            m.positions[i * 3 + 1],
            m.positions[i * 3 + 2],
          )..add(p.position);
          lo.setValues(
            math.min(lo.x, v.x),
            math.min(lo.y, v.y),
            math.min(lo.z, v.z),
          );
          hi.setValues(
            math.max(hi.x, v.x),
            math.max(hi.y, v.y),
            math.max(hi.z, v.z),
          );
          out.add(Vector3(m.normals[i * 3], 0, m.normals[i * 3 + 2]));
        }
      }
      final c = (lo + hi) * 0.5;
      // (Outward: from the car's middle to the part, mostly.)
      final o = Vector3(c.x, 0, c.z * 2.2)..normalize();
      // (The yaw whose camera looks back along it, a little from the
      // car's front.)
      var yaw = 0.0, best = -2.0;
      for (var i = 0; i < 720; i++) {
        final a = i * math.pi / 360;
        final f = Camera(yaw: a, pitch: -0.3).forward;
        final d = -(f.x * o.x + f.z * o.z);
        if (d > best) {
          best = d;
          yaw = a;
        }
      }
      final front = Camera(yaw: yaw + 0.35, pitch: -0.3).forward.x;
      yaw += front > Camera(yaw: yaw - 0.35, pitch: -0.3).forward.x
          ? -0.35
          : 0.35;
      for (final (col, s) in DamageStage.values.indexed) {
        final car = await instantiateCar(
          buildCarModel(damagePart(design(body), part.id, s)),
        );
        await _draw(
          canvas,
          car.root,
          left + col * cw,
          y,
          cw - 2,
          ch - 2,
          yaw,
          b.height,
          span: 1.9,
          target: c,
          file: false,
        );
        car.dispose();
      }
    }
    await _save(rec, w, h, 'damage_parts_$body${kit ? '_kitted' : ''}.png');
  });

  test('damage sheet: mixed', skip: mode != 'mixed', () async {
    await _fonts();
    const cw = 360.0, ch = 240.0, head = 70.0;
    final w = cw * carBodies.length, h = head + 2 * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      canvas,
      'Cars: mixed damage, every part on its own stage${kit ? ' (kitted)' : ''}',
      12,
      8,
      size: 18,
    );
    _text(
      canvas,
      'Read back from the .glb; each part set on its own, as a game would after a few hits.',
      12,
      34,
    );
    for (final (col, b) in carBodies.indexed) {
      _text(canvas, b.label, col * cw + 8, head - 18);
      final r = await _read(design(b.id));
      final rnd = math.Random(col + 3);
      r.sw.damage = {
        for (final p in damagePartsOf(b.id))
          p.id: DamageStage.values[rnd.nextInt(4)],
      };
      for (final (row, behind) in [false, true].indexed) {
        await _draw(
          canvas,
          r.root,
          col * cw,
          head + row * ch,
          cw - 2,
          ch - 2,
          behind ? -3 * math.pi / 4 : math.pi / 4,
          b.height,
        );
      }
    }
    await _save(rec, w, h, 'damage_mixed${kit ? '_kitted' : ''}.png');
  });
}
