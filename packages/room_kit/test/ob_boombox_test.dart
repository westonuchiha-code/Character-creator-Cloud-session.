// The boombox (obBoombox, the first object a Room Creator contributor
// wrote from the object kit): on the floor and on a crate (one level only),
// kept by save and reload, its light and sound in the export, lit and
// unlit, its picture read from its Pixel Forge file.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/art_files.g.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const empty = RoomDesign(name: 'Test', width: 10, depth: 8, openings: []);
  final t = roomObjectType('obBoombox')!;

  test('it is in the catalogue once, small, with a light and a sound', () {
    expect(roomObjects.where((o) => o.id == 'obBoombox'), hasLength(1));
    expect(t.small, isTrue);
    expect(t.tags.names, containsAll(['light', 'sound']));
    expect(t.tags.toJson()['sound'], {'clip': 'boombox', 'when': 'use'});
    expect(t.tags.light!.range, 3);
  });

  test('floor and crate placement, one level only', () {
    var (d, _) = placeObject(empty, 'obBoombox', 2, 2, 0);
    expect(d, isNotNull);
    expect(d!.objects.single.on, isNull);
    (d, _) = placeObject(d, 'crate', 5, 5, 0);
    final onCrate = checkPlace(d!, 'obBoombox', 5, 5, 0);
    expect(onCrate.fits, isTrue);
    expect(onCrate.on, d.objects.last.id);
    (d, _) = placeObject(d, 'obBoombox', 5, 5, 0);
    // A second one does not stack on the first.
    expect(checkPlace(d!, 'obBoombox', 5, 5, 0).fits, isFalse);
  });

  test('save and reload, and the room export carries light and sound', () {
    var (d, _) = placeObject(empty, 'crate', 5, 5, 0);
    (d, _) = placeObject(d!, 'obBoombox', 5, 5, 0);
    final back = RoomDesign.fromJson(jsonDecode(jsonEncode(d!.toJson())));
    expect(back, d);
    expect(back!.objects.last.tags, containsAll(['light', 'sound']));
    final glb = utf8.decode(exportRoomGlb(d), allowMalformed: true);
    expect(glb, contains('"sound"'));
    expect(glb, contains('boombox'));
    expect(glb, contains('"light"'));
  });

  test('it builds lit and unlit, and its picture is the Pixel Forge file', () {
    for (final on in [true, false]) {
      expect(objectNode(t, state: {'on': on}).children, isNotEmpty);
    }
    expect(roomArtFiles.containsKey('ob_boombox_face'), isTrue);
    final face = roomTextures['ob_boombox_face']!;
    expect([face.w, face.h], [32, 16]);
    expect(face.pixels.every((c) => c >>> 24 == 0xFF), isTrue);
  });
}
