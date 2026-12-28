import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'monster_rows.dart';

void main() {
  test('every kind of monster is walked in a file', () {
    expect({for (final f in monsterFiles) ...f}, MonsterKit.types.keys.toSet());
  });
  walkMonsters(monsterFiles[0]);
}
