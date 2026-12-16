// The bakery for review: a row per model, a crop of its reference
// photo, three views, then its colourways (bakery_sheet.png); and
// arrangements in a basket, on a tray and on the rack
// (bakery_arrangements.png). The photos are read from REFS (never
// committed).
//
//   flutter test tool/bakery_sheet_test.dart \
//     --dart-define=OUT=../../review/bakery --dart-define=REFS=../../review/refs/bakery
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/bakery');
const refs = String.fromEnvironment('REFS');

/// Each model's photo (the start of its file name) and the part of it
/// that shows the model (left, top, right, bottom, as fractions).
const _crops = <String, (String, double, double, double, double)>{
  'bkCurryBread': ('bf556f50', 0.0, 0.55, 0.5, 1.0),
  'bkSausageDanish': ('866c7276', 0.15, 0.45, 0.55, 1.0),
  'bkCheeseBun': ('866c7276', 0.33, 0.55, 0.62, 0.95),
  'bkAnpan': ('866c7276', 0.36, 0.38, 0.56, 0.62),
  'bkCreamPan': ('92720e7c', 0.0, 0.6, 0.3, 1.0),
  'bkMelonPan': ('bf556f50', 0.25, 0.05, 0.65, 0.4),
  'bkBrioche': ('d89ad5ec', 0.1, 0.3, 0.6, 0.8),
  'bkSugarRoll': ('866c7276', 0.55, 0.6, 0.8, 0.95),
  'bkFlourBun': ('bf556f50', 0.0, 0.35, 0.3, 0.6),
  'bkButterRoll': ('bf556f50', 0.75, 0.2, 1.0, 0.55),
  'bkScone': ('5ccd3fd0', 0.0, 0.55, 0.2, 1.0),
  'bkCroissant': ('d0f1478d', 0.25, 0.3, 0.55, 0.7),
  'bkTwinCroissant': ('51a22565', 0.27, 0.4, 0.68, 0.85),
  'bkTwist': ('d0f1478d', 0.0, 0.4, 0.35, 1.0),
  'bkCustardDanish': ('92720e7c', 0.3, 0.25, 0.75, 0.65),
  'bkKouignAmann': ('92720e7c', 0.2, 0.45, 0.6, 0.8),
  'bkPoundCake': ('51a22565', 0.15, 0.1, 0.48, 0.45),
  'bkCitrusLoaf': ('51a22565', 0.0, 0.2, 0.28, 0.6),
  'bkCrepeSlice': ('bd6451d2', 0.0, 0.4, 0.7, 1.0),
  'bkFruitSando': ('5ccd3fd0', 0.15, 0.55, 0.95, 1.0),
  'bkButterBun': ('5ccd3fd0', 0.2, 0.05, 0.6, 0.4),
  'bkBasket': ('d89ad5ec', 0.0, 0.25, 1.0, 1.0),
  'bkTray': ('866c7276', 0.1, 0.3, 0.9, 1.0),
  'bkRack': ('92720e7c', 0.35, 0.5, 1.0, 0.95),
  'bkPriceTag': ('92720e7c', 0.4, 0.7, 0.8, 1.0),
};

final _photos = <String, ui.Image>{};

Future<ui.Image?> _photo(String start) async {
  if (_photos[start] case final p?) return p;
  if (refs.isEmpty || !Directory(refs).existsSync()) return null;
  for (final f in Directory(refs).listSync().whereType<File>()) {
    if (f.uri.pathSegments.last.startsWith(start)) {
      final codec = await ui.instantiateImageCodec(f.readAsBytesSync());
      return _photos[start] = (await codec.getNextFrame()).image;
    }
  }
  return null;
}

const _bg = ui.Color(0xFF3A3448);

void _draw(
  ui.Canvas canvas,
  double x,
  double y,
  double cell,
  Node n,
  double yaw,
  double pitch,
) {
  final scene = Scene(
    sky: 0xFF2E2A3A,
    ambient: 0xFF8A8494,
    sunDirection: Vector3(-0.3, -1, -0.5),
    sunColor: 0xFFE8E2D6,
    fogNear: 60,
    fogFar: 90,
  )..root.add(n);
  final cam = flushCamera(visibleBounds(n)!, yaw, pitch);
  canvas.save();
  canvas.translate(x, y);
  canvas.clipRect(ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4));
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4),
    ui.Paint()..color = _bg,
  );
  Renderer().paint(
    canvas,
    ui.Size(cell - 4, cell - 4),
    scene,
    cam,
    const RenderOptions(wobble: false),
  );
  canvas.restore();
}

Future<void> _save(ui.PictureRecorder rec, int w, int h, String name) async {
  final img = await rec.endRecording().toImage(w, h);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(out).createSync(recursive: true);
  File('$out/$name').writeAsBytesSync(Uint8List.sublistView(png!));
}

/// [id] placed at ([x], [y], [z]) turned [yaw].
Node _at(
  String id,
  double x,
  double y,
  double z, [
  double yaw = 0,
  String? way,
]) {
  final n = objectNode(roomObjectType(id)!, colourway: way);
  n.position = Vector3(x, y, z);
  n.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
  return n;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('bakery sheet', () async {
    const cell = 200.0, cols = 8;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (row, t) in bakeryObjects.indexed) {
      final y = row * cell;
      canvas.drawRect(
        ui.Rect.fromLTWH(0, y, cell - 4, cell - 4),
        ui.Paint()..color = _bg,
      );
      if (_crops[t.id] case (final f, final l, final tp, final r, final b)) {
        final img = await _photo(f);
        if (img != null) {
          final src = ui.Rect.fromLTRB(
            l * img.width,
            tp * img.height,
            r * img.width,
            b * img.height,
          );
          final s = math.min((cell - 4) / src.width, (cell - 4) / src.height);
          final dw = src.width * s, dh = src.height * s;
          canvas.drawImageRect(
            img,
            src,
            ui.Rect.fromLTWH(
              (cell - 4 - dw) / 2,
              y + (cell - 4 - dh) / 2,
              dw,
              dh,
            ),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
        }
      }
      final ways = colourwaysOf(t);
      final views = [
        (null, 0.5, -0.4),
        (null, -2.3, -0.3),
        (null, 0.2, -1.2),
        for (final w in ways.skip(1)) (w.id, 0.5, -0.45),
      ];
      for (final (i, (way, yaw, pitch)) in views.indexed) {
        _draw(
          canvas,
          (i + 1) * cell,
          y,
          cell,
          objectNode(t, colourway: way),
          yaw,
          pitch,
        );
      }
    }
    await _save(
      rec,
      (cell * cols).round(),
      (cell * bakeryObjects.length).round(),
      'bakery_sheet.png',
    );
  });

  test('bakery arrangements', () async {
    const cell = 400.0;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final scenes = <Node>[];
    // Brioche buns in the basket, on its paper.
    final basket = Node()..add(_at('bkBasket', 0, 0, 0));
    for (final (i, (x, z)) in [
      (-0.1, -0.05),
      (0.0, -0.05),
      (0.1, -0.05),
      (-0.1, 0.05),
      (0.0, 0.05),
      (0.1, 0.05),
    ].indexed) {
      basket.add(_at('bkBrioche', x, 0.014, z, i * 0.9));
    }
    scenes.add(basket);
    // Melon pans in the basket, plain and matcha.
    final melons = Node()..add(_at('bkBasket', 0, 0, 0));
    for (final (i, (x, z)) in [
      (-0.1, -0.05),
      (0.0, -0.05),
      (0.1, -0.05),
      (-0.05, 0.05),
      (0.05, 0.05),
    ].indexed) {
      melons.add(
        _at('bkMelonPan', x, 0.014, z, i * 0.7, i.isEven ? null : 'matcha'),
      );
    }
    scenes.add(melons);
    // A tray of buns and pastries on the liner.
    final tray = Node()..add(_at('bkTray', 0, 0, 0));
    tray
      ..add(_at('bkSausageDanish', -0.085, 0.008, -0.05, 0.2))
      ..add(_at('bkAnpan', 0.0, 0.008, -0.055))
      ..add(_at('bkCheeseBun', 0.09, 0.008, -0.05))
      ..add(_at('bkSugarRoll', -0.08, 0.008, 0.05, -0.2))
      ..add(_at('bkCustardDanish', 0.01, 0.008, 0.055))
      ..add(_at('bkCurryBread', 0.095, 0.008, 0.055, 1.2));
    scenes.add(tray);
    // The rack: croissants, kouign-amann, twin croissant, a price card.
    final rack = Node()..add(_at('bkRack', 0, 0, 0));
    rack
      ..add(_at('bkCroissant', -0.11, 0.0225, -0.07))
      ..add(_at('bkCroissant', -0.11, 0.0225, 0.05, 0.3))
      ..add(_at('bkKouignAmann', 0.02, 0.0225, -0.07))
      ..add(_at('bkKouignAmann', 0.02, 0.0225, 0.05))
      ..add(_at('bkTwinCroissant', 0.13, 0.0225, 0.0, 1.4))
      ..add(_at('bkPriceTag', 0.0, 0.0, 0.2));
    scenes.add(rack);
    // A row of crepe slices in their flavours, sandos and a citrus loaf.
    final row = Node();
    for (final (i, w) in [
      null,
      'chocolate',
      'matcha',
      'mango',
      'ube',
    ].indexed) {
      row.add(_at('bkCrepeSlice', -0.2 + i * 0.07, 0, 0, math.pi, w));
    }
    row
      ..add(_at('bkFruitSando', -0.12, 0, 0.13, 0))
      ..add(_at('bkFruitSando', 0.0, 0, 0.13, 0, 'strawberry'))
      ..add(_at('bkButterBun', 0.12, 0, 0.13))
      ..add(_at('bkCitrusLoaf', 0.22, 0, 0.13));
    scenes.add(row);
    for (final (i, n) in scenes.indexed) {
      _draw(canvas, (i % 3) * cell, (i ~/ 3) * cell, cell, n, 0.4, -0.6);
    }
    await _save(
      rec,
      (cell * 3).round(),
      (cell * 2).round(),
      'bakery_arrangements.png',
    );
  });
}
