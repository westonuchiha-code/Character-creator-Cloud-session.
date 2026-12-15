// An example outdoor area (a small park with a car park) using the
// outdoor ground (ground.dart): patches of asphalt, dirt, meadow, sand
// and paving, a raised terrace with a slope up to it, a low step, a sunk
// sand pit and two paths, dressed with existing objects. One sheet: the
// whole area from two sides (clean, and the PS1 look) and two closer
// views (clean), with its triangle count.
//
// A second sheet, ground_before_after.png: two big fields (60 x 60 m:
// meadow, dirt, sand and gravel; grass, asphalt, paving and concrete)
// with the ground's tile repeating plainly (before) and in its varied
// sheets (after, ground_variety.dart), from above and from eye height.
//
//   flutter test tool/outdoor_sheet_test.dart --dart-define=OUT=/some/dir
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
  c.position = Vector3(0, 0.5, 0) - c.forward * dist;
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

/// The example park.
RoomDesign outdoorExample() {
  var d = const RoomDesign(
    name: 'Park and car park',
    width: 60,
    depth: 48,
    floor: 'grass',
    walls: 'hedge',
    outdoor: true,
    fence: 1.0,
    openings: [
      RoomOpening(
        id: 'gate1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 25,
        width: 4,
      ),
    ],
    areas: [
      GroundArea(
        id: 'car',
        x: 0,
        z: 0,
        width: 20,
        depth: 14,
        ground: 'asphalt',
      ),
      GroundArea(
        id: 'ramp',
        x: 26,
        z: 5,
        width: 8,
        depth: 8,
        ground: 'phDirt',
        slope: RoomWall.right,
        rise: 0.75,
      ),
      GroundArea(
        id: 'terrace',
        x: 34,
        z: 2,
        width: 24,
        depth: 14,
        ground: 'phDirt',
        height: 0.75,
      ),
      GroundArea(
        id: 'meadow',
        x: 36,
        z: 28,
        width: 22,
        depth: 16,
        ground: 'phMeadow',
        height: 0.25,
      ),
      GroundArea(
        id: 'pit',
        x: 6,
        z: 28,
        width: 12,
        depth: 10,
        ground: 'phSand',
        height: -0.5,
      ),
      GroundArea(
        id: 'plaza',
        x: 22,
        z: 22,
        width: 10,
        depth: 10,
        ground: 'paving',
      ),
    ],
    paths: [
      RoomPath(
        id: 'walk',
        points: [(1, 20), (18, 20), (25, 9), (33, 9), (46, 9), (52, 13)],
        ground: 'phGravel',
      ),
      RoomPath(
        id: 'gateway',
        points: [(27, 31), (27, 47)],
        ground: 'paving',
        width: 4,
      ),
    ],
  );
  for (final (type, x, z, turn) in const [
    ('crate', 16, 2, 0),
    ('crate', 17, 2, 0),
    ('bench', 23, 23, 0),
    ('bench', 29, 23, 0),
    ('plant', 22, 22, 0),
    ('plant', 31, 31, 0),
    ('table', 42, 5, 0),
    ('chair', 41, 5, 1),
    ('chair', 45, 5, 3),
    ('bench', 50, 3, 0),
    ('crate', 56, 14, 0),
    ('bench', 44, 34, 2),
    ('smallPlant', 40, 30, 0),
    ('ktTable', 50, 36, 0),
    ('ktSchoolChair', 49, 36, 1),
  ]) {
    final (next, why) = placeObject(d, type, x, z, turn);
    if (next == null) {
      // ignore: avoid_print
      print('$type at $x,$z: $why');
      continue;
    }
    d = next;
  }
  return d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/outdoor');
  test('outdoor sheet', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cw = 640.0, ch = 480.0, ratio = 2.0, head = 40.0;
    final renderer = Renderer();
    final d = outdoorExample();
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
    var ground = 0;
    for (final p in buildRoomModel(d).root.all) {
      if (p.name == 'floor' ||
          p.name.startsWith('ground_') ||
          p.name.startsWith('path_')) {
        ground += p.mesh?.triangleCount ?? 0;
      }
    }
    _text(
      canvas,
      '${d.name}, ${d.widthM.round()} x ${d.depthM.round()} m: '
      '${d.objects.length} things, $tris triangles, the ground $ground '
      '(room budget 3000)',
      12,
      10,
      size: 18,
    );
    final views = [
      ('whole, clean', _camera(d, 0.6, -0.6, cw / ch, 1), RenderOptions.clean),
      // (The PS1 look draws 40 m out: from nearer, the far side fogged.)
      ('PS1 look', _camera(d, -0.7, -0.6, cw / ch, 1.7), RenderOptions()),
      (
        'the slope up to the terrace, clean',
        _close(d, 34, 10, -0.5, -0.32, 9),
        RenderOptions.clean,
      ),
      (
        'the sand pit, the plaza and the low step, clean',
        _close(d, 22, 33, 0.35, -0.42, 12),
        RenderOptions.clean,
      ),
    ];
    for (final (v, (name, cam, look)) in views.indexed) {
      final view = await instantiateRoom(buildRoomModel(d));
      view.cutaway(cam.forward);
      final (near, far) = roomFogRange(d);
      final scene = Scene(
        sky: d.sky,
        ambient: 0xFF6A6C74,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: 0xFFE8E2D6,
        fogNear: near,
        fogFar: far,
      )..root.add(view.root);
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
    File('$out/park.png').writeAsBytesSync(png!.buffer.asUint8List());
  });

  test('ground before and after', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cw = 640.0, ch = 400.0, ratio = 2.0, head = 40.0;
    RoomDesign field(String name, List<String> grounds) => RoomDesign(
      name: name,
      width: 120,
      depth: 120,
      floor: grounds[0],
      outdoor: true,
      areas: [
        for (final (i, g) in grounds.indexed.skip(1))
          GroundArea(
            id: 'a$i',
            x: i == 2 ? 0 : 60,
            z: i == 1 ? 0 : 60,
            width: 60,
            depth: 60,
            ground: g,
          ),
      ],
    );
    final loose = field('Meadow, dirt, sand, gravel', [
      'phMeadow',
      'phDirt',
      'phSand',
      'phGravel',
    ]);
    final made = field('Grass, asphalt, paving, concrete', [
      'grass',
      'asphalt',
      'paving',
      'concrete',
    ]);
    Camera eye(RoomDesign d, double x, double z, double yaw) {
      final c = Camera(yaw: yaw, pitch: -0.05, fov: 60, near: 0.05);
      final (cx, cz) = d.cellCentre(x, z);
      c.position = Vector3(cx, 1.6, cz);
      return c;
    }

    final rows = [
      ('from above', loose, _camera(loose, 0.5, -0.9, cw / ch, 1.6)),
      ('at eye height, across the meadow', loose, eye(loose, 2, 2, -2.36)),
      ('at eye height, across the sand', loose, eye(loose, 2, 117, -0.79)),
      ('from above', made, _camera(made, 0.5, -0.9, cw / ch, 1.6)),
      ('at eye height, across the grass', made, eye(made, 2, 2, -2.36)),
    ];
    final renderer = Renderer();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final w = cw * 2, h = head + ch * rows.length;
    canvas.scale(ratio);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(
      canvas,
      'Ground over 60 x 60 m: before (one tile repeating) | after '
      '(varied sheets, repeat every ~${groundSheetMetres.round()} m)',
      12,
      10,
      size: 18,
    );
    for (final (r, (name, d, cam)) in rows.indexed) {
      for (final after in [false, true]) {
        groundVariety = after;
        final view = await instantiateRoom(buildRoomModel(d));
        final scene = Scene(
          sky: d.sky,
          ambient: 0xFF6A6C74,
          sunDirection: Vector3(-0.3, -1, -0.5),
          sunColor: 0xFFE8E2D6,
          fogNear: 200,
          fogFar: 400,
        )..root.add(view.root);
        view.light(scene);
        final x = after ? cw : 0.0, y = head + r * ch;
        canvas.save();
        canvas.translate(x, y);
        canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
        renderer.paint(
          canvas,
          const ui.Size(cw, ch),
          scene,
          cam,
          RenderOptions.clean,
          pixelRatio: ratio,
        );
        canvas.restore();
        renderer.clearCache();
        view.dispose();
        _text(
          canvas,
          '${after ? 'after' : 'before'}: ${d.name}, $name',
          x + 8,
          y + ch - 24,
        );
      }
    }
    groundVariety = true;
    final img = await rec.endRecording().toImage(
      (w * ratio).round(),
      (h * ratio).round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/ground_before_after.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  });
}
