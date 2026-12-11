// Before / after sheet of the head's draw order: a character turning at
// 8 angles, drawn the engine's old way (Renderer.exactSort off), its exact
// order, and each with the pixels a depth buffer disagrees with in red.
// With FRAMES=n also writes n frames of a full turn (before | after) as
// PNGs for a GIF.
//
//   flutter test tool/hair_sort_sheet_test.dart --dart-define=OUT=/dir
//       (--dart-define=NAME=sort_progress --dart-define=WHO=rookie2
//        --dart-define=HAIR=bob --dart-define=FRAMES=48)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/sort_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const cell = 220;

CharacterDesign _who(String w) => switch (w) {
  'juno' => junoDesign,
  'kei' => keiDesign,
  'bo' => boDesign,
  _ => sortCheckRookie2,
};

Future<void> _png(ui.Image img, String path) async {
  final b = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(Uint8List.sublistView(b!));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const name = String.fromEnvironment('NAME', defaultValue: 'sort_progress');
  const who = String.fromEnvironment('WHO', defaultValue: 'rookie2');
  const hair = String.fromEnvironment('HAIR');
  const frames = int.fromEnvironment('FRAMES');
  final pitch = double.parse(
    const String.fromEnvironment('PITCH', defaultValue: '-0.2'),
  );
  test('hair sort sheet', () async {
    var d = _who(who);
    if (hair.isNotEmpty) d = d.copyWith(hair: hair);
    final spec = d.toSpec();
    final c = await buildFacet(spec, look: FacetLook.clean);
    c.restPose();
    final scene = Scene(
      sky: 0xFF8C8C96,
      ambient: 0xFFB4B4B8,
      sunDirection: Vector3(0.45, -0.6, -0.66),
      sunColor: 0xFF5C5A54,
      fogNear: 50,
      fogFar: 90,
    )..root.add(c.root);
    final r = Renderer();
    final o = FacetLook.clean.render.copyWith(fog: false, wobble: false);

    // One cell: the picture, and with [marks] the wrong pixels in red.
    SortFrame drawCell(ui.Canvas canvas, double yaw, bool exact, bool marks) {
      Renderer.exactSort = exact;
      final cam = sortCheckCamera(spec, yaw, pitch);
      final f = sortCheckFrame(r, scene, cam, cell, canvas: canvas, options: o);
      if (marks) {
        // (Red: one piece over another in front of it; yellow: a lock
        // of a piece over another of the same piece.)
        final red = ui.Paint()..color = const ui.Color(0xD0FF1030);
        final yellow = ui.Paint()..color = const ui.Color(0xC0FFE020);
        for (var i = 0; i < f.wrong.length; i++) {
          if (f.wrong[i] == 0) continue;
          final p = f.wrong[i] == 2 ? red : yellow;
          canvas.drawRect(
            ui.Rect.fromLTWH(
              (i % cell).toDouble(),
              (i ~/ cell).toDouble(),
              1,
              1,
            ),
            p,
          );
        }
      }
      return f;
    }

    const yaws = 8;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final rows = [(false, false), (false, true), (true, false), (true, true)];
    final sums = <String>[];
    for (final (ri, (exact, marks)) in rows.indexed) {
      var wrong = 0, px = 0;
      for (var k = 0; k < yaws; k++) {
        canvas.save();
        canvas.translate(k * cell.toDouble(), ri * cell.toDouble());
        canvas.clipRect(ui.Rect.fromLTWH(0, 0, cell - 2, cell - 2));
        final f = drawCell(canvas, 2 * math.pi * k / yaws + 0.4, exact, marks);
        wrong += f.wrongPx;
        px += f.headPx;
        canvas.restore();
      }
      sums.add('${exact ? 'after' : 'before'}: $wrong / $px wrong');
    }
    final img = await rec.endRecording().toImage(cell * yaws, cell * 4);
    await _png(img, '$out/$name.png');
    // ignore: avoid_print
    print(sums.join('\n'));
    if (frames > 0) {
      Directory('$out/${name}_frames').createSync(recursive: true);
      for (var k = 0; k < frames; k++) {
        final rec = ui.PictureRecorder();
        final cv = ui.Canvas(rec);
        for (final (j, exact) in [false, true].indexed) {
          cv.save();
          cv.translate(j * cell.toDouble(), 0);
          cv.clipRect(ui.Rect.fromLTWH(0, 0, cell - 2, cell - 2));
          drawCell(cv, 2 * math.pi * k / frames, exact, false);
          cv.restore();
        }
        final im = await rec.endRecording().toImage(cell * 2, cell);
        await _png(
          im,
          '$out/${name}_frames/f${k.toString().padLeft(3, '0')}.png',
        );
      }
    }
    Renderer.exactSort = true;
  }, timeout: const Timeout(Duration(minutes: 20)));
}
