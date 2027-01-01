import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/battle/team.dart';
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/bag.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const screens = [Size(412, 612), Size(451, 393)];

  test('uses come back: ten or all, to one move or to each', () {
    final restoring = items.values.where((i) => i.restores > 0).toList();
    expect(restoring, hasLength(4));
    for (final item in restoring) {
      expect(item.price, 0, reason: 'never sold');
      final m = Monster('waterCrab', 9);
      final most = [for (final id in m.moveIds) moves[id]!.uses];
      expect(m.left, most);
      expect(item.helps(m), false);
      m.left.setAll(0, [0, most[1] - 3, most[2], 1]);
      final was = [...m.left];
      // (Down or not, as the uses are not its health.)
      m.hp = 0;
      expect(item.helps(m), true);
      if (item.asksMove) expect(item.helps(m, 2), false);
      item.treat(m, item.asksMove ? 0 : null);
      for (var i = 0; i < 4; i++) {
        final got = item.toEach || i == 0;
        final full = was[i] + item.restores;
        expect(m.left[i], got ? (full > most[i] ? most[i] : full) : was[i]);
      }
      expect(m.hp, 0);
    }
    // In a fight it takes your go.
    final m = Monster('waterCrab', 9)..left[1] = 0;
    final f = Battle(m, Monster('fireCat', 3), seed: 2, wild: true);
    final did = f.give(items['moveDrops']!, m, 1);
    expect(m.left[1], 10);
    expect((did[1] as Treated).said, contains('got uses back'));
    expect(did.length, greaterThan(2));
  });

  test('all that a page or a list can say has room on both screens', () async {
    final hud = await Hud.load(exported);
    final rows = <Entry>[];
    for (final size in screens) {
      for (final kind in kinds.keys) {
        for (final level in [1, 16, 50, 99, 100]) {
          for (final called in [null, 'WWWWWWW']) {
            final m = Monster(kind, level, spark: 15)..called = called;
            for (final s in m.trained.keys.toList()) {
              m.trained[s] = 65535;
            }
            rows.addAll([
              ...monsterRows((Team()..add(m)).mine),
              ...moveRows(m),
            ]);
            for (final status in [null, ...Status.values]) {
              m.status = status;
              for (final second in [false, true]) {
                final page = Looking(m, () {})..moves = second;
                final (up, down) = Hud.pageRows(page);
                expect(up, hasLength(3));
                expect(down.length, inInclusiveRange(1, 4));
                for (final r in [up, down]) {
                  expect(
                    hud.rowsOver(r, size, 1.65),
                    0,
                    reason: '$kind $level $called $status $r $size',
                  );
                }
              }
            }
          }
        }
      }
      // Every move there is, at its longest.
      for (final v in moves.values) {
        rows.add((what: v.name, much: '${v.uses}/${v.uses}', dull: false));
      }
      expect(
        hud.listWide(rows, Hud.dotOn(size, 1.65)),
        lessThan(size.width),
        reason: '$size',
      );
    }
  }, skip: haveExports ? false : noExports);

  test(
    'looked at, swapped, and the first walks with you and fights',
    () async {
      final view = await WorldView.load(exported);
      final arena = await BattleView.load(exported, partners);
      final hud = await Hud.load(exported);
      final s = Session(view, arena);
      final w = view.world..story.momCalled = true;
      void on([Asked a = const Asked(), int n = 2]) {
        s.advance(1 / 60, a);
        for (var i = 0; i < n; i++) {
          s.advance(1 / 60, const Asked());
        }
      }

      void pick(String word) {
        final b = w.box! as Choosing;
        b.chosen = b.choices.indexOf(word);
        expect(b.chosen, isNot(-1), reason: '$word in ${b.choices}');
        on(const Asked(use: true));
      }

      for (final size in screens) {
        s.shape(
          size,
          () => Hud.battleBoxes(hud, size, 1.65),
          (p) => Hud.pageBoxes(hud, size, 1.65, p),
        );
        // Not before you have one.
        w
          ..box = null
          ..team = Team()
          ..goTo('town', 'home_door_out');
        on(const Asked(), 40);
        on(const Asked(menu: true));
        expect((w.box! as Choosing).choices, isNot(contains(World.mine)));
        on(const Asked(back: true));
        w
          ..goTo('lab_inside', 'start_0')
          ..picked('fireCat')
          ..story.won = true
          ..team.add(Monster('thornyGiant', 20))
          ..team.add(Monster('waterCrab', 7)..hp = 0)
          ..goTo('town', 'home_door_out')
          ..you.x = -12
          ..you.z = 13.4
          ..follower!.through(w.you);
        final mine = w.team.mine;
        on(const Asked(), 40);
        on(const Asked(menu: true));
        pick(World.mine);
        expect((w.box! as Listing).rows.first.what, 'Fire Cat L5');
        pick('Water Crab L7');
        pick('Look');
        final page = w.box! as Looking;
        expect(arena.pictured, isNotNull);
        expect(identical(s.scene, arena.scene), true);
        on(const Asked(use: true));
        expect((page.moves, w.box), (true, page));
        on(const Asked(use: true));
        expect(identical(s.scene, view.scene), true);

        // The giant first: it is the one beside you, at once and in full.
        pick('Fire Cat L5');
        pick('Swap');
        pick('Thorny Giant L20');
        expect(
          [for (final m in mine) m.kindId],
          [
            'thornyGiant', 'fireCat', 'waterCrab', //
          ],
        );
        expect((w.box! as Listing).chosen, 1);
        pick(World.closes);
        on(const Asked(), 1);
        final f = w.follower!;
        expect((f.kind, f.hidden, f.beside), ('thornyGiant', false, true));
        expect(w.team.first, mine.first);

        // One that is down first: it walks with you, the next one fights.
        on(const Asked(menu: true));
        pick(World.mine);
        pick('Water Crab L7');
        pick('Swap');
        pick('Thorny Giant L20');
        on(const Asked(back: true));
        on();
        expect((f.kind, f.hidden), ('waterCrab', false));
        expect(w.team.first!.kindId, 'fireCat');
      }
    },
    skip: haveExports ? false : noExports,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
