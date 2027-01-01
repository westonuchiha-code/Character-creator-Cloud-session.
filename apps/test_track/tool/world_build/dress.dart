// What stands beside the race tracks, all of it from the Room Creator's
// catalogue (apps/character_creator/catalogue/rooms.md): trees by how high
// up they are, rocks, bushes, signs before the bends, chevrons round their
// outsides, reflectors, lamps, houses and shops, a lookout, a rest stop and
// the start and finish. Never on the way down from one leg to the next.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart';

import 'land.dart';
import 'race_tracks.dart';
import 'way.dart';

/// [d] (its road and land) with everything beside it. [ox], [oz]: the
/// area's middle in the track's own metres.
RoomDesign dressTrack(
  RaceTrack t,
  RoomDesign d,
  Land land,
  double ox,
  double oz,
) {
  final k = _Dresser(t, d, land, ox, oz)
    ..plunges()
    ..gates()
    ..signs();
  switch (t.race) {
    case 6:
      k.town();
    case 11:
      k.drift();
    case 12:
      k.cliff();
    case 3:
      k.desert();
    default:
      k.pass();
  }
  return d.copyWith(
    objects: k.objects,
    buildings: k.buildings,
    tracks: [...d.tracks, ...k.tracks],
    linings: k.linings,
    wires: t.race == 6,
  );
}

/// What a side of the road is.
enum _Side { rock, drop, open }

class _Dresser {
  _Dresser(this.t, this.d, this.land, this.ox, this.oz)
    : way = Way.of(d),
      hills = hillLandOf(d),
      half = t.width / 2,
      hw = d.widthM / 2,
      hd = d.depthM / 2 {
    length = way.length;
    for (final right in [false, true]) {
      _faces[right] = [
        for (final r in hills?.runs ?? const <HillRun>[])
          if (r.right == right && r.up) (r.points.first.s, r.points.last.s),
      ];
    }
  }

  final RaceTrack t;
  final RoomDesign d;
  final Land land;
  final double ox, oz, half, hw, hd;
  final Way way;
  final HillLand? hills;
  late final double length;
  late final math.Random rnd = math.Random(t.race);
  final _faces = <bool, List<(double, double)>>{};
  final objects = <PlacedObject>[];
  final buildings = <AreaBuilding>[];
  final tracks = <RoomTrack>[];
  final linings = <RoomLining>[];

  /// What ground is taken: where, and how far round.
  final taken = <(double, double, double)>[];

  /// The land as the kit cuts and fills it.
  double ground(double x, double z) =>
      soilAtGrid(d, (x + hw) / RoomDesign.cell, (z + hd) / RoomDesign.cell);

  /// Metres from the road's middle (up to 60).
  double off(double x, double z) {
    final i = (x + ox - land.x0).round(), j = (z + oz - land.z0).round();
    if (i < 8 || j < 8 || i > land.nx - 9 || j > land.nz - 9) return -1;
    return land.off[j * land.nx + i];
  }

  /// [o] metres past the road's edge [s] metres along it, and the way the
  /// road runs there.
  (double, double, double, double) beside(double s, bool right, double o) {
    final at = way.loop ? s % length : s.clamp(0.0, length);
    final (x, z, fx, fz) = way.frameAt(at);
    final a = (half + o) * (right ? 1 : -1);
    return (x - fz * a, z + fx * a, fx, fz);
  }

  _Side side(double s, bool right) {
    if (way.dirt) {
      final (x, z, _, _) = beside(s, right, 6);
      final up = ground(x, z) - way.y(s);
      return up > 2.4
          ? _Side.rock
          : up < -1.6
          ? _Side.drop
          : _Side.open;
    }
    if (_faces[right]!.any((f) => s > f.$1 - 1 && s < f.$2 + 1)) {
      return _Side.rock;
    }
    return (hills?.rail(0, s.clamp(0.0, length), right: right) ?? false)
        ? _Side.drop
        : _Side.open;
  }

  /// How far from the road's edge a building stands at ([x], [z]): behind a
  /// cut face, or over a drop, far enough for its level pad to leave the
  /// road's own land alone.
  double _clear(double x, double z) {
    final i = (x + ox - land.x0).round(), j = (z + oz - land.z0).round();
    final k = land.near[j * land.nx + i];
    if (k < 0) return 0;
    final s = (k * 0.5).clamp(0.0, length);
    final (px, pz, fx, fz) = way.frameAt(s);
    final right = (x - px) * -fz + (z - pz) * fx > 0;
    return switch (side(s, right)) {
      _Side.rock => 8,
      _Side.drop => 5.5,
      _Side.open => 3.4,
    };
  }

  /// The quarter turn nearest facing ([dx], [dz]).
  static int facing(double dx, double dz) =>
      dx.abs() > dz.abs() ? (dx > 0 ? 1 : 3) : (dz > 0 ? 0 : 2);

  static String? colourOf(RoomObjectType kind, String? label) => label == null
      ? null
      : colourwaysOf(kind).firstWhere((w) => w.label.startsWith(label)).id;

  /// One [type] with its middle at ([x], [z]), in the colourway whose name
  /// starts with [colour], if there is room: [room] metres clear round it,
  /// [edge] past the road's edge, on land no steeper than [steep].
  bool put(
    String type,
    double x,
    double z, {
    int? turn,
    String? colour,
    int look = 0,
    double room = 1,
    double edge = 1.6,
    double steep = 1.1,
  }) {
    if (off(x, z) < half + edge) return false;
    for (final (a, b, r) in taken) {
      final e = (r + room) * (r + room) * 0.6;
      if ((a - x) * (a - x) + (b - z) * (b - z) < e) return false;
    }
    if ((ground(x + 1, z) - ground(x - 1, z)).abs() > steep * 2 ||
        (ground(x, z + 1) - ground(x, z - 1)).abs() > steep * 2) {
      return false;
    }
    final kind = roomObjectType(type)!;
    final q = turn ?? rnd.nextInt(4);
    final (fw, fd) = kind.footprint(q);
    objects.add(
      PlacedObject(
        id: 'o${objects.length + 1}',
        type: type,
        x: ((x + hw) / RoomDesign.cell - fw / 2).round(),
        z: ((z + hd) / RoomDesign.cell - fd / 2).round(),
        turn: q,
        tags: kind.tags.names,
        // (Its looks as the kit counts them: the second is `alt`, the ones
        // after it `look` 1, 2...)
        state: {
          ...kind.tags.startState,
          if (look == 1) 'alt': true,
          if (look > 1) 'look': look - 1,
        },
        colourway: colourOf(kind, colour),
      ),
    );
    taken.add((x, z, room));
    return true;
  }

  /// One [type] beside the road, facing it.
  bool by(
    double s,
    bool right,
    double o,
    String type, {
    String? colour,
    double room = 1,
    double steep = 1.1,
    int look = 0,
    int? turn,
  }) {
    final (x, z, fx, fz) = beside(s, right, o);
    final sg = right ? 1.0 : -1.0;
    return put(
      type,
      x,
      z,
      turn: turn ?? facing(fz * sg, -fx * sg),
      colour: colour,
      room: room,
      steep: steep,
      look: look,
      edge: math.min(1.6, o - 0.2),
    );
  }

  /// The ways down from a leg to the next are kept clear.
  void plunges() {
    void clear(double s) {
      double low(bool right) {
        final (x, z, _, _) = beside(s, right, 12);
        return ground(x, z);
      }

      final right = low(true) < low(false);
      final (x, z, fx, fz) = beside(s, right, 0);
      final sg = right ? 1.0 : -1.0;
      for (var far = 0.0; far < 46; far += 4) {
        for (final on in [0.5, 1.2]) {
          taken.add((
            x + (-fz * sg + fx * on) * far,
            z + (fx * sg + fz * on) * far,
            4,
          ));
        }
      }
    }

    for (final (s, _) in t.plunges) {
      clear(s);
    }
    for (final (a, b) in t.line.gaps) {
      for (var s = a; s <= b; s += 6) {
        clear(s);
      }
    }
  }

  /// The start line under its gantry and, on an open road, the finish: the
  /// Track kit's, each on 4 m of its own laid on the road.
  void gates() {
    for (final (id, s, banner) in [
      (
        'start',
        t.start,
        switch (t.race) {
          6 => TrackBanner.sunburst,
          11 => TrackBanner.stripes,
          12 => TrackBanner.sunburst,
          _ => TrackBanner.zigzag,
        },
      ),
      if (!t.line.closed) ('finish', t.finish, TrackBanner.chequer),
    ]) {
      final (x, z, fx, fz) = way.frameAt(s);
      // (A dirt road has its own over it.)
      if (!way.dirt) {
        tracks.add(
          RoomTrack(
            id: id,
            x: ((x + hw) / RoomDesign.cell - 0.5).round(),
            z: ((z + hd) / RoomDesign.cell - 0.5).round(),
            heading: (math.atan2(fx, fz) * 180 / math.pi).round() % 360,
            width: t.width,
            surface: t.style == StreetStyle.town
                ? 'phAsphalt'
                : 'phAsphaltGrey',
            kerbs: TrackKerbs.none,
            lines: false,
            left: TrackSide.none,
            right: TrackSide.none,
            chevrons: false,
            banner: banner,
            laps: t.line.closed ? 3 : 1,
            grid: 0,
            pieces: const [TrackPiece(length: 4)],
          ),
        );
      }
      for (final right in [true, false]) {
        final (gx, gz, _, _) = beside(s, right, 1.5);
        taken.add((gx, gz, 3));
        // (Painted tyres and a barrier by its feet, a line of cones and
        // banners back from it.)
        for (final (on, type, colour) in [
          (4.0, 'tkTyreWall', 'Blue and white'),
          (6.4, 'tkTyreWall', 'Lime and pink'),
          (-3.0, 'cbBarrier', 'Yellow'),
          (-9.0, 'cbBarrier', 'Blue'),
          (-15.0, 'cbBarrier', 'Yellow'),
        ]) {
          by(s + on, right, 2.6, type, colour: colour, room: 0.9);
        }
        for (var k = 0; k < 5; k++) {
          by(s - 4.0 - k * 3, right, 1.0, 'sfCone', colour: 'Hot', room: 0.3);
        }
        for (final back in [6.0, 12.0, 18.0]) {
          by(
            s - back,
            right,
            4.2,
            'avBanner',
            colour: const ['Plum and pink', 'Yellow and teal'][back ~/ 7 % 2],
            steep: 3,
          );
        }
      }
    }
  }

  /// Every bend: a sign before the tight ones, chevron boards round their
  /// outsides, reflectors on the rest.
  void signs() {
    final warn = roadSignSets.firstWhere((s) => s.object == 'rsJpWarning');
    int look(String id) => warn.signs.indexWhere((s) => s.id == id);
    void sign(double s, String id, {bool? right}) {
      for (final r in [right ?? true, !(right ?? true)]) {
        if (side(s, r) == _Side.rock) continue;
        for (final back in [0.0, 5.0, 10.0]) {
          final (_, _, fx, fz) = beside(s - back, r, 2);
          if (by(
            s - back,
            r,
            1.7,
            'rsJpWarning',
            look: look(id),
            turn: facing(-fx, -fz),
            steep: 3,
          )) {
            return;
          }
        }
      }
    }

    for (final (s, id) in t.warnings) {
      sign(s, id);
    }
    final red = switch (t.race) {
      6 => 'Hot pink',
      11 => 'Blue',
      12 => 'Hot pink',
      _ => 'Red',
    };
    for (final c in t.line.corners) {
      var turned = 0.0, tight = 1e9, from = -1.0, to = 0.0;
      for (final p in t.line.pieces) {
        if (p.s < c.from - 0.5 || p.end > c.to + 0.5 || p.radius == 0) {
          continue;
        }
        turned += p.angle;
        if (p.radius < tight) tight = p.radius;
        if (from < 0) from = p.s;
        to = p.end;
      }
      if (turned.abs() < 30) continue;
      final outside = turned < 0;
      if (tight <= 38 && turned.abs() > 60) {
        // (Facing the cars that come in: back along the road.)
        for (var s = from + 6; s < to - 4; s += 7) {
          final (x, z, _, _) = beside(s, outside, 1.7);
          final (px, pz, _, _) = way.frameAt(math.max(0, s - 17));
          by(
            s,
            outside,
            1.7,
            outside ? 'tkChevronL' : 'tkChevronR',
            colour: red,
            turn: facing(px - x, pz - z),
            room: 0.8,
            steep: 3,
          );
        }
      }
      // (Closer round the hairpins, that read by night too.)
      for (var s = from; s < to; s += tight <= 38 ? 7 : 14) {
        if (side(s, outside) == _Side.rock) continue;
        by(
          s + 3,
          outside,
          1.1,
          'tkMarkerPost',
          colour: t.race == 6 ? 'Orange' : null,
          room: 0.4,
          steep: 4,
        );
      }
    }
    for (var s = 20.0; s < length; s += 32) {
      for (final right in [true, false]) {
        if (side(s, right) == _Side.rock) continue;
        by(s, right, 1.1, 'tkMarkerPost', room: 0.4, steep: 4);
      }
    }
  }

  // ------------------------------------------------------------ plants

  /// What grows at ([x], [z]): (type, colourway, room), the same over a
  /// patch, so a stand of trees is one colour. [tall]: only trees that
  /// close a view.
  (String, String?, double) tree(double x, double z, {bool tall = false}) {
    final (lo, hi) = t.zone;
    final up =
        ((ground(x, z) - lo) / (hi - lo)).clamp(0.0, 1.0) +
        landNoise(x / 40, z / 40, 31) * 0.14;
    final patch = landNoise(x / 23, z / 23, 47);
    final one = rnd.nextDouble();
    if (t.race == 13) {
      // Down the mountain: blue and frosted needles, then gold and red
      // leaves, then blossom.
      if (up > 0.68) {
        if (tall && one < 0.4) return ('ntfCedar', 'Blue cedar', 2.6);
        return patch > 0
            ? ('ntTreePine', one < 0.7 ? 'Frosted mint' : 'Blue spruce', 2.2)
            : ('ntfCedar', one < 0.4 ? 'Frosted mint' : null, 2.6);
      }
      if (up > 0.34) {
        if (tall && one < 0.3) return ('ntfCedarStand', null, 3.6);
        if (patch > 0.18) return ('ntfTreeThin', 'Ember fall', 2.2);
        if (patch > -0.1) return ('ntTreeTall', 'Ember fall', 2.6);
        if (patch > -0.3) return ('ntfTreeThin', 'Ginkgo gold', 2.2);
        return ('ntfCedar', one < 0.3 ? 'Gold cedar' : null, 2.6);
      }
      if (tall && one < 0.3) return ('ntfCedar', null, 2.8);
      if (patch > 0.12) return ('ntTreeRound', 'Blossom', 2.6);
      if (patch > -0.12) return ('ntTreeTall', null, 2.6);
      return ('ntfTreeThin', one < 0.5 ? 'Blossom' : null, 2.2);
    }
    if (t.race == 3) {
      // Hardly a leaf: rocks and spiky shrubs.
      if (one < 0.16) {
        return ('wlButte', patch > 0 ? 'Dusk violet' : 'Pale ochre', 3.4);
      }
      if (one < 0.28) return ('wlMound', 'Dusk violet', 3);
      if (patch > 0.1) return ('wlShrub', 'Blue agave', 1.4);
      if (patch > -0.15) return ('wlDryBush', 'Rust red', 1.4);
      return ('wlShrub', one < 0.6 ? 'Lime yucca' : 'Plum blades', 1.4);
    }
    if (t.race == 12) {
      // Winter: indigo and frosted needles, no leaf anywhere.
      if (tall && one < 0.4) return ('ntfCedar', 'Blue cedar', 2.8);
      if (patch > 0.2) return ('ntTreePine', 'Midnight indigo', 2.2);
      if (patch > -0.1) return ('ntfCedar', 'Frosted mint', 2.6);
      return ('ntTreePine', one < 0.6 ? 'Frosted mint' : 'Blue spruce', 2.2);
    }
    if (t.race == 11) {
      // Autumn: red high up, gold low down, plum cedars standing in both.
      if (tall && one < 0.35) return ('ntfCedar', 'Plum dusk', 2.8);
      if (one > 0.93) return ('ntfCedar', 'Plum dusk', 2.8);
      final gold = patch + (0.5 - up) * 0.5;
      if (gold > 0.22) return ('ntfTreeThin', 'Ginkgo gold', 2.2);
      if (gold > 0.02) return ('ntTreeSpread', 'Ginkgo gold', 2.6);
      if (gold > -0.2) return ('ntTreeTall', 'Ember fall', 2.6);
      return ('ntTreeRound', 'Ember fall', 2.6);
    }
    if (tall && one < 0.3) return ('ntfCedar', null, 2.8);
    if (patch > 0.25) return ('ntTreeRound', 'Jacaranda', 2.6);
    if (patch > 0.05) return ('ntfTreeThin', 'Ginkgo gold', 2.2);
    if (patch > -0.15) return ('ntTreeTall', null, 2.6);
    if (patch > -0.35) return ('ntTreeCypress', null, 1.8);
    return ('ntTreeSpread', one < 0.5 ? 'Ginkgo gold' : null, 2.6);
  }

  void grove(
    double s,
    bool right,
    double near,
    double far,
    int tries, {
    bool tall = false,
  }) {
    for (var k = 0; k < tries; k++) {
      final at = s + rnd.nextDouble() * 16 - 8;
      final (x, z, _, _) = beside(
        at,
        right,
        near + rnd.nextDouble() * (far - near),
      );
      final (type, colour, room) = tree(x, z, tall: tall);
      put(type, x, z, colour: colour, room: room, edge: near - 0.5);
    }
  }

  /// Trees that close the views: inside the bends, past their far side,
  /// and up the bank where the land climbs from the road.
  void trees({required int inside, required int bank, required int open}) {
    for (final p in t.line.pieces) {
      if (p.radius == 0 || p.radius > 110) continue;
      for (var s = p.s; s < p.end; s += 14) {
        grove(s, p.angle > 0, 6, 18, inside, tall: true);
        grove(s, p.angle < 0, 8, 22, inside ~/ 2, tall: true);
      }
    }
    for (var s = 5.0; s < length; s += 12) {
      for (final right in [true, false]) {
        if (side(s, right) == _Side.rock) {
          grove(s, right, 5.5, 24, bank);
        } else {
          grove(s, right, 9, 30, bank ~/ 2);
        }
      }
    }
    final many = objects.length + open;
    for (var k = 0; k < 6000 && objects.length < many; k++) {
      final x = (rnd.nextDouble() - 0.5) * d.widthM;
      final z = (rnd.nextDouble() - 0.5) * d.depthM;
      if (landNoise(x / 34, z / 34, 21) < 0) continue;
      final (type, colour, room) = tree(x, z);
      put(type, x, z, colour: colour, room: room + 0.6, edge: 12);
    }
  }

  /// Bushes, flowers and rocks near the road, [each] metres apart.
  void low(double each, List<(String, String?, double)> kinds) {
    for (var s = 8.0; s < length; s += each * (0.6 + rnd.nextDouble() * 0.8)) {
      final right = rnd.nextBool();
      final (type, colour, room) = kinds[rnd.nextInt(kinds.length)];
      final rock = side(s, right) == _Side.rock;
      by(
        s,
        right,
        (rock ? 4.6 : 2.4) + rnd.nextDouble() * 5,
        type,
        colour: colour,
        room: room,
        steep: 1.4,
        turn: rnd.nextInt(4),
      );
    }
  }

  void lamp(double s, bool right, String type, String? colour) {
    for (final r in [right, !right]) {
      if (side(s, r) == _Side.rock) continue;
      if (by(s, r, 2.3, type, colour: colour, room: 0.8, steep: 3)) return;
    }
  }

  // ---------------------------------------------------- the mountain pass

  void pass() {
    for (final c in t.line.corners) {
      if (!const {
        'Lookout hairpin',
        'East hairpin',
        'The nose',
        'West hairpin',
        'First bowl',
        'Second bowl',
      }.contains(c.name)) {
        continue;
      }
      final mid = (c.from + c.to) / 2;
      final out = t.line.pieces.firstWhere((p) => p.end > mid).angle < 0;
      for (final on in [-46.0, -24.0, 6.0, 32.0]) {
        lamp(mid + on, out, 'sfLampTall', 'Cherry');
      }
    }
    lamp(t.start + 10, false, 'sfLampTall', 'Grape');
    lamp(t.finish - 14, true, 'sfLampTall', 'Grape');
    // The lookout: a pad outside the first hairpin, a bench and a map
    // facing the valley, a shrine under its tree.
    final lookout = t.pads[0], rest = t.pads[1];
    {
      final x = lookout.x - ox, z = lookout.z - oz;
      put('rsNaBoard', x + 3, z + 13, look: _na('scenic'), turn: 1, room: 1.5);
      put('hlMapBoard', x - 5, z - 3, turn: 1, colour: 'Sunset sea');
      put('sfBench', x - 5, z + 1, turn: 3, colour: 'Red slats', room: 1.2);
      put('sfBench', x - 5, z + 5, turn: 3, colour: 'Yellow', room: 1.2);
      put('frShrine', x - 3, z - 10, turn: 1, colour: 'Teal', room: 2);
      put('ntTreeRound', x - 6, z - 13, colour: 'Blossom', room: 1.5);
      put('grVending', x + 1, z - 13, turn: 0, room: 0.8);
      put('sfLampPost', x - 2, z - 6, colour: 'Hot pink', room: 0.6);
      put('sfLampPost', x - 5, z + 8, colour: 'Hot pink', room: 0.6);
      for (var k = -10.0; k <= 10; k += 2) {
        put(
          'frRopeFence',
          x - 7.5,
          z + k,
          turn: 1,
          colour: 'Red posts',
          room: 0.7,
          steep: 3,
        );
      }
    }
    // The great cedar on the nose, over the blind bend.
    final nose = t.line.corners.firstWhere((c) => c.name == 'The nose');
    for (final o in [13.0, 16.0, 19.0]) {
      final (x, z, _, _) = beside((nose.from + nose.to) / 2, true, o);
      if (put('ntfCedarGiant', x, z, colour: 'Plum dusk', room: 3, steep: 2)) {
        break;
      }
    }
    // The rest stop beside the finish: a log cabin, drinks, a bus.
    {
      final x = rest.x - ox, z = rest.z - oz;
      _building(BuildingType.cabin, x - 6, z + 5, BuildingFacing.back, null);
      put('grVending', x + 3, z + 7, turn: 2, room: 0.6);
      put('grVending', x + 4.2, z + 7, turn: 2, room: 0.5);
      put('sfBench', x + 7, z + 6.5, turn: 2, colour: 'White slats', room: 1);
      put('sfBinSlat', x + 9, z + 6.5, turn: 2, colour: 'Purple', room: 0.4);
      put('tsPlanter', x + 11, z + 6, turn: 2, colour: 'Teal stone', room: 1);
      put('ntTreeRound', x + 13, z + 7, colour: 'Blossom', room: 1.6);
      put('sfLampPost', x + 1, z + 7, colour: 'Navy', room: 0.5);
      put('sfLampPost', x + 12, z + 2, colour: 'Navy', room: 0.5);
      put('vgSignpost', x + 14, z - 2, colour: 'Sea green', room: 1);
    }
    trees(inside: 6, bank: 6, open: 150);
    low(9, const [
      ('ntRockBoulder', 'Rose quartz', 1.0),
      ('ntRockPile', 'Rose quartz', 1.2),
      ('ntRockTall', 'Sandstone', 1.0),
      ('ntRockMossy', null, 1.2),
      ('ntBushRound', 'Ember fall', 1.2),
      ('ntBushRound', 'Azalea', 1.2),
      ('ntBushCone', 'Gold larch', 1.0),
      ('ntGrassTall', 'Pink plume', 0.8),
      ('ntGrassTall', 'Rust', 0.8),
      ('ntFern', null, 1.0),
    ]);
  }

  // ------------------------------------------------------- the drift track

  /// The middle of corner [name], and whether it turns right.
  (double, bool) _corner(String name) {
    final c = t.line.corners.firstWhere((c) => c.name == name);
    final mid = (c.from + c.to) / 2;
    return (mid, t.line.pieces.firstWhere((p) => p.end > mid).angle > 0);
  }

  /// Lamps round the outside of every bend of [names].
  void bendLamps(Set<String> names, String colour) {
    for (final name in names) {
      final (mid, right) = _corner(name);
      for (final on in [-26.0, 0.0, 26.0]) {
        lamp(mid + on, !right, 'sfLampTall', colour);
      }
    }
  }

  void drift() {
    bendLamps(const {
      'First stair',
      'Second stair',
      'Third stair',
      'Fourth stair',
      'Double heart',
      'Snake two',
      'Snake four',
      'The big slide',
      'Top rung',
      'Middle rung',
      'Bottom rung',
      'Throw left',
      'Throw right again',
    }, 'Grape');
    lamp(t.start + 10, false, 'sfLampTall', 'Grape');
    lamp(t.finish - 14, true, 'sfLampTall', 'Grape');
    // Painted tyres where a slide turns in.
    for (final (n, name) in const [
      'Second stair',
      'Third stair',
      'Fourth stair',
      'Double heart',
      'Snake one',
      'Snake three',
      'The big slide',
      'Top rung',
      'Middle rung',
      'Bottom rung',
    ].indexed) {
      final (mid, right) = _corner(name);
      for (final on in [-2.6, 0.0, 2.6]) {
        by(
          mid + on,
          right,
          1.9,
          'tkTyreWall',
          colour: n.isEven ? 'Blue and white' : 'Yellow and black',
          room: 0.6,
          steep: 3,
        );
      }
    }
    // The great cedar in the arms of the big slide, its shrine before it.
    {
      final (mid, right) = _corner('The big slide');
      for (final o in [13.0, 16.0, 19.0]) {
        final (x, z, _, _) = beside(mid, right, o);
        if (put(
          'ntfCedarGiant',
          x,
          z,
          colour: 'Gold cedar',
          room: 3,
          steep: 2,
        )) {
          by(mid, right, o - 6, 'frShrine', colour: 'Indigo', room: 1.6);
          break;
        }
      }
    }
    // Drinks, a bench and a map by the start; an inn by the finish.
    {
      final x = t.pads[0].x - ox, z = t.pads[0].z - oz;
      put('hlMapBoard', x + 2, z - 9, turn: 0, colour: 'Sunset sea');
      put('sfBench', x + 6, z - 9, turn: 0, colour: 'Yellow', room: 1.2);
      put('grVending', x - 2, z - 9, turn: 0, room: 0.6);
      put('grVending', x - 3.2, z - 9, turn: 0, room: 0.5);
      put('sfLampPost', x - 5, z - 9, colour: 'Navy', room: 0.5);
      for (final on in [-6.0, 0.0, 6.0]) {
        put('wnStringLights', x + on, z + 9, turn: 0, colour: 'White posts');
      }
    }
    {
      final x = t.pads[1].x - ox, z = t.pads[1].z - oz;
      for (final o in [12.0, 13.5, 15.0]) {
        if (_building(
          BuildingType.inn,
          x - 4,
          z - o,
          BuildingFacing.front,
          null,
        )) {
          break;
        }
      }
      put('grVending', x + 8, z - 9, turn: 0, room: 0.6);
      put('sfBench', x + 11, z - 9, turn: 0, colour: 'Yellow', room: 1);
      put('sfLampPost', x + 6, z - 8, colour: 'Navy', room: 0.5);
      for (final on in [-9.0, -3.0, 3.0]) {
        put('wnStringLights', x + on, z + 12, turn: 0, colour: 'White posts');
      }
    }
    trees(inside: 7, bank: 8, open: 320);
    low(7, const [
      ('ntBushRound', 'Ember fall', 1.2),
      ('ntBushWide', 'Gold tip', 1.2),
      ('ntBushBerry', 'Blueberry', 1.0),
      ('ntRockPile', 'Blue slate', 1.2),
      ('ntRockBoulder', 'Blue slate', 1.0),
      ('ntGrassTall', 'Rust', 0.8),
      ('ntFern', 'Rust', 1.0),
      ('ntRockTall', 'Basalt', 1.0),
    ]);
  }

  // ------------------------------------------------------- the snowed cliff

  void cliff() {
    bendLamps(const {'East hairpin', 'West hairpin'}, 'Cherry');
    lamp(t.start + 10, true, 'sfLampTall', 'Cherry');
    lamp(t.finish - 14, true, 'sfLampTall', 'Cherry');
    // Snow pushed off the road, where the land beside it is level enough.
    for (var s = 40.0; s < length; s += 23) {
      for (final right in [true, false]) {
        if (side(s, right) != _Side.open) continue;
        by(s, right, 2.8, 'wnDriftBank', room: 1.6, steep: 1.4);
      }
    }
    // By the start: a hot drink, a ski rack, two snowmen.
    {
      final x = t.pads[0].x - ox, z = t.pads[0].z - oz;
      put('grVending', x - 4, z + 9, turn: 2, room: 0.6);
      put('grVending', x - 2.8, z + 9, turn: 2, room: 0.5);
      put('sfBench', x, z + 9, turn: 2, colour: 'Red slats', room: 1.2);
      put('wnSkiRack', x + 4, z + 9, turn: 2, colour: 'Neon', room: 1);
      put('wnSnowmanBig', x + 8, z + 8, turn: 2, colour: 'Hot pink');
      put('wnSnowman', x + 10, z + 8, turn: 2, colour: 'Lime');
      for (final on in [-6.0, 0.0, 6.0]) {
        put('wnStringLights', x + on, z + 12, turn: 0, colour: 'Pink posts');
      }
    }
    // By the finish: a log cabin with its firewood and stove.
    {
      final x = t.pads[1].x - ox, z = t.pads[1].z - oz;
      for (final o in [10.0, 11.5, 13.0]) {
        if (_building(
          BuildingType.cabin,
          x + 13,
          z - o,
          BuildingFacing.front,
          null,
        )) {
          break;
        }
      }
      put('wnFirewood', x + 5, z - 13, turn: 0, colour: 'Teal', room: 1);
      put('wnSled', x + 2, z - 12, turn: 1, colour: 'Hot pink', room: 0.8);
      put('grVending', x - 1, z - 11, turn: 0, room: 0.6);
      put('sfBench', x - 4, z - 11, turn: 0, colour: 'Red slats', room: 1);
      put('wnSnowman', x - 8, z - 11, turn: 0, colour: 'Classic red');
      for (final on in [-12.0, -6.0, 0.0, 6.0]) {
        put('wnStringLights', x + on, z + 11, turn: 0, colour: 'Pink posts');
      }
    }
    trees(inside: 4, bank: 4, open: 130);
    low(10, const [
      ('ntRockBoulder', 'Blue slate', 1.0),
      ('ntRockPile', 'Basalt', 1.2),
      ('ntRockTall', 'Blue slate', 1.0),
      ('ntBushCone', 'Frosted mint', 1.0),
      ('ntBushBerry', 'Snowberry', 1.0),
      ('ntGrassTall', 'Pink plume', 0.8),
      ('ntGrassTall', 'Blue fescue', 0.8),
      ('wnDrift', null, 1.4),
    ]);
  }

  // ------------------------------------------------------- the dirt rally

  /// Cut rock along a side of the road from [from] to [to], its foot [o]
  /// metres past the edge, stepping up over its first 16 m and down over
  /// its last.
  void rock(
    double from,
    double to, {
    required bool right,
    double o = 1.5,
    double height = 6,
    String colour = 'Red canyon',
  }) {
    void span(double a, double b, double tall) {
      final points = <(int, int)>[];
      final n = math.max(1, ((b - a) / 4).round());
      for (var k = 0; k <= n; k++) {
        final (x, z, _, _) = beside(a + (b - a) * k / n, right, o);
        final p = (
          ((x + hw) / RoomDesign.cell).floor(),
          ((z + hd) / RoomDesign.cell).floor(),
        );
        if (points.isEmpty || points.last != p) points.add(p);
      }
      linings.add(
        RoomLining(
          id: 'rock${linings.length + 1}',
          kind: LiningKind.rock,
          colourway: colourOf(roomObjectType('ntfRockFace')!, colour),
          height: tall,
          // (A lining faces right of the way it is drawn: the road.)
          points: right ? points.reversed.toList() : points,
        ),
      );
    }

    span(from, from + 8, height * 0.4);
    span(from + 8, from + 16, height * 0.72);
    span(from + 16, to - 16, height);
    span(to - 16, to - 8, height * 0.72);
    span(to - 8, to, height * 0.4);
  }

  void desert() {
    double lip = 0;
    for (final m in t.line.marks) {
      if (m.kind == 'lip') lip = m.s;
    }
    double from(String name) =>
        t.line.corners.firstWhere((c) => c.name == name).from;
    double to(String name) =>
        t.line.corners.firstWhere((c) => c.name == name).to;
    // The ravine's walls, and the cut faces over the cliff road.
    for (final right in [true, false]) {
      rock(lip + 34, to('Ravine mouth') - 14, right: right, height: 8.5);
    }
    final edge = from('Cliff edge');
    rock(edge + 60, edge + 150, right: true);
    rock(edge + 235, edge + 330, right: true, height: 7);
    rock(edge + 395, edge + 455, right: true);
    // Posts along the cliff, close enough to read its edge by.
    for (var s = edge - 40; s < to('Cliff edge') + 20; s += 8) {
      by(
        s,
        false,
        0.9,
        'tkMarkerPost',
        colour: s ~/ 8 % 2 == 0 ? 'Orange' : 'Yellow',
        room: 0.3,
        steep: 4,
      );
    }
    // The kicker's sides: tyres and banners, so its lip is seen in time.
    for (final right in [true, false]) {
      for (final back in [2.0, 6.0, 10.0]) {
        by(lip - back, right, 2.0, 'tkTyreWall', colour: 'Yellow and black');
      }
      for (final back in [4.0, 16.0, 28.0, 40.0]) {
        by(lip - back, right, 3.6, 'avBanner', colour: 'Yellow and teal');
      }
    }
    for (final name in ['The berm', 'Low berm']) {
      final (mid, right) = _corner(name);
      for (final on in [-2.6, 0.0, 2.6]) {
        by(mid + on, right, 1.9, 'tkTyreWall', colour: 'Lime and pink');
      }
    }
    bendLamps(const {'The berm', 'Ravine right', 'Low berm'}, 'Grape');
    lamp(t.start + 10, true, 'sfLampTall', 'Grape');
    lamp(t.finish - 14, true, 'sfLampTall', 'Grape');
    // The camp by the start.
    {
      final x = t.pads[0].x - ox, z = t.pads[0].z - oz;
      put('wcTent', x - 4, z + 11, turn: 2, colour: 'Flame orange', room: 1.6);
      put('wcTent', x + 1, z + 11, turn: 2, colour: 'Sky blue', room: 1.6);
      put('wcDrumTable', x + 5, z + 10, turn: 2, colour: 'Lime', room: 0.8);
      put('wcDrum', x + 7, z + 10, turn: 2, colour: 'Sun yellow', room: 0.7);
      put('wcDrum', x + 8.2, z + 10.4, turn: 2, colour: 'Plum', room: 0.7);
      put('wcTyres', x + 10, z + 10, turn: 2, colour: 'Pink top', room: 0.7);
      put('wcTyres', x + 11.2, z + 10.4, turn: 2, colour: 'Aqua', room: 0.7);
      put('grVending', x - 8, z + 10, turn: 2, room: 0.6);
    }
    // A tin shack by the finish.
    {
      final x = t.pads[1].x - ox, z = t.pads[1].z - oz;
      for (final o in [11.0, 12.5, 14.0]) {
        if (_building(
          BuildingType.shack,
          x - o,
          z + 12,
          BuildingFacing.right,
          null,
        )) {
          break;
        }
      }
      put('wcDrum', x - 9, z + 5, turn: 1, colour: 'Rust red', room: 0.7);
      put('wcDrum', x - 9.4, z + 3.8, turn: 1, colour: 'Lime', room: 0.7);
      put('wcTyres', x - 9, z + 2, turn: 1, colour: 'White top', room: 0.7);
      put('grVending', x - 9.5, z, turn: 1, room: 0.6);
      put('sfBench', x - 9.5, z - 3, turn: 1, colour: 'Yellow', room: 1.2);
    }
    trees(inside: 3, bank: 4, open: 160);
    low(8, const [
      ('ntRockBoulder', 'Sandstone', 1.0),
      ('ntRockPile', 'Sandstone', 1.2),
      ('ntRockTall', 'Sandstone', 1.0),
      ('wlStones', 'Dusk violet', 1.4),
      ('wlShrub', 'Blue agave', 1.0),
      ('wlShrub', 'Lime yucca', 1.0),
      ('wlDryBush', 'Straw gold', 1.2),
      ('ntGrassTall', 'Dry straw', 0.8),
    ]);
  }

  static int _na(String id) => roadSignSets
      .firstWhere((s) => s.object == 'rsNaBoard')
      .signs
      .indexWhere((s) => s.id == id);

  // ---------------------------------------------------------- the town

  bool _building(
    BuildingType type,
    double x,
    double z,
    BuildingFacing facing,
    AreaBuilding Function(AreaBuilding)? look, {
    int? floors,
    double level = 2.8,
  }) {
    var b = type.make('b${buildings.length + 1}', 0, 0);
    if (floors != null) b = b.copyWith(floors: floors);
    if (look != null) b = look(b);
    b = b.copyWith(facing: facing);
    final (cw, cd) = b.cells;
    final gx = ((x + hw) / RoomDesign.cell - cw / 2).round();
    final gz = ((z + hd) / RoomDesign.cell - cd / 2).round();
    b = b.copyWith(x: gx, z: gz);
    final ex = cw * RoomDesign.cell / 2, ez = cd * RoomDesign.cell / 2;
    var lo = 1e9, hi = -1e9;
    for (var a = -1.0; a <= 1; a += 0.5) {
      for (var c = -1.0; c <= 1; c += 0.5) {
        final px = x + a * (ex + 1.5), pz = z + c * (ez + 1.5);
        final o = off(px, pz);
        if (o < half + 3.4 || o < half + _clear(px, pz)) return false;
        final h = ground(px, pz);
        lo = math.min(lo, h);
        hi = math.max(hi, h);
      }
    }
    if (hi - lo > level) return false;
    if (taken.any(
      (k) =>
          (k.$1 - x).abs() < ex + k.$3 * 0.8 + 0.6 &&
          (k.$2 - z).abs() < ez + k.$3 * 0.8 + 0.6,
    )) {
      return false;
    }
    // (Its ground, in squares, so what stands near it can.)
    for (var a = -ex + 1; a < ex; a += 2) {
      for (var c = -ez + 1; c < ez; c += 2) {
        taken.add((x + a, z + c, 1.6));
      }
    }
    final yaw = facing.yaw;
    final front =
        facing == BuildingFacing.front || facing == BuildingFacing.back
        ? ez
        : ex;
    // (Its doorway kept clear.)
    for (final far in [1.0, 2.5]) {
      taken.add((
        x + math.sin(yaw) * (front + far),
        z + math.cos(yaw) * (front + far),
        1.2,
      ));
    }
    buildings.add(b);
    return true;
  }

  void town() {
    // The lamps first: they keep their places by the road.
    for (var s = 24.0, k = 0; s < length; s += 54, k++) {
      final top = s > 700 && s < 1040;
      lamp(
        s,
        k.isEven,
        top ? 'sfLampPost' : 'sfLampTall',
        top ? 'Hot pink' : const ['Grape', 'Cherry'][k % 2],
      );
    }
    for (var s = 60.0; s < 330; s += 27) {
      by(s, false, 2.6, 'sfUtilityPole', colour: 'Painted blue', steep: 3);
    }
    const fronts = [
      BuildingType.mainStreet,
      BuildingType.shop,
      BuildingType.capsule,
      BuildingType.shop,
      BuildingType.nightBlock,
      BuildingType.autoShop,
      BuildingType.mainStreet,
      BuildingType.domeHouse,
    ];
    const homes = [
      BuildingType.house,
      BuildingType.domeHouse,
      BuildingType.house,
      BuildingType.shop,
      BuildingType.inn,
      BuildingType.adobe,
      BuildingType.house,
      BuildingType.workshop,
      BuildingType.capsule,
      BuildingType.house,
      BuildingType.cabin,
      BuildingType.shop,
      BuildingType.towerWing,
    ];
    const crown = [
      BuildingType.domeComplex,
      BuildingType.capsule,
      BuildingType.domeHouse,
      BuildingType.towerWing,
      BuildingType.capsule,
      BuildingType.house,
    ];
    final ways = [
      for (final w in buildingColourways)
        if (w.id != 'plain' && w.id != 'neon') w,
    ];
    AreaBuilding Function(AreaBuilding) look(int part, int n) {
      final way = ways[(part * 2 + n % 3) % ways.length];
      return (b) => way
          .on(b)
          .copyWith(
            wings: [for (final w in b.wings) w.copyWith(part: way.on(w.part))],
          );
    }

    var n = 0;
    for (var s = 14.0; s < length; s += 17) {
      final kinds = s < 90 || s > 1500
          ? fronts
          : s > 700 && s < 1100
          ? crown
          : homes;
      for (final right in [false, true]) {
        // (Every 150 m a neighbourhood of its own: four kinds of its street's,
        // three colourways.)
        final part = s ~/ 150;
        for (var skip = 0; skip < 4; skip++) {
          final type = kinds[(part * 2 + (n + skip) % 4) % kinds.length];
          if (_onStreet(type, s, right, look(part, n), n)) {
            n += skip + 1;
            break;
          }
        }
      }
    }
    by(24, false, 2.6, 'sfBusStop', colour: 'Lime', room: 2);
    by(1530, true, 2.6, 'sfBusStop', colour: 'Pink', room: 2, steep: 2);
    trees(inside: 4, bank: 3, open: 70);
    low(11, const [
      ('ntBushRound', 'Azalea', 1.2),
      ('ntBushWide', 'Hydrangea', 1.3),
      ('ntFlowerMound', 'Sunny', 0.8),
      ('ntBushCone', 'Frosted mint', 0.9),
      ('ntHedge', 'Gold tip', 0.8),
      ('ntFlowerSpikes', 'Coral', 0.6),
    ]);
  }

  /// A building facing the road [s] metres along it, as near as it fits.
  bool _onStreet(
    BuildingType type,
    double s,
    bool right,
    AreaBuilding Function(AreaBuilding) look,
    int n,
  ) {
    final deep = type.make('', 0, 0).depth * RoomDesign.cell;
    for (final o in [4.8, 7.5, 10.5]) {
      final (x, z, fx, fz) = beside(s, right, o + deep / 2);
      final sg = right ? 1.0 : -1.0;
      final way = [
        BuildingFacing.front,
        BuildingFacing.right,
        BuildingFacing.back,
        BuildingFacing.left,
      ][facing(fz * sg, -fx * sg)];
      if (_building(
        type,
        x,
        z,
        way,
        type == BuildingType.nightBlock ? null : look,
        floors: switch (type) {
          BuildingType.house => 1 + n % 3,
          BuildingType.nightBlock => 4,
          _ => null,
        },
      )) {
        _beforeShop(buildings.last, x, z, way, n);
        return true;
      }
    }
    return false;
  }

  /// A drinks machine, a post box, a bench or a planter by a shop's front.
  void _beforeShop(
    AreaBuilding b,
    double x,
    double z,
    BuildingFacing way,
    int k,
  ) {
    final yaw = way.yaw;
    final wide = b.width * RoomDesign.cell / 2 - 1.2;
    final deep = b.depth * RoomDesign.cell / 2 + 0.9;
    void at(double along, String type, String? colour) {
      put(
        type,
        x + math.cos(yaw) * along + math.sin(yaw) * deep,
        z - math.sin(yaw) * along + math.cos(yaw) * deep,
        turn: const {
          BuildingFacing.front: 0,
          BuildingFacing.right: 1,
          BuildingFacing.back: 2,
          BuildingFacing.left: 3,
        }[way],
        colour: colour,
        room: 0.2,
        steep: 2,
      );
    }

    if (b.ground == GroundFloor.shop) {
      if (k % 3 < 2) at(wide, 'grVending', null);
    } else if (k % 5 == 0) {
      at(wide, 'sfPostBox', 'Yellow');
    }
  }
}
