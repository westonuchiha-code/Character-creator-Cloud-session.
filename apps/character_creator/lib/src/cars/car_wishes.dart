// What was chosen for a car stays chosen: a choice another one pushes out
// (a porthole, by an open top) is remembered, and comes back by itself as
// soon as it goes with the rest again.
import 'package:car_kit/car_kit.dart';

/// The choices pushed out, waiting to come back: slot id to option id,
/// and damage by part.
typedef CarWishes = ({Map<String, String> parts, Map<String, String> damage});

const CarWishes noCarWishes = (parts: {}, damage: {});

/// [next] (a change made to [was]) repaired, with every choice in [wishes]
/// that goes with it again put back, and the wishes left after it. What
/// [next] itself changes is the newer choice: its old wish is forgotten,
/// and nothing put back may push anything out.
(CarDesign, CarWishes) carWithWishes(
  CarDesign was,
  CarDesign next,
  CarWishes wishes,
) {
  var d = CarKit.repair(next);
  Map<String, String> left(
    Map<String, String> wish,
    Map<String, String> before,
    Map<String, String> asked,
    Map<String, String> got,
  ) => {
    for (final e in wish.entries)
      if (asked[e.key] == before[e.key]) e.key: e.value,
    // (Pushed out now: it was there before, and nobody changed it.)
    for (final e in asked.entries)
      if (before[e.key] == e.value && got[e.key] != e.value) e.key: e.value,
  };
  final parts = left(wishes.parts, was.parts, next.parts, d.parts)
    ..remove('body');
  final damage = left(wishes.damage, was.damage, next.damage, d.damage);

  // [t]: [d] with some wishes asked for. Taken only if they are the only
  // change (nothing on the car goes for them).
  bool take(CarDesign asked) {
    final t = CarKit.repair(asked);
    if (t == d || CarKit.validate(t).isNotEmpty) return false;
    bool only(
      Map<String, String> now,
      Map<String, String> then,
      Map<String, String> wish,
    ) => {
      ...now.keys,
      ...then.keys,
    }.every((k) => now[k] == then[k] || then[k] == wish[k]);
    if (!only(d.parts, t.parts, parts)) return false;
    if (!only(d.damage, t.damage, damage)) return false;
    d = t;
    parts.removeWhere((k, v) => d.parts[k] == v);
    damage.removeWhere((k, v) => d.damage[k] == v);
    return true;
  }

  if (parts.isNotEmpty || damage.isNotEmpty) {
    // All at once (wheels may only fit together), then one by one, again
    // while any goes back (one may need another).
    take(
      d.copyWith(
        parts: {...d.parts, ...parts},
        damage: {...d.damage, ...damage},
      ),
    );
    for (var again = true; again;) {
      again = false;
      for (final e in [...parts.entries]) {
        if (take(d.withPart(e.key, e.value))) again = true;
      }
      for (final e in [...damage.entries]) {
        if (take(d.copyWith(damage: {...d.damage, e.key: e.value}))) {
          again = true;
        }
      }
    }
  }
  return (d, (parts: parts, damage: damage));
}
