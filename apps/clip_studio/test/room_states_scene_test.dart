// A room .glb as the set, its objects switched by the recipe from what
// the file says they can do (their `switch` extras): a lamp off, a
// cabinet's state, a menu's swap, a burger's look.
import 'dart:io';

import 'package:clip_studio/clip_studio.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:room_kit/room_kit.dart';

RoomDesign _room() {
  var d = const RoomDesign(name: 'States', width: 10, depth: 8);
  RoomDesign put(
    String type,
    int x,
    int z,
    String id, {
    Map<String, Object?>? state,
    String? value,
  }) {
    final (next, why) = placeObject(d, type, x, z, 0, id: id, state: state);
    if (next == null) throw StateError('$type: $why');
    var o = next.object(id)!;
    if (value != null) o = o.withValue(value);
    return next.withObject(o);
  }

  d = put('floorLamp', 0, 0, 'lamp');
  d = put('fdBurger', 6, 0, 'burger', state: {'look': 2});
  d = put('fdMenu', 8, 0, 'menu', state: {'alt': true});
  d = put('acUprightBlank', 0, 4, 'arcade', value: 'broken');
  return d;
}

Iterable<Node> _named(Node n, String name) sync* {
  if (n.name == name) yield n;
  for (final c in n.children) {
    yield* _named(c, name);
  }
}

void main() {
  test('a room .glb set: objects switched from the file', () async {
    final dir = Directory.systemTemp.createTempSync('room_states');
    addTearDown(() => dir.deleteSync(recursive: true));
    File(p.join(dir.path, 'states.glb'))
        .writeAsBytesSync(exportRoomGlb(_room()));
    final file = p.join(dir.path, 'scene.json');
    final j = {
      'kind': 'scene',
      'set': {'room': 'states.glb'},
      'size': [108, 192],
      'cast': [
        {
          'name': 'Ann',
          'kind': 'woman',
          'at': {
            'cell': [4, 4],
          },
        },
      ],
      'actions': {
        'Ann': [
          {'at': 1, 'object': 'lamp', 'state': 'off'},
          {'object': 'arcade', 'state': 'on'},
          {'object': 'menu', 'alt': false},
          {'object': 'burger', 'look': 'Bacon and egg'},
          {'at': 3},
        ],
      },
      'shots': [
        {
          'length': 4,
          'from': [0, 4, 5],
          'look': [0, 0.5, 0],
        },
      ],
    };
    final r = SceneRecipe.fromJson(j, file);
    final job = await SceneJob.prepare(r);
    final root = job.room!.root;
    bool shown(String name) => _named(root, name).every((n) => n.visible);
    String glow(String id) =>
        _named(root, '${id}_glow').first.material!.name ?? '';

    job.pose(0.2);
    expect(glow('lamp'), startsWith('glow'));
    expect(glow('arcade'), startsWith('dim'));
    expect(shown('menu_look_1'), isTrue);
    expect(shown('menu_look_0'), isFalse);
    expect(shown('burger_look_3'), isTrue);
    expect(shown('burger_look_1'), isFalse);

    job.pose(2);
    expect(glow('lamp'), startsWith('dim'));
    expect(glow('arcade'), startsWith('glow'));
    expect(shown('menu_look_0'), isTrue);
    expect(shown('menu_look_1'), isFalse);
    expect(shown('burger_look_1'), isTrue);
    expect(shown('burger_look_3'), isFalse);
    final px = await job.frame(60);
    expect(px.toSet().length, greaterThan(8));

    // (What the file does not offer is refused.)
    for (final bad in [
      {'object': 'lamp', 'state': 'static'},
      {'object': 'menu', 'look': 5},
      {'object': 'nothing', 'state': 'on'},
    ]) {
      final rr = SceneRecipe.fromJson({
        ...j,
        'actions': {
          'Ann': [bad],
        },
      }, file);
      await expectLater(
        SceneJob.prepare(rr),
        throwsFormatException,
        reason: '$bad',
      );
    }
    expect(job.warnings, isEmpty, reason: '${job.warnings}');
    job.dispose();
  });
}
