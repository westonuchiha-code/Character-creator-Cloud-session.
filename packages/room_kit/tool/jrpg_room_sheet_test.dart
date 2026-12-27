// The rooms from the JRPG pictures (jrpg_rooms.dart), each on a sheet of its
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
import 'package:lighting_kit/lighting_kit.dart';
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
      'Bunker bar': [
        ('the counter', 7, 3, 0.2, -0.4, 4.2),
        ('the tables, from a game camera', 6, 7, 0.75, -0.62, 5.5),
      ],
      'Inn': [
        ('the beds and the table', 6, 3, 0.25, -0.45, 5),
        ('the lounge, from a game camera', 5, 8, 0.6, -0.62, 5.5),
      ],
      'Travel shop': [
        ('the counter', 8, 8, 0.2, -0.45, 5),
        ('the shelves, from a game camera', 11, 7, -0.8, -0.62, 6),
      ],
      'Vehicle workshop': [
        ('the back and its tools', 18, 6, 0.2, -0.4, 9),
        ('the bays, from a game camera', 18, 24, 0.0, -0.75, 14),
      ],
      'Clinic': [
        ('the beds', 4, 3, 0.25, -0.45, 4),
        ('the desk, from a game camera', 8, 6, -0.6, -0.62, 5),
      ],
      'Underground lab': [
        ('the chamber', 10, 6, 0.35, -0.3, 6),
        ('the lab, from a game camera', 10, 9, 0.6, -0.62, 9),
      ],
      'Town square': [
        ('the fountain', 20, 15, 0.3, -0.4, 9),
        ('the square, from a game camera', 20, 16, 0.0, -0.7, 14),
      ],
      'Railway yard': [
        ('the station', 20, 10, 0.35, -0.25, 9),
        ('the yard, from a game camera', 26, 15, 0.3, -0.6, 16),
      ],
      'Windmill farm': [
        ('the windmill', 22, 10, 0.25, -0.2, 12),
        ('the farm, from a game camera', 22, 14, 0.0, -0.7, 15),
      ],
      'Market village': [
        ('the stalls', 21, 14, 0.25, -0.18, 9),
        ('the village, from a game camera', 22, 16, 0.0, -0.7, 15),
      ],
      'Graveyard': [
        ('the far end', 18, 6, 0.2, -0.4, 8),
        ('the path, from a game camera', 18, 16, 0.0, -0.6, 10),
      ],
      'Roadside camp': [
        ('the fire', 19, 15, 0.3, -0.4, 8),
        ('the camp, from a game camera', 20, 14, 0.0, -0.7, 14),
      ],
      'Desert ruins': [
        ('the ruin', 22, 16, 0.3, -0.4, 10),
        ('the ruins, from a game camera', 24, 18, 0.0, -0.7, 16),
      ],
      'Farmhouse kitchen': [
        ('the table', 7, 5, 0.5, -0.4, 5),
        ('the kitchen, from a game camera', 7, 5, -0.5, -0.65, 7),
      ],
      'Reception room': [
        ('the doors', 9, 5, 0.3, -0.35, 7),
        ('the room, from a game camera', 11, 8, 0.4, -0.62, 10),
      ],
      'Loading yard': [
        ('the bay', 28, 14, 0.35, -0.3, 11),
        ('the yard, from a game camera', 25, 18, 0.3, -0.6, 17),
      ],
      'Dockside': [
        ('the water', 8, 12, 0.9, -0.3, 11),
        ('the dock, from a game camera', 26, 20, 0.35, -0.6, 19),
      ],
      'Palace hall': [
        ('the throne', 8, 5, 0.15, -0.3, 6),
        ('the hall, from a game camera', 8, 13, 0.5, -0.62, 9),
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
  const out = String.fromEnvironment('OUT', defaultValue: 'build/jrpg_rooms');
  const only = int.fromEnvironment('ROOM', defaultValue: -1);
  test('JRPG room sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cw = 640.0, ch = 480.0, ratio = 2.0, head = 40.0;
    final renderer = Renderer();
    for (final (i, made) in jrpgRooms.indexed) {
      if (only >= 0 && i != only) continue;
      // (NIGHT=true: as it loads at night, its lights on.)
      final d = const bool.fromEnvironment('NIGHT')
          ? withTimeOfDay(made, DayTime.night, lightsOn: true)
          : made;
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
      // (Outdoors, seen as far as the Room Creator does, under the
      // place's own sky.)
      final (near, far) = roomFogRange(d);
      for (final (v, (name, cam, own)) in views.indexed) {
        final look = !d.outdoor || own.drawDistance >= far
            ? own
            : own.copyWith(drawDistance: far);
        final view = await instantiateRoom(buildRoomModel(d));
        view.cutaway(cam.forward);
        if (d.outdoor) view.skyAt(cam.position, look.drawDistance);
        final scene =
            (d.outdoor
                  ? Scene(
                      sky: d.sky,
                      ambient: outdoorLight(d).$1,
                      sunDirection: roomSunDirection,
                      sunColor: outdoorLight(d).$2,
                      fogNear: near,
                      fogFar: far,
                    )
                  : _scene())
              ..root.add(view.root);
        view.light(scene);
        // (In the look the room names, as the Room Creator shows it.)
        if (d.lighting case final id?) {
          final at = Vector3(0, 1.1, 0);
          LookPreview(scene).show(
            lightingLookById(id)!,
            subject: LightSubject(at, 1.1),
            cameraTurn: turnOf(cam.position, at),
            lamps: view.lights,
            ground: scene.root,
          );
        }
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
