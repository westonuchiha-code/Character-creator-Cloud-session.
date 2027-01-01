// The Monster Creator's background builder: answers in order, hands
// trouble back and goes on, and keeps what a kind has worked out, so the
// second fairy is there at once with the same picture as the first.
import 'dart:isolate';

import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/monsters/monster_worker.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

var _count = 0;
int _job(int n) => switch (n) {
  < 0 => throw StateError('no'),
  // (As if the system had ended it.)
  0 => Isolate.exit(),
  _ => n * 100 + ++_count,
};

void main() {
  test('jobs are answered in order by one that stays', () async {
    final w = MonsterWorker(_job);
    final some = [w.run(1), w.run(2)];
    expect(await Future.wait(some), [101, 202]);
    await expectLater(w.run(-1), throwsA(contains('no')));
    expect(await w.run(3), 303);
  });

  test('one that dies is started again: nobody is left waiting', () async {
    final w = MonsterWorker(_job);
    expect(await w.run(1), 101);
    final bad = w.run(0), next = w.run(2);
    await expectLater(bad, throwsStateError);
    // (A new one: it counts from nothing.)
    expect(await next, 201);
    expect(await w.run(3), 302);
  }, timeout: const Timeout(Duration(seconds: 30)));

  test(
    'the page closed: it ends when idle, and starts again if asked',
    () async {
      final w = MonsterWorker(_job);
      final last = w.run(1);
      w.stay = false;
      expect(w.running, isTrue);
      expect(await last, 101);
      expect(w.running, isFalse);
      expect(await w.run(2), 201);
      expect(w.running, isFalse);
      w.stay = true;
      expect(await w.run(3), 301);
      expect(w.running, isTrue);
      w.stay = false;
      expect(w.running, isFalse);
    },
  );

  test('a fairy built again is the same and far quicker', () async {
    final f = MonsterFactory();
    final w = Stopwatch()..start();
    final a = await f.build(fairyType.start, FacetLook.ps1);
    final first = w.elapsedMilliseconds;
    w.reset();
    final other = fairyType.start.copyWith(
      parts: {...fairyType.start.parts, 'crown': 'horns'},
    );
    final b = await f.build(other, FacetLook.ps1);
    final again = w.elapsedMilliseconds;
    // ignore: avoid_print
    print('first $first ms, an option changed $again ms');
    final own = buildMonsterModel(other, FacetLook.ps1);
    expect(b.page, own.page);
    expect(b.triangles, own.triangles);
    expect(a.triangles, lessThan(b.triangles));
    expect(again, lessThan(first / 3));
  });
}
