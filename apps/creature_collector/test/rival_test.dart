import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/words.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/apart.dart';
import 'support/files.dart';
import 'support/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    "your rival's fight on the way out, whichever you have, and on you go",
    () async {
      final view = await WorldView.load(exported);
      final arena = await BattleView.load(exported, partners);
      final s = Session(view, arena)
        ..shape(const Size(412, 612), () => const []);
      final w = view.world;
      for (final mine in partners) {
        w
          ..story.you = 'Nico'
          ..story.rival = 'Dex'
          ..goTo('lab_inside', 'start_0')
          ..you.z = 0.6
          ..picked(mine);
        final p = Player(w, [Go(0, 1.6), Go(0, 3), Read(), Go(0, 4), Rest(1)]);
        final f = Fighter([0, 1, 0, 0]);
        final said = <String>{};
        var fought = 0;
        bool? won;
        for (var i = 0; i < 60 * 400 && !p.done; i++) {
          final before = s.battle;
          s.advance(
            1 / 60,
            before == null
                ? asPushed(p.play(1 / 60), s)
                : f.play(before, 1 / 60),
          );
          if (before == null && s.battle != null) {
            fought++;
            expect(w.black, 1);
            expect(s.battle!.battle.monster(Side.mine).kindId, mine);
            expect(s.battle!.battle.monster(Side.theirs).kindId, beats(mine));
          }
          if (before != null && s.battle == null) {
            won = before.battle.won == Side.mine;
          }
          if (w.box case final Saying b) said.addAll(b.pages);
          // Never two in one place, nor in the wall.
          clearOfHelpers(w);
          final r = w.people.where((p) => p.id == 'rival').single;
          if (r.place == w.place.id) {
            final dx = r.x - w.you.x, dz = r.z - w.you.z;
            expect(dx * dx + dz * dz, greaterThan(0.4 * 0.4));
          }
        }
        expect(p.done, true);
        expect(fought, 1);
        expect(
          said,
          contains(
            w
                .named(won! ? rivalLost.single : rivalWon.single)
                .replaceAll('Your rival', 'Dex'),
          ),
        );
        // And on you go: out of the door, your own behind you.
        expect((w.place.id, w.story.won, w.fight), ('town', won, null));
        expect(w.people.where((p) => p.id == 'rival').single.place, '');
        final m = w.team.mine.single;
        expect((m.hp, m.level), (m.maxHp, won ? 6 : 5));
        w.box = null;
        // ignore: avoid_print
        print('$mine: ${won ? 'won' : 'lost'}');
      }
    },
    skip: haveExports ? false : noExports,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
