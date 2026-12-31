// The building kit's range (buildings.dart, building_build.dart): every
// starting type, wings joined at each side and on the roof (for every
// way a building faces), terraced rows stepping down a slope, walled
// compounds with open yards, big screens, the scatter of dark windows at
// night and the styles; saved, built and in the .glb.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart'
    show Node, Quaternion, Vector3, loadGltf;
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

  test('on a steep slope every type stands level: its pad, doors, land', () {
    // (1 in 3 down to the front, 1 in 10 across.)
    final (nx, nz) = RoomTerrain.pointsFor(_area.width, _area.depth);
    final h = Float32List(nx * nz);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        h[j * nx + i] = 40 - j * 0.33 + i * 0.1;
      }
    }
    final area = d.copyWith(
      terrain: () => RoomTerrain(nx: nx, nz: nz, heights: h),
    );
    final m = buildRoomModel(area);
    final pads = buildingPadsOf(area);
    // Every triangle drawn, in the area's space.
    final tris = <List<double>>[];
    void walk(RoomPart p, Vector3 at, Quaternion turn) {
      final pos = at + turn.rotated(p.position.clone());
      final rot = turn * p.rotation;
      final mesh = p.mesh;
      if (mesh != null) {
        final v = mesh.positions, ix = mesh.indices;
        for (var k = 0; k < ix.length; k += 3) {
          final t = <double>[];
          for (var c = 0; c < 3; c++) {
            final w =
                rot.rotated(
                  Vector3(
                    v[ix[k + c] * 3],
                    v[ix[k + c] * 3 + 1],
                    v[ix[k + c] * 3 + 2],
                  ),
                ) +
                pos;
            t.addAll([w.x, w.y, w.z]);
          }
          tris.add(t);
        }
      }
      for (final c in p.children) {
        walk(c, pos, rot);
      }
    }

    walk(m.root, Vector3.zero(), Quaternion.identity());
    final land = [
      for (final p in m.root.all)
        if ((p.name == 'floor' || p.name.startsWith('terrain')) &&
            p.mesh != null)
          p,
    ];
    expect(land, isNotEmpty);
    for (final b in area.buildings) {
      final (rx0, rz0, rx1, rz1) = buildingRect(area, b);
      for (final pc in buildingPieces(b)) {
        if (pc.onTop) continue;
        final p = BuildingPlan(pc.body);
        final base = (_node(m, 'building_${pc.body.id}').extras['base']! as num)
            .toDouble();
        // Its doors meet the ground (a deck's: at the foot of the deck).
        for (final o in buildingDoors(pc.body)) {
          if (o.floor != 0) continue;
          // (Across its whole width: a fort's gate too.)
          final out = p.deck ? p.dz / 2 + 0.5 : o.z + 0.5;
          for (final dx in [-o.width / 2 + 0.1, 0.0, o.width / 2 - 0.1]) {
            final (x, _, z) = buildingToRoom(
              area,
              pc.body,
              base,
              o.x + dx,
              0,
              out,
            );
            expect(
              groundHeight(area, x, z),
              closeTo(base - p.lift, 0.06),
              reason: '${pc.body.id} ${o.key} $dx',
            );
          }
        }
      }
      // The land round it: level on its pad, the pad's own height.
      for (final pad in pads.where(
        (p) => buildingPieces(b).any((pc) => pc.body.id == p.body.id),
      )) {
        final (x0, z0, x1, z1) = buildingRect(area, pad.body);
        for (var x = x0 - 1; x <= x1 + 1; x += 0.25) {
          for (var z = z0 - 1; z <= z1 + 1; z += 0.25) {
            final o = pad.outside(area, x, z);
            if (o < 0.3 || o > 0.8) continue;
            // (Not under a building: a gate's pad runs through its wall.)
            if (area.buildings.any(
              (c) => buildingInsideAny(area, c, x, z) > -0.3,
            )) {
              continue;
            }
            // (Not where another pad is near too: the land blends between
            // them there, a terraced row's steps.)
            if (pads.any(
              (q) =>
                  q != pad &&
                  (q.floor - pad.floor).abs() > 0.01 &&
                  q.outside(area, x, z) < 2.5,
            )) {
              continue;
            }
            final g = groundHeight(area, x, z);
            if (pad.cutOnly) {
              expect(g, lessThanOrEqualTo(pad.floor + 0.06), reason: b.id);
            } else {
              expect(g, closeTo(pad.floor, 0.06), reason: '${b.id} ($x, $z)');
            }
          }
        }
      }
      // The land drawn there is the land graded (no step or gap at its
      // edge), and nothing round it is open to the sky.
      for (final part in land) {
        final v = part.mesh!.positions;
        for (var i = 0; i < v.length; i += 3) {
          final x = v[i], z = v[i + 2];
          if (x < rx0 - 2 || x > rx1 + 2 || z < rz0 - 2 || z > rz1 + 2) {
            continue;
          }
          // (Not the land's own edge, its sides.)
          if (x.abs() > area.widthM / 2 - 0.01 ||
              z.abs() > area.depthM / 2 - 0.01) {
            continue;
          }
          // (At the terrain's own points: in between, where a building's
          // ground begins, it is cut from the triangle there.)
          double off(double c) =>
              (c -
                      (c / RoomTerrain.spacing).roundToDouble() *
                          RoomTerrain.spacing)
                  .abs();
          final onGrid =
              off(x + area.widthM / 2) < 1e-3 &&
              off(z + area.depthM / 2) < 1e-3;
          if (!onGrid) continue;
          expect(
            v[i + 1],
            closeTo(groundHeight(area, x, z), 0.02),
            reason: '${b.id} land at ($x, $z)',
          );
        }
      }
      final near = [
        for (final t in tris)
          if ([t[0], t[3], t[6]].reduce(math.max) > rx0 - 2 &&
              [t[0], t[3], t[6]].reduce(math.min) < rx1 + 2 &&
              [t[2], t[5], t[8]].reduce(math.max) > rz0 - 2 &&
              [t[2], t[5], t[8]].reduce(math.min) < rz1 + 2)
            t,
      ];
      bool covered(double x, double z) {
        for (final t in near) {
          double side(int a, int c) =>
              (t[c * 3] - t[a * 3]) * (z - t[a * 3 + 2]) -
              (t[c * 3 + 2] - t[a * 3 + 2]) * (x - t[a * 3]);
          final s0 = side(0, 1), s1 = side(1, 2), s2 = side(2, 0);
          if ((s0 >= -1e-9 && s1 >= -1e-9 && s2 >= -1e-9) ||
              (s0 <= 1e-9 && s1 <= 1e-9 && s2 <= 1e-9)) {
            return true;
          }
        }
        return false;
      }

      final hw = area.widthM / 2 - 0.05, hd = area.depthM / 2 - 0.05;
      for (var x = math.max(-hw, rx0 - 1.5); x <= rx1 + 1.5; x += 0.15) {
        for (var z = math.max(-hd, rz0 - 1.5); z <= rz1 + 1.5; z += 0.15) {
          if (x > hw || z > hd) continue;
          expect(covered(x, z), isTrue, reason: '${b.id} hole at ($x, $z)');
        }
      }
    }
    // A terraced row: each house's ground reaches down to the next one's
    // floor (the step between them closed, with the houses hidden).
    for (final b in area.buildings.where((b) => b.units > 1)) {
      final floors = [
        for (final pc in buildingPieces(b))
          _node(m, 'building_${pc.body.id}').position.y,
      ];
      final pieces = buildingPieces(b);
      for (var k = 0; k < pieces.length; k++) {
        final id = pieces[k].body.id;
        final g = _node(m, '${id}_ground');
        final low = [
          for (var i = 1; i < g.mesh!.positions.length; i += 3)
            g.mesh!.positions[i],
        ].reduce(math.min);
        final next = [
          if (k > 0) floors[k - 1],
          if (k + 1 < floors.length) floors[k + 1],
        ].reduce(math.min);
        if (next < floors[k]) {
          expect(floors[k] + low, lessThan(next + 0.05), reason: id);
        }
      }
    }
  });

  test('beside a half-dome, level with its flat back, is not near it', () {
    final d = _area.copyWith(
      buildings: [
        BuildingType.house
            .make('half', 90, 90)
            .copyWith(form: BuildingForm.halfDome, width: 12, depth: 12),
      ],
    );
    final b = d.buildings.single;
    final (x0, z0, x1, _) = buildingRect(d, b);
    // (Just behind the wall: as far as it is; 10 m to its side: that.)
    expect(buildingInside(d, b, (x0 + x1) / 2, z0 - 1), closeTo(-1.3, 1e-6));
    expect(buildingInside(d, b, x1 + 10, z0), lessThan(-10));
    expect(buildingInside(d, b, x0 - 10, z0), lessThan(-10));
  });

  test('a walled compound across a ridge: its gate meets level ground', () {
    // (A ridge down the area, the gate on its crest, looking along it.)
    final (nx, nz) = RoomTerrain.pointsFor(_area.width, _area.depth);
    final h = Float32List(nx * nz);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        final x = i / (nx - 1) * _area.widthM - _area.widthM / 2;
        h[j * nx + i] = 20 - x.abs() * 0.5 - j * 0.15;
      }
    }
    for (final facing in BuildingFacing.values) {
      final fort = BuildingType.fort
          .make('fort', 80, 80)
          .copyWith(facing: facing);
      final area = _area.copyWith(
        terrain: () => RoomTerrain(nx: nx, nz: nz, heights: h),
        buildings: [fort],
      );
      final m = buildRoomModel(area);
      final base = (_node(m, 'building_fort').extras['base']! as num)
          .toDouble();
      final o = buildingDoors(fort).single;
      for (final out in [0.3, 0.8, 1.2]) {
        for (final dx in [-o.width / 2, 0.0, o.width / 2]) {
          final (x, _, z) = buildingToRoom(area, fort, base, dx, 0, o.z + out);
          expect(
            groundHeight(area, x, z),
            closeTo(base, 0.06),
            reason: '${facing.name} ($dx, $out)',
          );
        }
      }
      // The rest of its wall is never banked up: the land falls away
      // under it, to its footing (its side walls, down the ridge).
      if (facing == BuildingFacing.front || facing == BuildingFacing.back) {
        final (x0, z0, _, z1) = buildingRect(area, fort);
        expect(
          groundHeight(area, x0 - 0.5, (z0 + z1) / 2),
          lessThan(base - 1),
          reason: facing.name,
        );
      }
    }
  });

  test('in the .glb: every type, its pieces, doors and slots', () async {
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    expect(RoomDesign.fromJson((j['extras']! as Map)['design']), d);
    final nodes = {for (final n in j['nodes']! as List) (n as Map)['name']: n};
    for (final b in d.buildings) {
      final root = nodes['building_${b.id}']!;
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
