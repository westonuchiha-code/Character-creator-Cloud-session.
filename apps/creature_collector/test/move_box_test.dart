import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/team.dart';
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
        final all = {
          for (final (_, id) in kinds[k]!.learns) id,
          for (final i in items.values)
            if (i.teaches case final id? when kinds[k]!.canLearn(id)) id,
        };
        // The worst four there can be: the two widest names side by side, and
        // any others under them (for the widest type).
        final wide = all.toList()
          ..sort((a, b) => hud.nameWide(b).compareTo(hud.nameWide(a)));
        final [first, second, ...rest] = wide;
        for (final four in [
          [first, second],
          for (final c in rest) [first, second, c],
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
