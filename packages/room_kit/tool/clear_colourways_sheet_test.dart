// The clear colourways for review: a row per object that has one, its
// own look from the front-left and from above-right, then each clear
// colourway from the same two angles, on the sheets' dark background.
//
//   flutter test tool/clear_colourways_sheet_test.dart --dart-define=OUT=../../review
//   (ONLY=tpCassette,hhClassic: just those, into clear_colourways_only.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/clear');
const only = String.fromEnvironment('ONLY');

Future<void> _sheet(List<RoomObjectType> types, String name) async {
  const cell = 200.0;
  final r = Renderer();
  final rows = [
    for (final t in types)
      (
        t,
        [
          null,
          for (final w in colourwaysOf(t))
            if (w.isClear) w.id,
        ],
      ),
  ];
  final cols = rows.map((r) => r.$2.length * 2).reduce(math.max);
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  final bg = ui.Paint()..color = const ui.Color(0xFF2E2A3A);
  for (final (row, (t, ways)) in rows.indexed) {
    var i = 0;
    for (final way in ways) {
      for (final (yaw, pitch) in const [(0.5, -0.35), (-2.4, -0.75)]) {
        final n = objectNode(t, colourway: way);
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
        canvas.drawRect(const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4), bg);
        r.paint(
          canvas,
          const ui.Size(cell - 4, cell - 4),
          scene,
          cam,
          const RenderOptions(wobble: false),
        );
        canvas.restore();
        i++;
      }
    }
  }
  final img = await rec.endRecording().toImage(
    (cell * cols).round(),
    (cell * rows.length).round(),
  );
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(out).createSync(recursive: true);
  File('$out/$name.png').writeAsBytesSync(Uint8List.sublistView(png!));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('clear colourways sheet', () async {
    if (only.isNotEmpty) {
      await _sheet([
        for (final id in only.split(',')) roomObjectType(id)!,
      ], 'clear_colourways_only');
      return;
    }
    await _sheet([
      for (final t in roomObjects)
        if (colourwaysOf(t).any((w) => w.isClear)) t,
    ], 'clear_colourways');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
