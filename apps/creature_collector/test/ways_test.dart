// From one area to the next and back. The second area here is only the first
// town over again under another name: no more than a floor to stand on.
import 'dart:math' as math;

import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/walk_camera.dart' show wrap;
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/ways.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every way there is has both its ends', () async {
    if (!haveExports) return;
    for (final (a, b) in ways) {
      for (final e in [a, b]) {
        expect(placeFiles, contains(e.place));
      }
    }
  });

  test(
    'over the end of the road, and back to where you left',
    () async {
      final s = Session(
        await WorldView.load(
          (f) => exported(f.replaceFirst('beyond.', 'town.')),
          of: const [...placeFiles, 'beyond'],
          joined: const [
            (
              (place: 'town', spot: 'exit_0', out: Out.north),
              (place: 'beyond', spot: 'exit_0', out: Out.north),
            ),
          ],
        ),
      )..shape(const Size(412, 612), () => const []);
      final w = s.world;
      w.story
        ..clockSet = true
        ..momCalled = true
        ..won = true;
      w
        ..picked('fireCat')
        ..goTo('town', 'start_0');
      w.story.won = true;
      w.follower!.hidden = false;
      w.team.first!.hp = 0; // (Nothing wild comes for one who cannot fight.)
      final end = w.place.spot('exit_0')!;
      void run(List<Do> what) {
        final p = Player(w, what);
        for (var i = 0; !p.done; i++) {
          expect(i, lessThan(60 * 60), reason: '${w.you.x} ${w.you.z}');
          s.advance(1 / 60, asPushed(p.play(1 / 60), s));
          expect(s.view.camera.position.x.isFinite, true);
        }
      }

      for (final side in [0.0, 1.5, -1.5]) {
        w.goTo('town', 'start_0');
        w.you
          ..x = end.x + side
          ..z = end.z + 4;
        run([Go(end.x + side, end.z - 1.5), Rest(1)]);
        expect(w.place.id, 'beyond');
        // (The end of the road there is north too: you come in going south, so
        // what was on your right still is.)
        expect(w.you.x, closeTo(end.x - side, 0.4));
        expect(w.you.z, inInclusiveRange(end.z + 0.9, end.z + 3));
        expect(wrap(w.you.facing).abs(), lessThan(0.4));
        final f = w.follower!;
        final far = math.sqrt(
          math.pow(f.x - w.you.x, 2) + math.pow(f.z - w.you.z, 2),
        );
        expect(far, lessThan(3));
        // And it is not taken for a way back at once.
        run([Rest(1)]);
        expect(w.place.id, 'beyond');
        run([Go(w.you.x, end.z - 1.5), Rest(1)]);
        expect(w.place.id, 'town');
        expect(w.you.x, closeTo(end.x + side, 0.5));
        expect(w.you.z, inInclusiveRange(end.z + 0.9, end.z + 3));
      }

      // Saved over there, opened over there.
      w.goTo('beyond', 'start_0');
      final kept = w.toKeep();
      expect((kept['at']! as Map)['place'], 'beyond');
    },
    skip: haveExports ? false : noExports,
    timeout: const Timeout.factor(6),
  );
}
