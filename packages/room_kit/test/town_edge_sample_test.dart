// The lakeside edge of town (town_edge_sample.dart), the ready-made
// outdoor area where a town meets the wild: a sculpted, painted terrain,
// a street, a row of different buildings, a lake, the nature set; none
// of it in a doorway, the water or the road; and all of it in its .glb.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  final d = townEdgeSample;

  test('a terrain area with a street, buildings, a lake and nature', () {
    final (lo, hi) = d.terrain!.span;
    expect(hi - lo, greaterThan(3));
    expect(d.terrain!.grounds, containsAll(['phMeadow', 'phDirt']));
    expect(d.streets, hasLength(1));
    expect(d.waters.single.kind, WaterKind.lake);
    expect(d.buildings, hasLength(5));
    expect({for (final b in d.buildings) b.ground}.length, greaterThan(2));
    expect(d.objects.length, greaterThan(40));
    final kinds = {for (final o in d.objects) o.type};
    for (final k in ['ntTreePine', 'ntTreeSpread', 'ntBushRound', 'ntReeds']) {
      expect(kinds, contains(k));
    }
    // (Nothing it holds fails the rules.)
    expect(repairRoom(d), d);
    expect(roomSamples, contains(d));
    var lamps = 0;
    for (final o in d.objects) {
      final (x, _, z, _) = objectPlacement(d, o);
      expect(inDoorway(d, x, z), isFalse, reason: '${o.id} in a doorway');
      expect(waterSurfaceAt(d, x, z), isNull, reason: '${o.id} in the lake');
      // (Off the street altogether; its lamps alone stand on its
      // pavements, and never on the road.)
      if (o.type == 'sfLampPost') {
        expect(
          streetNetOf(d).road(x, z),
          greaterThan(0.3),
          reason: '${o.id} on the road',
        );
        lamps++;
        continue;
      }
      expect(
        streetNetOf(d).outer(x, z),
        greaterThan(0),
        reason: '${o.id} on the street',
      );
    }
    expect(lamps, greaterThan(5));
  });

  test('its .glb carries it all', () {
    final j = glbJson(exportRoomGlb(d));
    final names = {
      for (final n in (j['nodes']! as List).cast<Map>()) n['name'] as String,
    };
    for (final b in d.buildings) {
      expect(names, contains('building_${b.id}'));
    }
    expect(names, contains('water_lake1'));
    expect(names.any((n) => n.startsWith('street_')), isTrue);
    for (final o in d.objects) {
      expect(names, contains('obj_${o.id}'));
    }
    final x = j['extras']! as Map;
    expect(RoomDesign.fromJson(x['design']), d);
  });
}
