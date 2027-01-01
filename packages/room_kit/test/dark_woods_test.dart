// The dark woods (dark_woods.dart): every piece in the exported file, in
// the realistic look and the drawn one, in its colours and with its weight
// kept; grass and reeds walked through; the wall of pines along a line.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _most = {
  'ntdPineTall': 1000, 'ntdPineBroad': 1000, 'ntdPineLean': 1000, //
  'ntdPineYoung': 750,
  'ntdPineWall': 3200, 'ntdEarthBank': 1000,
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
        // (Blades in their own picture, and people walk through them; an
        // earth bank has them along its lip, and is solid.)
        final plant = walkThroughObjects.contains(t.id);
        expect(
          tris.keys.any((m) => m.contains('nt_blade')),
          plant || t.id == 'ntdEarthBank',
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

  test('a young pine shuts a way: solid from the ground to over a head, '
      'its whole metre wide', () {
    final all = objectSolids(roomObjectType('ntdPineYoung')!);
    for (final (y, wide) in [(0.4, 1.0), (1.0, 0.8), (1.7, 0.4)]) {
      final at = [
        for (final s in all)
          if (s.bottom <= y && s.top >= y) ...s.outline,
      ];
      expect(at, isNotEmpty, reason: 'nothing at $y m');
      for (final of in <double Function((double, double))>[
        (p) => p.$1,
        (p) => p.$2,
      ]) {
        final v = at.map(of);
        expect(
          v.reduce(math.max) - v.reduce(math.min),
          greaterThan(wide),
          reason: 'at $y m',
        );
      }
    }
  });

  test('an earth bank along a line, in the file: as high as the land it '
      'holds, gone where there is nothing to hold; on level ground its own '
      'height', () {
    Map run(double Function(int i, int j) land, {double? height}) {
      const flat = RoomDesign(
        name: 'bank',
        width: 100,
        depth: 60,
        floor: 'phGrass',
        outdoor: true,
        style: RoomStyle.realistic,
      );
      final (nx, nz) = RoomTerrain.pointsFor(100, 60);
      final d = flat.copyWith(
        terrain: () => RoomTerrain(
          nx: nx,
          nz: nz,
          heights: Float32List.fromList([
            for (var j = 0; j < nz; j++)
              for (var i = 0; i < nx; i++) land(i, j),
          ]),
        ),
        linings: [
          RoomLining(
            id: 'bank',
            kind: LiningKind.bank,
            height: height,
            points: const [(10, 30), (90, 30)],
          ),
        ],
      );
      final j = glbJson(exportRoomGlb(d));
      final e = ((j['extras']! as Map)['linings'] as List).cast<Map>().single;
      expect(e['kind'], 'bank');
      expect(e['object'], 'ntdEarthBank');
      final nodes = (j['nodes']! as List).cast<Map>();
      for (final s in (e['spans'] as List).cast<Map>()) {
        expect(nodes.any((n) => n['name'] == s['node']), isTrue);
        // (Its shade with it, where it stands up.)
        final up = [
          for (var i = 0; i < (s['top'] as List).length; i++)
            ((s['top'] as List)[i] as num) -
                (((s['line'] as List)[i] as List)[1] as num),
        ].reduce(math.max);
        final shade = '${(s['node'] as String).substring(7)}_shadow';
        expect(nodes.any((n) => n['name'] == shade), up > 0.1, reason: shade);
        expect((s['top'] as List).length, (s['line'] as List).length);
      }
      return e;
    }

    List<double> rises(Map e) => [
      for (final s in (e['spans'] as List).cast<Map>())
        for (var i = 0; i < (s['top'] as List).length; i++)
          ((s['top'] as List)[i] as num).toDouble() -
              (((s['line'] as List)[i] as List)[1] as num),
    ];

    // Land 2 m higher behind it, but not at its left end.
    final held = rises(run((i, j) => j < 15 && i > 20 ? 2 : 0));
    expect(held.first, closeTo(0, 0.01));
    expect(held[held.length - 4], closeTo(2, 0.01));
    // (Its end goes down into the slope: no cut end beside a way up.)
    expect(held.last, closeTo(0, 0.01));
    // Level ground: its own height, or the one it is given.
    expect(
      rises(run((i, j) => 0)).every((r) => (r - 1.5).abs() < 0.01),
      isTrue,
    );
    expect(
      rises(run((i, j) => 0, height: 0.8)).every((r) => (r - 0.8).abs() < 0.01),
      isTrue,
    );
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
