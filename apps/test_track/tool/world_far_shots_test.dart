// A big world seen from high up, as the game draws it (tiles in full
// near, their light versions farther off, far blocks beyond), four ways
// round, at each time asked for:
//
//   flutter test tool/world_far_shots_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=FOLDER=<folder> \
//     --dart-define=MAP=<map file> --dart-define=OUT=<folder>
//
// AT=<x,height,z> the eye (over the middle, 45 m up); HOURS=13,18.5,0;
// VIEWS=<degrees,...> the four ways it looks (all round);
// NEAR=<metres> how far tiles are in full (the game's own if left out),
// DOWN=<degrees> how far the camera looks down (14); NAME=<sheet's>.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/scene/world/world_streamer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a big world from high up', () async {
    const folder = String.fromEnvironment('FOLDER');
    const mapFile = String.fromEnvironment('MAP');
    const out = String.fromEnvironment('OUT');
    const name = String.fromEnvironment('NAME', defaultValue: 'far');
    const near = int.fromEnvironment('NEAR');
    const down = int.fromEnvironment('DOWN', defaultValue: 14);
    final at = [
      for (final v in const String.fromEnvironment(
        'AT',
        defaultValue: '0,45,0',
      ).split(','))
        double.parse(v),
    ];
    await GpuRenderer.prepare();
    const own = WorldBudgets();
    final s = await WorldStreamer.open(
      const FolderSource(folder),
      mapFile,
      gpu: GpuRenderer.enabled && GpuRenderer.available,
      budgets: WorldBudgets(
        nearRadius: near == 0 ? own.nearRadius : near.toDouble(),
      ),
    );
    addTearDown(s.dispose);
    s.clock.hoursPerSecond = 0;
    final r = GpuRenderer();
    final scene = Scene()..root.add(s.root);
    final options = RenderOptions.clean.copyWith(
      drawDistance: s.budgets.drawDistance,
    );
    const w = 960, h = 540;
    final shots = <ui.Image>[];
    final turns = const String.fromEnvironment(
      'VIEWS',
      defaultValue: '43,133,223,313',
    ).split(',').map(double.parse).toList();
    final hours = const String.fromEnvironment(
      'HOURS',
      defaultValue: '13,18.5,0',
    ).split(',').map(double.parse).toList();
    for (final hour in hours) {
      s.clock.hour = hour;
      await s.settle(at[0], at[2]);
      for (var k = 0; k < 4; k++) {
        final camera = Camera()
          ..position = Vector3(at[0], at[1], at[2])
          ..yaw = turns[k] * math.pi / 180
          ..pitch = -down * math.pi / 180;
        ui.Image? image;
        // (Twice: what is new to the card is there the second time.)
        for (var i = 0; i < 2; i++) {
          s.show(scene, camera, w / h);
          final rec = ui.PictureRecorder();
          r.paint(
            ui.Canvas(rec),
            ui.Size(w * 1.0, h * 1.0),
            scene,
            camera,
            options,
          );
          image = await rec.endRecording().toImage(w, h);
        }
        shots.add(image!);
        // ignore: avoid_print
        print(
          'hour $hour view $k: ${r.stats.drawCalls} draws, '
          '${s.shownTriangles} triangles; ${s.measure()}; blocks on screen '
          '${s.blockIds.entries.where((e) => e.value).map((e) => e.key)}',
        );
        expect(s.error, isNull);
      }
    }
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (i, image) in shots.indexed) {
      canvas.drawImage(
        image,
        ui.Offset((i % 4) * w * 1.0, (i ~/ 4) * h * 1.0),
        ui.Paint(),
      );
    }
    final sheet = await rec.endRecording().toImage(w * 4, h * hours.length);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 15)));
}
