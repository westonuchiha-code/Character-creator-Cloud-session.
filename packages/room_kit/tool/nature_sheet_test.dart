// The outdoor plants and rocks for review, a sheet a family (trees,
// bushes, rocks, grass, flowers): a row per object with its name, size
// and triangle count: from the front-left and from the back-right
// (clean), in the PS1 look, then its colourways (clean).
//
//   flutter test tool/nature_sheet_test.dart --dart-define=OUT=../../review/nature
//   (FAMILY=Trees: just that one)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/nature');
const only = String.fromEnvironment('FAMILY');

const _bg = 0xFF2A2634, _ground = 0xFF3C3848, _ink = 0xFFF2EEE4;

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(_ink)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2000));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
  }
  await l.load();
}

int _triangles(Node n) {
  var t = n.mesh?.triangleCount ?? 0;
  for (final c in n.children) {
    t += _triangles(c);
  }
  return t;
}

/// A flat disc of ground under an object [r] across.
Node _disc(double r) {
  final b = MeshBuilder();
  const n = 24;
  final c = b.vertex(0, 0, 0, 0, 1, 0, 0, 0);
  for (var i = 0; i <= n; i++) {
    final a = i * 2 * math.pi / n;
    b.vertex(math.sin(a) * r, 0, math.cos(a) * r, 0, 1, 0, 0, 0);
  }
  for (var i = 0; i < n; i++) {
    b.triangle(c, c + 1 + i, c + 2 + i);
  }
  return Node(
    mesh: b.build(),
    material: Surface(color: _ground, lit: false),
    layer: -2,
  );
}

Future<void> _sheet(String family, List<RoomObjectType> types) async {
  const cell = 270.0, ratio = 2.0, head = 22.0;
  final r = Renderer();
  var cols = 0;
  for (final t in types) {
    cols = math.max(cols, 2 + colourwaysOf(t).length);
  }
  final w = cell * cols, h = (cell + head) * types.length;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.scale(ratio);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFF16141C),
  );
  for (final (row, t) in types.indexed) {
    final y0 = row * (cell + head);
    final ways = colourwaysOf(t);
    final views = <(String, String, double, double, RenderOptions)>[
      ('clean', 'original', 0.5, -0.3, RenderOptions.clean),
      ('clean, from behind', 'original', 3.9, -0.5, RenderOptions.clean),
      ('PS1 look', 'original', 0.5, -0.3, const RenderOptions()),
      for (final way in ways.skip(1))
        (way.label, way.id, 0.5, -0.3, RenderOptions.clean),
    ];
    final probe = objectNode(t);
    final b = visibleBounds(probe)!;
    _text(
      canvas,
      '${t.label} (${t.id}): ${_triangles(probe)} triangles, '
      '${(b[3] - b[0]).toStringAsFixed(1)} x '
      '${(b[5] - b[2]).toStringAsFixed(1)} m, '
      '${(b[4] - b[1]).toStringAsFixed(1)} m tall',
      6,
      y0 + 3,
      size: 13,
    );
    for (final (i, (name, way, yaw, pitch, look)) in views.indexed) {
      final n = objectNode(t, colourway: way);
      final bounds = visibleBounds(n)!;
      final scene =
          Scene(
              sky: _bg,
              ambient: 0xFF7A7C88,
              sunDirection: Vector3(-0.3, -1, -0.5),
              sunColor: 0xFFF0E8DA,
              fogNear: 60,
              fogFar: 90,
            )
            ..root.add(
              _disc(
                0.62 * math.max(bounds[3] - bounds[0], bounds[5] - bounds[2]) +
                    0.1,
              ),
            )
            ..root.add(n);
      final cam = flushCamera(bounds, yaw, pitch);
      canvas.save();
      canvas.translate(i * cell, y0 + head);
      canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cell - 3, cell - 3));
      r.paint(
        canvas,
        const ui.Size(cell - 3, cell - 3),
        scene,
        cam,
        look,
        pixelRatio: ratio,
      );
      _text(canvas, name, 5, cell - 22);
      canvas.restore();
      r.clearCache();
    }
  }
  final img = await rec.endRecording().toImage(
    (w * ratio).round(),
    (h * ratio).round(),
  );
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(out).createSync(recursive: true);
  File('$out/${family.toLowerCase()}.png')
      .writeAsBytesSync(Uint8List.sublistView(png!));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('nature sheets', () async {
    await _fonts();
    final families = <String, List<RoomObjectType>>{};
    for (final t in natureObjects) {
      (families[t.group] ??= []).add(t);
    }
    for (final e in families.entries) {
      if (only.isNotEmpty && e.key != only) continue;
      await _sheet(e.key, e.value);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
