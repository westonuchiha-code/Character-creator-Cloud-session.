/// A world of roads to measure with, not to play: [size] cells a side,
/// hills, winding loops of road that cross over and under and meet, a
/// four-lane one with slip roads, few buildings, trees. Laid by a few
/// rules and a seed: nothing here is designed.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart';

typedef _P = (double, double);

/// How high the hills are at ([x], [z]) metres in a world [half] metres
/// from its middle to its edge: up to about 100 m, low in front.
double roadWorldHill(double x, double z, double half) {
  final a = math.sin(x / 260 + 0.7) * math.cos(z / 300 - 0.4);
  final b = math.sin((x - z) / 190) * math.cos((x + 2 * z) / 420);
  final back = ((half * 0.7 - z) / (half * 1.4)).clamp(0.0, 1.0);
  final v = 50 + 32 * a + 16 * b;
  return v * (0.15 + 0.85 * back * back * (3 - 2 * back));
}

/// One loop's pieces: from [from] heading [heading] degrees, steering
/// for [way]'s points one after another, no curve tighter than [tight].
(List<RoadPiece>, List<_P>) _steer(
  _P from,
  double heading,
  List<_P> way,
  double tight,
  math.Random rnd,
) {
  final pieces = <RoadPiece>[];
  final at = <_P>[from];
  var (x, z) = from;
  var h = heading;
  for (final (tx, tz) in way) {
    for (var n = 0; n < 40; n++) {
      final dx = tx - x, dz = tz - z;
      final far = math.sqrt(dx * dx + dz * dz);
      if (far < 45) break;
      var turn = math.atan2(dx, dz) * 180 / math.pi - h;
      turn = (turn + 540) % 360 - 180;
      // (A curve to the right turns by more than 0 (about +Y seen from
      // above, the heading falls); its angles whole degrees.)
      if (turn.abs() > 4) {
        final r = tight * (1 + rnd.nextDouble() * 1.6);
        final most = math.min(80.0, 60 / r * 180 / math.pi);
        final a = turn.abs().clamp(5.0, most).roundToDouble() * turn.sign;
        pieces.add(
          RoadPiece(
            kind: RoadPieceKind.curve,
            radius: r.roundToDouble(),
            angle: -a,
          ),
        );
        final h0 = h * math.pi / 180, h1 = (h + a) * math.pi / 180;
        final rr = r.roundToDouble() * a.sign;
        x += rr * (math.cos(h0) - math.cos(h1));
        z += rr * (math.sin(h1) - math.sin(h0));
        h += a;
      } else {
        final l = math.min(60.0, math.max(20.0, far - 30)).roundToDouble();
        pieces.add(RoadPiece(length: l));
        x += math.sin(h * math.pi / 180) * l;
        z += math.cos(h * math.pi / 180) * l;
      }
      at.add((x, z));
    }
  }
  return (pieces, at);
}

/// See the library comment.
RoomDesign roadWorld({int size = 4032, int seed = 5, int? trees}) {
  final rnd = math.Random(seed);
  final half = size * RoomDesign.cell / 2;
  var d = RoomDesign(
    name: 'Road world',
    width: size,
    depth: size,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.values[1],
  );
  double hill(double x, double z) => roadWorldHill(x, z, half);
  d = d.copyWith(
    terrain: () => terrainFrom(d, hill, (x, z) {
      final sx = hill(x + 2, z) - hill(x - 2, z);
      final sz = hill(x, z + 2) - hill(x, z - 2);
      return sx * sx + sz * sz > 1.6
          ? 'phDirt'
          : math.sin(x / 61) + math.cos(z / 47) > 1.55
          ? 'phLitter'
          : 'phGrass';
    }),
  );
  (int, int) cell(double x, double z) => (
    ((x + half) / RoomDesign.cell).round(),
    ((z + half) / RoomDesign.cell).round(),
  );

  // The loops: each round its own middle, in and out as it goes.
  final streets = <RoomStreet>[];
  final k = half / 1008;
  final loops = [
    // (middle x, z, size across, deep, how far in and out, waves, lanes)
    (0.0, 60.0, 760.0, 700.0, 0.10, 3, 4),
    (-380.0, -330.0, 480.0, 500.0, 0.22, 6, 2),
    (400.0, -300.0, 470.0, 540.0, 0.25, 7, 2),
    (-330.0, 420.0, 520.0, 440.0, 0.20, 5, 2),
    (420.0, 430.0, 460.0, 430.0, 0.24, 6, 2),
    (20.0, -60.0, 420.0, 640.0, 0.20, 5, 2),
  ];
  for (final (i, (mx, mz, rx, rz, wob, waves, lanes)) in loops.indexed) {
    _P point(double t) {
      final w = 1 + wob * math.sin(waves * t + i);
      return (
        ((mx + rx * w * math.cos(t)) * k).clamp(-half + 60, half - 60),
        ((mz + rz * w * math.sin(t)) * k).clamp(-half + 60, half - 60),
      );
    }

    final n = (28 * k).round();
    final start = point(0);
    final (px, pz) = point(2 * math.pi / n);
    // (Its heading in steps of 15.)
    final h =
        (math.atan2(px - start.$1, pz - start.$2) * 180 / math.pi / 15)
            .round() *
        15;
    final (cx, cz) = cell(start.$1, start.$2);
    final from = d.cellCentre(cx, cz);
    final (pieces, _) = _steer(
      from,
      h.toDouble(),
      [for (var j = 1; j < n; j++) point(2 * math.pi * j / n)],
      lanes == 4 ? 70 : 22,
      rnd,
    );
    streets.add(
      RoomStreet(
            id: lanes == 4 ? 'hw' : 'r$i',
            points: [(cx, cz)],
            heading: h % 360,
            walk: 0,
            kerb: lanes == 4 ? 0.15 : 0.12,
            style: StreetStyle.plain,
            centre: lanes == 4 ? StreetLine.none : StreetLine.dashed,
            edges: true,
            crossings: false,
            rails: i.isEven ? StreetRails.none : StreetRails.both,
          )
          .withLanes(
            forward: lanes ~/ 2,
            backward: lanes ~/ 2,
            lane: 3.5,
            median: lanes == 4 ? 3 : 0,
            // (Its pieces after: withLanes fits it to a 100 m area's few.)
          )
          .copyWith(pieces: pieces),
    );
  }
  d = d.copyWith(streets: streets);

  // Where two cross: the later one goes over, every third meets level.
  final net = StreetNet.of(d);
  final lifts = [for (final s in streets) List.filled(s.pieces.length, 0.0)];
  final decks = [for (final _ in streets) <int>{}];
  var crossing = 0;
  for (var b = 1; b < streets.length; b++) {
    var s = 40.0;
    var before = true;
    for (; s < net.length(b) - 80; s += 2) {
      final (x, z, _, _) = net.frameAt(b, s);
      var on = false;
      for (var a = 0; a < b; a++) {
        if (net.roadOf(a, x, z) < 0) on = true;
      }
      if (on && !before && crossing++ % 3 != 2) {
        // (The piece it is on and both beside are its bridge.)
        var at = 0.0, p = 0;
        for (; p < streets[b].pieces.length - 1; p++) {
          final l = streets[b].pieces[p].lengthM;
          if (s < at + l) break;
          at += l;
        }
        if (p > 3 && p < streets[b].pieces.length - 4) {
          if (decks[b].every((q) => (q - p).abs() > 6)) {
            decks[b].add(p);
          }
        }
      }
      before = on;
    }
    for (final p in decks[b]) {
      // (Up 6.4 m over the pieces before it, down over those after.)
      for (final (way, dir) in [(-1, 1.0), (1, -1.0)]) {
        var left = 6.4;
        for (var q = p + way; q > 0 && q < lifts[b].length - 1; q += way) {
          final most = RoadPiece.maxRiseFor(streets[b].pieces[q].lengthM) * 0.6;
          final v = math.min(left, most);
          lifts[b][q] += v * dir;
          left -= v;
          if (left < 0.01) break;
        }
      }
    }
  }
  final laid = <RoomStreet>[
    for (final (i, s) in streets.indexed)
      s.copyWith(
        pieces: [
          for (final (j, p) in s.pieces.indexed)
            p.copyWith(rise: lifts[i][j], bridge: decks[i].contains(j)),
        ],
      ),
  ];
  // Slip roads off the four-lane one, some leaving, some joining.
  for (var j = 0; j < 10; j++) {
    final on = j.isOdd;
    final at = net.length(0) * (j + 1) / 12;
    laid.add(
      RoomStreet(
        id: 'slip$j',
        points: const [(100, 100)],
        walk: 0,
        kerb: 0.15,
        style: StreetStyle.plain,
        centre: StreetLine.none,
        edges: true,
        crossings: false,
        slip: RoadSlip(
          street: 'hw',
          at: at,
          kind: on ? SlipKind.on : SlipKind.off,
        ),
        pieces: [
          RoadPiece(
            kind: RoadPieceKind.curve,
            radius: 60,
            angle: on ? -30 : 30,
          ),
          const RoadPiece(length: 60),
          RoadPiece(
            kind: RoadPieceKind.curve,
            radius: 60,
            angle: on ? 30 : -30,
          ),
          const RoadPiece(length: 30),
        ],
      ).withLanes(forward: 1, backward: 0, lane: 3.75),
    );
  }
  d = d.copyWith(streets: laid);

  // Things by the roads and out on the hills, off every road.
  final roads = StreetNet.of(d);
  final objects = <PlacedObject>[];
  final buildings = <AreaBuilding>[];
  final wanted = trees ?? (2400 * k * k).round();
  const kinds = ['ntTreePine', 'ntTreeSpread', 'ntTreePine', 'ntBushRound'];
  for (var n = 0; n < wanted * 3 && objects.length < wanted; n++) {
    final x = (rnd.nextDouble() * 2 - 1) * (half - 12);
    final z = (rnd.nextDouble() * 2 - 1) * (half - 12);
    final off = roads.paved(x, z);
    if (off < 6 || (off > 120 && n.isEven)) continue;
    final (cx, cz) = cell(x, z);
    objects.add(
      PlacedObject(id: 't$n', type: kinds[n % kinds.length], x: cx, z: cz),
    );
  }
  for (var i = 1; i < laid.length && i < 6; i++) {
    for (var s = 120.0; s < roads.length(i) - 60; s += 700) {
      final (x, z, fx, fz) = roads.frameAt(i, s);
      final (px, pz) = (x - fz * 22, z + fx * 22);
      if (px.abs() > half - 30 || pz.abs() > half - 30) continue;
      if (roads.paved(px, pz) < 14) continue;
      final (cx, cz) = cell(px - 7, pz - 7);
      buildings.add(
        BuildingType.values[buildings.length % BuildingType.values.length].make(
          'b${buildings.length}',
          cx,
          cz,
        ),
      );
    }
  }
  return repairRoom(d.copyWith(objects: objects, buildings: buildings));
}
