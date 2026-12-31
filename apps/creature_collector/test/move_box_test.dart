import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/hud.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('any four moves it can know fit in the box, on both screens', () async {
    final hud = await Hud.load(exported);
    for (final (size, ratio) in const [
      (Size(412, 612), 1.5),
      (Size(451, 393), 1.65),
    ]) {
      for (final k in kinds.keys) {
        final all = {for (final (_, id) in kinds[k]!.learns) id}.toList();
        // (Which is over which in a column changes nothing.)
        for (final four in [
          for (final a in all)
            for (final c in all)
              if (a.compareTo(c) < 0)
                for (final b in all)
                  if (b != a && b != c)
                    for (final d in all)
                      if (d != a && d != c && b.compareTo(d) < 0) [a, b, c, d],
        ]) {
          final m = Monster(k, 5);
          m.moveIds
            ..clear()
            ..addAll(four);
          final over = hud.moveOver(m, size, ratio);
          expect(over, lessThanOrEqualTo(0), reason: '$k $four $size');
        }
      }
    }
  }, skip: haveExports ? false : noExports);
}
