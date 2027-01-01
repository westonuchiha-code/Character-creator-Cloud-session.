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

const out = '/tmp/scratch/t2';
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

    const wides = [(ui.Size(720, 450), 1440, 900), (ui.Size(412, 612), 824, 1224)];
    Future<void> shot2(String n) async {
      final (sz, pw, ph) = wides[tallOne ? 1 : 0];
      final bare = await r.renderImage(s.scene, s.camera, worldOptions, width: pw, height: ph);
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)..drawImage(bare, ui.Offset.zero, ui.Paint()..colorFilter = tinted(s.tint));
      c.scale(ratio);
      HudPainter(hud, () => w.box, () => s.battle, () => s.black, () => s.time, ratio, null, ValueNotifier(0)).paint(c, sz);
      final img = await rec.endRecording().toImage(pw, ph);
      File('$out/$n.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      final e = s.camera.position;
      print('NN $n you ${w.you.x.toStringAsFixed(1)} ${w.you.z.toStringAsFixed(1)} eye ${e.x.toStringAsFixed(1)} ${e.y.toStringAsFixed(1)} ${e.z.toStringAsFixed(1)} yaw ${s.camera.yaw.toStringAsFixed(2)} pitch ${s.camera.pitch.toStringAsFixed(2)}');
    }
    s.shape(wides[tallOne ? 1 : 0].$1, () => const []);
    if (doors) {
      for (final (id, at) in const [('plum_house','start_0'),('ochre_house','start_0'),('store_inside','start_0'),('heal_inside','start_0'),('plum_bedroom','start_0'),('plum_house','start_1'),('home_downstairs','start_0'),('home_downstairs','start_1'),('home_bedroom','start_0'),('lab_inside','start_0'),('rival_house','start_0'),('rival_bedroom','start_0'),('gamer_house','start_0'),('neighbour_house','start_0'),('couple_house','start_0'),('couple_bedroom','start_0')]) {
        if (w.places[id]?.spot(at) == null) { print('NN no $id $at'); continue; }
        w..box = null..black = 0..goTo(id, at);
        run(.8); w.box = null; w.black = 0;
        await shot2('d_${id}_$at');
      }
      return;
    }
    if (walked) {
      for (final (id, who, by) in const [
        ('store_inside', 'shop_clerk', [(1.0, 1.9)]), ('store_inside', 'shop_customer', [(-.7, 2.0)]),
        ('heal_inside', 'heal_keeper', [(-3.5, .8)]), ('heal_inside', 'heal_friends', [(4.5, 1.6)]),
        ('heal_inside', 'heal_bench', [(-5.5, 1.4)]), ('heal_inside', 'heal_visitor', [(-1.5, 2.0)]),
        ('ochre_house', 'ochre_sitter', [(0.0, 1.5)]), ('ochre_house', 'ochre_keeper', [(-1.5, 2.0)]),
        ('plum_house', 'plum_sewer', [(0.2, 1.6), (2.4, .6)]), ('plum_house', 'plum_sitter', [(-2.4, 1.0)]),
      ]) {
        w..box = null..goTo(id, 'start_0');
        run(.6);
        final p = Player(w, [for (final (x, z) in by) Go(x, z), TalkTo(who), Rest(1.5)]);
        try { for (var i = 0; !p.done && i < 2400; i++) s.advance(1 / 60, asPushed(p.play(1 / 60), s)); } catch (e) { print('NN $who $e'); }
        await shot2('w_$who');
      }
      return;
    }
    for (final p in w.people.where((p) => const ['heal_inside','store_inside','ochre_house','plum_house'].contains(p.place)).toList()) {
      await talk(p, 'skip');
      if (w.box == null) { print('NN none ${p.id}'); continue; }
      run(1.5);
      await shot2('c_${p.id}');
    }
  }, timeout: const Timeout.factor(20));
}
