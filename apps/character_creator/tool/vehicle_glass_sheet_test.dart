// Review sheet of the vehicles' glass in the .glb: a few vehicles as the
// Vehicle Creator draws them, then read back from their exported .glb
// with engine3d's glTF reader (the body solid, only the glass blended),
// then as the old file drew (one blended material: all see-through).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/vehicle_glass_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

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

/// A post behind the vehicle, so what shows through the glass is seen.
Node _post(Vector3 at) => Node(
  name: 'post',
  mesh: boxMesh(0.25, 2.4, 0.25),
  material: Surface(color: 0xFFE0B020, lit: false, fogged: false),
  position: at,
);

Future<void> _draw(
  ui.Canvas canvas,
  Node root,
  Vector3 from,
  Vector3 to,
  double x,
  double y,
  double w,
  double h,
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
  final d = to - from;
  final cam = Camera(
    yaw: math.atan2(-d.x, -d.z),
    pitch: math.asin(d.y / d.length),
    fov: 30,
    near: 0.05,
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
  _renderer.clearCache();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);

  test('vehicle glass sheet', () async {
    await _fonts();
    final picks = [
      for (final n in [
        'Wood Wagon',
        'Pink Bug',
        'Harbour Taxi',
        'Arcade Pod',
        'Hover Hopper',
        'Mall Cruiser',
      ])
        vehiclePresets.firstWhere((p) => p.name == n),
    ];
    const left = 150.0, head = 60.0, cw = 300.0, rh = 210.0;
    const cols = [
      'Vehicle Creator (preview)',
      '.glb read back (now)',
      '.glb as it was (all blended)',
    ];
    final w = left + cw * cols.length, h = head + rh * picks.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      canvas,
      'Vehicle .glb: the body solid, only the glass see-through',
      12,
      8,
      size: 18,
    );
    for (final (i, c) in cols.indexed) {
      _text(canvas, c, left + cw * i + 8, 36);
    }
    for (final (r, d) in picks.indexed) {
      final y = head + rh * r;
      final m = buildVehicleModel(d);
      final glb = exportVehicleGlb(m);
      final b = m.info.bounds;
      // (The file is nose +Z; the model nose +X: the same view of each.)
      final sizeL = math.max(b.max.x - b.min.x, b.max.z - b.min.z);
      final midY = (b.max.y + b.min.y) / 2;
      final dist = sizeL * 1.9;
      _text(canvas, d.name, 8, y + 8, size: 14);
      _text(canvas, '${d.chassis} + ${d.body}', 8, y + 28);

      // The creator's own drawing (model space: nose +X).
      final v = await instantiateVehicle(m);
      final cx = (b.max.x + b.min.x) / 2, cz = (b.max.z + b.min.z) / 2;
      final viewM = Vector3(cx, midY, cz);
      final fromM = viewM + Vector3(dist * 0.55, dist * 0.35, dist * 0.8);
      final g1 = Node(name: 'g')
        ..add(v.root)
        ..add(_post(Vector3(cx - sizeL * 0.2, 1.2, cz - sizeL * 0.6)));
      await _draw(canvas, g1, fromM, viewM, left, y, cw, rh);

      // The file read back: turned nose +X -> +Z (x, z) -> (-z, x).
      Vector3 f(Vector3 p) => Vector3(-p.z, p.y, p.x);
      final now = (await loadGltfModel(glb, name: 'vehicle')).node;
      final g2 = Node(name: 'g')
        ..add(now)
        ..add(_post(f(Vector3(cx - sizeL * 0.2, 1.2, cz - sizeL * 0.6))));
      await _draw(canvas, g2, f(fromM), f(viewM), left + cw, y, cw, rh);

      // As before: the one material blended (engine3d's reader drew it as
      // clear plastic all over).
      final old = (await loadGltfModel(glb, name: 'vehicle')).node;
      void all(Node n) {
        for (final s in [n.material, ...?n.parts?.map((p) => p.$3)]) {
          if (s == null) continue;
          s.clear ??= Clear.plastic;
          s.color = 0xFFFFFFFF;
        }
        n.children.forEach(all);
      }

      all(old);
      final g3 = Node(name: 'g')
        ..add(old)
        ..add(_post(f(Vector3(cx - sizeL * 0.2, 1.2, cz - sizeL * 0.6))));
      await _draw(canvas, g3, f(fromM), f(viewM), left + cw * 2, y, cw, rh);
      v.dispose();
    }
    const out = String.fromEnvironment('OUT', defaultValue: '.');
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/vehicle_glass.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
