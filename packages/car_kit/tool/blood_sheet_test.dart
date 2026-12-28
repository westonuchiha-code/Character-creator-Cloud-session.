// Review sheets of what lies on the cars (paint/layers.dart): every body
// a row: clean, each level, and the last one on the car wrecked.
//   LAYER=blood (default) | mud | bullets | bloodInside | mudInside.
//   VIEW=front (default) | back | side: where it is seen from; top: down
//     into the cabin (the roof and the glass left out); in: through the
//     driver's side at window height (that side's doors left out).
//   KIT=true: the bodies kitted (test/export_designs.dart's kittedCar).
//   FILE=true: read back from the exported .glb and switched there as a
//     game would (CarGlbSwitches.showLayers), not as the creator draws it.
//   SETS=true: a whole armour set on each body (parts/armour.dart), and a
//     column for each thing that lies on the outside, at its worst.
//   BODIES=hotHatch,keiTruck: only those.
//   BIG=2: cells twice the size.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/blood_sheet_test.dart --dart-define=OUT=/some/dir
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
  double pitch = -0.3,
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
    pitch: pitch,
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
  const kit = bool.fromEnvironment('KIT');
  const file = bool.fromEnvironment('FILE');
  const view = String.fromEnvironment('VIEW', defaultValue: 'front');
  const sets = bool.fromEnvironment('SETS');
  const only = String.fromEnvironment('BODIES');
  const layerId = String.fromEnvironment('LAYER', defaultValue: 'blood');
  CarDesign design(String b) {
    final d = kit ? kittedCar(b) : plainCar(b);
    final ways = CarKit.colorwaysFor(b);
    final i = carBodies.indexWhere((x) => x.id == b);
    final c = CarKit.repair(ways[i % ways.length].applyTo(d));
    if (!sets) return c;
    final set = armourSets[i % armourSets.length];
    return CarKit.repair(c.copyWith(parts: {...c.parts, ...set.parts}));
  }

  setUpAll(GpuRenderer.prepare);

  test('blood sheet', () async {
    await _fonts();
    const big = int.fromEnvironment('BIG', defaultValue: 1);
    const cw = 420.0 * big, ch = 280.0 * big, head = 70.0, left = 130.0;
    final bodies = [
      for (final b in carBodies)
        if (only.isEmpty || only.split(',').contains(b.id)) b,
    ];
    // (Each column: its levels by layer, the stage of damage, its name.)
    final layer = carLayers.firstWhere((l) => l.id == layerId);
    final top = layer.levels.last;
    final cols = <(Map<String, String>, DamageStage, String)>[
      ({}, DamageStage.good, 'Clean'),
      if (sets)
        for (final l in carLayers)
          if (!l.id.endsWith('Inside'))
            ({l.id: l.levels.last.id}, DamageStage.good, l.levels.last.label)
          else ...[
            for (final l in layer.levels)
              ({layerId: l.id}, DamageStage.good, l.label),
            ({layerId: top.id}, DamageStage.wrecked, '${top.label}, wrecked'),
          ],
    ];
    final w = left + cw * cols.length, h = head + bodies.length * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      canvas,
      'Cars: ${sets ? 'armour sets' : layerId}, every body${kit ? ' (kitted)' : ''}, from the $view'
      '${file ? ': the .glb read back and switched' : ''}',
      12,
      8,
      size: 18,
    );
    for (final (col, c) in cols.indexed) {
      _text(canvas, c.$3, left + col * cw + 8, head - 18);
    }
    final side0 = buildCarModel(plainCar(bodies.first.id))
        .mounts
        .cabin
        .driverSide
        .sign;
    final yaw = switch (view) {
      'back' => -3 * math.pi / 4,
      'side' => 0.0,
      'roof' => math.pi / 4,
      'top' => -math.pi / 2 - 0.35,
      'in' => side0 > 0 ? 0.5 : math.pi - 0.5,
      _ => math.pi / 4,
    };
    for (final (row, b) in bodies.indexed) {
      final y = head + row * ch;
      _text(canvas, b.label, 10, y + ch / 2 - 8);
      final read = file ? await _read(design(b.id)) : null;
      if (read != null) await read.sw.loadLayers();
      for (final (col, (level, stage, _)) in cols.indexed) {
        Car? car;
        if (read != null) {
          read.sw.damage = {
            for (final p in damagePartsFor(design(b.id))) p.id: stage,
          };
          await read.sw.showLayers(level);
        } else {
          final d = damageAll(design(b.id), stage);
          car = await instantiateCar(
            buildCarModel(d.copyWith(parts: {...d.parts, ...level})),
          );
        }
        final root = car?.root ?? read!.root;
        final cabin = view == 'top' || view == 'in';
        final c = buildCarModel(design(b.id)).mounts.cabin;
        final side = c.driverSide.sign;
        if (cabin) {
          bool out(String n) => view == 'top'
              ? n.startsWith('roof') ||
                    n.startsWith('headliner') ||
                    n.startsWith('glass') ||
                    n.startsWith('top.') ||
                    n.startsWith('softTop')
              : n.startsWith('door.') &&
                    n.contains(side > 0 ? 'right' : 'left');
          void walk(Node n) {
            if (out(n.name)) n.visible = false;
            n.children.forEach(walk);
          }

          walk(root);
        }
        final mid = (c.driverSeat.hip.x + c.rearX) / 2 + 0.25;
        await _draw(
          canvas,
          root,
          left + col * cw,
          y,
          cw - 2,
          ch - 2,
          yaw,
          b.height,
          file: file,
          pitch: view == 'top'
              ? -1.1
              : view == 'in'
              ? -0.25
              : -0.3,
          span: cabin ? 1.9 : 2.5,
          target: cabin ? Vector3(mid, c.driverSeat.hip.y + 0.35, 0) : null,
        );
        car?.dispose();
      }
    }
    await _save(
      rec,
      w,
      h,
      '${sets ? 'armour_sets' : layerId}_$view${kit ? '_kitted' : ''}${file ? '_glb' : ''}.png',
    );
  });
}
