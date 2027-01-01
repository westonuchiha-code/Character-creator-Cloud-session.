// A sky track as big as a racing game wants: a closed 3 km lap with
// 160 m of fall, a corkscrew over itself and a jump, and a 2.2 km stage
// off a mountain top, over a sea, to its beach. They lay without a fault, stay
// light, and a world's tiles hold all of the lap.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'sky_big_area.dart';
import 'world_files.dart';

void main() {
  test('a 3 km lap: closed, over itself, light, whole in the tiles', () {
    final d = withTimeOfDay(bigSkyArea(), DayTime.day);
    final t = d.tracks.single;
    final l = trackLinesOf(d).single;
    expect(RoomDesign.fromJson(d.toJson()), d);
    expect(l.joined, isTrue);
    expect(l.length, closeTo(3000, 10));
    expect(trackProblem(d, t), isNull);
    final hs = [for (final q in l.samples) q.base];
    expect(hs.first, closeTo(hs.last, 0.01));
    expect(hs.reduce(math.max) - hs.reduce(math.min), closeTo(160, 2));
    // (The corkscrew: out over where it went in, a deck's room under.)
    final spans = l.pieceSpans;
    final over = l.sampleAt(spans[4].$1 + 0.1);
    final under = l.sampleAt(spans[5].$2 - 0.1);
    expect((over.x - under.x).abs() + (over.z - under.z).abs(), lessThan(1));
    expect(over.base - under.base, closeTo(26, 0.5));

    final whole = <String, (int, double)>{};
    final tiles = <String, (int, double)>{};
    void add(Map<String, (int, double)> to, Iterable<ReadMesh> all) {
      for (final m in all) {
        if (!m.top.startsWith('track_')) continue;
        final (n, a) = to[m.node] ?? (0, 0.0);
        to[m.node] = (n + m.triangles, a + m.area);
      }
    }

    add(whole, readMeshes(exportRoomGlb(d)));
    final world = WorldFiles(d, times: ['night']);
    for (final e in world.files.entries) {
      if (e.key.startsWith('tiles/') && !e.key.contains('.night')) {
        add(tiles, readMeshes(e.value));
      }
    }
    expect(tiles.keys.toSet(), whole.keys.toSet());
    var triangles = 0;
    for (final k in whole.keys) {
      final (n, a) = whole[k]!;
      triangles += n;
      expect(tiles[k]!.$2, closeTo(a, a * 1e-4 + 1e-3), reason: k);
    }
    expect(triangles / l.length, lessThan(50));
    // The light versions have the deck too, at its height, by day and by
    // night: along the lap, something of the far tile and of the far
    // block is where the deck is.
    final far = <String, List<(double, double, double)>>{};
    for (final (kind, entries) in [
      ('tile', world.tiles),
      ('block', (world.map['farBlocks']! as List).cast<Map>()),
    ]) {
      for (final t in entries) {
        final at = (t['at'] as List).cast<num>();
        final f = kind == 'tile' ? t['far'] as Map : t;
        for (final m in readMeshes(world.files[f['file']]!)) {
          if (m.top != 'far_track') continue;
          (far[kind] ??= []).addAll([
            for (var i = 0; i < m.positions.length; i += 3)
              (
                m.positions[i] + at[0],
                m.positions[i + 1] + 0.0,
                m.positions[i + 2] + at[2],
              ),
          ]);
        }
      }
    }
    for (final (kind, reach) in [('tile', 11.0), ('block', 15.0)]) {
      for (var s = 5.0; s < l.length; s += 40) {
        final q = l.sampleAt(s);
        if (!q.float || q.gap || q.hold > 0) continue;
        final (x, y, z) = q.at(0);
        expect(
          far[kind]!.any(
            (p) =>
                (p.$2 - y).abs() < 6 &&
                math.pow(p.$1 - x, 2) + math.pow(p.$3 - z, 2) < reach * reach,
          ),
          isTrue,
          reason: '$kind at ${s.round()} m',
        );
      }
    }
    // (No tile heavy to load.)
    for (final t in world.tiles) {
      expect(t['bytes'], lessThan(2500000), reason: '${t['id']}');
    }
    final data = (world.map['tracks']! as List).single as Map;
    expect(((data['sky'] as Map)['openEdges'] as List), hasLength(4));
    for (final r in (data['respawns'] as List).cast<Map>()) {
      final p = (r['position'] as List).cast<num>();
      final n = l.samples
          .map(
            (q) =>
                (Vector3(q.x, q.y(0), q.z) -
                        Vector3(p[0] + 0.0, p[1] + 0.0, p[2] + 0.0))
                    .length,
          )
          .reduce(math.min);
      expect(n, lessThan(0.8));
      expect(r['fallY'], lessThan(p[1] - 4));
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test(
    'a 2.2 km stage: off a 160 m mountain, over a sea, down to its beach',
    () {
      const curve = TrackPieceKind.curve;
      final flat = RoomDesign(
        name: 'Ribbon',
        width: 960,
        depth: 3840,
        floor: 'phGrass',
        outdoor: true,
      );
      final d = repairRoom(
        flat.copyWith(
          // (A mountain 160 m high, its top level round the start.)
          terrain: () {
            final f = RoomTerrain.flat(flat);
            final h = f.heights.sublist(0);
            for (var j = 0; j < f.nz; j++) {
              for (var i = 0; i < f.nx; i++) {
                final dx = i / (f.nx - 1) * flat.widthM - 240;
                final dz = j / (f.nz - 1) * flat.depthM - 30;
                final away = math.sqrt(dx * dx + dz * dz);
                final k = ((away - 45) / 330).clamp(0.0, 1.0);
                h[j * f.nx + i] = 160 * (1 - k * k * (3 - 2 * k));
              }
            }
            return RoomTerrain(nx: f.nx, nz: f.nz, heights: h);
          },
          waters: const [
            RoomWater(
              id: 'sea',
              points: [(480, 2000)],
              width: 460,
              length: 900,
            ),
          ],
          tracks: const [
            RoomTrack(
              id: 'ribbon',
              x: 480,
              z: 60,
              width: 16,
              closed: false,
              left: TrackSide.none,
              right: TrackSide.none,
              floats: true,
              sky: TrackSky(support: TrackSupport.cables),
              pieces: [
                TrackPiece(length: 60, floats: false),
                TrackPiece(length: 200, rise: -20),
                TrackPiece(length: 200, rise: -20),
                TrackPiece(kind: curve, radius: 200, angle: 30, bank: 10),
                TrackPiece(kind: curve, radius: 200, angle: -30, bank: 10),
                TrackPiece(kind: TrackPieceKind.jump, length: 50, height: 3.5),
                TrackPiece(length: 100, rise: -12),
                TrackPiece(
                  kind: curve,
                  radius: 55,
                  angle: 180,
                  bank: 20,
                  rise: -12.5,
                ),
                TrackPiece(
                  kind: curve,
                  radius: 55,
                  angle: 180,
                  bank: 20,
                  rise: -12.5,
                ),
                TrackPiece(length: 200, rise: -22),
                TrackPiece(length: 200, rise: -22),
                TrackPiece(length: 200, rise: -20),
                TrackPiece(length: 200, rise: -19),
                TrackPiece(length: 160, floats: false),
              ],
            ),
          ],
        ),
      );
      final l = trackLinesOf(d).single;
      expect(trackProblem(d, d.tracks.single), isNull);
      expect(l.length, inInclusiveRange(2050, 2250));
      expect(l.samples.first.base - l.samples.last.base, closeTo(160, 0.5));
      for (var i = 1; i < l.samples.length; i++) {
        final a = l.samples[i - 1], b = l.samples[i];
        expect((b.base - a.base).abs(), lessThan((b.s - a.s) * 0.225 + 0.01));
      }
      final j = glbJson(exportRoomGlb(d));
      final sky =
          ((((j['extras']! as Map)['tracks'] as List).single as Map)['sky'])
              as Map;
      final run = (sky['stretches'] as List).single as Map;
      // (Off the mountain a little below its peak.)
      expect(run['highest'], closeTo(159, 1));
      expect(run['overLand'], greaterThan(60));
      expect(sky['supports'], isNotEmpty);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
