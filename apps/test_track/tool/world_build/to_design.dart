// A road line made into a Room Creator area (an ordinary RoomDesign): one
// street, one road piece a straight or bend, the land shaped round it, and
// enough trees and blocks to read the space by.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:room_kit/room_kit.dart';

import 'dress.dart';
import 'land.dart';
import 'race_tracks.dart';
import 'road_line.dart';
import 'way.dart';

class BuiltTrack {
  BuiltTrack(this.track, this.design, this.land, this.centre, this.notes);
  final RaceTrack track;
  final RoomDesign design;
  final Land land;

  /// The area's middle in the track's own metres (its frame's).
  final (double, double) centre;

  /// What the kit's limits would change or refuse, exactly.
  final List<String> notes;

  /// The road's middle line in the area's metres, a point every [step], as
  /// high as the kit lays it.
  List<RoadPoint> points([double step = 1]) {
    final n = (way.length / step).round();
    return [
      for (var k = 0; k <= n; k++)
        () {
          final s = way.length * k / n;
          final (x, z, _, _) = way.frameAt(s);
          return (x: x, z: z, y: way.y(s), s: s);
        }(),
    ];
  }

  late final Way way = Way.of(design);

  /// How much higher (or lower) the road is [o] metres to the right of its
  /// middle, [s] metres along it: its bank.
  double tilt(double s, double o) => way.tilt(s, o);
}

/// The land's height under the road's middle [s] metres along it: the
/// road's own along the start and the finish (level there: the kit's
/// gantries stand on the land), one even slope between. The street's own
/// height is the land's under it, its pieces' rises only how far the road
/// leaves that (so the kit reads no hill of its own into it).
double _bed(RaceTrack t, double s) {
  final l = t.line;
  final at = [
    0.0,
    if (!l.closed) ...[t.start + 16, t.finish - 20, t.finish + 20],
    l.length,
  ];
  final k = at.lastIndexWhere((a) => a <= s).clamp(0, at.length - 2);
  final a = l.heightAt(at[k]), b = l.heightAt(at[k + 1]);
  return a + (b - a) * (s - at[k]) / (at[k + 1] - at[k]) - t.base;
}

/// The line's pieces as the kit's.
List<RoadPiece> roadPieces(RaceTrack t, List<String> notes) {
  final out = <RoadPiece>[];
  for (final p in t.line.pieces) {
    final rise = p.y1 - p.y0 - (_bed(t, p.end) - _bed(t, p.s));
    final piece = p.radius == 0
        ? RoadPiece(length: p.length, rise: rise, hill: p.hill)
        : RoadPiece(
            kind: RoadPieceKind.curve,
            radius: p.radius,
            angle: p.angle,
            rise: rise,
            bank: p.bank,
            hill: p.hill,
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
    changed('bank', piece.bank, kept.bank);
    out.add(piece);
  }
  return out;
}

/// The line's pieces from [from] to [to] as the Track kit's, those of one
/// bend or straight in one; the 60 m after a 'jump' mark its jump.
List<TrackPiece> dirtPieces(
  RaceTrack t,
  double from,
  double to,
  List<String> notes,
) {
  final out = <TrackPiece>[];
  final jumps = [
    for (final m in t.line.marks)
      if (m.kind == 'jump') m.s,
  ];
  LinePiece? last;
  for (final p in t.line.pieces) {
    if (p.s < from - 0.01 || p.end > to + 0.01) continue;
    final j = jumps.where((j) => p.s >= j - 0.01 && p.s < j + 59.9).firstOrNull;
    if (j != null) {
      if ((p.s - j).abs() < 0.01) {
        out.add(
          TrackPiece(kind: TrackPieceKind.jump, length: 60, height: t.kicker),
        );
      }
      last = null;
      continue;
    }
    final same =
        last != null &&
        last.radius == p.radius &&
        last.bank == p.bank &&
        last.angle.sign == p.angle.sign;
    final o = out.lastOrNull;
    if (same && o!.length + p.length < 200 && p.radius == 0) {
      out.last = o.copyWith(length: o.length + p.length);
    } else if (same && p.radius > 0) {
      out.last = o!.copyWith(angle: o.angle + p.angle);
    } else {
      out.add(
        p.radius == 0
            ? TrackPiece(length: p.length)
            : TrackPiece(
                kind: TrackPieceKind.curve,
                radius: p.radius,
                angle: p.angle,
                bank: p.bank,
              ),
      );
    }
    last = p;
  }
  for (final p in out) {
    if (p.fitted != p) notes.add('the Track kit changes ${p.toJson()}');
  }
  return out;
}

/// A dirt road's height: the line's, its corners rounded over 5 m either
/// way, but for the edge of a jump.
double _dirtY(RaceTrack t, double s) {
  var r = 5.0;
  for (final m in t.line.marks) {
    if (m.kind == 'lip') {
      r = math.min(r, math.max(0, math.max(m.s - 4 - s, s - m.s - 15)));
    }
  }
  if (r < 1) return t.line.heightAt(s) - t.base;
  var sum = 0.0;
  for (var k = -5; k <= 5; k++) {
    sum += t.line.heightAt((s + r * k / 5).clamp(0.0, t.line.length));
  }
  return sum / 11 - t.base;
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
  final dirt = t.dirt;
  final pieces = dirt == null ? roadPieces(t, notes) : const <RoadPiece>[];
  final street = RoomStreet(
    id: t.id,
    points: [(cx, cz)],
    heading: heading,
    walk: 0,
    kerb: 0.1,
    style: t.style,
    centre: t.centre,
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
    floor: t.ground,
    streets: [if (dirt == null) street],
    tracks: [
      if (dirt != null) ...[
        RoomTrack(
          id: Way.run,
          x: cx,
          z: cz,
          heading: heading,
          width: t.width,
          surface: dirt,
          kerbs: TrackKerbs.none,
          lines: false,
          left: TrackSide.none,
          right: TrackSide.none,
          chevrons: false,
          banner: TrackBanner.zigzag,
          closed: false,
          laps: 1,
          grid: 6,
          pieces: dirtPieces(t, 0, t.finish + 3, notes),
        ),
        // (Its finish's gantry, and the way out past it.)
        () {
          final (x, z, h) = line.at(t.finish + 3);
          return RoomTrack(
            id: Way.runOff,
            x: ((x - ox + w / 2) / cell).floor(),
            z: ((z - oz + d / 2) / cell).floor(),
            heading: ((180 - h) % 360).round(),
            width: t.width,
            surface: dirt,
            kerbs: TrackKerbs.none,
            lines: false,
            left: TrackSide.none,
            right: TrackSide.none,
            chevrons: false,
            banner: TrackBanner.chequer,
            grid: 0,
            laps: 1,
            pieces: dirtPieces(t, t.finish + 3, line.length, notes),
          );
        }(),
      ],
    ],
  );
  final way = Way.of(bare);
  final length = way.length;
  if ((length - line.length).abs() > 0.01) {
    notes.add('the kit makes it $length m, not ${line.length}');
  }
  final road = <RoadPoint>[
    for (var s = 0.0; s <= length; s += 0.5)
      () {
        final (x, z, _, _) = way.frameAt(s);
        return (
          x: x + ox,
          z: z + oz,
          y: dirt == null
              ? _bed(t, s) + streetNetOf(bare).elevAt(0, s)
              : _dirtY(t, s),
          s: s,
        );
      }(),
  ];
  land.shape(
    road,
    t.width / 2,
    (x, z) => t.country(x, z) - t.base,
    shape: t.shape,
    // (A hillside's cut and drop come up over its first 45 m and go down
    // over its last, so its rock begins and ends low.)
    steep: (s) {
      var d = 45.0;
      for (final p in line.pieces) {
        if (p.hill != null) continue;
        final off = [
          math.max(p.s - s, s - p.end),
          if (line.closed) p.s + line.length - s,
          if (line.closed) s + line.length - p.end,
        ].reduce(math.min);
        d = math.min(d, math.max(0.0, off));
      }
      final u = d / 45;
      return u * u * (3 - 2 * u);
    },
    hold: t.hold == null
        ? null
        : (x, z) {
            final h = t.hold!(x, z);
            return h == null ? null : h - t.base;
          },
  );
  final (nx, nz) = (land.nx, land.nz);
  // The level places beside the road, their edges eased into the land.
  for (final p in t.pads) {
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        final q = j * nx + i;
        final a = (land.x0 + i - p.x).abs() - p.halfX;
        final c = (land.z0 + j - p.z).abs() - p.halfZ;
        final w = 1 - (math.max(a, c) / 3).clamp(0.0, 1.0);
        if (w > 0) land.height[q] += (p.y - t.base - land.height[q]) * w;
      }
    }
  }
  final heights = Float32List.fromList(land.height);
  for (var q = 0; q < heights.length; q++) {
    if (dirt == null && land.off[q] < 2.2) {
      heights[q] = _bed(t, road[land.near[q]].s);
    }
    heights[q] = (heights[q] * 100).round() / 100;
  }
  var lo = 1e9, hi = -1e9;
  for (var q = 0; q < heights.length; q++) {
    lo = math.min(lo, land.height[q]);
    hi = math.max(hi, land.height[q]);
  }
  notes.add('land ${lo.toStringAsFixed(1)} to ${hi.toStringAsFixed(1)} m');
  final design = bare.copyWith(
    sky: 0xFF6FB2EC,
    skyFade: () => const SkyFade(0xFFDCEAF0),
    // (Only the sky and its clouds: nothing stands in the distance that
    // cannot be driven to.)
    backdrop: AreaBackdrop.none,
    terrain: () => RoomTerrain(nx: nx, nz: nz, heights: heights),
  );
  final wanted = things ? dressTrack(t, design, land, ox, oz) : design;
  // (As the kit reads it back from its file: what it would not keep.)
  final dressed = RoomDesign.fromJson(
    (jsonDecode(jsonEncode(wanted.toJson())) as Map).cast(),
  )!;
  if (dirt == null) {
    final kept = dressed.streets.single.pieces;
    if (kept.length != pieces.length) {
      notes.add('the kit keeps ${kept.length} of ${pieces.length} pieces');
    }
  }
  for (final (i, r) in bare.tracks.indexed) {
    if (dressed.tracks[i] != r) notes.add('the kit changes track ${r.id}');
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
