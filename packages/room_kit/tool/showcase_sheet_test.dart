// The five showcase rooms (showcase_rooms.dart), each on a sheet of its
// own, drawn at twice the size with its triangle count: the whole room
// from two sides (clean, and the PS1 look) and two closer views of its
// corners (clean), the walls on the camera's side cut away.
//
//   flutter test tool/showcase_sheet_test.dart --dart-define=OUT=/some/dir
//   flutter test tool/showcase_sheet_test.dart --dart-define=ROOM=2
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _bg = 0xFF24222C, _ink = 0xFFF2EEE4;

void _text(ui.Canvas c, String s, double x, double y, {double size = 14}) {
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

/// The triangles drawn of [root] (hidden nodes left out).
int _triangles(Node root) {
  if (!root.visible) return 0;
  var n = 0;
  final mesh = root.mesh;
  if (mesh != null) {
    final parts = root.parts;
    if (parts == null) {
      n += mesh.triangleCount;
    } else {
      for (final (_, c, _) in parts) {
        n += c;
      }
    }
  }
  for (final c in root.children) {
    n += _triangles(c);
  }
  return n;
}

/// A camera at [yaw] round the room, [pitch] down, [zoom] times closer
/// than one that sees all of it.
Camera _camera(
  RoomDesign d,
  double yaw,
  double pitch,
  double aspect,
  double zoom,
) {
  final span = math.max(d.widthM, d.depthM) * 1.05;
  final c = Camera(yaw: yaw, pitch: pitch, fov: 40, near: 0.05);
  final k = math.tan(20 * math.pi / 180);
  final dist = (span / 2 / k / math.min(1.0, aspect) + span * 0.2) / zoom;
  c.position = Vector3(0, d.height * 0.25, 0) - c.forward * dist;
  return c;
}

/// A camera [dist] metres from cell ([x], [z]) of [d] (0.6 m up), at
/// [yaw] round it and [pitch] down.
Camera _close(
  RoomDesign d,
  double x,
  double z,
  double yaw,
  double pitch,
  double dist,
) {
  final c = Camera(yaw: yaw, pitch: pitch, fov: 50, near: 0.05);
  final (cx, cz) = d.cellCentre(x, z);
  c.position = Vector3(cx, 0.6, cz) - c.forward * dist;
  return c;
}

/// Each room's two close views: (what, cell x, cell z, yaw, pitch,
/// metres back).
const _closeViews =
    <String, List<(String, double, double, double, double, double)>>{
      'Teen bedroom, 1999': [
        ('the bed and the desk', 4, 1, 0.4, -0.36, 4),
        ('the TV corner', 9.5, 5, -2.1, -0.42, 3.6),
      ],
      'Listening den': [
        ('the music wall', 4, 1.5, 0.25, -0.4, 3.6),
        ('the chairs and the sofa', 9, 5, -0.6, -0.45, 4.2),
      ],
      'Corner shop stock room': [
        ('the stock and the aisles', 4, 3, 0.45, -0.42, 4.4),
        ('the bench and the delivery', 8, 6, -0.7, -0.42, 4.6),
      ],
      'Tin garage hangout': [
        ('the hangout', 3, 3, 0.6, -0.42, 4.4),
        ('the bench and the bay', 11, 3, -0.45, -0.42, 5),
      ],
      'Arcade': [
        ('the back row', 10, 2.5, 0.25, -0.34, 6.5),
        ('the drivers and the island', 7, 7, 0.95, -0.38, 7),
      ],
    };

Scene _scene() => Scene(
  sky: _bg,
  ambient: 0xFF6A6C74,
  sunDirection: Vector3(-0.3, -1, -0.5),
  sunColor: 0xFFE8E2D6,
  fogNear: 60,
  fogFar: 90,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/showcase');
  const only = int.fromEnvironment('ROOM', defaultValue: -1);
  test('showcase room sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cw = 640.0, ch = 480.0, ratio = 2.0, head = 40.0;
    final renderer = Renderer();
    for (final (i, d) in showcaseRooms.indexed) {
      if (only >= 0 && i != only) continue;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      final w = cw * 2, h = head + ch * 2;
      canvas.scale(ratio);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(_bg),
      );
      final probe = await instantiateRoom(buildRoomModel(d));
      final tris = _triangles(probe.root);
      probe.dispose();
      _text(
        canvas,
        '${d.name}: ${d.objects.length} things, $tris triangles '
        '(room budget 3000)',
        12,
        10,
        size: 18,
      );
      final views = [
        (
          'whole room, clean',
          _camera(d, 0.6, -0.55, cw / ch, 1),
          RenderOptions.clean,
        ),
        (
          'whole room, PS1 look',
          _camera(d, -0.6, -0.55, cw / ch, 1),
          RenderOptions(),
        ),
        for (final (what, x, z, yaw, pitch, dist) in _closeViews[d.name]!)
          (
            '$what, clean',
            _close(d, x, z, yaw, pitch, dist),
            RenderOptions.clean,
          ),
      ];
      for (final (v, (name, cam, look)) in views.indexed) {
        final view = await instantiateRoom(buildRoomModel(d));
        view.cutaway(cam.forward);
        final scene = _scene()..root.add(view.root);
        view.light(scene);
        final x = (v % 2) * cw, y = head + (v ~/ 2) * ch;
        canvas.save();
        canvas.translate(x, y);
        canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cw, ch));
        renderer.paint(
          canvas,
          const ui.Size(cw, ch),
          scene,
          cam,
          look,
          pixelRatio: ratio,
        );
        canvas.restore();
        renderer.clearCache();
        view.dispose();
        _text(canvas, name, x + 8, y + ch - 22);
      }
      final img = await rec.endRecording().toImage(
        (w * ratio).round(),
        (h * ratio).round(),
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      final file =
          '${i + 1}_${d.name.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_')}';
      File('$out/$file.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  });
}
