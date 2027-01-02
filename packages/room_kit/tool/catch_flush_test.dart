// The flush-surface check (test/flush_test.dart) on the catching things
// alone: each grade in its own look and in each clear colourway, and
// open as its `open` move leaves it. Prints every one's wrong pixels per
// 10000 (at most 5) and its coplanar area (none).
//
//   flutter test tool/catch_flush_test.dart --dart-define=THINGS=ctMatchbox
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/flush_subjects.dart';

const _things = String.fromEnvironment('THINGS');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final wanted = _things.isEmpty ? null : _things.split(',').toSet();
  test('catching things draw their layers in order', () {
    final bad = <String>[];
    for (final thing in catchThings) {
      if (wanted != null && !wanted.contains(thing.id)) continue;
      for (var g = 0; g < catchGrades; g++) {
        final t = roomObjectType(thing.typeId(g))!;
        final open = thing.clip(g, catchOpen);
        for (final way in [
          null,
          for (final w in colourwaysOf(t))
            if (w.isClear) w.id,
        ]) {
          for (final opened in [false, true]) {
            final n = objectNode(t, state: {'on': true}, colourway: way);
            if (opened) poseCatchThing(n, t.id, open, open.seconds);
            final name =
                'obj:${t.id}${way == null ? '' : '@$way'}'
                '${opened ? ':open' : ''}';
            final r = checkSubject(
              FlushSubject(name, flushScene()..root.add(n), n),
            );
            // ignore: avoid_print
            print('$r');
            // (Shut is what test/flush_test.dart holds it to; open is
            // told, and held to the same.)
            if (r.per10k > 5 || r.coplanar * 1e4 > 0.5) bad.add('$r');
          }
        }
      }
    }
    expect(bad, isEmpty);
  }, timeout: Timeout.none);
}
