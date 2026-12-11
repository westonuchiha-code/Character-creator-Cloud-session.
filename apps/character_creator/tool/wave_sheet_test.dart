// Wave sheet: every wave move, front view, a few frames each, to check the
// waving palm faces the viewer.
//   flutter test tool/wave_sheet_test.dart --dart-define=OUT=/dir --dart-define=NAME=after
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves_picker.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/ankle_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _moves = String.fromEnvironment(
  'MOVES',
  defaultValue: 'wave,bigWave,ref6Wave,armWave,clubWave,riverWave',
);
const _frames = int.fromEnvironment('FRAMES', defaultValue: 6);
const _cell = 300.0;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const name = String.fromEnvironment('NAME', defaultValue: 'waves');
  test('wave sheet', () async {
    final ids = _moves.split(',');
    final d = facetBaseDesigns.firstWhere((d) => d.name == 'Kei');
    final c = await buildFacet(d.toSpec(), look: FacetLook.clean);
    final scene = Scene(
      sky: 0xFF2B44C8,
      ambient: 0xFFB4B4B8,
      sunDirection: Vector3(0.45, -0.6, -0.66),
      sunColor: 0xFF5C5A54,
      fogNear: 50,
      fogFar: 90,
    )..root.add(c.root);
    final w = _cell * _frames, h = _cell * ids.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final r = Renderer();
    final o = FacetLook.clean.render.copyWith(fog: false);
    for (final (row, id) in ids.indexed) {
      final m = moveById(id); if (m == null) { continue; }
      for (var k = 0; k < _frames; k++) {
        c.restPose();
        final at = m.duration * (0.1 + 0.8 * k / (_frames - 1));
        Animator({m.id: buildClip(m, rigOf(c))})
          ..play(m.id, fade: 0, from: at)
          ..update(0);
        final t = waistCentre(c) + Vector3(const int.fromEnvironment('TX', defaultValue: 0) / 100, const int.fromEnvironment('TY', defaultValue: 45) / 100, 0);
        canvas.save();
        canvas.translate(k * _cell, row * _cell);
        canvas.clipRect(ui.Rect.fromLTWH(0, 0, _cell - 2, _cell - 2));
        r.paint(
          canvas,
          ui.Size(_cell - 2, _cell - 2),
          scene,
          Camera(
            position: t + Vector3(0, 0.1, const int.fromEnvironment('DIST', defaultValue: 290) / 100),
            yaw: 0,
            pitch: -math.atan2(0.1, 2.9),
            fov: 30,
          ),
          o,
        );
        canvas.restore();
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
