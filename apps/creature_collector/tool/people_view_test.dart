// The people beside each other, front and back, for a look:
//   flutter test --enable-impeller --enable-flutter-gpu
//     tool/people_view_test.dart --dart-define=WHO=you,professor OUT=<file>
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:creature_collector/src/scene/person_view.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';

void main() => test('people', () async {
  await GpuRenderer.prepare();
  const who = String.fromEnvironment('WHO', defaultValue: 'you');
  const out = String.fromEnvironment('OUT', defaultValue: 'build/people.png');
  final names = who.split(',');
  final scene = Scene(sky: 0xFF50585C, ambient: 0xFF909090);
  for (final (i, n) in names.indexed) {
    for (final back in const [false, true]) {
      final p = await PersonView.load(await exported('$n.glb'));
      p
        ..stand(
          (i * 2 + (back ? 1 : 0) - names.length + 0.5) * 0.95,
          0,
          0,
          back ? math.pi : 0.25,
        )
        ..advance(
          0.3,
          move: const String.fromEnvironment('MOVE', defaultValue: 'idle'),
        );
      scene.root.add(p.root);
    }
  }
  final c = Camera(fov: 26, near: 0.1)
    ..position = Vector3(0, 1.0, 1.15 + names.length * 2.6);
  final img = await GpuRenderer().renderImage(
    scene,
    c,
    RenderOptions.clean.copyWith(drawDistance: 60, fog: false),
    width: 460 * names.length,
    height: 620,
  );
  final d = await img.toByteData(format: ui.ImageByteFormat.png);
  File(out).writeAsBytesSync(d!.buffer.asUint8List());
});
