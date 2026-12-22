// Building walls that break (lib/src/building_breaks.dart): a building's
// ground-floor walls ([AreaBuilding.breakWalls]) get sections a game can
// smash, every state (intact, cracked, holed, caved) built, a car-sized
// hole punched through, chunks that together make up the whole section
// with their mass and centres, every building type either broken
// through or marked, drawn in order, and everything in the exported
// .glb, read back here.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'building_seams_test.dart' show tJunctions;
import 'flush_subjects.dart';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

const _lot = RoomDesign(
  name: 'Lot',
  width: 160,
  depth: 160,
  floor: 'phConcrete',
  outdoor: true,
);

/// [b0] alone in the middle of a lot, its walls breakable all round.
RoomDesign _alone(AreaBuilding b0, [BreakWalls w = BreakWalls.all]) {
  final (cx, cz) = b0.cells;
  final b = b0.copyWith(x: (160 - cx) ~/ 2, z: (160 - cz) ~/ 2, breakWalls: w);
  return repairRoom(_lot.copyWith(buildings: [b]));
}

/// The breakable sections under [root].
List<RoomPart> _sections(RoomPart root) => [
  for (final p in root.all)
    if (p.extras['breakWall'] != null) p,
];

List<double> _nums(Object? o) => [
  for (final v in o! as List) (v as num).toDouble(),
];

void main() {
  test('every building type breaks through, or says why not', () {
    for (final t in BuildingType.values) {
      final d = _alone(t.make('b', 0, 0));
      if (d.buildings.isEmpty) continue;
      final m = buildRoomModel(d);
      final secs = _sections(m.root);
      final marks = [
        for (final p in m.root.all)
          if (p.extras['breakMarks'] case final List l) ...l,
      ];
      expect(
        secs.isNotEmpty || marks.isNotEmpty,
        isTrue,
        reason: '${t.name}: no sections and no mark',
      );
      if (!d.buildings.single.form.fronted) {
        expect(
          marks.any((m) => (m as Map)['kind'] == 'noBreakWalls'),
          isTrue,
          reason: t.name,
        );
      }
      // (Off: nothing breaks, nothing marked.)
      final off = buildRoomModel(_alone(t.make('b', 0, 0), BreakWalls.none));
      expect(_sections(off.root), isEmpty, reason: t.name);
    }
  });

  test('each section: its states, a car-sized hole, chunks make it up', () {
    for (final t in [
      BuildingType.house,
      BuildingType.shop,
      BuildingType.mainStreet,
      BuildingType.garage,
      BuildingType.shack,
      BuildingType.cityBlock,
      BuildingType.containers,
      BuildingType.cabin,
    ]) {
      final d = _alone(t.make('b', 0, 0));
      final secs = _sections(buildRoomModel(d).root);
      expect(secs, isNotEmpty, reason: t.name);
      for (final s in secs) {
        final info = s.extras['breakWall']! as Map;
        final tag = s.extras['breaks']! as Map;
        final why = '${t.name} ${s.name}';
        // (A node for each state, only intact shown; chunks hidden.)
        for (final st in wallBreakStates) {
          final n = s.children.firstWhere(
            (c) => c.name == '${s.name}_state_$st',
          );
          expect(n.extras['shownIn'], [st], reason: why);
          expect(n.extras['visible'] != false, st == 'intact', reason: why);
          expect(n.children, isNotEmpty, reason: '$why $st');
        }
        final chunks = s.children.firstWhere((c) => c.name.endsWith('_chunks'));
        expect(chunks.extras['visible'], false, reason: why);
        // (The stages in order, faster each.)
        final stages = (tag['stages']! as List).cast<Map>();
        expect(
          [for (final g in stages) g['state']],
          ['cracked', 'holed', 'caved'],
        );
        for (var i = 1; i < stages.length; i++) {
          expect(
            (stages[i]['speed'] as num) > (stages[i - 1]['speed'] as num),
            isTrue,
            reason: why,
          );
        }
        // (A car fits through the hole: a kei car is 1.5 wide, 1.5 high.)
        final glass = info['glass'] == true;
        final hole = _nums(info['hole']);
        final bay = _nums(info['bay']);
        if (!glass) {
          expect(hole[0], greaterThanOrEqualTo(1.6), reason: why);
          expect(hole[1], greaterThanOrEqualTo(1.6), reason: why);
        }
        // (The chunks tile the bay: their areas add up to it, the mass
        // is theirs, each has its node, centre and states it goes in.)
        final pieces = (tag['pieces']! as List).cast<Map>();
        expect(pieces.length, chunks.children.length, reason: why);
        var mass = 0.0;
        for (final p in pieces) {
          mass += (p['mass'] as num).toDouble();
          expect(p['node'], isA<String>(), reason: why);
          expect(p['centre'], isA<List>(), reason: why);
          expect(
            chunks.children.any((c) => c.name == p['node']),
            isTrue,
            reason: why,
          );
        }
        expect(
          (tag['mass'] as num).toDouble(),
          closeTo(mass, 0.05 * pieces.length + 0.1),
          reason: why,
        );
        var area = 0.0;
        for (final c in chunks.children) {
          final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
          for (final k in c.children) {
            final ps = k.mesh!.positions;
            for (var i = 0; i < ps.length; i += 3) {
              final v = Vector3(ps[i], ps[i + 1], ps[i + 2]);
              lo.setValues(
                math.min(lo.x, v.x),
                math.min(lo.y, v.y),
                math.min(lo.z, v.z),
              );
              hi.setValues(
                math.max(hi.x, v.x),
                math.max(hi.y, v.y),
                math.max(hi.z, v.z),
              );
            }
          }
          // (Centred on itself.)
          expect(((lo + hi) / 2).length, lessThan(1e-3), reason: why);
          final e = hi - lo;
          area += math.max(e.x, e.z) * e.y;
        }
        expect(
          area,
          closeTo((bay[2] - bay[0]) * (bay[3] - bay[1]), 0.02),
          reason: why,
        );
        // (Some go when it is holed, more when it caves in.)
        final holed = pieces.where(
          (p) => (p['goneIn'] as List).contains('holed'),
        );
        final caved = pieces.where(
          (p) => (p['goneIn'] as List).contains('caved'),
        );
        expect(holed, isNotEmpty, reason: why);
        expect(caved.length, greaterThan(holed.length), reason: why);
      }
    }
  });

  test('holed: nothing of the wall face left where a car goes through', () {
    final d = _alone(BuildingType.house.make('b', 0, 0));
    for (final s in _sections(buildRoomModel(d).root)) {
      final info = s.extras['breakWall']! as Map;
      if (info['glass'] == true) continue;
      final o = _nums(info['origin']), u = _nums(info['along']);
      final n = _nums(info['out']);
      final bay = _nums(info['bay']);
      final uc = (bay[0] + bay[2]) / 2;
      final holed = s.children.firstWhere(
        (c) => c.name == '${s.name}_state_holed',
      );
      for (final c in holed.children) {
        final ps = c.mesh!.positions, ix = c.mesh!.indices;
        for (var t = 0; t + 2 < ix.length; t += 3) {
          var a = 0.0, v = 0.0, out = 0.0;
          for (var k = 0; k < 3; k++) {
            final i = ix[t + k] * 3;
            final dx = ps[i] - o[0], dy = ps[i + 1] - o[1];
            final dz = ps[i + 2] - o[2];
            a += (dx * u[0] + dz * u[2]) / 3;
            v += dy / 3;
            out += (dx * n[0] + dz * n[2]) / 3;
          }
          // (In the wall's thickness, in the car's way: none.)
          final inWall = out > -0.05 && out < 0.3;
          final inWay =
              (a - uc).abs() < 0.7 && v > bay[1] + 0.3 && v < bay[1] + 1.4;
          expect(inWall && inWay, isFalse, reason: '${s.name} ${c.name}');
        }
      }
    }
  });

  test('the building keeps no seams with its sections in', () {
    for (final t in [BuildingType.house, BuildingType.shop]) {
      final m = buildRoomModel(_alone(t.make('b', 0, 0)));
      final part = m.root.all.firstWhere((p) => p.name == 'building_b');
      final walls = [
        for (final c in part.children)
          if (c.mesh != null &&
              !c.name.endsWith('_ground') &&
              !c.name.contains('_sign') &&
              !c.name.contains('_screen'))
            c.mesh!,
      ];
      final (where, n) = tJunctions(walls);
      expect(n, 0, reason: '${t.name}: $where');
    }
  });

  test(
    'every state draws in order, no worse than the building alone',
    () async {
      final bad = <String>[];
      Future<FlushResult> check(RoomDesign d, String name, String? st) async {
        final m = buildRoomModel(d);
        for (final s in _sections(m.root)) {
          for (final c in s.children) {
            if (c.name.contains('_state_')) {
              c.extras['visible'] = c.name.endsWith('_state_$st');
            }
          }
        }
        final part = m.root.all.firstWhere((p) => p.name == 'building_b');
        final v = await instantiateRoom(
          RoomModel(
            m.design,
            RoomPart('w', children: [part]),
            m.textures,
            m.lights,
          ),
        );
        final r = checkSubject(
          FlushSubject(name, flushScene()..root.add(v.root), v.root),
        );
        v.dispose();
        return r;
      }

      for (final t in [BuildingType.house, BuildingType.shop]) {
        // (The building's own walls, windows and trim, as they were: the
        // sections must add nothing out of order to them.)
        final base = await check(
          _alone(t.make('b', 0, 0), BreakWalls.none),
          'wall:${t.name}:none',
          null,
        );
        final d = _alone(t.make('b', 0, 0));
        expect(_sections(buildRoomModel(d).root), isNotEmpty);
        for (final st in wallBreakStates) {
          final r = await check(d, 'wall:${t.name}:$st', st);
          if (r.per10k > base.per10k + 1 ||
              (r.coplanar - base.coplanar) * 1e4 > 0.5) {
            bad.add('$r (alone: $base)');
          }
        }
      }
      expect(bad, isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test('saved with the building', () {
    final b = BuildingType.house.make('b', 3, 4);
    for (final w in BreakWalls.values) {
      final c = b.copyWith(breakWalls: w);
      final back = AreaBuilding.fromJson(jsonDecode(jsonEncode(c.toJson())));
      expect(back, c);
      expect(back!.breakWalls, w);
    }
    expect(AreaBuilding.fromJson(b.toJson())!.breakWalls, BreakWalls.none);
  });

  test('in the .glb: sections, states, chunks, break data', () async {
    final d = _alone(BuildingType.shop.make('b', 0, 0));
    final glb = exportRoomGlb(d);
    final j = _json(glb);
    final nodes = (j['nodes']! as List).cast<Map>();
    final byName = {for (final n in nodes) n['name']: n};
    final brk = [
      for (final b in ((j['extras']! as Map)['breakables'] as List).cast<Map>())
        if (b['object'] == 'buildingWall') b,
    ];
    expect(brk, isNotEmpty);
    final bx = byName['building_b']!['extras'] as Map;
    expect(
      [for (final w in (bx['breakWalls'] as List).cast<Map>()) w['node']],
      [for (final b in brk) b['node']],
    );
    expect(
      brk.any(
        (b) => (b['pieces'] as List).any(
          (p) => (p as Map)['object'] == 'glassShard',
        ),
      ),
      isTrue,
    );
    bool hidden(Map n) =>
        (n['extras'] as Map?)?['visible'] == false ||
        ((n['extensions'] as Map?)?['KHR_node_visibility']
                as Map?)?['visible'] ==
            false;
    for (final b in brk) {
      final name = b['node'] as String;
      expect(b['building'], 'b');
      expect(byName[name], isNotNull, reason: name);
      for (final st in wallBreakStates) {
        final n = byName['${name}_state_$st']!;
        expect(hidden(n), st != 'intact', reason: '$name $st');
      }
      expect(hidden(byName['${name}_chunks']!), isTrue);
      for (final p in (b['pieces'] as List).cast<Map>()) {
        final n = byName[p['node']]!;
        expect(n['translation'], isNotNull, reason: p['node'] as String);
      }
    }
    final root = await loadGltfModel(glb, name: 'walls');
    expect(root.node, isNotNull);
  });
}
