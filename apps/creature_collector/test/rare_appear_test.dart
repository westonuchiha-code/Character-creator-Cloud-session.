// A rare one shows it is one as it appears in a fight: its effect plays
// once at the start, and again for one that is sent out later.
import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart' show rareAppearNames;

import 'support/files.dart';

/// Born in its rare colours, and not.
const _rare = 0xAAAA, _plain = 1;

void main() {
  test('the effect is the creators\' own, and is exported', () async {
    expect(rareAppearNames().first, BattleView.rareEffect);
    expect(Monster(partners[0], 5, born: _rare).rare, isTrue);
    expect(Monster(partners[0], 5, born: _plain).rare, isFalse);
    for (final n in rareAppearNames()) {
      expect((await exported('effects/$n.png')).length, greaterThan(1000));
      expect((await exported('effects/$n.vfx.json')).length, greaterThan(100));
    }
  }, skip: haveExports ? null : noExports);

  test(
    'it plays once on a rare one as the fight begins, on no other',
    () async {
      final view = await BattleView.load(exported, partners);
      // (What clings to them plays too: only what is more than that counts.)
      Future<(int, int)> begun(int mine, int theirs) async {
        final b = Battle(
          Monster(partners[0], 5, born: mine),
          Monster(partners[1], 5, born: theirs),
          seed: 3,
        );
        await view.fetch({
          (Side.mine, b.monster(Side.mine).looks),
          (Side.theirs, b.monster(Side.theirs).looks),
        });
        final was = view.rareShown;
        view.begin(b);
        expect(view.rareShown, was, reason: 'the picture is still dark');
        final before = view.effects;
        for (var i = 0; i < 30; i++) {
          view.advance(1 / 60);
        }
        final playing = view.effects - before;
        // It is over in a second and a half, and does not come again.
        for (var i = 0; i < 150; i++) {
          view.advance(1 / 60);
        }
        expect(view.effects, before);
        return (view.rareShown - was, playing);
      }

      expect(await begun(_plain, _plain), (0, 0));
      expect(await begun(_plain, _rare), (1, 1));
      expect(await begun(_rare, _plain), (1, 1));
      expect(await begun(_rare, _rare), (2, 2));
    },
    skip: haveExports ? null : noExports,
  );
}
