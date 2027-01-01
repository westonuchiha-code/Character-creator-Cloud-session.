import 'dart:io';
import 'dart:ui' as ui;
import 'package:bomb_yard/src/scene/effects_view.dart';
import 'package:bomb_yard/src/scene/game_view.dart';
import 'package:bomb_yard/src/sim/game.dart';
import 'package:bomb_yard/src/sim/level.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
void main() => test('b', () async {
  await GpuRenderer.prepare();
  final r = GpuRenderer();
  Future<ui.Image> no() => throw 0;
  final file = (String p) => File('assets/exports/$p').readAsBytes();
  final view = await GameView.load(file);
  const names = ['blast_small','blast_medium','vape_fire_small','bomb_throw_explosion','gun_fire_hit'];
  final game = Game(Level.shuffled(levels[0], 3));
  await view.show(game);
  view.frame(1.15);
  view.camera..fov = 17;
  for (final n in names) {
    final fx = await EffectsView.load([n], file);
    view.scene.root.add(fx.root);
    for (final z in [-4.0]) { for (var x = -2; x <= 2; x++) fx.play(n, Vector3(x.toDouble(), 0.5, z)); }
    for (var z = -4; z <= 0; z += 1) { fx.play(n, Vector3(0, 0.5, z.toDouble())); }
    final rec = ui.PictureRecorder(); final c = ui.Canvas(rec);
    for (var i = 0; i < 6; i++) {
      fx.advance(i == 0 ? 0.06 : 0.12, view.camera);
      final img = await r.renderImage(view.scene, view.camera, RenderOptions.clean.copyWith(drawDistance: 200, fog: false), width: 320, height: 280);
      c.drawImage(img, ui.Offset(i * 320, 0), ui.Paint());
    }
    final d = await (await rec.endRecording().toImage(1920, 280)).toByteData(format: ui.ImageByteFormat.png);
    File('${const String.fromEnvironment('OUT')}/bl_$n.png').writeAsBytesSync(d!.buffer.asUint8List());
    view.scene.root.children.remove(fx.root);
  }
});
