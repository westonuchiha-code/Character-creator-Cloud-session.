// The audio gear for review: a row per object, from the front-left and
// from above-right, then its colourways; two sheets (audio_gear_1.png,
// audio_gear_2.png).
//
//   flutter test tool/audio_sheet_test.dart --dart-define=OUT=../../review
//   (ONLY=agHifiAmp,agBoomBall: just those, into audio_gear_only.png)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/audio');
const only = String.fromEnvironment('ONLY');

Future<void> _sheet(List<RoomObjectType> types, String name) async {
  const cell = 220.0;
  final r = Renderer();
  const cols = 6;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  final label = ui.Paint()..color = const ui.Color(0xFF3A3448);
  for (final (row, t) in types.indexed) {
    final ways = colourwaysOf(t);
    final views = [
      ('original', 0.5, -0.35),
      ('original', -0.7, -0.65),
      for (final w in ways.skip(1)) (w.id, 0.35, -0.4),
    ];
    for (final (i, (way, yaw, pitch)) in views.indexed) {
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
  test('audio gear sheet', () async {
    if (only.isNotEmpty) {
      await _sheet([
        for (final id in only.split(',')) roomObjectType(id)!,
      ], 'audio_gear_only');
      return;
    }
    final half = (audioObjects.length / 2).ceil();
    await _sheet(audioObjects.sublist(0, half), 'audio_gear_1');
    await _sheet(audioObjects.sublist(half), 'audio_gear_2');
  });
}
