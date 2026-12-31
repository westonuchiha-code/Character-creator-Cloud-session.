import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/scene/world_view.dart' show placeFiles;
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/clock.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/story.dart';
import 'package:creature_collector/src/world/things.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

/// From where you wake to the clock on the wall.
final toClock = [Go(-0.4, -2.3), Go(0.7, -2.5)];

void main() {
  late Map<String, Place> places;
  var now = DateTime(2030, 5, 1, 22, 10);

  setUpAll(() async {
    if (!haveExports) return;
    places = {
      for (final id in placeFiles)
        id: Place.read(id, await exported('$id.glb')),
    };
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
      for (final name in said.keys) {
        expect(places[id]!.thing(name), isNotNull, reason: '$id: $name');
      }
    }
  }, skip: haveExports ? false : noExports);

  test('the clock is set at the wall, and keeps going', () {
    final w = World(places, clock: GameClock(now: () => now));
    run(w, [...toClock, LookAt(wallClock), Read(), SetTo(7, 5), Pick('Yes')]);
    expect(w.story.clockSet, true);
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
    final w = World(places)..story.clockSet = true;
    const spots = [(-9.0, -9.0), (9.0, -9.0), (-9.0, 9.0), (9.0, 9.0)];
    for (final (x, z) in spots) {
      for (var i = 0; i < 400; i++) {
        w.you.advance(1 / 30, x / 9, z / 9, run: true);
      }
      expect(w.you.x.abs(), lessThan(3.3));
      expect(w.you.z.abs(), lessThan(3.05));
      // (On the floor, or down the stairs' well.)
      expect(w.you.y, inInclusiveRange(-2.61, 0.03));
    }
  }, skip: haveExports ? false : noExports);

  test('not downstairs before the clock is set', () {
    final w = World(places);
    run(w, [Go(-1.5, 1.2), Go(-1.6, 2.4), Go(-0.8, 2.5)]);
    expect((w.box! as Saying).page, contains('clock'));
    run(w, [Read()]);
    expect(w.place.id, 'home_bedroom');
  }, skip: haveExports ? false : noExports);

  test('out of the house and through the town to the lab', () {
    final w = World(places)
      ..story.clockSet = true
      ..story.momCalled = true
      ..goTo('home_downstairs', 'start_1');
    run(w, [Go(-0.5, 3.6), Rest(1)]);
    expect(w.place.id, 'town');
    // A locked door says so.
    run(w, [Go(-25, 18.9), Go(-25, 14), Go(-30.8, 9), Go(-30.8, 4.6)]);
    expect(w.before?.name, 'gamer_door');
    // Not into the lake.
    run(w, [Go(-8, 13, run: true), Go(18, 13.2, run: true)]);
    for (var i = 0; i < 600; i++) {
      w.advance(1 / 60, const Wish(x: 0.5, z: 0.85, run: true));
    }
    expect(w.you.y, greaterThan(-0.9));
    w.goTo('town', 'home_door_out');
    run(w, [
      Go(-25, 18.9), Go(-25, 14), Go(0, 14.6, run: true), //
      Go(18.3, 13.2, run: true), Go(22.3, 8.2), Go(27, 2.2), //
      Go(28, -5), Go(28, -8), Rest(1),
    ]);
    expect(w.place.id, 'lab_inside');
    // And out again, before the lab's door.
    run(w, [Go(0, 4), Rest(1)]);
    expect(w.place.id, 'town');
    expect(w.you.x, closeTo(28, 0.2));
  }, skip: haveExports ? false : noExports);

  test('you never speak', () {
    final all = [
      ...momsCall,
      ...clockStopped,
      ...phoneFirst,
      for (final place in things.values)
        for (final pages in place.values) ...pages,
    ];
    final yours = RegExp(r"^You:|(^|[^\w'])(I|I'm|I'll|I've|my|me)([^\w']|$)");
    // (Mom may say what she likes, and the computer's message is in quotes.)
    expect(
      all.where((t) => !t.startsWith('Mom:') && yours.hasMatch(t)),
      isEmpty,
    );
  });

  test('down the stairs the phone rings, and it is Mom', () {
    final w = World(places)..story.clockSet = true;
    run(w, [Go(-1.5, 1.2), Go(-1.6, 2.4), Go(-0.7, 2.5), Rest(1)]);
    expect(w.place.id, 'home_downstairs');
    expect(w.you.y, closeTo(2.4, 0.05));
    expect(w.ringing, isNotNull);
    run(w, [Go(0.2, -3), Rest(0.1)]);
    expect(w.you.y, closeTo(0, 0.05));
    // Not out of the house while it rings.
    run(w, [Go(-0.6, -1.6), Go(-0.5, 3.2)]);
    expect((w.box! as Saying).pages, phoneFirst);
    run(w, [Read(), Go(-0.5, 2), Go(-0.6, -1.6), Go(0.7, -2.7), LookAt(phone)]);
    expect(w.calling, isTrue);
    expect((w.box! as Saying).pages, momsCall);
    run(w, [Read()]);
    expect((w.calling, w.story.momCalled, w.ringing), (false, true, null));
    // And up again: you come out at the top of the bedroom's stairs.
    run(w, [Go(0.2, -3), Go(-4.8, -3), Rest(1)]);
    expect(w.place.id, 'home_bedroom');
    expect(w.you.x, closeTo(-1.5, 0.1));
    // Down once more, and it is quiet.
    run(w, [Go(-0.7, 2.5), Rest(1)]);
    expect((w.place.id, w.ringing), ('home_downstairs', null));
  }, skip: haveExports ? false : noExports);
}
