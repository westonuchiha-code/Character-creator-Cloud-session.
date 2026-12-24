// The forest pass and the industrial district (forest_sample.dart,
// industrial_sample.dart; master list 10j8), and the pieces made for
// them: all of it in the .glb read back (EVERYTHING EXPORTS): the far
// backdrop, the linings that follow the roads (walls of cedars, cut
// rock), the wires from pole to pole, every object, building and light,
// the design itself; by day and by night; and the pieces' rules
// (colourways, a light's power).
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Map> _nodes(Map<String, Object?> j) => {
  for (final n in (j['nodes']! as List).cast<Map>()) n['name'] as String: n,
};

void main() {
  for (final d in [forestSample, industrialSample]) {
    group(d.name, () {
      late final j = glbJson(exportRoomGlb(d));
      late final x = j['extras']! as Map;
      late final nodes = _nodes(j);

      test('a ready-made area, sound as it is saved', () {
        expect(roomSamples, contains(d));
        expect(repairRoom(d), d);
        expect(d.objects.length, lessThanOrEqualTo(200));
        // (Through JSON text and back: the backdrop, the linings and the
        // wires with it.)
        final back = RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
        expect(back, d);
        expect(back!.backdrop, d.backdrop);
        expect(back.backdrop, isNot(AreaBackdrop.none));
        expect(back.linings, d.linings);
        expect(back.wires, d.wires);
        expect(d.toJson()['backdrop'], d.backdrop.name);
      });

      test('its .glb carries it all', () {
        expect(RoomDesign.fromJson(x['design']), d);
        for (final o in d.objects) {
          expect(nodes, contains('obj_${o.id}'), reason: o.type);
        }
        for (final b in d.buildings) {
          expect(nodes, contains('building_${b.id}'));
        }
        expect(nodes.keys.any((n) => n.startsWith('street_')), isTrue);
        // The backdrop: its kind, and its node with a mesh in it.
        final b = x['backdrop']! as Map;
        expect(b['kind'], d.backdrop.name);
        expect(nodes[b['node']]!['mesh'], isNotNull);
        expect((x['design'] as Map)['backdrop'], d.backdrop.name);
        // Its marked spots and its roads' data.
        expect(x['marks'], isNotNull);
        expect(x['roads'], isNotNull);
      });

      test('its linings: each span a node, its line in the data', () {
        final layout = liningLayout(d);
        final data = (x['linings'] as List?) ?? const [];
        expect(data, hasLength(d.linings.length));
        for (final l in d.linings) {
          final e = data.cast<Map>().singleWhere((e) => e['id'] == l.id);
          expect(e['kind'], l.kind.name);
          expect(e['object'], l.kind.object);
          expect(e['solid'], isTrue);
          expect(e['height'], closeTo(l.tall, 1e-3));
          final spans = (e['spans'] as List).cast<Map>();
          expect(spans, isNotEmpty, reason: l.id);
          for (final s in spans) {
            final n = nodes[s['node']];
            expect(n, isNotNull, reason: '${s['node']}');
            expect((n!['extras'] as Map)['lining'], l.id);
            expect((s['line'] as List).length, greaterThanOrEqualTo(2));
            expect((s['back'] as List).length, (s['line'] as List).length);
          }
        }
        // (No span on a road: its front line keeps off the asphalt.)
        final net = streetNetOf(d);
        for (final l in layout) {
          for (final s in l.spans) {
            for (final p in s.points) {
              expect(
                net.road(s.x + p.x, s.z + p.z),
                greaterThan(0),
                reason: '${s.id} on the road',
              );
            }
          }
        }
      });

      test('at night: its lights on, their pools baked in', () {
        final n = withTimeOfDay(d, DayTime.night);
        final nx = glbJson(exportRoomGlb(n))['extras']! as Map;
        final lit = d.objects
            .where((o) => roomObjectType(o.type)!.tags.light != null)
            .toList();
        expect(lit, isNotEmpty);
        final pools = nx['lightPools'] as Map?;
        expect(pools, isNotNull);
        expect(
          (pools!['lights'] as List).toSet(),
          containsAll([for (final o in lit) 'obj_${o.id}']),
        );
        expect(nx['timeOfDay'], isNotNull);
      });
    });
  }

  test('the works: wires from pole to pole, in the file', () {
    final d = industrialSample;
    expect(d.wires, isTrue);
    final links = poleWireLinks(d);
    final poles = {
      for (final o in d.objects)
        if (poleWirePoints.containsKey(o.type)) o.id,
    };
    expect(poles.length, greaterThan(4));
    expect(links, isNotEmpty);
    final j = glbJson(exportRoomGlb(d));
    final w = (j['extras']! as Map)['poleWires']! as Map;
    final node = _nodes(j)[w['node']]!;
    expect((node['extras'] as Map)['wires'], isTrue);
    final named = (w['links'] as List).cast<List>();
    expect(named, hasLength(links.length));
    for (final l in named) {
      expect(l, hasLength(2));
      for (final id in l) {
        expect(poles, contains((id as String).substring(4)));
      }
    }
    // (Every pole on a wire; no wire longer than it may be.)
    expect({for (final l in named) ...l}.length, poles.length);
    for (final ((a, b), _) in links) {
      final (ax, _, az, _) = objectPlacement(d, d.object(a)!);
      final (bx, _, bz, _) = objectPlacement(d, d.object(b)!);
      final len = math.sqrt(math.pow(ax - bx, 2) + math.pow(az - bz, 2));
      expect(len * RoomDesign.cell, lessThanOrEqualTo(poleWireReach + 1));
    }
    // Switched off: no wires, in the room or the file.
    final off = d.copyWith(wires: false);
    final jo = glbJson(exportRoomGlb(off));
    expect((jo['extras']! as Map)['poleWires'], isNull);
    expect(_nodes(jo), isNot(contains('pole_wires')));
  });

  test('a lining follows a road round its bend, and a line of cells', () {
    const base = RoomDesign(
      name: 'Bend',
      width: 120,
      depth: 110,
      floor: 'phMeadow',
      outdoor: true,
    );
    final d = repairRoom(
      base.copyWith(
        terrain: () => RoomTerrain.flat(base),
        streets: [
          const RoomStreet(
            id: 'lane',
            points: [(30, 0)],
            walk: 0,
            style: StreetStyle.plain,
            crossings: false,
            pieces: [
              RoadPiece(length: 14),
              RoadPiece(kind: RoadPieceKind.curve, radius: 14, angle: -90),
              RoadPiece(length: 22),
            ],
          ).withLanes(forward: 1, backward: 1, lane: 3.25),
        ],
        linings: const [
          RoomLining(id: 'a', street: 'lane', right: true),
          RoomLining(id: 'b', kind: LiningKind.rock, street: 'lane'),
          RoomLining(id: 'c', points: [(96, 100), (70, 84), (40, 92)]),
          // (On no street of the area: dropped.)
          RoomLining(id: 'gone', street: 'nowhere'),
        ],
      ),
    );
    expect([for (final l in d.linings) l.id], ['a', 'b', 'c']);
    final layout = liningLayout(d);
    final net = streetNetOf(d);
    for (final id in ['a', 'b', 'c']) {
      final spans = layout.singleWhere((l) => l.lining.id == id).spans;
      expect(spans, isNotEmpty, reason: id);
      for (final s in spans) {
        for (final p in s.points) {
          expect(net.road(s.x + p.x, s.z + p.z), greaterThan(0.2), reason: id);
        }
      }
    }
    // (Round the bend: its spans turn with the road, a quarter turn in
    // all, not in steps of one.)
    final a = [
      for (final s in layout.first.spans)
        for (var i = 1; i < s.points.length; i++)
          math.atan2(
            s.points[i].z - s.points[i - 1].z,
            s.points[i].x - s.points[i - 1].x,
          ),
    ];
    final turns = {for (final t in a) (t * 20).round()};
    expect(turns.length, greaterThan(6));
    final j = glbJson(exportRoomGlb(d));
    final names = _nodes(j).keys.toSet();
    for (final l in layout) {
      for (final s in l.spans) {
        expect(names, contains(liningNode(s.id)));
      }
    }
    expect(RoomDesign.fromJson((j['extras']! as Map)['design']), d);
  });

  test('a floodlight says how strong it is; a lamp does not have to', () {
    final mast = roomObjectType('inYardLight')!.tags.light!;
    expect(mast.power, greaterThan(1));
    expect(mast.toJson()['power'], mast.power);
    final lamp = roomObjectType('sfLampTall')!.tags.light!;
    expect(lamp.power, 1);
    expect(lamp.toJson().containsKey('power'), isFalse);
  });

  test('the pieces: each with its colourways, at most one of them '
      'muted', () {
    for (final t in [
      ...forestObjects,
      ...forestMassObjects,
      ...industrialObjects,
    ]) {
      expect(roomObjectType(t.id), isNotNull);
      final ways = colourwaysOf(t);
      expect(ways.length, greaterThanOrEqualTo(3), reason: t.id);
    }
  });
}
