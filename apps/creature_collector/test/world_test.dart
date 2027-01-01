import 'dart:math' as math;

import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/scene/world_view.dart' show placeFiles;
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/clock.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/words.dart';
import 'package:creature_collector/src/world/things.dart';
import 'package:creature_collector/src/world/ways.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/apart.dart';
import 'support/files.dart';
import 'support/player.dart';

/// From where you wake to the clock on the wall.
final toClock = [Go(-0.4, -2.3), Go(0.7, -2.5)];

final _others = RegExp(r'^(Mom|Professor|\{rival\}):');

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
          left: a.x < -0.5 && was.x >= -0.5,
          right: a.x > 0.5 && was.x <= 0.5,
          back: a.back && !was.back,
        ),
      );
      clearOfHelpers(w);
      was = a;
    }
  }

  test('everything with words is there to be looked at', () {
    for (final MapEntry(key: id, value: said) in things.entries) {
      for (final name in said.keys) {
        final p = places[id]!;
        // (A locked door is a spot one comes to.)
        expect(p.thing(name) ?? p.spot(name), isNotNull, reason: '$id: $name');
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
    expect((w.box! as Saying).pages, clockStopped);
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
    run(w, [Go(-23, 18.9), Go(-23, 14)]);
    // Not into the lake.
    run(w, [Go(-8, 13, run: true), Go(18, 13.2, run: true)]);
    for (var i = 0; i < 600; i++) {
      w.advance(1 / 60, const Wish(x: 0.5, z: 0.85, run: true));
    }
    expect(w.you.y, greaterThan(-0.9));
    w.goTo('town', 'home_door_out');
    run(w, [
      Go(-23, 18.9), Go(-23, 14), Go(0, 14.6, run: true), //
      Go(18.3, 13.2, run: true), Go(22.3, 8.2), Go(27, 2.2), //
      Go(28, -5), Go(28, -8), Rest(1),
    ]);
    expect(w.place.id, 'lab_inside');
    // And out again, before the lab's door.
    run(w, [Go(0, 4), Rest(1)]);
    expect(w.place.id, 'town');
    expect(w.you.x, closeTo(28, 0.2));
  }, skip: haveExports ? false : noExports);

  test('every house is entered and left, by every door and stair', () {
    final w = World(places)
      ..story.clockSet = true
      ..story.momCalled = true;
    final seen = <String>{};
    for (final from in places.values) {
      for (final way in from.spots) {
        final to = places.values.where((p) => p.called == way.to).firstOrNull;
        // (Where a road ends is no door.)
        final road = [
          for (final (a, b) in ways) ...[a, b],
        ].any((e) => e.place == from.id && e.spot == way.name);
        if (to == null || road) continue;
        seen.add(to.id);
        // From a step before it, through, and back by the way one came in.
        w.goTo(from.id, from.spots.first.name);
        w.you
          ..x = way.x - way.dx * 0.9
          ..z = way.z - way.dz * 0.9
          ..y = way.y;
        run(w, [Go(way.x, way.z), Rest(1.5)]);
        expect(w.place.id, to.id, reason: '${from.id} ${way.name}');
        final (x, z) = (w.you.x, w.you.z);
        final back = to.spots.where((s) => s.to == from.called).toList()
          ..sort(
            (a, b) => (math.pow(a.x - x, 2) + math.pow(a.z - z, 2)).compareTo(
              math.pow(b.x - x, 2) + math.pow(b.z - z, 2),
            ),
          );
        final b = back.first;
        expect(
          math.sqrt(math.pow(b.x - x, 2) + math.pow(b.z - z, 2)),
          lessThan(1.8),
          reason: '${from.id} ${way.name}',
        );
        run(w, [Go(b.x, b.z), Rest(1.5)]);
        expect(w.place.id, from.id, reason: 'back by ${to.id} ${b.name}');
      }
    }
    // (Those out of doors are joined by the roads: ways_test.)
    for (final (a, b) in ways) {
      seen.addAll([a.place, b.place]);
    }
    expect(seen, places.keys.toSet());
  }, skip: haveExports ? false : noExports);

  test('you never speak', () {
    final all = [
      ...momsCall,
      ...clockStopped,
      ...phoneFirst,
      ...offer, ...notYet, ...notOutYet, ...letItFight, ...stopThere, //
      ...taken, ...staysHere, ...looksBack, ...rivalGot, ...rivalProud, //
      ...keepFighting, ...potionTaken, ...bagFull, ...hikerGave, //
      ...gotParcel, ...parcelGiven, ...gotJournal, ...gotMap, ...mapSays, //
      ...storageEmpty, ...sixAlready, ...needsOne, ...sleeping, //
      ...backAtHealers, ...roadClosed, ...notToOpen, ...notToToss, //
      ...rivalStops, ...rivalSendsOut, youSendOut, ...youWon, ...youLost, //
      ...rivalLost,
      ...rivalWon,
      ...rivalLeaves,
      ...wellRested,
      ...potionStored,
      ...backHome, //
      ...rivalBefore, ...rivalWaits, ...rivalPicks, //
      for (final place in things.values)
        for (final pages in place.values) ...pages,
    ];
    final yours = RegExp(r"^You:|(^|[^\w'])(I|I'm|I'll|I've|my|me)([^\w']|$)");
    // (The others may say what they like, and the computer's message is in quotes.)
    expect(
      all.where((t) => !_others.hasMatch(t) && yours.hasMatch(t)),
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
    run(w, [
      Read(), Go(-0.5, 2), Go(-0.6, -1.6), Go(0.7, -2.7), LookAt(phone), //
    ]);
    for (var i = 0; i < 300 && w.box == null; i++) {
      w.advance(1 / 60, const Wish());
    }
    expect((w.phoning, w.handsetUp, w.ringing), (Phoning.listen, true, null));
    expect((w.box! as Saying).pages, momsCall);
    run(w, [Read()]);
    run(w, [Rest(2)]);
    expect((w.phoning, w.story.momCalled, w.ringing), (null, true, null));
    // And up again: you come out at the top of the bedroom's stairs.
    run(w, [Go(0.2, -3), Go(-4.8, -3), Rest(1)]);
    expect(w.place.id, 'home_bedroom');
    expect(w.you.x, closeTo(-1.5, 0.1));
    // Down once more, and it is quiet.
    run(w, [Go(-0.7, 2.5), Rest(1)]);
    expect((w.place.id, w.ringing), ('home_downstairs', null));
  }, skip: haveExports ? false : noExports);

  test('you are named, and your rival, before you wake up', () {
    final w = World(places)..begin();
    expect(w.black, 1);
    run(w, [Read(), Pick('My own'), Spell("Nico-B")]);
    expect(w.story.you, 'Nico-B');
    expect(w.black, 1);
    run(w, [Read(), Pick('Dex')]);
    expect((w.story.rival, w.black), ('Dex', 1));
    run(w, [Read(), Rest(1)]);
    expect(w.box, isNull);
    expect(w.black, 0);
  }, skip: haveExports ? false : noExports);

  test('a name is never empty nor too long', () {
    final s = Spelling('?', (_) {})..chosen = Spelling.finish;
    expect(s.press(), false);
    s.chosen = 29; // (a space)
    s.press();
    s.chosen = Spelling.finish;
    expect(s.press(), false);
    s.back();
    s.chosen = 0;
    for (var i = 0; i < 12; i++) {
      s
        ..chosen = 0
        ..press();
    }
    expect(s.name, 'Aaaaaaa');
    expect(s.press(), true);
    // Wherever the hand goes it is on something.
    for (var i = 0; i < Spelling.count; i++) {
      for (final (r, d) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        s
          ..chosen = i
          ..move(r, d);
        expect(s.chosen, inInclusiveRange(0, Spelling.count - 1));
        expect(s.chosen, isNot(i));
      }
    }
  });

  test('each partner is there to be picked, and your rival takes the one '
      'that beats it', () {
    for (final (i, mine) in partners.indexed) {
      final w = World(places)
        ..story.momCalled = true
        ..goTo('lab_inside', 'start_0');
      final spot = '$partnerSpot${i + 1}', x = (i - 1) * 2.0;
      // Not before the professor has said so.
      run(w, [Go(x, 1.2), LookAt(spot), Read()]);
      expect(w.box, isNull);
      run(w, [Go(1, 1.4), Go(1, -1.9), TalkTo('professor'), Read()]);
      expect(w.story.offered, true);
      run(w, [Go(1, 1.4), Go(x, 1.2), LookAt(spot), Read(), Pick('No')]);
      expect(w.story.partner, isNull);
      run(w, [LookAt(spot), Read(), Pick('Yes'), Read(), Pick('No')]);
      run(w, [Read()]);
      expect((w.acting, w.box), (false, null));
      expect((w.story.partner, w.story.rivals), (mine, beats(mine)));
      expect(w.follower!.kind, mine);
      // The third stays; the taken ones are gone.
      expect(
        [for (var k = 1; k < 4; k++) w.partnerOn('$partnerSpot$k')],
        [for (final k in partners) k == mine || k == beats(mine) ? null : k],
      );
      // It comes along, and out through the door with you.
      // (Your rival's fight is tried in rival_test.dart.)
      w.story.won = true;
      run(w, [Go(0, 1.6), Go(0, 4), Rest(1)]);
      expect(w.place.id, 'town');
      expect(w.follower!.hidden, true);
      run(w, [Go(28, -2), Go(24, 3, run: true)]);
      final f = w.follower!, dx = f.x - w.you.x, dz = f.z - w.you.z;
      expect(f.hidden, false);
      expect(math.sqrt(dx * dx + dz * dz), inInclusiveRange(0.7, 1.6));
    }
  }, skip: haveExports ? false : noExports);

  test('with no partner the professor stops you at the edge of town', () {
    for (final way in [
      [Go(2, 5), Go(0, -20, run: true)],
      [Go(-30, 13), Go(-50, 13, run: true)],
    ]) {
      final w = World(places)
        ..story.momCalled = true
        ..goTo('town', 'home_door_out');
      run(w, [Go(-23, 18.9), Go(-23, 14)]);
      for (final d in way) {
        if (w.box != null || w.acting) break;
        run(w, [d]);
      }
      run(w, [Read()]);
      expect((w.place.id, w.story.offered), ('lab_inside', true));
      expect(w.box, isNull);
      expect(w.acting, false);
      final p = w.people.first;
      expect((p.id, p.place), ('professor', 'lab_inside'));
    }
  }, skip: haveExports ? false : noExports);
}
