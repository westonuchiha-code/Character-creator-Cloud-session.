// The dark woods (dark_woods.dart): every piece in the exported file, in
// the realistic look and the drawn one, in its colours and with its weight
// kept; grass and reeds walked through; the wall of pines along a line.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _most = {
  'ntdPineTall': 1000, 'ntdPineBroad': 1000, 'ntdPineLean': 1000, //
  'ntdPineWall': 3200,
  'ntdDeadClaw': 700, 'ntdDeadForked': 700, 'ntdDeadLean': 700,
  'ntdGrassKnee': 700, 'ntdGrassKnee2': 700,
  'ntdGrassDeep': 900, 'ntdGrassDeep2': 900,
  'ntdGrassHead': 900, 'ntdGrassHead2': 900,
  'ntdCattails': 900, 'ntdCattailBank': 900, 'ntdReedClump': 900,
};

void main() {
  final types = [
    for (final t in roomObjects)
      if (t.id.startsWith('ntd')) t,
  ];

  test('every piece is in the catalogue and here', () {
    expect({for (final t in types) t.id}, _most.keys.toSet());
  });

  for (final style in [RoomStyle.realistic, RoomStyle.values.first]) {
    test('in the exported file (${style.name})', () {
      for (final t in types) {
        final d = placeObject(
          RoomDesign(
            name: t.id,
            width: 40,
            depth: 40,
            floor: 'phGrass',
            outdoor: true,
            style: style,
          ),
          t.id,
          10,
          10,
          0,
        ).$1!;
        final j = glbJson(exportRoomGlb(d));
        final nodes = (j['nodes']! as List).cast<Map>();
        final meshes = (j['meshes']! as List).cast<Map>();
        final access = (j['accessors']! as List).cast<Map>();
        final materials = (j['materials']! as List).cast<Map>();
        final id = d.objects.single.id;
        final node = nodes.singleWhere((n) => n['name'] == 'obj_$id');
        final extras = node['extras'] as Map;
        final tris = <String, int>{};
        void walk(Map n) {
          // (Not its shadow, nor its other look, hidden till picked.)
          if ('${n['name']}'.contains('shadow')) return;
          if ((n['extras'] as Map?)?['visible'] == false) return;
          if (n['mesh'] case final int m) {
            for (final p in (meshes[m]['primitives'] as List).cast<Map>()) {
              final name = materials[p['material'] as int]['name'] as String;
              tris[name] =
                  (tris[name] ?? 0) +
                  (access[p['indices'] as int]['count'] as int) ~/ 3;
            }
          }
          for (final c in (n['children'] as List? ?? const [])) {
            walk(nodes[c as int]);
          }
        }

        walk(node);
        final all = tris.values.fold(0, (a, b) => a + b);
        expect(all, inInclusiveRange(200, _most[t.id]!), reason: t.id);
        // (Blades in their own picture, and people walk through them.)
        final plant = walkThroughObjects.contains(t.id);
        expect(
          tris.keys.any((m) => m.contains('nt_blade')),
          plant,
          reason: '${t.id}: ${tris.keys}',
        );
        expect(extras['walkThrough'], plant ? true : null, reason: t.id);
        expect(extras.containsKey('solids'), !plant, reason: t.id);
      }
    });
  }

  test('the older grass and reeds are walked through too', () {
    for (final id in walkThroughObjects) {
      expect(objectSolids(roomObjectType(id)!), isEmpty, reason: id);
    }
    expect(objectSolids(roomObjectType('ntfCedar')!), isNotEmpty);
  });

  test('grass has its own shade: no blot over its feet or the next patch', () {
    var d = RoomDesign(
      name: 'g',
      width: 40,
      depth: 40,
      floor: 'phGrass',
      outdoor: true,
    );
    d = d.copyWith(terrain: () => RoomTerrain.flat(d));
    for (final (i, id) in [
      'ntdGrassKnee',
      'ntdGrassDeep2',
      'ntdGrassHead',
      'ntdPineTall',
    ].indexed) {
      d = placeObject(d, id, 2 + i * 8, 4, 0).$1!;
    }
    final names = [
      for (final n in glbJson(exportRoomGlb(d))['nodes']! as List)
        '${(n as Map)['name']}',
    ];
    expect(names.where((n) => n.endsWith('_shadow')), ['ntdPineTall1_shadow']);
  });

  test('a pine is its trunk: the hanging boughs give way', () {
    for (final id in ['ntdPineTall', 'ntdPineBroad', 'ntdPineLean']) {
      final low = objectSolids(roomObjectType(id)!)
          .where((s) => s.bottom < 1.8 && s.top > 0.3);
      expect(low, isNotEmpty, reason: id);
      for (final s in low) {
        expect(s.area, lessThan(0.8), reason: id);
      }
    }
  });

  test('a wall of pines along a line, in the file', () {
    const d = RoomDesign(
      name: 'pines',
      width: 100,
      depth: 60,
      floor: 'phGrass',
      outdoor: true,
      style: RoomStyle.realistic,
      linings: [
        RoomLining(
          id: 'edge',
          kind: LiningKind.pines,
          points: [(80, 20), (50, 20), (20, 24)],
        ),
      ],
    );
    final j = glbJson(exportRoomGlb(d));
    final e = ((j['extras']! as Map)['linings'] as List).cast<Map>().single;
    expect(e['kind'], 'pines');
    expect(e['object'], 'ntdPineWall');
    final nodes = (j['nodes']! as List).cast<Map>();
    for (final s in (e['spans'] as List).cast<Map>()) {
      expect(nodes.any((n) => n['name'] == s['node']), isTrue);
    }
  });
}
