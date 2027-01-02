// Every move has a look of its own, and every look can be played: its
// effects are exported, and a monster without its clips or points still
// plays it.
import 'dart:convert';
import 'dart:io';

import 'package:creature_collector/src/battle/move_looks.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  final dir = Directory('assets/exports/effects');
  late final file = jsonDecode(
    File('${dir.path}/attack_looks.json').readAsStringSync(),
  ) as Map<String, Object?>;
  late final looks = file['looks']! as Map<String, Object?>;

  test('every move has its own look, and each is one there is', () {
    final seen = <String, String>{};
    for (final m in [...moves.values, flail]) {
      final look = m == flail ? flailLook : moveLooks[m.name];
      expect(look, isNotNull, reason: m.name);
      expect(looks, contains(look), reason: m.name);
      expect(seen[look], isNull, reason: '${m.name} looks like ${seen[look]}');
      seen[look!] = m.name;
    }
    for (final MapEntry(key: name, value: look) in readyLooks.entries) {
      final m = moves.values.firstWhere((m) => m.name == name);
      expect(m.charges, isNotNull, reason: name);
      expect(looks, contains(look));
      expect(seen[look], isNull, reason: '$name looks like ${seen[look]}');
      seen[look] = name;
    }
    // (And every move that gets ready first is seen doing so.)
    for (final m in moves.values) {
      if (m.charges != null) expect(readyLooks, contains(m.name));
    }
  }, skip: haveExports ? false : noExports);

  test('moves that hit several times have a look that does', () {
    for (final m in moves.values) {
      if (m.hits == null) continue;
      final look = looks[moveLooks[m.name]]! as Map;
      expect(look['hitGap'], greaterThan(0), reason: m.name);
      expect(
        (look['steps']! as List).any((s) => (s as Map)['eachHit'] == true),
        isTrue,
        reason: m.name,
      );
    }
  }, skip: haveExports ? false : noExports);

  test('the effects of every look were exported, and it ends on a clip every '
      'monster has', () {
    for (final e in (file['effects']! as List).cast<String>()) {
      expect(File('${dir.path}/$e.png').existsSync(), isTrue, reason: e);
      expect(File('${dir.path}/$e.vfx.json').existsSync(), isTrue, reason: e);
    }
    for (final MapEntry(key: name, :value) in looks.entries) {
      final look = value! as Map;
      expect(
        (look['clips']! as List).last,
        anyOf('attack', 'castMagic', 'guard'),
        reason: name,
      );
      for (final s in (look['steps']! as List).cast<Map<String, Object?>>()) {
        expect(file['effects'], contains(s['effect']), reason: name);
      }
    }
  }, skip: haveExports ? false : noExports);
}
