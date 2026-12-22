// The potion through drinkPotion on every base (the three frames at three
// sizes and the two extremes): the bottle at the lips, front and 3/4, as
// the stage draws it (the exported clip and prop .glb match it:
// held_props_test, export_clips_match_test).
//
//   cd apps/character_creator && flutter test tool/potion_sheet_test.dart
//     --dart-define=OUT=/some/dir   (writes potion_sheet.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/hand_place.dart' show mouthInHead;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/potion_prop.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/potion');
const _cell = 220;

Future<ui.Image> _shoot(CharacterDesign d, double t, double yaw) async {
  final c = await instantiateFacet(FacetModel.build(d.toSpec(), FacetLook.ps1));
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  restPose(rig);
  final lips = mouthInHead(c.root, c.joints, () => restPose(rig))!;
  buildClip(moveById('drinkPotion')!, rig).apply(t);
  holdPotion(c, potionBottle());
  c.animate(0);
  final scene = Scene(sky: 0xFF3A3F47)..root.add(c.root);
  Matrix4? head;
  c.root.visit(Matrix4.identity(), (n, w) {
    if (identical(n, c.joints['head'])) head = w.clone();
  });
  // Framed on the lips, the same size on every base (a child's head is
  // as big as an adult's, so a span by height cut it off).
  final target = head!.transformed3(lips);
  const span = 0.62;
  const fov = 26.0;
  final cam = Camera(yaw: yaw, pitch: -0.05, fov: fov);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final img = await (_g ?? Renderer()).renderImage(
    scene,
    cam,
    FacetLook.ps1.render.copyWith(fog: false),
    width: _cell,
    height: _cell,
  );
  c.dispose();
  return img;
}

// (the app's own renderer, with its depth buffer; CLASSIC=true: the
// sorted one, the creator's Gentle setting)
const _classic = bool.fromEnvironment('CLASSIC');
GpuRenderer? _g;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('potion sheet', () async {
    if (!_classic) {
      expect(await GpuRenderer.prepare(), isTrue);
      _g = GpuRenderer();
    }
    final views = [(1.0, 0.0), (1.0, 0.65)];
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final w = _cell * views.length * 2,
        h = _cell * ((equipBases.length + 1) ~/ 2);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w + 0.0, h + 0.0),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
    for (final (i, (_, d)) in equipBases.indexed) {
      for (final (j, (t, yaw)) in views.indexed) {
        final img = await _shoot(d, t, yaw);
        canvas.drawImage(
          img,
          ui.Offset(
            ((i % 2) * views.length + j) * _cell + 0.0,
            (i ~/ 2) * _cell + 0.0,
          ),
          ui.Paint(),
        );
      }
    }
    final sheet = await rec.endRecording().toImage(w, h);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/potion_sheet.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
