// Marked spots (marks.dart): start, exits, people and chests saved in
// the design, kept inside the room, standing on the ground (a hill, a
// deck) and in the .glb as named nodes a game finds by name.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  const room = RoomDesign(name: 'Hall', width: 16, depth: 12);
  const marks = [
    RoomMark(MarkKind.start, 0, 2, facing: 180),
    RoomMark(MarkKind.exit, -3.5, -2.5, facing: 90, to: 'Street'),
    RoomMark(MarkKind.npc, 2, 0, facing: 270),
    RoomMark(MarkKind.npc, 2.5, -1.5),
    RoomMark(MarkKind.chest, -1, -2.5, facing: 45),
    RoomMark(MarkKind.exit, 3.5, 2.5),
  ];

  test('names go by kind, in order', () {
    expect(markNames(marks), [
      'start_0',
      'exit_0',
      'npc_0',
      'npc_1',
      'chest_0',
      'exit_1',
    ]);
  });

  test('saved and read back; kept inside the room when it shrinks', () {
    final d = room.copyWith(marks: marks);
    expect(RoomDesign.fromJson(d.toJson()), d);
    expect(repairRoom(d).marks, marks);
    // (A smaller room: each spot pulled in, none lost.)
    final small = repairRoom(d.copyWith(width: 4, depth: 4));
    expect(small.marks, hasLength(marks.length));
    for (final m in small.marks) {
      expect(m.x.abs(), lessThanOrEqualTo(small.widthM / 2 - 0.25 + 1e-9));
      expect(m.z.abs(), lessThanOrEqualTo(small.depthM / 2 - 0.25 + 1e-9));
    }
    // (Odd facings snap to 45 degrees; a target only on an exit.)
    final odd = RoomMark.fromJson({
      'kind': 'npc',
      'x': 0,
      'z': 0,
      'facing': 100,
      'to': 'Nowhere',
    })!;
    expect(odd.facing, 90);
    expect(odd.to, '');
    expect(RoomMark.fromJson({'kind': 'dragon', 'x': 0, 'z': 0}), isNull);
    // (At most 16 of a kind.)
    final many = repairRoom(
      room.copyWith(
        marks: [
          for (var i = 0; i < 20; i++) RoomMark(MarkKind.chest, i * 0.3 - 3, 0),
        ],
      ),
    );
    expect(many.marks, hasLength(RoomMark.maxEach));
  });

  test('outdoors they stand on the hill, indoors on a deck', () {
    const park = RoomDesign(
      name: 'Park',
      width: 40,
      depth: 40,
      floor: 'phGrass',
      outdoor: true,
    );
    final (nx, nz) = RoomTerrain.pointsFor(park.width, park.depth);
    final h = Float32List(nx * nz);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        h[j * nx + i] = math.sin(i * 0.3) * 2 + j * 0.2;
      }
    }
    final d = park.copyWith(
      terrain: () => RoomTerrain(nx: nx, nz: nz, heights: h),
      marks: marks,
    );
    final m = buildRoomModel(d);
    final names = markNames(marks);
    for (final (i, mk) in marks.indexed) {
      final p = m.root.children.firstWhere((p) => p.name == 'mark_${names[i]}');
      expect(p.position.y, closeTo(groundHeight(d, mk.x, mk.z), 1e-6));
      expect(p.mesh, isNull);
    }
    // (On a deck: its top.)
    final decked = repairRoom(
      room.copyWith(
        height: 4.6,
        decks: const [
          RoomDeck(id: 'd', x: 2, z: 2, width: 6, depth: 4, height: 1.2),
        ],
        marks: const [RoomMark(MarkKind.npc, -1.5, -1)],
      ),
    );
    expect(decked.decks, isNotEmpty);
    final (_, y, _) = markAt(decked, decked.marks.single);
    expect(y, decked.decks.single.height);
  });

  test('in the .glb: named nodes, facing, the exit\'s room, the list', () {
    final d = room.copyWith(marks: marks);
    final j = glbJson(exportRoomGlb(d));
    final nodes = (j['nodes']! as List).cast<Map>();
    Map node(String name) => nodes.firstWhere((n) => n['name'] == name);
    final names = markNames(marks);
    for (final (i, mk) in marks.indexed) {
      final n = node('mark_${names[i]}');
      final x = n['extras'] as Map;
      expect(x['mark'], mk.kind.name);
      expect(x['name'], names[i]);
      expect(n.containsKey('mesh'), isFalse);
      final t = (n['translation'] as List?) ?? const [0, 0, 0];
      expect((t[0] as num).toDouble(), closeTo(mk.x, 1e-4));
      expect((t[2] as num).toDouble(), closeTo(mk.z, 1e-4));
      // (Facing: [sin, cos] of its turn; its rotation turns +z there.)
      final f = (x['facing'] as List).cast<num>();
      final a = mk.facing * math.pi / 180;
      expect(f[0], closeTo(math.sin(a), 1e-3));
      expect(f[1], closeTo(math.cos(a), 1e-3));
      if (mk.kind == MarkKind.exit && mk.to.isNotEmpty) {
        expect(x['to'], mk.to);
      } else {
        expect(x.containsKey('to'), isFalse);
      }
    }
    final x = j['extras']! as Map;
    expect(x['marks'], {
      'start': ['mark_start_0'],
      'exit': ['mark_exit_0', 'mark_exit_1'],
      'npc': ['mark_npc_0', 'mark_npc_1'],
      'chest': ['mark_chest_0'],
    });
    expect(RoomDesign.fromJson(x['design']), d);
  });
}
