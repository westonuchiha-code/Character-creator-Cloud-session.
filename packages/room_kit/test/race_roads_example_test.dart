// The worked example of race roads (example/race_roads.dart) builds as it
// says, with nothing marked wrong, in one file and as a big world's tiles.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../example/race_roads.dart';
import 'road_faces.dart';

void main() {
  test('a banked hairpin on a slope, a jump and a fork: whole in the export, '
      'nothing marked', () async {
    final d = raceRoads();
    expect(RoomDesign.fromJson(d.toJson())!.streets, d.streets);
    expect(repairRoom(d).streets, d.streets);
    final (:node, :roads, json: _) = await exportedRoads(d);
    final [pass, ridge] = roads;
    for (final r in roads) {
      expect(r['marks'], isEmpty, reason: '${r['id']}');
    }
    expect((pass['bank'] as Map)['most'], 9);
    expect(((pass['crests'] as List).single as Map)['kind'], 'jump');
    expect((pass['forks'] as List).single, containsPair('street', 'ridge'));
    expect((ridge['fork'] as Map)['nose'], isNotNull);
    final flights =
        ((((pass['crests'] as List).single as Map)['ways'] as List).single
                as Map)['flights']
            as List;
    expect(flights.cast<Map>().where((f) => f['speedKmh'] == 90), isNotEmpty);
    final all = RoadFaces(
      node,
      (n) => !n.endsWith('_shine') && !n.startsWith('sky'),
    );
    for (final r in roads) {
      for (final l in (r['lanes'] as List).cast<Map>()) {
        for (final p in (l['points'] as List).cast<List>()) {
          final [x, y, z] = p.cast<num>();
          expect(
            all.top(x.toDouble(), z.toDouble()),
            closeTo(y, 0.06),
            reason: '${l['id']} at $x $z',
          );
        }
      }
    }
  });
}
