// A road line made into a Room Creator area (an ordinary RoomDesign): one
// street, one road piece a straight or bend, the land shaped round it, and
// enough trees and blocks to read the space by.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:room_kit/room_kit.dart';

import 'land.dart';
import 'race_tracks.dart';
import 'road_line.dart';

class BuiltTrack {
  BuiltTrack(this.track, this.design, this.land, this.centre, this.notes);
  final RaceTrack track;
  final RoomDesign design;
  final Land land;

  /// The area's middle in the track's own metres (its frame's).
  final (double, double) centre;

  /// What the kit's limits would change or refuse, exactly.
  final List<String> notes;

  /// The road's middle line in the area's metres, a point every [step].
  List<RoadPoint> points([double step = 1]) {
    final net = streetNetOf(design);
    final base = _start(track) - _bed(track);
    final n = (net.length(0) / step).round();
    return [
      for (var k = 0; k <= n; k++)
        () {
          final s = net.length(0) * k / n;
          final (x, z, _, _) = net.frameAt(0, s);
          return (x: x, z: z, y: base + net.elevAt(0, s) + _bed(track), s: s);
        }(),
    ];
  }
}

double _start(RaceTrack t) => t.line.heightAt(0) - t.base;

/// The land's height under the road's middle: the street's own height is
/// the land's under it and its pieces' rises on top, so the land there is
/// kept at the road's first height the whole way and the rises are the
/// whole of the road's shape (the kit then cuts or fills under the road).
double _bed(RaceTrack t) => _start(t);

/// The line's pieces as the kit's.
List<RoadPiece> roadPieces(RoadLine line, List<String> notes) {
  final out = <RoadPiece>[];
  for (final p in line.pieces) {
    final rise = p.y1 - p.y0;
    final piece = p.radius == 0
        ? RoadPiece(length: p.length, rise: rise)
        : RoadPiece(
            kind: RoadPieceKind.curve,
            radius: p.radius,
            angle: p.angle,
            rise: rise,
          );
    final kept = piece.fitted;
    void changed(String what, double from, double to) {
      if ((from - to).abs() < 1e-6) return;
      notes.add(
        'at ${p.s.round()} m: $what ${from.toStringAsFixed(2)} would become '
        '${to.toStringAsFixed(2)}',
      );
    }

    changed('length', piece.length, kept.length);
    changed('radius', piece.radius, kept.radius);
    changed('angle', piece.angle, kept.angle);
    changed('rise', piece.rise, kept.rise);
    // (A piece's slope at a joint can be steeper than its own limit only
    // when its neighbour's is.)
    out.add(piece);
  }
  return out;
}

/// [t] as an area; [things]: with trees and blocks.
BuiltTrack buildTrack(RaceTrack t, {bool things = true}) {
  final notes = <String>[];
  final line = t.line;
  // The area round it: whole 16 m squares of land, the road's start in the
  // middle of a cell.
  var x0 = 1e9, z0 = 1e9, x1 = -1e9, z1 = -1e9;
  for (var s = 0.0; s <= line.length; s += 2) {
    final (x, z, _) = line.at(s);
    x0 = math.min(x0, x);
    x1 = math.max(x1, x);
    z0 = math.min(z0, z);
    z1 = math.max(z1, z);
  }
  int size(double a, double b) => ((b - a + 2 * t.margin) / 16).ceil() * 16;
  final w = size(x0, x1), d = size(z0, z1);
  const cell = RoomDesign.cell;
  final (sx, sz, sh) = line.at(0);
  final cx = ((sx - ((x0 + x1) / 2 - w / 2)) / cell).floor();
  final cz = ((sz - ((z0 + z1) / 2 - d / 2)) / cell).floor();
  // (The area's middle: where the start's cell puts it.)
  final ox = sx - ((cx + 0.5) * cell - w / 2);
  final oz = sz - ((cz + 0.5) * cell - d / 2);

  final heading = ((180 - sh) % 360).round();
  if (heading % 15 != 0) {
    notes.add('starts on heading $heading, the kit turns in steps of 15');
  }
  final pieces = roadPieces(line, notes);
  final street = RoomStreet(
    id: t.id,
    points: [(cx, cz)],
    heading: heading,
    walk: 0,
    kerb: 0.1,
    style: StreetStyle.plain,
    centre: StreetLine.dashed,
    edges: true,
    crossings: false,
    rails: t.rails,
    speed: RoadSpeed.main,
    width: t.width,
    pieces: pieces,
  );
  final land = Land(w + 1, d + 1, ox - w / 2, oz - d / 2, 1);
  // The road exactly as the kit lays it, on flat ground.
  final bare = RoomDesign(
    name: t.name,
    width: w * 2,
    depth: d * 2,
    outdoor: true,
    floor: t.race == 6 ? 'phGrass' : 'phMeadow',
    streets: [street],
  );
  final net = streetNetOf(bare);
  final length = net.length(0);
  if ((length - line.length).abs() > 0.01) {
    notes.add('the kit makes it $length m, not ${line.length}');
  }
  final road = <RoadPoint>[
    for (var s = 0.0; s <= length; s += 0.5)
      () {
        final (x, z, _, _) = net.frameAt(0, s);
        return (x: x + ox, z: z + oz, y: _start(t) + net.elevAt(0, s), s: s);
      }(),
  ];
  land.shape(
    road,
    t.width / 2,
    (x, z) => t.country(x, z) - t.base,
    shape: t.shape,
    hold: t.hold == null
        ? null
        : (x, z) {
            final h = t.hold!(x, z);
            return h == null ? null : h - t.base;
          },
  );
  final (nx, nz) = (land.nx, land.nz);
  final heights = Float32List.fromList(land.height);
  for (var q = 0; q < heights.length; q++) {
    heights[q] = (heights[q] * 100).round() / 100;
    if (land.off[q] < 2.2) heights[q] = _bed(t);
  }
  var lo = 1e9, hi = -1e9;
  for (var q = 0; q < heights.length; q++) {
    lo = math.min(lo, land.height[q]);
    hi = math.max(hi, land.height[q]);
  }
  notes.add('land ${lo.toStringAsFixed(1)} to ${hi.toStringAsFixed(1)} m');
  // The ground: rock on what is steep, the base ground elsewhere. (Every
  // 8 m square where two grounds meet is a picture of its own in the
  // export, so they meet in as few as can be: patches of rock smaller than
  // that are left out.)
  // (Only grounds that bend: painted in one that may not, the kit levels
  // the land in planes, the road's bed with it.)
  const grounds = ['wlDryRock'];
  assert(grounds.every(groundBends) && groundBends(bare.floor));
  final n = nx * nz;
  final steep = Float32List(n);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      double h(int a, int b) =>
          land.height[(j + b).clamp(0, nz - 1) * nx + (i + a).clamp(0, nx - 1)];
      final gx = (h(1, 0) - h(-1, 0)) / 2, gz = (h(0, 1) - h(0, -1)) / 2;
      // (Not the cliffs round the outside: far off, and long.)
      if (math.min(math.min(i, nx - 1 - i), math.min(j, nz - 1 - j)) < 28) {
        continue;
      }
      steep[j * nx + i] =
          math.sqrt(gx * gx + gz * gz) +
          landNoise((land.x0 + i) / 9, (land.z0 + j) / 9, 9) * 0.1;
    }
  }
  final paint = Uint8List(n);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final q = j * nx + i;
      // (Its square's own: how much of it is steep.)
      final ci = math.min(i ~/ 8, (nx - 2) ~/ 8) * 8;
      final cj = math.min(j ~/ 8, (nz - 2) ~/ 8) * 8;
      var most = 0;
      for (var b = -4; b <= 12; b += 2) {
        for (var a = -4; a <= 12; a += 2) {
          final p = (cj + b).clamp(0, nz - 1) * nx + (ci + a).clamp(0, nx - 1);
          if (steep[p] > 0.85) most++;
        }
      }
      // (Only faces that fill much of a square, and near enough the road to
      // be looked at: each such picture is a draw of its own too.)
      final int mid = math.min(nz - 1, cj + 4) * nx + math.min(nx - 1, ci + 4);
      if (most < (land.off[mid] < t.width / 2 + 16 ? 10 : 34)) continue;
      if (land.off[mid] > t.width / 2 + 34) continue;
      // (Nor a drop under the road, that no driver sees.)
      if (land.near[mid] >= 0 &&
          land.off[mid] < t.width / 2 + 20 &&
          land.height[mid] < road[land.near[mid]].y - 1) {
        continue;
      }
      paint[q] = (((steep[q] - 0.7) / 0.2).clamp(0.0, 1.0) * 255).round();
    }
  }
  final design = bare.copyWith(
    sky: 0xFF6FB2EC,
    skyFade: () => const SkyFade(0xFFDCEAF0),
    backdrop: t.race == 6 ? AreaBackdrop.skyline : AreaBackdrop.mountains,
    terrain: () => RoomTerrain(
      nx: nx,
      nz: nz,
      heights: heights,
      grounds: grounds,
      paint: paint,
    ),
  );
  final wanted = things ? _dress(t, design, land, ox, oz) : design;
  // (As the kit reads it back from its file: what it would not keep.)
  final dressed = RoomDesign.fromJson(
    (jsonDecode(jsonEncode(wanted.toJson())) as Map).cast(),
  )!;
  final kept = dressed.streets.single.pieces;
  if (kept.length != pieces.length) {
    notes.add('the kit keeps ${kept.length} of ${pieces.length} pieces');
  }
  if (dressed.width != w * 2 || dressed.depth != d * 2) {
    notes.add('the kit keeps ${dressed.widthM} x ${dressed.depthM} m');
  }
  if (dressed.terrain != wanted.terrain) {
    notes.add('the kit changes the land');
  }
  if (dressed.buildings.length != wanted.buildings.length) {
    notes.add('the kit keeps ${dressed.buildings.length} buildings');
  }
  if (dressed.objects.length != wanted.objects.length) {
    notes.add(
      'the kit keeps ${dressed.objects.length} of '
      '${wanted.objects.length} things',
    );
  }
  return BuiltTrack(t, dressed, land, (ox, oz), notes);
}

/// Trees over the slopes (thick between the legs' far ends, never on the
/// way down from a leg to the next), a few blocks in the town.
RoomDesign _dress(RaceTrack t, RoomDesign d, Land land, double ox, double oz) {
  final rnd = math.Random(t.race);
  final objects = <PlacedObject>[];
  final taken = <(double, double, double)>[];
  bool put(String type, double x, double z, double room) {
    if (land.at(x, z).isNaN) return false;
    final i = (x - land.x0).round(), j = (z - land.z0).round();
    if (i < 8 || j < 8 || i > land.nx - 9 || j > land.nz - 9) return false;
    if (land.off[j * land.nx + i] < t.width / 2 + room) return false;
    for (final (a, b, r) in taken) {
      if ((a - x) * (a - x) + (b - z) * (b - z) < (r + room) * (r + room) / 2) {
        return false;
      }
    }
    // (Not on a cliff.)
    if ((land.at(x + 1.5, z) - land.at(x - 1.5, z)).abs() > 2.2 ||
        (land.at(x, z + 1.5) - land.at(x, z - 1.5)).abs() > 2.2) {
      return false;
    }
    final kind = roomObjectType(type)!;
    final turn = rnd.nextInt(4);
    final (fw, fd) = kind.footprint(turn);
    objects.add(
      PlacedObject(
        id: 'o${objects.length + 1}',
        type: type,
        x: ((x - ox + d.widthM / 2) / RoomDesign.cell - fw / 2).round(),
        z: ((z - oz + d.depthM / 2) / RoomDesign.cell - fd / 2).round(),
        turn: turn,
        tags: kind.tags.names,
        state: kind.tags.startState,
      ),
    );
    taken.add((x, z, room));
    return true;
  }

  // The ways down from a leg to the next are kept clear.
  if (d.streets.isNotEmpty) {
    final net = streetNetOf(d);
    for (final (s, _) in t.plunges) {
      final (x, z, ux, uz) = net.frameAt(0, s);
      double low(double side) {
        final o = (t.width / 2 + 12) * side;
        return land.at(x - uz * o + ox, z + ux * o + oz);
      }

      final side = low(1) < low(-1) ? 1.0 : -1.0;
      for (var far = t.width / 2 + 3; far < 44; far += 4) {
        for (final on in [0.5, 1.2]) {
          taken.add((
            x + (-uz * side + ux * on) * far + ox,
            z + (ux * side + uz * on) * far + oz,
            4,
          ));
        }
      }
    }
  }

  // Blocks of the town, in rows along the road where the land is level
  // enough, their fronts to it.
  final blocks = <AreaBuilding>[];
  const walls = [0xFFE8C9A0, 0xFFB9D8C8, 0xFFE59A7C, 0xFFF0E6C8, 0xFF9DB8D8];
  if (t.race == 6) {
    final net = streetNetOf(d);
    final length = net.length(0);
    for (var s = 6.0; s < length; s += 15) {
      for (final right in [true, false]) {
        if (rnd.nextInt(5) == 0) continue;
        final wide = 9.0 + rnd.nextInt(4) * 1.5, deep = 8.0 + rnd.nextInt(3);
        final (rx, rz, ux, uz) = net.frameAt(0, s);
        final out =
            (t.width / 2 + 7 + deep / 2 + rnd.nextInt(4)) * (right ? 1 : -1);
        final x = rx - uz * out, z = rz + ux * out;
        // (Facing the road, by quarter turns.)
        final fx = rx - x, fz = rz - z;
        final facing = fx.abs() > fz.abs()
            ? (fx > 0 ? BuildingFacing.right : BuildingFacing.left)
            : (fz > 0 ? BuildingFacing.front : BuildingFacing.back);
        final across = fx.abs() > fz.abs();
        final hw = (across ? deep : wide) / 2, hd = (across ? wide : deep) / 2;
        var lo = 1e9, hi = -1e9, near = 1e9;
        for (var a = -1.0; a <= 1; a += 0.5) {
          for (var b = -1.0; b <= 1; b += 0.5) {
            final px = x + a * (hw + 1) + ox, pz = z + b * (hd + 1) + oz;
            final h = land.at(px, pz);
            lo = math.min(lo, h);
            hi = math.max(hi, h);
            final i = (px - land.x0).round(), j = (pz - land.z0).round();
            if (i < 6 || j < 6 || i > land.nx - 7 || j > land.nz - 7) {
              near = 0;
              continue;
            }
            near = math.min(near, land.off[j * land.nx + i]);
          }
        }
        if (hi - lo > 2.2 || near < t.width / 2 + 4.5) continue;
        final r = math.max(hw, hd) + 1;
        if (taken.any(
          (k) =>
              (k.$1 - x - ox).abs() < r + k.$3 &&
              (k.$2 - z - oz).abs() < r + k.$3,
        )) {
          continue;
        }
        taken.add((x + ox, z + oz, r));
        blocks.add(
          AreaBuilding(
            id: 'b${blocks.length + 1}',
            x: ((x - hw + d.widthM / 2) / RoomDesign.cell).round(),
            z: ((z - hd + d.depthM / 2) / RoomDesign.cell).round(),
            width: (wide * 2).round(),
            depth: (deep * 2).round(),
            facing: facing,
            floors: 1 + rnd.nextInt(3),
            ground: rnd.nextBool() ? GroundFloor.house : GroundFloor.shop,
            wallColour: walls[rnd.nextInt(walls.length)],
            sign: false,
          ),
        );
      }
    }
  }

  // Trees that close the views: thick inside the bends and past their far
  // side, and up the bank wherever the land climbs from the road.
  final road = streetNetOf(d);
  void grove(double s, bool right, double near, double far, int tries) {
    for (var k = 0; k < tries; k++) {
      final at = (s + rnd.nextDouble() * 16 - 8).clamp(0.0, road.length(0));
      final (x, z, ux, uz) = road.frameAt(0, at);
      final out =
          (t.width / 2 + near + rnd.nextDouble() * (far - near)) *
          (right ? 1 : -1);
      final stand = rnd.nextInt(3) > 0;
      put(
        stand ? 'ntfCedarStand' : 'ntfCedar',
        x - uz * out + ox,
        z + ux * out + oz,
        stand ? 3.6 : 2.8,
      );
    }
  }

  for (final p in t.line.pieces) {
    if (p.radius == 0 || p.radius > 110) continue;
    for (var s = p.s; s < p.end; s += 14) {
      grove(s, p.angle > 0, 5, 18, 7);
      grove(s, p.angle < 0, 7, 20, 4);
    }
  }
  for (var s = 5.0; s < road.length(0); s += 12) {
    final (x, z, ux, uz) = road.frameAt(0, s);
    final here = land.at(x + ox, z + oz);
    for (final right in [true, false]) {
      final out = (t.width / 2 + 11) * (right ? 1 : -1);
      if (land.at(x - uz * out + ox, z + ux * out + oz) > here + 2.5) {
        grove(s, right, 8, 26, 5);
      }
    }
  }
  final many = objects.length + (t.race == 6 ? 70 : 160);
  for (var k = 0; k < 8000 && objects.length < many; k++) {
    final x = land.x0 + rnd.nextDouble() * (land.nx - 1);
    final z = land.z0 + rnd.nextDouble() * (land.nz - 1);
    if (landNoise(x / 34, z / 34, 21) < -0.05) continue;
    final type = rnd.nextInt(3) == 0 ? 'ntfCedarStand' : 'ntfCedar';
    put(type, x, z, type == 'ntfCedar' ? 3.2 : 4.5);
  }
  return d.copyWith(objects: objects, buildings: blocks);
}
