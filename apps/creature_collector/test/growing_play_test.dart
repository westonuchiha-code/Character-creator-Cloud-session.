// Growing as it is played and shown: levels, a fifth move, changing form
// or being kept from it, and a name for the caught one.
import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/battle/team.dart';
import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  late Session s;
  setUpAll(() async {
    if (!haveExports) return;
    s = Session(
      await WorldView.load(exported),
      await BattleView.load(exported, partners),
    )..shape(const Size(412, 612), () => const []);
  });

  /// Plays a wild fight of [m]'s to its end. All that was said.
  List<String> fight(
    Monster m,
    Fighter f, {
    int seed = 1,
    bool keep = false,
    int level = 3,
  }) {
    final team = Team()..add(m);
    team.put('bestBall', 40);
    final play = s.battle = BattlePlay(
      s.arena!,
      Battle(
        m,
        Monster('waterCrab', level)..hp = 1,
        wild: true,
        seed: seed,
        team: team.mine,
      ),
      team: team,
      opening: ['A wild one!'],
    );
    final said = <String>[];
    for (var i = 0; i < 60 * 400 && !play.done; i++) {
      var a = f.play(play, 1 / 60);
      if (keep && play.view.line.endsWith('is changing!')) {
        a = Asked(back: i.isEven);
      }
      s.advance(1 / 60, a);
      if (said.lastOrNull != play.view.line) said.add(play.view.line);
      // What the plate shows is never ahead of what was told, nor over.
      for (final side in Side.values) {
        expect(play.view.hp[side]!, lessThanOrEqualTo(play.view.whole[side]!));
      }
    }
    expect(play.done, true, reason: said.join(' | '));
    expect(play.view.level[Side.mine], m.level);
    if (m.up) {
      expect(play.view.whole[Side.mine], m.maxHp, skip: play.view.alone);
    }
    return said;
  }

  int hit(Monster m) => m.moveIds.indexWhere((i) => moves[i]!.power > 0);
  Monster nearly(String kind, int level) =>
      Monster(kind, level - 1)..learnt = Monster.learntAt(level) - 1;

  test('a level up, told and shown', () {
    final m = nearly('fireCat', 7);
    final said = fight(m, Fighter([0, hit(m)]));
    expect(
      said,
      containsAllInOrder([
        contains('fainted'),
        contains('experience'),
        'Fire Cat grew to level 7!',
      ]),
    );
  }, skip: haveExports ? false : noExports);

  test('a fifth move: one forgotten for it, or not learned', () {
    final m = nearly('fireCat', 6), had = [...m.moveIds];
    var said = fight(m, Fighter([0, hit(m)], says: ['Yes', 'Hiss']));
    expect(
      said,
      containsAllInOrder([
        'Fire Cat wants to learn Cinder.',
        'Fire Cat forgot Hiss...',
        'Fire Cat learned Cinder!',
      ]),
    );
    expect(m.moveIds, [had[0], 'cinder', had[2], had[3]]);

    final n = nearly('fireCat', 6);
    // (No to forgetting, yes to leaving it.)
    var asked = 0;
    final f = Fighter([0, hit(m)], says: ['No']);
    said = fight(n, _Then(f, Fighter([0, hit(m)]), () => asked++ > 0));
    expect(said, contains('Fire Cat did not learn Cinder.'));
    expect(n.moveIds, had);
  }, skip: haveExports ? false : noExports);

  test('each changes at sixteen, unless it is kept from it', () {
    for (final p in partners) {
      final m = nearly(p, 16), name = m.name;
      final said = fight(m, Fighter([0, hit(m)], says: ['No']));
      expect(m.kindId, kinds[p]!.becomes!.$2);
      expect(said.last, '$name changed into a ${m.kind.name}!');

      final k = nearly(p, 16);
      expect(
        fight(k, Fighter([0, hit(k)]), keep: true).last,
        '$name stopped changing.',
      );
      expect(k.kindId, p);
      // At its next level it tries again.
      k
        ..learnt = Monster.learntAt(17) - 1
        ..rest();
      fight(k, Fighter([0, hit(k)]));
      expect(k.kindId, kinds[p]!.becomes!.$2);
    }
  }, skip: haveExports ? false : noExports);

  test('a caught one gets the name you spell', () {
    final m = Monster('fireCat', 9);
    fight(m, Fighter([2, 0], names: 'Pebble'));
    final theirs = s.battle!.battle.monster(Side.theirs);
    expect((s.battle!.battle.caught, theirs.name), (true, 'Pebble'));
    expect(theirs.kind.name, 'Water Crab');
  }, skip: haveExports ? false : noExports);
}

/// Answers as [a] until [turn] says so, then as [b].
class _Then extends Fighter {
  _Then(this.a, this.b, this.turn) : super(const []);
  final Fighter a, b;
  final bool Function() turn;
  bool _second = false;
  Object? _was;

  @override
  Asked play(BattlePlay p, double dt) {
    if (p.box != null && !identical(p.box, _was)) {
      _was = p.box;
      if (turn()) _second = true;
    }
    return (_second ? b : a).play(p, dt);
  }
}
