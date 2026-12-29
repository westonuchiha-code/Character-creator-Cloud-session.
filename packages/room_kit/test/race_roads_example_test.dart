// The worked example of race roads (example/race_roads.dart) builds as it
// says, with nothing marked wrong, in one file and as a big world's tiles.
import 'dart:convert';
import 'dart:typed_data';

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
    final (:node, :roads, :json) = await exportedRoads(d);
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
    // (A rail that breaks along the drop over the first leg, but in its gap.)
    bool railed(double s) => (pass['rails'] as List).cast<Map>().any(
      (r) =>
          r['side'] == 'left' &&
          (r['from'] as num) <= s &&
          (r['to'] as num) >= s,
    );
    expect(railed(140), isTrue);
    expect(railed(158), isFalse);
    expect(railed(175), isTrue);
    final runs = ((json['extras']! as Map)['railRuns'] as Map)['runs'] as List;
    expect(
      runs.where((r) => r['street'] == 'pass' && r['side'] == 'left'),
      hasLength(2),
    );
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

  test('and as a world of tiles: every tile has the land its roads climb', () {
    final d = raceRoads();
    final files = <String, Uint8List>{};
    final map = exportRoomWorld(
      d,
      write: (path, bytes) => files[path] = bytes,
      read: (path) => files[path]!,
    );
    expect(
      jsonDecode(utf8.decode(files['${d.name}.design.json']!)),
      jsonDecode(jsonEncode(d.toJson())),
    );
    expect((map['roads'] as List).cast<Map>().map((r) => r['id']), [
      'pass',
      'ridge',
    ]);
    // (Under the hairpin's way back the land is raised, not flat at 0.)
    final tiles = (map['tiles'] as List).cast<Map>();
    final tops = [
      for (final t in tiles) (((t['box'] as Map)['max'] as List)[1] as num),
    ];
    expect(tops.where((y) => y > 6).length, greaterThan(2));
    expect(tiles.where((t) => (t['streets'] as List).isNotEmpty), isNotEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
