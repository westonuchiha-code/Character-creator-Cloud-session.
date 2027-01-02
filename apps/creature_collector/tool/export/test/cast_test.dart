// The cast to pick from (lib/cast.dart): each is made of what the creator
// has, comes out of the export as a file with its own moves, and none of
// those moves runs it into itself.
//   flutter test test/cast_test.dart [--dart-define=ONLY=road1,ollie]
import 'package:character_creator/src/moves/moves.dart' show moveById;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:export_assets/cast.dart';
import 'package:export_assets/people.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_test.dart' show monsters;

const _only = String.fromEnvironment('ONLY');

/// Clothes that hang long over the legs, by how their ids begin: not for
/// this cast.
const _long = [
  'low_parka', 'low_rain', 'low_robe', 'low_clear_mac', 'low_poncho', //
  'low_fleece_blanket', 'low_work_doctor', 'low_dress', 'low_clear_dress',
  'low_uniform_dress', 'low_vinyl_dress',
];

void main() {
  final only = _only.split(',');
  final who = [
    for (final c in cast)
      if (_only.isEmpty || only.contains(c.id) || only.contains(c.place.name))
        c,
  ];

  test('told apart: ids, names and looks', () {
    expect({for (final c in cast) c.id}.length, cast.length);
    expect({for (final c in cast) c.name}.length, cast.length);
    // (Nor the name of anybody already in the game.)
    final taken = {
      for (final p in people.values) p.$1['name'],
      for (final make in townspeople.values) make().name,
    };
    for (final c in cast) {
      expect(taken, isNot(contains(c.name)), reason: c.id);
      expect(c.who, isNotEmpty);
      expect(c.place.warden, c.win != null && c.lose != null, reason: c.id);
      expect(c.place.warden, c.monsters.isNotEmpty, reason: c.id);
      for (final m in c.monsters) {
        expect(monsters, contains(m), reason: c.id);
      }
      for (final m in c.moves) {
        expect(moveById(m), isNotNull, reason: '${c.id}: $m');
      }
    }
  });

  test('made of what the creator has, and read back the same', () {
    for (final c in who) {
      final d = c.design();
      expect(d.outfit, isNotNull, reason: c.id);
      for (final MapEntry(key: slot, value: id) in d.clothes.entries) {
        if (id == LowWear.bare) continue;
        expect(
          FacetParts.lowPart(PartSlot.values.byName(slot), id),
          isNotNull,
          reason: '${c.id}: no $id for the $slot',
        );
        expect(longGarments, isNot(contains(id)), reason: c.id);
        expect(_long.where(id.startsWith), isEmpty, reason: '${c.id}: $id');
      }
      expect(RealisticDesign.fromJson(d.toJson()).toJson(), d.toJson());
    }
  });

  for (final c in who) {
    test('${c.id}: the file has their moves, and none clips', () {
      final file = realisticGlbJob((c.design().toJson(), c.moves, true, 256));
      final j = glbJson(file)!;
      final fits = {
        for (final a in (j['animations']! as List).cast<Map>())
          (a['extras']! as Map)['moveId'] as String:
              ((a['extras']! as Map)['fit'] as Map?)?['marker'],
      };
      expect(fits.keys, unorderedEquals(c.moves));
      expect(
        fits.values.toSet().difference({'green', null}),
        isEmpty,
        reason: '$fits',
      );
      // (Nor a garment marked as not suiting a move of theirs.)
      final marks = (j['extras']! as Map)['fitMarkers'] as Map?;
      final clothes = marks?['clothes'] as Map?;
      expect(clothes?['marker'] ?? 'green', 'green', reason: '$clothes');
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
