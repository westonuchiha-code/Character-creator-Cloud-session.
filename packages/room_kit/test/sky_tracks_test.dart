// Tracks in the sky (sky_tracks.dart, sky_track_build.dart): their
// heights run smoothly, meet the ground where they leave it and come
// down, close a loop; the land under them is left as it is; decks keep
// clear of each other and of what holds them up; every look and support
// is saved and is in the .glb and in a world's tiles, with the open
// edges, the respawn points and how far down is a fall; a track on the
// ground is as it was.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_files.dart';

RoomDesign _area(RoomTrack t, {int size = 200}) {
  final d = RoomDesign(
    name: 'Sky',
    width: size,
    depth: size,
    floor: 'phGrass',
    outdoor: true,
  );
  return d.copyWith(terrain: () => RoomTerrain.flat(d), tracks: [t]);
}

/// A loop on the ground whose far side runs through the air.
const _over = RoomTrack(
  id: 'o',
  x: 30,
  z: 60,
  width: 8,
  sky: TrackSky(support: TrackSupport.pylons),
  pieces: [
    TrackPiece(length: 40),
    TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: -90),
    TrackPiece(length: 30, rise: 5, floats: true),
    TrackPiece(length: 10, floats: true),
    TrackPiece(length: 10, floats: true),
    TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: -90),
    TrackPiece(length: 40),
    TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: -90),
    TrackPiece(length: 50),
    TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: -90),
  ],
);

/// The steps of [l]'s surface along it: no jump up or down but at a
/// jump piece's own gap.
void _smooth(TrackLine l) {
  final q = l.samples;
  for (var i = 1; i < q.length; i++) {
    final a = q[i - 1], b = q[i];
    if (a.gap || b.gap) continue;
    final ds = b.s - a.s;
    if (l.track.pieces[b.piece].kind == TrackPieceKind.jump) continue;
    expect(
      (b.base + b.lift - a.base - a.lift).abs(),
      lessThan(ds * math.tan((TrackPiece.maxGrade + 1) * math.pi / 180) + 0.02),
      reason: 'at ${b.s.toStringAsFixed(1)} m, piece ${b.piece}',
    );
  }
}

int _triangles(RoomPart p) =>
    (p.mesh?.triangleCount ?? 0) +
    p.children.fold(0, (n, c) => n + _triangles(c));

void main() {
  final d = skyTrackSample;
  final t = d.tracks.single;
  final line = trackLinesOf(d).single;

  test('the sample: down from the sky to the ground, nothing wrong', () {
    expect(trackProblem(d, t), isNull);
    expect(repairRoom(d), d);
    expect(RoomDesign.fromJson(d.toJson()), d);
    _smooth(line);
    final q = line.samples;
    expect(q.first.base, closeTo(t.sky.height, 0.01));
    expect(q.last.base, closeTo(0, 0.02));
    // (Downhill: never up but over its jump.)
    for (var i = 1; i < q.length; i++) {
      expect(q[i].base, lessThan(q[i - 1].base + 0.02), reason: '${q[i].s}');
    }
    // (Under itself, with room for the cars.)
    var least = double.infinity;
    for (final a in q) {
      for (final b in q) {
        if ((a.s - b.s).abs() < 40) continue;
        if (math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.z - b.z, 2)) < 3) {
          least = math.min(least, (a.base - b.base).abs());
        }
      }
    }
    expect(least, inInclusiveRange(skyClearance + 1, 20));
  });

  test('off the ground and back, piece by piece; the land left alone', () {
    final a = _area(_over);
    final l = trackLinesOf(a).single;
    expect(l.joined, isTrue);
    expect(trackProblem(a, a.tracks.single), isNull);
    _smooth(l);
    expect(l.samples.map((q) => q.base).reduce(math.max), greaterThan(3));
    expect(l.samples.where((q) => q.float).map((q) => q.piece).toSet(), {
      2, 3, 4, //
    });
    // (On a hill, the land under the middle of it is the hill's own.)
    final hill = a.copyWith(
      terrain: () {
        final f = a.terrain!;
        return RoomTerrain(
          nx: f.nx,
          nz: f.nz,
          heights: f.heights.sublist(0)
            ..setAll(0, [
              for (var i = 0; i < f.heights.length; i++)
                math.sin((i % f.nx) * 0.13) * 1.1,
            ]),
        );
      },
    );
    final bare = hill.copyWith(tracks: const []);
    final hl = trackLinesOf(hill).single;
    _smooth(hl);
    var under = 0;
    for (final q in hl.samples) {
      if (!q.float || q.hold > 0) continue;
      // (Not by a ground piece's own bank.)
      if (hl.samples.any(
        (o) =>
            o.hold > 0 &&
            math.sqrt(math.pow(o.x - q.x, 2) + math.pow(o.z - q.z, 2)) < 10.5,
      )) {
        continue;
      }
      final gx = (q.x + hill.widthM / 2) / RoomDesign.cell;
      final gz = (q.z + hill.depthM / 2) / RoomDesign.cell;
      expect(soilAtGrid(hill, gx, gz), soilAtGrid(bare, gx, gz));
      under++;
    }
    expect(under, greaterThan(2));
  });

  test('a loop all in the air closes on itself', () {
    final a = _area(
      _over.copyWith(
        floats: true,
        pieces: [
          for (final p in _over.pieces) p.copyWith(floats: () => null, rise: 0),
        ],
      ),
    );
    final l = trackLinesOf(a).single;
    expect(l.joined, isTrue);
    expect(trackProblem(a, a.tracks.single), isNull);
    expect(l.samples.first.base, closeTo(24, 0.01));
    expect(l.samples.last.base, closeTo(l.samples.first.base, 0.01));
    _smooth(l);
  });

  test('what does not work is said: steep, into the land, too close', () {
    String? of(List<TrackPiece> p, double h, [int z = 30]) {
      final a = _area(
        RoomTrack(
          id: 'p',
          x: 100,
          z: z,
          width: 8,
          closed: false,
          floats: true,
          sky: TrackSky(height: h),
          pieces: p,
        ),
      );
      return trackProblem(a, a.tracks.single);
    }

    expect(
      of(const [
        TrackPiece(length: 20),
        TrackPiece(length: 12, floats: false),
      ], 30),
      contains('steep'),
    );
    expect(
      of(const [
        TrackPiece(length: 20),
        TrackPiece(length: 40, rise: -7),
        TrackPiece(length: 20),
      ], 5),
      contains('into the land'),
    );
    const round = TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 14,
      angle: 180,
      rise: -1,
    );
    expect(of(const [round, round, round], 30, 80), contains('over the other'));
  });

  test('what holds it up stands clear of every deck, in every kind', () {
    for (final s in TrackSupport.values) {
      final a = d.copyWith(
        tracks: [t.copyWith(sky: t.sky.copyWith(support: s))],
      );
      final l = trackLinesOf(a).single;
      final all = skySupports(l);
      final holding = [
        for (final x in all)
          if (x.kind != 'cloud') x,
      ];
      expect(holding.isEmpty, s == TrackSupport.none, reason: s.label);
      expect(all.where((x) => x.kind == 'cloud'), isNotEmpty);
      for (final x in all) {
        final (lo, hi) = switch (x.kind) {
          'pylon' || 'mast' => (x.at.$2, x.top - 0.2),
          _ => (x.at.$2 - x.size * 0.7, x.at.$2 + x.size * 0.7),
        };
        for (final q in l.samples) {
          if (x.kind == 'pylon' && (q.s - x.s).abs() < 14) continue;
          final away = math.sqrt(
            math.pow(q.x - x.at.$1, 2) + math.pow(q.z - x.at.$3, 2),
          );
          if (away > q.width / 2) continue;
          final y = q.y(0);
          expect(
            hi < y - 0.3 || lo > y + 3,
            isTrue,
            reason: '${x.kind} at ${x.s.round()} m, deck at ${q.s.round()} m',
          );
        }
      }
    }
    final none = d.copyWith(
      tracks: [t.copyWith(sky: t.sky.copyWith(clouds: false))],
    );
    expect(
      skySupports(trackLinesOf(none).single).where((x) => x.kind == 'cloud'),
      isEmpty,
    );
  });

  test('every look: its own parts, light, its colours changeable', () {
    for (final look in TrackSkyLook.values) {
      expect(trackSkyColourways[look]!.length, greaterThanOrEqualTo(4));
      final a = d.copyWith(
        tracks: [t.copyWith(sky: TrackSky(look: look, height: 33))],
      );
      expect(RoomDesign.fromJson(a.toJson()), a);
      RoomPart track(RoomDesign x) =>
          buildRoomModel(x).root.all
              .firstWhere((p) => p.name == 'track_skyrun');
      final p = track(a);
      final names = [for (final c in p.children) c.name];
      expect(names, contains('track_skyrun_sky_lights'));
      expect(names, contains('track_skyrun_sky_glow'));
      expect(names.any((n) => n.contains('_sky_surface_')), isTrue);
      final per = _triangles(p) / trackLinesOf(a).single.length;
      expect(per, lessThan(60), reason: '${look.label}: triangles a metre');
      final dark = track(
        a.copyWith(
          tracks: [t.copyWith(sky: TrackSky(look: look, lights: false))],
        ),
      );
      expect(
        dark.children.map((c) => c.name),
        isNot(contains('track_skyrun_sky_glow')),
      );
      final red = a.copyWith(
        tracks: [
          t.copyWith(sky: TrackSky(look: look, height: 33, deck: 0xFFCC1122)),
        ],
      );
      expect(exportRoomGlb(red), isNot(exportRoomGlb(a)));
    }
  });

  group('the .glb read back', () {
    final j = glbJson(exportRoomGlb(d));
    final ex = j['extras']! as Map;
    final data = (ex['tracks']! as List).single as Map;
    final sky = data['sky']! as Map;
    Vector3 v(Object? p) {
      final l = (p! as List).cast<num>();
      return Vector3(l[0].toDouble(), l[1].toDouble(), l[2].toDouble());
    }

    test('the deck, its lights, balloons and clouds are nodes', () {
      final names = {
        for (final n in (j['nodes']! as List).cast<Map>()) n['name'],
      };
      for (final n in const [
        'sky_surface_trackclear',
        'sky_lights',
        'sky_glow',
        'sky_supports',
        'sky_clouds',
        'sky_lines',
      ]) {
        expect(names, contains('track_skyrun_$n'));
      }
      expect(RoomDesign.fromJson(ex['design']), d);
      final m = (j['materials']! as List).cast<Map>().firstWhere(
        (m) => m['name'] == trackClearMaterial,
      );
      expect(m['alphaMode'], 'BLEND');
      expect(m['doubleSided'], isTrue);
      expect((m['extras'] as Map)['clear'], isA<Map<String, Object?>>());
    });

    test('its stretch, open edges and what holds it up', () {
      expect(sky['look'], 'plastic');
      expect((sky['colours'] as Map)['deck'], startsWith('#'));
      final s = (sky['stretches'] as List).single as Map;
      expect(s['highest'], greaterThan(32));
      expect(s['lowest'], lessThan(1));
      final edges = (sky['openEdges'] as List).cast<Map>();
      expect(edges.map((e) => e['side']).toSet(), {'left', 'right'});
      for (final e in edges) {
        for (final p in e['points'] as List) {
          final n = line.samples
              .map((q) {
                final o = q.width / 2 + skyRim;
                final (x, y, z) = q.at(e['side'] == 'right' ? o : -o);
                return (Vector3(x, y, z) - v(p)).length;
              })
              .reduce(math.min);
          expect(n, lessThan(0.01));
        }
      }
      expect(sky['supports'], isNotEmpty);
    });

    test('respawns, checkpoints and the racing line are up on the deck', () {
      for (final r in (data['respawns'] as List).cast<Map>()) {
        final p = v(r['position']);
        final q = line.samples.reduce(
          (a, b) =>
              (Vector3(a.x, a.y(0), a.z) - p).length <
                  (Vector3(b.x, b.y(0), b.z) - p).length
              ? a
              : b,
        );
        expect((q.y(0) - p.y).abs(), lessThan(0.4));
        expect(q.gap, isFalse);
        if (q.float) expect(r['fallY'], lessThan(p.y - 4));
      }
      final top = v(((data['racingLine'] as Map)['points'] as List).first);
      expect(top.y, greaterThan(32));
      expect(data['checkpoints'], isNotEmpty);
    });
  });

  test('a world\'s tiles hold all of it, day and night', () {
    final files = <String, Uint8List>{};
    final day = withTimeOfDay(d, DayTime.day);
    final map = exportRoomWorld(
      day,
      write: (p, b) => files[p] = b,
      read: (p) => files[p]!,
      tileSize: 32,
      times: ['night'],
    );
    expect(((map['tracks'] as List).single as Map)['sky'], isNotNull);
    // (As much of each part as the area exported whole.)
    Map<String, double> areas(Iterable<ReadMesh> all) {
      final out = <String, double>{};
      for (final m in all) {
        if (!m.top.startsWith('track_')) continue;
        out[m.node] = (out[m.node] ?? 0) + m.area;
      }
      return out;
    }

    final whole = areas(readMeshes(exportRoomGlb(day)));
    final cut = areas([
      for (final e in files.entries)
        if (e.key.endsWith('.glb') && !e.key.contains('.night.'))
          ...readMeshes(e.value),
    ]);
    expect(
      whole.keys.where((k) => k.contains('_sky_')),
      hasLength(greaterThan(6)),
    );
    expect(cut.keys.toSet(), whole.keys.toSet());
    for (final k in whole.keys) {
      expect(cut[k], closeTo(whole[k]!, whole[k]! * 1e-4 + 1e-3), reason: k);
    }
    expect(files.keys.where((k) => k.contains('.night.')), isNotEmpty);
  });

  test('a ground track says nothing of the sky', () {
    final j = trackSample.tracks.single.toJson();
    expect(j.containsKey('floats'), isFalse);
    expect(j.containsKey('sky'), isFalse);
    expect(trackGameData(trackLinesOf(trackSample).single)['sky'], isNull);
  });
}
