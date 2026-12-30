// The Track kit (tracks.dart, track_build.dart, track_props.dart; master
// list step 10j): pieces that snap end to end in any order, on every
// ground, saved with the design, things standing on the surface, and
// everything a racing game needs in the .glb read back: checkpoints,
// racing line, start/finish and grid, respawn points, boost and ramp
// zones, barrier lines, the gantry, what breaks or explodes.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _area(
  RoomTrack t, {
  String floor = 'phGrass',
  bool terrain = true,
  int size = 120,
}) {
  final d = RoomDesign(
    name: 'Track',
    width: size,
    depth: size,
    floor: floor,
    outdoor: true,
  );
  return d.copyWith(
    terrain: terrain ? () => RoomTerrain.flat(d) : null,
    tracks: [t],
  );
}

/// Every piece kind and option, for the mixes.
final _kinds = <TrackPiece>[
  const TrackPiece(length: 12),
  const TrackPiece(length: 9, rise: 1),
  const TrackPiece(length: 9, rise: -1),
  const TrackPiece(kind: TrackPieceKind.curve, radius: 10, angle: 45),
  const TrackPiece(kind: TrackPieceKind.curve, radius: 24, angle: -60),
  const TrackPiece(kind: TrackPieceKind.curve, radius: 16, angle: 90, bank: 20),
  const TrackPiece(
    kind: TrackPieceKind.curve,
    radius: 14,
    angle: -90,
    bank: 15,
    rise: 0.8,
  ),
  const TrackPiece(kind: TrackPieceKind.jump, height: 1.4),
  const TrackPiece(length: 10, width: 13, boost: true),
  const TrackPiece(length: 10, width: 6),
  const TrackPiece(length: 8, left: TrackSide.tyres, right: TrackSide.concrete),
  const TrackPiece(length: 8, left: TrackSide.fence, right: TrackSide.posts),
];

void main() {
  final d = trackSample;
  final t = d.tracks.single;
  final line = trackLinesOf(d).single;

  test('saved with the design; outdoors only; kept in its limits', () {
    expect(RoomDesign.fromJson(d.toJson()), d);
    expect(repairRoom(d).tracks, d.tracks);
    expect(repairRoom(d.copyWith(outdoor: false)).tracks, isEmpty);
    final odd = RoomTrack.fromJson({
      'id': 'x',
      'x': 9999,
      'width': 99,
      'heading': 50,
      'laps': 0,
      'grid': 99,
      'pieces': [
        {'kind': 'curve', 'radius': 1, 'angle': 400, 'bank': 80},
        {'kind': 'straight', 'length': 20, 'rise': 50},
        {'kind': 'jump', 'length': 2, 'height': 9},
        {'kind': 'nonsense'},
      ],
    })!;
    expect(odd.width, RoomTrack.maxWidth);
    expect(odd.heading, 45);
    expect(odd.laps, 1);
    expect(odd.grid, RoomTrack.maxGrid);
    expect(odd.pieces, hasLength(3));
    expect(odd.pieces[0].radius, TrackPiece.minRadius);
    expect(odd.pieces[0].angle, TrackPiece.maxAngle);
    expect(odd.pieces[0].bank, TrackPiece.maxBank);
    expect(odd.pieces[1].rise, closeTo(TrackPiece.maxRiseFor(20), 1e-9));
    expect(odd.pieces[2].length, TrackPiece.minJump);
    expect(odd.pieces[2].height, TrackPiece.maxHeightFor(TrackPiece.minJump));
    final area = _area(odd);
    expect(odd.fittedTo(area).x, area.width - 1);
  });

  test('big pieces: kept as made; the longer a jump, the higher', () {
    for (final p in const [
      TrackPiece(length: 200),
      TrackPiece(kind: TrackPieceKind.curve, radius: 300, angle: 30),
      TrackPiece(kind: TrackPieceKind.jump, length: 60, height: 4.2),
      TrackPiece(kind: TrackPieceKind.jump, length: 28, height: 2),
    ]) {
      expect(TrackPiece.fromJson(p.toJson()), p);
    }
    for (var l = 28.0; l <= TrackPiece.maxJump; l++) {
      final lip = 2 * TrackPiece.maxHeightFor(l) / (jumpLip * l);
      expect(math.atan(lip) * 180 / math.pi, lessThan(22.5), reason: '$l m');
    }
    // (A bigger jump on the ground, in a bigger area: the land never
    // pokes through, and it is exported with its gap.)
    final a = _area(
      const RoomTrack(
        id: 'big',
        x: 200,
        z: 60,
        closed: false,
        pieces: [
          TrackPiece(length: 60),
          TrackPiece(kind: TrackPieceKind.jump, length: 60, height: 4.2),
          TrackPiece(kind: TrackPieceKind.curve, radius: 80, angle: 60),
        ],
      ),
      size: 640,
    );
    expect(trackProblem(a, a.tracks.single), isNull);
    final l = trackLinesOf(a).single;
    expect(l.samples.map((q) => q.lift).reduce(math.max), closeTo(4.2, 0.01));
    for (final q in l.samples) {
      if (q.gap) expect(trackSurfaceAt(a, q.x, q.z), isNull);
      final (x, y, z) = q.at(0);
      final land = landAtGrid(
        a,
        (x + a.widthM / 2) / RoomDesign.cell,
        (z + a.depthM / 2) / RoomDesign.cell,
      );
      expect(y, greaterThan(land), reason: 'at ${q.s}');
    }
  });

  test('a curve too short for its bank: eased down, and said so', () {
    final a = _area(
      const RoomTrack(
        id: 'b',
        x: 60,
        z: 30,
        width: 20,
        closed: false,
        pieces: [
          TrackPiece(
            kind: TrackPieceKind.curve,
            radius: 8,
            angle: 90,
            bank: 30,
          ),
        ],
      ),
    );
    final l = trackLinesOf(a).single;
    expect(l.pieceBanks.single, lessThan(30));
    expect(trackProblem(a, a.tracks.single), contains('too short'));
  });

  test('a boost pad on the start grid is not laid, and said so', () {
    final grid = d.tracks.single.pieces;
    final onGrid = d.copyWith(
      tracks: [
        t.copyWith(
          pieces: [
            for (final (i, p) in grid.indexed)
              i == grid.length - 1 ? p.copyWith(boost: true) : p,
          ],
        ),
      ],
    );
    final l = trackLinesOf(onGrid).single;
    expect(l.padLaid(grid.length - 1), isFalse);
    expect(
      l.samples.where((q) => q.piece == grid.length - 1 && q.boost),
      isEmpty,
    );
    expect(trackProblem(onGrid, onGrid.tracks.single), contains('start grid'));
    final data = trackGameData(l);
    expect([
      for (final b in data['boostZones']! as List) (b as Map)['piece'],
    ], isNot(contains(grid.length - 1)));
    // (The sample's own pads are all clear of its grid.)
    for (final (i, p) in grid.indexed) {
      if (p.boost) expect(line.padLaid(i), isTrue);
    }
  });

  test('the sample circuit closes and stays in its area', () {
    expect(line.joined, isTrue, reason: 'gap ${line.endGap}');
    expect(trackProblem(d, t), isNull);
    expect(line.length, closeTo(260, 15));
  });

  test('pieces snap end to end in any order, on every base', () {
    final rnd = math.Random(7);
    for (var run = 0; run < 40; run++) {
      final pieces = [
        for (var k = 0; k < 6; k++) _kinds[rnd.nextInt(_kinds.length)],
      ];
      final track = RoomTrack(
        id: 'mix',
        x: 120,
        z: 120,
        heading: 15 * rnd.nextInt(24),
        width: 4 + rnd.nextInt(17).toDouble(),
        closed: false,
        pieces: pieces,
      );
      final a = _area(track, size: 240);
      final l = trackLinesOf(a).single;
      final q = l.samples;
      // (No sample further than a metre from the last, no jump in its
      // heading, width or height: each piece starts where the last ends.)
      for (var i = 1; i < q.length; i++) {
        final step = math.sqrt(
          math.pow(q[i].x - q[i - 1].x, 2) + math.pow(q[i].z - q[i - 1].z, 2),
        );
        expect(step, lessThan(1.01), reason: '$pieces at $i');
        expect(
          (q[i].fx * q[i - 1].fx + q[i].fz * q[i - 1].fz),
          greaterThan(math.cos(6 * math.pi / 180)),
        );
        // (A width change tapers smoothly over its piece: never faster
        // than its steepest, half again its average.)
        final p = pieces[q[i].piece];
        final w0 = q[i].piece == 0
            ? track.width
            : pieces.take(q[i].piece).fold(track.width, (w, p) => p.width ?? w);
        final taper = ((p.width ?? w0) - w0).abs() / p.lengthM;
        expect(
          (q[i].width - q[i - 1].width).abs(),
          lessThanOrEqualTo(1.5 * taper * (q[i].s - q[i - 1].s) + 1e-6),
        );
        // (Its height: no step, at the joins and along it: no steeper
        // than a ramp and a bank coming in together; a jump's kicker is
        // steep on purpose.)
        final kicker =
            pieces[q[i].piece].kind == TrackPieceKind.jump ||
            q[i].piece != q[i - 1].piece &&
                pieces[q[i - 1].piece].kind == TrackPieceKind.jump;
        if (!q[i].gap && !q[i - 1].gap && !kicker) {
          expect(
            (q[i].y(0) - q[i - 1].y(0)).abs() / (q[i].s - q[i - 1].s),
            lessThan(2 * math.tan(TrackPiece.maxGrade * math.pi / 180) + 0.01),
            reason: '${track.width} m, ${pieces[q[i].piece].toJson()} at $i',
          );
        }
        expect(q[i].s, greaterThan(q[i - 1].s));
      }
      expect(
        l.length,
        closeTo(pieces.fold(0.0, (s, p) => s + p.lengthM), 1e-6),
      );
    }
  });

  test('a ramp is never steeper than its limit; banks ease in and out', () {
    for (final q in line.samples) {
      expect(q.lift, greaterThanOrEqualTo(0));
      expect(q.bank.abs(), lessThanOrEqualTo(12 * math.pi / 180 + 1e-9));
    }
    for (final p in _kinds) {
      final l = trackLinesOf(
        _area(RoomTrack(id: 'r', x: 60, z: 30, closed: false, pieces: [p])),
      ).single;
      if (p.kind == TrackPieceKind.jump) continue;
      for (var i = 1; i < l.samples.length; i++) {
        final a = l.samples[i - 1], b = l.samples[i];
        final grade = (b.lift - a.lift).abs() / (b.s - a.s);
        expect(
          grade,
          lessThanOrEqualTo(
            math.tan(TrackPiece.maxGrade * math.pi / 180) + 1e-3,
          ),
        );
      }
      // (A banked curve starts and ends half way to its neighbours': 0.)
      expect(
        l.samples.first.bank.abs(),
        lessThan(p.bank * math.pi / 360 + 1e-6),
      );
    }
  });

  test('things stand on the surface: up ramps, on banks, not in gaps', () {
    for (final q in line.samples) {
      if (q.gap) {
        expect(trackSurfaceAt(d, q.x, q.z), isNull);
        continue;
      }
      final (x, y, z) = q.at(q.width / 4);
      expect(groundHeight(d, x, z), closeTo(y, 0.05));
    }
    // (The crest's top: the land graded level under it, the surface over.)
    final top = line.samples.firstWhere((q) => q.lift > 1.7);
    expect(groundHeight(d, top.x, top.z), closeTo(top.y(0), 0.05));
    expect(
      landAtGrid(
        d,
        (top.x + d.widthM / 2) / RoomDesign.cell,
        (top.z + d.depthM / 2) / RoomDesign.cell,
      ),
      closeTo(top.base, 0.05),
    );
    // A thing placed on the track stands on it.
    final (on, _) = placeObject(
      d,
      'tkBarrel',
      ((top.x + d.widthM / 2) / RoomDesign.cell).floor(),
      ((top.z + d.depthM / 2) / RoomDesign.cell).floor(),
      0,
    );
    expect(on, isNotNull);
    final b = on!.objects.last;
    expect(objectPlacement(on, b).$2, greaterThan(1.5));
  });

  test('on a hill the land is graded under it and never pokes through', () {
    final a0 = _area(
      const RoomTrack(
        id: 'hill',
        x: 40,
        z: 30,
        closed: false,
        pieces: [
          TrackPiece(length: 30),
          TrackPiece(kind: TrackPieceKind.curve, radius: 16, angle: 90),
        ],
      ),
    );
    var ter = a0.terrain!;
    for (var i = 0; i < 4; i++) {
      ter = ter.brush(TerrainTool.raise, 30, 34, 14, 5) ?? ter;
    }
    final a = a0.copyWith(terrain: () => ter);
    final l = trackLinesOf(a).single;
    for (final q in l.samples) {
      for (final o in [-q.width / 2, 0.0, q.width / 2]) {
        final (x, y, z) = q.at(o);
        final land = landAtGrid(
          a,
          (x + a.widthM / 2) / RoomDesign.cell,
          (z + a.depthM / 2) / RoomDesign.cell,
        );
        expect(y, greaterThan(land), reason: 'at ${q.s} $o');
      }
    }
    expect(exportRoomGlb(a), isNotEmpty);
  });

  test(
    'the surface has no corner part way along a neighbour\'s side',
    () async {
      // (Such a corner opens a hairline crack when the PS1 look snaps the
      // corners, and the ground shows through the road.)
      final a = _area(
        const RoomTrack(
          id: 'tj',
          x: 60,
          z: 30,
          closed: false,
          left: TrackSide.concrete,
          pieces: [
            TrackPiece(length: 6),
            TrackPiece(kind: TrackPieceKind.curve, radius: 10, angle: 40),
            TrackPiece(length: 6, width: 12, right: TrackSide.tyres),
            TrackPiece(kind: TrackPieceKind.curve, radius: 12, angle: -30),
          ],
        ),
      );
      final root = (await loadGltfModel(exportRoomGlb(a), name: 'tj')).node;
      final tris = <List<Vector3>>[];
      void walk(Node n, String under) {
        final name = n.name.startsWith('track_') ? n.name : under;
        if (n.mesh case final m?
            when name.startsWith('track_tj_surface') ||
                name.startsWith('track_tj_paint')) {
          final p = m.positions, ix = m.indices;
          Vector3 v(int i) => Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
          for (var k = 0; k + 2 < ix.length; k += 3) {
            final t = [v(ix[k]), v(ix[k + 1]), v(ix[k + 2])];
            final n = (t[1] - t[0]).cross(t[2] - t[0])..normalize();
            // (The top: not the sides down to the land or the ends.)
            if (n.y.abs() > 0.5) tris.add(t);
          }
        }
        for (final c in n.children) {
          walk(c, name);
        }
      }

      walk(root, '');
      expect(tris.length, greaterThan(100));
      // (Only the flat top: the corners every cell shares.)
      final corners = <String, Vector3>{};
      for (final t in tris) {
        for (final v in t) {
          corners['${(v.x * 200).round()},${(v.z * 200).round()}'] = v;
        }
      }
      var bad = 0;
      for (final t in tris) {
        for (var e = 0; e < 3; e++) {
          final p0 = t[e], p1 = t[(e + 1) % 3];
          final d = p1 - p0;
          final len2 = d.x * d.x + d.z * d.z;
          if (len2 < 1e-6) continue;
          for (final c in corners.values) {
            final u = ((c.x - p0.x) * d.x + (c.z - p0.z) * d.z) / len2;
            if (u < 0.02 || u > 0.98) continue;
            final px = p0.x + d.x * u - c.x, pz = p0.z + d.z * u - c.z;
            if (px * px + pz * pz < 1e-6) bad++;
          }
        }
      }
      expect(bad, 0);
    },
  );

  test('every ground the area can have makes a track surface', () {
    for (final id in groundSkidSets.keys) {
      if (!finishesFor(FinishUse.floor).any((f) => f.id == id)) continue;
      final track = RoomTrack(
        id: 'g',
        x: 60,
        z: 30,
        closed: false,
        surface: id,
        pieces: const [
          TrackPiece(length: 10),
          TrackPiece(kind: TrackPieceKind.curve, radius: 12, angle: 60),
        ],
      );
      final a = _area(track, terrain: false);
      final glb = exportRoomGlb(a);
      final j = glbJson(glb);
      final ex = j['extras']! as Map;
      final data = (ex['tracks']! as List).single as Map;
      expect(data['surface'], id);
      expect(data['skidSet'], roomGroundSkidSet(a, id));
      final mats = [
        for (final m in (j['materials']! as List).cast<Map>()) m['name'],
      ];
      expect(mats, contains(groundMaterial(a, id)), reason: id);
      // (Skid marks: the track's ground is in the file's own table.)
      final skid = ex['skidMarks']! as Map;
      expect(
        (skid['materials']! as Map)[groundMaterial(a, id)],
        roomGroundSkidSet(a, id),
      );
    }
    // Under snow: a road to slush.
    final snowy = _area(
      t.copyWith(x: 60, z: 30, closed: false, pieces: const [TrackPiece()]),
    ).copyWith(snow: 0.7);
    final data =
        ((glbJson(exportRoomGlb(snowy))['extras']! as Map)['tracks']! as List)
                .single
            as Map;
    expect(data['skidSet'], 'slush');
  });

  group('the .glb read back', () {
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    final ex = j['extras']! as Map;
    final nodes = (j['nodes']! as List).cast<Map>();
    final names = {for (final n in nodes) n['name']};
    final data = (ex['tracks']! as List).single as Map;
    Vector3 v(Object? p) {
      final l = (p! as List).cast<num>();
      return Vector3(l[0].toDouble(), l[1].toDouble(), l[2].toDouble());
    }

    /// How far [p] is off the surface (it must be on it).
    double offSurface(Vector3 p) =>
        (trackSurfaceAt(d, p.x, p.z) ?? double.infinity) - p.y;

    test('the track and its parts are nodes; the design comes back', () {
      expect(names, contains('track_circuit'));
      expect(
        names.any((n) => '$n'.startsWith('track_circuit_surface')),
        isTrue,
      );
      expect(names, contains('track_circuit_lines'));
      expect(names, contains('track_circuit_gantry'));
      expect(
        names.where((n) => '$n'.startsWith('track_circuit_barriers')),
        hasLength(greaterThanOrEqualTo(3)),
      );
      expect(RoomDesign.fromJson(ex['design']), d);
      // (The ground layers say so: a reader draws them as the Creator.)
      final surface = nodes.firstWhere(
        (n) => '${n['name']}'.startsWith('track_circuit_surface_ground'),
      );
      expect((surface['extras'] as Map)['layer'], -1);
    });

    test('lap, start/finish, the gantry over it', () {
      expect(data['id'], 'circuit');
      expect(data['closed'], isTrue);
      expect(data['joined'], isTrue);
      expect(data['laps'], 3);
      expect(data['length'], closeTo(line.length, 1e-3));
      final start = data['start']! as Map, finish = data['finish']! as Map;
      expect(start['s'], 0);
      expect(finish['centre'], start['centre']);
      expect(offSurface(v(start['centre'])).abs(), lessThan(0.01));
      final gantry = start['gantry']! as Map;
      expect(names, contains(gantry['node']));
      expect(gantry['clearance'], RoomTrack.gantryClearance);
      expect(gantry['banner'], t.banner.name);
      // (Its legs past the track's edges, either side.)
      final c = v(start['centre']);
      for (final leg in gantry['legs']! as List) {
        final p = v(leg);
        final dist = math.sqrt(math.pow(p.x - c.x, 2) + math.pow(p.z - c.z, 2));
        expect(dist, greaterThan((start['width'] as num) / 2 + 0.5));
      }
    });

    test('the grid: slots behind the line, on the surface, facing on', () {
      final grid = (data['grid']! as List).cast<Map>();
      expect(grid, hasLength(t.grid));
      final fwd = v((data['start']! as Map)['forward']);
      final c = v((data['start']! as Map)['centre']);
      for (final g in grid) {
        final p = v(g['position']);
        expect(offSurface(p).abs(), lessThan(0.01));
        expect((p - c).dot(fwd), lessThan(-2));
        expect(v(g['forward']).dot(fwd), greaterThan(0.95));
      }
      // (No two cars in one place: 3 m apart at least.)
      for (var i = 0; i < grid.length; i++) {
        for (var k = i + 1; k < grid.length; k++) {
          expect(
            (v(grid[i]['position']) - v(grid[k]['position'])).length,
            greaterThan(3),
          );
        }
      }
    });

    test('checkpoints in order round the lap, across the track', () {
      final cps = (data['checkpoints']! as List).cast<Map>();
      expect(cps.length, greaterThanOrEqualTo(t.pieces.length ~/ 2));
      var last = -1.0;
      for (final (i, cp) in cps.indexed) {
        expect(cp['index'], i);
        final s = (cp['s'] as num).toDouble();
        expect(s, greaterThan(last));
        last = s;
        final l = v(cp['left']), r = v(cp['right']);
        expect((l - r).length, closeTo((cp['width'] as num).toDouble(), 0.3));
        expect(offSurface(v(cp['centre'])).abs(), lessThan(0.01));
      }
      // (Never more than 40 m apart, round to the start again.)
      for (var i = 0; i < cps.length; i++) {
        final a = (cps[i]['s'] as num).toDouble();
        final b = i + 1 < cps.length
            ? (cps[i + 1]['s'] as num).toDouble()
            : line.length;
        expect(b - a, lessThanOrEqualTo(40.01));
      }
    });

    test('the racing line stays on the track, inside its edges', () {
      final rl = data['racingLine']! as Map;
      final pts = rl['points']! as List;
      final offs = (rl['offsets']! as List).cast<num>();
      expect(pts.length, greaterThan(line.length / 2.5));
      var off = 0;
      for (final (i, p) in pts.indexed) {
        final q = v(p);
        final n = line.nearest(q.x, q.z)!;
        final w = line.samples[n.i].width;
        expect(n.o.abs(), lessThanOrEqualTo(w / 2 - 1.2 + 0.05));
        if (offs[i].abs() > 1) off++;
        if (trackSurfaceAt(d, q.x, q.z) != null) {
          expect(offSurface(q).abs(), lessThan(0.1));
        }
      }
      // (It cuts the corners: not the middle line.)
      expect(off, greaterThan(pts.length ~/ 4));
      final centre = (data['centreLine']! as Map)['points']! as List;
      expect(centre.length, (line.length / 2).floor() + 1);
    });

    test('respawn points on the surface, never on a jump, facing on', () {
      final rs = (data['respawns']! as List).cast<Map>();
      expect(rs.length, greaterThan(line.length ~/ 15));
      for (final r in rs) {
        final p = v(r['position']);
        expect(offSurface(p).abs(), lessThan(0.01));
        final s = (r['s'] as num).toDouble();
        final q = line.sampleAt(s);
        expect(t.pieces[q.piece].kind, isNot(TrackPieceKind.jump));
        final f = v(r['forward']);
        expect(f.dot(Vector3(q.fx, 0, q.fz)), greaterThan(0.95));
        expect(
          r['yaw'],
          closeTo((math.atan2(f.x, f.z) * 180 / math.pi + 360) % 360, 0.01),
        );
      }
    });

    test('boost pads and ramps: where they are, as their nodes', () {
      final boosts = (data['boostZones']! as List).cast<Map>();
      final boosted = [
        for (final (i, p) in t.pieces.indexed)
          if (p.boost) i,
      ];
      expect([for (final b in boosts) b['piece']], boosted);
      for (final b in boosts) {
        expect(names, contains(b['node']));
        final mid = ((b['from'] as num) + (b['to'] as num)) / 2;
        final q = line.sampleAt(mid.toDouble());
        expect(v(b['forward']).dot(Vector3(q.fx, 0, q.fz)), greaterThan(0.95));
        for (final p in [...b['left'] as List, ...b['right'] as List]) {
          expect(offSurface(v(p)).abs(), lessThan(0.01));
        }
      }
      final ramps = (data['rampZones']! as List).cast<Map>();
      expect([for (final r in ramps) r['kind']], ['ramp', 'ramp', 'jump']);
      final jump = ramps.last;
      final (gapFrom, gapTo) = (
        ((jump['gap'] as List)[0] as num).toDouble(),
        ((jump['gap'] as List)[1] as num).toDouble(),
      );
      expect(
        trackSurfaceAt(
          d,
          line.sampleAt((gapFrom + gapTo) / 2).x,
          line.sampleAt((gapFrom + gapTo) / 2).z,
        ),
        isNull,
      );
      expect(v(jump['lip']).y, greaterThan(1.1));
      expect(jump['launchAngle'], inInclusiveRange(5, 40));
      expect(offSurface(v(jump['landing'])).abs(), lessThan(0.02));
    });

    test('barrier lines: each side, each style, beside the track', () {
      final bs = (data['barriers']! as List).cast<Map>();
      final styles = {for (final b in bs) b['style']};
      expect(
        styles,
        containsAll(['guardrail', 'concrete', 'tyres', 'fence', 'posts']),
      );
      expect({for (final b in bs) b['side']}, {'left', 'right'});
      for (final b in bs) {
        final st = TrackSide.values.byName(b['style'] as String);
        expect(b['solid'], st.solid);
        expect(b['height'], st.height);
        for (final p in b['points'] as List) {
          final q = v(p);
          final n = line.nearest(q.x, q.z)!;
          final w = line.samples[n.i].width;
          expect(n.o.abs(), greaterThan(w / 2));
        }
      }
    });

    test('pieces listed with their spans', () {
      final ps = (data['pieces']! as List).cast<Map>();
      expect(ps, hasLength(t.pieces.length));
      expect(ps.last['to'], closeTo(line.length, 1e-3));
      for (final (i, p) in ps.indexed) {
        expect(TrackPiece.fromJson(p), t.pieces[i]);
        expect(p['bankLaid'], closeTo(line.pieceBanks[i], 1e-3));
        if (t.pieces[i].kind == TrackPieceKind.curve) {
          expect((p['bankLaid'] as num).abs(), closeTo(t.pieces[i].bank, 0.01));
        }
      }
    });

    test('what breaks or explodes: each object node, its kind', () {
      final br = (ex['breakables']! as List).cast<Map>();
      expect(br, isNotEmpty);
      for (final b in br) {
        expect(names, contains(b['node']));
        expect(BreakTag.kinds, contains(b['kind']));
        final o = d.objects.firstWhere((o) => 'obj_${o.id}' == b['node']);
        expect(roomObjectType(o.type)!.tags.breaks!.kind, b['kind']);
        if (b['kind'] == 'explodes') expect(b['blast'], greaterThan(0));
      }
      expect(br.any((b) => b['object'] == 'tkBarrel'), isTrue);
      // (On the object's node too.)
      final barrel = nodes.firstWhere((n) => n['name'] == 'obj_barrel1');
      final breaks =
          ((barrel['extras'] as Map)['logic'] as Map)['breaks'] as Map;
      expect(breaks['kind'], 'explodes');
      expect(breaks['speed'], 3.0);
      expect(breaks['blast'], 4.5);
      // (And what it blows into, each a node of the file.)
      expect(breaks['pieces'], hasLength(10));
      for (final p in (breaks['pieces'] as List).cast<Map>()) {
        expect(names, contains(p['node']));
      }
      expect((breaks['effect'] as Map)['effect'], 'debris_metal');
    });

    test('loads back into engine3d with its ground layers', () async {
      final m = await loadGltfModel(glb, name: 'circuit');
      Node? find(Node n, String name) {
        if (n.name == name) return n;
        for (final c in n.children) {
          final f = find(c, name);
          if (f != null) return f;
        }
        return null;
      }

      final s = find(
        m.node,
        nodes.firstWhere(
              (n) => '${n['name']}'.startsWith('track_circuit_surface_ground'),
            )['name']
            as String,
      );
      expect(s, isNotNull);
      expect(s!.layer, -1);
    });
  });

  test('the props: each in the catalogue, in its group, with colourways', () {
    for (final o in trackObjects) {
      expect(roomObjectType(o.id), same(o));
      expect(o.group, 'Track');
      expect(colourwaysOf(o).length, greaterThanOrEqualTo(4));
    }
    expect(roomObjectType('sfCone')!.tags.breaks?.kind, 'knocks');
  });
}
