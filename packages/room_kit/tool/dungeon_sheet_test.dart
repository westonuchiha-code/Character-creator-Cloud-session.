// Dungeons, drawn with engine3d's renderer: one sheet a kind
// (dungeon_<kind>.png): its photo finishes, both levels' plans (floor
// cells, ways through, decks and stairs, marked spots) and every room at
// three-quarters (walls on the camera's side cut away, the clean look).
//
//   flutter test tool/dungeon_sheet_test.dart --dart-define=OUT=/some/dir
//   flutter test tool/dungeon_sheet_test.dart --dart-define=KIND=cave
//   (KIND=objects: the dungeon dressing, dungeon_objects.png)
//   (SEED=7: the fresh dungeon each kind makes from that number,
//   dungeon_<kind>_7.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _bg = 0xFF2A2638, _ink = 0xFFF4EEDC, _dark = 0xFF1E1A2A;

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 14,
  int colour = _ink,
  bool bold = false,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            fontFamily: 'Sheet',
            fontSize: size,
            fontWeight: bold ? ui.FontWeight.bold : ui.FontWeight.normal,
          ),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(colour)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2400));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Sheet');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    'C:/Windows/Fonts/arialbd.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

Camera _camera(RoomDesign d, double yaw, double pitch, double aspect) {
  final span = math.max(d.widthM, d.depthM);
  final c = Camera(yaw: yaw, pitch: pitch, fov: 40, near: 0.05);
  final k = math.tan(20 * math.pi / 180);
  final dist = span / 2 / k / math.min(1.0, aspect) + span * 0.2;
  c.position = Vector3(0, d.height * 0.25, 0) - c.forward * dist;
  return c;
}

/// Where a person coming in stands: on the room's start mark or else
/// its first exit (just inside a way through), at eye height on what is
/// under it (the floor or a ledge), looking into the room, a little
/// up. (No marks: by the front wall, looking at the back.)
Camera _insideCamera(RoomDesign d) {
  final m =
      d.marks.where((m) => m.kind == MarkKind.start).firstOrNull ??
      d.marks.where((m) => m.kind == MarkKind.exit).firstOrNull;
  if (m == null) {
    final c = Camera(yaw: 0, pitch: 0.15, fov: 70, near: 0.05);
    c.position = Vector3(0.3, 1.5, d.depthM / 2 - 1.2);
    return c;
  }
  // (An exit faces out: in is the other way; a start faces in.)
  final inward = m.kind == MarkKind.start ? m.facing : m.facing + 180;
  final a = inward * math.pi / 180;
  final cx = ((m.x + d.widthM / 2) / RoomDesign.cell).floor();
  final cz = ((m.z + d.depthM / 2) / RoomDesign.cell).floor();
  final floor = d.deckAt(cx, cz)?.height ?? 0;
  final c = Camera(yaw: a + math.pi, pitch: 0.12, fov: 70, near: 0.05);
  // (Stepped back toward the way in, its eye at 1.6 m.)
  c.position = Vector3(
    m.x - math.sin(a) * 0.4,
    floor + 1.6,
    m.z - math.cos(a) * 0.4,
  );
  return c;
}

Scene _scene() => Scene(
  sky: _bg,
  ambient: 0xFF6A6C74,
  sunDirection: Vector3(-0.3, -1, -0.5),
  sunColor: 0xFFE8E2D6,
  fogNear: 60,
  fogFar: 90,
);

final _renderer = Renderer();

Future<void> _room(
  ui.Canvas c,
  RoomDesign d,
  String label,
  double x,
  double y,
  double w,
  double h, {
  double yaw = 0.75,
  double pitch = -0.62,
  bool inside = false,
}) async {
  final cam = inside ? _insideCamera(d) : _camera(d, yaw, pitch, w / h);
  final view = await instantiateRoom(buildRoomModel(d));
  if (!inside) view.cutaway(cam.forward);
  final scene = _scene()..root.add(view.root);
  view.light(scene);
  c.save();
  c.translate(x, y);
  c.clipRect(ui.Rect.fromLTWH(0, 0, w, h));
  _renderer.paint(c, ui.Size(w, h), scene, cam, RenderOptions.clean);
  c.restore();
  _renderer.clearCache();
  view.dispose();
  c.drawRect(
    ui.Rect.fromLTWH(x, y + h - 30, w, 30),
    ui.Paint()..color = const ui.Color(0xC01E1A2A),
  );
  _text(c, label, x + 10, y + h - 26, size: 17, bold: true);
}

const _markColour = {
  MarkKind.start: 0xFF5CE070,
  MarkKind.exit: 0xFFFF5AA8,
  MarkKind.npc: 0xFFF0D040,
  MarkKind.chest: 0xFFFF9030,
};

/// Level [f]'s plan at ([x], [y]), [s] pixels a cell.
void _plan(ui.Canvas c, RoomBuilding b, int f, double x, double y, double s) {
  final rooms = b.rooms.where((r) => r.floor == f).toList();
  final x0 = rooms.map((r) => r.x).reduce(math.min);
  final z0 = rooms.map((r) => r.z).reduce(math.min);
  for (final r in rooms) {
    final d = r.design;
    final ox = x + (r.x - x0) * s, oy = y + (r.z - z0) * s;
    final fill = ui.Paint()
      ..color = ui.Color(roomFinish(d.floor, FinishUse.floor).colour);
    for (var cz = 0; cz < d.depth; cz++) {
      for (var cx = 0; cx < d.width; cx++) {
        if (!d.isFloor(cx, cz)) continue;
        c.drawRect(
          ui.Rect.fromLTWH(ox + cx * s, oy + cz * s, s + 0.5, s + 0.5),
          fill,
        );
      }
    }
    for (final k in d.decks) {
      c.drawRect(
        ui.Rect.fromLTWH(ox + k.x * s, oy + k.z * s, k.width * s, k.depth * s),
        ui.Paint()..color = const ui.Color(0x60FFFFFF),
      );
      for (final st in k.stairs) {
        for (final (cx, cz) in st.cells(k)) {
          c.drawRect(
            ui.Rect.fromLTWH(ox + cx * s, oy + cz * s + s * 0.4, s, s * 0.2),
            ui.Paint()..color = const ui.Color(_dark),
          );
        }
      }
    }
    for (final o in d.openings) {
      final l = d.lineOf(o).toDouble();
      final (lx, lz, w2, h2) = switch (o.wall) {
        RoomWall.back ||
        RoomWall.front => (o.at.toDouble(), l - 0.3, o.width.toDouble(), 0.6),
        _ => (l - 0.3, o.at.toDouble(), 0.6, o.width.toDouble()),
      };
      c.drawRect(
        ui.Rect.fromLTWH(ox + lx * s, oy + lz * s, w2 * s, h2 * s),
        ui.Paint()..color = ui.Color(o.passage ? 0xFF38D8F0 : 0xFFFF5AA8),
      );
    }
    for (final m in d.marks) {
      final px = ox + (m.x + d.widthM / 2) / RoomDesign.cell * s;
      final py = oy + (m.z + d.depthM / 2) / RoomDesign.cell * s;
      c.drawCircle(
        ui.Offset(px, py),
        s * 0.7,
        ui.Paint()..color = ui.Color(_markColour[m.kind]!),
      );
      final a = m.facing * math.pi / 180;
      c.drawLine(
        ui.Offset(px, py),
        ui.Offset(px + math.sin(a) * s * 1.6, py + math.cos(a) * s * 1.6),
        ui.Paint()
          ..color = ui.Color(_markColour[m.kind]!)
          ..strokeWidth = 2,
      );
    }
    _text(
      c,
      d.name.split(': ').last,
      ox + 6,
      oy + 6,
      size: 14,
      bold: true,
      colour: _dark,
    );
  }
}

/// A finish's texture as a swatch at ([x], [y]), [size] square.
Future<void> _swatch(
  ui.Canvas c,
  RoomFinish f,
  double x,
  double y,
  double size,
) async {
  final px = f.pixels();
  final n = f.size;
  final bytes = Uint8List(n * n * 4);
  for (var i = 0; i < n * n; i++) {
    final v = px[i];
    bytes[i * 4] = (v >> 16) & 0xFF;
    bytes[i * 4 + 1] = (v >> 8) & 0xFF;
    bytes[i * 4 + 2] = v & 0xFF;
    bytes[i * 4 + 3] = 0xFF;
  }
  final buf = await ui.ImmutableBuffer.fromUint8List(bytes);
  final desc = ui.ImageDescriptor.raw(
    buf,
    width: n,
    height: n,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await desc.instantiateCodec();
  final img = (await codec.getNextFrame()).image;
  c.drawImageRect(
    img,
    ui.Rect.fromLTWH(0, 0, n.toDouble(), n.toDouble()),
    ui.Rect.fromLTWH(x, y, size, size),
    ui.Paint()..filterQuality = ui.FilterQuality.none,
  );
  final uses = [for (final u in f.uses) u.name].join(', ');
  _text(c, f.label, x, y + size + 4, size: 15, bold: true);
  _text(c, uses, x, y + size + 24, size: 13);
}

int _triangles(Node n) {
  var t = n.mesh?.triangleCount ?? 0;
  for (final c in n.children) {
    t += _triangles(c);
  }
  return t;
}

/// The dungeon dressing, each from the front and from behind.
Future<void> _objects(String out) async {
  const cell = 400.0, cols = 6, head = 30.0;
  final types = dungeonObjects;
  final rows = (types.length * 2 / cols).ceil();
  final w = cell * cols, h = (cell + head) * rows;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(_bg),
  );
  for (final (i, t) in types.indexed) {
    for (final (j, yaw) in [0.55, 3.7].indexed) {
      final k = i * 2 + j;
      final x = (k % cols) * cell, y = (k ~/ cols) * (cell + head);
      final n = objectNode(t);
      final b = visibleBounds(n)!;
      final scene = _scene()..root.add(n);
      final cam = flushCamera(b, yaw, -0.32);
      c.save();
      c.translate(x, y + head);
      c.clipRect(const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4));
      _renderer.paint(
        c,
        const ui.Size(cell - 4, cell - 4),
        scene,
        cam,
        RenderOptions.clean,
      );
      c.restore();
      _renderer.clearCache();
      if (j == 0) {
        _text(
          c,
          '${t.label} (${t.id}) ${_triangles(n)} tris, '
          '${(b[4] - b[1]).toStringAsFixed(1)} m',
          x + 6,
          y + 4,
          size: 16,
          bold: true,
        );
      }
    }
  }
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/dungeon_objects.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'sheets');
  const only = String.fromEnvironment('KIND');
  const seed = int.fromEnvironment('SEED');
  if (only.isEmpty || only == 'objects') {
    test('dungeon sheet: objects', () async {
      await _fonts();
      await _objects(out);
    });
  }
  for (final kind in dungeonKinds) {
    if (only.isNotEmpty && only != kind) continue;
    test('dungeon sheet: $kind', () async {
      await _fonts();
      final b = seed == 0 ? dungeonOf(kind) : generateDungeon(kind, seed: seed);
      const w = 2400.0, sw = 150.0, cellS = 9.0, rw = 800.0, rh = 560.0;
      final finishes = [
        for (final id in dungeonKindFinishes[kind]!)
          dungeonFinishes.firstWhere((f) => f.id == id),
      ];
      final levels = b.floors;
      final rows = (b.rooms.length / 3).ceil();
      const planH = 480.0;
      final h = 90 + sw + 70 + 40 + planH + (rows + 1) * rh + 20;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(_bg),
      );
      final count = b.down
          ? 'counted down from the way in'
          : 'floor 1 the ground';
      _text(
        c,
        '${b.name}: $kind, ${b.rooms.length} rooms on $levels levels ($count)',
        16,
        14,
        size: 28,
        bold: true,
      );
      _text(
        c,
        'Plans: cyan = open passage, pink = door, pale = ledge with its stairs; dots = marks (green start, pink exit, yellow person, orange chest), line = facing. '
        'Every room is its own .room.json; the .building.json joins them.',
        16,
        54,
        size: 16,
      );
      var x = 16.0;
      for (final f in finishes) {
        await _swatch(c, f, x, 90, sw);
        x += sw + 40;
      }
      var y = 90 + sw + 70 + 40;
      for (var f = 1; f <= levels; f++) {
        final px = 20 + (f - 1) * w / levels;
        _text(
          c,
          'Level $f${f == 1 && b.down ? ' (the way in)' : ''}',
          px,
          y - 34,
          size: 20,
          bold: true,
        );
        _plan(c, b, f, px, y, cellS);
      }
      y += planH;
      for (final (i, r) in b.rooms.indexed) {
        await _room(
          c,
          r.design,
          'Level ${r.floor}: ${r.design.name.split(': ').last}',
          (i % 3) * rw,
          y + (i ~/ 3) * rh,
          rw,
          rh,
          yaw: r.design.decks.isEmpty ? 0.75 : 0.95,
          pitch: r.design.decks.isEmpty ? -0.62 : -0.5,
        );
      }
      // (A row from inside: walls and ceiling as someone there sees them.)
      final iy = y + rows * rh;
      final picks = {1, b.rooms.length - 2, b.rooms.length - 1}.toList();
      for (final (i, ri) in picks.indexed) {
        final r = b.rooms[ri];
        await _room(
          c,
          r.design,
          'Inside: ${r.design.name.split(': ').last}',
          i * rw,
          iy,
          rw,
          rh,
          inside: true,
        );
      }
      final img = await rec.endRecording().toImage(w.round(), h.round());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/dungeon_$kind${seed == 0 ? '' : '_$seed'}.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
