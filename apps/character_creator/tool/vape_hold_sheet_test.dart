// The vape draws up close: how each wand is held to the mouth (hand_place.dart's
// _mic) on every base, at the draw, front and side, framed from the
// shoulders to the top of the head (the whole arm, the hand, the wrist and
// the face), a row a base and a pair of columns a wand.
//
//   cd apps/character_creator && flutter test tool/vape_hold_sheet_test.dart
//     --enable-impeller --enable-flutter-gpu
//     --dart-define=OUT=/some/dir          (writes vape_hold.png)
//     --dart-define=WANDS=steelPen,skullBox (default: every vape wand)
//     --dart-define=MOVE=vapePuffRock       (default)
//     --dart-define=BASES=0,3,6             (rows: equipBases by index)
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

const _out = String.fromEnvironment('OUT', defaultValue: 'build/vape_hold');
const _cell = int.fromEnvironment('CELL', defaultValue: 220);
const _wandList = String.fromEnvironment(
  'WANDS',
  defaultValue:
      'steelPen,carbonStick,whiteStick,pebble,clearBox,goldPill,pastelPod,'
      'skullBox,twinSlot,fadeTower,bobaCup,axeWand,rayGun',
);
const _move = String.fromEnvironment('MOVE', defaultValue: 'vapePuffRock');
const _bases = String.fromEnvironment('BASES');
const _rest = bool.fromEnvironment('REST');

/// (the wand in the hand up close, the arm brought up in front: 0.25 s)
const _hand = bool.fromEnvironment('HAND');

/// (the moment looked at: 0 the middle of the draw; seconds from it)
const _at = String.fromEnvironment('AT', defaultValue: '0');

/// (a strip through time instead: the first wand at each of these
/// moments, seconds from the middle of the draw)
const _times = String.fromEnvironment('TIMES');

/// The two views: from the front (a little to the hand's side), and from
/// the hand's side.
const _yaws = [0.35, 1.45];

Future<List<ui.Image>> _shoot(
  CharacterDesign d,
  WeaponDesign wand, [
  double? at_,
]) async {
  final spec = d.toSpec();
  final c = await instantiateFacet(
    FacetModel.holding(spec, FacetLook.ps1, right: true),
  );
  final w = await instantiateWeapon(buildWeaponModel(wand)!);
  attachWeapon(c, w);
  final m = gearMove(
    moveById(_move)!,
    loadout: Loadout.vape,
    bigRight: gearBigness(w.model),
  );
  final v = vapeTiming[_move]!;
  final t = (v.mouthFrom + v.mouthTo) / 2 + (at_ ?? double.parse(_at));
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
  if (!_rest) buildClip(m, rig).apply(_hand ? 0.25 : t);
  c.animate(0);
  final scene = Scene(sky: 0xFF3A3F47)..root.add(c.root);
  final x = <Node, Matrix4>{};
  c.root.visit(Matrix4.identity(), (n, m) => x[n] = m.clone());
  Vector3 at(String j) => x[c.joints[j]!]!.getTranslation();
  final mouth = x[c.joints['head']!]!.transformed3(lips);
  // (from both shoulders to the top of the head, the elbow in)
  final points = [
    at('upperArmL'),
    at('upperArmR'),
    at('lowerArmR'),
    at('handR'),
    mouth,
    at('head'),
  ];
  var lo = points.first.clone(), hi = points.first.clone();
  for (final p in points) {
    lo = Vector3(math.min(lo.x, p.x), math.min(lo.y, p.y), math.min(lo.z, p.z));
    hi = Vector3(math.max(hi.x, p.x), math.max(hi.y, p.y), math.max(hi.z, p.z));
  }
  final headH = (mouth - at('head')).length * 2.6;
  hi.y = math.max(hi.y, at('head').y + headH);
  var target = (lo + hi) / 2;
  if (_rest) target = at('handR') - Vector3(0, 0.1, 0);
  if (_hand) target = at('handR') + Vector3(0, 0.03, 0.02);
  var span = math.max((hi - lo).length * 1.25, headH * 2.6);
  if (_rest) span = headH * 2.2;
  if (_hand) span = headH * 1.5;
  const fov = 26.0;
  final shots = <ui.Image>[];
  for (final yaw in _yaws) {
    final cam = Camera(yaw: yaw, pitch: -0.08, fov: fov);
    cam.position =
        target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    shots.add(
      await _g!.renderImage(
        scene,
        cam,
        FacetLook.ps1.render.copyWith(fog: false),
        width: _cell,
        height: _cell,
      ),
    );
  }
  c.dispose();
  return shots;
}

GpuRenderer? _g;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('vape hold sheet', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    _g = GpuRenderer();
    final wands = [for (final t in _wandList.split(',')) WeaponDesign(t)];
    final times = [
      for (final t in _times.split(','))
        if (t.isNotEmpty) double.parse(t),
    ];
    final cols = times.isEmpty ? wands.length : times.length;
    final rows = _bases.isEmpty
        ? equipBases
        : [for (final i in _bases.split(',')) equipBases[int.parse(i)]];
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final w = _cell * 2 * cols, h = _cell * rows.length;
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w + 0.0, h + 0.0),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
    for (final (i, (_, d)) in rows.indexed) {
      for (var j = 0; j < cols; j++) {
        final shots = times.isEmpty
            ? await _shoot(d, wands[j])
            : await _shoot(d, wands.first, times[j]);
        for (final (k, img) in shots.indexed) {
          canvas.drawImage(
            img,
            ui.Offset((j * 2 + k) * _cell + 0.0, i * _cell + 0.0),
            ui.Paint(),
          );
        }
      }
    }
    final sheet = await rec.endRecording().toImage(w, h);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/vape_hold.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: Timeout.none);
}
