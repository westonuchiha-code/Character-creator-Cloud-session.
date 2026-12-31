import 'dart:math' as math;

import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/people.dart';
import 'package:creature_collector/src/world/walker.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    "you and what follows you stay in the town, at every edge",
    () async {
      // (With no road on from it.)
      final view = await WorldView.load(exported, joined: const []);
      final w = view.world;
      const across = 60.0, along = 70.0;
      // (The land in the file goes well past them.)
      expect(w.places['town']!.solids.floorBelow(-3, -75, 3), isNotNull);
      var reached = 0, tried = 0, furthest = 0.0;
      var out = 0, sided = 0;
      for (final kind in const ['fireCat', 'giantCrab', 'thornyGiant']) {
        for (final (dx, dz) in const [(0, -1), (0, 1), (-1, 0), (1, 0)]) {
          final most = dx == 0 ? along : across;
          final side = dx == 0 ? across : along;
          for (var on = -side + 3; on < side; on += 7) {
            w
              ..story.you = 'Nico'
              ..story.momCalled = true
              ..goTo('lab_inside', 'start_0')
              ..picked('waterCrab')
              ..story.won = true
              ..goTo('town', 'lab_door_out');
            // Inside the edge, where there is room to stand.
            final you = w.you, s = w.place.solids;
            var from = most - 7.0;
            (double, double) at() =>
                (dx == 0 ? on : dx * from, dx == 0 ? dz * from : on);
            bool free() {
              final (x, z) = at();
              final y = s.floorBelow(x, z, 4)?.y;
              if (y == null || w.place.deep(x, y, z)) return false;
              return s.pushOut(x, z, Walker.radius, y + 0.3, y + 1.6) == (x, z);
            }

            while (!free() && from > most - 12) {
              from -= 0.5;
            }
            if (!free()) continue;
            final (x, z) = at();
            you
              ..x = x
              ..z = z
              ..y = s.floorBelow(x, z, 4)!.y
              ..facing = math.atan2(dx.toDouble(), dz.toDouble());
            final f = w.follower = Follower(
              kind,
              x - dx * 2.0,
              you.y,
              z - dz * 2.0,
              you.facing,
            );
            view.advance(0);
            tried++;
            // Out as far as it goes, then along the edge both ways, and out
            // at a slant.
            var far = 0.0;
            for (final (mx, mz, t) in [
              (dx * 1.0, dz * 1.0, 4.0),
              (dz * 1.0, dx * 1.0, 2.0),
              (dz * -1.0, dx * -1.0, 3.0),
              (dx + dz * 0.7, dz + dx * 0.7, 2.0),
            ]) {
              final l = math.sqrt(mx * mx + mz * mz);
              for (var i = 0; i < t * 60; i++) {
                w.fight = null;
                w.advance(1 / 60, Wish(x: mx / l, z: mz / l, run: true));
                w.fight = null;
                far = math.max(far, dx * you.x + dz * you.z);
                // (Straight out, once it has had time: still at your side.)
                if (mx == dx && mz == dz && i > 180) {
                  out++;
                  if (f.beside) sided++;
                }
                expect(you.x.abs(), lessThanOrEqualTo(across));
                expect(you.z.abs(), lessThanOrEqualTo(along));
                expect(s.floorBelow(you.x, you.z, you.y + 1), isNotNull);
                expect(
                  math.max(f.x.abs() - across, f.z.abs() - along),
                  lessThanOrEqualTo(0),
                  reason: '$kind at $dx $dz $on',
                );
                furthest = math.max(
                  furthest,
                  math.max(f.x.abs() - across, f.z.abs() - along) + f.wide / 2,
                );
              }
            }
            if (far > most - Walker.radius - 0.01) reached++;
          }
        }
      }
      // ignore: avoid_print
      print(
        '$reached of $tried reached the edge, at your side there '
        '${(100 * sided / out).round()} of 100; half of what follows at most '
        '${furthest.toStringAsFixed(2)} m past it',
      );
      expect(reached, greaterThan(0));
    },
    skip: haveExports ? false : noExports,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
