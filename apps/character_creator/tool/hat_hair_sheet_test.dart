// Hats over hairstyles, each head close to, from the front and behind:
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/hat_hair_sheet_test.dart --dart-define=OUT=<dir> \
//     --dart-define=HATS=<id,id> [--dart-define=HAIR=<id,id>] [SEX=male]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../packages/character_kit/test/shown_bodies.dart';
import 'hands_shown.dart';

const _out = String.fromEnvironment('OUT');
const _hats = String.fromEnvironment('HATS');
const _hair = String.fromEnvironment(
  'HAIR',
  defaultValue:
      'low_hair_ponytail,low_hair_low_bunches,low_hair_box_braids,'
      'low_hair_afro,low_hair_high_top,low_hair_curly_updo,'
      'low_hair_long_straight,low_hair_big_curls',
);
const _sex = String.fromEnvironment('SEX', defaultValue: 'female');
const _cell = 250;

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (_find(c, name) case final found?) return found;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('hats over hair', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    final hats = _hats.split(','), hair = _hair.split(',');
    final sex = RealisticSex.values.byName(_sex);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    const yaws = [32.0, 148.0];
    for (final (row, hat) in hats.indexed) {
      for (final (col, cut) in hair.indexed) {
        final d = onShown(
          RealisticDesign(
            sex: sex,
            outfit: ROutfit.of(sex),
            clothes: {'head': hat, 'hair': cut, 'top': 'low_tank_crop'},
          ),
        );
        final glb = realisticGlbJob((d.toJson(), ['standEasy'], false, 512));
        final tall = realisticGlbDesign(glb)!.spec.height;
        for (final (i, yaw) in yaws.indexed) {
          final model = await loadGltfModel(
            withHands(glb, handsAt(glb, 'standEasy', 0.5)),
          );
          model.animations['standEasy']!.apply(0.5);
          final cam = Camera(
            yaw: yaw * math.pi / 180,
            pitch: -0.08,
            fov: 9,
            near: 0.05,
          );
          final hips = _find(model.node, 'hips')!.position;
          cam.position =
              Vector3(hips.x, tall * 0.95, hips.z) -
              cam.forward * (0.23 / math.tan(4.5 * math.pi / 180));
          final scene = Scene(sky: 0xFF9A9CA2, fogNear: 50, fogFar: 90)
            ..root.add(model.node);
          final img = await r.renderImage(
            scene,
            cam,
            RenderOptions.clean.copyWith(fog: false),
            width: _cell,
            height: _cell,
          );
          scene.root.children.remove(model.node);
          canvas.drawImage(
            img,
            ui.Offset((col * 2.0 + i) * _cell, row * 1.0 * _cell),
            ui.Paint(),
          );
        }
        r.clearCache();
      }
    }
    final out = await rec.endRecording().toImage(
      _cell * 2 * hair.length,
      _cell * hats.length,
    );
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/hat_hair.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 20)));
}
