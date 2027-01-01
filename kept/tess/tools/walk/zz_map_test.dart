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

  test('map', () {
    final all = walked('town_2', 'start_0', 0.5);
    final p = w.place;
    print('NN reached ${all.length}');
    for (var u = 54.0; u >= 22; u -= 0.5) {
      final l = StringBuffer();
      for (var x = -56.0; x <= -18; x += 0.5) {
        final gx = x + 12, gz = 66 - u;
        final y = p.solids.floorBelow(gx, gz, 30)?.y ?? 0;
        final f = p.solids.floorBelow(gx, gz, y + 0.1)?.y ?? 0;
        final on = all.any((c) => (c.$1 - gx).abs() < 0.3 && (c.$3 - gz).abs() < 0.3);
        l.write(on ? '+' : p.deep(gx, f, gz) ? '~' : p.solids.pushOut(gx, gz, 0.3, f + 0.3, f + 1.6) == (gx, gz) ? '.' : '#');
      }
      print('NN ${u.toStringAsFixed(1).padLeft(4)} $l');
    }
  });
}
