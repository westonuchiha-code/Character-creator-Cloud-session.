// The beach town and the snowy mountain town are ready-made areas
// (roomSamples), so the Room Creator's Load > Ready-made has them and
// every check of the outdoor samples runs on them; and what makes each
// what it is reads back from its exported .glb.
import 'package:character_kit/facet.dart' show glbDesign;
import 'package:engine3d/engine3d.dart' show loadGltfModel, Node;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('both are ready-made outdoor areas', () {
    for (final d in [beachTownSample, snowTownSample]) {
      expect(roomSamples, contains(d), reason: d.name);
      expect(d.outdoor, isTrue);
      expect(d.backdrop, isNot(AreaBackdrop.none), reason: d.name);
      expect(repairRoom(d), d, reason: '${d.name}: nothing to repair');
      expect(RoomDesign.fromJson(d.toJson()), d, reason: d.name);
    }
    final names = [for (final d in roomSamples) d.name];
    expect(names.toSet().length, names.length, reason: 'a name each');
  });

  test('the beach town: its water is a beach', () {
    final d = beachTownSample;
    expect(d.waters, isNotEmpty);
    for (final w in d.waters) {
      expect(w.shore, 'phSandWhite');
      expect(w.beach, 5);
      expect(w.wet, 1);
      expect(w.foam, isTrue);
    }
    // (The town itself is the lakeside edge of town's.)
    expect(d.buildings, townEdgeSample.buildings);
    expect(d.streets, townEdgeSample.streets);
  });

  test('the snowy town: snow, a frozen pond, its buildings', () {
    final d = snowTownSample;
    expect(d.snow, 0.7);
    expect(d.backdrop, AreaBackdrop.mountains);
    expect(d.waters.single.frozen, isTrue);
    // (A log cabin, a house and an inn: the row has no room for more.)
    expect(d.buildings.length, 3);
    final types = {for (final o in d.objects) o.type};
    expect(
      types,
      containsAll(['ntTreePine', 'sfLampPost', 'wnSnowman', 'wnSled']),
    );
  });

  test('their .glb files carry the design, the backdrop and the sky', () async {
    for (final d in [beachTownSample, snowTownSample]) {
      final glb = exportRoomGlb(d);
      expect(RoomDesign.fromJson(glbDesign(glb)), d, reason: d.name);
      final j = glbJson(glb);
      final names = {
        for (final n in (j['nodes']! as List).cast<Map>()) n['name'],
      };
      expect(names, containsAll(['area_backdrop', skyNode]), reason: d.name);
      final extras = j['extras']! as Map;
      expect((extras['backdrop'] as Map)['kind'], d.backdrop.name);
      final node = (await loadGltfModel(glb, name: d.name)).node;
      var meshes = 0;
      void walk(Node n) {
        if (n.mesh != null) meshes++;
        n.children.forEach(walk);
      }

      walk(node);
      expect(meshes, greaterThan(20), reason: d.name);
    }
  });
}
