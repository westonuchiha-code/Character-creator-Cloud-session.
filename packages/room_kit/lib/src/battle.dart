/// A room's battle set-up (a battle setting for a turn-based game): where
/// the party and the enemies stand, the battle camera, and outdoors a far
/// backdrop round the area (hills, a treeline) so its edges are not
/// empty. Only the places: what happens in a battle is the game's.
library;

import 'dart:math' as math;

import 'build.dart' show roughClearance, roughSag;
import 'battle_space.dart';
import 'design.dart';
import 'read.dart';

/// A far backdrop round an outdoor battle: silhouettes standing in the
/// haze past the area's edge.
enum BattleBackdrop {
  none('None'),
  hills('Far hills'),
  treeline('Treeline'),
  hillsAndTrees('Hills and trees');

  const BattleBackdrop(this.label);
  final String label;

  static BattleBackdrop byName(Object? v) => values.firstWhere(
    (b) => b.name == v,
    orElse: () => BattleBackdrop.hillsAndTrees,
  );
}

/// A spot someone stands on in a battle: room-space metres (the room's
/// middle is 0, 0).
class BattleSpot {
  const BattleSpot(this.x, this.z);
  final double x, z;

  /// The same spot standing at ([x], [z]).
  BattleSpot movedTo(double x, double z) => BattleSpot(x, z);

  Map<String, Object?> toJson() => {'x': x, 'z': z};

  static BattleSpot? fromJson(Object? j) {
    if (j is! Map) return null;
    final x = numOf(j['x']), z = numOf(j['z']);
    if (x == null || z == null) return null;
    return BattleSpot(x.toDouble(), z.toDouble());
  }

  @override
  bool operator ==(Object other) =>
      other is BattleSpot &&
      other.runtimeType == runtimeType &&
      other.x == x &&
      other.z == z;

  @override
  int get hashCode => Object.hash(x, z);
}

/// The battle camera: where it stands, the point it looks at (room-space
/// metres, y up from the floor) and its vertical field of view (degrees).
class BattleCamera {
  const BattleCamera(this.position, this.aim, {this.fov = defaultFov});
  final (double, double, double) position, aim;
  final double fov;

  static const defaultFov = 45.0;

  /// Its turn and tilt (radians; engine3d's Camera: 0, 0 looks along -z).
  (double, double) get yawPitch {
    final dx = aim.$1 - position.$1,
        dy = aim.$2 - position.$2,
        dz = aim.$3 - position.$3;
    final flat = math.sqrt(dx * dx + dz * dz);
    return (math.atan2(-dx, -dz), math.atan2(dy, flat));
  }

  Map<String, Object?> toJson() => {
    'position': [position.$1, position.$2, position.$3],
    'aim': [aim.$1, aim.$2, aim.$3],
    'fov': fov,
  };

  static BattleCamera? fromJson(Object? j) {
    if (j is! Map) return null;
    (double, double, double)? v(Object? l) =>
        l is List && l.length == 3 && l.every((e) => numOf(e) != null)
        ? (
            (l[0] as num).toDouble(),
            (l[1] as num).toDouble(),
            (l[2] as num).toDouble(),
          )
        : null;
    final p = v(j['position']), a = v(j['aim']);
    if (p == null || a == null) return null;
    final fov = (numOf(j['fov'])?.toDouble() ?? defaultFov).clamp(20.0, 90.0);
    return BattleCamera(p, a, fov: fov);
  }

  @override
  bool operator ==(Object other) =>
      other is BattleCamera &&
      other.position == position &&
      other.aim == aim &&
      other.fov == fov;

  @override
  int get hashCode => Object.hash(position, aim, fov);
}

/// Where a vehicle stands parked at a battle, when the place was made
/// for it: a spot with a way of its own to face ([turn]: degrees about
/// y, 0 faces +z) and the clear ground it has ([width] across, [length]
/// along the way it faces, metres). A plain [BattleSpot] faces the
/// enemies.
class BattleParking extends BattleSpot {
  const BattleParking(
    super.x,
    super.z, {
    this.turn = 0,
    this.width = 2.6,
    this.length = 5.5,
  });
  final double width, length;
  final int turn;

  @override
  BattleParking movedTo(double x, double z) =>
      BattleParking(x, z, turn: turn, width: width, length: length);

  @override
  Map<String, Object?> toJson() => {
    'x': x,
    'z': z,
    'turn': turn,
    'width': width,
    'length': length,
  };

  /// A parked vehicle's spot: with its own way to face where [j] has
  /// one.
  static BattleSpot? fromJson(Object? j) {
    if (j is! Map) return null;
    final x = numOf(j['x']), z = numOf(j['z']), t = numOf(j['turn']);
    final w = numOf(j['width']), l = numOf(j['length']);
    if (x == null || z == null) return null;
    if (t == null) return BattleSpot.fromJson(j);
    return BattleParking(
      x.toDouble(),
      z.toDouble(),
      turn: t.round(),
      width: w?.toDouble() ?? 2.6,
      length: l?.toDouble() ?? 5.5,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BattleParking &&
      other.x == x &&
      other.z == z &&
      other.turn == turn &&
      other.width == width &&
      other.length == length;

  @override
  int get hashCode => Object.hash(x, z, turn, width, length);
}

/// Whose spots: the party's, the enemies', the one huge enemy's (a boss
/// standing alone in the group's place) or the parked vehicles'
/// (a game's tanks, cars or mounts beside the party; none unless asked
/// for). [min] to [max] spots of each.
enum BattleSide {
  party('Party', 1, RoomBattle.maxParty),
  enemies('Enemies', 1, RoomBattle.maxEnemies),
  huge('Huge enemy', 0, 1),
  vehicles('Parked vehicles', 0, RoomBattle.maxVehicles);

  const BattleSide(this.label, this.min, this.max);
  final String label;
  final int min, max;
}

/// A room's battle set-up: the [party]'s spots (1 to [maxParty]), the
/// [enemies]' (1 to [maxEnemies]), the parked [vehicles]' (0 to
/// [maxVehicles]), the one [huge] enemy's in the group's place (or
/// none), the [camera] (null: framed to see both sides,
/// [battleFraming]), a second, closer camera ([closeCamera]: none unless
/// the place was made with one) and, outdoors, the [backdrop].
class RoomBattle {
  const RoomBattle({
    required this.party,
    required this.enemies,
    this.camera,
    this.closeCamera,
    this.backdrop = BattleBackdrop.hillsAndTrees,
    this.huge,
    this.vehicles = const [],
  });

  static const maxParty = 4, maxEnemies = 6, maxVehicles = 4;

  final List<BattleSpot> party, enemies;

  /// Where one huge enemy stands (a boss the size of a house), in place
  /// of the group (null: this place has no such spot).
  final BattleSpot? huge;

  /// Where vehicles stand parked in the battle (empty: none, as every
  /// set-up before them); a [BattleParking] has its own way to face.
  final List<BattleSpot> vehicles;

  /// [side]'s spots.
  List<BattleSpot> spotsOf(BattleSide side) => switch (side) {
    BattleSide.party => party,
    BattleSide.enemies => enemies,
    BattleSide.huge => [?huge],
    BattleSide.vehicles => vehicles,
  };

  /// With [side]'s spots [list].
  RoomBattle withSpots(BattleSide side, List<BattleSpot> list) =>
      switch (side) {
        BattleSide.party => copyWith(party: list),
        BattleSide.enemies => copyWith(enemies: list),
        BattleSide.huge => copyWith(huge: () => list.firstOrNull),
        BattleSide.vehicles => copyWith(vehicles: list),
      };

  /// The next spot for one more of [side]: along its row from the last
  /// one; the first parked vehicle stands behind the party, away from
  /// the enemies; the huge enemy behind the group. On clear ground, as
  /// [nextSpot]: a vehicle with its whole length free, the huge enemy
  /// with as much round it as there is (null: that side is full, or
  /// there is no clear ground left).
  BattleSpot? nextSpotOf(RoomDesign d, BattleSide side) => switch (side) {
    BattleSide.party => nextSpot(d, party: true),
    BattleSide.enemies => nextSpot(d, party: false),
    BattleSide.huge => huge == null ? _hugeSpot(d) : null,
    BattleSide.vehicles =>
      vehicles.length < maxVehicles ? _vehicleSpot(d) : null,
  };

  /// The way from the party to the enemies, along x or z.
  (double, double) get _ahead {
    final (px, pz) = _middle(party);
    final (ex, ez) = _middle(enemies);
    final dx = ex - px, dz = ez - pz;
    if (dz.abs() >= dx.abs()) return (0, dz > 0 ? 1 : -1);
    return (dx > 0 ? 1 : -1, 0);
  }

  /// Room round the huge enemy's spot (metres), the most there is first:
  /// a boss the size of a house, down to one twice a person's.
  static const _hugeRoom = [7.5, 6.0, 4.5, 3.0, 2.0, 1.2];

  BattleSpot? _hugeSpot(RoomDesign d) {
    final space = BattleSpace.of(d);
    final (ax, az) = _ahead;
    final (ex, ez) = _middle(enemies);
    final (px, pz) = _middle(party);
    final x = ex + ax * 3, z = ez + az * 3;
    // (In the group's place, so not on the party's side of it nor on a
    // parked vehicle.)
    bool theirs(BattleSpot s, double room) =>
        (s.x - px) * ax + (s.z - pz) * az >= 2 &&
        spotApart(s, party, room + 1) &&
        spotApart(s, vehicles, room + 2);
    for (final room in _hugeRoom) {
      final s = space.nearestWhere(
        x,
        z,
        (s) =>
            theirs(s, room) &&
            space.clearOver(
              s.x,
              s.z,
              room,
              (dx, dz) => dx * dx + dz * dz <= room * room,
              tall: d.outdoor ? 7.5 : math.min(7.5, d.height - 0.5),
            ),
        reach: 8,
      );
      if (s != null) return s;
    }
    final all = [...party, ...vehicles];
    return space.nearest(x, z, all) ?? space.nearest(x, z, all, apart: 0.6);
  }

  BattleSpot? _vehicleSpot(RoomDesign d) {
    final space = BattleSpace.of(d);
    final (ax, az) = _ahead;
    double ahead(BattleSpot s) => s.x * ax + s.z * az;
    double along(BattleSpot s) => az != 0 ? s.x : s.z;
    BattleSpot at(double along, double ahead) => az != 0
        ? BattleSpot(_cm(along), _cm(ahead * az))
        : BattleSpot(_cm(ahead * ax), _cm(along));
    const step = 2.4;
    final (px, pz) = _middle(party);
    final back = px * ax + pz * az;
    final front = ahead(BattleSpot(_middle(enemies).$1, _middle(enemies).$2));
    final BattleSpot first;
    if (vehicles.isEmpty) {
      first = at(party.map(along).reduce(math.min), back - 3);
    } else {
      final last = vehicles.last;
      final w = (az != 0 ? d.widthM : d.depthM) / 2 - 0.4;
      var v = along(last) + step;
      if (v > w) v = vehicles.map(along).reduce(math.min) - step;
      first = at(v, ahead(last));
    }
    final people = [...party, ...enemies, ?huge];
    // ([wide] by [long] metres of its own, nobody in it.)
    bool fits(BattleSpot s, double wide, double long) {
      final turn = battleSideFacing(this, s, BattleSide.vehicles);
      final own = _box(turn, wide, long);
      if (people.any(
        (p) => _box(turn, wide + 0.6, long + 0.6)(p.x - s.x, p.z - s.z),
      )) {
        return false;
      }
      for (final v in vehicles) {
        if ((along(v) - along(s)).abs() < wide &&
            (ahead(v) - ahead(s)).abs() < long) {
          return false;
        }
      }
      if (huge case final h? when !spotApart(s, [h], 6)) return false;
      return space.clearOver(s.x, s.z, long, own);
    }

    // (Not between the two sides.)
    bool aside(BattleSpot s) =>
        ahead(s) <= back - 2 ||
        ahead(s) >= front + 2 ||
        (along(s) - along(party.first)).abs() > 8;
    final (wide, long) = _vehicleSize;
    for (final (test, reach) in <(bool Function(BattleSpot), double?)>[
      ((s) => ahead(s) <= back - 2 && fits(s, wide, long), 10),
      ((s) => aside(s) && fits(s, wide, long), 15),
      ((s) => ahead(s) <= back - 1 && fits(s, 1.8, 3.6), null),
      ((s) => fits(s, 1.8, 3.6), null),
    ]) {
      final s = space.nearestWhere(first.x, first.z, test, reach: reach);
      if (s != null) return s;
    }
    final all = [...people, ...vehicles];
    return space.nearest(first.x, first.z, all) ??
        space.nearest(first.x, first.z, all, apart: 0.6);
  }

  final BattleCamera? camera;

  /// A second camera, close on the enemy, beside [camera], which has the
  /// whole fight: a game picks, or cuts between them (null: none).
  final BattleCamera? closeCamera;
  final BattleBackdrop backdrop;

  /// A set-up for [d]: four party spots in a row in front of the middle,
  /// three enemies facing them behind it. Where something stands there (a
  /// house, a tree, a lake, a slope), the nearest ground to the middle
  /// with room for both sides and for the camera to see them, turned a
  /// quarter or closer together if need be.
  factory RoomBattle.standard(RoomDesign d) {
    final space = BattleSpace.of(d);
    final gap = math.min(3.0, d.depthM / 2 - 0.6);
    final plain = _sides(0, 0, 0, gap, 1, d);
    if (_clear(space, plain) && _filmed(d, plain) == 1) return plain;
    RoomBattle? best;
    var bestSeen = -1.0, tries = 0;
    // (At their full size first; then closer together.)
    for (final size in const [1.0, 0.8, 0.65]) {
      final reach = math.max(d.widthM, d.depthM) / 2;
      final step = math.max(0.5, reach / 40);
      for (var r = 0.0; r <= reach * 1.42; r += step) {
        final n = r == 0 ? 1 : math.max(8, (r * 2 * math.pi / step).ceil());
        for (var i = 0; i < n; i++) {
          final a = i * 2 * math.pi / n;
          final x = math.cos(a) * r, z = math.sin(a) * r;
          if (x.abs() > d.widthM / 2 || z.abs() > d.depthM / 2) continue;
          for (var turn = 0; turn < 4; turn++) {
            final b = _sides(x, z, turn, 3.0 * size, size, null);
            if (!_clear(space, b)) continue;
            final seen = _filmed(d, b);
            if (seen > bestSeen) {
              best = b;
              bestSeen = seen;
            }
            if (seen == 1 || ++tries >= 80) return best!;
          }
        }
      }
      if (best != null) return best;
    }
    // (No room for them all together: each on the clear ground nearest
    // their place in the row.)
    final taken = <BattleSpot>[];
    BattleSpot near(BattleSpot s) {
      final c =
          space.nearest(s.x, s.z, taken) ??
          space.nearest(s.x, s.z, taken, apart: 0.6) ??
          s;
      taken.add(c);
      return c;
    }

    return RoomBattle(
      party: [for (final s in plain.party) near(s)],
      enemies: [for (final s in plain.enemies) near(s)],
    );
  }

  /// Both sides round ([x], [z]), [gap] metres either side of it, turned
  /// [turn] quarters, their rows [size] times as wide ([d]: kept on its
  /// floor).
  static RoomBattle _sides(
    double x,
    double z,
    int turn,
    double gap,
    double size,
    RoomDesign? d,
  ) {
    BattleSpot at(int i, int n, double step, double out) {
      var along = (i - (n - 1) / 2) * step * size;
      if (d != null) {
        final w = d.widthM / 2 - 0.4;
        along = along.clamp(-w, w);
      }
      final (dx, dz) = switch (turn % 4) {
        0 => (along, out),
        1 => (out, -along),
        2 => (-along, -out),
        _ => (-out, along),
      };
      return BattleSpot(_cm(x + dx), _cm(z + dz));
    }

    return RoomBattle(
      party: [for (var i = 0; i < 4; i++) at(i, 4, 1.4, gap)],
      enemies: [for (var i = 0; i < 3; i++) at(i, 3, 2.0, -gap)],
    );
  }

  /// Whether every spot of [b] is on clear ground, both sides at about
  /// one height.
  static bool _clear(BattleSpace space, RoomBattle b) {
    var lo = double.infinity, hi = double.negativeInfinity;
    for (final s in [...b.party, ...b.enemies]) {
      if (!space.clear(s.x, s.z)) return false;
      final y = groundHeight(space.d, s.x, s.z);
      lo = math.min(lo, y);
      hi = math.max(hi, y);
    }
    return hi - lo <= 1.5;
  }

  /// How well the framed camera sees [b] in [d] (1: every spot).
  static double _filmed(RoomDesign d, RoomBattle b) => _frame(d, b).$2;

  static double _cm(double v) => (v * 100).round() / 100;

  /// The next spot for one more of [side] (party or enemies): along the
  /// row from the last one, on clear ground (null: that side is full, or
  /// there is no clear ground left).
  BattleSpot? nextSpot(RoomDesign d, {required bool party}) {
    final list = party ? this.party : enemies;
    if (list.length >= (party ? maxParty : maxEnemies)) return null;
    final space = BattleSpace.of(d);
    final step = party ? 1.4 : 2.0;
    // (Across the way they face, along x or z.)
    final (px, pz) = _middle(this.party);
    final (ex, ez) = _middle(enemies);
    final alongX = (ez - pz).abs() >= (ex - px).abs();
    double of(BattleSpot s) => alongX ? s.x : s.z;
    BattleSpot at(double v) => alongX
        ? BattleSpot(_cm(v), list.last.z)
        : BattleSpot(list.last.x, _cm(v));
    final all = [...this.party, ...enemies];
    // (Nor on a parked vehicle; the party not where the huge enemy is.)
    bool free(BattleSpot s) =>
        space.clear(s.x, s.z) &&
        !vehicles.any((v) => _onVehicle(this, v, s)) &&
        !(party && huge != null && !spotApart(s, [huge!], 3));
    bool fits(BattleSpot s) => spotApart(s, all, step * 0.6) && free(s);
    // (On along the row, or back the other way at the room's side.)
    final ends = [
      at(of(list.last) + step),
      at(list.map(of).reduce(math.min) - step),
      at(list.map(of).reduce(math.max) + step),
    ];
    for (final s in ends) {
      if (fits(s)) return s;
    }
    final s = ends.first;
    BattleSpot? near(double apart) => space.nearestWhere(
      s.x,
      s.z,
      (s) => spotApart(s, all, apart) && free(s),
    );
    return near(step * 0.8) ?? near(0.6);
  }

  RoomBattle copyWith({
    List<BattleSpot>? party,
    List<BattleSpot>? enemies,
    List<BattleSpot>? vehicles,
    BattleCamera? Function()? camera,
    BattleCamera? Function()? closeCamera,
    BattleBackdrop? backdrop,
    BattleSpot? Function()? huge,
  }) => RoomBattle(
    party: party ?? this.party,
    enemies: enemies ?? this.enemies,
    camera: camera == null ? this.camera : camera(),
    closeCamera: closeCamera == null ? this.closeCamera : closeCamera(),
    backdrop: backdrop ?? this.backdrop,
    huge: huge == null ? this.huge : huge(),
    vehicles: vehicles ?? this.vehicles,
  );

  /// Kept inside a [width] × [depth] metre area (half a metre from its
  /// edges), whole sides kept to their limits.
  RoomBattle fittedTo(RoomDesign d) {
    final w = d.widthM / 2 - 0.25, dp = d.depthM / 2 - 0.25;
    BattleSpot fit(BattleSpot s) =>
        s.movedTo(_cm(s.x.clamp(-w, w)), _cm(s.z.clamp(-dp, dp)));
    final p = [for (final s in party.take(maxParty)) fit(s)];
    final e = [for (final s in enemies.take(maxEnemies)) fit(s)];
    final h = huge == null ? null : fit(huge!);
    final v = [for (final s in vehicles.take(maxVehicles)) fit(s)];
    final same =
        _listEq(p, party) &&
        _listEq(e, enemies) &&
        h == huge &&
        _listEq(v, vehicles) &&
        p.isNotEmpty &&
        e.isNotEmpty;
    if (same) return this;
    final std = RoomBattle.standard(d);
    return copyWith(
      party: p.isEmpty ? std.party : p,
      enemies: e.isEmpty ? std.enemies : e,
      huge: () => h,
      vehicles: v,
    );
  }

  Map<String, Object?> toJson() => {
    'party': [for (final s in party) s.toJson()],
    'enemies': [for (final s in enemies) s.toJson()],
    if (camera != null) 'camera': camera!.toJson(),
    if (closeCamera != null) 'closeCamera': closeCamera!.toJson(),
    'backdrop': backdrop.name,
    if (huge != null) 'huge': huge!.toJson(),
    if (vehicles.isNotEmpty) 'vehicles': [for (final v in vehicles) v.toJson()],
  };

  static RoomBattle? fromJson(Object? j) {
    if (j is! Map) return null;
    List<BattleSpot> spots(Object? l, int max) => [
      if (l is List)
        for (final s in l.take(max)) ?BattleSpot.fromJson(s),
    ];
    final p = spots(j['party'], maxParty), e = spots(j['enemies'], maxEnemies);
    if (p.isEmpty || e.isEmpty) return null;
    return RoomBattle(
      party: p,
      enemies: e,
      camera: BattleCamera.fromJson(j['camera']),
      closeCamera: BattleCamera.fromJson(j['closeCamera']),
      backdrop: BattleBackdrop.byName(j['backdrop']),
      huge: BattleSpot.fromJson(j['huge']),
      vehicles: [
        if (j['vehicles'] case final List l)
          for (final v in l.take(maxVehicles)) ?BattleParking.fromJson(v),
      ],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomBattle &&
      _listEq(other.party, party) &&
      _listEq(other.enemies, enemies) &&
      other.camera == camera &&
      other.closeCamera == closeCamera &&
      other.backdrop == backdrop &&
      other.huge == huge &&
      _listEq(other.vehicles, vehicles);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(party),
    Object.hashAll(enemies),
    camera,
    closeCamera,
    backdrop,
    huge,
    Object.hashAll(vehicles),
  );
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Where spot [s] stands in [d]: x, the ground's height there, z.
(double, double, double) battleSpotAt(RoomDesign d, BattleSpot s) =>
    (s.x, groundHeight(d, s.x, s.z), s.z);

/// Whether something stands on spot [s] of [d], or it is off the floor: a
/// thing, a building, water (a fighter put there would be in it).
bool battleSpotTaken(RoomDesign d, BattleSpot s) =>
    BattleSpace.of(d).taken(s.x, s.z);

/// The ground a parked vehicle takes where its spot has no size of its
/// own (metres across, along).
const _vehicleSize = (2.2, 4.8);

/// Whether a point (metres from the middle) is in a box [wide] across and
/// [long] along the way [turn] faces.
bool Function(double dx, double dz) _box(
  double turn,
  double wide,
  double long,
) {
  final s = math.sin(turn), c = math.cos(turn);
  return (dx, dz) =>
      (dx * c - dz * s).abs() <= wide / 2 &&
      (dx * s + dz * c).abs() <= long / 2;
}

/// Whether someone at [s] would stand on the vehicle parked at [v].
bool _onVehicle(RoomBattle b, BattleSpot v, BattleSpot s) {
  final (wide, long) = v is BattleParking ? (v.width, v.length) : _vehicleSize;
  return _box(
    battleSideFacing(b, v, BattleSide.vehicles),
    wide + 0.6,
    long + 0.6,
  )(s.x - v.x, s.z - v.z);
}

/// Whether something stands where [side]'s spot [s] of [b] is, for the
/// size of what goes there: a person ([battleSpotTaken]), a vehicle's
/// body, or a huge enemy's feet.
bool battleSideSpotTaken(
  RoomDesign d,
  RoomBattle b,
  BattleSpot s,
  BattleSide side,
) => switch (side) {
  BattleSide.party || BattleSide.enemies => battleSpotTaken(d, s),
  BattleSide.huge => BattleSpace.of(
    d,
  ).takenOver(s.x, s.z, 1.0, (dx, dz) => dx * dx + dz * dz <= 1),
  BattleSide.vehicles => _vehicleSpotTaken(d, b, s),
};

/// Whether a vehicle parked at [s] has something on its ground: a thing,
/// someone's spot, or another vehicle.
bool _vehicleSpotTaken(RoomDesign d, RoomBattle b, BattleSpot s) {
  final turn = battleSideFacing(b, s, BattleSide.vehicles);
  final near = _box(turn, 2.4, 4.2);
  return BattleSpace.of(d).takenOver(s.x, s.z, 2.25, _box(turn, 1.8, 3.6)) ||
      [...b.party, ...b.enemies].any((p) => near(p.x - s.x, p.z - s.z)) ||
      !spotApart(s, b.vehicles.where((v) => v != s), 1.8);
}

/// The middle of [spots] (x, z).
(double, double) _middle(List<BattleSpot> spots) {
  var x = 0.0, z = 0.0;
  for (final s in spots) {
    x += s.x;
    z += s.z;
  }
  return (x / spots.length, z / spots.length);
}

/// The way spot [s] of [b] faces (its turn about y: 0 faces +z): the
/// party toward the enemies' middle, the enemies toward the party's.
double battleFacing(RoomBattle b, BattleSpot s, {required bool party}) {
  final (tx, tz) = _middle(party ? b.enemies : b.party);
  final dx = tx - s.x, dz = tz - s.z;
  if (dx * dx + dz * dz < 1e-6) return party ? math.pi : 0;
  return math.atan2(dx, dz);
}

/// The way spot [s] of [side] faces: the party and the parked vehicles
/// toward the enemies' middle, the enemies toward the party's.
double battleSideFacing(RoomBattle b, BattleSpot s, BattleSide side) =>
    s is BattleParking
    ? s.turn * math.pi / 180
    : battleFacing(
        b,
        s,
        party: side == BattleSide.party || side == BattleSide.vehicles,
      );

/// [b]'s camera: its own, or framed to see both sides: from behind the
/// party and off to one side, a little above, looking at the middle of
/// the field (indoors kept inside the walls, clear of a cave's rough rock,
/// and under the ceiling).
BattleCamera battleCameraOf(RoomDesign d, RoomBattle b) =>
    b.camera ?? battleFraming(d, b);

/// The framed camera for [b] in [d] (see [battleCameraOf]): never inside
/// a building or a thing, nor off the ground. Where the usual place is
/// taken, or something stands between it and a spot, it goes round the
/// other shoulder, further round or higher up.
BattleCamera battleFraming(RoomDesign d, RoomBattle b) {
  final last = _framed[d];
  if (last != null && last.$1 == b) return last.$2;
  final cam = _frame(d, b).$1;
  _framed[d] = (b, cam);
  return cam;
}

/// The last framing worked out for a design (it is asked for each frame
/// the battle camera is looked through).
final _framed = Expando<(RoomBattle, BattleCamera)>('battle framing');

/// The framed camera for [b] and how much of it it sees (1: every spot,
/// head and feet in the picture and nothing in front of them).
(BattleCamera, double) _frame(RoomDesign d, RoomBattle b) {
  final space = BattleSpace.of(d);
  final usual = _cameraFrom(d, b, _shoulder, _rise);
  BattleCamera? best;
  var bestSeen = -1.0;
  for (final rise in const [_rise, 0.45, 0.65, 0.9, 1.15]) {
    for (final turn in const [
      _shoulder,
      -_shoulder,
      0.35,
      -0.35,
      1.0,
      -1.0,
      0.0,
      1.4,
      -1.4,
    ]) {
      final c = turn == _shoulder && rise == _rise
          ? usual
          : _cameraFrom(d, b, turn, rise);
      final (x, y, z) = c.position;
      if (!space.open(x, y, z, wide: 0.3)) continue;
      final seen = _seen(space, b, c);
      if (seen > bestSeen) {
        best = c;
        bestSeen = seen;
      }
      if (seen == 1) return (c, 1);
    }
  }
  return (best ?? usual, math.max(0, bestSeen));
}

/// The usual shoulder (radians round from right behind the party) and
/// rise (about 17 degrees).
const _shoulder = 0.6435, _rise = 0.3;

/// How much of [b] [c] sees (0..1): a spot counts with its feet and head
/// in a 4:3 picture and nothing standing in front of it.
double _seen(BattleSpace space, RoomBattle b, BattleCamera c) {
  final (yaw, pitch) = c.yawPitch;
  final sy = math.sin(yaw), cy = math.cos(yaw);
  final sp = math.sin(pitch), cp = math.cos(pitch);
  final t = math.tan(c.fov / 2 * math.pi / 180);
  final all = [...b.party, ...b.enemies, ?b.huge, ...b.vehicles];
  var n = 0;
  for (final s in all) {
    final (x, y, z) = battleSpotAt(space.d, s);
    var good = true;
    for (final h in const [0.0, 1.8]) {
      final dx = x - c.position.$1,
          dy = y + h - c.position.$2,
          dz = z - c.position.$3;
      final flat = -sy * dx - cy * dz;
      final deep = flat * cp + dy * sp;
      final across = cy * dx - sy * dz, up = dy * cp - flat * sp;
      if (deep < 0.5 ||
          across.abs() > deep * t * 4 / 3 * 0.99 ||
          up.abs() > deep * t * 0.99) {
        good = false;
      }
    }
    if (good && space.sees(c.position, (x, y + 1.2, z))) n++;
  }
  return n / all.length;
}

/// The camera framing [b] from [turn] radians round from right behind the
/// party, looking down [rise] radians.
BattleCamera _cameraFrom(RoomDesign d, RoomBattle b, double turn, double rise) {
  final (px, pz) = _middle(b.party);
  final (ex, ez) = _middle(b.enemies);
  final cx = (px + ex) / 2, cz = (pz + ez) / 2;
  // (From the party toward the enemies, and across it.)
  var ax = ex - px, az = ez - pz;
  final al = math.sqrt(ax * ax + az * az);
  if (al < 1e-3) {
    ax = 0;
    az = -1;
  } else {
    ax /= al;
    az /= al;
  }
  final sx = -az, sz = ax;
  // (Far enough back to have every spot, with room round them.)
  var reach = 0.0;
  for (final s in [...b.party, ...b.enemies, ?b.huge, ...b.vehicles]) {
    final dx = s.x - cx, dz = s.z - cz;
    reach = math.max(reach, math.sqrt(dx * dx + dz * dz));
  }
  reach += 0.9;
  const fov = BattleCamera.defaultFov;
  final dist = reach / math.tan(fov / 2 * math.pi / 180) * 0.88;
  final back = math.cos(turn), side = math.sin(turn);
  var hx = -ax * back + sx * side, hz = -az * back + sz * side;
  final hl = math.sqrt(hx * hx + hz * hz);
  hx /= hl;
  hz /= hl;
  final ground = groundHeight(d, cx, cz);
  var x = cx + hx * dist * math.cos(rise);
  var z = cz + hz * dist * math.cos(rise);
  var y = ground + dist * math.sin(rise) + 0.8;
  if (!d.outdoor) {
    x = x.clamp(-d.widthM / 2 + 0.3, d.widthM / 2 - 0.3);
    z = z.clamp(-d.depthM / 2 + 0.3, d.depthM / 2 - 0.3);
    y = y.clamp(1.2, d.height - 0.3 - (d.rough ? roughSag : 0));
    // (A cave's walls bulge in past that: on toward the middle of the
    // field until it is clear of the rock.)
    if (d.rough) {
      final (fx, fz) = (x, z);
      for (var t = 0.0; t < 0.9; t += 0.02) {
        x = fx + (cx - fx) * t;
        z = fz + (cz - fz) * t;
        if (roughClearance(d, x, z, y: y - 0.6) >= 0.3) break;
      }
    }
  } else {
    final w = d.widthM / 2 - 0.3, dp = d.depthM / 2 - 0.3;
    y = math.max(y, groundHeight(d, x.clamp(-w, w), z.clamp(-dp, dp)) + 1.5);
  }
  double r(double v) => (v * 100).round() / 100;
  final c = BattleCamera((r(x), r(y), r(z)), (r(cx), r(ground + 0.8), r(cz)));
  // (In a cave it stands nearer: a wider lens keeps everyone in.)
  return d.rough && !d.outdoor
      ? BattleCamera(c.position, c.aim, fov: _fovFor(d, b, c))
      : c;
}

/// The field of view (degrees, [BattleCamera.defaultFov] to 80) with
/// which [c] has every spot of [b] in a 4:3 picture, feet to head, with a
/// little room round them.
double _fovFor(RoomDesign d, RoomBattle b, BattleCamera c) {
  final (yaw, pitch) = c.yawPitch;
  final (cy, sy) = (math.cos(yaw), math.sin(yaw));
  final (cp, sp) = (math.cos(pitch), math.sin(pitch));
  var t = 0.0;
  for (final s in [...b.party, ...b.enemies]) {
    final (x, y, z) = battleSpotAt(d, s);
    for (final up in const [0.0, 1.8]) {
      final dx = x - c.position.$1;
      final dy = y + up - c.position.$2;
      final dz = z - c.position.$3;
      final level = -sy * dx - cy * dz;
      final ahead = math.max(0.5, level * cp + dy * sp);
      final across = (cy * dx - sy * dz).abs();
      final high = (dy * cp - level * sp).abs();
      t = math.max(t, math.max(high, across * 3 / 4) / ahead);
    }
  }
  final fov = math.atan(t * 1.06) * 360 / math.pi;
  return fov.clamp(BattleCamera.defaultFov, 80.0).ceilToDouble();
}
