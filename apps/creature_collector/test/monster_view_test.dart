import 'dart:io';

import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/scene/monster_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('one that falls stays down', () async {
    for (final kind in kinds.keys) {
      final file = File('assets/exports/$kind.glb');
      if (!file.existsSync()) return markTestSkipped('not exported');
      final m = await MonsterView.load(file.readAsBytesSync());
      expect(m.clips['ko']!.loops, isFalse);
      m.play('ko', fade: 0);
      m.advance(m.clips['ko']!.lasts);
      final down = m.where('head_top');
      for (var i = 0; i < 20; i++) {
        m.advance(0.23);
        expect(
          (m.where('head_top') - down).length,
          lessThan(1e-6),
          reason: kind,
        );
      }
    }
  });
}
