// The Track kit (room_kit tracks.dart) against every Car Creator body
// (car_kit): two abreast on the grid of the narrowest track, the racing
// line keeping a car inside its edges, over every ramp, crest and jump
// kicker the pieces can make without grounding, and under the gantry.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _area(List<TrackPiece> pieces, {double width = 9}) {
  const d = RoomDesign(
    name: 'Track',
    width: 240,
    depth: 240,
    floor: 'phGrass',
    outdoor: true,
  );
  return d.copyWith(
    terrain: () => RoomTerrain.flat(d),
    tracks: [
      RoomTrack(
        id: 't',
        x: 120,
        z: 20,
        width: width,
        closed: false,
        pieces: [const TrackPiece(length: 10), ...pieces],
      ),
    ],
  );
}

/// The lowest a car's underside comes to the surface rolling along [l]
/// (metres; negative: it touches): between its axles over a crest, and
/// at its bumpers in a dip or at a ramp's foot. Only where all of it is
/// on the surface (in the air over a jump's gap it is the game's).
double _leastClearance(TrackLine l, CarBody b) {
  final wb = b.wheelbase, fo = b.frontOverhang;
  final ro = b.length - fo - wb;
  var least = double.infinity;
  for (var s = ro; s + wb + fo < l.length; s += 0.1) {
    final pts = [s - ro, s, s + wb / 2, s + wb, s + wb + fo];
    final qs = [for (final p in pts) l.sampleAt(p)];
    if (qs.any((q) => q.gap)) continue;
    final ys = [for (final q in qs) q.y(0)];
    // (The car's floor: the line through its wheels' contact, lifted by
    // its clearance.)
    double floor(double at) =>
        ys[1] + (ys[3] - ys[1]) * (at - s) / wb + b.clearance;
    for (final k in [0, 2, 4]) {
      least = math.min(least, floor(pts[k]) - ys[k]);
    }
  }
  return least;
}

void main() {
  test('every body sits two abreast on the narrowest track grid', () {
    for (final w in [RoomTrack.minWidth, 6.0, 9.0, RoomTrack.maxWidth]) {
      final d = _area([const TrackPiece(length: 40)], width: w);
      final data = trackGameData(trackLinesOf(d).single);
      final grid = (data['grid']! as List).cast<Map>();
      expect(grid, isNotEmpty);
      for (final b in carBodies) {
        for (final g in grid) {
          final p = (g['position']! as List).cast<num>();
          final l = trackLinesOf(d).single;
          final n = l.nearest(p[0].toDouble(), p[2].toDouble())!;
          // (Inside the edges, with room for its mirrors.)
          expect(
            n.o.abs() + b.width / 2 + 0.1,
            lessThanOrEqualTo(w / 2),
            reason: '${b.id} on a $w m track',
          );
        }
        // (Side by side: never touching.)
        final a = (grid[0]['position']! as List).cast<num>();
        final c = (grid[1]['position']! as List).cast<num>();
        final apart = math.sqrt(
          math.pow(a[0] - c[0], 2) + math.pow(a[2] - c[2], 2),
        );
        expect(apart, greaterThan(b.width + 0.3), reason: b.id);
      }
    }
  });

  test('the racing line keeps every body inside the edges', () {
    final d = trackSample;
    final l = trackLinesOf(d).single;
    final widest = carBodies.map((b) => b.width).reduce(math.max);
    final offs = (trackRacingLine(l)['offsets']! as List).cast<num>();
    final step = (trackRacingLine(l)['spacing']! as num).toDouble();
    for (final (i, o) in offs.indexed) {
      final q = l.sampleAt(i * step);
      expect(o.abs() + widest / 2, lessThan(q.width / 2), reason: 'at $i');
    }
  });

  test('no body grounds on any ramp, crest, dip or kicker', () {
    final cases = <(String, List<TrackPiece>)>[
      for (final len in [4.0, 8.0, 14.0, 30.0, 60.0])
        for (final up in [1.0, -1.0])
          (
            'ramp $len m ${up > 0 ? 'up' : 'down'}',
            [
              TrackPiece(length: len, rise: up * TrackPiece.maxRiseFor(len)),
              TrackPiece(length: len, rise: -up * TrackPiece.maxRiseFor(len)),
              const TrackPiece(length: 10),
            ],
          ),
      for (final len in [TrackPiece.minJump, 18.0, TrackPiece.maxJump])
        for (final h in [TrackPiece.minHeight, 1.2, TrackPiece.maxHeight])
          (
            'jump $len m, ${h}m',
            [
              TrackPiece(kind: TrackPieceKind.jump, length: len, height: h),
              const TrackPiece(length: 10),
            ],
          ),
      (
        'banked 30° curve on a 20 m track',
        [
          const TrackPiece(
            kind: TrackPieceKind.curve,
            radius: 30,
            angle: 90,
            bank: 30,
          ),
          const TrackPiece(length: 10),
        ],
      ),
      ('the sample circuit', trackSample.tracks.single.pieces),
    ];
    final grounded = <String>[];
    for (final (label, pieces) in cases) {
      final l = trackLinesOf(
        _area(pieces, width: label.startsWith('banked') ? 20 : 9),
      ).single;
      for (final b in carBodies) {
        final c = _leastClearance(l, b);
        if (c <= 0) {
          grounded.add('${b.id} (clearance ${b.clearance} m) on $label: $c');
        }
      }
    }
    expect(grounded, isEmpty);
  });

  test('the gantry clears every body, with a roof load', () {
    final tallest = carBodies.map((b) => b.height).reduce(math.max);
    expect(RoomTrack.gantryClearance, greaterThan(tallest + 1.5));
    final d = trackSample;
    final data = trackGameData(trackLinesOf(d).single);
    final gantry = (data['start']! as Map)['gantry']! as Map;
    expect(gantry['clearance'], RoomTrack.gantryClearance);
  });
}
