// The office objects (batch B) for review: a row per object, from the
// front-left and from above-right, its swap (from the front and from
// behind), then its colourways, the clear ones included, and an open
// paper drawer for the copier (office_b_1.png, office_b_2.png).
//
//   flutter test tool/office_b_sheet_test.dart --dart-define=OUT=../../review
//   (ONLY=ofCopier,ofWaterCooler: just those, into office_b_only.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/office_b');
const only = String.fromEnvironment('ONLY');

Future<void> _sheet(List<RoomObjectType> types, String name) async {
  const cell = 220.0;
  final r = Renderer();
  List<(String, double, double, bool, int, bool)> viewsOf(RoomObjectType t) => [
    ('original', 0.5, -0.35, false, 0, false),
    ('original', -0.7, -0.65, false, 0, false),
    if (t.tags.swap != null) ...[
      ('original', 0.35, -0.5, true, 0, false),
      ('original', 3.5, -0.45, true, 0, false),
    ],
    for (var l = 1; l <= (t.tags.looks?.length ?? 0); l++)
      ('original', 0.35, -0.5, false, l, false),
    if (t.tags.container != null) ('original', 0.6, -0.5, false, 0, true),
    for (final w in colourwaysOf(t).skip(1))
      (w.id, 0.35, -0.4, false, 0, false),
  ];
  final cols = [for (final t in types) viewsOf(t).length].reduce(math.max);
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  final label = ui.Paint()..color = const ui.Color(0xFF3A3448);
  for (final (row, t) in types.indexed) {
    for (final (i, (way, yaw, pitch, alt, look, open)) in viewsOf(t).indexed) {
      final n = objectNode(
        t,
        colourway: way,
        state: {'alt': alt, 'look': look, 'open': open},
      );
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
  test('office objects sheet (batch B)', () async {
    if (only.isNotEmpty) {
      await _sheet([
        for (final id in only.split(',')) roomObjectType(id)!,
      ], 'office_b_only');
      return;
    }
    final half = (officeObjects.length + 1) ~/ 2;
    await _sheet(officeObjects.sublist(0, half), 'office_b_1');
    await _sheet(officeObjects.sublist(half), 'office_b_2');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
