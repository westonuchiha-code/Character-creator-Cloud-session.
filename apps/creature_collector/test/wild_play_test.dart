// Out in the tall grass: what comes out, the fight where you stand, and
// every way it can end.
import 'dart:math' as math;

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/words.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:creature_collector/src/battle/wild.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  test(
    'fight, run, catch or lose, and on you go',
    () async {
      final view = await WorldView.load(exported);
      final s = Session(
        view,
        await BattleView.load(exported, [
          ...partners,
          for (final (k, _) in [
            ...areas['town']!.lives,
            ...areas['town']!.atNight,
          ])
            k,
        ]),
      )..shape(const Size(412, 612), () => const []);
      final w = view.world;
      w
        ..goTo('lab_inside', 'start_0')
        ..picked('waterCrab')
        ..story.won = true;
      final ends = <String>{};
      var gaveUp = 0, longest = 0;
      // Wherever you stand in it: along the track, both sides of it.
      for (var n = 0; n < 36; n++) {
        w
          ..goTo('town', 'lab_door_out')
          ..luck = math.Random(n)
          ..team.rest();
        // By day and by night, whatever the time is here.
        w.clock.set(n % 4 == 3 ? 23 : 12, 0);
        final (gx, gz, _) =
            (w.place.tall
                .where((g) => w.wildAt(g.$1, g.$2) && g.$1.abs() < 14)
                .toList()
              ..sort((a, b) => b.$2.compareTo(a.$2)))[n];
        w.you
          ..x = gx
          ..z = gz;
        if (n >= 30) w.team.mine.first.hp = 1;
        s.seed = n;
        final how = n < 30 ? n % 3 : 2;
        if (how == 1) w.team.put('bestBall', 20);
        final f = Fighter(
          [
            [0, 0],
            [2, 0],
            [0, 3],
          ][how],
        );
        final p = Player(w, [
          for (var i = 0; i < 60; i++) ...[
            Go(gx + 1.2, gz), Go(gx - 1.2, gz), //
          ],
        ]);
        final had = w.team.mine.length;
        BattlePlay? b;
        for (var i = 0; i < 60 * 900; i++) {
          final t = Stopwatch()..start();
          s.advance(
            1 / 60,
            s.battle == null
                ? asPushed(p.play(1 / 60), s)
                : f.play(s.battle!, 1 / 60),
          );
          if (s.battle != null) {
            longest = math.max(longest, t.elapsedMilliseconds);
            gaveUp = math.max(gaveUp, s.battle!.view.shots.gaveUp);
            b = s.battle;
          } else if (b != null) {
            break;
          }
          expect(p.done, false, reason: 'nothing came out');
        }
        final fight = b!.battle;
        expect(fight.over, true);
        expect(
          w.fight,
          isNull,
          reason:
              '$n $how caught ${fight.caught} fled ${fight.fled} won ${fight.won} busy ${b.view.busy} ${b.view.line} turns ${fight.turns}',
        );
        if (fight.caught) {
          ends.add('caught');
          expect(w.team.mine.length + w.team.storage.length, greaterThan(had));
          // (Back to one for the next.)
          w.team.mine.removeRange(1, w.team.mine.length);
        } else if (fight.fled) {
          ends.add('ran');
        } else {
          ends.add('${fight.won}');
        }
        if (fight.won == Side.theirs) {
          expect(w.place.id, 'home_downstairs');
          expect(w.team.first!.hp, w.team.first!.maxHp);
          for (var i = 0; i < 60; i++) {
            s.advance(1 / 60, Player(w, [Rest(9)]).play(1 / 60));
          }
          expect((w.box! as Saying).pages, backHome);
          w.box = null;
        } else {
          expect(w.place.id, 'town');
        }
        w.team.bag.clear();
      }
      // ignore: avoid_print
      print('$ends, gave up $gaveUp, longest $longest ms');
      expect(
        ends,
        containsAll(['caught', 'ran', '${Side.mine}', '${Side.theirs}']),
      );
    },
    skip: haveExports ? false : noExports,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
