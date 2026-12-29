import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/object_index.dart';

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
    expect(world.widthM, 3072);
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

  test('what is near a point: the lookups say what every one asked would', () {
    final d = worldArea(700, 500, block: 90);
    final net = streetNetOf(d), grades = gradeNetOf(d);
    expect(net.streets.length, greaterThan(10));
    final forms = landformsOf(d), waters = waterShapesOf(d);
    final rnd = math.Random(3);
    var close = 0;
    for (var n = 0; n < 6000; n++) {
      final x = (rnd.nextDouble() - 0.5) * (d.widthM + 60);
      final z = (rnd.nextDouble() - 0.5) * (d.depthM + 60);
      double fold(double Function(int i) of, double k) {
        var f = double.infinity;
        for (var i = 0; i < net.streets.length; i++) {
          f = f.isInfinite ? of(i) : smoothMin(f, of(i), k);
        }
        return f;
      }

      final outer = fold((i) => net.outerOf(i, x, z), streetCornerRadius * 0.5);
      expect(net.outer(x, z), outer);
      expect(
        net.road(x, z),
        fold((i) => net.roadOf(i, x, z), streetCornerRadius),
      );
      // (Told how far matters: the same up to there, past it past it.)
      final quick = net.outer(x, z, past: 12);
      expect(outer < 12 ? quick == outer : quick >= 12, isTrue);
      var best = 0;
      for (var i = 1; i < net.streets.length; i++) {
        if (net.roadOf(i, x, z) < net.roadOf(best, x, z)) best = i;
      }
      expect(net.nearest(x, z), best);
      expect(
        net.others(2, x, z),
        [
          for (var i = 0; i < net.streets.length; i++)
            if (i != 2) net.roadOf(i, x, z),
        ].reduce(math.min),
      );
      if (outer < 10) close++;

      var o = double.infinity;
      for (final l in grades.lines) {
        final (dist, s) = l.spot(x, z);
        if (l.bridges.any((b) => s > b.$1 && s < b.$2)) continue;
        o = math.min(o, dist - l.outer);
      }
      expect(grades.nearest(x, z).$1, o);

      final inside = {
        for (final b in d.buildings)
          // (A half dome's flat back is near all along its line: only
          // what is really beside one counts.)
          if (buildingInsideAny(d, b, x, z) > -2 &&
              _off(buildingRect(d, b), x, z) < buildingNear)
            b.id,
      };
      expect(buildingsNear(d, x, z).map((b) => b.id), containsAll(inside));
      final wet = [for (final w in waters) ?w.surfaceAt(x, z)];
      expect(
        waterSurfaceAt(d, x, z),
        wet.isEmpty ? null : wet.reduce(math.max),
      );
    }
    expect(forms.isEmpty, isTrue);
    expect(close, greaterThan(500));
  });

  test('whether a thing fits: asked of those near it as of every one', () {
    final d = worldArea(700, 500, block: 90);
    final every = _Every(d.objects);
    final rnd = math.Random(4);
    final said = <String?, int>{};
    void same(PlaceCheck a, PlaceCheck b) {
      expect((a.problem, a.on, a.y, a.turn), (b.problem, b.on, b.y, b.turn));
      said[a.problem] = (said[a.problem] ?? 0) + 1;
    }

    const types = ['ntTreePine', 'ntBushRound', 'sfLampTall', 'ntTreeSpread'];
    for (var n = 0; n < 1500; n++) {
      // (Beside one that is there, mostly.)
      final o = d.objects[rnd.nextInt(d.objects.length)];
      final x = o.x + rnd.nextInt(13) - 6, z = o.z + rnd.nextInt(13) - 6;
      final type = types[n % types.length], turn = rnd.nextInt(4);
      final moving = n.isEven ? o.id : null;
      same(
        checkPlace(d, type, x, z, turn, moving: moving),
        checkPlace(d, type, x, z, turn, moving: moving, among: every),
      );
    }
    expect(said[null], greaterThan(100));
    expect(said.length, greaterThan(3));
  });
}

/// Every object near everything.
class _Every extends ObjectIndex {
  _Every(super.objects);

  @override
  List<PlacedObject> near(Iterable<(int, int)> cells, {String? but}) => [
    for (final o in objects)
      if (o.id != but) o,
  ];
}

double _off((double, double, double, double) box, double x, double z) => math
    .max(math.max(box.$1 - x, x - box.$3), math.max(box.$2 - z, z - box.$4));
