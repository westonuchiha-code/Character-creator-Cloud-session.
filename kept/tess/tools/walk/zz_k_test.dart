import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/people.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

const out = '/tmp/scratch/road';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('n', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    Directory(out).createSync(recursive: true);
    final s = Session(await WorldView.load(exported))
      ..shape(const Size(960, 600), () => const []);
    final w = s.world;
    w.story
      ..clockSet = true
      ..momCalled = true
      ..you = 'Nico'
      ..rival = 'Dex'
      ..won = true;
    w.goTo('lab_inside', 'start_0'); w.picked('waterCrab');
    w.story.won = true;

    w.team.first!.hp = 0;
    w.clock.set(11, 0);
    Future<void> shot(String n) async {
      final img = await r.renderImage(
        s.view.scene,
        s.camera,
        worldOptions,
        width: 1440,
        height: 900,
      );
      File('$out/$n.png').writeAsBytesSync(
        (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
            .asUint8List(),
      );
      print(
        'NN $n ${w.place.id} ${w.you.x.toStringAsFixed(1)} ${w.you.y.toStringAsFixed(1)} ${w.you.z.toStringAsFixed(1)}',
      );
    }

    void go(double dx, double dz, double t, {bool run = false}) {
      for (var i = 0; i < t * 60; i++) {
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

    void put(String id, double x, double z, double y, double face) {
      w.goTo(id, 'start_0');
      w.you
        ..x = x
        ..z = z
        ..y = w.place.solids.floorBelow(x, z, y)!.y
        ..facing = face;
      w.follower!
        ..through(w.you)
        ..settle(w.you, w.place);
      s.advance(1 / 60, const Asked());
      s.view.walking.yaw = face - math.pi;
      s.advance(1 / 60, const Asked());
    }

  

  // (Set as grown.)
  w.goTo('road_1', 'start_0'); s.advance(1/60, const Asked());
  final you = w.you; w.follower = Follower('giantCrab', you.x, you.y, you.z, you.facing)..through(you); s.view.advance(0); w.goTo('road_1', 'start_0');
  for (var i = 0; i < 4; i++) { go(0, i == 0 ? 0 : -1, 1.0); w.fight = null; await shot('k$i'); }
}, timeout: const Timeout.factor(10)); }
