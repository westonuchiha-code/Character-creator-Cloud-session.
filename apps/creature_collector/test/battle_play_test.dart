// A fight as it is played and shown, with the monsters as exported: every
// pairing to its end, and what the text box says.
import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/move_looks.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/battle/telling.dart';
import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  test('every partner has a look for each move it knows', () {
    for (final p in partners) {
      for (final id in Monster(p, 5).moveIds) {
        expect(moveLooks, contains(moves[id]!.name), reason: '$p: $id');
      }
    }
  });

  test('every look is some move\'s', () {
    final names = {for (final m in moves.values) m.name};
    expect(moveLooks.keys.where((n) => !names.contains(n)), isEmpty);
  });

  test('what happens is told in whole lines', () {
    final b = Battle(Monster(partners[0], 5), Monster(partners[1], 5), seed: 1);
    expect(told(b, Fainted(Side.theirs)), [
      'The other ${b.monster(Side.theirs).name} fainted!',
    ]);
    expect(told(b, Caught(Side.mine, Status.poisoned)), [
      '${b.monster(Side.mine).name} was poisoned!',
    ]);
  });

  test('every rival fight plays through to its end', () async {
    final view = await BattleView.load(exported, partners);
    final s = Session(await WorldView.load(exported));
    var won = 0, lost = 0;
    for (final (i, mine) in partners.indexed) {
      final theirs = beats(mine);
      s.battle = BattlePlay(
        view,
        Battle(Monster(mine, 5), Monster(theirs, 5), seed: 7 + i),
        opening: ['Your rival sends out a monster!'],
      );
      final play = s.battle!, who = Fighter([0, 1, 0]);
      var t = 0.0;
      while (!play.done && t < 400) {
        s.advance(1 / 60, who.play(play, 1 / 60));
        t += 1 / 60;
      }
      expect(play.done, isTrue, reason: '$mine against $theirs');
      for (final side in Side.values) {
        expect(view.hp[side], closeTo(play.battle.monster(side).hp, 1e-6));
        expect(view.statusOf(side), play.battle.monster(side).status);
      }
      expect(view.line, contains('fainted'));
      play.battle.won == Side.mine ? won++ : lost++;
    }
    expect(won + lost, 3);
  });
}
