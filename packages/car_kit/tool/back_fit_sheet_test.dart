// Review sheets of what fills the back (parts/back_fit.dart: the 'backFit'
// slot, the 'back' and 'back2' colours), every picture read back from
// the exported .glb with engine3d's glTF reader (but MODE=view). The roof, the back
// doors and the glass are left out so the back shows.
//   MODE=probe: the bodies as they are, the back from above.
//   MODE=early: every fill in the Micro Van and the Kei Truck.
//   MODE=cars: every body that takes them, each fill it takes.
//   MODE=new: the newest fills on every body that takes them (FITS=a,b:
//     those fills instead).
//   MODE=buckets: racing buckets with harnesses on every body.
//   MODE=extras: curtains and dash ornaments on every body.
//   MODE=lod: room_kit's cans, bottles and a glass in full detail beside
//     the low detail a car uses, close up.
//   MODE=view: the creator's Back page view (the load shot, the live car
//   as the creator draws it) on every body.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/back_fit_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=early
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/parts/back_props.dart' show BackProps;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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

final _renderer = GpuRenderer();
final _floorNode = Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: _floor, lit: false, fogged: false),
  layer: -1,
);

/// Hides every node under [n] whose name [hide] takes.
void _hide(Node n, bool Function(String name) hide) {
  for (final c in n.children) {
    if (hide(c.name)) {
      c.visible = false;
      continue;
    }
    _hide(c, hide);
  }
}

/// The car read back from [d]'s .glb.
Future<Node> _read(CarDesign d) async {
  final glb = exportCarGlb(buildCarModel(d), damage: false);
  final root = (await loadGltfModel(glb, name: d.name)).node;
  void sort(Node n) {
    n
      ..sortGroup = carSortGroup
      ..sortSlack = carSortSlack;
    n.children.forEach(sort);
  }

  sort(root);
  return root;
}

Future<void> _draw(
  ui.Canvas canvas,
  Node root,
  double x,
  double y,
  double w,
  double h,
  Camera cam,
) async {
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

/// A camera from [yaw] (file space: nose +Z) at [pitch], [span] metres
/// across at [target].
Camera _cam(double yaw, double pitch, double span, Vector3 target) {
  const fov = 14.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.2);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  return cam;
}

/// What is left out so the back shows: the roof and its lining, the
/// back doors, the glass.
bool _open(String n) =>
    n == 'roof' ||
    n.startsWith('headliner') ||
    n.startsWith('hatch') ||
    n.startsWith('tailgate') ||
    n.startsWith('glass') ||
    n.startsWith('light.roof') ||
    n.endsWith('.lit');

Future<void> _save(
  ui.PictureRecorder rec,
  double w,
  double h,
  String path,
) async {
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

/// The back's middle (file space) and how far across a shot of it is.
(Vector3, double) _aim(CarDesign d) {
  final m = buildCarModel(d);
  final b = m.body;
  final c = m.mounts.cabin;
  final cargo = m.mounts.find(MountKind.cargo);
  if (b.id == 'keiTruck' && cargo is BoxMount) {
    final mid = (cargo.min + cargo.max) / 2;
    return (Vector3(0, mid.y + m.lift, mid.x), 2.6);
  }
  final x = (c.driverSeat.hip.x - 0.33 + c.rearX) / 2;
  return (Vector3(0, c.floorY + 0.45 + m.lift, x), 2.8);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const mode = String.fromEnvironment('MODE', defaultValue: 'early');

  Future<void> sheet(
    String title,
    String sub,
    List<(String, CarDesign)> cells,
    String file, {
    int cols = 4,
  }) async {
    await _fonts();
    const cw = 420.0, ch = 340.0, label = 24.0, head = 60.0;
    final views = [('behind', -3 * math.pi / 4), ('side', -math.pi / 2)];
    final rows = (cells.length / cols).ceil();
    final w = cw * cols, h = head + rows * ch * views.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(canvas, title, 12, 8, size: 18);
    _text(canvas, sub, 12, 34);
    for (final (i, (name, d)) in cells.indexed) {
      final root = await _read(d);
      _hide(root, _open);
      final (target, span) = _aim(d);
      for (final (v, (vn, yaw)) in views.indexed) {
        final x = (i % cols) * cw;
        final y = head + ((i ~/ cols) * views.length + v) * ch;
        final cam = _cam(yaw - math.pi / 2, v == 0 ? -0.7 : -1.0, span, target);
        await _draw(canvas, root, x, y + label, cw - 2, ch - label - 2, cam);
        _text(canvas, '$name ($vn)', x + 8, y + 4, size: 13);
      }
    }
    await _save(rec, w, h, '$out/$file');
  }

  test('back fit sheet: probe', () async {
    await sheet(
      'The backs as they are (from the exported .glb)',
      'Roof, back doors and glass left out.',
      [
        for (final b in carBodies)
          (
            b.label,
            CarKit.repair(
              CarDesign(
                name: b.label,
                parts: {'body': b.id, 'rearCabin': 'cargoFloor'},
              ),
            ),
          ),
      ],
      'probe.png',
      cols: 5,
    );
  }, skip: mode != 'probe');

  CarDesign car(String body, String fit, {int i = 0}) {
    final w = CarKit.colorways[i % CarKit.colorways.length];
    return CarKit.repair(
      w.applyTo(
        CarDesign(
          name: '$body $fit',
          parts: {'body': body, 'rearCabin': 'cargoFloor', 'backFit': fit},
        ),
      ),
    );
  }

  List<String> fitsOf(String body) => [
    for (final o in CarKit.slot('backFit')!.options)
      if (CarKit.fitProblem(o, carBody(body)!) == null) o.id,
  ];

  test('back fit sheet: early', () async {
    await sheet(
      'What fills the back: the Micro Van and the Kei Truck\'s bed',
      'Read back from the exported .glb. Roof, back doors and glass left out.',
      [
        for (final (i, f) in fitsOf('microVan').indexed)
          ('Micro Van: $f', car('microVan', f, i: i)),
        for (final (i, f) in fitsOf('keiTruck').indexed)
          ('Kei Truck: $f', car('keiTruck', f, i: i)),
      ],
      'early.png',
    );
  }, skip: mode != 'early');

  test(
    'back fit sheet: cars',
    () async {
      for (final b in carBodies) {
        final fits = fitsOf(b.id);
        if (fits.length < 2) continue;
        await sheet(
          '${b.label}: what fills the back',
          'Read back from the exported .glb. Roof, back doors and glass left out.',
          [
            for (final (i, f) in fits.indexed)
              ('${b.label}: $f', car(b.id, f, i: i)),
          ],
          'cars_${b.id}.png',
        );
      }
    },
    skip: mode != 'cars',
    timeout: const Timeout(Duration(minutes: 10)),
  );

  // The creator's Back page view: its 'load' shot, the back door and the
  // doors open, every body.
  test('back fit sheet: view', () async {
    await _fonts();
    const cw = 420.0, ch = 340.0, cols = 5;
    // (FITS=a: that fill where it fits.)
    const want = String.fromEnvironment('FITS');
    final cells = [
      for (final (i, b) in carBodies.indexed)
        car(
          b.id,
          fitsOf(b.id).contains(want) ? want : fitsOf(b.id).last,
          i: i + 2,
        ),
    ];
    final rows = (cells.length / cols).ceil();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (i, d) in cells.indexed) {
      final c = await buildCar(d);
      c.pose = const CarPose({
        'hatch': 1,
        'door.right': 1,
        'door.left': 1,
        'door.front.right': 1,
        'door.front.left': 1,
        'door.rear.right': 1,
        'door.rear.left': 1,
      });
      final cam = c.model.shots['load']!.camera();
      final x = (i % cols) * cw, y = (i ~/ cols) * ch;
      await _draw(canvas, c.root, x, y + 24, cw - 2, ch - 26, cam);
      _text(canvas, d.name, x + 8, y + 4, size: 13);
    }
    await _save(rec, cw * cols, ch * rows, '$out/view.png');
  }, skip: mode != 'view');

  // Curtains and dash ornaments on every body: from outside through the
  // glass, with the roof off, and the dash close up.
  test(
    'back fit sheet: extras',
    () async {
      await _fonts();
      const cw = 380.0, ch = 300.0, head = 44.0;
      final cols = [
        ('curtains tied', {'curtains': 'tied'}, 0),
        ('curtains drawn', {'curtains': 'drawn'}, 0),
        ('curtains tied, roof off', {'curtains': 'tied'}, 1),
        ('helmet', {'ornament': 'helmet'}, 2),
        ('nodding dog', {'ornament': 'figure'}, 2),
        ('hanging charm', {'ornament': 'charm'}, 2),
      ];
      final w = cw * cols.length, h = head + ch * carBodies.length;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFF3A3A40),
      );
      _text(
        canvas,
        'Curtains and dash ornaments on every body (from the exported .glb)',
        12,
        10,
        size: 18,
      );
      for (final (r, b) in carBodies.indexed) {
        for (final (k, (name, parts, view)) in cols.indexed) {
          final way = CarKit.colorways[(r + k) % CarKit.colorways.length];
          final d = CarKit.repair(
            way.applyTo(
              CarDesign(name: b.label, parts: {'body': b.id, ...parts}),
            ),
          );
          final m = buildCarModel(d);
          final c = m.mounts.cabin;
          final root = await _read(d);
          if (view != 0) _hide(root, _open);
          final Camera cam;
          switch (view) {
            case 0:
              cam = _cam(
                -3 * math.pi / 4 - math.pi / 2,
                -0.22,
                b.length * 1.05,
                Vector3(0, c.sideY + m.lift, (c.rearX + c.headerX) / 2),
              );
            case 1:
              cam = _cam(
                -3 * math.pi / 4 - math.pi / 2,
                -0.75,
                b.length * 0.9,
                Vector3(0, c.sideY + m.lift, (c.rearX + c.headerX) / 2),
              );
            default:
              // (At the ornament itself: car space z right, the file's
              // right is -X.)
              final ps = [
                for (final p in m.pieces)
                  if (p.name.startsWith('dash.ornament'))
                    for (var i = 0; i < p.mesh.positions.length; i += 3)
                      Vector3(
                            p.mesh.positions[i],
                            p.mesh.positions[i + 1],
                            p.mesh.positions[i + 2],
                          ) +
                          p.position,
              ];
              final o = ps.reduce((a, b) => a + b) / ps.length.toDouble();
              cam = _cam(
                -math.pi - 0.6,
                -0.45,
                0.5,
                Vector3(-o.z, o.y + m.lift, o.x),
              );
          }
          final x = k * cw, y = head + r * ch;
          await _draw(canvas, root, x, y + 22, cw - 2, ch - 24, cam);
          _text(canvas, '${b.label}: $name', x + 8, y + 3, size: 13);
        }
      }
      await _save(rec, w, h, '$out/extras.png');
    },
    skip: mode != 'extras',
    timeout: const Timeout(Duration(minutes: 10)),
  );

  // Bucket seats with harnesses on every body (white show seats).
  test('back fit sheet: buckets', () async {
    await sheet(
      'Racing buckets with four-point harnesses on every body',
      'Read back from the exported .glb. Roof, back doors and glass left out.',
      [
        for (final (i, b) in carBodies.indexed)
          (
            b.label,
            CarKit.repair(
              CarKit.colorways[i % CarKit.colorways.length].applyTo(
                CarDesign(
                  name: b.label,
                  parts: {
                    'body': b.id,
                    'seats': 'racing',
                    'harness': 'fourPoint',
                  },
                ),
              ),
            ).copyWith(
              colors: {
                ...CarKit.colorways[i % CarKit.colorways.length].colors,
                'seat': 0xFFF4F1E6,
                'seat2': 0xFFF4F1E6,
              },
            ),
          ),
      ],
      'buckets.png',
      cols: 5,
    );
  }, skip: mode != 'buckets');

  // The newest fills on every body that takes them.
  test('back fit sheet: new', () async {
    // (FITS=a,b,c: those fills instead.)
    const asked = String.fromEnvironment('FITS');
    final fresh = asked.isNotEmpty
        ? asked.split(',').toSet()
        : const {
            'trash',
            'computers',
            'tinyRoom',
            'bottleCrates',
            'bar',
            'tarp',
            'canopy',
          };
    await sheet(
      'New: what fills the back',
      'Read back from the exported .glb. Roof, back doors and glass left out.',
      [
        for (final b in carBodies)
          for (final (i, f) in fitsOf(b.id).indexed)
            if (fresh.contains(f)) ('${b.label}: $f', car(b.id, f, i: i)),
      ],
      'new.png',
      cols: 3,
    );
  }, skip: mode != 'new');

  // The Room Creator's cans, bottles and glass as it builds them, and
  // in the low detail a car's back uses: set on a Kei Truck's bed, read
  // back from the exported .glb.
  test('back fit sheet: lod', () async {
    await _fonts();
    const ids = [
      'sdCan',
      'sdCanOpen',
      'sdCanCrushed',
      'sdGlass',
      'sdBottle',
      'sdBottle2L',
      'fdDrink',
    ];
    const cw = 640.0, ch = 420.0, head = 60.0;
    final views = [('front', math.pi, -0.15), ('above', math.pi * 0.85, -0.6)];
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, cw * 2, head + ch * views.length),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      canvas,
      'Cans and bottles: full detail (Room Creator) and low detail (cars)',
      12,
      8,
      size: 18,
    );
    _text(
      canvas,
      'Read back from the exported .glb, on a Kei Truck bed.',
      12,
      34,
    );
    for (final (c, low) in [false, true].indexed) {
      final d = CarKit.repair(
        CarDesign(name: 'lod', parts: {'body': 'keiTruck'}),
      );
      final m = buildCarModel(d);
      final props = BackProps(low: low);
      final floor = bedBack(m.mounts)!.floor;
      for (final (i, id) in ids.indexed) {
        final z = -0.42 + i * 0.14;
        props.put('back.props', id, Vector3(-0.9, floor + 0.002, z));
      }
      final ps = props.pieces();
      final tris = ps.fold(0, (a, p) => a + p.mesh.triangleCount);
      m.pieces.addAll(ps);
      final glb = exportCarGlb(m, damage: false);
      final root = (await loadGltfModel(glb, name: 'lod')).node;
      // (Only the things, close up: the truck round them hidden.)
      void keep(Node n) {
        if (n.mesh != null && !n.name.startsWith('back.props')) {
          n.visible = false;
        }
        n.children.forEach(keep);
      }

      keep(root);
      for (final (v, (vn, yaw, pitch)) in views.indexed) {
        final x = c * cw, y = head + v * ch;
        final cam = _cam(yaw, pitch, 0.62, Vector3(0, floor + 0.1, -0.9));
        await _draw(canvas, root, x, y + 24, cw - 2, ch - 26, cam);
        _text(
          canvas,
          '${low ? 'Low detail (cars)' : 'Full detail (Room Creator)'}, $vn: $tris triangles',
          x + 8,
          y + 4,
          size: 13,
        );
      }
    }
    await _save(rec, cw * 2, head + ch * views.length, '$out/lod.png');
  }, skip: mode != 'lod');
}
