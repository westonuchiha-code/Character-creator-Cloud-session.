/// Round a corner, along a wall and through a gate the camera keeps off your
/// back: you are in the picture the whole way.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('you stay in the picture round corners and through gates', () async {
    final s = Session(await WorldView.load(exported));
    final w = s.world..box = null;
    w.story
      ..clockSet = true
      ..momCalled = true
      ..offered = true
      ..you = 'Nico'
      ..rival = 'Dex';
    w.picked('fireCat');
    w.story
      ..won = true
      ..parcel = true;
    final close = <String>[];
    for (final size in const [Size(412, 612), Size(451, 393)]) {
      s.shape(size, () => const []);
      for (final (id, x, z, way) in const [
        // Round the healing house, both ways.
        (
          'town_2',
          24.4,
          36.0,
          [
            (23.9, 35.5),
            (20.4, 35.5),
            (19.9, 35.0),
            (19.9, 24.5),
            (23.9, 20.5),
          ],
        ),
        (
          'town_2',
          26.5,
          17.0,
          [
            (25.5, 18.0),
            (25.5, 20.5),
            (20.0, 26.0),
            (20.0, 32.0),
            (17.5, 37.0),
          ],
        ),
        // Through the laboratory's gate, and along its bars.
        ('town', 14.0, -3.8, [(26.5, -3.8), (27.0, -4.8), (28.0, -6.3)]),
        // From among the shelves to the shop's door.
        ('store_inside', 0.1, 0.9, [(0.0, 3.0), (-0.4, 3.2)]),
      ]) {
        for (final run in const [false, true]) {
          w
            ..goTo(id, 'start_0')
            ..box = null;
          final you = w.you
            ..x = x
            ..z = z
            ..facing = math.atan2(way.first.$1 - x, way.first.$2 - z);
          you.y = w.place.solids.floorBelow(x, z, 30)?.y ?? you.y;
          s.view.walking.yaw = you.facing + math.pi;
          final p = Player(w, [
            for (final (gx, gz) in way) Go(gx, gz, run: run),
          ]);
          var n = 0;
          for (var i = 0; i < 60 * 40 && !p.done; i++) {
            s.advance(1 / 60, asPushed(p.play(1 / 60), s));
            if (w.place.id != id) break;
            if (i < 20) continue;
            final c = s.camera.position;
            final dx = c.x - you.x, dy = c.y - you.y - 1.4, dz = c.z - you.z;
            if (math.sqrt(dx * dx + dy * dy + dz * dz) > 0.8) continue;
            if (n++ == 0) {
              close.add(
                '$id to ${way.last}, ${run ? 'running' : 'walking'}, at '
                '${you.x.toStringAsFixed(1)} ${you.z.toStringAsFixed(1)}',
              );
            }
          }
          if (n > 0) close.last += ' for $n';
        }
      }
    }
    expect(close, isEmpty, reason: close.join('\n'));
  }, skip: haveExports ? false : noExports);
}
