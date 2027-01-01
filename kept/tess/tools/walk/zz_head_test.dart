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
    final s = Session(view)..shape(const Size(677, 590), () => const []);
    final w = s.world;
    w.box = null;
    w.story..clockSet = true..momCalled = true..offered = true..you = 'Nico'..rival = 'Dex';
    w.picked('fireCat');
    w.story.won = true;
    w.team.first!.hp = 0;
    for (final id in ['town', 'road_1', 'town_2']) {
      w.goTo(id, 'start_0');
      w.box = null;
      final place = w.place, q = place.solids, r = math.Random(4);
      var n = 0, hidden = 0, chest = 0, swing = 0.0, dist = 0.0, jump = 0.0;
      final where = <String>[];
      for (var run = 0; run < 260; run++) {
        final x = -45 + r.nextDouble() * 90, z = (id == 'road_1' ? -90 + r.nextDouble() * 180 : -50 + r.nextDouble() * 90);
        final y = q.floorBelow(x, z, 30)?.y;
        if (y == null || y > 14 || q.within(x, z, .3) != (x, z)) continue;
        final (ox, oz) = q.pushOut(x, z, .24, y + .3, y + 1.6);
        if ((ox - x).abs() + (oz - z).abs() > 1e-6) continue;
        // near something high
        if (id != 'road_1' && ![for (var a = 0; a < 8; a++) q.clear(x, y + 2.6, z, x + 3 * math.cos(a * .785), y + 2.6, z + 3 * math.sin(a * .785))].any((c) => c < 1)) continue;
        w.goTo(id, 'start_0');
        w.box = null;
        w.you..x = x..z = z..y = y..facing = r.nextDouble() * 6.28;
        final k = w.you.facing;
        s.view.walking.yaw = k + math.pi + (r.nextDouble() - .5);
        Offset? was;
        var yaw = s.view.walking.yaw, d0 = s.view.walking.distance;
        for (var i = 0; i < 60 && identical(w.place, place); i++) {
          // straight on by the map: stick turned back from the camera's heading
          final h = s.heading, mx = math.sin(k), mz = math.cos(k);
          final right = mx * math.cos(h) - mz * math.sin(h), fwd = mx * math.sin(h) + mz * math.cos(h);
          s.advance(1 / 60, Asked(x: right, z: fwd, run: true));
          if (w.box != null) w.box = null;
          if (i < 12) { d0 = s.view.walking.distance; continue; }
          n++;
          final c = s.view.camera.position, u = w.you;
          bool sees(double up) => q.clear(c.x, c.y, c.z, u.x, u.y + up, u.z) == 1;
          dist += s.view.walking.distance;
          jump = math.max(jump, (s.view.walking.distance - d0).abs()); d0 = s.view.walking.distance;
          if (!sees(1.4)) chest++;
          if (!sees(1.72)) { hidden++; if (where.length < 8 && (where.isEmpty || !where.last.startsWith(run.toString()))) where.add('$run ${u.x.toStringAsFixed(1)} ${u.z.toStringAsFixed(1)}'); }
        }
      }
      print('NN $id of $n: head hidden $hidden, chest $chest, mean far ${(dist / n).toStringAsFixed(2)}, most jump ${jump.toStringAsFixed(2)} $where');
    }
  });
}
