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
  final from = <(double, double, double), (double, double, double)>{};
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
    final todo = [(0, 0)]; from.clear();
    var at0 = 0; while (at0 < todo.length) {
      final c = todo[at0++];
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
        all[to] = (you.x, you.y, you.z); from[all[to]!] = all[c]!;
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

  test('gap', () {
    final p = w.places['town_2']!;
    final n = p.spot('npc_4')!;
    void wall(double ax, double au, double bx, double bu) => p.solids
      ..add(ax + 12, 0, 66 - au, bx + 12, 0, 66 - bu, bx + 12, 9, 66 - bu)
      ..add(ax + 12, 0, 66 - au, bx + 12, 9, 66 - bu, ax + 12, 9, 66 - au);
    void look(String what) {
      final all = walked('town_2', 'start_0', 0.5);
      print('NN $what: ${all.length}, far side ${all.any((c) => (c.$1 - n.x).abs() < 1 && (c.$3 - n.z).abs() < 1)}');
    }
    String way() {
      final all = walked('town_2', 'start_0', 0.5);
      (double, double, double)? c = all.where((c) => (c.$1 - n.x).abs() < 1 && (c.$3 - n.z).abs() < 1).firstOrNull;
      final l = <String>[];
      for (var i = 0; c != null; i++, c = from[c]) { if (i % 4 == 0) l.add('${(c.$1 - 12).toStringAsFixed(1)},${(66 - c.$3).toStringAsFixed(1)}'); }
      return l.take(40).join('  ');
    }
    final all = {for (final c in walked('town_2', 'start_0', 0.25)) ((c.$1 * 4).round(), (c.$3 * 4).round())};
    for (final (x0, u0) in const [(-52.0, 49.0), (-17.0, 113.5)]) {
      print('NN round the small tree at $x0 $u0 (. walked, # not)');
      for (var u = u0 + 4; u > u0 - 4; u -= .25) {
        print('NN ${u.toStringAsFixed(2).padLeft(7)} ${[for (var x = x0 - 6; x < x0 + 6; x += .25) all.contains((((x + 12) * 4).round(), ((66 - u) * 4).round())) ? '.' : '#'].join()}');
      }
    }
    for (final t in p.things) if (t.type == 'ntdPineYoung') print('NN ${t.name} ${t.x - 12} ${66 - t.z}');
  });
}
