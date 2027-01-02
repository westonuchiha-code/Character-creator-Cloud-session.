import 'dart:math' as math;

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/battle/wild.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/road_wardens.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  test(
    'every Warden and all that lives by the road, fought to the end, each read '
    'as it comes',
    () async {
      final view = await WorldView.open(exported);
      await view.fetch('home_downstairs');
      await view.fetch('road_1');
      final s = Session(view, await BattleView.load(exported, const []))
        ..shape(const Size(412, 612), () => const []);
      final w = view.world
        ..story.momCalled = true
        ..story.won = true;
      var n = 0;
      Future<void> fight(
        Monster mine,
        List<Monster> theirs, {
        bool wild = true,
        bool two = false,
      }) async {
        w
          ..goTo('road_1', 'start_0')
          ..box = null;
        w.team.mine
          ..clear()
          ..add(mine);
        if (two) w.team.mine.add(Monster('hoodedRat', 8));
        s.seed = n++;
        w.fight = (
          mine: mine,
          theirs: theirs.first,
          wild: wild,
          warden: wild ? null : roadWardens().first,
          others: theirs.skip(1).toList(),
        );
        final f = Fighter([0], says: const ['Yes', 'Hooded']);
        var began = false;
        for (var i = 0; i < 60 * 600; i++) {
          final b = s.battle;
          if (b != null) began = true;
          if (began && b == null) break;
          if (b != null) {
            // (A good move; or the next that is up.)
            f.picks
              ..clear()
              ..add(switch (b.picking) {
                Picking.move => b.battle.sensible(Side.mine) ?? 0,
                Picking.monster => math.max(
                  0,
                  w.team.mine.indexWhere(
                    (m) => m.up && m != b.battle.monster(Side.mine),
                  ),
                ),
                _ => 0,
              });
          }
          s.advance(1 / 60, b == null ? const Asked() : f.play(b, 1 / 60));
          if (b == null || i % 30 == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 1));
          }
        }
        expect(began, true);
        expect(
          s.battle,
          isNull,
          reason: '${mine.kindId} - ${theirs.first.kindId}: no end',
        );
      }

      for (final p in partners) {
        for (final v in roadWardens()) {
          for (final level in const [7, 12]) {
            await fight(
              Monster(p, level),
              [for (final (k, l) in v.has) Monster(k, l)],
              wild: false,
              two: level == 7,
            );
          }
        }
      }
      final kinds = {
        for (final a in areas.values)
          for (final l in [...a.lives, ...a.atNight]) l,
      };
      final r = math.Random(1);
      for (final (k, l) in kinds) {
        await fight(Monster(partners[r.nextInt(3)], 7), [Monster(k, l)]);
      }
    },
    skip: haveExports ? false : noExports,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
