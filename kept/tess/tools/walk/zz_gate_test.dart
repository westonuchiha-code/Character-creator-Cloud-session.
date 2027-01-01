import 'dart:math' as math;
import 'dart:ui';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
import 'support/player.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('r', () async {
    final view = await WorldView.load(exported);
    final s = Session(view)..shape(const Size(412, 620), () => const []);
    final w = s.world;
    w.box = null;
    w.story..clockSet = true..momCalled = true..offered = true..you = 'Nico'..rival = 'Dex';
    w.picked('fireCat');
    w.story.won = true;
    w.team.first!.hp = 0;
    // (Before and after a narrow point: everywhere in the two towns by what is thin.)
    for (final (id, cx, cz, half) in [('town', 26.8, -4.7, 7.0), ('town', 0.0, 0.0, 40.0), ('town_2', 0.0, 0.0, 45.0)]) {
      w.goTo(id, 'start_0');
      w.box = null;
      final place = w.place, q = place.solids, r = math.Random(7);
      var n = 0, near = 0, runs = 0, bad = 0, dist = 0.0;
      final where = <String>[];
      for (var run = 0; run < 400; run++) {
        final x = cx - half + r.nextDouble() * 2 * half, z = cz - half + r.nextDouble() * 2 * half;
        final y = q.floorBelow(x, z, 30)?.y;
        if (y == null || y > 14 || q.within(x, z, .3) != (x, z)) continue;
        final (ox, oz) = q.pushOut(x, z, .24, y + .3, y + 1.6);
        if ((ox - x).abs() + (oz - z).abs() > 1e-6) continue;
        w.goTo(id, 'start_0');
        w.box = null;
        w.you..x = x..z = z..y = y..facing = r.nextDouble() * 6.28;
        final k = w.you.facing;
        s.view.walking.yaw = k + math.pi + (r.nextDouble() - .5);
        runs++;
        var b = 0;
        for (var i = 0; i < 90 && identical(w.place, place); i++) {
          final h = s.heading, mx = math.sin(k), mz = math.cos(k);
          final right = mx * math.cos(h) - mz * math.sin(h), fwd = mx * math.sin(h) + mz * math.cos(h);
          s.advance(1 / 60, Asked(x: right, z: fwd, run: true));
          if (w.box != null) w.box = null;
          if (i < 12) continue;
          n++;
          final c = s.view.camera.position, u = w.you;
          final d = math.sqrt(math.pow(c.x - u.x, 2) + math.pow(c.y - u.y - 1.4, 2) + math.pow(c.z - u.z, 2));
          dist += d;
          if (d < .8) { near++; if (b++ == 0) { bad++; if (where.length < 14) where.add('${u.x.toStringAsFixed(1)} ${u.z.toStringAsFixed(1)} ${d.toStringAsFixed(2)} far ${s.view.walking.distance.toStringAsFixed(2)}'); } }
        }
      }
      print('NN $id $half: of $n near $near, runs $bad of $runs, mean ${(dist / n).toStringAsFixed(2)} $where');
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
