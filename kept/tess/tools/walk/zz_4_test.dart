import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/people.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
import 'support/player.dart';

const out = '/tmp/scratch/four';
const walked = bool.fromEnvironment('WALK'), tallOne = bool.fromEnvironment('TALL'), doors = bool.fromEnvironment('DOORS');
const only = String.fromEnvironment('ROOMS', defaultValue: 'heal_inside,store_inside,ochre_house,plum_house,town_2');
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('n', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    Directory(out).createSync(recursive: true);
    final t = Stopwatch()..start();
    final view = await WorldView.load(exported);
    print('NN load ${t.elapsedMilliseconds} ms, rss ${ProcessInfo.currentRss >> 20} MB');
    final hud = await Hud.load(exported);
    const size = ui.Size(720, 450);
    const ratio = 2.0;
    final s = Session(view)..shape(size, () => const []);
    final w = s.world;
    w.story
      ..clockSet = true
      ..momCalled = true
      ..you = 'Nico'
      ..rival = 'Dex';
    w.picked('fireCat');
    w.story.won = true;
    w.team.first!.hp = 0;
    w.clock.set(11, 0);
    Future<void> shot(String n) async {
      final bare = await r.renderImage(s.scene, s.camera, worldOptions, width: 1440, height: 900);
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawImage(bare, ui.Offset.zero, ui.Paint()..colorFilter = tinted(s.tint));
      c.scale(ratio);
      HudPainter(hud, () => w.box, () => s.battle, () => s.black, () => s.time, ratio, null, ValueNotifier(0)).paint(c, size);
      final img = await rec.endRecording().toImage(1440, 900);
      File('$out/$n.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      print('NN $n ${w.place.id} ${w.you.x.toStringAsFixed(1)} ${w.you.y.toStringAsFixed(1)} ${w.you.z.toStringAsFixed(1)} tris ${view.drawn}');
    }
    void run(double t, [Asked a = const Asked()]) { for (var i = 0; i < t * 60; i++) s.advance(1 / 60, a); }
    void put(String id, double x, double z, double y, double face) {
      w..box = null..goTo(id, 'start_0');
      final (px, pz) = w.place.solids.pushOut(x, z, .24, y + (w.place.outdoor ? .3 : .06), y + 1.6);
      w.you..x = px..z = pz..y = (w.place.solids.floorBelow(px, pz, y + .5)?.y ?? 99)..facing = face;
      w.follower!..through(w.you)..settle(w.you, w.place);
      s.advance(1 / 60, const Asked());
      s.view.walking.yaw = face - math.pi;
      run(.6);
    }
    Future<void> talk(Someone p, String n) async {
      // in front of them, or wherever they answer
      for (final far in const [1.0, 1.5, 1.9, .8]) {
        for (final off in const [0.0, .4, -.4, .8, -.8, 1.57, -1.57, 3.1]) {
          final a = p.facing + off;
          final (bx, bz) = p is Sleeper ? p.near(p.x, p.z + 1) : (p.x, p.z);
          final x = bx + math.sin(a) * far, z = bz + math.cos(a) * far;
          put(p.place, x, z, p.y, math.atan2(bx - x, bz - z));
          if (!w.place.outdoor && w.you.y > .03) continue;
          if ((w.you.x - x).abs() + (w.you.z - z).abs() > .15) continue;
          s.advance(1 / 60, const Asked(use: true));
          for (var i = 0; i < 90 && w.box == null && w.acting; i++) s.advance(1 / 60, const Asked());
          if (w.box == null) continue;
          run(1.3);
          return;
        }
      }
      print('NN nobody answers: $n');
    }

    for (final id in const ['lab_bench', 'lab_tubes', 'town_fence', 'town_lower']) {
      final p = w.people.firstWhere((p) => p.id == id), f = p.facing;
      // As you come up to them.
      final (x, z) = switch (id) { 'lab_bench' => (1.9, 2.6), 'lab_tubes' => (-3.4, 1.2), 'town_fence' => (-13.2, 13.0), _ => (22.6, 21.6) };
      put(p.place, x, z, p.y, math.atan2(p.x - x, p.z - z));
      w.box = null; run(1.0);
      await shot('$id-place');
      await talk(p, id);
      run(2.2);
      await shot('$id-talk');
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
