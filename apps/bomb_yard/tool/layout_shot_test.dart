// Pictures of shuffled levels, drawn from the exports.
// --dart-define=SEED=3 --dart-define=OUT=<folder>
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:bomb_yard/src/scene/board.dart';
import 'package:bomb_yard/src/sim/level.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
  const seed = int.fromEnvironment('SEED', defaultValue: 3);
  test('layouts', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final read = File.new;
    final board = await Board.load(
      read('assets/exports/yard.glb').readAsBytesSync(),
      read('assets/exports/pieces.glb').readAsBytesSync(),
    );
    final people = {
      for (final k in ['slow', 'quick', 'hunter', 'player'])
        if (File('assets/exports/$k.glb').existsSync())
          k: File('assets/exports/$k.glb').readAsBytesSync(),
    };
    Directory(out).createSync(recursive: true);
    for (final (i, rules) in levels.indexed) {
      final level = Level.shuffled(rules, seed + i);
      final scene = Scene();
      if (board.sky case final s?) scene.sky = s;
      scene.root.add(board.build(level));
      Future<void> stand(String kind, Spot at) async {
        final bytes = people[kind];
        if (bytes == null) return;
        final m = await loadGltfModel(bytes, name: kind);
        (Animator(m.animations)..play('idle')).update(0.2);
        scene.root.add(
          Node(position: Board.placeOf(rules, at), children: [m.node]),
        );
      }

      for (final e in level.enemies) {
        await stand(e.kind, e.at);
      }
      await stand('player', Level.start);
      final far = math.max(rules.width / 1.15, rules.depth / 0.92) + 2.0;
      final camera = Camera(
        position: Vector3(0, far * 1.16, far * 0.66),
        yaw: 0,
        pitch: -1.06,
        fov: 46,
      );
      board.follow(camera);
      ui.Image? img;
      for (var k = 0; k < 2; k++) {
        img = await renderer.renderImage(
          scene,
          camera,
          RenderOptions.clean.copyWith(drawDistance: 200, fog: false),
          width: 1240,
          height: 1080,
        );
      }
      final png = await img!.toByteData(format: ui.ImageByteFormat.png);
      File('$out/level${i + 1}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
