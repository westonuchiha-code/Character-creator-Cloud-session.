// The kitchen / garage pack's surfaces in the Room Creator's rules: the
// new finishes palette-limited, door and window styles saved and read
// back (older rooms unchanged), placed on the wall nearest a cursor and
// kept clear of what is there, shutters rolling, decals on walls and
// floors.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const empty = RoomDesign(name: 'Test', width: 10, depth: 8);
  RoomOpening styled(String s, RoomWall w, int at) =>
      RoomOpening.of('o$s', openingStyle(s), w, at);

  test('pack finishes: 15-bit colour, at most 32 colours, repeat sizes', () {
    expect(packFinishes.length, 14);
    for (final f in packFinishes) {
      final px = f.pixels();
      expect(px.length, f.size * f.size, reason: f.id);
      final colours = px.toSet();
      expect(colours.length, lessThanOrEqualTo(32), reason: f.id);
      for (final c in colours) {
        for (final ch in [c >> 16 & 0xFF, c >> 8 & 0xFF, c & 0xFF]) {
          expect(ch, (ch >> 3) * 255 ~/ 31, reason: '${f.id} $c');
        }
        expect(c >>> 24, 0xFF, reason: f.id);
      }
      // (32 texels a metre: 4 m a pack tile, 2 m a wallpaper page.)
      expect(f.size / f.metres, 32, reason: f.id);
    }
    // Every one is in the menus where it fits.
    for (final id in ['pkBathroom', 'pkKitchen', 'pkConcrete']) {
      expect(finishesFor(FinishUse.floor).any((f) => f.id == id), isTrue);
    }
    for (final id in ['pkConcrete', 'pkCorrugated']) {
      expect(finishesFor(FinishUse.ceiling).any((f) => f.id == id), isTrue);
    }
  });

  test('older rooms read back as they were; styles save their state', () {
    final old = jsonDecode(
      '{"kind":"room","version":1,"name":"Old","width":10,"depth":8,'
      '"openings":[{"id":"door1","kind":"door","wall":"back","at":2,'
      '"width":2,"open":true,"swing":"in","hinge":"left"},'
      '{"id":"window1","kind":"window","wall":"left","at":3,"width":3}]}',
    );
    final d = RoomDesign.fromJson(old)!;
    expect(d.openings.map((o) => o.style), [null, null]);
    expect(repairRoom(d).openings, d.openings);
    expect(jsonEncode(d.toJson()['openings']), jsonEncode(old['openings']));
    // Every sample room is whole and reads back equal.
    for (final s in roomSamples) {
      expect(RoomDesign.fromJson(jsonDecode(jsonEncode(s.toJson()))), s);
    }
    final shut = styled('shutter', RoomWall.back, 2).copyWith(lift: 0.5);
    final porthole = styled(
      'porthole',
      RoomWall.left,
      2,
    ).copyWith(open: true, swingIn: false, hingeLeft: false);
    final r = empty.copyWith(openings: [shut, porthole]);
    final back = RoomDesign.fromJson(jsonDecode(jsonEncode(r.toJson())))!;
    expect(back, r);
    expect(repairRoom(back), r);
    expect(back.openings.first.width, 6);
    // A style's kind and width win over what a file says.
    final odd = RoomOpening.fromJson({
      'id': 'x',
      'kind': 'door',
      'style': 'round',
      'wall': 'back',
      'at': 1,
      'width': 5,
    })!;
    expect((odd.kind, odd.width), (OpeningKind.window, 2));
    expect(exportRoomGlb(r).length, greaterThan(1000));
  });

  test('a door or window goes on the wall nearest the cursor', () {
    final w = styled('slider', RoomWall.back, 1);
    var o = openingAtCursor(empty, w, 4, 1);
    expect((o.wall, o.at), (RoomWall.back, 4));
    o = openingAtCursor(empty, w, 9, 3);
    expect((o.wall, o.at), (RoomWall.right, 3));
    o = openingAtCursor(empty, w, 5, 7);
    expect((o.wall, o.at), (RoomWall.front, 5));
    // Kept off the corners.
    o = openingAtCursor(empty, w, 9, 7);
    expect(o.at, lessThanOrEqualTo(empty.wallCells(o.wall) - 1 - o.width));
    final (d, why) = placeOpening(empty, o);
    expect(why, isNull);
    expect(d!.openings.single, o);
    expect(
      openingAt(d, openingCells(d, o).first.$1, openingCells(d, o).first.$2),
      o,
    );
  });

  test('openings keep clear of each other and of what is there', () {
    var (d, why) = placeOpening(empty, styled('entry', RoomWall.back, 2));
    expect(why, isNull);
    // Not over another.
    expect(placeOpening(d!, styled('round', RoomWall.back, 3)).$2, isNotNull);
    expect(placeOpening(d, styled('round', RoomWall.back, 4)).$2, isNull);
    // Not where a wall thing hangs, nor where a door would swing into
    // furniture.
    var (e, _) = placeObject(empty, 'dc_crack', 6, 0, 0);
    expect(placeOpening(e!, styled('taped', RoomWall.back, 5)).$2, isNotNull);
    (e, _) = placeObject(empty, 'chair', 4, 1, 0);
    expect(placeOpening(e!, styled('plank', RoomWall.back, 4)).$2, isNotNull);
    // A window above it is fine.
    expect(placeOpening(e, styled('taped', RoomWall.back, 3)).$2, isNull);
    // A shutter too wide for a short wall is not kept.
    final small = const RoomDesign(name: 'S', width: 6, depth: 6);
    expect(
      placeOpening(small, styled('shutter', RoomWall.back, 1)).$2,
      isNotNull,
    );
  });

  test('styled openings cut real holes; doors and shutters move', () async {
    final d = empty.copyWith(
      openings: [
        styled('shutter', RoomWall.back, 2),
        styled('steel', RoomWall.left, 2),
        styled('arch', RoomWall.right, 2),
      ],
    );
    final m = buildRoomModel(d);
    final names = {for (final p in m.root.all) p.name};
    expect(
      names,
      containsAll([
        'door_oshutter',
        'shutterbar_oshutter',
        'door_osteel',
        'window_oarch',
      ]),
    );
    final v = await instantiateRoom(m);
    expect(v.setDoor('osteel', 1), isTrue);
    expect(v.setDoor('oshutter', 0.5), isTrue);
    expect(v.setDoor('oarch', 1), isFalse);
    v.dispose();
    // Each style makes a picture.
    for (final s in openingStyles) {
      expect(openingPreviewNode(s.id).children, isNotEmpty, reason: s.id);
    }
  });

  test('decals hang on walls and lie under furniture', () {
    var (d, why) = placeObject(empty, 'dc_pink_tag', 3, 0, 0);
    expect(why, isNull);
    final tag = d!.objects.single;
    expect(roomObjectType(tag.type)!.mount, RoomMount.wall);
    final m = buildRoomModel(d);
    final wall = m.root.children.firstWhere((p) => p.name == 'wall_back');
    expect(wall.children.any((p) => p.name == 'obj_${tag.id}'), isTrue);
    (d, why) = placeObject(empty, 'dc_splat', 4, 3, 0);
    expect(why, isNull);
    expect(placeObject(d!, 'table', 3, 3, 0).$2, isNull);
    // Each decal takes one place among the room's objects.
    expect(decalObjects.length, 9);
    for (final t in decalObjects) {
      expect(roomTexture(t.id.replaceFirst('dc_', 'decal_')), isNotNull);
    }
  });
}
