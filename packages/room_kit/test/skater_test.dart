// The skater bedroom's objects in the Room Creator's rules: wall and
// ceiling things, crates stacking, the rug under furniture, moving,
// turning, copying, taking out, swapping the pillow, saving and reading
// back; older rooms unchanged; the pack's tiles palette-limited.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const empty = RoomDesign(
    name: 'Test',
    width: 9,
    depth: 8,
    openings: [
      RoomOpening(
        id: 'w1',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 2,
        width: 3,
      ),
    ],
  );

  test('the skater bedroom is whole, under the cap, and reads back', () {
    final d = skaterBedroomSample;
    expect(d.objects.length, lessThanOrEqualTo(RoomDesign.maxObjects));
    expect(repairRoom(d), d);
    final back = RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
    expect(back, d);
    expect(exportRoomGlb(d).length, greaterThan(1000));
  });

  test('wall things hang on the wall they touch, facing out', () {
    // Asked turn 0 (the back wall) on the left wall's cells: it turns.
    var (d, why) = placeObject(empty, 'skPoster_flame', 0, 3, 0);
    expect(why, isNull);
    var o = d!.objects.single;
    expect(o.turn, 1);
    final (x, y, z, _) = objectPlacement(d, o);
    expect(x, closeTo(-empty.widthM / 2, 1e-9));
    expect(y, 0);
    expect(z, closeTo(empty.cellCentre(0, 3).$2, 1e-9));
    // Not in the middle of the floor, not over the window.
    expect(placeObject(empty, 'skPoster_flame', 4, 4, 0).$2, isNotNull);
    expect(placeObject(empty, 'skPoster_flame', 8, 3, 3).$2, isNotNull);
    // Floor things go under it; another wall thing does not overlap it.
    expect(placeObject(d, 'skCratePink', 0, 3, 0).$2, isNull);
    expect(placeObject(d, 'skSticker_star', 0, 3, 1).$2, isNotNull);
    // It goes with its wall (cut away with it): a child of the wall.
    final m = buildRoomModel(d);
    final wall = m.root.children.firstWhere((p) => p.name == 'wall_left');
    expect(wall.children.any((p) => p.name == 'obj_${o.id}'), isTrue);
    // Turning it in a corner moves it to the other wall there.
    (d, why) = placeObject(empty, 'skSticker_star', 0, 0, 0);
    o = d!.objects.single;
    expect(o.turn, 0);
    final (d2, _) = placeObject(d, o.type, o.x, o.z, 1, id: o.id);
    expect(d2!.objects.single.turn, 1);
  });

  test('a ceiling thing hangs from the ceiling and switches', () async {
    final (d, why) = placeObject(empty, 'skPendant', 4, 4, 0);
    expect(why, isNull);
    final o = d!.objects.single;
    expect(objectPlacement(d, o).$2, empty.height);
    expect(o.state['on'], isTrue);
    // Floor things stand under it; two do not hang in one place.
    expect(placeObject(d, 'skBeanbag', 3, 3, 0).$2, isNull);
    expect(placeObject(d, 'skPendant', 4, 4, 0).$2, isNotNull);
    final v = await instantiateRoom(buildRoomModel(d));
    expect(v.lights.single.position.y, closeTo(empty.height - 0.45, 1e-6));
    expect(v.setLight(o.id, false), isTrue);
    expect(v.lights.single.intensity, 0);
    v.dispose();
  });

  test('crates stack one high; the door desk is one object', () {
    var d = placeObject(empty, 'skCratePurple', 1, 1, 0).$1!;
    final (d2, why) = placeObject(d, 'skCrateLime', 1, 1, 0);
    expect(why, isNull);
    final top = d2!.objects.last;
    expect(top.on, d.objects.single.id);
    expect(objectPlacement(d2, top).$2, 0.36);
    // One level only: a third goes nowhere there.
    expect(placeObject(d2, 'skCratePink', 1, 1, 0).$2, isNotNull);
    // A CRT on a crate, a lamp on the desk.
    d = placeObject(empty, 'skCratePink', 3, 0, 0).$1!;
    d = placeObject(d, 'skCrt', 3, 0, 0).$1!;
    expect(d.objects.last.on, isNotNull);
    d = placeObject(d, 'skDoorDesk', 4, 3, 0).$1!;
    d = placeObject(d, 'skConeLamp', 5, 3, 0).$1!;
    expect(objectPlacement(d, d.objects.last).$2, 0.795);
  });

  test('the rug lies under furniture; clothes lie over it', () {
    var d = placeObject(empty, 'skRug', 2, 2, 0).$1!;
    d = placeObject(d, 'skBeanbag', 3, 3, 0).$1!;
    d = placeObject(d, 'skTee', 2, 2, 0).$1!;
    expect(d.objects, hasLength(3));
    expect(placeObject(d, 'skRug', 3, 3, 0).$2, isNotNull);
    // Picked from the top: the beanbag before the rug.
    expect(objectsAt(d, 3, 3).first.type, 'skBeanbag');
  });

  test('move, turn, copy, take out, swap the pillow, save and reload', () {
    var d = placeObject(empty, 'skBed', 0, 0, 0).$1!;
    final bed = d.objects.single;
    // Move: taken out and put down elsewhere under the same id.
    d = removeObject(d, bed.id).$1!;
    d = placeObject(d, 'skBed', 4, 2, 0, id: bed.id, state: bed.state).$1!;
    expect(d.objects.single.x, 4);
    // Turn.
    d = placeObject(d, 'skBed', 4, 2, 1, id: bed.id, state: bed.state).$1!;
    expect(d.objects.single.turn, 1);
    // Copy: another of it, a new id.
    d = placeObject(d, 'skBed', 0, 0, 0, state: bed.state).$1!;
    expect(d.objects.map((o) => o.id).toSet(), hasLength(2));
    // The pillow's other look.
    expect(bed.state['alt'], isFalse);
    d = d.withObject(d.objects.first.withState('alt', true));
    final names = [for (final p in buildRoomModel(d).root.all) p.name];
    expect(names.any((n) => n.endsWith('_body_beanbag_canvas')), isTrue);
    // Save and read back (repair keeps it as it is).
    final back = repairRoom(
      RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())))!,
    );
    expect(back, d);
    // Take out.
    d = removeObject(d, d.objects.last.id).$1!;
    expect(d.objects, hasLength(1));
  });

  test('older rooms still read the same', () {
    for (final d in [livingRoomSample, officeLobbySample, bedroomSample]) {
      expect(repairRoom(d), d);
      expect(buildRoomModel(d).root.all.length, greaterThan(10));
    }
  });

  test('the pack tiles: 128 texels, 15-bit colour, at most 32 colours', () {
    for (final id in [
      'wall_teal',
      'floor_oak',
      'ceiling_plaster',
      'quilt_patchwork',
      'pillow_stripe',
      'beanbag_canvas',
    ]) {
      final t = roomTexture(id)!;
      expect((t.w, t.h), (128, 128));
      final colours = t.pixels.toSet();
      expect(colours.length, lessThanOrEqualTo(32), reason: id);
      for (final c in colours) {
        for (final sh in [0, 8, 16]) {
          final v = c >> sh & 0xFF;
          expect(v, (v >> 3) * 255 ~/ 31, reason: id);
        }
      }
    }
    expect(roomFinish('skaterOak', FinishUse.floor).metres, 1.6);
    expect(roomFinish('skaterTeal', FinishUse.walls).metres, 2);
  });
}
