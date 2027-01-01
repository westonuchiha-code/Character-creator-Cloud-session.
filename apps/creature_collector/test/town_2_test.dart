// The second town: up from the road and back, in and out of every door that
// opens, everybody where they belong and to be talked to from where one can
// stand, and what is shut stays shut. Whoever walks here really walks.
import 'dart:math' as math;

import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/people.dart';
import 'package:creature_collector/src/world/words.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

const rooms = ['heal_inside', 'store_inside', 'ochre_house', 'plum_house'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final skip = haveExports ? false : noExports;
  late Session s;
  late World w;
  setUpAll(() async {
    if (!haveExports) return;
    s = Session(await WorldView.load(exported))
      ..shape(const Size(412, 612), () => const []);
    w = s.world;
    w.story
      ..clockSet = true
      ..momCalled = true
      ..you = 'Nico'
      ..rival = 'Dex';
    w.picked('fireCat');
    w.story
      ..won = true
      ..parcel = true
      ..journal = true;
    w.team.first!.hp = 0; // (Nothing wild comes for one who cannot fight.)
  });
  setUp(() {
    if (!haveExports) return;
    w.box = null;
    w.goTo('home_bedroom', 'start_0');
    for (var i = 0; i < 90; i++) {
      w.advance(1 / 60, const Wish());
    }
  });

  void run(List<Do> what) {
    final p = Player(w, what);
    for (var i = 0; !p.done; i++) {
      expect(i, lessThan(60 * 60), reason: '${w.you.x} ${w.you.z}');
      s.advance(1 / 60, asPushed(p.play(1 / 60), s));
    }
  }

  void push(double x, double z, double seconds) {
    for (var t = 0.0; t < seconds; t += 1 / 60) {
      w.advance(1 / 60, Wish(x: x, z: z));
    }
  }

  /// Everywhere one gets to on foot from [at], [step] metres at a time, and
  /// past nobody.
  List<(double, double, double)> walked(String id, String at, double step) {
    final t = Stopwatch()..start();
    w
      ..box = null
      ..goTo(id, at);
    final you = w.you, all = <(int, int), (double, double, double)>{};
    final here = [
      for (final p in w.people)
        if (p.place == id) p,
    ];
    final x0 = you.x, z0 = you.z;
    all[(0, 0)] = (you.x, you.y, you.z);
    final todo = [(0, 0)];
    while (todo.isNotEmpty) {
      final c = todo.removeLast();
      for (final (dx, dz) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final to = (c.$1 + dx, c.$2 + dz);
        if (all.containsKey(to)) continue;
        final (x, y, z) = all[c]!;
        you
          ..x = x
          ..y = y
          ..z = z;
        final tx = x0 + to.$1 * step, tz = z0 + to.$2 * step;
        for (var i = 0; i < 10; i++) {
          final ex = tx - you.x, ez = tz - you.z;
          final d = math.sqrt(ex * ex + ez * ez);
          if (d < 0.03) break;
          const k = 1.0;
          you.advance(math.min(0.1, d / you.walks), ex / d * k, ez / d * k);
        }
        final ex = tx - you.x, ez = tz - you.z;
        if (ex * ex + ez * ez > math.pow(step * 0.3, 2)) continue;
        if (here.any((p) {
          final (px, pz) = p.near(you.x, you.z);
          return math.pow(you.x - px, 2) + math.pow(you.z - pz, 2) <
              p.room * p.room;
        })) {
          continue;
        }
        all[to] = (you.x, you.y, you.z);
        todo.add(to);
      }
    }
    printOnFailure('$id: ${all.length} spots, ${t.elapsedMilliseconds} ms');
    return [...all.values];
  }

  /// Whether [p] answers somebody at [at] who looks their way.
  bool answers(Someone p, (double, double, double) at) {
    final (px, pz) = p is Sleeper ? p.near(at.$1, at.$3) : (p.x, p.z);
    w.you
      ..x = at.$1
      ..y = at.$2
      ..z = at.$3
      ..facing = math.atan2(px - at.$1, pz - at.$3);
    w
      ..black = 0
      ..box = null
      ..advance(0, const Wish(use: true));
    for (var i = 0; i < 240 && w.box == null && w.acting; i++) {
      w.advance(1 / 60, const Wish());
    }
    final said = switch (w.box) {
      final Saying b => b.page,
      final Choosing b => b.question,
      _ => '',
    };
    w.box = null;
    return p is Sleeper
        ? said == sleeping.first
        : said.startsWith('${w.nameOf(p)}:');
  }

  test('up from the first road and back to it', () {
    for (final side in const [0.0, 1.0, -1.0]) {
      w.goTo('road_1', 'start_1');
      final up = w.place.spot('exit_1')!;
      w.you
        ..x = up.x + side
        ..z = up.z + 3;
      run([Go(up.x + side, up.z - 1.5), Rest(1)]);
      expect(w.place.id, 'town_2');
      final low = w.place.spot('exit_0')!;
      expect(w.you.x, closeTo(low.x + side, 0.5));
      expect(math.cos(w.you.facing), lessThan(-0.9));
      run([Rest(1), Go(w.you.x, low.z + 1.5), Rest(1)]);
      expect(w.place.id, 'road_1');
      expect(w.you.x, closeTo(up.x + side, 0.6));
    }
  }, skip: skip);

  test('in at each door, and out before it again', () {
    for (final (door, room) in const [
      ('heal', 'heal_inside'),
      ('store', 'store_inside'),
      ('ochre', 'ochre_house'),
      ('plum', 'plum_house'),
    ]) {
      w.goTo('town_2', '${door}_door_out');
      final d = w.place.spot('${door}_door')!;
      run([Go(d.x, d.z), Rest(1.5)]);
      expect(w.place.id, room);
      final out = w.place.spots.firstWhere((s) => s.to == 'Second town');
      run([Go(out.x, out.z), Rest(1.5)]);
      expect(w.place.id, 'town_2');
      final before = w.place.spot('${door}_door_out')!;
      expect(w.you.x, closeTo(before.x, 0.6));
      expect(w.you.z, closeTo(before.z, 0.6));
    }
    w.goTo('plum_house', 'start_0');
    final up = w.place.spots.firstWhere(
      (s) => s.to == "The plum house's bedroom",
    );
    w.goTo('plum_house', 'start_1');
    run([Go(up.x, up.z), Rest(1.5)]);
    expect(w.place.id, 'plum_bedroom');
    final down = w.place.spots.firstWhere((s) => s.to != null);
    run([Go(down.x, down.z), Rest(1.5)]);
    expect(w.place.id, 'plum_house');
  }, skip: skip);

  test('everybody indoors is talked to from where one can stand', () {
    for (final id in rooms) {
      final all = walked(id, 'start_0', 0.25);
      final out = w.place.spots.firstWhere((s) => s.to == 'Second town');
      expect(all.any((c) => out.holds(c.$1, c.$2, c.$3)), true, reason: id);
      final here = [
        for (final p in w.people)
          if (p.place == id) p,
      ];
      expect(here, isNotEmpty);
      expect({for (final p in here) w.nameOf(p)}, hasLength(here.length));
      for (final p in here) {
        final from = [
          for (final c in all)
            if (math.pow(c.$1 - p.x, 2) + math.pow(c.$3 - p.z, 2) < 6.5) c,
        ];
        expect(
          from.where((c) => answers(p, c)).length,
          greaterThan(3),
          reason: '$id ${p.id}',
        );
      }
    }
  }, skip: skip);

  test(
    "the first town's people: clear of the doors, the paths and the partners, "
    'and talked to',
    () {
      for (final (id, who) in const [
        ('lab_inside', ['lab_bench', 'lab_tubes']),
        ('town', ['town_fence', 'town_lower']),
      ]) {
        final all = walked(id, 'start_0', id == 'town' ? 0.5 : 0.25);
        final here = [
          for (final p in w.people)
            if (p.place == id) p,
        ];
        expect([for (final p in here) p.id], containsAll(who));
        expect({for (final p in here) w.nameOf(p)}, hasLength(here.length));
        for (final p in here.where((p) => who.contains(p.id))) {
          for (final s in w.place.spots) {
            final d = math.sqrt(
              math.pow(s.x - p.x, 2) + math.pow(s.z - p.z, 2),
            );
            if (d > 0.1) expect(d, greaterThan(2), reason: '${p.id} ${s.name}');
          }
          final n = [
            for (final c in all)
              if (math.pow(c.$1 - p.x, 2) + math.pow(c.$3 - p.z, 2) < 2)
                if (answers(p, c)) c,
          ].length;
          expect(n, greaterThan(3), reason: p.id);
        }
        // Every door is still come to.
        for (final s in w.place.spots.where((s) => s.to != null)) {
          expect(
            all.any((c) => s.holds(c.$1, c.$2, c.$3)),
            true,
            reason: s.name,
          );
        }
      }
    },
    skip: skip,
    timeout: const Timeout.factor(6),
  );

  test(
    'outdoors: whom and what one gets to, and what is shut',
    () {
      final all = walked('town_2', 'start_0', 0.5);
      final place = w.place;
      bool gets(String spot) {
        final s = place.spot(spot)!;
        return all.any((c) => s.holds(c.$1, c.$2, c.$3));
      }

      for (final d in ['heal', 'store', 'ochre', 'plum', 'hall']) {
        expect(gets('${d}_door'), true, reason: d);
      }
      expect(gets('exit_0') && gets('exit_1'), true);
      // The old man lies across the road north.
      expect(gets('exit_2'), false);
      final here = [
        for (final p in w.people)
          if (p.place == 'town_2') p,
      ];
      expect(here, hasLength(6));
      expect({for (final p in here) w.nameOf(p)}, hasLength(6));
      for (final p in here) {
        final n = [
          for (final c in all)
            if (math.pow(c.$1 - p.x, 2) + math.pow(c.$3 - p.z, 2) < 6)
              if (answers(p, c)) c,
        ].length;
        // (The one across the pond is past a small tree: out of reach.)
        expect(n, p.id == 'town2_far_side' ? 0 : greaterThan(2), reason: p.id);
      }
    },
    skip: skip,
    timeout: const Timeout.factor(6),
  );

  test('the hall is locked, the road west is closed, the man sleeps on', () {
    w.goTo('town_2', 'hall_door_out');
    final d = w.place.spot('hall_door')!;
    run([Go(d.x, d.z), Rest(0.5)]);
    expect((w.box! as Saying).page, 'It is locked.');
    expect(w.place.id, 'town_2');
    run([Read()]);
    w.goTo('town_2', 'start_1');
    final end = w.place.spot('exit_1')!;
    push(end.x < w.you.x ? -1 : 1, 0, 6);
    expect((w.box! as Saying).page, roadClosed.first);
    expect(w.place.id, 'town_2');
    run([Read()]);
    final man = w.people.firstWhere((p) => p.id == 'town2_sleeper');
    for (final side in const [-1.5, -1.0, -0.5, 0.0, 0.5, 1.0, 1.5]) {
      w.goTo('town_2', 'start_0');
      w.you
        ..x = man.x + side * 0.6
        ..z = man.z + 3;
      w.you.y = w.place.solids.floorBelow(w.you.x, w.you.z, man.y + 2)!.y;
      push(side.sign * 0.3, -1, 5);
      expect(w.you.z, greaterThan(man.z), reason: '$side');
    }
  }, skip: skip);
}
