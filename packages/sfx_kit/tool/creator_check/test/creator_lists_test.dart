// Holds sfx_kit's copy of the creators' lists against the creators
// themselves. When a creator gained, lost or renamed something, this
// fails and says what; then:
//   WRITE=1 flutter test      (from tool/creator_check: a new copy)
//   dart test                 (from sfx_kit: says which ids need sounds)
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sfx_creator_check/lists.dart';
import 'package:sfx_kit/sfx_kit.dart' show creatorLists, creatorSounds;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the copy matches the creators', () {
    final real = realLists();
    if (Platform.environment['WRITE'] == '1') {
      final b = StringBuffer(
        '// Written by tool/creator_check (WRITE=1 flutter test): the ids the\n'
        '// creators really make. Do not edit by hand.\n'
        "const creatorListsJson = r'''\n{\n",
      );
      b.write(
        [
          for (final e in real.entries)
            '${jsonEncode(e.key)}: [\n${e.value.map(jsonEncode).join(',\n')}\n]',
        ].join(',\n'),
      );
      b.write("\n}\n''';\n");
      File('../../lib/src/creator_lists.g.dart').writeAsStringSync('$b');
      return;
    }
    final read = (jsonDecode(jsonEncode(real)) as Map).cast<String, Object?>();
    expect(read.keys.toSet(), creatorLists.keys.toSet());
    for (final kind in read.keys) {
      final now = {for (final e in read[kind]! as List) (e as Map)['id']: e};
      final kept = {for (final e in creatorLists[kind]!) e['id']: e};
      expect(
        now.keys.toSet().difference(kept.keys.toSet()),
        isEmpty,
        reason: '$kind: new in the creator, unknown to the sounds',
      );
      expect(
        kept.keys.toSet().difference(now.keys.toSet()),
        isEmpty,
        reason: '$kind: gone from the creator',
      );
      for (final id in now.keys) {
        expect(kept[id], now[id], reason: '$kind $id changed');
      }
    }
    // And so every id in the table is one a creator makes.
    final sounds = creatorSounds()['sounds']! as Map;
    for (final kind in sounds.keys) {
      final ids = {for (final e in read[kind]! as List) (e as Map)['id']};
      for (final id in (sounds[kind] as Map).keys) {
        expect(ids, contains(id), reason: '$kind $id');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
