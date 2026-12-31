// The heroine, made only of the Character and Weapon Creators' pieces.
// Writes heroine.png and her saved design, heroine.json, to OUT.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_picture/people.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _cast = bool.fromEnvironment('CAST');

void main() {
  test('heroine', () async {
    const cw = 420, ch = 640;
    final views = [
      (heroine, 'idle', 0.3, 0.45, false),
      (heroine, 'idle', 0.3, math.pi + 0.35, false),
      (heroine, 'idle', 0.3, 0.3, true),
      (heroine, 'run', 0.3, math.pi - 0.6, false),
      (heroine, 'jumpBig', 0.42, math.pi + 0.5, false),
      (heroine, 'vapeCast', 0.5, 0.7, false),
      (teacher, 'idle', 0.3, 0.45, false),
      (teacher, 'idle', 0.3, 0.3, true),
      (teacher, 'vapeCast', 0.5, 0.7, false),
    ];
    if (_cast) {
      views
        ..clear()
        ..addAll([
          for (final d in castDesigns.reversed.take(9))
            (d, 'idle', 0.3, 0.4, false),
        ]);
    }
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final faceted = FacetLook.named('ps1');
    for (final (i, (d, move, at, yaw, close)) in views.indexed) {
      final c = await instantiateFacet(
        FacetModel.holding(d.toSpec(), faceted, right: d.rightHand != null),
      );
      if (d.rightHand case final held?) {
        attachWeapon(c, await instantiateWeapon(buildWeaponModel(held)!));
      }
      final m = moveById(move)!;
      final rig = Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      buildClip(m, rig).apply(m.duration * at);
      c.animate(0);
      final scene = Scene(sky: 0xFFE9DCC8, fogNear: 50, fogFar: 90)
        ..root.add(c.root);
      final h = c.model.spec.height;
      final cam = Camera(yaw: yaw, pitch: -0.08, fov: 26);
      final span = close ? h * 0.42 : h * 1.6;
      cam.position =
          Vector3(
            0,
            close ? h * 0.92 : h * (move == 'jumpBig' ? 1.45 : 0.62),
            0,
          ) -
          cam.forward * (span / 2 / math.tan(13 * math.pi / 180));
      canvas
        ..save()
        ..translate((i % 3) * cw * 1.0, (i ~/ 3) * ch * 1.0)
        ..clipRect(ui.Rect.fromLTWH(0, 0, cw * 1.0, ch * 1.0));
      Renderer().paint(
        canvas,
        ui.Size(cw * 1.0, ch * 1.0),
        scene,
        cam,
        faceted.render.copyWith(fog: false),
      );
      canvas.restore();
      if (_cast) print('$i ${d.name}');
    }
    final img = await rec.endRecording().toImage(
      math.min(3, views.length) * cw,
      (views.length / 3).ceil() * ch,
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/${_cast ? 'elders' : 'heroine'}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
    if (_cast) return;
    for (final (id, d) in [('heroine', heroine), ('teacher', teacher)]) {
      File('$_out/$id.character.json').writeAsStringSync(
        const JsonEncoder.withIndent(' ').convert(d.toJson()),
      );
      // It loads back as it was saved.
      expect(
        jsonEncode(CharacterDesign.fromJson(d.toJson()).toJson()),
        jsonEncode(d.toJson()),
      );
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
