// Lists an item's wrong pixels by node pair (shown over nearest):
//   flutter test tool/flush_blame_test.dart --dart-define=ITEM=twolitre+none
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

import '../test/flush_test.dart' show everyCombo;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const which = String.fromEnvironment('ITEM', defaultValue: 'twolitre+none');
  test('blame', () async {
    final d = [
      ...everyCombo(),
      ...gameItemPresets,
    ].firstWhere((d) => d.name == which);
    final v = await buildItemNode(d);
    final scene = Scene(sky: 0xFF000000)..root.add(v.root);
    final pairs = <String, int>{};
    final r = flushCheck(
      d.name,
      scene,
      subject: v.root,
      blame: (s, n) {
        final k = '${s.node.name} over ${n.node.name}';
        pairs[k] = (pairs[k] ?? 0) + 1;
      },
    );
    // ignore: avoid_print
    print('$r');
    // ignore: avoid_print
    print(coplanarLayers(v.root));
    final list = pairs.entries.toList()..sort((a, b) => b.value - a.value);
    for (final e in list.take(12)) {
      // ignore: avoid_print
      print('${e.value}\t${e.key}');
    }
  });
}
