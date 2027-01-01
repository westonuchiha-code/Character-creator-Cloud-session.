import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'sky_big_area.dart';
import 'world_files.dart';

/// A node's mesh in a .glb: each triangle's three corners.
List<List<(double, double, double)>> _triangles(Uint8List glb, String node) {
  final j = glbJson(glb);
  final bd = ByteData.sublistView(glb);
  final bin = 20 + bd.getUint32(12, Endian.little) + 8;
  List<num> read(int i) {
    final a = (j['accessors'] as List)[i] as Map;
    final v = (j['bufferViews'] as List)[a['bufferView'] as int] as Map;
    final at =
        bin + (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
    final n = (a['count'] as int) * (a['type'] == 'VEC3' ? 3 : 1);
    return [
      for (var k = 0; k < n; k++)
        switch (a['componentType']) {
          5126 => bd.getFloat32(at + k * 4, Endian.little),
          5125 => bd.getUint32(at + k * 4, Endian.little),
          _ => bd.getUint16(at + k * 2, Endian.little),
        },
    ];
  }

  final n = (j['nodes'] as List).cast<Map>().firstWhere(
    (n) => n['name'] == node,
  );
  final prims =
      ((j['meshes'] as List)[n['mesh'] as int] as Map)['primitives'] as List;
  expect(prims, hasLength(1), reason: node);
  final prim = prims.single as Map;
  final pos = read((prim['attributes'] as Map)['POSITION'] as int);
  final ix = read(prim['indices'] as int);
  return [
    for (var t = 0; t < ix.length; t += 3)
      [
        for (var c = 0; c < 3; c++)
          () {
            final v = ix[t + c].toInt() * 3;
            return (
              pos[v].toDouble(),
              pos[v + 1].toDouble(),
              pos[v + 2].toDouble(),
            );
          }(),
      ],
  ];
}

(double, double, double) _p(Object? v) {
  final l = (v! as List).cast<num>();
  return (l[0].toDouble(), l[1].toDouble(), l[2].toDouble());
}

double _apart((double, double, double) a, (double, double, double) b) =>
    math.sqrt(
      math.pow(a.$1 - b.$1, 2) +
          math.pow(a.$2 - b.$2, 2) +
          math.pow(a.$3 - b.$3, 2),
    );

/// Every section of [runs] against the meshes of its file: its triangles
/// are its own, stand where it says, and no one else's.
/// Returns the sections' ids.
List<String> _check(Uint8List glb, Map rails) {
  final meshes = <String, List<List<(double, double, double)>>>{};
  final taken = <String, Set<int>>{};
  final ids = <String>[];
  for (final run in (rails['runs'] as List).cast<Map>()) {
    for (final s in (run['sections'] as List).cast<Map>()) {
      ids.add(s['id'] as String);
      final (ax, ay, az) = _p(s['from']);
      final (bx, by, bz) = _p(s['to']);
      final l = (s['length'] as num).toDouble();
      final ux = (bx - ax) / l, uz = (bz - az) / l;
      // Its front is +z once it is turned by its yaw, along it +x.
      final yaw = (s['yaw'] as num) * math.pi / 180;
      expect(math.cos(yaw), closeTo(ux, 1e-3));
      expect(-math.sin(yaw), closeTo(uz, 1e-3));
      final (fx, _, fz) = _p(s['front']);
      expect(fx, closeTo(math.sin(yaw), 1e-3));
      expect(fz, closeTo(math.cos(yaw), 1e-3));
      // (A curve's mitres reach a little past its ends, more where a
      // track's wall is thick and its curve tight.)
      final slack = run['along'] == 'track' ? 0.3 : 0.12;
      void own(String node, Object? range, double lo, double hi) {
        final [first, count] = (range! as List).cast<int>();
        expect(count, greaterThan(0));
        final mesh = meshes[node] ??= _triangles(glb, node);
        for (var t = first; t < first + count; t++) {
          expect((taken[node] ??= {}).add(t), isTrue, reason: '$node $t');
          for (final (x, y, z) in mesh[t]) {
            final along = (x - ax) * ux + (z - az) * uz;
            final off = (x - ax) * fx + (z - az) * fz;
            expect(along, inInclusiveRange(lo - slack, hi + slack));
            expect(off.abs(), lessThan(1.1));
            expect(y, greaterThan(math.min(ay, by) - 12));
          }
        }
      }

      if (s['node'] != null) {
        own(s['node'] as String, s['triangles'], 0, l);
      } else {
        own(run['node'] as String, s['triangles'], 0, l);
        for (final p in (s['posts'] as List? ?? const []).cast<Map>()) {
          final (px, _, pz) = _p(p['at']);
          final at = (px - ax) * ux + (pz - az) * uz;
          own(run['node'] as String, p['triangles'], at, at);
        }
        for (final p in (s['parapet'] as List? ?? const []).cast<Map>()) {
          own(p['node'] as String, p['triangles'], 0, l);
        }
      }
    }
  }
  // (Nothing of a rail that is no section's.)
  for (final e in taken.entries) {
    if (!e.key.startsWith('street_rails_') &&
        !e.key.endsWith('barriers_tex_np_concrete')) {
      continue;
    }
    expect(e.value.length, meshes[e.key]!.length, reason: e.key);
  }
  expect(ids.toSet().length, ids.length);
  return ids;
}

/// The Interchange with guardrails along the road on its bridge, open
/// on its left from 45 to 56 metres along it.
RoomDesign _bridge() {
  final d = roomSamples.firstWhere((d) => d.name == 'Interchange');
  return d.copyWith(
    streets: [
      for (final s in d.streets)
        s.id == 'cross'
            ? s.copyWith(
                rails: StreetRails.both,
                railGaps: const [RailGap(45, 56, StreetRails.left)],
              )
            : s,
    ],
  );
}

/// The sample circuit with a wooden fence and concrete walls in turn
/// outside, nothing along one piece, and one guardrail all the way round
/// its inside.
RoomDesign _track() {
  final d = roomSamples.firstWhere((d) => d.tracks.isNotEmpty);
  final t = d.tracks.first;
  return d.copyWith(
    tracks: [
      t.copyWith(
        left: TrackSide.guardrail,
        right: TrackSide.fence,
        pieces: [
          for (final (i, p) in t.pieces.indexed)
            TrackPiece.fromJson({
              ...p.toJson()
                ..remove('left')
                ..remove('right'),
              if (i.isOdd) 'right': 'concrete',
              if (i == 2) 'right': 'none',
              // (No jump: a rail can go right round.)
              if (p.kind == TrackPieceKind.jump) 'kind': 'straight',
            })!,
        ],
      ),
    ],
  );
}

const _wide = RoomDesign(
  name: 'Wide',
  width: 360,
  depth: 360,
  floor: 'phGrass',
  outdoor: true,
);

/// Two legs of a mountain road, one above the other, and the banked
/// hairpin between them; its rail is on its drop side only.
RoomDesign _mountain() => _wide.copyWith(
  terrain: () => RoomTerrain.flat(_wide),
  streets: [
    const RoomStreet(
      id: 'm',
      points: [(160, 80)],
      walk: 0,
      crossings: false,
      edges: true,
      pieces: [
        RoadPiece(
          length: 90,
          rise: 9,
          hill: RoadHill(side: HillSide.left, high: 7),
        ),
        RoadPiece(
          kind: RoadPieceKind.curve,
          radius: 15,
          angle: -180,
          bank: 8,
          rise: 3,
          hill: RoadHill(),
        ),
        RoadPiece(
          length: 90,
          rise: 9,
          hill: RoadHill(side: HillSide.right, high: 6),
        ),
      ],
      railGaps: [RailGap(30, 42)],
    ).withLanes(forward: 1, backward: 1, lane: 3.75),
  ],
);

/// A bridge banked round its curve, with guardrails or none: a viaduct
/// ([look]) or a plain one.
RoomDesign _deck(ViaductLook? look, StreetRails rails) => _wide.copyWith(
  terrain: () => RoomTerrain.flat(_wide),
  streets: [
    RoomStreet(
      id: 'v',
      points: const [(120, 30)],
      walk: 0,
      crossings: false,
      edges: true,
      rails: rails,
      viaduct: look,
      railGaps: const [RailGap(60, 68, StreetRails.right)],
      pieces: const [
        RoadPiece(length: 40, rise: 6.4),
        RoadPiece(length: 30, bridge: true, rise: 1),
        RoadPiece(
          kind: RoadPieceKind.curve,
          radius: 60,
          angle: -80,
          bank: 8,
          bridge: true,
        ),
        RoadPiece(length: 30, bridge: true),
      ],
    ).withLanes(forward: 2, backward: 2, lane: 3.5),
  ],
);

void main() {
  test('inside a tight bend of a track, every width: each post its own', () {
    var most = 0;
    for (var r = 6.0; r <= 15; r += 1.5) {
      for (final w in const [4.0, 8.0, 12.0, 16.0, 20.0]) {
        final d = repairRoom(
          RoomDesign(
            name: 'Bend',
            width: 200,
            depth: 200,
            floor: 'phGrass',
            outdoor: true,
            tracks: [
              RoomTrack(
                id: 'track1',
                x: 100,
                z: 60,
                width: w,
                left: TrackSide.guardrail,
                right: TrackSide.guardrail,
                pieces: [
                  const TrackPiece(length: 20),
                  TrackPiece(kind: TrackPieceKind.curve, radius: r, angle: 180),
                  const TrackPiece(length: 20),
                ],
              ),
            ],
          ),
        );
        final extras = glbJson(exportRoomGlb(d))['extras']! as Map;
        for (final run
            in ((extras['railRuns'] as Map)['runs'] as List).cast<Map>()) {
          final seen = <int>{};
          for (final s in (run['sections'] as List).cast<Map>()) {
            final posts = (s['posts'] as List).cast<Map>();
            most = math.max(most, posts.length);
            for (final p in posts) {
              final [first, count] = (p['triangles'] as List).cast<int>();
              expect(count, 10, reason: '${s['id']}, $r m, $w wide');
              expect(seen.add(first), isTrue, reason: '${s['id']}');
            }
          }
        }
      }
    }
    expect(most, inInclusiveRange(9, 40));
  });

  test('a mountain road: its drop side breaks, all of it open', () {
    final d = _mountain();
    final glb = exportRoomGlb(d, look: FacetLook.clean);
    final x = glbJson(glb)['extras'] as Map;
    final rails = x['railRuns'] as Map;
    _check(glb, rails);
    final all = [
      for (final r in (rails['runs'] as List).cast<Map>())
        for (final s in (r['sections'] as List).cast<Map>()) s,
    ];
    expect(all.length, greaterThan(20));
    // Off the edge is down, nothing solid in the way.
    expect(all.where((s) => s['open'] != true), isEmpty);
    expect(all.where((s) => (s['drop'] as num) > 1.5), isNotEmpty);
    final road = (x['roads'] as List).first as Map;
    for (final r in (road['rails'] as List).cast<Map>()) {
      expect((r['to'] as num) <= 30 || (r['from'] as num) >= 42, isTrue);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  for (final (name, look, rails) in [
    ('a banked bridge', null, StreetRails.none),
    ('a banked bridge with rails', null, StreetRails.both),
    ('a banked viaduct', const ViaductLook(lit: true), StreetRails.none),
    (
      'a banked viaduct with rails',
      const ViaductLook(lit: true),
      StreetRails.both,
    ),
  ]) {
    test('$name: every piece of its walls stands where it says', () {
      final d = _deck(look, rails);
      final glb = exportRoomGlb(d, look: FacetLook.clean);
      final x = glbJson(glb)['extras'] as Map;
      final data = x['railRuns'] as Map;
      _check(glb, data);
      final kind = look == null ? 'parapet' : 'viaduct';
      expect((data['kinds'] as Map).keys, contains(kind));
      expect(
        (data['pieces'] as Map).keys,
        contains('railpiece_${kind}_broken'),
      );
      // Each wall's foot is where the deck leans to: its lowest corners.
      final lamps = <String, Set<int>>{};
      var walls = 0;
      for (final r in (data['runs'] as List).cast<Map>()) {
        for (final s in (r['sections'] as List).cast<Map>()) {
          final own = r['kind'] == kind
              ? [s]
              : (s['parapet'] as List? ?? const []).cast<Map>();
          for (final w in own) {
            walls++;
            final [first, count] = (w['triangles'] as List).cast<int>();
            final mesh = _triangles(glb, w['node'] as String);
            var low = double.infinity, high = -double.infinity;
            for (final t in mesh.sublist(first, first + count)) {
              for (final (_, y, _) in t) {
                low = math.min(low, y);
                high = math.max(high, y);
              }
            }
            final (_, y0, _) = _p(s['from']);
            final (_, y1, _) = _p(s['to']);
            expect(low, closeTo(math.min(y0, y1), 0.15));
            expect(
              high,
              closeTo(math.max(y0, y1) + (look == null ? 0.9 : 1.0), 0.15),
            );
            for (final l in (w['lamps'] as List? ?? const []).cast<Map>()) {
              final [a, n] = (l['triangles'] as List).cast<int>();
              for (var t = a; t < a + n; t++) {
                expect((lamps[l['node'] as String] ??= {}).add(t), isTrue);
                // (All of it in this section's own wall.)
                if (r['kind'] != kind) continue;
                final (ax, _, az) = _p(s['from']);
                final (bx, _, bz) = _p(s['to']);
                final long = (s['length'] as num).toDouble();
                for (final (x, _, z) in _triangles(
                  glb,
                  l['node'] as String,
                )[t]) {
                  final u =
                      ((x - ax) * (bx - ax) + (z - az) * (bz - az)) / long;
                  expect(u, inInclusiveRange(0, long));
                }
              }
            }
          }
        }
      }
      expect(walls, greaterThan(40));
      // A viaduct's barrier lamps go with their barrier, box and faces.
      expect(lamps.length, look == null ? 0 : 3);
      for (final p
          in ((((x['roads'] as List).first as Map)['bridges'] as List).first
                  as Map)['parapets']
              as List) {
        if ((p as Map)['side'] != 'right') continue;
        final s = (p['s'] as List).cast<num>();
        expect(s.last <= 60 || s.first >= 68, isTrue);
      }
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  test('a track: its rails, walls and fences in sections, right round', () {
    final d = _track();
    final glb = exportRoomGlb(d, look: FacetLook.clean);
    final x = glbJson(glb)['extras'] as Map;
    final rails = x['railRuns'] as Map;
    _check(glb, rails);
    expect(
      (rails['kinds'] as Map).keys,
      containsAll(['guardrail', 'concrete', 'fence']),
    );
    final id = d.tracks.first.id;
    final runs = [
      for (final r in (rails['runs'] as List).cast<Map>())
        if (r['track'] == id) r,
    ];
    // Its inside rail goes right round: every section has one each side.
    final inside = runs.where((r) => r['side'] == 'left').toList();
    expect(inside, hasLength(1));
    expect(inside.single['ring'], isTrue);
    for (final s in (inside.single['sections'] as List).cast<Map>()) {
      expect(s['next'], isNotNull);
      expect(s['prev'], isNotNull);
    }
    // Where one style stops the next one starts: no hole to slip through.
    final outside = [
      for (final b
          in (((x['tracks'] as List).first as Map)['barriers'] as List)
              .cast<Map>())
        if (b['side'] == 'right') b,
    ];
    var met = 0;
    for (var k = 0; k + 1 < outside.length; k++) {
      if (outside[k]['to'] != outside[k + 1]['from']) continue;
      met++;
      expect(
        (outside[k + 1]['points'] as List).first,
        (outside[k]['points'] as List).last,
      );
    }
    expect(met, greaterThan(5));
    // Each side's sections are as long as its barriers' lines.
    double line(List<(double, double, double)> p) =>
        [for (var k = 0; k + 1 < p.length; k++) _apart(p[k], p[k + 1])]
            .fold(0, (a, b) => a + b);
    for (final side in const ['left', 'right']) {
      final want = [
        for (final b
            in (((x['tracks'] as List).first as Map)['barriers'] as List)
                .cast<Map>())
          if (b['side'] == side && b['style'] != 'posts')
            line([for (final p in b['points'] as List) _p(p)]),
      ].fold(0.0, (a, b) => a + b);
      final got = [
        for (final r in runs)
          if (r['side'] == side)
            for (final s in (r['sections'] as List).cast<Map>())
              line([
                _p(s['from']),
                for (final p in s['line'] as List? ?? const []) _p(p),
                _p(s['to']),
              ]),
      ].fold(0.0, (a, b) => a + b);
      expect(got, closeTo(want, want * 0.03), reason: side);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('the inside of a tight, wide bend: every post its own section\'s', () {
    // (Its posts stand close together there: far over 7 to a section.)
    final d = RoomDesign(
      name: 'Tight bend',
      width: 160,
      depth: 160,
      floor: 'phGrass',
      outdoor: true,
      tracks: const [
        RoomTrack(
          id: 'track1',
          x: 60,
          z: 60,
          width: 13,
          left: TrackSide.guardrail,
          right: TrackSide.guardrail,
          pieces: [
            TrackPiece(length: 14),
            TrackPiece(kind: TrackPieceKind.curve, radius: 9, angle: 180),
            TrackPiece(length: 14),
          ],
        ),
      ],
    );
    final glb = exportRoomGlb(d, look: FacetLook.clean);
    final rails = (glbJson(glb)['extras'] as Map)['railRuns'] as Map;
    _check(glb, rails);
    final posts = [
      for (final r in (rails['runs'] as List).cast<Map>())
        for (final s in (r['sections'] as List).cast<Map>())
          (s['posts'] as List).length,
    ];
    expect(posts.reduce((a, b) => a > b ? a : b), greaterThan(7));
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('a track in the sky: its rails break too, nothing but air behind', () {
    final big = bigSkyArea();
    final d = big.copyWith(
      tracks: [
        big.tracks.single.copyWith(
          left: TrackSide.guardrail,
          right: TrackSide.concrete,
        ),
      ],
    );
    final glb = exportRoomGlb(d, look: FacetLook.clean);
    final rails = (glbJson(glb)['extras'] as Map)['railRuns'] as Map;
    _check(glb, rails);
    expect(
      (rails['kinds'] as Map).keys,
      containsAll(['guardrail', 'concrete']),
    );
    var n = 0;
    for (final r in (rails['runs'] as List).cast<Map>()) {
      for (final s in (r['sections'] as List).cast<Map>()) {
        n++;
        expect(s['open'], isTrue, reason: '${s['id']} ${s['behind']}');
        expect(s['drop'], greaterThan(15), reason: '${s['id']}');
      }
    }
    expect(n, greaterThan(1000));
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('every guardrail and parapet in sections, its triangles its own', () {
    for (final look in [FacetLook.ps1, FacetLook.clean]) {
      for (final d in [
        roomSamples.firstWhere((d) => d.name == 'Town streets'),
        roomSamples.firstWhere((d) => d.name == 'Interchange'),
        _bridge(),
        _track(),
      ]) {
        final glb = exportRoomGlb(d, look: look);
        final j = glbJson(glb);
        final rails = (j['extras'] as Map)['railRuns'] as Map;
        final ids = _check(glb, rails).toSet();
        for (final run in (rails['runs'] as List).cast<Map>()) {
          final all = (run['sections'] as List).cast<Map>();
          expect(all.length, run['count']);
          for (final s in all) {
            // Each meets the ones beside it, end to end.
            if (s['next'] case final String next) {
              expect(ids, contains(next));
              final n = all.firstWhere((o) => o['id'] == next);
              expect(n['prev'], s['id']);
              expect(_apart(_p(s['to']), _p(n['from'])), lessThan(0.002));
            }
            expect(s['length'] as num, lessThan(6.01));
            expect(s['drop'] as num, greaterThanOrEqualTo(0));
            expect(s['open'], s['behind'] == null);
          }
        }
        // The pieces, once and hidden, and every one a state names.
        final nodes = (j['nodes'] as List).cast<Map>();
        final group = nodes.firstWhere((n) => n['name'] == 'rail_pieces');
        expect((group['extras'] as Map)['visible'], isFalse);
        for (final k in (rails['kinds'] as Map).values.cast<Map>()) {
          for (final st in (k['states'] as Map).values.cast<Map>()) {
            for (final u in [
              ...st['show'] as List? ?? const [],
              ...st['loose'] as List? ?? const [],
            ]) {
              final name = (u as Map)['piece'];
              expect(nodes.where((n) => n['name'] == name), hasLength(1));
              expect((rails['pieces'] as Map).keys, contains(name));
            }
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('a gap has no rail and no parapet; a bridge breaks right through', () {
    final d = _bridge();
    expect(RoomDesign.fromJson(d.toJson())!.streets, d.streets);
    final glb = exportRoomGlb(d, look: FacetLook.clean);
    final x = glbJson(glb)['extras'] as Map;
    final road = (x['roads'] as List).cast<Map>().firstWhere(
      (r) => r['id'] == 'cross',
    );
    final left = [
      for (final r in (road['rails'] as List).cast<Map>())
        if (r['side'] == 'left') r,
    ];
    for (final r in left) {
      expect((r['to'] as num) <= 45 || (r['from'] as num) >= 56, isTrue);
    }
    expect(left.any((r) => r['to'] == 45), isTrue);
    expect(left.any((r) => r['from'] == 56), isTrue);
    final walls = [
      for (final b in (road['bridges'] as List).cast<Map>())
        for (final p in (b['parapets'] as List).cast<Map>())
          if (p['side'] == 'left') (p['s'] as List).cast<num>(),
    ];
    expect(walls, isNotEmpty);
    for (final s in walls) {
      expect(s.last <= 45 || s.first >= 56, isTrue, reason: '$s');
    }
    // On the bridge each rail section takes the parapet behind it with
    // it, and says nothing is left standing there.
    final onBridge = [
      for (final r in ((x['railRuns'] as Map)['runs'] as List).cast<Map>())
        if (r['street'] == 'cross' && r['kind'] == 'guardrail')
          for (final s in (r['sections'] as List).cast<Map>())
            if (s['parapet'] != null) s,
    ];
    expect(onBridge.length, greaterThan(8));
    expect(onBridge.where((s) => s['open'] == true), isNotEmpty);
    expect(onBridge.any((s) => (s['drop'] as num) > 4), isTrue);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('its rails as a game gets a world: tiles merged, in two runs', () {
    // (With a few things on the grass for the tiles to merge.)
    final d = _deck(const ViaductLook(lit: true), StreetRails.none).copyWith(
      objects: [
        for (final (k, o)
            in townStreetsSample.objects
                .where((o) => !o.type.startsWith('sfLamp'))
                .indexed)
          o.copyWith(x: 20 + k * 12, z: 340),
      ],
    );
    expect(d.limits.big, isTrue);
    Map<String, Object?> run(
      Map<String, Uint8List> files, {
      (int, int)? part,
      bool join = false,
    }) => exportRoomWorld(
      d,
      tileSize: 96,
      look: FacetLook.clean,
      part: part,
      join: join,
      write: (path, bytes) => files[path] = bytes,
      read: (path) => files[path]!,
    );
    final once = <String, Uint8List>{}, parts = <String, Uint8List>{};
    final map = run(once);
    run(parts, part: (1, 2));
    run(parts, part: (2, 2));
    final joined = run(parts, join: true);
    expect(jsonEncode(joined['railRuns']), jsonEncode(map['railRuns']));
    final counts = {
      for (final r in ((map['railRuns'] as Map)['runs'] as List).cast<Map>())
        r['id']: r['count'],
    };
    final got = <Object?, int>{};
    var merged = 0;
    for (final t in (map['tiles'] as List).cast<Map>()) {
      final glb = once[t['file']]!;
      expect(parts[t['file']], glb, reason: '${t['id']}: the same file');
      final json = glbJson(glb);
      merged += (json['nodes'] as List)
          .where((n) => ((n as Map)['extras'] as Map?)?['merged'] == true)
          .length;
      final rails = (json['extras'] as Map)['railRuns'] as Map?;
      if (rails == null) continue;
      _check(glb, rails);
      for (final r in (rails['runs'] as List).cast<Map>()) {
        got[r['id']] = (got[r['id']] ?? 0) + (r['sections'] as List).length;
      }
    }
    expect(merged, greaterThan(0));
    expect(got, counts);
  }, timeout: const Timeout(Duration(minutes: 6)));

  for (final (name, make) in [
    ('streets', _bridge),
    ('a track', _track),
    ('a mountain', _mountain),
    ('a viaduct', () => _deck(const ViaductLook(), StreetRails.none)),
  ]) {
    test('in a world every section is whole in one tile: $name', () {
      final d = make();
      final one =
          (glbJson(exportRoomGlb(d, look: FacetLook.clean))['extras']
                  as Map)['railRuns']
              as Map;
      final want = [
        for (final r in (one['runs'] as List).cast<Map>())
          for (final s in (r['sections'] as List).cast<Map>()) s['id'],
      ];
      final w = WorldFiles(d, tileSize: 32, look: FacetLook.clean);
      final got = <String>[];
      var crossing = 0;
      for (final t in (w.map['tiles'] as List).cast<Map>()) {
        final glb = w.files[t['file']]!;
        final rails = (glbJson(glb)['extras'] as Map)['railRuns'] as Map?;
        if (rails == null) continue;
        got.addAll(_check(glb, rails));
        for (final r in (rails['runs'] as List).cast<Map>()) {
          for (final s in (r['sections'] as List).cast<Map>()) {
            for (final p in [_p(s['from']), _p(s['to'])]) {
              if (p.$1.abs() > 16.01 || p.$3.abs() > 16.01) crossing++;
            }
          }
        }
      }
      expect(got.toSet(), want.toSet());
      expect(got.length, want.length);
      expect(crossing, greaterThan(0), reason: 'none crosses an edge');
      final map = w.map['railRuns'] as Map;
      // (Every run once, as in one file but for its sections.)
      expect(map['runs'], [
        for (final r in (one['runs'] as List).cast<Map>())
          {...r}..remove('sections'),
      ]);
      expect(map['kinds'], one['kinds']);
      expect(map['pieces'], one['pieces']);
      final pieces = glbJson(w.files['pieces.glb']!);
      expect(
        (pieces['nodes'] as List).map((n) => (n as Map)['name']),
        containsAll((map['pieces'] as Map).keys),
      );
    }, timeout: const Timeout(Duration(minutes: 4)));
  }
}
