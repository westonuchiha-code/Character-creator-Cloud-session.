/// A room's battle set-up (a battle setting for a turn-based game): where
/// the party and the enemies stand, the battle camera, and outdoors a far
/// backdrop round the area (hills, a treeline) so its edges are not
/// empty. Only the places: what happens in a battle is the game's.
library;

import 'dart:math' as math;

import 'build.dart' show roughClearance, roughSag;
import 'design.dart';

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
    final x = j['x'], z = j['z'];
    if (x is! num || z is! num) return null;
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
        l is List && l.length == 3 && l.every((e) => e is num)
        ? (
            (l[0] as num).toDouble(),
            (l[1] as num).toDouble(),
            (l[2] as num).toDouble(),
          )
        : null;
    final p = v(j['position']), a = v(j['aim']);
    if (p == null || a == null) return null;
    final fov = ((j['fov'] as num?)?.toDouble() ?? defaultFov).clamp(
      20.0,
      90.0,
    );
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
    final x = j['x'], z = j['z'], t = j['turn'];
    final w = j['width'], l = j['length'];
    if (x is! num || z is! num) return null;
    if (t is! num) return BattleSpot.fromJson(j);
    return BattleParking(
      x.toDouble(),
      z.toDouble(),
      turn: t.round(),
      width: w is num ? w.toDouble() : 2.6,
      length: l is num ? l.toDouble() : 5.5,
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
  /// the enemies; the huge enemy behind the group (null: that side is
  /// full).
  BattleSpot? nextSpotOf(RoomDesign d, BattleSide side) {
    if (side == BattleSide.huge) {
      if (huge != null) return null;
      final (ex, ez) = _middle(enemies);
      final (_, pz) = _middle(party);
      final w = d.widthM / 2 - 0.4, dp = d.depthM / 2 - 0.4;
      return BattleSpot(
        _cm(ex.clamp(-w, w)),
        _cm((ez + (pz >= ez ? -3 : 3)).clamp(-dp, dp)),
      );
    }
    if (side != BattleSide.vehicles) {
      return nextSpot(d, party: side == BattleSide.party);
    }
    if (vehicles.length >= maxVehicles) return null;
    final w = d.widthM / 2 - 0.4, dp = d.depthM / 2 - 0.4;
    const step = 2.4;
    if (vehicles.isEmpty) {
      final (px, pz) = _middle(party);
      final (_, ez) = _middle(enemies);
      final away = pz >= ez ? 1.0 : -1.0;
      final x = party.map((s) => s.x).reduce(math.min);
      return BattleSpot(
        _cm(x.clamp(-w, w)),
        _cm((pz + away * 3).clamp(-dp, dp)),
      );
    }
    final last = vehicles.last;
    var x = last.x + step;
    if (x > w) x = vehicles.map((s) => s.x).reduce(math.min) - step;
    return BattleSpot(_cm(x.clamp(-w, w)), last.z);
  }

  final BattleCamera? camera;

  /// A second camera, close on the enemy, beside [camera], which has the
  /// whole fight: a game picks, or cuts between them (null: none).
  final BattleCamera? closeCamera;
  final BattleBackdrop backdrop;

  /// A set-up for [d]: four party spots in a row in front of the middle,
  /// three enemies facing them behind it.
  factory RoomBattle.standard(RoomDesign d) {
    final gap = math.min(3.0, d.depthM / 2 - 0.6);
    return RoomBattle(
      party: [for (var i = 0; i < 4; i++) _row(d, i, 4, 1.4, gap)],
      enemies: [for (var i = 0; i < 3; i++) _row(d, i, 3, 2.0, -gap)],
    );
  }

  /// Spot [i] of [n] in a row [step] apart at [z], kept on the floor.
  static BattleSpot _row(RoomDesign d, int i, int n, double step, double z) {
    final w = d.widthM / 2 - 0.4;
    final x = ((i - (n - 1) / 2) * step).clamp(-w, w);
    return BattleSpot(_cm(x), _cm(z));
  }

  static double _cm(double v) => (v * 100).round() / 100;

  /// The next spot for one more of [side] (party or enemies): along the
  /// row from the last one (null: that side is full).
  BattleSpot? nextSpot(RoomDesign d, {required bool party}) {
    final list = party ? this.party : enemies;
    if (list.length >= (party ? maxParty : maxEnemies)) return null;
    final last = list.last;
    final step = party ? 1.4 : 2.0;
    final w = d.widthM / 2 - 0.4;
    // (On along the row, or back the other way at the room's side.)
    var x = last.x + step;
    if (x > w) x = list.map((s) => s.x).reduce(math.min) - step;
    return BattleSpot(_cm(x.clamp(-w, w)), last.z);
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

/// The framed camera for [b] in [d] (see [battleCameraOf]).
BattleCamera battleFraming(RoomDesign d, RoomBattle b) {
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
  const fov = BattleCamera.defaultFov, rise = 0.3; // (About 17 degrees.)
  final dist = reach / math.tan(fov / 2 * math.pi / 180) * 0.88;
  var hx = -ax * 0.8 + sx * 0.6, hz = -az * 0.8 + sz * 0.6;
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
