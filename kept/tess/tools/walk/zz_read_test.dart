import 'dart:io';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('read', () async {
    final log = File('/tmp/scratch/walk.log');
    final v = await WorldView.open(exported);
    for (final id in ['town', 'road_1', 'town_2', 'lab_inside', 'heal_inside', 'store_inside', 'ochre_house', 'plum_house']) {
      if (v.ready(id)) { log.writeAsStringSync('READ $id already\n', mode: FileMode.append); continue; }
      final t = Stopwatch()..start();
      await v.fetch(id);
      log.writeAsStringSync('READ $id ${t.elapsedMilliseconds} ms\n', mode: FileMode.append);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
