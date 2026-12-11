import 'dart:convert';
import 'dart:io';

import 'package:clip_studio/clip_studio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:room_kit/room_kit.dart';

void main() {
  test('a room as the set: spots, a door, a lamp, seats and a free '
      'camera', () async {
    final dir = Directory.systemTemp.createTempSync('room_scene');
    addTearDown(() => dir.deleteSync(recursive: true));
    final room = livingRoomSample.withObject(
      livingRoomSample.object('floorLamp1')!.withState('on', false),
    );
    File(p.join(dir.path, 'living.room.json'))
        .writeAsStringSync(jsonEncode(room.toJson()));
    final file = p.join(dir.path, 'scene.json');
    final j = {
      'kind': 'scene',
      'set': {'room': 'living.room.json'},
      'size': [108, 192],
      'cast': [
        {'name': 'Ann', 'kind': 'woman', 'at': 'door1:outside', 'facing': 90},
        {
          'name': 'Bob',
          'kind': 'man',
          'at': {
            'cell': [10, 8],
          },
        },
      ],
      'actions': {
        'Ann': [
          {'at': 0.3, 'move': 'pushDoor'},
          {'walk': 'door1'},
          {
            'walk': [-1.5, -0.6],
          },
          {
            'walk': [1.1, -0.75],
          },
          {'walk': 'floorLamp1'},
          {'light': 'floorLamp1', 'on': true},
          {'sit': 'sofa1', 'seconds': 4},
        ],
        'Bob': [
          {'at': 1, 'sit': 'armchair1', 'seconds': 2},
          {'at': 9},
        ],
        'door1': [
          {'at': 12, 'door': 'close'},
        ],
      },
      'shots': [
        {
          'length': 3,
          'from': [2.4, 1.7, 2.2],
          'look': 'door1',
          'to': {
            'from': [1.6, 1.6, 2.1],
          },
        },
        {
          'length': 3,
          'from': [0.4, 1.5, 2.2],
          'look': 'Ann',
        },
        {'length': 4, 'subject': 'Ann', 'framing': 'medium'},
        {
          'length': 3,
          'from': [4.6, 4.3, 5.2],
          'look': [0, 0.4, 0],
        },
      ],
    };
    final r = SceneRecipe.fromJson(j, file);
    expect(r.room, 'living.room.json');
    expect(r.shots.first.eye, [2.4, 1.7, 2.2]);
    expect(
      () => SceneRecipe.fromJson({
        ...j,
        'shots': [
          {'length': 1, 'look': 'Ann'},
        ],
      }, file),
      throwsFormatException,
      reason: '"look" needs "from"',
    );
    final job = await SceneJob.prepare(r);
    expect(job.room, isNotNull);
    final ann = job.actors['Ann']!;
    // She starts outside the left wall, facing in.
    expect(ann.x, lessThan(-room.widthM / 2));
    // The sit: a walk, a turn, down onto the seat, and seated.
    final moves = [for (final a in ann.actions) a.move];
    expect(moves, containsAllInOrder(['sitSeat', 'seated']));
    // Bob waits seated: the 'at' after his sit keeps him in the chair.
    final bob = job.actors['Bob']!;
    expect(bob.actions.last.move, 'seated');
    // The free camera moves; the one following Ann pans.
    expect(job.cameras[0].$2, isNotNull);
    expect(job.cameras[1].$2, isNotNull);
    expect(job.cameras[3].$2, isNull, reason: 'a still free camera');
    // Frames render; the door opens with the push, and shuts at 12 s.
    for (final i in [0, 60, 150, 300]) {
      final px = await job.frame(i);
      expect(px.toSet().length, greaterThan(8), reason: 'frame $i is flat');
    }
    expect(job.warnings, isEmpty, reason: '${job.warnings}');
    job.dispose();
  });
}
