// The kitchen's and the garage's objects in the Room Creator's rules:
// the two rooms whole, under the cap and read back; a kettle on the
// range and a spray kit on the bench (one level only); wall things on
// their wall; the arcades' sound tag in the export; every picture drawn.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const empty = RoomDesign(name: 'Test', width: 10, depth: 8, openings: []);

  test('the kitchen and the garage are whole, under the cap, read back', () {
    for (final d in [kitchenSample, garageSample]) {
      expect(d.objects.length, lessThanOrEqualTo(RoomDesign.maxObjects));
      expect(repairRoom(d), d);
      final back = RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
      expect(exportRoomGlb(d).length, greaterThan(1000));
    }
    // The kettle stands on the range, the spray kit on the bench.
    final kettle = kitchenSample.objects.firstWhere(
      (o) => o.type == 'ktKettle',
    );
    expect(kettle.on, isNotNull);
    expect(objectPlacement(kitchenSample, kettle).$2, closeTo(0.901, 1e-9));
    final kit = garageSample.objects.firstWhere((o) => o.type == 'grSprayKit');
    expect(objectPlacement(garageSample, kit).$2, 0.80);
  });

  test('one level of stacking: nothing on the kettle or the kit', () {
    var d = placeObject(empty, 'grWorkbench', 2, 2, 0).$1!;
    d = placeObject(d, 'grSprayKit', 2, 2, 0).$1!;
    expect(d.objects.last.on, d.objects.first.id);
    expect(placeObject(d, 'grSprayKit', 2, 2, 0).$2, isNotNull);
    d = placeObject(empty, 'ktRange', 0, 0, 0).$1!;
    d = placeObject(d, 'ktKettle', 1, 1, 0).$1!;
    expect(placeObject(d, 'ktKettle', 1, 1, 0).$2, isNotNull);
    // A kettle on the floor stands on the floor.
    d = placeObject(empty, 'ktKettle', 5, 5, 0).$1!;
    expect(objectPlacement(d, d.objects.single).$2, 0);
  });

  test('wall things go on a wall: shelves, planter, mural, lights', () {
    for (final t in ['ktJarShelves', 'ktPlanter', 'grMural', 'grLights']) {
      expect(roomObjectType(t)!.mount, RoomMount.wall, reason: t);
      expect(placeObject(empty, t, 3, 4, 0).$2, isNotNull, reason: t);
      final (d, why) = placeObject(empty, t, 0, 0, 0);
      expect(why, isNull, reason: t);
      expect(objectPlacement(d!, d.objects.single).$2, 0);
    }
  });

  test('the arcades play a sound when used; the tag is exported', () {
    for (final id in ['grArcade', 'grArcadeAlt']) {
      final t = roomObjectType(id)!;
      expect(t.tags.names, containsAll(['light', 'sound']));
      expect(t.tags.toJson()['sound'], {'clip': 'arcade', 'when': 'use'});
    }
    final d = placeObject(empty, 'grArcade', 2, 2, 0).$1!;
    final glb = utf8.decode(exportRoomGlb(d), allowMalformed: true);
    expect(glb, contains('"sound"'));
  });

  test('every kitchen and garage texture is drawn, none blank', () {
    final ids = [
      for (final id in roomTextures.keys)
        if (id.startsWith('kt_') || id.startsWith('gr_')) id,
    ];
    expect(ids.length, greaterThan(30));
    for (final id in ids) {
      final t = roomTexture(id)!;
      expect(t.pixels.length, t.w * t.h, reason: id);
      expect(t.pixels.toSet().length, greaterThan(1), reason: id);
    }
    // Every texture an object asks for is there.
    for (final t in roomObjects) {
      if (!t.id.startsWith('kt') && !t.id.startsWith('gr')) continue;
      for (final p in t.shape().parts) {
        if (p.tex != null)
          expect(roomTexture(p.tex!), isNotNull, reason: p.tex);
      }
    }
  });
}
