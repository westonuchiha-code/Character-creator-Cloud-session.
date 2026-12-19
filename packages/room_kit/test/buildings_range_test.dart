// The building kit's range (buildings.dart, building_build.dart): every
// starting type, wings joined at each side and on the roof (for every
// way a building faces), terraced rows stepping down a slope, walled
// compounds with open yards, big screens, the scatter of dark windows at
// night and the styles; saved, built and in the .glb.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Node, Vector3, loadGltf;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _area = RoomDesign(
  name: 'Range',
  width: 200,
  depth: 200,
  floor: 'phGrass',
  outdoor: true,
);

/// Every type, spread over the area in rows.
RoomDesign _types({bool lit = false}) {
  final out = <AreaBuilding>[];
  var x = 2, z = 2, rowDepth = 0;
  for (final t in BuildingType.values) {
    var b = t.make(t.name, x, z).copyWith(lit: lit);
    // (Its whole width with its wings.)
    var left = 0, right = 0;
    for (final w in b.wings) {
      if (w.side == WingSide.left) left = math.max(left, w.part.width);
      if (w.side == WingSide.right) right = math.max(right, w.part.width);
    }
    final span = left + b.width + right;
    if (x + span > 198) {
      x = 2;
      z += rowDepth + 4;
      rowDepth = 0;
    }
    b = b.copyWith(x: x + left, z: z);
    out.add(b);
    x += span + 3;
    rowDepth = math.max(rowDepth, b.depth);
  }
  return _area.copyWith(buildings: out);
}

RoomPart _node(RoomModel m, String name) =>
    m.root.all.firstWhere((p) => p.name == name);

void main() {
  final d = _types();

  test('every type: within its limits, saved, built with its doors', () {
    expect(d.buildings, hasLength(BuildingType.values.length));
    expect(repairRoom(d).buildings, d.buildings);
    expect(RoomDesign.fromJson(d.toJson()), d);
    final m = buildRoomModel(d);
    for (final b in d.buildings) {
      final root = _node(m, 'building_${b.id}');
      var tris = 0;
      for (final p in root.all) {
        tris += p.mesh?.triangleCount ?? 0;
      }
      expect(tris, greaterThan(60), reason: b.id);
      expect((root.extras['height'] as num) > 2.4, isTrue, reason: b.id);
      final keys = buildingDoorKeys(b);
      expect(keys, isNotEmpty, reason: b.id);
      final doors = [
        for (final o in root.extras['doors'] as List) (o as Map)['door'],
      ];
      expect(doors, keys, reason: b.id);
    }
  });

  test('wings join each side and the roof, whichever way it faces', () {
    for (final facing in BuildingFacing.values) {
      const part = AreaBuilding(id: '', x: 0, z: 0, width: 8, depth: 8);
      final b = AreaBuilding(
        id: 'b',
        x: 60,
        z: 60,
        width: 20,
        depth: 16,
        facing: facing,
        wings: const [
          BuildingWing(side: WingSide.left, part: part),
          BuildingWing(side: WingSide.right, part: part),
          BuildingWing(side: WingSide.back, part: part),
          BuildingWing(
            side: WingSide.top,
            part: AreaBuilding(
              id: '',
              x: 0,
              z: 0,
              width: 10,
              depth: 10,
              form: BuildingForm.dome,
              floors: 1,
            ),
          ),
        ],
        rooms: const {'w1_door': 'Wing hall'},
      );
      final area = _area.copyWith(buildings: [b]);
      expect(repairRoom(area).buildings.single, b);
      final pieces = buildingPieces(b);
      expect(pieces, hasLength(5));
      final (mx0, mz0, mx1, mz1) = buildingRect(area, pieces[0].body);
      // (Each wing's footprint in its own space: touching the body's.)
      (double, double) own(AreaBuilding w) {
        final (x0, z0, x1, z1) = buildingRect(area, w);
        final cx = (x0 + x1) / 2 - (mx0 + mx1) / 2;
        final cz = (z0 + z1) / 2 - (mz0 + mz1) / 2;
        final s = math.sin(facing.yaw), c = math.cos(facing.yaw);
        return (cx * c - cz * s, cx * s + cz * c);
      }

      final (lx, _) = own(pieces[1].body);
      final (rx, _) = own(pieces[2].body);
      final (bx, bz) = own(pieces[3].body);
      expect(lx, closeTo(-(10 + 4) * RoomDesign.cell, 1e-6), reason: '$facing');
      expect(rx, closeTo((10 + 4) * RoomDesign.cell, 1e-6), reason: '$facing');
      expect(bx, closeTo(0, 1e-6));
      expect(bz, closeTo(-(8 + 4) * RoomDesign.cell, 1e-6), reason: '$facing');
      final m = buildRoomModel(area);
      final root = _node(m, 'building_b');
      final base = root.extras['base'] as double;
      // The roof wing stands on the roof; side wings on the ground floor.
      final top = _node(m, 'building_b_w4');
      expect(
        top.position.y,
        closeTo(base + BuildingPlan(b).wallTop + 0.02, 1e-3),
      );
      expect(_node(m, 'building_b_w1').position.y, closeTo(base, 1e-3));
      // Its doors keyed by wing, linked.
      final doors = {
        for (final o in root.extras['doors'] as List)
          (o as Map)['door']: o['room'],
      };
      expect(doors['w1_door'], 'Wing hall');
      expect(doors.keys, containsAll(['door', 'w1_door', 'w2_door']));
      expect(_node(m, 'b_w1_door_door').extras['room'], 'Wing hall');
    }
  });

  test('a terraced row steps down a slope, each house level', () {
    final (nx, nz) = RoomTerrain.pointsFor(_area.width, _area.depth);
    final h = Float32List(nx * nz);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        h[j * nx + i] = i / (nx - 1) * 8;
      }
    }
    final row = BuildingType.terrace.make('row', 20, 40);
    final area = _area.copyWith(
      terrain: () => RoomTerrain(nx: nx, nz: nz, heights: h),
      buildings: [row],
    );
    final m = buildRoomModel(area);
    final pieces = buildingPieces(row);
    expect(pieces, hasLength(row.units));
    final bases = [
      for (final pc in pieces) _node(m, 'building_${pc.body.id}').position.y,
    ];
    for (var k = 1; k < bases.length; k++) {
      expect(bases[k], greaterThan(bases[k - 1] + 0.3));
    }
    // Each in its own shade; each with its own door.
    expect({for (final pc in pieces) pc.body.colour}.length, greaterThan(2));
    expect(buildingDoorKeys(row), [
      for (var k = 1; k <= row.units; k++) 'u${k}_door',
    ]);
    // The land cut away under each house, none under the street in
    // front of the row.
    expect(buildingInsideAny(area, row, 0, 0), lessThan(0));
  });

  test('a walled compound: a gate, towers, its yard left open', () {
    final fort = BuildingType.fort.make('fort', 40, 40);
    final area = _area.copyWith(
      terrain: () => RoomTerrain.flat(_area),
      buildings: [fort],
    );
    final m = buildRoomModel(area);
    expect(buildingDoorKeys(fort), ['gate']);
    final (x0, z0, x1, z1) = buildingRect(area, fort);
    final mx = (x0 + x1) / 2, mz = (z0 + z1) / 2;
    expect(buildingInsideAny(area, fort, mx, mz), lessThan(0));
    expect(buildingInsideAny(area, fort, x0 + 0.2, mz), greaterThan(0));
    // (The land in the yard is there: a terrain triangle under its middle.)
    var yard = false;
    for (final p in m.root.all) {
      if (p.name != 'floor' && !p.name.startsWith('terrain') ||
          p.mesh == null) {
        continue;
      }
      final pos = p.mesh!.positions;
      for (var i = 0; i < pos.length; i += 3) {
        if ((pos[i] - mx).abs() < 1.5 && (pos[i + 2] - mz).abs() < 1.5) {
          yard = true;
        }
      }
    }
    expect(yard, isTrue);
    final root = _node(m, 'building_fort');
    expect((root.extras['height'] as num) > fort.floors * fort.storey, isTrue);
  });

  test('a big screen is a picture slot, lit at night', () {
    for (final lit in [false, true]) {
      final b = BuildingType.screenBlock.make('s', 40, 40).copyWith(lit: lit);
      final m = buildRoomModel(_area.copyWith(buildings: [b]));
      final day = _node(m, 's_screen'), night = _node(m, 's_screen_lit');
      expect(day.extras['picture'], 'screen');
      expect(night.extras['picture'], 'screen');
      expect(night.material, 'glow');
      expect(day.extras['visible'], lit ? false : isNull);
      expect(night.extras['visible'], lit ? isNull : false);
      expect(_node(m, 'building_s').extras['screen'], isNotNull);
    }
  });

  test('at night about one window in four stays dark', () {
    final b = BuildingType.office.make('o', 40, 40).copyWith(lit: true);
    final m = buildRoomModel(_area.copyWith(buildings: [b]));
    final dark = _node(m, 'o_windows_dark'), lit = _node(m, 'o_windows_lit');
    expect(dark.extras['visible'], isNull);
    final share =
        dark.mesh!.triangleCount /
        (dark.mesh!.triangleCount + lit.mesh!.triangleCount);
    expect(share, inInclusiveRange(0.15, 0.35));
  });

  test('styles restyle a building and its wings, within limits', () {
    final b = BuildingType.domeHouse.make('h', 40, 40);
    for (final s in BuildingStyle.values) {
      final r = s.on(b);
      expect(r.wings, hasLength(1));
      expect(r.wings.single.part.colour, r.colour, reason: s.name);
      final area = _area.copyWith(buildings: [r]);
      expect(repairRoom(area).buildings.single, r, reason: s.name);
      expect(buildRoomModel(area).root.all, isNotEmpty);
    }
    expect(BuildingStyle.rpg.on(b).timbered, isTrue);
    expect(BuildingStyle.adobe.on(b).wall, WallFinish.cob);
  });

  test('every building\'s land cut is covered by its own ground', () {
    // (On a slope, so the cut and the floor differ in height.)
    final (nx, nz) = RoomTerrain.pointsFor(_area.width, _area.depth);
    final h = Float32List(nx * nz);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        h[j * nx + i] = (i + j) / (nx - 1) * 3;
      }
    }
    final area = d.copyWith(
      terrain: () => RoomTerrain(nx: nx, nz: nz, heights: h),
    );
    final m = buildRoomModel(area);
    for (final b in area.buildings) {
      // Its ground's triangles, in the area's space (x, z).
      final tris = <List<double>>[];
      final root = _node(m, 'building_${b.id}');
      for (final piece in root.all) {
        for (final g in piece.children) {
          if (g.name != '${piece.name.substring(9)}_ground') continue;
          expect(g.extras['ground'], isTrue);
          final pos = g.mesh!.positions, ix = g.mesh!.indices;
          for (var k = 0; k < ix.length; k += 3) {
            final t = <double>[];
            for (var c = 0; c < 3; c++) {
              final v =
                  piece.rotation.rotated(
                    Vector3(
                      pos[ix[k + c] * 3],
                      pos[ix[k + c] * 3 + 1],
                      pos[ix[k + c] * 3 + 2],
                    ),
                  ) +
                  piece.position;
              t.addAll([v.x, v.z]);
            }
            tris.add(t);
          }
        }
      }
      expect(tris, isNotEmpty, reason: b.id);
      bool covered(double x, double z) {
        for (final t in tris) {
          double side(int a, int c) =>
              (t[c * 2] - t[a * 2]) * (z - t[a * 2 + 1]) -
              (t[c * 2 + 1] - t[a * 2 + 1]) * (x - t[a * 2]);
          final s0 = side(0, 1), s1 = side(1, 2), s2 = side(2, 0);
          if ((s0 >= -1e-9 && s1 >= -1e-9 && s2 >= -1e-9) ||
              (s0 <= 1e-9 && s1 <= 1e-9 && s2 <= 1e-9)) {
            return true;
          }
        }
        return false;
      }

      var cut = 0;
      for (final pc in buildingPieces(b)) {
        if (pc.onTop) continue;
        final (x0, z0, x1, z1) = buildingRect(area, pc.body);
        for (var x = x0 - 1; x <= x1 + 1; x += 0.2) {
          for (var z = z0 - 1; z <= z1 + 1; z += 0.2) {
            // (Where the land is cut away: terrain_build's _landHidden.)
            if (buildingInsideAny(area, b, x, z) - 0.1 <= 0) continue;
            cut++;
            final (rx0, rz0, rx1, rz1) = buildingRect(area, b);
            expect(
              covered(x, z),
              isTrue,
              reason:
                  '${b.id} at (${x - (rx0 + rx1) / 2}, ${z - (rz0 + rz1) / 2}) '
                  '${buildingInsideAny(area, b, x, z)}',
            );
          }
        }
      }
      expect(cut, greaterThan(0), reason: b.id);
    }
  });

  test('in the .glb: every type, its pieces, doors and slots', () async {
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    expect(RoomDesign.fromJson((j['extras']! as Map)['design']), d);
    final nodes = {for (final n in j['nodes']! as List) (n as Map)['name']: n};
    for (final b in d.buildings) {
      final root = nodes['building_${b.id}']! as Map;
      final extras = root['extras'] as Map;
      expect(AreaBuilding.fromJson(extras['building']), b);
      expect([
        for (final o in extras['doors'] as List) (o as Map)['door'],
      ], buildingDoorKeys(b));
      if (buildingPieces(b).length > 1) {
        expect(extras['pieces'], [
          for (final pc in buildingPieces(b)) pc.body.id,
        ]);
      }
    }
    final root = await loadGltf(glb);
    final names = <String>{};
    void walk(Node n) {
      names.add(n.name);
      n.children.forEach(walk);
    }

    walk(root);
    expect(
      names,
      containsAll([
        'building_domeHouse_w1',
        'building_terrace_u3',
        'screenBlock_screen',
        'screenBlock_screen_lit',
        'fort_door_gate',
      ]),
    );
  });
}
