// Pictures of the walking sticks (character_kit's weapons_stick.dart) and
// of people leaning on them (moves_stick.dart), to look at:
//
//   cd apps/character_creator
//   flutter test tool/stick_sheet_test.dart --dart-define=OUT=/some/dir
//
// sticks.png: every ready-made one, each in its colourways. <who>_<nn>.png:
// the walk frame by frame from the side, the floor's edge a sixth up.
// WHO=juno,bo  FRAMES=17  MOVE=stickWalk  YAW=-90
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/move_fit_common.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/sticks');
const _who = String.fromEnvironment('WHO', defaultValue: 'juno,bo');
const _move = String.fromEnvironment('MOVE', defaultValue: 'stickWalk');
const _frames = int.fromEnvironment('FRAMES', defaultValue: 17);
const _yaw = int.fromEnvironment('YAW', defaultValue: -90);
const _bg = 0xFF3A3F47;

Future<void> _save(ui.Image img, String file) async {
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$file').writeAsBytesSync(bytes!.buffer.asUint8List());
  img.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('walking sticks', () async {
    Directory(_out).createSync(recursive: true);
    final r = Renderer();
    ui.Image shot(Scene scene, Camera cam, int w, int h, {double? floor}) {
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      r.paint(
        canvas,
        ui.Size(w * 1.0, h * 1.0),
        scene,
        cam,
        FacetLook.ps1.render.copyWith(fog: false),
      );
      if (floor != null) {
        canvas.drawRect(
          ui.Rect.fromLTRB(0, h * floor, w * 1.0, h * 1.0),
          ui.Paint()..color = const ui.Color(0xAA000000),
        );
      }
      return rec.endRecording().toImageSync(w, h);
    }

    final types = weaponTypesOf(WeaponKind.stick);
    final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90);
    var x = 0.0;
    for (final t in types) {
      for (final c in t.colourways) {
        final w = await instantiateWeapon(
          buildWeaponModel(WeaponDesign(t.id, c.id))!,
        );
        w.node
          ..position = Vector3(x, 0, 0)
          ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), -math.pi / 2.6);
        scene.root.add(w.node);
        x += 0.17;
      }
      x += 0.1;
    }
    final cam = Camera(yaw: 0, pitch: -0.05, fov: 10);
    cam.position =
        Vector3(x / 2 - 0.13, -0.39, 0) -
        cam.forward * (1.02 / 2 / math.tan(5 * math.pi / 180));
    await _save(shot(scene, cam, 2560, 560), 'sticks.png');

    final sticks = [for (final t in types) t.id];
    for (final (n, who) in _who.split(',').indexed) {
      final d = moveFitSpread.firstWhere((c) => c.$1 == who).$2;
      final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
      final f = await instantiateFacet(model);
      attachWeapon(
        f,
        await instantiateWeapon(
          buildWeaponModel(WeaponDesign(sticks[n % sticks.length]))!,
        ),
      );
      final c = Character(
        'human',
        f.root,
        f.joints,
        f.rest,
        f.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      restPose(c);
      final clip = buildClip(moveById(_move)!, c);
      final tall = f.hipsY * 2.75;
      final cam = Camera(yaw: _yaw * math.pi / 180, pitch: 0, fov: 8);
      cam.position =
          Vector3(0, tall / 3, 0) -
          cam.forward * (tall / 2 / math.tan(4 * math.pi / 180));
      for (var i = 0; i < _frames; i++) {
        clip.apply(clip.duration * i / _frames);
        updateSkins(c.root);
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(c.root);
        await _save(
          shot(scene, cam, 400, 400, floor: 5 / 6),
          '${who}_${'$i'.padLeft(2, '0')}.png',
        );
        scene.root.children.remove(c.root);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
