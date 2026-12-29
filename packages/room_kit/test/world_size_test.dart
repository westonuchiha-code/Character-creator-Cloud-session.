import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_area.dart';

/// Outdoor areas past 100 m a side (limits.dart): what they may hold,
/// how they are saved.
void main() {
  RoomDesign area(int w, int d) =>
      RoomDesign(name: 'A', width: w, depth: d, outdoor: true);

  test('limits: up to 100 m a side as they always were, then growing', () {
    for (final d in [
      area(24, 24),
      area(200, 200),
      area(200, 60),
      const RoomDesign(name: 'R', width: 80, depth: 80),
    ]) {
      final l = d.limits;
      expect(l.big, isFalse);
      expect(l.streets, maxStreets);
      expect(l.streetPoints, RoomStreet.maxPoints);
      expect(l.streetPieces, RoomStreet.maxPieces);
      expect(l.buildings, maxBuildings);
      expect(l.landforms, maxLandforms);
      expect(l.waters, maxWaters);
      expect(l.waterWidth, RoomWater.maxWidth);
      expect(l.areas, RoomDesign.maxAreas);
      expect(l.paths, RoomDesign.maxPaths);
      expect(l.decks, RoomDesign.maxDecks);
      expect(l.marksEach, RoomMark.maxEach);
      expect(l.objects, RoomDesign.maxObjectsBig);
    }
    // (Never less than a 100 m area's, whatever its shape.)
    expect(area(220, 60).limits.streets, maxStreets);
    final town = area(1000, 800);
    expect(town.objectCap, RoomDesign.maxObjectsBig * 20);
    expect(town.limits.streets, maxStreets * 20);
    expect(town.limits.streetPieces, RoomStreet.maxPieces * 5);
    final world = area(RoomDesign.maxOutdoorSize, RoomDesign.maxOutdoorSize);
    expect(world.objectCap, greaterThan(30000));
    expect(world.widthM, inInclusiveRange(2000, 2100));
    // (A whole number of the world files' 96 m tiles.)
    expect(world.widthM % 96, 0);
  });

  test('a big area keeps all it holds, repaired, saved and read back', () {
    final d = worldArea(1000, 800);
    expect(d.streets.length, greaterThan(5));
    expect(d.objects.length, greaterThan(RoomDesign.maxObjectsBig));
    expect(d.buildings.length, greaterThan(maxBuildings));
    expect(d.streets.any((s) => s.points.length > RoomStreet.maxPoints), true);
    final j = d.toJson();
    expect(j['version'], RoomDesign.worldVersion);
    final text = jsonEncode(j);
    // ignore: avoid_print
    print('500 x 400 m saved: ${text.length} bytes');
    expect(text.length, lessThan(2 * 1024 * 1024));
    final back = RoomDesign.fromJson(jsonDecode(text))!;
    expect(back.terrain, d.terrain);
    expect(back == d, isTrue);
    expect(identical(repairRoom(back).terrain, null), isFalse);
    expect(repairRoom(back), d);
  });

  test('up to 100 m a side a terrain is saved as it always was', () {
    final d = worldArea(200, 200);
    final j = d.toJson();
    expect(j['version'], RoomDesign.version);
    expect((j['terrain'] as Map).containsKey('packed'), isFalse);
    expect(RoomDesign.fromJson(jsonDecode(jsonEncode(j))), d);
  });

  test('a mountain: high ground in a big area, less in a small one', () {
    RoomTerrain hill(RoomDesign d) =>
        terrainFrom(d, (x, z) => x > 0 ? 400 : -400, (x, z) => d.floor);
    final small = hill(area(200, 200)), big = hill(area(400, 200));
    expect(small.span, (RoomTerrain.minHeight, RoomTerrain.maxHeight));
    expect(big.span, (RoomTerrain.minHeightBig, RoomTerrain.maxHeightBig));
    expect(big.fittedTo(200, 200).span.$2, RoomTerrain.maxHeight);
    expect(RoomTerrain.fromJson(big.toJson()), big);
    // (A damaged one: none, not a crash.)
    final j = big.toJson();
    expect(RoomTerrain.fromJson({...j, 'heights': 'nonsense'}), isNull);
  });

  test('a big area with a plan: its cut cells are kept', () {
    final cut = {
      for (var x = 0; x < 50; x++)
        for (var z = 0; z < 30; z++) (x, z),
    };
    final d = area(420, 300).copyWith(cut: cut);
    final j = jsonDecode(jsonEncode(d.toJson())) as Map;
    expect(j['plan'], isA<String>());
    expect(RoomDesign.fromJson(j)!.cut, cut);
  });
}
