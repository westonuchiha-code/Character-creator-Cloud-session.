import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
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
      var most = 0.0;
      for (final k in kinds.keys) {
        final all = {for (final (_, id) in kinds[k]!.learns) id}.toList()
          ..sort(
            (a, b) => moves[b]!.name.length.compareTo(moves[a]!.name.length),
          );
        // (The longest first in both columns.)
        for (final four in [
          for (var i = 0; i + 4 <= all.length; i++) all.sublist(i, i + 4),
        ]) {
          final m = Monster(k, 5);
          m.moveIds
            ..clear()
            ..addAll(four);
          final over = hud.moveOver(m, size, ratio);
          if (over > most) most = over;
          expect(over, lessThanOrEqualTo(0), reason: '$k $four $size');
        }
      }
    }
  }, skip: haveExports ? false : noExports);
}
