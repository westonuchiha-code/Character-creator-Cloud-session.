import 'dart:math' as math;

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/journal.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/team.dart';
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/game/touch.dart';
import 'package:creature_collector/src/scene/battle_camera.dart' show Part;
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:flutter/widgets.dart' show Offset, Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every kind has its place, what it becomes right after it', () {
    expect(Journal.all.toSet(), kinds.keys.toSet());
    expect(Journal.all, hasLength(kinds.length));
    for (final MapEntry(key: id, value: k) in kinds.entries) {
      if (k.becomes case (_, final to)) {
        expect(Journal.numberOf(to), Journal.numberOf(id) + 1);
      }
      expect(k.about, isNotEmpty);
    }
    final j = Journal();
    expect(j.pages, isEmpty);
    j.saw('waterCrab');
    expect(j.pages, ['fireCat', 'burningPanther', 'waterCrab']);
    expect(j.caught, isEmpty);
    j.got('waterCrab');
    expect(j.caught, {'waterCrab'});
  });

  test(
    'met is seen, yours is caught, and each page shows the whole of it',
    () async {
      final view = await WorldView.load(exported);
      final arena = await BattleView.load(exported, partners);
      await arena.fetch({for (final k in kinds.keys) (Side.mine, k)});
      final hud = await Hud.load(exported);
      final s = Session(view, arena);
      final w = view.world
        ..story.momCalled = true
        ..goTo('lab_inside', 'start_0')
        ..picked('waterCrab')
        ..story.won = true;
      expect(w.journal.seen, {'waterCrab'});
      expect(w.journal.caught, {'waterCrab'});
      // One met and left; one caught; another Warden's two; one changed.
      void fight(
        Monster theirs,
        void Function(Battle) how, {
        bool wild = true,
      }) {
        final b = Battle(
          w.team.mine.first,
          theirs,
          wild: wild,
          seed: 1,
          others: wild ? const [] : [Monster('burningPanther', 2)],
        );
        how(b);
        w.fought(b);
      }

      void press(Wish wish) {
        for (var i = 0; w.black > 0 && i < 60; i++) {
          w.advance(1 / 30, const Wish());
        }
        w.advance(1 / 30, wish);
      }

      fight(Monster('poisonMushroom', 2), (b) {
        while (!b.over) {
          b.flee();
        }
      });
      expect(w.journal.seen, contains('poisonMushroom'));
      expect(w.journal.caught, {'waterCrab'});
      fight(Monster('fireCat', 2)..hp = 1, (b) {
        while (!b.over) {
          b.throwBall(items['bestBall']!);
          w.team.mine.first.rest();
        }
      });
      expect(w.journal.caught, {'waterCrab', 'fireCat'});
      // (Theirs that never came out are not seen.)
      w.team.mine.first.hp = 1;
      expect(w.journal.seen, isNot(contains('burningPanther')));
      w.team.rest();
      w.team.mine[0] = Monster('giantCrab', 30);
      fight(Monster('poisonMushroom', 2), wild: false, (b) {
        while (!b.over) {
          b.nextComes ? b.sendNext() : b.turn(b.usable(Side.mine).first);
        }
      });
      expect(w.journal.seen, containsAll(['burningPanther', 'giantCrab']));
      expect(w.journal.caught, {'waterCrab', 'fireCat', 'giantCrab'});
      w.box = null;

      // Not in the menu before the professor has given it to you.
      press(const Wish(menu: true));
      expect((w.box! as Choosing).choices, isNot(contains(World.notes)));
      press(const Wish(back: true));
      w.story.journal = true;
      for (final k in kinds.keys) {
        w.journal.got(k);
      }
      final touch = await TouchControls.load(exported);
      for (final (n, size) in const [
        Size(412, 612), Size(451, 393), Size(915, 412), //
      ].indexed) {
        // (The last: a phone held sideways, between its touch controls.)
        final sideways = size.width > 900, ratio = sideways ? 2.625 : 1.65;
        final dot = Hud.dotOn(size, ratio);
        touch.begin(size, ratio, dot);
        final area = sideways ? touch.clearOn(size, dot) : Offset.zero & size;
        List<Part> boxes(Paged p) =>
            Hud.inside(size, area, Hud.pageBoxes(hud, area.size, ratio, p));
        s.shape(
          size,
          () => Hud.inside(size, area, Hud.battleBoxes(hud, area.size, ratio)),
          boxes,
        );
        w.box = null;
        press(const Wish(menu: true));
        final menu = w.box! as Choosing;
        menu.chosen = menu.choices.indexOf(World.notes);
        press(const Wish(use: true));
        for (final (i, k) in Journal.all.indexed) {
          final list = w.box! as Listing;
          expect(list.choices[i], contains(kinds[k]!.name));
          list.chosen = i;
          s.advance(1 / 60, const Asked());
          s.advance(1 / 60, const Asked(use: true));
          expect((w.box! as Reading).kind, k);
          // (As tall as its page says, to the inch.)
          expect(
            arena.pictured!.size[1] / 0.0254,
            closeTo(kinds[k]!.height, 1),
            reason: k,
          );
          final [over, under] = boxes(w.box! as Reading);
          expect(
            hud.rowsOver(Hud.pageRows(w.box! as Reading).$1, area.size, ratio),
            0,
          );
          expect(identical(s.scene, arena.scene), true);
          // Its whole body between the two boxes, for as long as you look.
          // (Each is watched for long on one of the screens.)
          for (var f = 0; f < (i % 3 == n ? 16 : 3); f++) {
            for (var k = 0; k < 15; k++) {
              s.advance(1 / 30, const Asked());
            }
            final c = s.camera;
            final v = arena.pictured!;
            final at = v.where('head_top');
            for (final p in [
              at,
              v.middle,
              Vector3(v.middle.x, 0, v.middle.z),
            ]) {
              final q = c.view.transform3(p.clone());
              final t = math.tan(c.fov * math.pi / 360) * -q.z;
              final x = (q.x / (t * size.width / size.height) + 1) / 2;
              final y = (1 - q.y / t) / 2;
              expect(x, inInclusiveRange(0, 1), reason: '$k $size');
              expect(
                y,
                inInclusiveRange(over.bottom - 0.01, under.top + 0.02),
                reason: '$k $size',
              );
            }
          }
          s.advance(1 / 60, const Asked(back: true));
          expect((w.box! as Listing).chosen, i);
          expect(identical(s.scene, view.scene), true);
        }
      }
      // The longest rows there can be have room on both screens.
      final longest = [
        for (final k in kinds.values) ...[
          (what: '${k.name} L100', much: '100/100', dull: false),
          (what: '4  ${k.name}', much: 'caught', dull: false),
        ],
        for (final i in items.values) (what: i.name, much: 'x99', dull: false),
      ];
      for (final size in const [Size(412, 612), Size(451, 393)]) {
        final wide = hud.listWide(longest, Hud.dotOn(size, 1.65));
        expect(wide, lessThan(size.width));
      }
    },
    skip: haveExports ? false : noExports,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
