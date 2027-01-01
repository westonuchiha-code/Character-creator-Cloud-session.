import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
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
    w.picked('fireCat');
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

  

  final only = w.places['road_1']!.spot('exit_0')!;
  put('road_1', only.x + 0.3, only.z - 1.5, 4, math.pi); await shot('w0_sign');
  final p = w.people.firstWhere((p) => p.id == 'road_walker');
  // From in front of him, a little to the side.
  void there(double off) => put('road_1', p.x + off, p.z + 1.6, p.y + 1, math.pi);
  there(0.35);
  for (final (n, yaw) in const [('a', 0.5), ('b', 1.4), ('c', -1.2)]) { s.view.walking.yaw = yaw; s.advance(1/60, const Asked()); s.advance(1/60, const Asked()); await shot('w1_sits_$n'); }
  there(0.35); s.view.walking.yaw = -1.75;
  s.advance(1 / 60, const Asked(use: true));
  String was = ''; var n = 0, k = 0, t = 0.0, last = -9.0;
  while (n++ < 3000) {
    final b = w.box; final now = '${b is Saying ? b.page : ''}|${p.doing ?? ''}';
    if (now != was) { was = now; print('NN ${t.toStringAsFixed(2)} "$now" face ${p.facing.toStringAsFixed(2)} you ${w.you.x.toStringAsFixed(2)} ${w.you.z.toStringAsFixed(2)}'); }
    if (t - last >= .4 && k < 40 && (w.acting || p.doing != null)) { last = t; await shot('g${(k++).toString().padLeft(2, '0')}'); }
    s.advance(1 / 60, Asked(use: b is Saying && n % 40 == 0)); t += 1 / 60;
    if (w.box == null && !w.acting && n > 100) break;
  }
  await shot('w2_after');
}, timeout: const Timeout.factor(10)); }
