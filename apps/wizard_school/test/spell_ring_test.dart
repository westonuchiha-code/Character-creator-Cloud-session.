import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/sim/spell_ring.dart';

const dt = 1 / 60;

/// Plays [ring] through, each press [late] seconds off, for [seconds].
List<RingEvent> play(SpellRing ring, double late, {double seconds = 40}) {
  final all = <RingEvent>[];
  var going = 0.0;
  for (var t = 0.0; t < seconds; t += dt) {
    if (ring.step != RingStep.going) going = 0;
    final next = ring.next;
    final due =
        next != null &&
        going + dt >= ring.now.at(ring.done) * ring.now.lap + late;
    if (next != null) going += dt;
    all.addAll(ring.advance(dt, {if (due) next}));
    if (ring.step == RingStep.learned) break;
  }
  return all;
}

void main() {
  test('pressed in time, three rounds teach it without a miss', () {
    for (final late in [-0.12, 0.0, 0.12]) {
      final ring = SpellRing(spiderRounds);
      final e = play(ring, late);
      expect(ring.step, RingStep.learned, reason: '$late');
      expect(e, isNot(contains(RingEvent.miss)));
      expect(e.where((x) => x == RingEvent.hit).length, 18);
      expect(e.last, RingEvent.learned);
    }
  });

  test('too late, too soon, the wrong one or none at all: a miss', () {
    for (final late in [-0.3, 0.3, 99.0]) {
      expect(
        play(SpellRing(spiderRounds), late, seconds: 4),
        containsAllInOrder([RingEvent.go, RingEvent.miss]),
      );
    }
    final ring = SpellRing(spiderRounds);
    while (ring.step != RingStep.going) {
      ring.advance(dt);
    }
    expect(ring.advance(dt, {RingButton.north}), [RingEvent.miss]);
  });

  test('a miss starts only its own round again', () {
    final ring = SpellRing(spiderRounds);
    while (ring.round == 0) {
      play(ring, 0, seconds: dt);
      if (ring.step == RingStep.going) {
        // Straight through the first round.
        for (var t = dt; ring.step == RingStep.going; t += dt) {
          final due = t + dt >= ring.now.at(ring.done) * ring.now.lap;
          ring.advance(dt, {if (due) ring.next!});
        }
      }
    }
    expect(ring.round, 1);
    while (ring.step != RingStep.missed) {
      ring.advance(dt);
    }
    while (ring.step != RingStep.going) {
      ring.advance(dt);
    }
    expect((ring.round, ring.done, ring.tries), (1, 0, 2));
  });

  test('every round is quicker from button to button, with more of them', () {
    double gap(RingRound r) => r.lap / r.buttons.length;
    for (var i = 1; i < spiderRounds.length; i++) {
      expect(gap(spiderRounds[i]), lessThan(gap(spiderRounds[i - 1])));
      expect(
        spiderRounds[i].buttons.length,
        greaterThan(spiderRounds[i - 1].buttons.length),
      );
      // (Never so quick that one's time runs into the next.)
      expect(gap(spiderRounds[i]), greaterThan(SpellRing.window * 2 + 0.2));
    }
  });
}
