// The open sea (water.dart's WaterKind.sea, sea_build.dart): it comes in
// from the sides asked for or fills the land's own coast, goes on past
// the area's edge at the same height, in the same material and shade, out
// to a horizon, meets the other sides' backdrop in a coast; saved in the
// design and read back from the exported .glb.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'sea_areas.dart';
import 'world_files.dart';

RoomPart? _part(RoomModel m, String name) =>
    m.root.all.where((p) => p.name == name).firstOrNull;

/// The surface of [m] at ([x], [z]) and its shade there (red, 0..255);
/// null: nothing of it there.
(double, double)? _on(Mesh m, double x, double z) {
  final p = m.positions, idx = m.indices;
  for (var k = 0; k < idx.length; k += 3) {
    final a = idx[k], b = idx[k + 1], c = idx[k + 2];
    final ax = p[a * 3], az = p[a * 3 + 2];
    final bx = p[b * 3] - ax, bz = p[b * 3 + 2] - az;
    final cx = p[c * 3] - ax, cz = p[c * 3 + 2] - az;
    final det = bx * cz - cx * bz;
    if (det.abs() < 1e-12) continue;
    final u = ((x - ax) * cz - cx * (z - az)) / det;
    final v = (bx * (z - az) - (x - ax) * bz) / det;
    if (u < -1e-6 || v < -1e-6 || u + v > 1 + 1e-6) continue;
    double mix(double i, double j, double l) => i + (j - i) * u + (l - i) * v;
    double red(int i) => ((m.colors![i] >> 16) & 255).toDouble();
    return (
      mix(p[a * 3 + 1], p[b * 3 + 1], p[c * 3 + 1]),
      mix(red(a), red(b), red(c)),
    );
  }
  return null;
}

void main() {
  test('saved and read back; one to an area; its limits', () {
    for (final make in seaAreas.values) {
      final d = make();
      expect(seaOf(d), isNotNull);
      final back = RoomDesign.fromJson(d.toJson())!;
      expect(back.waters, d.waters);
      expect(back.toJson(), d.toJson());
    }
    final d = smallBeach();
    final sea = d.waters.single;
    expect(
      repairRoom(
        d.copyWith(
          waters: [
            sea,
            sea.copyWith(id: 'other'),
          ],
        ),
      ).waters,
      [sea],
    );
    // (No farther in than the area goes; no side: no sea.)
    expect(
      repairRoom(
        d.copyWith(
          waters: [
            sea.copyWith(sides: {RoomWall.left: 900}),
          ],
        ),
      ).waters.single.sides,
      {RoomWall.left: d.widthM},
    );
    expect(sea.copyWith(sides: const {}).fitted, isNull);
  });

  test('comes in as far as asked, its bed dug, its land not under it', () {
    final d = smallBeach();
    final s = seaOf(d)!;
    final edge = d.depthM / 2, level = s.levels.single;
    for (var x = -15.0; x <= 15; x += 1) {
      expect(waterSurfaceAt(d, x, edge - 4), level);
      expect(groundHeight(d, x, edge - 1), lessThan(level - 1));
      expect(waterSurfaceAt(d, x, edge - 17), isNull);
      expect(groundHeight(d, x, edge - 17), greaterThan(level));
    }
  });

  test('fills the coast the land was sculpted with, at its own level, '
      'and leaves its bed as it was', () {
    final d = largeCoast();
    final hw = d.widthM / 2, t = d.terrain!;
    var wet = 0, dry = 0;
    for (var j = 1; j < t.nz - 1; j += 2) {
      for (var i = 1; i < t.nx - 1; i += 2) {
        final h = t.at(i, j);
        if (h.abs() < 0.3) continue;
        final v = waterSurfaceAt(d, i - hw, j - hw);
        expect(v, h < 0 ? 0 : isNull, reason: '($i, $j) at $h');
        h < 0 ? wet++ : dry++;
        if (h < -0.3) expect(groundHeight(d, i - hw, j - hw), closeTo(h, 0.02));
      }
    }
    expect(wet, greaterThan(500));
    expect(dry, greaterThan(500));
  });

  test('a lake that reaches its side: the sea lies at the lake\'s height', () {
    final d = lakeToSea();
    expect(
      seaOf(d)!.levels.single,
      waterShapesOf(d).firstWhere((s) => s.water.id == 'lake').levels.single,
    );
  });

  test('goes on past the edge without a step, a gap, a bank or a change of '
      'shade, facing up', () {
    for (final MapEntry(key: name, value: make) in seaAreas.entries) {
      final d = make();
      final m = buildRoomModel(d);
      final level = seaOf(d)!.levels.single;
      final out = _part(m, 'area_sea')!, far = _part(m, 'area_sea_far')!;
      final inner = [
        for (final p in m.root.all)
          if (p.name.startsWith('water_')) p,
      ];
      // (The same picture as its water in the area.)
      expect(out.material, inner.last.material, reason: name);
      expect(out.layer, inner.last.layer);
      final hw = d.widthM / 2, hd = d.depthM / 2;
      var met = 0;
      for (var x = -hw + 0.7; x < hw; x += 1.3) {
        (double, double)? a;
        for (final p in inner) {
          a ??= _on(p.mesh!, x, hd - 0.01);
        }
        if (a == null) continue;
        final b = _on(out.mesh!, x, hd + 0.01);
        expect(b, isNotNull, reason: '$name: a gap at $x');
        expect(b!.$1, closeTo(a.$1, 0.02), reason: '$name at $x');
        expect(b.$2, closeTo(a.$2, 16), reason: '$name: its shade at $x');
        met++;
      }
      if (name != 'cliffs' && name != 'island') {
        expect(met, greaterThan(10), reason: name);
      }
      // (All of it level, facing up.)
      for (final p in [out.mesh!]) {
        for (var k = 0; k < p.indices.length; k += 3) {
          final v = [
            for (var i = 0; i < 3; i++)
              Vector3(
                p.positions[p.indices[k + i] * 3],
                p.positions[p.indices[k + i] * 3 + 1],
                p.positions[p.indices[k + i] * 3 + 2],
              ),
          ];
          for (final c in v) {
            expect(c.y, closeTo(level, 0.031));
          }
          expect((v[1] - v[0]).cross(v[2] - v[0]).y, greaterThan(0));
        }
      }
      // (No bank of the area's edge standing in the water.)
      final edge = _part(m, 'terrain_edge')!.mesh!;
      for (var k = 0; k < edge.indices.length; k++) {
        final i = edge.indices[k];
        final x = edge.positions[i * 3], z = edge.positions[i * 3 + 2];
        if (z > hd - 0.01 && x.abs() < hw - 0.01) {
          expect(edge.positions[i * 3 + 1], greaterThan(level - 0.06));
        }
      }
      // (On to the horizon in front, out of the middle of that side.)
      // (Past the foot of a cliff's own slope.)
      for (final t in [12.0, 60.0, 300.0, 900.0]) {
        final on = _on(out.mesh!, 0.3, hd + t) ?? _on(far.mesh!, 0.3, hd + t);
        expect(on, isNotNull, reason: '$name: no sea $t m out');
      }
    }
  });

  test('the backdrop stands on the other sides only, whole and running '
      'down to the coast', () {
    for (final (d, sides) in [
      (smallBeach(), [RoomWall.front]),
      (largeCoast(), [RoomWall.front, RoomWall.right]),
      (lakeToSea(), [RoomWall.front]),
    ]) {
      final p = _part(buildRoomModel(d), 'area_backdrop')!.mesh!;
      var land = 0;
      for (var i = 0; i < p.vertexCount; i++) {
        final x = p.positions[i * 3], z = p.positions[i * 3 + 2];
        // (Out from the middle of a side of the sea: none.)
        if (sides.contains(RoomWall.front) && x.abs() < z) {
          fail('${d.name}: a backdrop out at sea ($x, $z)');
        }
        if (sides.contains(RoomWall.right) && z.abs() < x) {
          fail('${d.name}: a backdrop out at sea ($x, $z)');
        }
        if (z < 0) land++;
      }
      expect(land, greaterThan(100), reason: d.name);
    }
    // (The sea all round: none of it left.)
    final all = _part(buildRoomModel(cliffs(all: true)), 'area_backdrop');
    expect(all!.mesh!.triangleCount, 0);
  });

  test('light: a few hundred triangles; the same mesh at every time of '
      'day', () {
    for (final MapEntry(key: name, value: make) in seaAreas.entries) {
      final d = make();
      final plain = d.copyWith(
        waters: [
          for (final w in d.waters)
            w.kind == WaterKind.sea ? w.copyWith(far: const {}) : w,
        ],
      );
      final m = buildRoomModel(plain);
      var n = 0;
      for (final p in m.root.all) {
        if (p.name.startsWith('area_sea')) n += p.mesh!.triangleCount;
      }
      expect(n, lessThan(1000), reason: '$name: $n');
      final day = buildRoomModel(withTimeOfDay(d, DayTime.day));
      final night = buildRoomModel(withTimeOfDay(d, DayTime.night));
      for (final part in ['area_sea', 'area_sea_far', 'area_backdrop']) {
        final a = _part(day, part)!.mesh!, b = _part(night, part)!.mesh!;
        expect(a.positions, b.positions, reason: '$name $part');
        expect(a.indices, b.indices, reason: '$name $part');
      }
      expect(
        _part(day, 'area_sea_far')!.mesh!.colors,
        isNot(_part(night, 'area_sea_far')!.mesh!.colors),
      );
    }
  });

  test('an area without a sea has none of it', () {
    final d = smallBeach().copyWith(waters: const []);
    final m = buildRoomModel(d);
    expect(m.root.all.any((p) => p.name.startsWith('area_sea')), isFalse);
    expect((glbJson(exportRoomGlb(d))['extras']! as Map)['sea'], isNull);
    expect(areaSeaRadius(d), 0);
  });

  test('in the .glb: its nodes, level and sides as a game reads them', () {
    for (final MapEntry(key: name, value: make) in seaAreas.entries) {
      final d = make();
      final j = glbJson(exportRoomGlb(d));
      final nodes = (j['nodes']! as List).cast<Map>();
      Map node(String n) => nodes.firstWhere((x) => x['name'] == n);
      final x = j['extras']! as Map, sea = x['sea'] as Map;
      final s = seaOf(d)!;
      expect(sea['level'], closeTo(s.levels.single, 1e-3));
      expect(sea['sides'], [for (final w in s.water.sides.keys) w.name]);
      expect(sea['far'], [for (final f in s.water.far) f.name]);
      expect((sea['radius'] as num), greaterThan(900));
      expect((sea['fog'] as Map)['far'], greaterThan(sea['radius'] as num));
      expect(sea['nodes'], containsAll(['area_sea', 'area_sea_far']));
      final reach = sea['radius'] as num;
      for (final n in (sea['nodes'] as List).cast<String>()) {
        expect(node(n).containsKey('mesh'), isTrue, reason: '$name $n');
        expect((node(n)['extras'] as Map)['of'], 'water_${s.water.id}');
      }
      // (Its farthest corner as far as the file says, no farther.)
      final mesh = (j['meshes']! as List)[node('area_sea_far')['mesh'] as int];
      final at = ((mesh as Map)['primitives'] as List).first as Map;
      final acc =
          (j['accessors']! as List)[(at['attributes'] as Map)['POSITION']
                  as int]
              as Map;
      final far = [
        for (final v in [...acc['min'] as List, ...acc['max'] as List])
          (v as num).abs().toDouble(),
      ].reduce(math.max);
      expect(far, lessThanOrEqualTo(reach + 45));
      expect(far, greaterThan(reach * 0.9));
      expect((node('area_sea_far')['extras'] as Map)['layer'], -3);
      expect([
        for (final w in x['waters'] as List) (w as Map)['node'],
      ], contains('water_${s.water.id}'));
      expect(RoomDesign.fromJson(x['design'])!.waters, d.waters);
    }
  });

  test('a world has it once, in a file of its own, and its water in the '
      'tiles, all as the whole area has it', () {
    final d = coast(520);
    expect(d.limits.big, isTrue);
    final world = WorldFiles(d);
    final whole = buildRoomModel(d);
    final entry = world.map['sea']! as Map;
    expect(entry['file'], 'sea.glb');
    final file = world.files['sea.glb']!;
    final said =
        (jsonOf(file)['extras'] ?? (jsonOf(file)['asset']! as Map)['extras'])
            as Map?;
    final sea = (said!['sea']! as Map).cast<String, Object?>();
    expect(sea, seaGameData(d, whole.root));
    expect(sea['nodes'], contains('area_sea_far'));
    // (Every piece past the edge: whole, and in no tile.)
    final past = {for (final m in readMeshes(file)) m.top: m.triangles};
    expect(past, {
      for (final p in whole.root.children)
        if (p.name.startsWith('area_sea')) p.name: p.mesh!.indices.length ~/ 3,
    });
    var water = 0.0;
    for (final t in world.tiles) {
      final id = t['id']! as String;
      expect(world.nodeNames(id).where((n) => n.startsWith('area_')), isEmpty);
      for (final m in world.meshes(id)) {
        if (m.top == 'water_sea') water += m.area;
      }
    }
    final own = whole.root.children.firstWhere((p) => p.name == 'water_sea');
    final pos = own.mesh!.positions, ix = own.mesh!.indices;
    var area = 0.0;
    for (var t = 0; t < ix.length; t += 3) {
      final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
      area +=
          ((pos[b + 2] - pos[a + 2]) * (pos[c] - pos[a]) -
                  (pos[b] - pos[a]) * (pos[c + 2] - pos[a + 2]))
              .abs() /
          2;
    }
    expect(area, greaterThan(5000));
    expect(water, closeTo(area, area * 1e-3));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
