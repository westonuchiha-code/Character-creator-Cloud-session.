// Sunny Court (the building generator's apartments), drawn with
// engine3d's renderer: the three floor plans, every unit at
// three-quarters (walls on the camera's side cut away, the clean look)
// labelled with its number and who lives there, the laundry room and
// the office bigger, the halls and stairwells; with PROGRESS the new
// apartment objects and the first rooms only.
//
//   flutter test tool/apartments_sheet_test.dart --dart-define=OUT=/some/dir
//   flutter test tool/apartments_sheet_test.dart --dart-define=PROGRESS=true
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _bg = 0xFF2A2638, _ink = 0xFFF4EEDC;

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
            fontFamily: 'Inter',
            fontSize: size,
            fontWeight: bold ? ui.FontWeight.bold : ui.FontWeight.normal,
          ),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(colour)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2000));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    'C:/Windows/Fonts/arialbd.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

Camera _camera(
  RoomDesign d,
  double yaw,
  double pitch,
  double aspect, {
  double zoom = 1,
}) {
  final span = math.max(d.widthM, d.depthM) * 1.0;
  final c = Camera(yaw: yaw, pitch: pitch, fov: 40, near: 0.05);
  final k = math.tan(20 * math.pi / 180);
  final dist = (span / 2 / k / math.min(1.0, aspect) + span * 0.2) * zoom;
  c.position = Vector3(0, d.height * 0.25, 0) - c.forward * dist;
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

/// Room [d] at three-quarters in the box ([x], [y], [w], [h]), labelled.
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
  double zoom = 1,
}) async {
  final cam = _camera(d, yaw, pitch, w / h, zoom: zoom);
  final view = await instantiateRoom(buildRoomModel(d));
  view.cutaway(cam.forward);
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
  _text(c, label, x + 10, y + h - 25, size: 17, bold: true);
}

/// Floor [f]'s plan at ([x], [y]), [s] pixels a cell.
void _plan(ui.Canvas c, RoomBuilding b, int f, double x, double y, double s) {
  const fills = {
    'studio': 0xFF4F9A94,
    'office': 0xFFE0B040,
    'laundry': 0xFF38D8F0,
    'hall': 0xFF8C8A86,
    'stairs': 0xFF8C5CE8,
  };
  _text(
    c,
    f == 1 ? 'Floor 1 (street)' : 'Floor $f',
    x,
    y - 30,
    size: 20,
    bold: true,
  );
  for (final r in b.rooms.where((r) => r.floor == f)) {
    final d = r.design;
    final rect = ui.Rect.fromLTWH(
      x + r.x * s,
      y + r.z * s,
      d.width * s,
      d.depth * s,
    );
    c.drawRect(rect, ui.Paint()..color = ui.Color(fills[r.role]!));
    c.drawRect(
      rect,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const ui.Color(0xFF1E1A2A),
    );
    // Its doors, on the plan.
    for (final o in d.openings) {
      final turned = r.turn == 2;
      final wall = !turned
          ? o.wall
          : switch (o.wall) {
              RoomWall.back => RoomWall.front,
              RoomWall.front => RoomWall.back,
              RoomWall.left => RoomWall.right,
              RoomWall.right => RoomWall.left,
            };
      final along = o.wall.alongX ? d.width : d.depth;
      final at = turned ? along - o.at - o.width : o.at;
      final (lx, lz, w2, h2) = switch (wall) {
        RoomWall.back => (at.toDouble(), -0.25, o.width.toDouble(), 0.5),
        RoomWall.front => (
          at.toDouble(),
          d.depth - 0.25,
          o.width.toDouble(),
          0.5,
        ),
        RoomWall.left => (-0.25, at.toDouble(), 0.5, o.width.toDouble()),
        RoomWall.right => (
          d.width - 0.25,
          at.toDouble(),
          0.5,
          o.width.toDouble(),
        ),
      };
      c.drawRect(
        ui.Rect.fromLTWH(rect.left + lx * s, rect.top + lz * s, w2 * s, h2 * s),
        ui.Paint()
          ..color = ui.Color(
            o.kind == OpeningKind.door ? 0xFFFF5AA8 : 0xFFB8E8F8,
          ),
      );
    }
    if (r.role == 'stairs') {
      final k = d.decks.first;
      final st = k.stairs.first;
      final cells = st.cells(k);
      for (final (cx, cz) in cells) {
        c.drawRect(
          ui.Rect.fromLTWH(
            rect.left + cx * s,
            rect.top + cz * s + s * 0.45,
            s,
            s * 0.1,
          ),
          ui.Paint()..color = const ui.Color(0xFF1E1A2A),
        );
      }
      c.drawRect(
        ui.Rect.fromLTWH(rect.left, rect.top, k.width * s, k.depth * s),
        ui.Paint()..color = const ui.Color(0x40FFFFFF),
      );
    }
    final title = switch (r.role) {
      'studio' => r.unit!,
      'office' => '101 Office',
      'laundry' => '108 Laundry',
      'hall' => 'Hall $f',
      _ => f < b.floors ? 'Stairs: up to ${f + 1}' : 'Stairs (roof shut)',
    };
    _text(
      c,
      title,
      rect.left + 5,
      rect.top + 4,
      size: 15,
      bold: true,
      colour: 0xFF1E1A2A,
    );
    if (r.resident != null) {
      _text(
        c,
        r.resident!,
        rect.left + 5,
        rect.top + 22,
        size: 13,
        colour: 0xFF1E1A2A,
      );
      _text(
        c,
        r.who!,
        rect.left + 5,
        rect.top + 38,
        size: 12,
        colour: 0xFF1E1A2A,
      );
    }
  }
}

Future<void> _write(
  ui.PictureRecorder rec,
  double w,
  double h,
  String path,
) async {
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment(
    'OUT',
    defaultValue: 'C:/Users/Daijoubu Dude/Projects/Sheets/rooms',
  );
  const progress = bool.fromEnvironment('PROGRESS');
  test('apartment sheets', () async {
    await _fonts();
    final b = apartmentBuilding;
    if (progress) {
      // The new objects, then the first floor's rooms.
      final objs = apartmentObjects;
      const ow = 340.0, oh = 300.0, per = 7;
      final rows = (objs.length / per).ceil();
      const rw = 795.0, rh = 600.0;
      final w = ow * per, h = 60 + oh * rows + 50 + rh * 2;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(_bg),
      );
      _text(
        c,
        'Sunny Court apartments, in progress: the new objects',
        16,
        16,
        size: 26,
        bold: true,
      );
      for (final (i, t) in objs.indexed) {
        final x = (i % per) * ow, y = 60 + (i ~/ per) * oh;
        final node = objectNode(t, state: {'on': true, 'open': false});
        final size =
            math.max(math.max(t.w, t.d) * RoomDesign.cell, t.height) * 1.15;
        final cam = Camera(yaw: 0.6, pitch: -0.4, fov: 30, near: 0.02);
        cam.position =
            Vector3(0, t.height / 2, 0) -
            cam.forward * (size / 2 / math.tan(15 * math.pi / 180));
        c.save();
        c.translate(x, y);
        c.clipRect(const ui.Rect.fromLTWH(0, 0, ow, oh));
        _renderer.paint(
          c,
          const ui.Size(ow, oh),
          _scene()..root.add(node),
          cam,
          RenderOptions.clean,
        );
        c.restore();
        _renderer.clearCache();
        _text(c, t.label, x + 10, y + oh - 26, size: 16, bold: true);
      }
      final y0 = 60 + oh * rows + 50;
      _text(c, 'Floor 1, generated', 16, y0 - 38, size: 22, bold: true);
      final first = b.rooms
          .where((r) => r.floor == 1 && r.unit != null)
          .take(6)
          .toList();
      for (final (i, r) in first.indexed) {
        await _room(
          c,
          r.design,
          r.design.name,
          (i % 3) * rw,
          y0 + (i ~/ 3) * rh,
          rw,
          rh,
        );
      }
      await _write(rec, w, h, '$out/apartments_progress.png');
      return;
    }
    const w = 2400.0;
    const planS = 10.0, planH = 330.0;
    const cw = 400.0, chh = 320.0, cols = 6;
    final studios = b.rooms.where((r) => r.role == 'studio').toList();
    final gridRows = (studios.length / cols).ceil();
    const bigH = 820.0, hallH = 260.0, stairH = 420.0;
    final h =
        70 + 40 + planH + 30 + gridRows * chh + 20 + bigH + 20 + hallH + stairH;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(
      c,
      'Sunny Court: 3 floors, 24 units (22 studios, 101 the office, 108 the laundry), a hall and a stairwell a floor',
      16,
      14,
      size: 28,
      bold: true,
    );
    _text(
      c,
      'Odd units on the back of the hall, even ones turned round on the front; pink: doors, pale blue: windows. Every room is its own .room.json; sunny_court.building.json joins them.',
      16,
      52,
      size: 17,
    );
    var y = 70.0 + 40 + 30;
    for (var f = 1; f <= 3; f++) {
      _plan(c, b, f, 20 + (f - 1) * 795, y, planS * 0.105 * 10);
    }
    y += planH;
    for (final (i, r) in studios.indexed) {
      await _room(
        c,
        r.design,
        '${r.unit}  ${r.resident}, ${r.who}',
        (i % cols) * cw,
        y + (i ~/ cols) * chh,
        cw,
        chh,
      );
    }
    y += gridRows * chh + 20;
    for (final (i, key) in ['101', '108'].indexed) {
      final r = b.room(key)!;
      await _room(
        c,
        r.design,
        r.design.name,
        i * w / 2,
        y,
        w / 2,
        bigH,
        pitch: -0.55,
      );
    }
    y += bigH + 20;
    for (var f = 1; f <= 3; f++) {
      final r = b.room('hall$f')!;
      await _room(
        c,
        r.design,
        r.design.name,
        (f - 1) * w / 3,
        y,
        w / 3,
        hallH,
        yaw: 0.3,
        pitch: -0.7,
        zoom: 0.3,
      );
    }
    y += hallH;
    for (var f = 1; f <= 3; f++) {
      final r = b.room('stairs$f')!;
      await _room(
        c,
        r.design,
        r.design.name,
        (f - 1) * w / 3,
        y,
        w / 3,
        stairH,
        yaw: 0.8,
        pitch: -0.45,
      );
    }
    await _write(rec, w, h, '$out/apartments.png');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
