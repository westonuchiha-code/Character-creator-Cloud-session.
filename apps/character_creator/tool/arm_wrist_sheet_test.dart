// The moves whose hand the arm solve turns to the lips (hand_place.dart's
// _mic: the mic moves, the vape draws with a pen and with a big box mod)
// on every base (the three frames at three sizes and the two extremes),
// at the draw, three-quarter from the front on the hand's side: how the
// fist is turned and the wrist bent (test/arm_wrist_test.dart checks the
// solve's wrist angle).
//
//   cd apps/character_creator && flutter test tool/arm_wrist_sheet_test.dart
//     --enable-impeller --enable-flutter-gpu
//     --dart-define=OUT=/some/dir   (writes arm_wrist_sheet.png)
//     --dart-define=WANDS=skullBox,goldPill,...  (a column a wand, one
//       move: MOVE=vapePuffRock by default; writes arm_wrist_wands.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/hand_place.dart' show mouthInHead;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/arm_wrist');
const _cell = 170;

/// The columns: a move and the wand in the hand (none: a bare fist, as
/// the mic moves hold their mic).
const _moves = [
  ('rapMic', null),
  ('victoryMic', null),
  ('vapeCast', WeaponDesign('steelPen')),
  ('vapePuffRock', WeaponDesign('steelPen')),
  ('vapeSummon', WeaponDesign('skullBox')),
];

/// WANDS: one move with each of these wands instead.
const _wands = String.fromEnvironment('WANDS');
const _wandMove = String.fromEnvironment('MOVE', defaultValue: 'vapePuffRock');
final _columns = _wands.isEmpty
    ? _moves
    : [for (final t in _wands.split(',')) (_wandMove, WeaponDesign(t))];

Future<ui.Image> _shoot(
  CharacterDesign d,
  String id,
  WeaponDesign? wand,
) async {
  final spec = d.toSpec();
  final c = await instantiateFacet(
    wand == null
        ? FacetModel.build(spec, FacetLook.ps1)
        : FacetModel.holding(spec, FacetLook.ps1, right: true),
  );
  var m = moveById(id)!;
  var t = m.duration / 2;
  if (wand != null) {
    final w = await instantiateWeapon(buildWeaponModel(wand)!);
    attachWeapon(c, w);
    m = gearMove(m, loadout: Loadout.vape, bigRight: gearBigness(w.model));
    final v = vapeTiming[id]!;
    t = (v.mouthFrom + v.mouthTo) / 2;
  }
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
  buildClip(m, rig).apply(t);
  c.animate(0);
  final scene = Scene(sky: 0xFF3A3F47)..root.add(c.root);
  final w = <Node, Matrix4>{};
  c.root.visit(Matrix4.identity(), (n, x) => w[n] = x.clone());
  // Framed between the lips and the elbow, the same size on every base.
  final target =
      (w[c.joints['head']!]!.transformed3(lips) +
          w[c.joints['lowerArmR']!]!.getTranslation()) /
      2;
  final span = _wands.isEmpty ? 0.75 : 0.95;
  const fov = 26.0;
  final cam = Camera(yaw: 0.65, pitch: -0.05, fov: fov);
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
  test('arm wrist sheet', () async {
    if (!_classic) {
      expect(await GpuRenderer.prepare(), isTrue);
      _g = GpuRenderer();
    }
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final w = _cell * _columns.length, h = _cell * equipBases.length;
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w + 0.0, h + 0.0),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
    for (final (i, (_, d)) in equipBases.indexed) {
      for (final (j, (id, wand)) in _columns.indexed) {
        final img = await _shoot(d, id, wand);
        canvas.drawImage(
          img,
          ui.Offset(j * _cell + 0.0, i * _cell + 0.0),
          ui.Paint(),
        );
      }
    }
    final sheet = await rec.endRecording().toImage(w, h);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/${_wands.isEmpty ? 'arm_wrist_sheet' : 'arm_wrist_wands'}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  });
}
