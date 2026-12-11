// Before/after close-ups of the clear-material fixes: see-through jewellery
// with painted details, a slap bracelet under a sleeve, and the clear vinyl
// jacket's armpits, hood, collar and zip.
//
//   cd apps/character_creator && flutter test tool/clear_fixes_sheet_test.dart --dart-define=OUT=/some/dir
//
// OUT is a folder: it gets one PNG per item (PS1 look), named by item.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _out = String.fromEnvironment('OUT', defaultValue: 'clear_fixes');
const _cell = 420, _bg = 0xFF4A5058;
const _jacket = 'jacket_clear_vinyl';

Camera _camera(Vector3 target, double span, double yaw, {double pitch = 0}) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position = target - cam.forward * dist;
  return cam;
}

CharacterDesign _jack(
  CharacterDesign base,
  String top,
  String tint,
) {
  final jacket = FacetParts.top(_jacket)!;
  final topPart = FacetParts.top(top)!;
  return base.copyWith(
    top: top,
    outer: _jacket,
    clear: {CharacterDesign.outerClear: tint},
    colors: {
      ...base.colors,
      if (topPart.colorways.isNotEmpty) ...topPart.colorways[2 % topPart.colorways.length].colors,
      ...jacket.colorways[1 % jacket.colorways.length].colors,
    },
  );
}

/// name: how to make it (the design, what to look at, how wide, which way).
final _shots = <String, (CharacterDesign, Vector3 Function(FacetCharacter), double, double, double)>{
  'jewel_star': (
    junoDesign.copyWith(
      accessories: {...junoDesign.accessories, PartSlot.neck: 'neck_big_star'},
      clear: {'neck': 'plastic.orange'},
    ),
    (c) => Vector3(0, c.model.spec.neckY - 0.1, 0.05),
    0.42,
    0.25,
    0,
  ),
  'slap_sleeve': (
    junoDesign.copyWith(
      top: 'hoodie_pullover_kangaroo',
      accessories: {...junoDesign.accessories, PartSlot.wrists: 'wrist_slap'},
    ),
    (c) => c.model.bindJoints['handL']! + Vector3(0, 0.05, 0),
    0.3,
    0.9,
    0,
  ),
  // (The bracelet is on the right wrist: framed close, from outside.)
  'slap_long_wrist': (
    junoDesign.copyWith(
      top: 'hoodie_pullover_kangaroo',
      accessories: {...junoDesign.accessories, PartSlot.wrists: 'wrist_slap'},
    ),
    (c) => c.model.bindJoints['handR']! + Vector3(0, 0.04, 0),
    0.22,
    -1.2,
    0,
  ),
  'slap_short_wrist': (
    junoDesign.copyWith(
      top: 'tee_boxy_oversized',
      accessories: {...junoDesign.accessories, PartSlot.wrists: 'wrist_slap'},
    ),
    (c) => c.model.bindJoints['handR']! + Vector3(0, 0.04, 0),
    0.22,
    -1.2,
    0,
  ),
  'slap_vinyl_wrist': (
    _jack(junoDesign, 'hoodie_pullover_kangaroo', 'plastic.clear').copyWith(
      accessories: {...junoDesign.accessories, PartSlot.wrists: 'wrist_slap'},
    ),
    (c) => c.model.bindJoints['handR']! + Vector3(0, 0.04, 0),
    0.22,
    -1.2,
    0,
  ),
  'jacket_armpit_front': (
    _jack(junoDesign, 'tee_boxy_oversized', 'plastic.pink'),
    (c) => Vector3(0, (c.model.spec.hipsY + c.model.spec.neckY) / 2 + 0.07, 0),
    0.55,
    0.0,
    0,
  ),
  'jacket_shoulder_3q': (
    _jack(junoDesign, 'tee_boxy_oversized', 'plastic.pink'),
    (c) => Vector3(0.1, c.model.spec.neckY - 0.05, 0),
    0.5,
    0.7,
    0.2,
  ),
  'jacket_hood_back': (
    _jack(keiDesign, 'hoodie_pullover_kangaroo', 'plastic.blue'),
    (c) => Vector3(0, c.model.spec.neckY + 0.02, -0.02),
    0.9,
    math.pi - 0.5,
    0.15,
  ),
  'jacket_hood_back_close': (
    _jack(junoDesign, 'hoodie_pullover_kangaroo', 'plastic.clear'),
    (c) => Vector3(0, c.model.spec.neckY - 0.02, -0.04),
    0.4,
    math.pi - 0.6,
    0.25,
  ),
  'jacket_hood_side': (
    _jack(junoDesign, 'hoodie_pullover_kangaroo', 'plastic.clear'),
    (c) => Vector3(0, c.model.spec.neckY - 0.02, -0.03),
    0.4,
    math.pi / 2,
    0.05,
  ),
  'jacket_kid_collar': (
    _jack(boDesign, 'jersey_basketball_tank', 'plastic.green'),
    (c) => Vector3(0, c.model.spec.neckY - 0.03, 0),
    0.4,
    0.3,
    0.2,
  ),
  'jacket_zip_front': (
    _jack(junoDesign, 'tee_boxy_oversized', 'plastic.clear'),
    (c) => Vector3(0, (c.model.spec.hipsY + c.model.spec.neckY) / 2, 0),
    0.5,
    0.0,
    0,
  ),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('fixes sheet', (t) async {
    await t.runAsync(() async {
      Directory(_out).createSync(recursive: true);
      final look = FacetLook.ps1;
      final r = Renderer();
      for (final e in _shots.entries) {
        final (d, target, span, yaw, pitch) = e.value;
        final c = await instantiateFacet(FacetModel.build(d.toSpec(), look));
        c.animate(0);
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(c.root);
        final pr = ui.PictureRecorder();
        r.paint(ui.Canvas(pr), const ui.Size(_cell + 0.0, _cell + 0.0), scene,
            _camera(target(c), span, yaw, pitch: pitch), look.render.copyWith(fog: false));
        final pic = pr.endRecording();
        final img = await pic.toImage(_cell, _cell);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File(p.join(_out, '${e.key}.png')).writeAsBytesSync(png!.buffer.asUint8List());
        pic.dispose();
        img.dispose();
        r.clearCache();
        c.dispose();
      }
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
