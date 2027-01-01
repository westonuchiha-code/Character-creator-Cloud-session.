import 'dart:math' as math;

import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/people.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'wherever you are put down, what follows you is never in front of you',
    () async {
      final view = await WorldView.load(exported);
      final s = Session(view);
      final w = view.world
        ..story.you = 'Nico'
        ..story.momCalled = true
        ..story.clockSet = true
        ..goTo('lab_inside', 'start_0')
        ..picked('waterCrab')
        ..story.won = true;
      final faults = <String>[];
      for (final size in const [Size(412, 612), Size(451, 393)]) {
        s.shape(size, () => const []);
        // (Every spot one is put at: the rooms' marks, and before each door.)
        for (final place in w.places.values) {
          for (final spot in place.spots) {
            final out = spot.name.endsWith('_out');
            if (!out && !spot.name.startsWith('start_')) continue;
            // (Not used: it stands off the land.)
            if (place.id == 'town' && !out) continue;
            // (Nor these, until there is somewhere to come from.)
            if (place.id == 'town_2' && spot.name == 'start_1') continue;
            if (place.id == 'town_2' && spot.name == 'start_2') continue;
            // (The small ones hide nobody.)
            for (final kind in const [
              'fireCat',
              'burningPanther',
              'giantCrab',
              'thornyGiant',
            ]) {
              if (!place.outdoor && view.sizeOf(kind) >= 1.5) continue;
              w
                ..box = null
                ..fight = null
                ..goTo(place.id, spot.name)
                ..ringing = null;
              final you = w.you;
              w.follower = Follower(kind, you.x, you.y, you.z, you.facing)
                ..through(you);
              view.advance(0);
              w.goTo(place.id, spot.name);
              w.ringing = null;
              final at = '$kind ${place.id} ${spot.name} ${size.width}';
              final f = w.follower!;
              var covers = 0, late = f.hidden;
              final (dx, dz) = (math.sin(you.facing), math.cos(you.facing));
              for (var i = 0; i < 60 * 3; i++) {
                final go = i < 60 ? 0.0 : 1.0;
                s.advance(1 / 60, asPushed(Asked(x: dx * go, z: dz * go), s));
                if (w.place.id != place.id || w.black > 0) break;
                w.fight = null;
                final tall = view.sizeOf(kind);
                if (f.hidden) continue;
                final c = s.camera;
                (double, double) seen(double x, double z) {
                  final px = x - c.position.x, pz = z - c.position.z;
                  return (
                    px * math.cos(c.yaw) - pz * math.sin(c.yaw),
                    -px * math.sin(c.yaw) - pz * math.cos(c.yaw),
                  );
                }

                final (fx, ff) = seen(f.x, f.z);
                final (yx, yf) = seen(w.you.x, w.you.z);
                // (How far beside it the line of sight to you goes by.)
                if (ff > 0 &&
                    ff < yf - 0.2 &&
                    (yx / yf * ff - fx).abs() < f.wide / 2 &&
                    tall > 0.9) {
                  covers++;
                }
              }
              if (covers > 0 || late) {
                faults.add('$at: covers $covers, ${late ? 'late' : ''}');
              }
            }
          }
        }
      }
      // ignore: avoid_print
      print(faults.join('\n'));
      expect(faults.where((f) => !f.contains('covers 0')), isEmpty);
    },
    skip: haveExports ? false : noExports,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
