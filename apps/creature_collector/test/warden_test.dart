import 'dart:math' as math;

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/telling.dart';
import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/warden.dart';
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';
import 'support/stand_in.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('several of theirs, one after the other', () {
    Battle fight(Monster mine, {List<Monster>? team}) => Battle(
      mine,
      Monster('waterCrab', 2),
      team: team ?? [mine],
      against: 'Somebody',
      others: [Monster('poisonMushroom', 2)],
      seed: 3,
    );

    /// Fights on until one of theirs is down.
    void downOne(Battle b) {
      while (!b.over && !b.nextComes) {
        b.turn(3);
      }
    }

    test('the next one comes when one is down, and then you have won', () {
      final b = fight(Monster('fireCat', 20));
      downOne(b);
      expect((b.over, b.nextComes), (false, true));
      final out = b.sendNext();
      expect(told(b, out.single), ['Somebody sends out Poison Mushroom!']);
      expect(b.monster(Side.theirs).kindId, 'poisonMushroom');
      expect(b.nextComes, false);
      downOne(b);
      expect((b.over, b.won), (true, Side.mine));
    });

    test('you can change yours in between, and nobody loses a go', () {
      final a = Monster('fireCat', 20), c = Monster('waterCrab', 20);
      final b = fight(a, team: [a, c]);
      downOne(b);
      final hp = c.hp, learnt = a.learnt;
      expect(b.sendNext(c).whereType<Sent>().length, 2);
      expect(b.monster(Side.mine), c);
      expect(c.hp, hp);
      // Only who faced this one learns from it.
      downOne(b);
      expect(a.learnt, learnt);
      expect(c.learnt, greaterThan(Monster.learntAt(20)));
    });
  });

  group('in the world', skip: haveExports ? false : noExports, () {
    late WorldView view;
    late BattleView arena;
    setUpAll(() async {
      view = await WorldView.load(exported);
      arena = await BattleView.load(exported, [...partners, 'giantCrab']);
    });

    (Session, Warden) begin({int level = 12, List<(String, int)>? has}) {
      final w = view.world;
      w
        ..people.removeWhere((p) => p is Warden)
        ..story.you = 'Nico'
        ..story.rival = 'Dex'
        ..story.momCalled = true
        ..goTo('lab_inside', 'start_0')
        ..picked('waterCrab')
        ..story.won = true
        ..goTo('town', 'lab_door_out')
        ..you.x = 0.5
        ..you.z = -6;
      w.team
        ..mine[0] = Monster('waterCrab', level)
        ..money = 3000;
      w.follower!.through(w.you);
      final p = standIn(has: has);
      w.people.add(p);
      view.advance(0);
      return (
        Session(view, arena)
          ..seed = 5
          ..shape(const Size(412, 612), () => const []),
        p,
      );
    }

    test('sees straight ahead only, so far, and not through a wall', () {
      final (s, p) = begin();
      final you = s.world.you, place = s.world.place;
      bool at(double x, double z) {
        you
          ..x = x
          ..z = z;
        return p.sees(you, place);
      }

      expect(at(0.5, -12), true);
      expect(at(p.x + p.sight + 0.1, -12), false);
      expect(at(0.5, -11), false, reason: 'to the side');
      expect(at(p.x - 1, -12), false, reason: 'behind');
      // (The lab's wall between the two.)
      p
        ..x = 28
        ..z = -5
        ..facing = 3.14159;
      expect(at(28, -9), false, reason: 'through a wall');
      p.beaten = true;
      p.goBack();
      expect(at(0.5, -12), false, reason: 'beaten');
    });

    test('comes up, has a say, fights; beaten, pays, and never again', () {
      final (s, p) = begin();
      final w = s.world;
      w.team.first!.hp -= 5;
      final player = Player(w, [
        Go(0.5, -12),
        Read(),
        Go(0.5, -17),
        Go(0.5, -8),
        Rest(1),
      ]);
      final f = Fighter([0, 3], says: const ['No']);
      final said = <String>{}, lines = <String>[];
      var fights = 0, startled = false, asked = false;
      for (var i = 0; i < 60 * 300 && !player.done; i++) {
        final b = s.battle;
        s.advance(
          1 / 60,
          b == null ? asPushed(player.play(1 / 60), s) : f.play(b, 1 / 60),
        );
        startled = startled || w.startled == p;
        // You both stay in the picture, upright, as they come up to you.
        if (w.startled == p ||
            (startled && s.battle == null && w.fight == null && !p.beaten)) {
          for (final who in <Vector3>[
            Vector3(w.you.x, 1.2, w.you.z),
            Vector3(p.x, 1.2, p.z),
          ]) {
            final to = who - s.camera.position;
            final deep = to.dot(s.camera.forward);
            final aside =
                (to.x * math.cos(s.camera.yaw) - to.z * math.sin(s.camera.yaw))
                    .abs();
            expect(
              aside / deep,
              lessThan(math.tan(55 * math.pi / 360) * 412 / 612),
            );
          }
        }
        if (w.box case final Saying b) said.addAll(b.pages);
        if (b == null && s.battle != null) {
          fights++;
          expect(w.black, 1);
          final dx = p.x - w.you.x, dz = p.z - w.you.z;
          expect(dx * dx + dz * dz, inInclusiveRange(1.0, 1.5));
          expect(s.battle!.battle.wild, false);
        }
        if (s.battle case final b?) {
          asked = asked || b.box is Choosing;
          if (lines.lastOrNull != b.view.line) lines.add(b.view.line);
        }
      }
      expect(player.done, true);
      expect((fights, startled), (1, true));
      expect(asked, false, reason: 'nothing to change to');
      expect(said, contains('Stand-in: (Stand-in line before the fight.)'));
      expect(
        lines,
        containsAllInOrder([
          'Stand-in wants to fight!',
          'Stand-in sends out Fire Cat!',
          'Go, Water Crab!',
          'Stand-in sends out Water Crab!',
          'Nico beat Stand-in!',
          'Stand-in: (Stand-in line on being beaten.)',
          r'Nico got $45 for winning!',
        ]),
      );
      expect((p.beaten, w.team.money, w.place.id), (true, 3045, 'town'));
      // (Not made well for it, as the old game does not.)
      expect(w.team.first!.hp, lessThan(w.team.first!.maxHp - 4));
      expect(w.story.won, true);

      // Spoken to afterwards.
      w.you
        ..x = p.x + 1
        ..z = p.z
        ..facing = -1.5708;
      said.clear();
      final again = Player(w, [TalkTo(p.id), Rest(1)]);
      for (var i = 0; i < 60 * 20 && !again.done; i++) {
        s.advance(1 / 60, asPushed(again.play(1 / 60), s));
        if (w.box case final Saying b) said.addAll(b.pages);
      }
      expect(said, {'Stand-in: (Stand-in line for afterward.)'});
      expect(s.battle, null);
      w.box = null;
    });

    test('beats you: home, all well, half the money; then waits again', () {
      final (s, p) = begin(level: 2, has: const [('giantCrab', 30)]);
      final w = s.world;
      final player = Player(w, [Go(0.5, -12), Read(), Rest(2)]);
      final f = Fighter([0]);
      for (var i = 0; i < 60 * 120 && w.place.id == 'town'; i++) {
        final b = s.battle;
        s.advance(
          1 / 60,
          b == null ? asPushed(player.play(1 / 60), s) : f.play(b, 1 / 60),
        );
      }
      expect((w.place.id, w.team.money), ('home_downstairs', 1500));
      expect(w.team.first!.hp, w.team.first!.maxHp);
      expect((p.beaten, p.x, p.z), (false, -4, -12));
      final home = Player(w, [Read(), Rest(1)]);
      for (var i = 0; i < 60 * 30 && !home.done; i++) {
        s.advance(1 / 60, asPushed(home.play(1 / 60), s));
      }
      expect(w.box, null);
      w.goTo('town', 'lab_door_out');
      w.you
        ..x = 0.5
        ..z = -12;
      expect(p.sees(w.you, w.place), true);
    });

    test('no running, no ball; you may change yours between two of theirs', () {
      final (s, p) = begin();
      final w = s.world;
      w.team
        ..mine.add(Monster('poisonMushroom', 12))
        ..put('ball', 1);
      final player = Player(w, [Go(0.5, -12), Read(), Rest(1)]);
      for (var i = 0; i < 60 * 60 && s.battle == null; i++) {
        s.advance(1 / 60, asPushed(player.play(1 / 60), s));
      }
      final b = s.battle!;
      final lines = <String>{};
      void until(Fighter f, bool Function() seen) {
        for (var i = 0; i < 60 * 60 && !seen(); i++) {
          s.advance(1 / 60, f.play(b, 1 / 60));
          lines.add(b.view.line);
        }
        expect(seen(), true);
      }

      until(
        Fighter([3]),
        () => lines.contains("You can't run from another Warden!"),
      );
      until(
        Fighter([2, 0]),
        () => lines.contains("You can't catch another Warden's monster!"),
      );
      expect(w.team.bag['ball'], 1);
      b.picking = Picking.what;
      until(Fighter([0, 3]), () => b.box is Choosing);
      expect((b.box! as Choosing).question, 'Change your monster?');
      until(
        Fighter([1], says: const ['Yes']),
        () => b.battle.monster(Side.mine).kindId == 'poisonMushroom',
      );
      until(Fighter([0, 3]), () => b.battle.over);
      expect(b.battle.won, Side.mine);
      until(Fighter([0]), () => s.battle == null);
      expect(p.beaten, true);
      w.people.remove(p);
    });

    test('five stand by the first road, each with someone to send', () async {
      final fresh = await WorldView.load(exported);
      final all = fresh.world.people.whereType<Warden>();
      expect(all.length, 5);
      expect(all.every((p) => p.has.isNotEmpty && !p.beaten), true);
      expect({for (final p in all) p.place}, {'road_1'});
    });
  });
}
