// A sheet of several hair styles at a few angles, each drawn as the
// engine draws it and again with the pixels a depth buffer disagrees
// with marked (red: one piece over another in front of it; yellow: a
// lock over another lock of the same hair).
//
//   flutter test tool/hair7_sheet_test.dart --dart-define=OUT=/dir
//       (--dart-define=NAME=hair7_after --dart-define=WHO=juno
//        --dart-define=STYLES=pointBob,mohawk)
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/sort_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const cell = 200;

CharacterDesign _who(String w) => switch (w) {
  'juno' => junoDesign,
  'kei' => keiDesign,
  'bo' => boDesign,
  'wide' => keiDesign.copyWith(
    face: FaceDesign.fromJson({
      ...keiDesign.face.toJson(),
      'width': 1.15,
      'jaw': 0.8,
      'chin': 0.6,
    }),
  ),
  _ => sortCheckRookie2,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const name = String.fromEnvironment('NAME', defaultValue: 'hair7');
  const who = String.fromEnvironment('WHO', defaultValue: 'juno');
  const stylesArg = String.fromEnvironment(
    'STYLES',
    defaultValue:
        'pointBob,slickedBack,flippedBob,spikyLong,mohawk,choppyPixie,'
        'locsGoddess',
  );
  test('hair7 sheet', () async {
    final styles = stylesArg.split(',');
    const yaws = [0.0, 0.7, 1.57, 2.6];
    const pitches = [-0.2, -0.2, 0.1, -0.3];
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final r = Renderer();
    for (final (row, style) in styles.indexed) {
      final d = _who(who).copyWith(hair: style);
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
      final o = FacetLook.clean.render.copyWith(fog: false, wobble: false);
      for (final (k, yaw) in yaws.indexed) {
        for (final marks in const [false, true]) {
          canvas.save();
          canvas.translate(
            (k * 2 + (marks ? 1 : 0)) * cell.toDouble(),
            row * cell.toDouble(),
          );
          canvas.clipRect(ui.Rect.fromLTWH(0, 0, cell - 2, cell - 2));
          final cam = sortCheckCamera(spec, yaw, pitches[k]);
          final f = sortCheckFrame(
            r,
            scene,
            cam,
            cell,
            canvas: canvas,
            options: o,
          );
          if (marks) {
            final red = ui.Paint()..color = const ui.Color(0xD0FF1030);
            final yellow = ui.Paint()..color = const ui.Color(0xC0FFE020);
            for (var i = 0; i < f.wrong.length; i++) {
              if (f.wrong[i] == 0) continue;
              canvas.drawRect(
                ui.Rect.fromLTWH(
                  (i % cell).toDouble(),
                  (i ~/ cell).toDouble(),
                  1,
                  1,
                ),
                f.wrong[i] == 2 ? red : yellow,
              );
            }
          }
          canvas.restore();
        }
      }
      r.clearCache();
      c.dispose();
    }
    final img = await rec.endRecording().toImage(
      cell * yaws.length * 2,
      cell * styles.length,
    );
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png').writeAsBytesSync(Uint8List.sublistView(b!));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
