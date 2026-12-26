// A monster's book (EXPORTS.md, "A monster's book"), read back from the
// .glb of every kind: it says what the file's own clips say, no more and
// no less.
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  for (final type in MonsterKit.types.values) {
    test('${type.id}: its book says what its moves do', () {
      final sizes = <Object?>{};
      for (final d in [
        ...type.presets,
        for (final s in type.sliders)
          if (s.id == 'size') ...[
            s.setIn(type.start, s.min),
            s.setIn(type.start, s.max),
          ],
        for (var i = 1; i <= 4; i++) MonsterKit.shuffle(type.start, null, i),
      ]) {
        final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
        final extras = glbJson(exportMonsterGlb(m))!['extras']! as Map;
        final book = extras['book']! as Map;
        expect(book['family'], type.id);
        expect(book['familyLabel'], type.label);
        expect(book['sizeClass'], (extras['game']! as Map)['sizeClass']);
        expect(book['sizeClass'], isA<String>());
        sizes.add(book['sizeClass']);

        final clips = (extras['clips']! as Map).cast<String, Map>();
        final moves = (book['moves']! as Map).cast<String, Map>();
        // Every move with events is in it, and no other.
        expect(moves.keys, [
          for (final c in clips.entries)
            if (c.value['events'] != null) c.key,
        ]);
        expect(moves, contains('attack'));
        final gives = <String, List<String>>{};
        for (final MapEntry(key: id, value: move) in moves.entries) {
          final clip = clips[id]!;
          final words = [
            for (final e in clip['events']! as List)
              (e as Map)['event']! as String,
          ];
          for (final w in words) {
            // (A new word must be put in one of the two lists.)
            expect(
              monsterStatuses.contains(w) != monsterEffects.contains(w),
              isTrue,
              reason: '${type.id} $id: "$w"',
            );
          }
          expect(move['label'], clip['label']);
          expect(move['does'], words.toSet().toList());
          final hits = words.where((w) => w == 'hit').length;
          expect(move['hits'], hits == 0 ? null : hits);
          expect(move['range'], clip['range']);
          expect(move['advances'], clip['advances']);
          for (final w in words.toSet()) {
            if (monsterStatuses.contains(w)) (gives[w] ??= []).add(id);
          }
        }
        final suggests = book['suggests']! as Map;
        expect(suggests['gives'], gives);
        expect(suggests['resists'], gives.keys.toList());
      }
      // (A junkyard animal is one size: huge.)
      if (type.sliders.any((s) => s.id == 'size')) {
        expect(sizes.length, greaterThan(1), reason: 'small and big differ');
      } else {
        expect(sizes, hasLength(1));
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
