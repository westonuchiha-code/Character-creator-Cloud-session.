import 'dart:io';
import 'dart:ui' as ui;

import 'package:creature_collector/src/scene/person_view.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() => test('p', () async {
  await GpuRenderer.prepare();
  var row = 0;
  for (final (m, d) in const [
    ('jump', 1.1),
    ('jumpBigForward', 2.3),
    ('fall', 1.0),
    ('land', 0.9),
  ]) {
    final scene = Scene(sky: 0xFF50585C, ambient: 0xFF909090);
    for (var i = 0; i < 12; i++) {
      final p = await PersonView.load(await exported('you.glb'));
      p.stand((i - 5.5) * 1.15, 0, 0, 1.0);
      p.advance(0.001, move: m);
      p.advance(0.3, move: m, pace: d * i / 11 / 0.3);
      scene.root.add(p.root);
    }
    final c = Camera(fov: 20, near: 0.1)..position = Vector3(0, 1.4, 24);
    final img = await GpuRenderer().renderImage(
      scene,
      c,
      RenderOptions.clean.copyWith(drawDistance: 60, fog: false),
      width: 1900,
      height: 480,
    );
    File('/tmp/scratch/pose${row++}.png')
        .writeAsBytesSync(
          (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
              .asUint8List(),
        );
  }
});
