import 'dart:io';

import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

String mem() => File('/proc/self/status')
    .readAsLinesSync()
    .where((l) => l.startsWith('VmHWM') || l.startsWith('VmRSS'))
    .map(
      (l) =>
          '${l.split(':').first} ${int.parse(l.replaceAll(RegExp('[^0-9]'), '')) >> 10}',
    )
    .join(' ');
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('m', () async {
    print('NN begin ${mem()}');
    final t = Stopwatch()..start();
    final keep = <Object>[];
    if (const bool.fromEnvironment('ALL')) {
      keep.add(await WorldView.load(exported));
    } else {
      final v = await WorldView.open(exported);
      print('NN marks, you, monsters ${t.elapsedMilliseconds}');
      await v.fetch('home_bedroom');
      keep.add(v);
    }
    print('NN world ${t.elapsedMilliseconds} ms ${mem()}');
    keep.add(await BattleView.load(exported, partners));
    print('NN all ${t.elapsedMilliseconds} ms ${mem()}');
  });
}
