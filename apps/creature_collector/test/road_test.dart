// The first road: up it by the ways through its banks, down over them, its
// two people, its far end that is closed, and the way back home.
import 'dart:math' as math;

import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/banks.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/saved.dart';
import 'package:creature_collector/src/world/walker.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (!haveExports) {
    test('the road', () {}, skip: noExports);
    return;
  }
  late Session s;
  late World w;

  setUpAll(() async {
    s = Session(await WorldView.load(exported))
      ..shape(const Size(412, 612), () => const []);
    w = s.world;
  });

  setUp(() {
    w.story
      ..clockSet = true
      ..momCalled = true
      ..gifted = false
      ..won = true;
    w
      ..box = null
      ..picked('fireCat')
      ..goTo('road_1', 'start_0');
    w.story.won = true;
    w.team.first!.hp = 0; // (Nothing wild comes for one who cannot fight.)
  });

  void run(List<Do> what) {
    final p = Player(w, what);
    for (var i = 0; !p.done; i++) {
      expect(i, lessThan(60 * 60), reason: '${w.you.x} ${w.you.z}');
      s.advance(1 / 60, asPushed(p.play(1 / 60), s));
    }
  }

  // (Straight pushes, in the ground's own directions.)
  void push(double x, double z, double seconds, {void Function()? each}) {
    for (var t = 0.0; t < seconds; t += 1 / 60) {
      w.advance(1 / 60, Wish(x: x, z: z));
      each?.call();
    }
  }

  test('no bank is climbed', () {
    final road = w.place;
    expect({for (final b in road.banks) b.depth}, {1.9});
    var tried = 0;
    for (final b in road.banks) {
      final (bx, bz) = b.back;
      for (final slant in const [0.0, 0.7, -0.7]) {
        final x = (b.a.$1 + b.b.$1) / 2 - bx * 0.7;
        final z = (b.a.$3 + b.b.$3) / 2 - bz * 0.7;
        final (ox, oz) = road.solids.pushOut(
          x,
          z,
          Walker.radius,
          b.a.$2 + 0.3,
          b.a.$2 + 1.6,
        );
        final y = road.solids.floorBelow(ox, oz, b.a.$2 + 0.6)?.y;
        if (y == null || (ox - x).abs() + (oz - z).abs() > 0.05) continue;
        tried++;
        final you = Walker(road.solids, x: ox, y: y, z: oz);
        final a = math.atan2(bx, bz) + slant;
        for (var i = 0; i < 90; i++) {
          you.advance(1 / 60, math.sin(a), math.cos(a));
          final over = road.banks.any((k) {
            final dx = you.x - (k.a.$1 + k.b.$1) / 2;
            final dz = you.z - (k.a.$3 + k.b.$3) / 2;
            final far = dx * k.back.$1 + dz * k.back.$2;
            final side = dx * k.back.$2 - dz * k.back.$1;
            return far > 0.1 && far < 1.7 && side.abs() < 0.3;
          });
          expect(over, isFalse, reason: 'from $ox $oz to ${you.x} ${you.z}');
        }
      }
    }
    expect(tried, greaterThan(300));
  });

  test('down over every bank, and what follows you too', () {
    final road = w.place;
    for (final kind in const ['fireCat', 'thornyGiant']) {
      w.picked(kind);
      w.story.won = true;
      w.team.first!.hp = 0;
      var down = 0;
      for (var i = 2; i < road.banks.length; i += 9) {
        final b = road.banks[i];
        if (b.a.$4 - b.a.$2 < 1) continue;
        final (bx, bz) = b.back;
        final x = (b.a.$1 + b.b.$1) / 2 + bx * 3.4;
        final z = (b.a.$3 + b.b.$3) / 2 + bz * 3.4;
        final y = road.solids.floorBelow(x, z, b.a.$4 + 1)?.y;
        if (y == null) continue;
        final (ox, oz) = road.solids.pushOut(x, z, 0.24, y + 0.3, y + 1.6);
        if ((ox - x).abs() + (oz - z).abs() > 1e-6) continue;
        w.goTo('road_1', 'start_0');
        w.you
          ..x = x
          ..y = y
          ..z = z
          ..facing = math.atan2(-bx, -bz);
        w.follower!
          ..through(w.you)
          ..settle(w.you, road);
        var highest = -1e9, was = w.you.y, leapt = false;
        push(
          -bx,
          -bz,
          3,
          each: () {
            leapt |= w.leap != null;
            highest = math.max(highest, w.you.y);
            // (Off a stone, too.)
            expect((w.you.y - was).abs(), lessThan(0.5), reason: 'bank $i');
            was = w.you.y;
          },
        );
        if (!leapt) continue; // (A tree or a stone stood in the way.)
        down++;
        push(0, 0, 0.5);
        expect(w.leap, isNull);
        expect(w.you.y, lessThan(y - 0.6), reason: 'bank $i');
        final floor = road.solids.floorBelow(w.you.x, w.you.z, w.you.y + 0.3);
        expect(w.you.y, closeTo(floor!.y, 0.02));
        final f = w.follower!;
        if (!f.hidden) {
          expect(f.y, closeTo(w.you.y, 0.8), reason: '$kind, bank $i');
        }
      }
      expect(down, greaterThan(8), reason: kind);
    }
  });

  test('nobody who only walks along the edge is taken down', () {
    final b = w.place.banks.firstWhere((b) => b.a.$4 - b.a.$2 > 1.3);
    final (bx, bz) = b.back;
    final x = b.a.$1 + bx * 1.8, z = b.a.$3 + bz * 1.8;
    expect(b.under(x, b.a.$4, z, bx, bz), isNull);
    expect(b.under(x, b.a.$4, z, -bz, bx), isNull);
    expect(b.under(x, b.a.$2, z, -bx, -bz), isNull);
    expect(b.under(x, b.a.$4, z, -bx, -bz), isNotNull);
    expect(Leap(0, 1.5, 0, 0, 0, 2).at, (0.0, 1.5, 0.0));
  });

  test('the hiker gives one potion, and waits while the bag is full', () {
    final hiker = w.people.firstWhere((p) => p.id == 'road_walker');
    w.you
      ..x = hiker.x + 1.2
      ..y = hiker.y
      ..z = hiker.z - 1.2;
    final had = w.team.bag['potion'] ?? 0;
    final put = w.team.bag['potion'] = 99;
    run([TalkTo('road_walker'), Read()]);
    expect(w.story.gifted, isFalse);
    expect(w.team.bag['potion'], put);
    w.team.bag.remove('potion');
    run([TalkTo('road_walker'), Read()]);
    expect(w.story.gifted, isTrue);
    expect(w.team.bag['potion'], 1);
    run([TalkTo('road_walker'), Read()]);
    expect(w.team.bag['potion'], 1);
    expect(storyOf(keepStory(w.story)).gifted, isTrue);
    // (A save from before there was a road.)
    expect(storyOf(keepStory(w.story)..remove('gifted')).gifted, isFalse);
    if (had > 0) w.team.bag['potion'] = had;
  });

  test('the far end is closed: told once, and no further', () {
    final end = w.place.spot('exit_1')!;
    w.you
      ..x = end.x
      ..y = end.y
      ..z = end.z + 3;
    push(0, -1, 3);
    expect((w.box! as Saying).page, 'The road is closed up ahead.');
    run([Read()]);
    push(0, -1, 2);
    expect(w.box, isNull);
    expect(w.place.id, 'road_1');
    expect(w.you.z, greaterThan(end.z - 0.1));
  });

  test('from the town and back to it, in the middle and beside it', () {
    for (final side in const [0.0, 1.0, -2.0]) {
      w.goTo('town', 'start_0');
      final out = w.place.spot('exit_0')!;
      w.you
        ..x = out.x + side
        ..z = out.z + 3;
      run([Go(out.x + side, out.z - 1.5), Rest(1)]);
      expect(w.place.id, 'road_1');
      final low = w.place.spot('exit_0')!;
      expect(w.you.x, closeTo(low.x + side, 0.4));
      expect(w.you.z, inInclusiveRange(low.z - 3, low.z - 0.9));
      expect(math.cos(w.you.facing), lessThan(-0.9)); // (On up the road.)
      run([Rest(1), Go(w.you.x, low.z + 1.5), Rest(1)]);
      expect(w.place.id, 'town');
      expect(w.you.x, closeTo(out.x + side, 0.5));
      expect(w.you.z, inInclusiveRange(out.z + 0.9, out.z + 3));
    }
  });
}
