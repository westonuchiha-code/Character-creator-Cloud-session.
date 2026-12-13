// The review sheet for object colourways and the owner's photo tiles in
// rooms: twelve objects, each in its own look and three colourways (the
// photo materials on their fabric, metal and body), and a small room in
// photo-tile finishes with textured furniture, from two corners.
//
//   flutter test tool/colourways_sheet_test.dart \
//     --dart-define=OUT=../../review [--dart-define=LOOK=clean]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/colourways');
const look = String.fromEnvironment('LOOK', defaultValue: 'ps1');

const _objects = [
  'sofa',
  'armchair',
  'bed',
  'desk',
  'wardrobe',
  'tvStand',
  'skStool',
  'grSofa',
  'ktFridge',
  'apOfficeChair',
  'skBeanbag',
  'grLockers',
];

Scene _scene() => Scene(
  sky: 0xFF2E2A3A,
  ambient: 0xFF8A8494,
  sunDirection: Vector3(-0.3, -1, -0.5),
  sunColor: 0xFFE8E2D6,
  fogNear: 60,
  fogFar: 90,
);

Future<void> _font() async {
  final f = File('../../apps/character_creator/assets/fonts/Barlow-700.ttf');
  if (!f.existsSync()) return;
  final l = FontLoader('Barlow')
    ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  await l.load();
}

void _label(ui.Canvas c, String text, double x, double y, double size) {
  final b =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Barlow', fontSize: size, maxLines: 1),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF4EEDC)))
        ..addText(text);
  final p = b.build()..layout(const ui.ParagraphConstraints(width: 600));
  c.drawParagraph(p, ui.Offset(x, y));
}

/// The Creator's corner camera on [d] (room_stage.dart's RoomCam).
Camera _roomCam(RoomDesign d, double yaw, double pitch) {
  const fov = 40.0;
  final k = math.tan(fov / 2 * math.pi / 180);
  final span = math.max(d.widthM, d.depthM);
  final dist = span * 1.1 / 2 / k + span * 0.2;
  final c = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.05);
  c.position = Vector3(0, d.height * 0.3, 0) - c.forward * dist;
  return c;
}

/// A small den in photo-tile finishes, its furniture in colourways.
RoomDesign _den() {
  var d = const RoomDesign(
    name: 'Photo den',
    width: 12,
    depth: 10,
    floor: 'phCarpetTiles',
    walls: 'phBoardPanels',
    ceiling: 'phBoardCeiling',
  );
  for (final (type, x, z, turn, way) in const [
    ('sofa', 1, 1, 0, 'cherryCola'),
    ('armchair', 8, 4, 1, 'mallTeal'),
    ('table', 4, 4, 0, 'mustardPanel'),
    ('tableLamp', 5, 4, 0, null),
    ('wardrobe', 9, 0, 0, 'grapeSoda'),
    ('skBeanbag', 1, 7, 0, 'tangerine'),
    ('tvStand', 5, 8, 2, 'rustSky'),
    ('skStool', 10, 8, 0, 'limeVinyl'),
  ]) {
    final (next, why) = placeObject(d, type, x, z, turn);
    if (next == null) throw StateError('$type: $why');
    d = next;
    if (way != null) {
      final o = d.objects.last;
      final t = roomObjectType(type)!;
      final w = colourwaysOf(t).any((c) => c.id == way)
          ? way
          : colourwaysOf(t)[1].id;
      d = d.withObject(o.copyWith(colourway: () => w));
    }
  }
  return d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final r = Renderer();
  final options = look == 'clean'
      ? RenderOptions.clean
      : const RenderOptions(wobble: false);

  test('colourways sheet', () async {
    await _font();
    const cell = 190.0, labelH = 22.0, pad = 10.0;
    const perRow = 4, cols = 2;
    final rows = (_objects.length / cols).ceil();
    const blockW = cell * perRow + pad;
    final objH = rows * (cell + labelH);
    const roomSize = blockW;
    final w = blockW * cols + pad;
    final h = objH + roomSize + labelH * 2 + pad * 2;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF1E1A2A),
    );
    for (final (i, id) in _objects.indexed) {
      final t = roomObjectType(id)!;
      final ways = colourwaysOf(t).take(perRow).toList();
      final bx = pad + (i % cols) * blockW;
      final by = (i ~/ cols) * (cell + labelH);
      for (final (k, way) in ways.indexed) {
        final n = objectNode(t, colourway: way.id);
        final scene = _scene()..root.add(n);
        final b = visibleBounds(n)!;
        final cam = flushCamera(b, 0.6, -0.4);
        final x = bx + k * cell, y = by + labelH;
        canvas.save();
        canvas.translate(x, y);
        canvas.clipRect(ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4));
        canvas.drawRect(
          ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4),
          ui.Paint()..color = const ui.Color(0xFF3A3448),
        );
        r.paint(canvas, const ui.Size(cell - 4, cell - 4), scene, cam, options);
        canvas.restore();
        _label(
          canvas,
          k == 0 ? '${t.label}: ${way.label}' : way.label,
          x + 2,
          by + 3,
          13,
        );
      }
    }
    // The den.
    final d = _den();
    final v = await instantiateRoom(buildRoomModel(d));
    final scene = _scene()..root.add(v.root);
    v.light(scene);
    final ry = objH + labelH + pad;
    _label(
      canvas,
      'Photo den: carpet tiles, pressboard panels, board ceiling tiles; '
      'furniture in colourways',
      pad,
      ry - labelH + 4,
      15,
    );
    for (final (k, (yaw, pitch)) in const [
      (0.75, -0.55),
      (-0.8, -0.5),
    ].indexed) {
      final cam = _roomCam(d, yaw, pitch);
      v.cutaway(cam.forward);
      canvas.save();
      canvas.translate(pad + k * blockW, ry);
      canvas.clipRect(const ui.Rect.fromLTWH(0, 0, roomSize - pad, roomSize));
      r.paint(
        canvas,
        const ui.Size(roomSize - pad, roomSize),
        scene,
        cam,
        options,
      );
      canvas.restore();
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/rooms_colourways.png')
        .writeAsBytesSync(Uint8List.sublistView(png!));
    v.dispose();
  }, timeout: const Timeout(Duration(minutes: 10)));
}
