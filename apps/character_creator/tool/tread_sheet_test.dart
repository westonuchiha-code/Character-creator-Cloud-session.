// Review sheets of the tyre treads (skid_kit's treadPatterns: the Car
// Creator's and the Vehicle Creator's, old and new), read back from the
// exported .glb files (engine3d's glTF reader) and their textures:
//   MODE=treads: every tread in a row: its map as a flat strip, the Car
//     Creator's exported tread texture as a flat strip, a car's front
//     tyre close up (Hot Hatch, Kei Truck), the Vehicle Creator's
//     exported texture and a monster truck's tyre; a dash where that
//     creator has no such tread.
//   MODE=bodies: the new tyres on every car body, the front wheel close.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/tread_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=treads
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skid_kit/skid_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

const _bg = 0xFF8C8C90, _floor = 0xFF76767C;

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  double width = 1600,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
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

/// A .glb's JSON chunk and its binary chunk.
(Map<String, Object?>, Uint8List) _chunks(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(glb.sublist(20, 20 + len)),
  ) as Map<String, Object?>;
  final o = 20 + len;
  final bl = bd.getUint32(o, Endian.little);
  return (json, glb.sublist(o + 8, o + 8 + bl));
}

/// The picture called [name] in [glb], decoded.
Future<ui.Image> _image(Uint8List glb, String name) async {
  final (json, bin) = _chunks(glb);
  final im = (json['images']! as List).cast<Map>().firstWhere(
    (i) => i['name'] == name,
  );
  final v = (json['bufferViews']! as List)[im['bufferView'] as int] as Map;
  final off = (v['byteOffset'] as int?) ?? 0;
  final bytes = bin.sublist(off, off + (v['byteLength'] as int));
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}

/// Where the node called [name] stands in [glb] (its translation).
Vector3 _nodeAt(Uint8List glb, bool Function(String) name) {
  final (json, _) = _chunks(glb);
  final n = (json['nodes']! as List).cast<Map>().firstWhere(
    (n) => name(n['name'] as String? ?? ''),
  );
  final t = (n['translation'] as List).cast<num>();
  return Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble());
}

/// The wheel extras of the first wheel node in [glb].
Map _wheelExtras(Uint8List glb) {
  final (json, _) = _chunks(glb);
  return (json['nodes']! as List).cast<Map>().firstWhere(
        (n) => (n['extras'] as Map?)?['wheel'] == true,
      )['extras']
      as Map;
}

final _renderer = GpuRenderer();
final _floorNode = Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: _floor, lit: false, fogged: false),
  layer: -1,
);

/// [root] drawn into ([x], [y], [w], [h]), the camera at [from] looking
/// at [to].
Future<void> _draw(
  ui.Canvas canvas,
  Node root,
  Vector3 from,
  Vector3 to,
  double x,
  double y,
  double w,
  double h, {
  double fov = 30,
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
  final d = to - from;
  final cam = Camera(
    yaw: math.atan2(-d.x, -d.z),
    pitch: math.asin(d.y / d.length),
    fov: fov,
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
  // (Each file's page is its own picture: the renderer keeps pictures by
  // texture, and every vehicle's page shares a name and size.)
  _renderer.clearCache();
}

/// A tread's map as a flat strip ([reps] repeats along, left to right
/// the way it rolls; [px] pixels a cell).
void _mapStrip(
  ui.Canvas c,
  TreadPattern t,
  double x,
  double y, {
  int reps = 3,
  double px = 4,
}) {
  final paint = ui.Paint();
  for (var l = 0; l < TreadPattern.along * reps; l++) {
    for (var s = 0; s < TreadPattern.across; s++) {
      paint.color = ui.Color(switch (t.at(l, s)) {
        TreadCell.rubber => 0xFF4A4A50,
        TreadCell.sipe => 0xFF2A2A2E,
        TreadCell.groove => 0xFF121214,
      });
      c.drawRect(ui.Rect.fromLTWH(x + l * px, y + s * px, px, px), paint);
    }
  }
}

/// [img]'s region ([sx], [sy], [sw], [sh] in a 256-texel page) as a flat
/// strip: [reps] repeats, turned so the way round runs left to right,
/// [scale] screen pixels a texel.
void _texStrip(
  ui.Canvas c,
  ui.Image img,
  double sx,
  double sy,
  double sw,
  double sh,
  double x,
  double y, {
  int reps = 1,
  double scale = 4,
}) {
  final k = img.width / 256;
  final src = ui.Rect.fromLTWH(sx * k, sy * k, sw * k, sh * k);
  final paint = ui.Paint()..filterQuality = ui.FilterQuality.none;
  for (var r = 0; r < reps; r++) {
    c.drawImageRect(
      img,
      src,
      ui.Rect.fromLTWH(x + r * sw * scale, y, sw * scale, sh * scale),
      paint,
    );
  }
}

/// The Vehicle Creator's tread tile as it was painted before 2026-12-21
/// (the default tyre colour, grooves at 0.62 of it, plain blocks, the
/// edges at 0.85): 64 texels round, 16 across, 4 screen pixels a texel.
void _oldVehicleStrip(ui.Canvas c, TreadPattern t, double x, double y) {
  int shade(int v, double k) {
    int ch(int s) => (((v >> s) & 255) * k).round().clamp(0, 255);
    return 0xFF000000 | (ch(16) << 16) | (ch(8) << 8) | ch(0);
  }

  const tyre = 0xFF26262B;
  final paint = ui.Paint();
  for (var l = 0; l < 64; l++) {
    for (var s = 0; s < 16; s++) {
      var v = t.at(l, s) == TreadCell.groove ? shade(tyre, 0.62) : tyre;
      if (s == 0 || s == 15) v = shade(v, 0.85);
      paint.color = ui.Color(v);
      c.drawRect(ui.Rect.fromLTWH(x + l * 4, y + s * 4, 4, 4), paint);
    }
  }
}

Future<void> _save(ui.PictureRecorder rec, double w, double h, String n) async {
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/$n').writeAsBytesSync(png!.buffer.asUint8List());
}

CarDesign _car(String body, String tyre) => CarKit.repair(
  CarDesign(
    name: body,
    parts: {
      'body': body,
      'tyre': tyre,
      'rim': 'steelDome',
      if (TyreKind.of(tyre).chunky) 'ride': 'lifted',
    },
  ),
);

/// The car's front right tyre seen from ahead and a little out, low:
/// its tread's face and shoulder.
Future<void> _carTyre(
  ui.Canvas canvas,
  Uint8List glb,
  double x,
  double y,
  double w,
  double h,
) async {
  final root = (await loadGltfModel(glb, name: 'car')).node;
  final hub = _nodeAt(glb, (n) => n == 'wheel.front.right');
  final r = (_wheelExtras(glb)['radius'] as num).toDouble();
  // (The file's nose is +Z, its right side -X.)
  final at = Vector3(hub.x, r * 0.5, hub.z + r * 0.9);
  await _draw(
    canvas,
    root,
    at + Vector3(-0.2, 0.0, 1.1),
    at,
    x,
    y,
    w,
    h,
    fov: 22,
  );
}

Future<void> _vehicleTyre(
  ui.Canvas canvas,
  Uint8List glb,
  double x,
  double y,
  double w,
  double h,
) async {
  final root = (await loadGltfModel(glb, name: 'vehicle')).node;
  // (A vehicle's one material is BLEND (its page has the glass), and
  // engine3d's reader draws a BLEND material as clear glass: the whole
  // vehicle would be see-through. Drawn solid, as the creator draws it.)
  void solid(Node n) {
    for (final s in [n.material, ...?n.parts?.map((p) => p.$3)]) {
      s?.clear = null;
    }
    n.children.forEach(solid);
  }

  solid(root);
  final hub = _nodeAt(glb, (n) => n == 'wheelFR');
  final r = (_wheelExtras(glb)['radius'] as num).toDouble();
  final at = Vector3(hub.x, r * 0.5, hub.z + r * 0.9);
  await _draw(
    canvas,
    root,
    at + Vector3(-0.7 * r * 2, 0.45 * r * 2, 1.5 * r * 2),
    at,
    x,
    y,
    w,
    h,
    fov: 24,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const mode = String.fromEnvironment('MODE', defaultValue: 'treads');
  setUpAll(GpuRenderer.prepare);

  test('treads sheet', skip: mode != 'treads', () async {
    await _fonts();
    const left = 200.0, head = 76.0, rowH = 150.0, label = 18.0;
    const cols = [
      ('Map (flat strip)', 200.0),
      ('Car: exported texture', 200.0),
      ('Hot Hatch (.glb)', 220.0),
      ('Kei Truck (.glb)', 220.0),
      ('Vehicle texture: before / now', 270.0),
      ('Monster truck (.glb, solid)', 220.0),
      ('Car chassis (.glb, solid)', 220.0),
    ];
    final w = left + cols.fold(0.0, (a, c) => a + c.$2);
    final h = head + rowH * treadPatterns.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(canvas, 'Tyre treads: every tread, old and new', 12, 8, size: 18);
    _text(
      canvas,
      'Strips run the way the tyre rolls, left to right (the map: rubber '
      'grey, sipes dark, grooves black). Tyres read back from each '
      'creator\'s exported .glb. New (the owner\'s kei van and truck '
      'references): Kei van rib, Touring, Asymmetric, Directional, '
      'All-terrain, Mud lug.',
      12,
      34,
      width: w - 24,
    );
    var cx = left;
    for (final (name, cw) in cols) {
      _text(canvas, name, cx + 6, head - 18);
      cx += cw;
    }
    for (final (row, t) in treadPatterns.indexed) {
      final y = head + row * rowH;
      _text(canvas, '${t.label}\n(${t.id})', 10, y + 8, size: 13);
      _text(canvas, t.note, 10, y + 46, size: 10, width: left - 16);
      final car = t.carTyres.isEmpty ? null : t.carTyres.first;
      final veh = t.vehicleTreads.isEmpty ? null : t.vehicleTreads.first;
      var x = left;
      // The map.
      _mapStrip(canvas, t, x + 4, y + label + 30, reps: 6);
      x += cols[0].$2;
      Uint8List? hatch, truck, monster;
      if (car != null) {
        hatch = exportCarGlb(buildCarModel(_car('hotHatch', car)));
        truck = exportCarGlb(buildCarModel(_car('keiTruck', car)));
        expect(_wheelExtras(hatch)['tread'], t.id);
        final page = await _image(hatch, 'car');
        // (The tread tile: two wheel segments round, the tyre across.)
        _texStrip(
          canvas,
          page,
          192,
          144,
          32,
          16,
          x + 4,
          y + label + 30,
          reps: 1,
          scale: 6,
        );
        x += cols[1].$2;
        await _carTyre(
          canvas,
          hatch,
          x,
          y + label,
          cols[2].$2 - 4,
          rowH - label - 4,
        );
        x += cols[2].$2;
        await _carTyre(
          canvas,
          truck,
          x,
          y + label,
          cols[3].$2 - 4,
          rowH - label - 4,
        );
        x += cols[3].$2;
      } else {
        for (var i = 1; i <= 3; i++) {
          _text(canvas, '—', x + 20, y + 50, size: 20);
          x += cols[i].$2;
        }
      }
      if (veh != null) {
        final base = vehiclePresets.firstWhere((p) => p.chassis == 'monster');
        final d = base.copyWith(parts: {...base.parts, 'tread': veh});
        monster = exportVehicleGlb(buildVehicleModel(d, FacetLook.ps1));
        expect(_wheelExtras(monster)['tread'], t.id);
        // (Before: the shades the Vehicle Creator painted with until
        // 2026-12-21, grooves at 0.62 of the tyre, plain blocks.)
        _oldVehicleStrip(canvas, t, x + 4, y + label + 8);
        final page = await _image(monster, 'vehicle');
        _texStrip(
          canvas,
          page,
          128,
          48,
          64,
          16,
          x + 4,
          y + label + 8 + 64 + 6,
          scale: 4,
        );
        x += cols[4].$2;
        await _vehicleTyre(
          canvas,
          monster,
          x,
          y + label,
          cols[5].$2 - 4,
          rowH - label - 4,
        );
        x += cols[5].$2;
        final cruiser = vehiclePresets.firstWhere((p) => p.chassis == 'car');
        final glb = exportVehicleGlb(
          buildVehicleModel(
            cruiser.copyWith(parts: {...cruiser.parts, 'tread': veh}),
            FacetLook.ps1,
          ),
        );
        await _vehicleTyre(
          canvas,
          glb,
          x,
          y + label,
          cols[6].$2 - 4,
          rowH - label - 4,
        );
      } else {
        for (var i = 4; i <= 6; i++) {
          _text(canvas, '—', x + 20, y + 50, size: 20);
          x += cols[i].$2;
        }
      }
    }
    await _save(rec, w, h, 'treads.png');
  });

  test('bodies sheet', skip: mode != 'bodies', () async {
    await _fonts();
    const left = 150.0, head = 60.0, cw = 200.0, ch = 150.0, label = 18.0;
    final tyres = [
      for (final t in TyreKind.values)
        if (newTreadIds.contains(t.tread.id)) t,
    ];
    final w = left + cw * carBodies.length, h = head + ch * tyres.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      canvas,
      'The new tyres on every car body (front tyre, .glb)',
      12,
      8,
      size: 18,
    );
    for (final (col, b) in carBodies.indexed) {
      _text(canvas, b.label, left + col * cw + 6, head - 18);
    }
    for (final (row, t) in tyres.indexed) {
      final y = head + row * ch;
      _text(canvas, t.label, 10, y + ch / 2 - 8, size: 13);
      for (final (col, b) in carBodies.indexed) {
        final d = _car(b.id, t.name);
        expect(d.parts['tyre'], t.name, reason: '${b.id} ${t.name}');
        final glb = exportCarGlb(buildCarModel(d));
        final x = left + col * cw;
        await _carTyre(canvas, glb, x, y + label, cw - 4, ch - label - 4);
        final wx = _wheelExtras(glb);
        _text(
          canvas,
          '${wx['tread']}, ${(wx['radius'] as num) * 2000 ~/ 1} mm',
          x + 6,
          y + 2,
          size: 10,
        );
      }
    }
    await _save(rec, w, h, 'treads_bodies.png');
  });
}
