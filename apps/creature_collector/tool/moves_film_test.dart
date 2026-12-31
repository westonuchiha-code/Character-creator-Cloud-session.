// Films how you move, from the side, for looking at (nothing is changed):
//   OUT=<folder> CLIPS=1234 flutter test --enable-impeller \
//     --enable-flutter-gpu tool/moves_film_test.dart
// 1 standing, 2 walk and stop, 3 turns, 4 walk, run, walk. Each clip's folder
// gets s*.png (12 a second) and m*.png (20 a second).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';

final out = Platform.environment['OUT'] ?? 'build/moves';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('films the moves', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    final s = Session(await WorldView.load(exported))
      ..shape(const Size(960, 540), () => const []);
    final w = s.world;
    w.story
      ..clockSet = true
      ..momCalled = true
      ..you = 'Nico'
      ..rival = 'Dex';
    w.clock.set(11, 0);
    w.goTo('town', 'home_door_out');

    const cx = 12.0, cz = 22.0;
    void put(double x, double z, double f) {
      w.goTo('town', 'home_door_out');
      s.advance(1 / 60, const Asked());
      w.you
        ..x = x
        ..z = z
        ..y = w.place.solids.floorBelow(x, z, 3)!.y
        ..facing = f;
      w.you.speed = 0;
      w.box = null;
      // (Settled: a second before the film.)
      for (var i = 0; i < 90; i++) {
        s.advance(1 / 60, const Asked());
      }
      print(
        'put ${w.place.id} ${w.you.x} ${w.you.z} black ${w.black} ${w.box} ringing ${w.ringing} head ${s.heading}',
      );
    }

    final only = Platform.environment['CLIPS'] ?? '1234';
    Future<void> film(
      int n,
      List<(double, double, double, bool)> what, {
      bool follow = false,
      double fx = cx,
      double fz = cz,
      double from = 4.3,
    }) async {
      if (!only.contains('$n')) {
        return;
      }
      var k = 0, a = 0, b = 0;
      final y = w.you.y;
      for (final (t, dx, dz, run) in what) {
        for (var i = 0; i < (t * 60).round(); i++, k++) {
          if (k % 5 == 0 || k % 3 == 0) {
            final c = Camera(
              position: Vector3(
                follow ? w.you.x : fx,
                y + 1.25,
                (follow ? w.you.z : fz) + from,
              ),
              pitch: -.09,
              fov: 32,
            );
            s.view.ground().look!(c);
            final img = await r.renderImage(
              s.view.scene,
              c,
              worldOptions,
              width: 960,
              height: 540,
            );
            final png = (await img.toByteData(format: ui.ImageByteFormat.png))!
                .buffer
                .asUint8List();
            if (k % 5 == 0)
              File('$out/c$n/s${(a++).toString().padLeft(3, '0')}.png')
                  .writeAsBytesSync(png);
            if (k % 3 == 0)
              File('$out/c$n/m${(b++).toString().padLeft(3, '0')}.png')
                  .writeAsBytesSync(png);
            if (k % 15 == 0)
              print(
                '$n ${(k / 60).toStringAsFixed(2)} x ${w.you.x.toStringAsFixed(2)} z ${w.you.z.toStringAsFixed(2)} v ${w.you.speed.toStringAsFixed(2)} f ${w.you.facing.toStringAsFixed(2)}',
              );
          }
          final h = s.heading;
          s.advance(
            1 / 60,
            Asked(
              x: dx * math.cos(h) - dz * math.sin(h),
              z: dx * math.sin(h) + dz * math.cos(h),
              run: run,
            ),
          );
        }
      }
      print('clip $n sheet frames $a gif frames $b');
    }

    for (var i = 1; i < 5; i++) {
      Directory('$out/c$i').createSync(recursive: true);
    }
    const e = math.pi / 2;
    put(cx, cz, e);
    await film(1, [(3, 0, 0, false)]);
    put(cx - 1.3, cz, e);
    await film(2, [(.5, 0, 0, false), (1.6, 1, 0, false), (.9, 0, 0, false)]);
    put(cx - 1.0, cz, e);
    await film(3, [
      (.8, 1, 0, false),
      (.8, 0, -1, false),
      (1.4, 0, 1, false),
    ], from: 4.8);
    put(cx - 4, cz, e);
    await film(4, [
      (.9, 1, 0, false),
      (1.2, 1, 0, true),
      (.9, 1, 0, false),
    ], follow: true);
  }, timeout: const Timeout.factor(12));
}
