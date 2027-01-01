import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/sim/solids.dart';
import 'package:wizard_school/src/sim/spell.dart';

void main() {
  Solids ground() => Solids()..box(-30, -1, -30, 30, 0, 30);

  /// Casts holding for [hold] seconds; what was hit, and where it ended.
  (String, int) cast(Caster c, double hold) {
    final hits = <String>[];
    var lost = 0;
    c.begin();
    for (var t = 0.0; t < hold + 2; t += 1 / 60) {
      c
        ..advance(
          1 / 60,
          down: t < hold,
          blow: () => Bolt(0, 1, 0, 0, 0, 1, big: c.big),
        )
        ..fly(1 / 60, hit: (x, _) => hits.add(x.id), lost: (_) => lost++);
    }
    expect(c.busy, false);
    expect(c.bolts, isEmpty);
    return ((hits..sort()).join(' '), lost);
  }

  test('a tap hits what it reaches, once', () {
    final c = Caster(ground(), [
      Castable('a', 0, 1, 5),
      Castable('b', 1.5, 1, 5),
    ]);
    expect(cast(c, 0), ('a', 0));
    expect(cast(c, 0), ('', 1));
  });

  test('held longer it is big and takes the next one along', () {
    final c = Caster(ground(), [
      Castable('a', 0, 1, 5),
      Castable('b', 1.5, 1, 5),
      Castable('far', 0, 1, 8.5),
    ]);
    expect(cast(c, 1).$1, 'a b');
  });

  test('a wall stops it, and hides what is behind from the aim', () {
    final things = [Castable('a', 0, 1, 5)];
    final open = Caster(ground(), things);
    expect(open.target(0, 1, 0, 0)?.id, 'a');
    expect(open.target(0, 1, 0, 3.14), isNull);
    final c = Caster(ground()..box(-2, 0, 2.5, 2, 3, 3), things);
    expect(c.target(0, 1, 0, 0), isNull);
    expect(cast(c, 0), ('', 1));
  });

  test('of two before her the nearest is meant', () {
    final c = Caster(ground(), [
      Castable('far', 0, 1, 7),
      Castable('near', 0.5, 1, 4),
      Castable('beyond', 0, 1, 20),
    ]);
    expect(c.target(0, 1, 0, 0)?.id, 'near');
  });
}
