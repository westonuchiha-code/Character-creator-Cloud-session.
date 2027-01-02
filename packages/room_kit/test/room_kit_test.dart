import 'dart:convert';
import 'dart:io';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  group('the file', () {
    test('every sample reads back as it was written', () {
      for (final d in roomSamples) {
        final text = jsonEncode(d.toJson());
        final back = RoomDesign.fromJson(jsonDecode(text));
        expect(back, d, reason: d.name);
        expect(jsonEncode(back!.toJson()), text, reason: d.name);
      }
    });

    test('every sample is whole as made', () {
      for (final d in roomSamples) {
        expect(repairRoom(d), d, reason: d.name);
        expect(
          d.objects.length,
          lessThanOrEqualTo(d.objectCap),
          reason: d.name,
        );
      }
    });

    test('objects keep their id, cell, turn, base, tags and state', () {
      final d = bedroomSample;
      final lamp = d.objects.firstWhere((o) => o.type == 'tableLamp');
      final j = lamp.toJson();
      expect(j['on'], d.objects.firstWhere((o) => o.type == 'crate').id);
      expect(j['tags'], ['light']);
      expect(j['state'], 'on');
      expect(j['flags'], {'on': true});
      final desk = d.objects.firstWhere((o) => o.type == 'desk');
      expect(desk.tags, ['surface', 'container']);
      expect(desk.state, {'open': true});
      expect(desk.value, 'open');
      final door = d.openings.first.toJson();
      expect(door['open'], true);
      expect(door['swing'], 'in');
    });

    test('not a room: null; a broken room is repaired', () {
      expect(RoomDesign.fromJson({'kind': 'ride'}), isNull);
      expect(RoomDesign.fromJson('x'), isNull);
      final d = RoomDesign.fromJson({
        'kind': 'room',
        'width': 99,
        'objects': [
          {'id': 'a', 'type': 'nope', 'x': 0, 'z': 0},
          {'id': 'b', 'type': 'chair', 'x': 200, 'z': 0},
          {'id': 'c', 'type': 'tableLamp', 'x': 3, 'z': 3, 'on': 'gone'},
        ],
      })!;
      expect(d.width, RoomDesign.maxSize);
      final r = repairRoom(d);
      expect(r.objects.map((o) => o.id), ['c']);
      expect(r.objects.single.on, isNull, reason: 'its base is not there');
      expect(r.objects.single.state, {'on': true});
    });

    test('the sample files are the samples', () {
      const enc = JsonEncoder.withIndent('  ');
      for (final d in roomSamples) {
        final f = File('samples/${_file(d.name)}.room.json');
        final text = '${enc.convert(d.toJson())}\n';
        if (!f.existsSync() || f.readAsStringSync() != text) {
          f.writeAsStringSync(text);
        }
        expect(RoomDesign.fromJson(jsonDecode(f.readAsStringSync())), d);
      }
    });
  });

  group('stacking', () {
    const empty = RoomDesign(name: 'Test', width: 12, depth: 12);

    test('a lamp on a table stands on it, at its top', () {
      var (d, _) = placeObject(empty, 'table', 4, 4, 0);
      final table = d!.objects.single;
      (d, _) = placeObject(d, 'tableLamp', 5, 5, 0);
      final lamp = d!.objects.last;
      expect(lamp.on, table.id);
      expect(standHeight(d, lamp), 0.76);
      expect(objectPlacement(d, lamp).$2, 0.76);
      expect(objectsAt(d, 5, 5).first.id, lamp.id, reason: 'top one first');
    });

    test('a big thing does not go on a table; floor things do not overlap', () {
      final (d, _) = placeObject(empty, 'table', 4, 4, 0);
      expect(checkPlace(d!, 'chair', 5, 5, 0).problem, isNotNull);
      expect(checkPlace(d, 'chair', 7, 4, 0).fits, isTrue);
    });

    test('a small thing must fit inside the surface', () {
      final (d, _) = placeObject(empty, 'crate', 4, 4, 0);
      // (A TV is two cells wide: on a one-cell crate it would hang off,
      // and beside it on the floor it overlaps the crate.)
      expect(checkPlace(d!, 'tv', 4, 4, 0).fits, isFalse);
      expect(checkPlace(d, 'mug', 4, 4, 0).on, d.objects.single.id);
    });

    test('two things on one surface do not overlap; one level only', () {
      var (d, _) = placeObject(empty, 'table', 4, 4, 0);
      (d, _) = placeObject(d!, 'mug', 4, 4, 0);
      expect(checkPlace(d!, 'books', 4, 4, 0).fits, isFalse);
      expect(checkPlace(d, 'books', 5, 4, 0).on, d.objects.first.id);
    });

    test('rugs lie under things', () {
      var (d, _) = placeObject(empty, 'rug', 2, 2, 0);
      (d, _) = placeObject(d!, 'sofa', 2, 2, 0);
      expect(d, isNotNull);
      expect(d!.objects.last.on, isNull);
      expect(checkPlace(d, 'rug', 3, 3, 0).fits, isFalse, reason: 'rug on rug');
      expect(objectsAt(d, 2, 2).first.type, 'sofa');
    });

    test('turning swaps the footprint; off the floor is refused', () {
      expect(checkPlace(empty, 'sofa', 10, 0, 0).fits, isFalse);
      expect(checkPlace(empty, 'sofa', 10, 0, 1).fits, isTrue);
    });

    test('a door keeps its swing clear', () {
      const d = RoomDesign(
        name: 'Door',
        width: 10,
        depth: 10,
        openings: [
          RoomOpening(
            id: 'd',
            kind: OpeningKind.door,
            wall: RoomWall.back,
            at: 4,
            width: 2,
          ),
        ],
      );
      expect(checkPlace(d, 'chair', 4, 0, 0).problem, contains('door'));
      expect(checkPlace(d, 'chair', 4, 1, 0).fits, isFalse);
      expect(checkPlace(d, 'chair', 4, 2, 0).fits, isTrue);
      expect(checkPlace(d, 'rug', 3, 0, 0).fits, isTrue, reason: 'lies flat');
    });

    test('nothing is taken from under something; the cap holds', () {
      var (d, _) = placeObject(empty, 'table', 4, 4, 0);
      (d, _) = placeObject(d!, 'mug', 4, 4, 0);
      final table = d!.objects.first.id, mug = d.objects.last.id;
      expect(removeObject(d, table).$1, isNull);
      expect(removeObject(d, mug).$1!.objects.length, 1);
      RoomDesign? full = const RoomDesign(name: 'Full', width: 24, depth: 24);
      for (var i = 0; full!.objects.length < RoomDesign.maxObjects; i++) {
        (full, _) = placeObject(full, 'crate', (i % 12) * 2, (i ~/ 12) * 2, 0);
      }
      expect(checkPlace(full, 'crate', 23, 23, 0).problem, 'The room is full');
    });
  });

  group('the build and the .glb', () {
    test('cut-away: the walls on the camera side are stubs', () {
      final front = Vector3(0, -0.5, -1)..normalize();
      final m = buildRoomModel(livingRoomSample, cutaway: front);
      bool shown(String name) =>
          m.root.all.firstWhere((p) => p.name == name).visible;
      expect(shown('wall_front'), isFalse);
      expect(shown('stub_front'), isTrue);
      expect(shown('wall_back'), isTrue);
      expect(shown('stub_back'), isFalse);
      expect(shown('ceiling'), isFalse);
      final whole = buildRoomModel(livingRoomSample);
      expect(
        whole.root.all
            .where((p) => p.wall != null && !p.stub)
            .every((p) => p.visible),
        isTrue,
      );
      // A 3/4 view from the front right cuts the front and the right.
      final q = Vector3(-1, -0.6, -1)..normalize();
      expect(
        [
          for (final w in RoomWall.values)
            if (wallFacesCamera(w, q)) w.name,
        ],
        ['right', 'front'],
      );
    });

    test('the lights that are on are in the model', () {
      final m = buildRoomModel(livingRoomSample);
      expect(m.lights.map((l) => l.objectId).toSet(), {'floorLamp1', 'tv1'});
      final off = livingRoomSample.withObject(
        livingRoomSample.object('floorLamp1')!.withState('on', false),
      );
      expect(
        buildRoomModel(off).lights.where((l) => l.on).map((l) => l.objectId),
        ['tv1'],
      );
    });

    test('lights, lids and doors switch without a rebuild', () async {
      final v = await instantiateRoom(buildRoomModel(bedroomSample));
      Node? find(Node n, String name) {
        if (n.name == name) return n;
        for (final c in n.children) {
          final f = find(c, name);
          if (f != null) return f;
        }
        return null;
      }

      final lamp = v.model.lights.indexWhere((l) => l.objectId == 'tableLamp1');
      expect(v.lights[lamp].intensity, greaterThan(0));
      expect(v.setLight('tableLamp1', false), isTrue);
      expect(v.lights[lamp].intensity, 0);
      expect(find(v.root, 'tableLamp1_glow')!.material!.lit, isTrue);
      expect(v.setLight('tableLamp1', true), isTrue);
      expect(find(v.root, 'tableLamp1_glow')!.material!.lit, isFalse);
      expect(v.setLight('bed1', true), isFalse);
      // The desk's drawer slides back in.
      final drawer = find(v.root, 'desk1_drawer')!;
      final out = drawer.position.z;
      expect(v.setOpen('desk1', 0), isTrue);
      expect(drawer.position.z, lessThan(out));
      // The door swings shut.
      final door = find(v.root, 'door_door1')!;
      expect(v.setDoor('door1', 0), isTrue);
      expect(door.rotation.w, closeTo(1, 1e-9));
      expect(v.setDoor('window1', 1), isFalse);
      // A camera inside sees every wall; outside the front, it is cut.
      v.cutawayAt(Vector3(0, 1.5, 0));
      expect(find(v.root, 'wall_front')!.visible, isTrue);
      expect(find(v.root, 'ceiling')!.visible, isTrue);
      v.cutawayAt(Vector3(0, 4, 8));
      expect(find(v.root, 'wall_front')!.visible, isFalse);
      expect(find(v.root, 'stub_front')!.visible, isTrue);
      expect(find(v.root, 'wall_back')!.visible, isTrue);
      final (at, inward) = v.openingAt('door1')!;
      expect(at.x, bedroomSample.widthM / 2);
      expect(inward, (-1.0, 0.0));
      v.dispose();
    });

    test('tags and state go into the glTF extras', () {
      final glb = exportRoomGlb(bedroomSample);
      expect(String.fromCharCodes(glb.sublist(0, 4)), 'glTF');
      final j = glbJson(glb);
      final extras = j['extras'] as Map;
      expect(extras['kind'], 'room');
      expect(extras['units'], 'metres');
      expect(RoomDesign.fromJson(extras['design']), bedroomSample);
      final nodes = (j['nodes'] as List).cast<Map>();
      Map node(String name) => nodes.firstWhere((n) => n['name'] == name);
      final lamp = node('obj_tableLamp1')['extras'] as Map;
      expect(lamp['tags'], ['light']);
      expect(lamp['state'], 'on');
      expect(lamp['flags'], {'on': true});
      expect(lamp['standsOn'], 'crate1');
      expect((lamp['logic'] as Map)['light'], isA<Map>());
      final desk = node('obj_desk1')['extras'] as Map;
      expect(desk['tags'], ['surface', 'container']);
      expect((desk['logic'] as Map)['surface'], {'top': 0.76});
      expect(desk['state'], 'open');
      expect(desk['flags'], {'open': true});
      final chair = node('obj_chair1')['extras'] as Map;
      expect(((chair['logic'] as Map)['seat'] as Map)['spots'], hasLength(1));
      final door = node('door_door1')['extras'] as Map;
      expect(door['tags'], ['door']);
      expect(door['state'], 'open');
      expect(door['flags'], {'open': true});
      expect((door['door'] as Map)['swing'], 'in');
      // The drawer is a child node of the desk, on its pivot.
      final kids = [
        for (final i in node('obj_desk1')['children'] as List)
          nodes[i as int]['name'],
      ];
      expect(kids, contains('desk1_drawer'));
      // Whole walls, no stubs; every material unlit.
      expect(nodes.where((n) => '${n['name']}'.startsWith('stub_')), isEmpty);
      expect(
        nodes.where((n) => (n['extras'] as Map?)?['inward'] != null),
        hasLength(4),
      );
      for (final m in (j['materials'] as List).cast<Map>()) {
        expect(
          (m['extensions'] as Map).containsKey('KHR_materials_unlit'),
          isTrue,
        );
      }
      expect(extras['triangles'], greaterThan(500));
    });

    test('every object builds; the seats are where the sofa is', () {
      for (final t in roomObjects) {
        expect(objectNode(t).children, isNotEmpty, reason: t.id);
      }
      expect(
        roomObjects.length -
            skaterObjects.length -
            arenaObjects.length -
            kitchenObjects.length -
            garageObjects.length -
            obObjects.length -
            handheldObjects.length -
            catchObjects.length -
            audioObjects.length -
            moneyObjects.length -
            cookieObjects.length -
            cheeseObjects.length -
            candyObjects.length -
            vapePackObjects.length -
            bakeryObjects.length -
            foodObjects.length -
            tobaccoObjects.length -
            sodaObjects.length -
            tapeObjects.length -
            lighterObjects.length -
            ashtrayObjects.length -
            storageObjects.length -
            vinylObjects.length -
            cleartechObjects.length -
            vintageObjects.length -
            homeObjects.length -
            officeObjects.length -
            realHomeObjects.length -
            realLabObjects.length -
            realStoreObjects.length -
            townObjects.length -
            decalObjects.length -
            logicObjects.length -
            rideObjects.length -
            arcadeObjects.length -
            pondObjects.length -
            natureObjects.length -
            darkWoodsObjects.length -
            dungeonObjects.length -
            dungeonWorkings.length -
            apartmentObjects.length -
            streetObjects.length -
            roadSignObjects.length -
            beachObjects.length -
            winterObjects.length -
            trackObjects.length -
            fenceObjects.length -
            stuntObjects.length -
            forestObjects.length -
            forestMassObjects.length -
            industrialObjects.length -
            scrapObjects.length -
            garageToolObjects.length -
            wastelandObjects.length -
            campObjects.length -
            villageObjects.length -
            adventureObjects.length -
            tavernObjects.length -
            townSquareObjects.length -
            bunkerObjects.length -
            hallObjects.length -
            innObjects.length -
            workshopObjects.length -
            rangeObjects.length -
            shoreObjects.length -
            graveObjects.length -
            railObjects.length -
            labObjects.length -
            schoolObjects.length,
        inInclusiveRange(15, 20),
      );
      expect(roomObjects.toSet().containsAll(skaterObjects), isTrue);
      expect(roomObjects.toSet().containsAll(kitchenObjects), isTrue);
      expect(roomObjects.toSet().containsAll(garageObjects), isTrue);
      final seats = roomSeats(livingRoomSample).where((s) => s.$1 == 'sofa1');
      expect(seats, hasLength(3));
      for (final s in seats) {
        expect(s.$2.y, closeTo(0.5, 1e-6));
      }
    });
  });
}

String _file(String name) =>
    name.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_');
