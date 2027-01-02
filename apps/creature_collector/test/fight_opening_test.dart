import 'dart:io';

import 'package:creature_collector/src/game/fight_opening_view.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  final have = File('assets/exports/fightOpenings/fight_openings.json')
      .existsSync();

  test('the kind of fight', () {
    String of(bool wild, bool warden, bool night) =>
        fightOpeningCase(wild: wild, warden: warden, night: night);
    expect(of(true, false, false), 'wild_day');
    expect(of(true, false, true), 'wild_night');
    expect(of(false, true, true), 'warden');
    expect(of(false, false, false), 'rival');
    expect(fightOpeningPicks.keys, {
      'wild_day',
      'wild_night',
      'warden',
      'rival',
    });
  });

  test('not exported: fights start as they did', () async {
    expect(await FightOpeningView.load((p) async => throw 'none'), isNull);
  });

  test(
    'covers the walking picture, then the fight is shown; hurried',
    () async {
      final view = (await FightOpeningView.load(exported))!;
      // Every pick is one of the file, and so is every other by name.
      for (final name in fightOpeningPicks.values) {
        expect(view.all[name], isNotNull);
      }
      expect(view.all.names.length, greaterThanOrEqualTo(12));
      expect(view.playing, isFalse);
      expect(view.multiply, (1.0, 1.0, 1.0));
      for (final which in fightOpeningPicks.keys) {
        expect(view.covered(which), isFalse);
        expect(view.playing, isTrue);
        var t = 0.0;
        while (!view.covered(which)) {
          view.advance(1 / 60);
          t += 1 / 60;
        }
        final o = view.all[fightOpeningPicks[which]!]!;
        expect(t, closeTo(o.swapAt, 1 / 30));
        expect(view.now!.swapped, isTrue);
        while (view.playing) {
          view.advance(1 / 60);
          t += 1 / 60;
        }
        expect(t, closeTo(o.seconds, 1 / 30));
        // The button gets on with it.
        view
          ..covered(which)
          ..advance(0, hurried: true);
        var quick = 0.0;
        while (view.playing) {
          view.advance(1 / 60);
          quick += 1 / 60;
        }
        expect(quick, closeTo(o.seconds / FightOpeningView.hurry, 1 / 30));
      }
      // A kind with no opening of its own is not held up.
      expect(view.covered('something_else'), isTrue);
      expect(view.playing, isFalse);
      // Any other can be put in by name.
      await view.choose('wild_day', 'jaws');
      expect(view.covered('wild_day'), isFalse);
      expect(view.all['jaws']!.at(0).frame, 0);
      await expectLater(
        view.choose('wild_day', 'no_such'),
        throwsArgumentError,
      );
      view.dispose();
    },
    skip: have ? false : noExports,
  );
}
