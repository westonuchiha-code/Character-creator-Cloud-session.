// The room logic: states with more than two values, links between
// things, contents and text; saved, read back (version 1 files too),
// kept through copies and moves, cleaned up when a target goes, and
// exported in the .glb's extras.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// A room with a switch linked to a lamp, a key linked to a locked chest
/// that holds things, a note and a locked door a lever opens.
RoomDesign logicRoom() {
  var d = const RoomDesign(
    name: 'Logic',
    width: 10,
    depth: 8,
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 3,
      ),
    ],
  );
  RoomDesign put(RoomDesign d, String type, int x, int z, [int turn = 0]) {
    final (next, why) = placeObject(d, type, x, z, turn);
    expect(why, isNull, reason: type);
    return next!;
  }

  d = put(d, 'floorLamp', 6, 1);
  d = put(d, 'lgSwitch', 3, 0);
  d = put(d, 'crate', 7, 5);
  d = put(d, 'table', 2, 4);
  d = put(d, 'lgKey', 2, 4);
  d = put(d, 'lgNote', 3, 4);
  d = put(d, 'lgLever', 1, 1);
  d = toggleLink(d, 'lgSwitch1', 'floorLamp1').$1!;
  d = toggleLink(d, 'lgKey1', 'crate1').$1!;
  d = toggleLink(d, 'lgLever1', 'door1').$1!;
  d = setLinkAction(d, 'lgLever1', 'door1', 'open');
  d = withValue(d, 'crate1', 'locked');
  d = withValue(d, 'door1', 'locked');
  d = addItem(d, 'crate1', RoomItem.named('Coins', 25)).$1!;
  d = addItem(d, 'crate1', RoomItem.named('Spray can')).$1!;
  d = setText(d, 'lgNote1', 'The key is under the table.');
  return d;
}

void main() {
  group('states', () {
    test('each type has its list; a new one starts as it always did', () {
      final lamp = roomObjectType('floorLamp')!.tags;
      expect(lamp.states, ['off', 'on', 'broken']);
      expect(lamp.startValue, 'on');
      expect(lamp.startState, {'on': true});
      expect(roomObjectType('tv')!.tags.states, ['off', 'on', 'static']);
      expect(roomObjectType('crate')!.tags.states, [
        'closed',
        'open',
        'locked',
        'empty',
      ]);
      expect(roomObjectType('lgSwitch')!.tags.startState, {'on': false});
      expect(roomObjectType('lgButton')!.tags.states, ['up', 'down']);
      expect(roomObjectType('chair')!.tags.states, isEmpty);
      expect(roomObjectType('ktFridge')!.tags.holds, isTrue);
      expect(roomObjectType('books')!.tags.readable, 'book');
    });

    test('the flags follow the state', () {
      var d = placeObject(const RoomDesign(name: 'S'), 'tv', 2, 2, 0).$1!;
      d = withValue(d, 'tv1', 'static');
      expect(d.object('tv1')!.flag('on'), isTrue, reason: 'static glows');
      d = withValue(d, 'tv1', 'off');
      expect(d.object('tv1')!.flag('on'), isFalse);
      d = placeObject(d, 'crate', 5, 5, 0).$1!;
      d = withValue(d, 'crate1', 'empty');
      expect(d.object('crate1')!.flag('open'), isTrue, reason: 'stands open');
      d = withValue(d, 'crate1', 'locked');
      expect(d.object('crate1')!.flag('open'), isFalse);
      expect(withValue(d, 'crate1', 'on'), d, reason: 'not one of its own');
    });

    test('a door can be locked; a locked door is shut', () {
      const door = RoomOpening(
        id: 'd',
        kind: OpeningKind.door,
        wall: RoomWall.back,
        at: 2,
        open: true,
      );
      expect(door.value, 'open');
      final locked = door.withValue('locked');
      expect(locked.open, isFalse);
      expect(locked.value, 'locked');
      expect(RoomOpening.fromJson(locked.toJson()), locked);
      expect(door.toJson().containsKey('locked'), isFalse);
      final shutter = RoomOpening.of(
        's',
        openingStyle('shutter'),
        RoomWall.back,
        1,
      );
      expect(shutter.withValue('half').lift, 0.5);
      expect(shutter.withValue('open').value, 'open');
      const window = RoomOpening(
        id: 'w',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 1,
      );
      expect(window.states, isEmpty);
      expect(window.value, isNull);
    });
  });

  group('the file', () {
    test('a room with logic reads back as it was written (version 2)', () {
      final d = logicRoom();
      expect(repairRoom(d), d, reason: 'whole as made');
      final j = jsonDecode(jsonEncode(d.toJson())) as Map;
      expect(j['version'], RoomDesign.version);
      final back = RoomDesign.fromJson(j)!;
      expect(back, d);
      expect(repairRoom(back), d);
      final crate = (j['objects'] as List).firstWhere(
        (o) => o['id'] == 'crate1',
      );
      expect(crate['state'], 'locked');
      expect(crate['flags'], {'open': false});
      expect(crate['contents'], [
        {'id': 'coins', 'name': 'Coins', 'count': 25},
        {'id': 'spray_can', 'name': 'Spray can', 'count': 1},
      ]);
      final sw = (j['objects'] as List).firstWhere(
        (o) => o['id'] == 'lgSwitch1',
      );
      expect(sw['links'], [
        {'target': 'floorLamp1', 'action': 'toggle'},
      ]);
      final key = (j['objects'] as List).firstWhere((o) => o['id'] == 'lgKey1');
      expect(key['links'], [
        {'target': 'crate1', 'action': 'unlock'},
      ]);
      final note = (j['objects'] as List).firstWhere(
        (o) => o['id'] == 'lgNote1',
      );
      expect(note['text'], 'The key is under the table.');
      expect((j['openings'] as List).single['locked'], isTrue);
    });

    test('a version 1 room loads unchanged, its flags giving its states', () {
      final v1 = {
        'kind': 'room',
        'version': 1,
        'name': 'Old',
        'width': 10,
        'depth': 8,
        'openings': [
          {
            'id': 'door1',
            'kind': 'door',
            'wall': 'left',
            'at': 3,
            'width': 2,
            'open': true,
            'swing': 'in',
            'hinge': 'left',
          },
        ],
        'objects': [
          {
            'id': 'floorLamp1',
            'type': 'floorLamp',
            'x': 6,
            'z': 1,
            'turn': 0,
            'on': null,
            'tags': ['light'],
            'state': {'on': false},
          },
          {
            'id': 'crate1',
            'type': 'crate',
            'x': 7,
            'z': 5,
            'turn': 0,
            'on': null,
            'tags': ['surface', 'container'],
            'state': {'open': true},
          },
          {
            'id': 'chair1',
            'type': 'chair',
            'x': 2,
            'z': 2,
            'turn': 0,
            'on': null,
            'tags': ['seat'],
            'state': {},
          },
          {
            'id': 'sofa1',
            'type': 'sofa',
            'x': 2,
            'z': 5,
            'turn': 0,
            'on': null,
            'tags': ['seat'],
            'state': {},
          },
        ],
      };
      final d = repairRoom(RoomDesign.fromJson(v1)!);
      final lamp = d.object('floorLamp1')!;
      expect(lamp.state, {'on': false}, reason: 'the flags as they were');
      expect(lamp.value, 'off');
      final crate = d.object('crate1')!;
      expect(crate.state, {'open': true});
      expect(crate.value, 'open');
      expect(d.object('chair1')!.value, isNull);
      expect(d.opening('door1')!.value, 'open');
      expect(d.object('crate1')!.contents, isEmpty);
      // Written as version 2, it reads back the same.
      expect(
        repairRoom(RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())))!),
        d,
      );
    });

    test('junk logic is cleaned up as the room loads', () {
      final d = logicRoom();
      final j = jsonDecode(jsonEncode(d.toJson())) as Map;
      final objs = (j['objects'] as List).cast<Map>();
      final sw = objs.firstWhere((o) => o['id'] == 'lgSwitch1');
      sw['links'] = [
        {'target': 'floorLamp1', 'action': 'unlock'},
        {'target': 'floorLamp1', 'action': 'toggle'},
        {'target': 'lgSwitch1'},
        {'target': 'nowhere'},
        {'target': 'table1'},
      ];
      sw['contents'] = [
        {'id': 'x', 'name': 'X'},
      ];
      sw['text'] = 'not readable';
      final lamp = objs.firstWhere((o) => o['id'] == 'floorLamp1');
      lamp['state'] = 'melted';
      lamp['flags'] = {'on': false};
      final r = repairRoom(RoomDesign.fromJson(j)!);
      expect(r.object('lgSwitch1')!.links, [const RoomLink('floorLamp1')]);
      expect(r.object('lgSwitch1')!.contents, isEmpty);
      expect(r.object('lgSwitch1')!.text, isNull);
      expect(r.object('floorLamp1')!.value, 'off');
    });
  });

  group('links', () {
    test('a link goes on and off; it needs a target with states', () {
      var d = logicRoom();
      expect(toggleLink(d, 'lgSwitch1', 'table1').$2, isNotNull);
      expect(toggleLink(d, 'lgSwitch1', 'lgSwitch1').$2, isNotNull);
      d = toggleLink(d, 'lgSwitch1', 'floorLamp1').$1!;
      expect(d.object('lgSwitch1')!.links, isEmpty, reason: 'off again');
      expect(linkActionsFor(['closed', 'open', 'locked', 'empty']), [
        'toggle',
        'open',
        'close',
        'unlock',
        'lock',
      ]);
      expect(linkActionsFor(['off', 'on', 'broken']), ['toggle', 'on', 'off']);
      expect(d.linksTo('crate1').single.$1, 'lgKey1');
    });

    test('deleting a target takes the links to it away', () {
      var d = logicRoom();
      d = repairRoom(removeObject(d, 'floorLamp1').$1!);
      expect(d.object('lgSwitch1')!.links, isEmpty);
      expect(d.object('lgKey1')!.links, hasLength(1), reason: 'the rest stay');
      d = repairRoom(d.copyWith(openings: const []));
      expect(d.object('lgLever1')!.links, isEmpty, reason: 'the door went');
    });

    test('a copy keeps its links, state, contents and text', () {
      final d = logicRoom();
      final key = d.object('lgKey1')!;
      final (c, why) = placeObject(
        d,
        'lgKey',
        4,
        4,
        0,
        from: key.copyWith(id: ''),
      );
      expect(why, isNull);
      final copy = c!.objects.last;
      expect(copy.id, isNot('lgKey1'));
      expect(copy.links, key.links);
      final crate = d.object('crate1')!;
      final c2 = placeObject(
        d,
        'crate',
        0,
        6,
        0,
        from: crate.copyWith(id: ''),
      ).$1!;
      expect(c2.objects.last.contents, crate.contents);
      expect(c2.objects.last.value, 'locked');
      final note = d.object('lgNote1')!;
      final c3 = placeObject(
        d,
        'lgNote',
        4,
        6,
        0,
        from: note.copyWith(id: ''),
      ).$1!;
      expect(c3.objects.last.text, note.text);
    });

    test('links to a thing moved come back with it', () {
      final d = logicRoom();
      final incoming = d.linksTo('crate1');
      final lamp = d.object('crate1')!;
      var moved = repairRoom(removeObject(d, 'crate1').$1!);
      expect(moved.linksTo('crate1'), isEmpty);
      moved = placeObject(
        moved,
        'crate',
        0,
        6,
        0,
        id: 'crate1',
        from: lamp,
      ).$1!;
      moved = restoreLinks(moved, incoming);
      expect(moved.object('lgKey1')!.links, d.object('lgKey1')!.links);
    });
  });

  group('the export', () {
    test('states, links, contents and text are in the extras', () {
      final d = logicRoom();
      final j = glbJson(exportRoomGlb(d));
      final nodes = (j['nodes'] as List).cast<Map>();
      Map extras(String name) =>
          nodes.firstWhere((n) => n['name'] == name)['extras'] as Map;
      final sw = extras('obj_lgSwitch1');
      expect(sw['tags'], ['trigger']);
      expect((sw['logic'] as Map)['trigger'], {
        'kind': 'switch',
        'when': 'use',
      });
      expect(sw['state'], 'off');
      expect(sw['states'], ['off', 'on']);
      expect(sw['links'], [
        {'target': 'floorLamp1', 'action': 'toggle', 'node': 'obj_floorLamp1'},
      ]);
      final lever = extras('obj_lgLever1');
      expect((lever['links'] as List).single, {
        'target': 'door1',
        'action': 'open',
        'node': 'door_door1',
      });
      final crate = extras('obj_crate1');
      expect(crate['state'], 'locked');
      expect(crate['states'], ['closed', 'open', 'locked', 'empty']);
      expect(crate['flags'], {'open': false});
      expect(crate['contents'], hasLength(2));
      expect(extras('obj_lgNote1')['text'], 'The key is under the table.');
      expect(extras('obj_floorLamp1')['state'], 'on');
      final door = extras('door_door1');
      expect(door['state'], 'locked');
      expect(door['states'], ['closed', 'open', 'locked']);
      expect(door['flags'], {'open': false});
      expect(RoomDesign.fromJson((j['extras'] as Map)['design']), d);
    });
  });
}
