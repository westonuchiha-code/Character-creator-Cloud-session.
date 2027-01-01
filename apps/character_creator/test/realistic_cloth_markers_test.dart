// A realistic character in a skirt carries, in its exported .glb, the moves
// its skirt doesn't suit (EXPORTS.md, Cloth markers), read back from the
// file a game gets.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _extras(Uint8List g) {
  final len = ByteData.sublistView(g).getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(g.sublist(20, 20 + len))) as Map;
  return (json['extras'] as Map).cast();
}

void main() {
  const moves = ['idle', 'kickFront', 'kneel'];
  Map<String, Object?> made(RealisticSex sex, String bottom) => _extras(
    realisticGlbJob((
      RealisticDesign(
        sex: sex,
        outfit: ROutfit.of(sex),
        clothes: {'bottom': bottom, 'top': 'low_tank_crop'},
      ).toJson(),
      moves,
      true,
      128,
    )),
  );

  for (final sex in RealisticSex.values) {
    test('${sex.label}: the long full skirt says which moves it does not '
        'suit', () {
      final b = made(sex, 'low_skirt_full')['clothMarkers']! as Map;
      expect(b['version'], 'cloth-markers/1');
      expect(b['blocks'], false);
      expect(b['checked'], moves.length);
      final found = b['moves'] as Map;
      // (Standing suits it; a high kick bares the whole leg.)
      expect(found.keys, isNot(contains('idle')));
      final kick = found['kickFront'] as Map;
      expect(kick['marker'], 'red');
      final why = (kick['conflicts'] as List).first as Map;
      expect(why['code'], 'legThroughCloth');
      expect(why['mm'], greaterThan((b['cutoffs'] as Map)['yellowMm'] as int));
      expect(why['says'], contains('${why['mm']} mm'));
      // (A little of a leg: yellow.)
      expect((found['kneel'] as Map)['marker'], 'yellow');
    });

    test('${sex.label}: no skirt, no cloth markers', () {
      expect(made(sex, 'low_jeans_flared'), isNot(contains('clothMarkers')));
    });
  }
}
