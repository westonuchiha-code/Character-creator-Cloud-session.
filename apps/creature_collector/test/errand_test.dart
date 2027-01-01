// The professor's errand: the parcel from the shop, what comes of it, and
// what opens up after. And being healed, and where you wake up.
import 'dart:math' as math;

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/team.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/saved.dart';
import 'package:creature_collector/src/world/words.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/apart.dart';
import 'support/files.dart';
import 'support/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (!haveExports) {
    test('the errand', () {}, skip: noExports);
    return;
  }
  late WorldView view;
  late Session s;
  late World w;
  setUpAll(() async => view = await WorldView.load(exported));
  setUp(() {
    s = Session(view)..shape(const Size(412, 612), () => const []);
    w = s.world;
    w.box = null;
    w.story
      ..clockSet = true
      ..momCalled = true
      ..offered = true
      ..you = 'Nico'
      ..rival = 'Dex'
      ..parcel = false
      ..journal = false
      ..map = false
      ..healedAt = null;
    w.team.bag.clear();
    w.team.storage.clear();
    w.picked('fireCat');
    w.story.won = true;
    w.team.money = 3000;
  });

  /// Everything said while [what] is done, each page once.
  List<String> run(List<Do> what) {
    final said = <String>[];
    final p = Player(w, what);
    for (var i = 0; !p.done; i++) {
      expect(i, lessThan(60 * 240), reason: '${w.you.x} ${w.you.z}');
      s.advance(1 / 60, asPushed(p.play(1 / 60), s));
      clearOfHelpers(w);
      if (w.box case final Saying b when said.lastOrNull != b.page) {
        said.add(b.page);
      }
    }
    return said;
  }

  List<String> told(List<String> l) => [
    for (final t in l)
      t.replaceAll('{you}', 'Nico').replaceAll('{rival}', 'Dex'),
  ];

  /// Takes the row that begins with [row] in the list that is open.
  void row(String row) {
    final b = w.box! as Listing;
    b.chosen = b.rows.indexWhere((r) => r.what.startsWith(row));
    expect(b.chosen, isNot(-1), reason: row);
    w.advance(1 / 60, const Wish(use: true));
  }

  test('the parcel, the journal, the map, and the shop opens', () {
    // Nothing of it before its time.
    w.goTo('rival_house', 'start_1');
    expect(run([TalkTo('rival_sister'), Read()]), told(sisterAfter));
    w.goTo('store_inside', 'start_0');
    // Called over as you come in, without a word from you.
    final said = run([Rest(1), Read()]);
    expect(said, told([...clerkCalls, ...gotParcel, ...clerkWaits]));
    expect((w.story.parcel, w.team.bag['parcel']), (true, 1));
    // Only the once; and nothing is sold yet.
    expect(run([TalkTo('shop_clerk'), Read()]), told(clerkWaits));
    w.goTo('store_inside', 'start_0');
    run([Rest(1)]);
    expect(w.box, isNull);
    // It can be neither opened, sold nor thrown away.
    expect(items['parcel']!.key, true);
    // Back at the lab.
    for (final x in const [-1.0, 1.0]) {
      final again = x > 0;
      if (again) {
        w.story.journal = false;
        w.team.put('parcel');
      }
      w.goTo('lab_inside', 'start_0');
      final all = run([Go(x, 1.4), Go(x, -1.9), TalkTo('professor'), Read()]);
      expect(
        all,
        told([
          ...parcelAsks, ...parcelGiven, ...parcelThanks, ...rivalComes, //
          ...rivalAsks, ...journalGives, ...gotJournal, ...journalWhy,
          ...rivalBoasts,
        ]),
      );
      run([Rest(3)]);
      expect((w.story.journal, w.team.bag['parcel']), (true, null));
      final r = w.people.firstWhere((p) => p.id == 'rival');
      expect(r.place, '');
      expect(w.acting, false);
    }
    expect(run([TalkTo('professor'), Read()]), told(outThere));
    // Your rival said no; the sister gives you one all the same, once.
    w.goTo('rival_house', 'start_1');
    expect(
      run([TalkTo('rival_sister'), Read()]),
      told([...sisterMap, ...gotMap]),
    );
    expect((w.story.map, w.team.bag['townMap']), (true, 1));
    expect(run([TalkTo('rival_sister'), Read()]), told(sisterDone));
    expect(w.team.bag['townMap'], 1);
  });

  test('what you are given is seen in the hand that gives it', () {
    for (final (place, who, what, from) in const [
      ('road_1', 'road_walker', 'potion', 'hiker'),
      ('store_inside', 'shop_clerk', 'parcel', 'clerk'),
    ]) {
      w.goTo(place, 'start_0');
      final p = w.people.firstWhere((p) => p.id == who);
      if (place == 'road_1') {
        final (x, z) = p.near(p.x, p.z);
        w.you
          ..x = x + math.sin(p.facing) * 0.9
          ..z = z + math.cos(p.facing) * 0.9;
      }
      var seen = 0, highest = -9.0, tilt = 9.0;
      final play = Player(w, [
        if (place == 'road_1') TalkTo(who) else Rest(1),
        Read(),
        Rest(3),
      ]);
      for (var i = 0; !play.done; i++) {
        expect(i, lessThan(60 * 120), reason: from);
        s.advance(1 / 60, asPushed(play.play(1 / 60), s));
        var now = 0;
        s.scene.root.visit(Matrix4.identity(), (n, at) {
          if (n.name != 'held') return;
          now++;
          highest = at.getTranslation().y - p.y;
          tilt = 1 - at.getRotation().getColumn(1).y;
        });
        expect(now, lessThan(2));
        seen += now;
        // (Yours now: no longer in theirs.)
        if (w.team.bag[what] != null && p.gives == null) expect(now, 0);
      }
      // From when the hand closes until it is handed over, held out upright
      // (within 25 degrees).
      expect(seen, inInclusiveRange(45, 56), reason: from);
      expect(highest, inInclusiveRange(1.1, 1.5), reason: from);
      expect(tilt, lessThan(0.095), reason: from);
    }
  });

  test('the shop: bought, too dear, sold out, sold', () {
    w.story
      ..parcel = true
      ..journal = true;
    w.goTo('store_inside', 'start_0');
    run([TalkTo('shop_clerk'), Read()]);
    run([Pick(buys)]);
    row('Ball');
    run([HowMany(5)]);
    run([Pick('Yes')]);
    run([Read()]);
    expect((w.team.bag['ball'], w.team.money), (5, 2000));
    // Said no, nothing changes hands.
    row('Antidote');
    run([HowMany(2)]);
    run([Pick('No')]);
    expect((w.team.bag['antidote'], w.team.money), (null, 2000));
    row('Potion');
    expect(run([Read()]), told(soldOut));
    w.team.money = 90;
    row('Antidote');
    expect(run([Read()]), told(tooDear));
    // Never more than there is money for.
    w.team.money = 450;
    row('Ball');
    expect((w.box! as Counting).most, 2);
    w.advance(1 / 60, const Wish(back: true));
    row('Close');
    run([Pick(sells)]);
    row('Ball');
    run([HowMany(2)]);
    run([Pick('Yes')]);
    run([Read()]);
    expect((w.team.bag['ball'], w.team.money), (3, 650));
    // What belongs to the story is not in the list.
    w.team.put('townMap');
    w.advance(1 / 60, const Wish(back: true));
    run([Pick(sells)]);
    expect((w.box! as Listing).rows, hasLength(2));
    w.advance(1 / 60, const Wish(back: true));
    expect(run([Pick(leaves), Read()]), told(clerkBye));
    expect(w.acting, false);
  });

  test('healed, and you wake up there from then on', () {
    void lose() {
      final own = w.team.first!..hp = 1;
      final b = Battle(own, Monster('poisonMushroom', 50), seed: 1, wild: true);
      while (!b.over) {
        b.turn(b.usable(Side.mine).firstOrNull);
      }
      expect(b.won, Side.theirs);
      w.fought(b);
    }

    w.goTo('road_1', 'start_0');
    lose();
    expect((w.place.id, w.team.money), ('home_downstairs', 1500));
    run([Rest(1), Read()]);
    w.goTo('heal_inside', 'start_0');
    w.team.first!.hp = 1;
    run([TalkTo('heal_keeper'), Read(), Pick('No'), Read()]);
    expect((w.team.first!.hp, w.story.healedAt), (1, null));
    run([TalkTo('heal_keeper'), Read(), Pick('Yes'), Read()]);
    expect(w.team.first!.hp, w.team.first!.maxHp);
    expect((w.story.healedAt, w.acting), ('heal_inside', false));
    expect(storyOf(keepStory(w.story)).healedAt, 'heal_inside');
    w.goTo('road_1', 'start_0');
    lose();
    expect((w.place.id, w.team.money), ('heal_inside', 750));
    expect(run([Rest(1), Read()]), told(backAtHealers));
    expect(w.team.first!.hp, w.team.first!.maxHp);
  });

  test('the computer: one in, one out, never none that can fight', () {
    final two = Monster('waterCrab', 4);
    w.team.add(two);
    w.goTo('heal_inside', 'start_0');
    final t = w.place.thing('terminal')!;
    final said = run([
      Go(t.x, t.z + 1), LookAt('terminal'), Read(), Pick(takeOut), Read(), //
    ]);
    expect(said.last, storageEmpty.single);
    run([Pick(putIn)]);
    row(w.team.first!.name);
    expect(w.team.mine, [two]);
    expect(w.follower!.kind, 'waterCrab');
    row(two.name);
    expect(run([Read()]), told(needsOne));
    w.advance(1 / 60, const Wish(back: true));
    run([Pick(takeOut)]);
    row('Close');
    expect(w.team.storage, hasLength(1));
    run([Pick(takeOut)]);
    w.advance(1 / 60, const Wish(use: true));
    expect((w.team.mine.length, w.team.storage.length), (2, 0));
  });
}
