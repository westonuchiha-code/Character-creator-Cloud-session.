// The lighters and CDs for review: a row per object, from the front-left
// and from above-right, its second design (the swap) from the front and
// from behind, then its colourways; one sheet (lighters.png).
//
//   flutter test tool/lighter_sheet_test.dart --dart-define=OUT=../../review
//   (ONLY=ltFlipLit,ltArc: just those, into lighter_only.png)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/lighters');
const only = String.fromEnvironment('ONLY');

Future<void> _sheet(List<RoomObjectType> types, String name) async {
  const cell = 220.0;
  final r = Renderer();
  const cols = 8;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  final label = ui.Paint()..color = const ui.Color(0xFF3A3448);
  for (final (row, t) in types.indexed) {
    final ways = colourwaysOf(t);
    final views = [
      ('original', 0.5, -0.35, false),
      ('original', -0.7, -0.65, false),
      ('original', 0.35, -0.5, true),
      ('original', 3.5, -0.45, true),
      for (final w in ways.skip(1)) (w.id, 0.35, -0.4, false),
    ];
    for (final (i, (way, yaw, pitch, alt)) in views.indexed) {
      final n = objectNode(t, colourway: way, state: {'alt': alt});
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
      canvas.translate(i * cell, row * cell);
      canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4));
      canvas.drawRect(const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4), label);
      r.paint(
        canvas,
        const ui.Size(cell - 4, cell - 4),
        scene,
        cam,
        const RenderOptions(wobble: false),
      );
      canvas.restore();
    }
  }
  final img = await rec.endRecording().toImage(
    (cell * cols).round(),
    (cell * types.length).round(),
  );
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(out).createSync(recursive: true);
  File('$out/$name.png').writeAsBytesSync(Uint8List.sublistView(png!));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('lighter sheet', () async {
    if (only.isNotEmpty) {
      await _sheet([
        for (final id in only.split(',')) roomObjectType(id)!,
      ], 'lighter_only');
      return;
    }
    await _sheet(lighterObjects, 'lighters');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
