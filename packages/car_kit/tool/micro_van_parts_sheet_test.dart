// The four parts the Micro Van's two front seats once broke (master list
// 10h: the window sticker, the roll cage's feet, the skid plates, the
// underglow), close up on every body, each read back from its exported
// .glb alone (exportCarGlb, engine3d's loadGltfModel, CarGlbSwitches),
// drawn with the GPU renderer at full resolution. One row a body (the
// Micro Van first), one column a part:
//   sticker    the window sticker, outside, from the right
//   cage feet  the roll cage's feet on the floor, cut away (the roof,
//              its lining, the glass and the doors hidden), from the
//              front right and the back left
//   skid       the skid plates, from under the car
//   underglow  the underglow's tubes, from under the car
//   night      the underglow lit at night (file darkened, switched)
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/micro_van_parts_sheet_test.dart --dart-define=OUT=/some/dir
//   (NAME=<file name> names the sheet; BODY=<id> draws one body;
//   CLASSIC=true draws it with the sorted-triangle renderer; CHECK=true
//   fits the combination the sort checks failed on, not the kitted car)
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/export_designs.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _name = String.fromEnvironment(
  'NAME',
  defaultValue: 'micro_van_parts.png',
);
const _onlyBody = String.fromEnvironment('BODY');
// CLASSIC=true: drawn by the sorted-triangle renderer (no depth buffer:
// the creator's Gentle setting), where a part that does not sit right
// draws wrong round its neighbours.
const _classic = bool.fromEnvironment('CLASSIC');
const _check = bool.fromEnvironment('CHECK');
const _bg = 0xFF8C8C90, _floor = 0xFF76767C;
const _cw = 300.0, _ch = 240.0, _label = 30.0, _head = 64.0, _side = 110.0;
const _look = RenderOptions(lowRes: 0, wobble: false, fog: false);

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size, maxLines: 3),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2400));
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

int _mul(int a, int b) {
  int ch(int s) => (((a >> s) & 255) * ((b >> s) & 255) / 255).round() << s;
  return (a & 0xFF000000) | ch(16) | ch(8) | ch(0);
}

/// A car read back from its file.
class _File {
  _File(this.root, this.glb, this.json) : sw = CarGlbSwitches(root, glb);
  final Node root;
  final Uint8List glb;
  final Map<String, Object?> json;
  final CarGlbSwitches sw;

  /// Opens every part that opens, by the file's `opens` extras.
  void open() {
    final named = <String, Node>{};
    _walk(root, (n) => named.putIfAbsent(n.name, () => n));
    for (final n in (json['nodes']! as List).cast<Map<String, Object?>>()) {
      final e = n['extras'];
      if (e is! Map || e['opens'] != true) continue;
      final node = named[n['name'] as String];
      if (node == null) continue;
      if (e['slide'] case final List s) {
        node.position =
            node.position +
            Vector3(
              (s[0] as num).toDouble(),
              (s[1] as num).toDouble(),
              (s[2] as num).toDouble(),
            );
      } else {
        final a = (e['axis']! as List).cast<num>();
        node.rotation =
            Quaternion.axisAngle(
              Vector3(a[0].toDouble(), a[1].toDouble(), a[2].toDouble()),
              (e['openAngle']! as num).toDouble(),
            ) *
            node.rotation;
      }
    }
  }

  void darken() {
    final seen = <Surface>{};
    _walk(root, (n) {
      for (final s in [n.material, ...?n.parts?.map((p) => p.$3)]) {
        if (s == null || s.clear != null || !seen.add(s)) continue;
        s.color = _mul(s.color, 0xFF343C50);
      }
    });
  }

  /// The bounds of the shown nodes whose name starts with [prefix] (as
  /// drawn: through their parents).
  (Vector3, Vector3)? box(String prefix) {
    Vector3? lo, hi;
    root.visit(Matrix4.identity(), (n, world) {
      final m = n.mesh;
      if (m == null || !n.name.startsWith(prefix)) return;
      for (var i = 0; i + 2 < m.positions.length; i += 3) {
        final v = world.transformed3(
          Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]),
        );
        lo ??= v.clone();
        hi ??= v.clone();
        lo!.setValues(
          math.min(lo!.x, v.x),
          math.min(lo!.y, v.y),
          math.min(lo!.z, v.z),
        );
        hi!.setValues(
          math.max(hi!.x, v.x),
          math.max(hi!.y, v.y),
          math.max(hi!.z, v.z),
        );
      }
    });
    return lo == null ? null : (lo!, hi!);
  }
}

Future<_File> _read(CarModel m) async {
  final glb = exportCarGlb(m);
  final root = (await loadGltfModel(glb, name: m.body.id)).node;
  _walk(root, (n) {
    n
      ..sortGroup = carSortGroup
      ..sortSlack = carSortSlack;
  });
  return _File(root, glb, _json(glb));
}

final _renderer = GpuRenderer();
Node _floorOf(int c) => Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: c, lit: false, fogged: false),
  layer: -1,
);

/// Draws [root] from [yaw] (file space: 0 looks at the right side, -X),
/// [pitch], at [target], [span] metres across, into the cell at [x], [y].
Future<void> _draw(
  ui.Canvas canvas,
  Node root,
  double x,
  double y, {
  required double yaw,
  required double pitch,
  required Vector3 target,
  required double span,
  bool floor = true,
  bool night = false,
  double fov = 14,
}) async {
  final scene = Scene(
    sky: night ? 0xFF10121C : _bg,
    fogNear: 150,
    fogFar: 200,
    ambient: night ? 0xFF283048 : 0xFF9098A0,
    sunDirection: Vector3(-0.5, -1, -0.45),
  );
  if (floor) scene.root.add(_floorOf(night ? 0xFF22242C : _floor));
  scene.root.add(root);
  final cam = Camera(yaw: yaw - math.pi / 2, pitch: pitch, fov: fov, near: 0.1);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final img = await _renderer.renderImage(
    scene,
    cam,
    _look,
    width: (_cw - 2).round(),
    height: (_ch - _label - 2).round(),
  );
  canvas.drawImage(img, ui.Offset(x, y + _label), ui.Paint());
  scene.root.children.clear();
}

/// [body] with the four parts on: as much as fits (kittedCar: the full
/// cage, skid plates, window sticker and underglow where the body takes
/// them).
CarDesign _design(String body) {
  // (CHECK=true: the combination the sort checks failed on for the Micro
  // Van before its headliner refit: full underglow, twin pipes, skid
  // plates, the full cage and a window sticker, on a petrol car.)
  final d = _check
      ? [
          ('underglow', 'full'),
          ('exhaust', 'twin'),
          ('skidPlates', 'plates'),
          ('rollCage', 'full'),
          ('stickerWindow', 'cat'),
        ].fold(plainCar(body), (d, e) => d.withPart(e.$1, e.$2))
      : kittedCar(body);
  final ways = CarKit.colorwaysFor(body);
  final i = carBodies.indexWhere((b) => b.id == body);
  return CarKit.repair(ways[i % ways.length].applyTo(d));
}

const _cols = [
  'window sticker (right, outside)',
  'roll cage feet (from above, roof, doors and glass hidden)',
  'roll cage feet (from inside, back left, low)',
  'skid plates (from under)',
  'underglow (from under)',
  'underglow lit at night',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    GpuRenderer.enabled = !_classic;
    await GpuRenderer.prepare();
    await _fonts();
    Directory(_out).createSync(recursive: true);
  });

  test('the Micro Van\'s four parts, on every body', () async {
    final bodies = [
      'microVan',
      for (final b in carBodies)
        if (b.id != 'microVan') b.id,
    ].where((b) => _onlyBody.isEmpty || b == _onlyBody).toList();
    final w = _side + _cols.length * _cw, h = _head + bodies.length * _ch;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      c,
      'The Micro Van\'s four parts, on every body ($_name)',
      10,
      8,
      size: 18,
    );
    _text(
      c,
      'Each car kitted (as much as fits), read back from its .glb alone'
      '${_classic ? ', drawn sorted (no depth buffer)' : ''}. '
      'A blank cell: the body does not take that part.',
      10,
      36,
      size: 11,
    );
    for (final (i, label) in _cols.indexed) {
      _text(c, label, _side + i * _cw + 6, _head - 16, size: 10);
    }
    for (final (row, body) in bodies.indexed) {
      final m = buildCarModel(_design(body));
      final y = _head + row * _ch;
      _text(
        c,
        carBodies.firstWhere((b) => b.id == body).label,
        8,
        y + 40,
        size: 13,
      );
      var col = 0;
      Future<void> cell(
        String part, {
        required double yaw,
        required double pitch,
        double pad = 0.5,
        bool open = false,
        bool floor = true,
        bool night = false,
        bool glow = false,
        bool cut = false,
        double? inside,
        Vector3? at,
      }) async {
        final x = _side + col++ * _cw;
        final f = await _read(m);
        if (open) f.open();
        // (Cut away: the roof, its lining, the glass and the doors
        // hidden, to see the floor.)
        if (cut) {
          _walk(f.root, (n) {
            final s = n.name;
            if (s == 'roof' ||
                s.startsWith('headliner') ||
                s.startsWith('glass') ||
                s.startsWith('door') ||
                s.startsWith('sticker.window') ||
                s.startsWith('visor') ||
                s.startsWith('roof.')) {
              n.visible = false;
            }
          });
        }
        final b = f.box(part);
        if (b == null) {
          _text(c, '(none)', x + 10, y + _label + 10);
          return;
        }
        final (lo, hi) = b;
        final size = math.max(hi.x - lo.x, math.max(hi.y - lo.y, hi.z - lo.z));
        if (night) f.darken();
        if (glow) f.sw.lights = const CarLights(glow: true);
        await _draw(
          c,
          f.root,
          x,
          y,
          yaw: yaw,
          pitch: pitch,
          target: at ?? (lo + hi) * 0.5,
          // (Inside: a wide lens from inside the cabin, [inside] metres
          // across at the part.)
          span: inside ?? size + pad,
          fov: inside == null ? 14 : 70,
          floor: floor,
          night: night,
        );
      }

      await cell('sticker.window.right', yaw: 0.35, pitch: -0.1, pad: 0.5);
      await cell('cage.feet', yaw: 0.25, pitch: -1.3, cut: true, pad: 0.9);
      await cell(
        'cage.feet',
        yaw: math.pi - 0.5,
        pitch: -0.35,
        cut: true,
        inside: 0.8,
      );
      await cell('chassis.skid', yaw: 0.6, pitch: 0.9, pad: 0.6, floor: false);
      await cell('glow.under', yaw: 0.6, pitch: 0.9, pad: 0.5, floor: false);
      await cell(
        'glow.under',
        yaw: 0.7,
        pitch: -0.25,
        pad: 2.4,
        night: true,
        glow: true,
      );
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$_name').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: Timeout.none);
}
