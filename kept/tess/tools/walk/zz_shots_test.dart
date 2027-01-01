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

  
  final e = w.places['town']!.spot('exit_0')!, l = w.places['road_1']!.spot('exit_0')!;
  put('town', e.x + 0.3, e.z + 9, 4, math.pi); go(0, -1, 2.5); await shot('1_leaving');
  for (var i = 0; w.place.id == 'town' && i < 30; i++) { go(0, -1, 0.2); }
  go(0, -1, 1.6); await shot('2_arriving');
  put('road_1', -4, 28.5, 8, math.pi); go(0, -1, 1.2); await shot('3_bank_from_below');
  put('road_1', -4, 19.0, 9, 0); s.view.walking.yaw = 1.2;
  for (var i = 0; w.leap == null && i < 300; i++) { go(0, 1, 1 / 60); }
  for (var i = 0; i < 6; i++) { go(0, 0, .22); await shot('4_jump$i'); }
  put('road_1', -4, 19.0, 9, 0);
  for (var i = 0; w.leap == null && i < 300; i++) { go(0, 1, 1 / 60); }
  go(0, 0, 1.6); await shot('5_landed'); go(0, 1, 1.5); await shot('5b_walks_on');
  put('road_1', l.x + 0.3, l.z - 9, 4, 0); go(0, 1, 3); await shot('6_back_to_town');
  for (var i = 0; w.place.id != 'town' && i < 40; i++) { go(0, 1, 0.2); }
  go(0, 1, 1.6); await shot('7_home_again');
  for (final id in const ['road_walker', 'road_jumper']) {
    final p = w.people.firstWhere((p) => p.id == id);
    put('road_1', p.x + 1.0 * math.sin(p.facing + .4), p.z + 1.0 * math.cos(p.facing + .4), p.y + 1, p.facing + .4 + math.pi);
    s.advance(1 / 60, const Asked(use: true));
    var n = 0, shots = 0; String was = '';
    while (n++ < 1500) {
      final b = w.box; final now = b is Saying ? b.page : (p.doing ?? '');
      if (now != was) { was = now; print('NN $id "$now"'); for (var i = 0; i < 66; i++) { s.advance(1 / 60, const Asked()); } if (now.isNotEmpty) await shot('8_${id}_${shots++}'); }
      s.advance(1 / 60, Asked(use: b is Saying && n % 20 == 0));
      if (w.box == null && !w.acting && n > 100) break;
    }
  }
}, timeout: const Timeout.factor(10)); }
