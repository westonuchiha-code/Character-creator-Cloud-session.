import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/clock.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/things.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  late Map<String, Place> places;
  var now = DateTime(2030, 5, 1, 22, 10);

  setUpAll(() async {
    if (!haveExports) return;
    places = {'bedroom': Place.read('bedroom', await exported('bedroom.glb'))};
  });

  void run(World w, List<Do> todo) {
    final p = Player(w, todo);
    var was = const Asked();
    while (!p.done) {
      const dt = 1 / 30;
      now = now.add(const Duration(milliseconds: 33));
      final a = p.play(dt);
      w.advance(
        dt,
        Wish(
          x: a.x,
          z: a.z,
          run: a.back,
          use: a.use && !was.use,
          up: a.z < -0.5 && was.z >= -0.5,
          down: a.z > 0.5 && was.z <= 0.5,
        ),
      );
      was = a;
    }
  }

  test('everything with words is there to be looked at', () {
    for (final MapEntry(key: id, value: said) in things.entries) {
      for (final type in said.keys) {
        expect(places[id]!.thing(type), isNotNull, reason: '$id: $type');
      }
    }
  }, skip: haveExports ? false : noExports);

  test('the clock is set at the wall, and keeps going', () {
    final w = World(places, clock: GameClock(now: () => now));
    run(w, [
      Go(1, 0),
      Go(2.3, -1.2),
      LookAt(wallClock),
      Read(),
      SetTo(7, 5),
      Pick('Yes'),
    ]);
    expect(w.clockSet, true);
    expect(w.clock.said, '7:05 in the morning');
    run(w, [Read()]);
    now = now.add(const Duration(hours: 13));
    expect(w.clock.time.hour, 20);
    // Asked again, "No" leaves it be.
    final kept = w.clock.ahead;
    run(w, [LookAt(wallClock), Read(), Pick('No')]);
    expect(w.clock.ahead, kept);
  }, skip: haveExports ? false : noExports);

  test('nobody gets out through the walls or the furniture', () {
    final w = World(places)..clockSet = true;
    const spots = [(-9.0, -9.0), (9.0, -9.0), (-9.0, 9.0), (9.0, 9.0)];
    for (final (x, z) in spots) {
      for (var i = 0; i < 400; i++) {
        w.you.advance(1 / 30, x / 9, z / 9, run: true);
      }
      expect(w.you.x.abs(), lessThan(3.6));
      expect(w.you.z.abs(), lessThan(2.25));
      expect(w.you.y, closeTo(0, 0.03));
    }
  }, skip: haveExports ? false : noExports);

  test('not downstairs before the clock is set', () {
    final w = World(places);
    for (var i = 0; i < 400 && w.box == null; i++) {
      final d = w.place.doors.single;
      final dx = d.x - w.you.x, dz = d.z - w.you.z;
      final far = dx.abs() + dz.abs();
      w.advance(1 / 30, Wish(x: dx / far, z: dz / far));
    }
    expect((w.box! as Saying).page, contains('clock'));
  }, skip: haveExports ? false : noExports);
}
