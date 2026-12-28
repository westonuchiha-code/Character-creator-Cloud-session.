// The creators' table can't go stale quietly: every id in it is one the
// creators make, every sound is in the library, and nothing the
// creators make is forgotten. (tool/creator_check holds the lists used
// here against the creators themselves.)
import 'dart:convert';
import 'dart:io';

import 'package:sfx_kit/sfx_kit.dart';
import 'package:test/test.dart';

void main() {
  final table = creatorTable(), silent = creatorSilence();
  final names = {for (final s in allSfx) s.name};

  test('every selector still finds something', () {
    for (final (kind, selector, _) in creatorRules) {
      expect(deadWords(kind, selector), isEmpty, reason: kind);
    }
    for (final (kind, selector, _) in creatorSilent) {
      expect(deadWords(kind, selector), isEmpty, reason: 'silent $kind');
    }
  });

  test('every id has sounds, or a reason to be silent, never both', () {
    for (final kind in creatorLists.keys) {
      final ids = [for (final e in creatorLists[kind]!) e['id']! as String];
      expect(ids.toSet().length, ids.length, reason: '$kind: an id twice');
      for (final id in ids) {
        final has = table[kind]?.containsKey(id) ?? false;
        final quiet = silent[kind]?.containsKey(id) ?? false;
        expect(has != quiet, isTrue, reason: '$kind $id: $has $quiet');
      }
      expect(table[kind]!.keys.toSet().difference(ids.toSet()), isEmpty);
    }
    expect(creatorKinds.keys.toSet(), creatorLists.keys.toSet());
  });

  test('every moment offers several sounds, all in the library', () {
    table.forEach((kind, ids) {
      ids.forEach((id, entry) {
        for (final m in (entry['moments']! as List).cast<Map>()) {
          final sounds = (m['sounds'] as List).cast<String>();
          final at = '$kind $id: ${m['when']}';
          expect(sounds.toSet().length, sounds.length, reason: at);
          expect(sounds.length, greaterThan(1), reason: '$at: no choice');
          expect(sounds.toSet().difference(names), isEmpty, reason: at);
        }
      });
    });
  });

  test('every place and every weather has two background loops or more', () {
    final used = <String>{};
    for (final kind in [
      'room',
      'dungeon',
      'backdrop',
      'battleBackdrop',
      'timeOfDay',
      'look',
      'weather',
    ]) {
      table[kind]!.forEach((id, entry) {
        final always = (entry['moments']! as List).cast<Map>().firstWhere(
          (m) => m['when'] == 'all the time',
          orElse: () => fail('$kind $id has no background'),
        );
        final loops = [
          for (final n in (always['sounds'] as List).cast<String>())
            if (sfxByName(n)!.loop) n,
        ];
        expect(loops.length, greaterThan(1), reason: '$kind $id: $loops');
      });
    }
    // And no place loop is left that nothing uses.
    for (final ids in table.values) {
      for (final entry in ids.values) {
        for (final m in (entry['moments']! as List).cast<Map>()) {
          used.addAll((m['sounds'] as List).cast<String>());
        }
      }
    }
    expect({
      for (final s in allSfx)
        if (s.group == 'place' && s.loop && !used.contains(s.name)) s.name,
    }, isEmpty);
  });

  test('every moment a clip marks is in the table, at its time', () {
    var marked = 0;
    for (final kind in creatorLists.keys) {
      for (final e in creatorLists[kind]!) {
        for (final c in (e['cues'] as List? ?? const []).cast<Map>()) {
          marked++;
          final when = c['effect'] ?? c['cue'];
          final moments = (table[kind]![e['id']]!['moments']! as List)
              .cast<Map>();
          final m = moments.where((m) => m['when'] == when).toList();
          expect(m, hasLength(1), reason: '$kind ${e['id']}: $when');
          expect(m[0]['at'], contains(c['t']), reason: '$kind ${e['id']}');
          expect(c['t'], lessThanOrEqualTo(e['seconds'] as num));
        }
      }
    }
    expect(marked, greaterThan(50));
  });

  test('the export writes it beside the manifest', () {
    final dir = Directory.systemTemp.createTempSync('sfx_creators');
    addTearDown(() => dir.deleteSync(recursive: true));
    exportLibrary(dir, only: [allSfx.first]);
    final read = jsonDecode(
      File('${dir.path}/creator_sounds.json').readAsStringSync(),
    ) as Map;
    expect(read, jsonDecode(jsonEncode(creatorSounds())));
    expect(read['format'], 'sfx-for-creators/1');
  });
}
