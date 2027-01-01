// Murals and paint on mountain roads' walls (road_mural.dart), measured on
// the exported .glb read back and on a world's tiles: each lies just off
// its wall round bends and up climbs, reads left to right for who sees it,
// has nothing of the wall before it, and is as its road's data says.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/mural_texture.dart';
import 'package:engine3d/engine3d.dart' show Vector3;

import 'world_files.dart';

const _g = RoomDesign(
  name: 'Murals',
  width: 360,
  depth: 360,
  floor: 'phGrass',
  outdoor: true,
);

RoomDesign _area(List<RoadPiece> pieces, List<RoadMural> murals) => _g.copyWith(
  terrain: () => RoomTerrain.flat(_g),
  streets: [
    RoomStreet(
      id: 'm',
      points: const [(180, 60)],
      walk: 0,
      crossings: false,
      edges: true,
      pieces: pieces,
      murals: murals,
    ).withLanes(forward: 1, backward: 1, lane: 3.75),
  ],
);

const _wall = HillFace.wall;

/// Outside a hairpin, a climbing straight, and a wall under the road.
RoomDesign _hairpin(List<RoadMural> murals, {int? paint}) {
  final h = RoadHill(
    up: _wall,
    side: HillSide.left,
    high: 8,
    wallColour: paint,
  );
  return _area([
    RoadPiece(length: 40, rise: 3, hill: h),
    RoadPiece(
      kind: RoadPieceKind.curve,
      radius: 17,
      angle: 180,
      rise: 3,
      bank: 8,
      hill: h,
    ),
    RoadPiece(length: 40, rise: 3, hill: h),
  ], murals);
}

RoomDesign _leg(List<RoadMural> murals, {int? paint}) => _area([
  RoadPiece(
    length: 90,
    rise: 7,
    hill: RoadHill(up: _wall, side: HillSide.right, high: 7, wallColour: paint),
  ),
], murals);

RoomDesign _step(List<RoadMural> murals, {int? paint}) {
  final h = RoadHill(down: _wall, wallColour: paint);
  return _area([
    RoadPiece(length: 40, rise: 7, hill: h),
    RoadPiece(length: 60, hill: h),
    RoadPiece(length: 40, rise: -7, hill: h),
  ], murals);
}

final _cases = {
  'outside a hairpin': _hairpin(const [
    RoadMural(44, 60, right: false, high: 5.5, art: MuralArt.sk8),
    RoadMural(62, 80, right: false, high: 5, art: MuralArt.cats),
  ]),
  'a climbing straight': _leg(const [
    RoadMural(10, 30, high: 5, art: MuralArt.skater),
    RoadMural(40, 52, high: 3, up: 1.5, art: MuralArt.bolts),
    // (Higher than the wall: cut off under its coping.)
    RoadMural(60, 80, high: 12, up: 0),
  ]),
  'under a road, both sides': _step(const [
    RoadMural(42, 58, high: 5, art: MuralArt.bam),
    RoadMural(62, 80, right: false, high: 5, art: MuralArt.stars),
    // (Over the climb, where the wall gets lower.)
    RoadMural(20, 40, high: 6, art: MuralArt.flames),
  ]),
};

List<Map> _murals(Uint8List glb) {
  final extras = jsonOf(glb)['extras']! as Map;
  return [
    for (final r in (extras['roads'] as List).cast<Map>())
      ...((r['murals'] as List?) ?? const []).cast<Map>(),
  ];
}

Vector3 _v(Float32List l, int i) =>
    Vector3(l[i * 3], l[i * 3 + 1], l[i * 3 + 2]);

/// How far along [way] from [p] the first face of [meshes] is (null: none
/// within [most]).
double? _hit(List<ReadMesh> meshes, Vector3 p, Vector3 way, double most) {
  double? best;
  for (final m in meshes) {
    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      final a = _v(m.positions, m.indices[t]);
      if ((a - p).length > 40) continue;
      final e = _v(m.positions, m.indices[t + 1]) - a;
      final f = _v(m.positions, m.indices[t + 2]) - a;
      final h = way.cross(f), det = e.dot(h);
      if (det.abs() < 1e-9) continue;
      final s = (p - a) / det, u = s.dot(h);
      if (u < -1e-4 || u > 1.0001) continue;
      final q = s.cross(e), v = way.dot(q);
      if (v < -1e-4 || u + v > 1.0001) continue;
      final d = f.dot(q);
      if (d < 0 || d > most) continue;
      if (best == null || d < best) best = d;
    }
  }
  return best;
}

void main() {
  test('saved with the design; a street with none saves as it did', () {
    const m = RoadMural(
      10,
      25,
      right: false,
      high: 5,
      up: 1,
      art: MuralArt.flames,
      colours: MuralColours.acid,
      back: 0xFF112233,
    );
    final d = _hairpin([m, const RoadMural(40, 60)], paint: 0xFF3E8C94);
    final back = RoomDesign.fromJson(
      (jsonDecode(jsonEncode(d.toJson())) as Map).cast<String, Object?>(),
    )!;
    expect(back.streets.single.murals, d.streets.single.murals);
    expect(back.streets.single, d.streets.single);
    expect(back.streets.single.pieces.first.hill!.wallColour, 0xFF3E8C94);
    final bare = _hairpin(const []).streets.single;
    expect(bare.toJson().containsKey('murals'), isFalse);
    expect(
      (bare.pieces.first.toJson()['hill']! as Map).containsKey('wallColour'),
      isFalse,
    );
    expect(RoadMural.fromJson({'from': 0, 'to': 9, 'art': 'nope'}), isNull);
  });

  for (final MapEntry(key: what, value: d) in _cases.entries) {
    test('$what: on its wall, the right way round, nothing before it', () {
      final glb = exportRoomGlb(d);
      final json = jsonOf(glb);
      final meshes = readMeshes(glb);
      final walls = [
        for (final m in meshes)
          if (m.top.startsWith('street_hill_') &&
              m.material == 'tex:np_concrete')
            m,
      ];
      expect(walls, isNotEmpty);
      final said = _murals(glb), asked = d.streets.single.murals;
      expect(said, hasLength(asked.length));
      for (final (k, q) in said.indexed) {
        final m = meshes.singleWhere((m) => m.node == q['node']);
        expect(q['art'], asked[k].art.name);
        expect(q['texture'], m.material);
        final uphill = q['where'] == 'uphill';
        final material = (json['materials']! as List).cast<Map>().singleWhere(
          (o) => o['name'] == m.material,
        );
        expect(material['alphaMode'], 'MASK');
        // (Or the wall shows through it from afar in the PS1 look.)
        final node = (json['nodes']! as List).cast<Map>().singleWhere(
          (n) => n['name'] == q['node'],
        );
        expect((node['extras'] as Map)['depthBias'], greaterThanOrEqualTo(0.4));
        var seen = 0;
        var u0 = 1.0, u1 = 0.0, v0 = 1.0, v1 = 0.0;
        for (var t = 0; t + 2 < m.indices.length; t += 3) {
          final ix = [for (var c = 0; c < 3; c++) m.indices[t + c]];
          final p = [for (final i in ix) _v(m.positions, i)];
          // (As it is wound: the side that is drawn.)
          final n = (p[1] - p[0]).cross(p[2] - p[0]);
          expect(n.length, greaterThan(0));
          n.normalize();
          final mid = (p[0] + p[1] + p[2]) / 3;
          final off = _hit(walls, mid, -n, 0.5);
          expect(off, isNotNull, reason: '$what $k: no wall behind $mid');
          expect(off, inInclusiveRange(0.015, 0.07), reason: '$what $k');
          expect(
            _hit(walls, mid, n, 1),
            isNull,
            reason: '$what $k: the wall is before it at $mid',
          );
          // (To the right for who looks at it, the picture goes on; down
          // the wall, down.)
          final right = Vector3(0, 1, 0).cross(n)..normalize();
          for (var c = 0; c < 3; c++) {
            final a = ix[c], b = ix[(c + 1) % 3];
            final way = _v(m.positions, b) - _v(m.positions, a);
            final du = m.uvs[b * 2] - m.uvs[a * 2];
            final dv = m.uvs[b * 2 + 1] - m.uvs[a * 2 + 1];
            if (way.dot(right).abs() > 0.3) {
              expect(du * way.dot(right), greaterThan(0), reason: '$what $k');
            }
            if (du.abs() < 1e-6) expect(dv * way.y, lessThan(0));
            u0 = math.min(u0, m.uvs[a * 2]);
            u1 = math.max(u1, m.uvs[a * 2]);
            v0 = math.min(v0, m.uvs[a * 2 + 1]);
            v1 = math.max(v1, m.uvs[a * 2 + 1]);
          }
          seen++;
        }
        expect(seen, greaterThan(3));
        // The whole picture, right along; cut only where the wall ends.
        expect(u0, closeTo(0, 0.02));
        expect(u1, closeTo(1, 0.02));
        expect(uphill ? v1 : v0, closeTo(uphill ? 1 : 0, 1e-3));
        final high = asked[k].high, long = q['long'] as num;
        expect(m.area, lessThan(high * long * 1.03));
        // (Not squashed: its texels are as wide as they are high.)
        final [w, h] = (q['textureSize'] as List).cast<int>();
        expect(w / h, closeTo(long / high, long / high * 0.06));
        expect(math.max(w, h), lessThanOrEqualTo(640));
      }
    });
  }

  test('where there is no wall there is no mural', () {
    final d = _hairpin(const [RoadMural(44, 60)]);
    final glb = exportRoomGlb(d);
    expect(_murals(glb), isEmpty);
    expect(
      readMeshes(glb).where((m) => m.node.startsWith('street_mural_')),
      isEmpty,
    );
  });

  test('every picture in every colours: painted, and each its own', () {
    final seen = <String>{};
    for (final a in MuralArt.values) {
      for (final c in MuralColours.values) {
        final t = muralTexture('mural_${a.name}_${c.name}_wall_320x160')!;
        final px = t.pixels;
        final painted = px.where((p) => p >>> 24 == 255).length;
        expect(painted, greaterThan(px.length * 0.1), reason: '$a $c');
        expect(px.every((p) => p >>> 24 == 0 || p >>> 24 == 255), isTrue);
        expect(seen.add('${Object.hashAll(px)}'), isTrue, reason: '$a $c');
        // (With a coat behind it the wall shows only at its rolled edges
        // and where the paint has chipped.)
        final b = muralTexture('mural_${a.name}_${c.name}_3e8c94_320x160')!;
        final bare = b.pixels.where((p) => p >>> 24 == 0).length;
        expect(bare, lessThan(320 * 160 * 0.08), reason: '$a $c');
      }
    }
  });

  test('the wall\'s paint changes the wall and nothing else', () {
    final bare = readMeshes(exportRoomGlb(_leg(const [])));
    final teal = readMeshes(exportRoomGlb(_leg(const [], paint: 0xFF3E8C94)));
    expect(teal.length, bare.length);
    var changed = 0;
    for (final (i, m) in bare.indexed) {
      final o = teal[i];
      expect(o.node, m.node);
      expect(o.positions, m.positions);
      if (o.colours.toString() == m.colours.toString()) continue;
      changed++;
      expect(m.top, startsWith('street_hill_'));
      expect(m.material, 'tex:np_concrete');
    }
    expect(changed, greaterThan(3));
  });

  test('in the realistic look it is there too', () {
    final d = _cases['outside a hairpin']!;
    final glb = exportRoomGlb(d.copyWith(style: RoomStyle.realistic));
    for (final q in _murals(glb)) {
      final m = readMeshes(glb).singleWhere((m) => m.node == q['node']);
      expect(m.material, startsWith('tex:rp_mural_'));
      expect(q['texture'], m.material);
      expect(m.triangles, greaterThan(10));
    }
  });

  test('at night it is darker, as its wall is', () {
    double light(DayTime t, bool Function(ReadMesh) of) {
      var sum = 0.0, n = 0;
      final d = withTimeOfDay(_cases['outside a hairpin']!, t);
      for (final m in readMeshes(exportRoomGlb(d))) {
        if (!of(m)) continue;
        for (var i = 0; i < m.colours.length; i += 4) {
          sum += m.colours[i] + m.colours[i + 1] + m.colours[i + 2];
          n++;
        }
      }
      return sum / n;
    }

    for (final of in <bool Function(ReadMesh)>[
      (m) => m.node.startsWith('street_mural_'),
      (m) =>
          m.top.startsWith('street_hill_') && m.material == 'tex:np_concrete',
    ]) {
      expect(light(DayTime.night, of), lessThan(light(DayTime.day, of) * 0.7));
    }
  });

  test('a world\'s tiles have them whole, and their far versions too', () {
    final d = _cases['outside a hairpin']!;
    final whole = {
      for (final m in readMeshes(exportRoomGlb(d)))
        if (m.node.startsWith('street_mural_')) m.node: m.area,
    };
    expect(whole, hasLength(2));
    for (final merge in const [false, true]) {
      final w = WorldFiles(d, tileSize: 48, times: const [], merge: merge);
      final bare = WorldFiles(
        _hairpin(const []),
        tileSize: 48,
        times: const [],
        merge: merge,
      );
      final parts = <String, double>{};
      var far = 0;
      for (final t in w.tiles) {
        final id = t['id']! as String;
        var here = 0;
        for (final m in w.meshes(id)) {
          if (!m.material.contains('mural_')) continue;
          here++;
          parts[m.material] = (parts[m.material] ?? 0) + m.area;
          final mat = (jsonOf(w.glb(id))['materials']! as List)
              .cast<Map>()
              .singleWhere((o) => o['name'] == m.material);
          expect(mat['alphaMode'], 'MASK');
        }
        int faces(WorldFiles f) =>
            readMeshes(f.files['tiles/$id.far.glb']!)
                .fold(0, (n, m) => n + m.triangles);
        final more = faces(w) - faces(bare);
        if (here > 0) expect(more, greaterThan(0), reason: 'far tile $id');
        // (A wall with a mural is there in full, its bare stretches too.)
        if (!merge) {
          for (final m in w.meshes(id)) {
            if (!m.top.startsWith('street_hill_')) continue;
            final nodes = (jsonOf(w.glb(id))['nodes']! as List).cast<Map>();
            final n = nodes.firstWhere((n) => n['name'] == m.top);
            expect((n['extras']! as Map)['painted'], isTrue);
          }
        }
        expect(more, inInclusiveRange(0, 400));
        far += more;
      }
      expect(far, greaterThan(20));
      expect(parts, hasLength(2));
      expect(
        parts.values.reduce((a, b) => a + b),
        closeTo(whole.values.reduce((a, b) => a + b), 0.5),
      );
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('a wall costs little: its pictures stay small', () {
    for (final (what, d, bare) in [
      ('hairpin', _cases['outside a hairpin']!, _hairpin(const [])),
      ('leg', _cases['a climbing straight']!, _leg(const [])),
      ('step', _cases['under a road, both sides']!, _step(const [])),
    ]) {
      final n = d.streets.single.murals.length;
      final more = exportRoomGlb(d).length - exportRoomGlb(bare).length;
      // ignore: avoid_print
      print('$what: $n murals, ${(more / 1024).toStringAsFixed(1)} KB');
      expect(more / n, lessThan(60 * 1024));
    }
  });
}
