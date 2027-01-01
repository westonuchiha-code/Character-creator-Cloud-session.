// The ready-made people (character_kit's `castPeople`): each one's
// creator file in exports/cast_people is that design and loads back, all
// it wears is there, and it exports with its moves.
//
//   WRITE=true flutter test test/cast_people_test.dart
// writes the files again.
import 'dart:convert';
import 'dart:io';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

final _dir = Directory('exports/cast_people');
const _json = JsonEncoder.withIndent('  ');

File _file(String id) => File('${_dir.path}/$id.character.json');

/// [d] as its file holds it, to compare value by value (the order its
/// clothes are listed in means nothing).
Object? _plain(RealisticDesign d) => jsonDecode(jsonEncode(d.toJson()));

void main() {
  test('everybody has a nose, eyes, lips and brows nobody else has', () {
    final seen = <String, String>{};
    for (final MapEntry(:key, :value) in castPeople.entries) {
      final f = value().face;
      final own = [f.nose, f.eyes, f.lips, f.brows];
      expect(own, isNot(contains(null)), reason: key);
      expect(seen[own.join(' ')], isNull, reason: key);
      seen[own.join(' ')] = key;
    }
  });

  final write = Platform.environment['WRITE'] == 'true';

  test('a file for each, and no others', () {
    if (write) {
      _dir.createSync(recursive: true);
      for (final e in castPeople.entries) {
        _file(e.key)
            .writeAsStringSync('${_json.convert(e.value().toJson())}\n');
      }
    }
    final there = _dir.existsSync()
        ? {
            for (final f in _dir.listSync())
              if (f.path.endsWith('.character.json'))
                f.uri.pathSegments.last.replaceAll('.character.json', ''),
          }
        : <String>{};
    expect(there, castPeople.keys.toSet());
    final names = [for (final p in castPeople.values) p().name];
    expect(names.toSet(), hasLength(names.length));
  });

  for (final e in castPeople.entries) {
    test('${e.key}: its file is it, all it wears is there', () {
      final d = e.value();
      final j =
          jsonDecode(_file(e.key).readAsStringSync()) as Map<String, Object?>;
      expect(j, jsonDecode(jsonEncode(d.toJson())));
      final back = RealisticDesign.fromJson(j);
      expect(_plain(back), _plain(d));
      for (final c in d.clothes.entries) {
        final slot = PartSlot.values.byName(c.key);
        if (c.value == LowWear.bare) {
          expect(d.wear!.at(slot), isNull, reason: c.key);
        } else {
          expect(d.wear!.at(slot)?.id, c.value, reason: c.key);
        }
      }
    });

    test('${e.key}: exports with its moves', () {
      const moves = ['idle', 'walk', 'run', 'wave', 'talkCalm'];
      final d = e.value();
      final glb = realisticGlbJob((d.toJson(), moves, false, 256));
      final json = glbJson(glb)!;
      expect({
        for (final a in json['animations'] as List) (a as Map)['name'],
      }, containsAll(moves));
      expect(_plain(realisticGlbDesign(glb)!), _plain(d));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
