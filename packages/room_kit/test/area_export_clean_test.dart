// What the racing game found in the areas' exports (the game's
// EXPORT_ISSUES.md), checked in the .glb read back: no triangle without
// area in any mesh; the road whole under its painted lines once the
// paint (`inRoad`) is taken with the surface; two streets' asphalts
// parting along the line between them, not square by square; guardrails
// (the Track kit's and the streets') meeting corner to corner on curves,
// their steel tile running on along them, fine; chevron boards pointing
// the way the curve goes.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// One node's mesh in room space, as the file has it.
class _M {
  _M(this.name, this.extras, this.p, this.n, this.uv, this.c, this.ix);
  final String name;
  final Map extras;
  final List<Vector3> p, n;
  final List<(double, double)> uv;
  final List<int> c;
  final List<int> ix;
}

final _cache = <RoomDesign, List<_M>>{};

Future<List<_M>> _meshes(RoomDesign d) async {
  if (_cache[d] case final m?) return m;
  final glb = exportRoomGlb(d, look: FacetLook.clean);
  final extras = <String, Map>{
    for (final n in (glbJson(glb)['nodes']! as List).cast<Map>())
      n['name'] as String: (n['extras'] as Map?) ?? const {},
  };
  final root = (await loadGltfModel(glb, name: d.name)).node;
  final out = <_M>[];
  root.visit(Matrix4.identity(), (node, world) {
    final m = node.mesh;
    if (m == null || m.indices.isEmpty) return;
    final rot = world.getRotation();
    final count = m.positions.length ~/ 3;
    out.add(
      _M(
        node.name,
        extras[node.name] ?? const {},
        [
          for (var v = 0; v < count; v++)
            world.transform3(
              Vector3(
                m.positions[v * 3],
                m.positions[v * 3 + 1],
                m.positions[v * 3 + 2],
              ),
            ),
        ],
        [
          for (var v = 0; v < count; v++)
            rot.transformed(
              Vector3(
                m.normals[v * 3],
                m.normals[v * 3 + 1],
                m.normals[v * 3 + 2],
              ),
            ),
        ],
        [for (var v = 0; v < count; v++) (m.uvs[v * 2], m.uvs[v * 2 + 1])],
        [for (var v = 0; v < count; v++) m.colors?[v] ?? 0xFFFFFFFF],
        m.indices,
      ),
    );
  });
  return _cache[d] = out;
}

/// The triangles of [ms] lying over each 1 m square (x, z), for finding
/// what covers a point.
class _Cover {
  _Cover(this.ms) {
    for (final (mi, m) in ms.indexed) {
      for (var t = 0; t < m.ix.length; t += 3) {
        final a = m.p[m.ix[t]], b = m.p[m.ix[t + 1]], c = m.p[m.ix[t + 2]];
        final x0 = [a.x, b.x, c.x].reduce(math.min).floor();
        final x1 = [a.x, b.x, c.x].reduce(math.max).floor();
        final z0 = [a.z, b.z, c.z].reduce(math.min).floor();
        final z1 = [a.z, b.z, c.z].reduce(math.max).floor();
        for (var x = x0; x <= x1; x++) {
          for (var z = z0; z <= z1; z++) {
            (_bins[(x, z)] ??= []).add((mi, t));
          }
        }
      }
    }
  }
  final List<_M> ms;
  final _bins = <(int, int), List<(int, int)>>{};

  /// What covers ([x], [z]) seen from above: each (mesh, how far inside
  /// the triangle the point is: its least barycentric weight).
  List<(_M, double)> at(double x, double z) {
    final out = <(_M, double)>[];
    for (final (int mi, int t) in _bins[(x.floor(), z.floor())] ?? const []) {
      final m = ms[mi];
      final a = m.p[m.ix[t]], b = m.p[m.ix[t + 1]], c = m.p[m.ix[t + 2]];
      final det = (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z);
      if (det.abs() < 1e-12) continue;
      final u = ((x - a.x) * (c.z - a.z) - (c.x - a.x) * (z - a.z)) / det;
      final v = ((b.x - a.x) * (z - a.z) - (x - a.x) * (b.z - a.z)) / det;
      final w = math.min(math.min(u, v), 1 - u - v);
      if (w >= -1e-9) out.add((m, w));
    }
    return out;
  }
}

/// The road on the land: the surface's asphalt and the painted lines laid
/// in it (not the bridges' decks).
bool _landRoad(_M m) =>
    m.name == 'street_ground_phAsphalt' ||
    m.name == 'street_ground_phAsphaltGrey' ||
    m.name.startsWith('street_street_paint_');

void main() {
  final areas = {
    'town_streets': townStreetsSample,
    'interchange': interchangeSample,
    'road_network': roadSample,
    'track_circuit': trackSample,
    'cedar_pass': forestSample,
    'the_works': industrialSample,
  };

  // A track with a curve each way, chevrons on both (or none: its
  // barrier mesh is then the guardrails alone).
  RoomDesign twoWaysTrack({bool chevrons = true}) {
    final d = RoomDesign(
      name: 'Two ways',
      width: 140,
      depth: 140,
      floor: 'phGrass',
      outdoor: true,
    );
    return d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      tracks: [
        RoomTrack(
          id: 'twoWays',
          x: 40,
          z: 20,
          closed: false,
          gantry: false,
          chevrons: chevrons,
          pieces: const [
            TrackPiece(length: 12),
            TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: 90),
            TrackPiece(length: 8),
            TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: -90),
            TrackPiece(length: 12),
          ],
        ),
      ],
    );
  }

  final twoWays = twoWaysTrack();
  final railsOnly = twoWaysTrack(chevrons: false);

  test('no triangle without area in any mesh of the areas', () async {
    for (final e in {...areas, 'two_ways': twoWays}.entries) {
      var none = 0, all = 0;
      final where = <String>{};
      for (final m in await _meshes(e.value)) {
        for (var t = 0; t < m.ix.length; t += 3) {
          final a = m.p[m.ix[t]], b = m.p[m.ix[t + 1]], c = m.p[m.ix[t + 2]];
          all++;
          if ((b - a).cross(c - a).length / 2 < noAreaM2) {
            none++;
            where.add(m.name);
          }
        }
      }
      expect(none, 0, reason: '${e.key}: $none of $all in $where');
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the road is whole: its surface and the lines laid in it, once '
      'over each point; each street its own asphalt to the line between '
      'them', () async {
    for (final e in {
      'town_streets': townStreetsSample,
      'interchange': interchangeSample,
      'road_network': roadSample,
    }.entries) {
      final d = e.value;
      final ms = await _meshes(d);
      // (Painted lines say they are laid in the road.)
      final paint = ms.where((m) => m.extras['street'] == 'paint').toList();
      expect(paint, isNotEmpty, reason: e.key);
      for (final m in paint) {
        if (m.name.startsWith('street_street_paint')) {
          expect(m.extras['inRoad'], isTrue, reason: m.name);
        }
      }
      final cover = _Cover(ms.where(_landRoad).toList());
      final net = streetNetOf(d);
      final hw = d.widthM / 2, hd = d.depthM / 2;
      var checked = 0, styled = 0;
      final holes = <String>[], twice = <String>[], wrong = <String>[];
      for (var x = -hw + 0.31; x < hw - 0.3; x += 0.37) {
        for (var z = -hd + 0.29; z < hd - 0.3; z += 0.37) {
          // (Clear of its edge: a join's rounded corner is laid in straight
          // pieces a square long, a hair inside the true curve.)
          if (net.road(x, z) > -0.15) continue;
          final over = cover.at(x, z);
          checked++;
          if (over.isEmpty) {
            holes.add('(${x.toStringAsFixed(2)}, ${z.toStringAsFixed(2)})');
            continue;
          }
          final clear = over.every((o) => o.$2 > 1e-5);
          if (clear && over.length > 1) {
            twice.add('(${x.toStringAsFixed(2)}, ${z.toStringAsFixed(2)})');
          }
          // (The asphalt is the nearest street's, wherever that is
          // plain: the same street 10 cm round it.)
          final surface = over.first.$1;
          if (!surface.name.startsWith('street_ground_')) continue;
          final k = net.nearest(x, z);
          final style = net.streets[k].style;
          var sure = true;
          for (final (dx, dz) in const [
            (0.1, 0.0),
            (-0.1, 0.0),
            (0.0, 0.1),
            (0.0, -0.1),
          ]) {
            if (net.streets[net.nearest(x + dx, z + dz)].style != style) {
              sure = false;
            }
          }
          if (!sure) continue;
          styled++;
          final want = 'street_ground_${streetFinishes(style).$1}';
          if (surface.name != want) {
            wrong.add(
              '(${x.toStringAsFixed(2)}, ${z.toStringAsFixed(2)}) '
              '${surface.name}, $want',
            );
          }
        }
      }
      expect(checked, greaterThan(1000), reason: e.key);
      expect(styled, greaterThan(1000), reason: e.key);
      expect(holes, isEmpty, reason: '${e.key}: holes ${holes.take(8)}');
      expect(twice, isEmpty, reason: '${e.key}: twice ${twice.take(8)}');
      expect(wrong, isEmpty, reason: '${e.key}: ${wrong.take(8)}');
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  /// The guardrails' meshes in [d]: the Track kit's barriers and the
  /// streets' rails.
  Future<List<_M>> rails(RoomDesign d) async => [
    for (final m in await _meshes(d))
      if (m.name.startsWith('street_rails_') ||
          (m.name.startsWith('track_') && m.name.endsWith('barriers_tex_worn')))
        m,
  ];

  test('guardrails meet corner to corner on curves', () async {
    var found = 0;
    for (final d in [trackSample, townStreetsSample, twoWays]) {
      for (final m in await rails(d)) {
        found++;
        // (Corners a hair apart: a gap at a joint.)
        final bins = <(int, int, int), List<int>>{};
        (int, int, int) cell(Vector3 v) =>
            ((v.x * 50).floor(), (v.y * 50).floor(), (v.z * 50).floor());
        for (final (i, v) in m.p.indexed) {
          (bins[cell(v)] ??= []).add(i);
        }
        final near = <String>[];
        for (final (i, v) in m.p.indexed) {
          final (cx, cy, cz) = cell(v);
          for (var a = -1; a <= 1; a++) {
            for (var b = -1; b <= 1; b++) {
              for (var c = -1; c <= 1; c++) {
                for (final j in bins[(cx + a, cy + b, cz + c)] ?? const []) {
                  if (j <= i) continue;
                  // (Two lengths' faces turned a little to each other;
                  // not a box's corner by another box's, such as a
                  // marker post's band round it.)
                  final turned = m.n[i].dot(m.n[j]);
                  if (turned < 0.9 || turned > 0.99999) continue;
                  final dist = (m.p[j] - v).length;
                  if (dist > 1e-4 && dist < 0.01) near.add('$v ${m.p[j]}');
                }
              }
            }
          }
        }
        expect(near, isEmpty, reason: '${m.name}: ${near.take(4)}');
      }
    }
    expect(found, greaterThanOrEqualTo(3));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the steel tile runs on along a guardrail, a quarter metre a '
      'repeat', () async {
    var faces = 0;
    // (Guardrails alone in their meshes: the streets' and a track's
    // with no chevron boards.)
    for (final d in [townStreetsSample, railsOnly]) {
      for (final m in await rails(d)) {
        // Where two lengths meet (one point, facing nearly alike), the
        // picture carries on.
        final at = <String, List<int>>{};
        for (final (i, v) in m.p.indexed) {
          final k =
              '${(v.x * 1e4).round()},${(v.y * 1e4).round()},'
              '${(v.z * 1e4).round()}';
          (at[k] ??= []).add(i);
        }
        for (final same in at.values) {
          for (final i in same) {
            for (final j in same) {
              if (j <= i || m.n[i].dot(m.n[j]) < 0.85) continue;
              expect(m.uv[i].$1, closeTo(m.uv[j].$1, 1e-3), reason: m.name);
              expect(m.uv[i].$2, closeTo(m.uv[j].$2, 1e-3), reason: m.name);
            }
          }
        }
        // The beam's faces (level normals, a length long): 4 repeats a
        // metre along it.
        for (var t = 0; t < m.ix.length; t += 3) {
          final i = [m.ix[t], m.ix[t + 1], m.ix[t + 2]];
          if (m.n[i[0]].y.abs() > 0.5) continue;
          var lo = double.infinity, hi = -double.infinity;
          var ulo = double.infinity, uhi = -double.infinity;
          final dir = Vector3(m.n[i[0]].z, 0, -m.n[i[0]].x)..normalize();
          for (final v in i) {
            final s = m.p[v].dot(dir);
            lo = math.min(lo, s);
            hi = math.max(hi, s);
            ulo = math.min(ulo, m.uv[v].$1);
            uhi = math.max(uhi, m.uv[v].$1);
          }
          if (hi - lo < 0.3) continue;
          faces++;
          expect((uhi - ulo) / (hi - lo), closeTo(4, 0.5), reason: m.name);
        }
      }
    }
    expect(faces, greaterThan(50));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('chevron boards point the way their curve turns', () async {
    var boards = 0;
    final turns = <int>{};
    for (final d in [trackSample, twoWays]) {
      final ms = await _meshes(d);
      for (final l in trackLinesOf(d)) {
        final t = l.track;
        final mesh = ms.firstWhere(
          (m) => m.name == 'track_${t.id}_barriers_tex_worn',
        );
        for (final (i, (a, e)) in l.pieceSpans.indexed) {
          final p = t.pieces[i];
          if (p.kind != TrackPieceKind.curve) continue;
          final outRight = p.turn < 0;
          final count = math.max(2, ((e - a) / 7).floor());
          for (var k = 0; k < count; k++) {
            final q = l.sampleAt(a + (e - a) * (k + 0.5) / count);
            final solid = l.sideAt(q.piece, right: outRight).solid;
            final o =
                (outRight ? 1 : -1) *
                (q.width / 2 + (solid ? trackShoulder - 0.15 : 1.0));
            final (fx, fy, fz) = q.at(o);
            final mid = Vector3(fx, (solid ? fy : q.base) + 1.42, fz);
            final right = Vector3(-q.fz, 0, q.fx);
            // (The chevron's point: its black corners level with the
            // board's middle.)
            final tips = <double>[];
            for (final (v, c) in [
              for (final (j, v) in mesh.p.indexed) (v, mesh.c[j]),
            ]) {
              final dx = v.x - mid.x, dz = v.z - mid.z;
              if (dx * dx + dz * dz > 0.36 || (v.y - mid.y).abs() > 0.03) {
                continue;
              }
              final luma =
                  ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)) / 10;
              if (luma > 60) continue;
              tips.add((v - mid).dot(right));
            }
            expect(tips.length, greaterThanOrEqualTo(2));
            final side = tips.reduce((x, y) => x + y) / tips.length;
            expect(side.sign, p.turn.toDouble(), reason: '${t.id} piece $i');
            boards++;
            turns.add(p.turn);
          }
        }
      }
    }
    expect(boards, greaterThan(4));
    expect(turns, {1, -1});
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the chevron board props point the way their names say', () {
    // (A board faces +z: the driver looks along -z, their right is +x.)
    for (final (id, way) in const [('tkChevronR', 1.0), ('tkChevronL', -1.0)]) {
      final t = roomObjectType(id)!;
      expect(t.label.contains(way > 0 ? 'right' : 'left'), isTrue);
      final pts = <Vector3>[];
      void gather(RoomPart p, Matrix4 parent) {
        final at = parent.multiplied(
          Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
        );
        final m = p.mesh;
        if (m != null) {
          for (var v = 0; v < m.positions.length ~/ 3; v++) {
            pts.add(
              at.transform3(
                Vector3(
                  m.positions[v * 3],
                  m.positions[v * 3 + 1],
                  m.positions[v * 3 + 2],
                ),
              ),
            );
          }
        }
        for (final c in p.children) {
          gather(c, at);
        }
      }

      gather(objectPart(t), Matrix4.identity());
      // The chevrons: the corners furthest out in front of the board.
      // The chevrons: laid 3 mm off the board's face (z 0.02), in front
      // of it (the legs stand further out, below it).
      final marks = pts
          .where((v) => (v.z - 0.023).abs() < 1e-3 && v.y > 1.1)
          .toList();
      expect(marks, isNotEmpty, reason: id);
      final top = marks.map((v) => v.y).reduce(math.max);
      final bottom = marks.map((v) => v.y).reduce(math.min);
      final mid = (top + bottom) / 2;
      double meanX(bool Function(Vector3) f) {
        final xs = [for (final v in marks.where(f)) v.x];
        return xs.reduce((a, b) => a + b) / xs.length;
      }

      // Their points (level with the middle) lie past their tails (at
      // the top) the way they point.
      final tips = meanX((v) => (v.y - mid).abs() < 1e-3);
      final tails = meanX((v) => (v.y - top).abs() < 1e-3);
      expect((tips - tails).sign, way, reason: id);
    }
  });
}
