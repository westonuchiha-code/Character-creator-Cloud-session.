part of 'dungeons.dart';

// Fresh dungeons: any number but a kind's own makes a new dungeon of
// that kind, the same every time for the same number. Which rooms there
// are, their sizes, where the ways through, the stairs, the locked door
// and its lever, the chests, the water and the rubble go all come from
// the number; the finishes, door styles and things are the kind's own
// (the ones its ready dungeon uses). Each one is checked by walking it
// ([dungeonProblems]) before it is given out.

/// A layout that did not work out: the next try is made.
class _Retry implements Exception {
  const _Retry(this.why);
  final String why;
  @override
  String toString() => why;
}

/// A kind's own pieces.
class _Kit {
  const _Kit({
    required this.kind,
    required this.down,
    required this.first,
    required this.last,
    required this.rooms,
    required this.looks,
    required this.way,
    required this.ways,
    required this.outside,
    required this.lockChance,
    required this.stuff,
    required this.items,
    required this.hoard,
    this.door,
    this.wall = const [],
    this.covers = const [],
    this.water,
    this.rows,
    this.rough = false,
    this.crumbled = false,
    this.vaulted = false,
    this.deckFinish,
    this.platforms = 0,
  });
  final String kind;
  final bool down;

  /// Its name: one of [first], one of [last], then the number.
  final List<String> first, last;

  /// Room names by role.
  final Map<String, List<String>> rooms;

  /// (floor, walls, ceiling) by role (`*`: any other).
  final Map<String, List<(String, String, String)>> looks;

  /// The open way through, the styles a way between rooms is drawn
  /// from, the way in from outside, and the door that locks.
  final String way;
  final List<String> ways;
  final String outside;
  final String? door;

  /// How often (0 to 1) the hoard is behind a locked door.
  final double lockChance;

  /// Floor things by role (`*`: any other), wall things, flat things
  /// walked over, the water channel, and what stands in rows (pillars).
  final Map<String, List<String>> stuff;
  final List<String> wall, covers;
  final String? water, rows;

  /// Item Creator presets: about the place, and the hoard's own.
  final List<String> items, hoard;
  final bool rough, crumbled, vaulted;
  final String? deckFinish;

  /// How often a chamber has a raised platform in its middle.
  final double platforms;
}

const _kits = <String, _Kit>{
  'cave': _Kit(
    kind: 'cave',
    down: true,
    first: ['Hollow', 'Drip', 'Glimmer', 'Bat', 'Cold', 'Whisper', 'Deep'],
    last: ['Cave', 'Grotto', 'Hollow', 'Burrow', 'Cavern'],
    rooms: {
      'entrance': ['Mouth', 'Opening', 'Way In'],
      'chamber': ['Gallery', 'Great Cavern', 'Long Cave', 'Crystal Hall'],
      'side': ['Nook', 'Pocket', 'Den', 'Alcove', 'Crawl'],
      'descent': ['The Drop', 'Shelf', 'Chasm'],
      'hoard': ['Hoard', 'Glitter Hole', 'Stash'],
    },
    looks: {
      'entrance': [('dgCaveDirt', 'dgCaveOchre', 'dgCaveOchre')],
      '*': [
        ('dgCaveScree', 'dgCaveCrystal', 'dgCaveCrystal'),
        ('dgCaveDirt', 'dgCaveRock', 'dgCaveRock'),
        ('dgCaveScree', 'dgCaveRock', 'dgCaveRock'),
        ('dgCaveDirt', 'dgCaveOchre', 'dgCaveOchre'),
      ],
    },
    way: 'archway',
    ways: ['archway'],
    outside: 'archway',
    lockChance: 0,
    stuff: {
      'entrance': [
        'ntFern',
        'ntGrassTuft',
        'ntRockBoulder',
        'ntRockPile',
        'ntRockSmall',
      ],
      '*': [
        'ntRockBoulder',
        'ntRockPile',
        'ntRockSmall',
        'ntRockMossy',
        'ntRockFlat',
        'dgStalagmites',
        'dgStalagmites',
        'dgCrystals',
      ],
    },
    items: ['Old Crate', 'Oak Barrel'],
    hoard: ['Open Treasure'],
    rough: true,
  ),
  'ruin': _Kit(
    kind: 'ruin',
    down: true,
    first: ['Ivy', 'Sunken', 'Fallen', 'Quiet', 'Rose', 'Lost', 'Owl'],
    last: ['Ruin', 'Temple', 'Keep', 'Abbey', 'Halls'],
    rooms: {
      'entrance': ['Gatehouse', 'Porch', 'Broken Gate'],
      'chamber': ['Court', 'Great Hall', 'Cloister', 'Pillared Hall'],
      'side': ['Shrine', 'Cell', 'Chapel', 'Store', 'Antechamber'],
      'descent': ['Crypt Stair', 'Deep Stair', 'Undercroft Stair'],
      'hoard': ['Vault', 'Treasury', 'Tomb'],
    },
    looks: {
      '*': [
        ('dgRuinFlags', 'dgRuinBlocks', 'dgRuinCourses'),
        ('dgRuinMoss', 'dgRuinRose', 'dgRuinCourses'),
        ('dgRuinFlags', 'dgRuinCourses', 'dgRuinCourses'),
        ('dgRuinFlags', 'dgRuinBlocks', 'dgRuinBlocks'),
        ('dgRuinMoss', 'dgRuinRose', 'dgRuinRose'),
      ],
    },
    way: 'archway',
    ways: ['archway', 'archway', 'plank'],
    outside: 'archway',
    door: 'plank',
    lockChance: 0.75,
    stuff: {
      'entrance': [
        'dgRuinWall',
        'dgRubble',
        'ntFern',
        'ntGrassTuft',
        'dgPillarBroken',
      ],
      '*': [
        'dgPillarBroken',
        'dgFallenBlocks',
        'dgRuinWall',
        'dgRubble',
        'dgRubble',
        'ntRockMossy',
        'ntFern',
      ],
    },
    rows: 'dgPillar',
    items: ['Teal Coffer', 'Driftwood Chest'],
    hoard: ['Pirate Chest'],
    crumbled: true,
    platforms: 0.4,
  ),
  'sewer': _Kit(
    kind: 'sewer',
    down: true,
    first: ['Low', 'Black', 'Storm', 'Rat', 'Iron', 'Murk', 'North'],
    last: ['Drain', 'Sewer', 'Culvert', 'Outfall', 'Tunnels'],
    rooms: {
      'entrance': ['Entry', 'Hatch Room', 'Access'],
      'chamber': ['Main Tunnel', 'Junction', 'Cistern', 'Sump'],
      'side': ['Pump Room', 'Valve Room', 'Store', 'Filter Room', 'Bay'],
      'descent': ['Overflow', 'Spillway', 'Shaft'],
      'hoard': ['Lair', 'Den', 'Nest'],
    },
    looks: {
      '*': [
        ('dgSewerGrime', 'dgSewerTileGrimy', 'dgSewerGrime'),
        ('dgSewerGrime', 'dgSewerBrick', 'dgSewerBrick'),
        ('dgSewerGrime', 'dgSewerBrick', 'dgSewerGrime'),
      ],
    },
    way: 'passage',
    ways: ['passage', 'archway', 'steel'],
    outside: 'steel',
    door: 'steel',
    lockChance: 0.75,
    stuff: {
      'side': ['dgPress', 'dgRubble', 'dgFallenBlocks'],
      '*': ['dgRubble', 'dgRubble', 'dgFallenBlocks'],
    },
    wall: ['dgPipes', 'dgPipes', 'dgValve', 'dgValve', 'dgPanel'],
    covers: ['dgGrate', 'dgSewage', 'dgSewage'],
    water: 'dgChannel',
    items: ['Putty Drum', 'Supply Crate'],
    hoard: ['Pirate Chest'],
    vaulted: true,
    deckFinish: 'dgRuinCourses',
    platforms: 0.5,
  ),
  'factory': _Kit(
    kind: 'factory',
    down: false,
    first: ['Iron', 'Grey', 'Cinder', 'Bolt', 'Smoke', 'Tin', 'East'],
    last: ['Works', 'Mill', 'Foundry', 'Plant', 'Yard'],
    rooms: {
      'entrance': ['Loading Dock', 'Gate Room', 'Goods In'],
      'chamber': ['Production Hall', 'Press Shop', 'Assembly', 'Line Room'],
      'side': ['Storeroom', 'Tool Room', 'Boiler Room', 'Locker Room', 'Bay'],
      'ascent': ['Control Room', 'Gantry Room', 'Watch Room'],
      'hoard': ["Foreman's Office", 'Strongroom', 'Pay Office'],
    },
    looks: {
      '*': [
        ('dgFactoryConcrete', 'dgFactoryRust', 'dgFactoryConcrete'),
        ('dgFactoryCracked', 'dgFactoryTeal', 'dgFactoryConcrete'),
        ('dgTreadPlate', 'dgFactoryRust', 'dgFactoryConcrete'),
        ('dgTreadPlate', 'dgFactoryTeal', 'dgFactoryConcrete'),
      ],
    },
    way: 'passage',
    ways: ['passage', 'steel'],
    outside: 'shutter',
    door: 'steel',
    lockChance: 0.75,
    stuff: {
      'chamber': [
        'dgConveyor',
        'dgConveyor',
        'dgPress',
        'dgPress',
        'dgPallet',
        'dgGirder',
      ],
      'ascent': ['desk', 'apFiler', 'apFiler', 'crate'],
      'hoard': ['desk', 'apFiler', 'grWorkbench', 'crate'],
      '*': ['dgPallet', 'dgPallet', 'crate', 'dgGirder', 'dgConveyor'],
    },
    wall: ['dgPanel', 'dgPanel', 'dgPipes', 'dgValve'],
    items: ['Putty Drum', 'Supply Crate', 'Oak Barrel'],
    hoard: ['Supply Crate'],
  ),
};

RoomWall _opposite(RoomWall w) => switch (w) {
  RoomWall.back => RoomWall.front,
  RoomWall.front => RoomWall.back,
  RoomWall.left => RoomWall.right,
  RoomWall.right => RoomWall.left,
};

/// A room being laid out.
class _Spec {
  _Spec(this.key, this.floor, this.role, this.name, this.w, this.d, this.h);
  final String key, role, name;
  final int floor;
  int w, d;
  final double h;
  late (String, String, String) look;
  int x = 0, z = 0;
  final openings = <RoomOpening>[];
  final decks = <RoomDeck>[];
  final used = <RoomWall>{};

  /// The wall its ledge (or mezzanine) and flight of stairs are on: the
  /// room stands through both levels.
  RoomWall? deckWall;

  bool get tall => deckWall != null;

  int along(RoomWall wall) => wall.alongX ? w : d;

  /// Where an opening [n] cells wide may start on [wall] (null: nowhere).
  (int, int)? range(RoomWall wall, int n) {
    final len = along(wall);
    var lo = 2, hi = len - 2 - n;
    final k = deckWall;
    if (k != null) {
      if (wall == k) return null;
      // (Clear of the ledge and its flight.)
      if (wall != _opposite(k)) {
        if (k == RoomWall.back || k == RoomWall.left) {
          lo = 13;
        } else {
          hi = len - 13 - n;
        }
      }
    }
    return lo <= hi ? (lo, hi) : null;
  }

  bool overlaps(_Spec o) =>
      x < o.x + o.w && o.x < x + w && z < o.z + o.d && o.z < z + d;
}

class _Fresh {
  _Fresh(this.kit, this.seed, int tryNo)
    : r = math.Random(
        seed * 7919 + tryNo * 104729 + dungeonKinds.indexOf(kit.kind),
      );
  final _Kit kit;
  final int seed;
  final math.Random r;
  final specs = <_Spec>[];
  final links = <BuildingLink>[];
  final _names = <String>{};

  /// The lever's room and the door it opens.
  (_Spec, String)? lock;

  int roll(int lo, int hi) => hi <= lo ? lo : lo + r.nextInt(hi - lo + 1);
  T pick<T>(List<T> l) => l[r.nextInt(l.length)];
  bool chance(double p) => r.nextDouble() < p;

  String _key(String role) {
    var k = role;
    for (var i = 2; specs.any((s) => s.key == k); i++) {
      k = '$role$i';
    }
    return k;
  }

  _Spec spec(String name, int floor, String role, int w, int d, double h) {
    final names = kit.rooms[role]!.where((n) => !_names.contains(n)).toList();
    if (names.isEmpty) throw const _Retry('no name left');
    final n = pick(names);
    _names.add(n);
    final s = _Spec(_key(role), floor, role, '$name: $n', w, d, h);
    s.look = pick(kit.looks[role] ?? kit.looks['*']!);
    return s;
  }

  RoomOpening opening(
    String id,
    String style,
    RoomWall wall,
    int at, {
    bool locked = false,
    bool swingIn = true,
  }) {
    final s = openingStyle(style)!;
    if (!s.leaf) return RoomOpening.of(id, s, wall, at);
    return RoomOpening(
      id: id,
      kind: OpeningKind.door,
      wall: wall,
      at: at,
      width: s.cells,
      style: style,
      locked: locked,
      swingIn: swingIn,
    );
  }

  bool clash(_Spec s) => specs.any(
    (o) => (o.floor == s.floor || o.tall || s.tall) && o.overlaps(s),
  );

  /// Puts [b] against one of [a]'s free walls, a way of [style] between
  /// them.
  void join(_Spec a, _Spec b, String style, {bool locked = false}) {
    final n = openingStyle(style)!.cells;
    final walls = [
      for (final w in RoomWall.values)
        if (!a.used.contains(w)) w,
    ]..shuffle(r);
    for (final wall in walls) {
      final back = _opposite(wall);
      final ra = a.range(wall, n), rb = b.range(back, n);
      if (ra == null || rb == null) continue;
      for (var i = 0; i < 6; i++) {
        final pa = roll(ra.$1, ra.$2), pb = roll(rb.$1, rb.$2);
        _stand(a, wall, b, pa - pb);
        if (clash(b)) continue;
        a.used.add(wall);
        b.used.add(back);
        a.openings.add(opening(b.key, style, wall, pa, locked: locked));
        b.openings.add(opening(a.key, style, back, pb, swingIn: false));
        links.add(
          BuildingLink(BuildingEnd(a.key, b.key), BuildingEnd(b.key, a.key)),
        );
        if (locked) lock = (a, b.key);
        specs.add(b);
        return;
      }
    }
    throw const _Retry('no room for a room');
  }

  /// [b] against [a]'s [wall], slid [off] cells along it.
  void _stand(_Spec a, RoomWall wall, _Spec b, int off) {
    switch (wall) {
      case RoomWall.right:
        b.x = a.x + a.w;
        b.z = a.z + off;
      case RoomWall.left:
        b.x = a.x - b.w;
        b.z = a.z + off;
      case RoomWall.front:
        b.x = a.x + off;
        b.z = a.z + a.d;
      case RoomWall.back:
        b.x = a.x + off;
        b.z = a.z - b.d;
    }
  }

  /// The ledge (or mezzanine) along [s]'s [wall] with its flight down.
  void ledge(_Spec s, RoomWall wall, String id, {required bool solid}) {
    final len = s.along(wall);
    final at = roll(1, len - 4);
    s.deckWall = wall;
    s.used.add(wall);
    final stair = RoomStair(
      id: 'flight',
      side: _opposite(wall),
      at: at,
      width: 3,
    );
    s.decks.add(
      RoomDeck(
        id: id,
        x: wall == RoomWall.right ? s.w - 4 : 0,
        z: wall == RoomWall.front ? s.d - 4 : 0,
        width: wall.alongX ? s.w : 4,
        depth: wall.alongX ? 4 : s.d,
        height: 3.0,
        solid: solid,
        finish: solid ? kit.deckFinish : null,
        stairs: [stair],
      ),
    );
  }

  /// The stairs between the levels: [high]'s way `down` comes out on
  /// the ledge along [low]'s wall. With [long] and [wide] the low room
  /// is the new one (its long side set to run away from its ledge);
  /// without, the high room is, against the low room's mezzanine.
  void stairs(_Spec high, _Spec low, {int? long, int? wide}) {
    final placeLow = long != null;
    final style = kit.down ? kit.way : (kit.door ?? kit.way);
    final n = openingStyle(style)!.cells;
    final fixed = placeLow ? high : low;
    final fresh = placeLow ? low : high;
    final walls = placeLow
        ? ([
            for (final w in RoomWall.values)
              if (!high.used.contains(w)) w,
          ]..shuffle(r))
        : [low.deckWall!];
    for (final wall in walls) {
      // ([wall]: the fixed room's; the other room's is opposite.)
      final hw = placeLow ? wall : _opposite(wall);
      final lw = _opposite(hw);
      if (placeLow) {
        low.w = wall.alongX ? wide! : long;
        low.d = wall.alongX ? long : wide!;
      }
      final rh = high.range(hw, n);
      if (rh == null) continue;
      for (var i = 0; i < 6; i++) {
        final ph = roll(rh.$1, rh.$2);
        // (The way's cells lie over the ledge's.)
        final pl = roll(1, low.along(lw) - n - 1);
        _stand(fixed, wall, fresh, placeLow ? ph - pl : pl - ph);
        if (clash(fresh)) continue;
        if (placeLow) ledge(low, lw, 'ledge', solid: true);
        high.used.add(hw);
        high.openings.add(opening('down', style, hw, ph));
        links.add(
          BuildingLink(
            BuildingEnd(low.key, low.decks.first.id),
            BuildingEnd(high.key, 'down'),
            kind: 'stairs',
          ),
        );
        specs.add(fresh);
        return;
      }
    }
    throw const _Retry('no room for the stairs');
  }

  // ------------------------------------------------------------ layout

  RoomBuilding build() {
    final name = '${pick(kit.first)} ${pick(kit.last)} $seed';
    final up = !kit.down;
    _Spec chamber(int floor) => spec(
      name,
      floor,
      'chamber',
      roll(10, 14) * 2,
      roll(8, 10) * 2,
      pick([4.0, 4.4, 4.8]),
    );
    _Spec side(int floor) =>
        spec(name, floor, 'side', roll(5, 7) * 2, roll(5, 7) * 2, 3.2);

    // Level 1: the way in, the chamber, its side rooms.
    final entrance = spec(
      name,
      1,
      'entrance',
      roll(6, 8) * 2,
      roll(6, 7) * 2,
      pick([3.4, 3.6]),
    );
    final out = pick(RoomWall.values);
    final ro = entrance.range(out, openingStyle(kit.outside)!.cells)!;
    entrance.openings.add(
      opening('outside', kit.outside, out, roll(ro.$1, ro.$2)),
    );
    entrance.used.add(out);
    specs.add(entrance);

    // (A factory's hall stands through both levels, its mezzanine on
    // the wall across from the way in.)
    final hall = up
        ? spec(name, 1, 'chamber', roll(10, 13) * 2, roll(10, 12) * 2, 5.6)
        : chamber(1);
    join(entrance, hall, pick(kit.ways));
    final _Spec far;
    if (up) {
      ledge(hall, _opposite(hall.used.single), 'mezz', solid: false);
      final control = spec(
        name,
        2,
        'ascent',
        roll(6, 8) * 2,
        roll(5, 6) * 2,
        3.2,
      );
      stairs(control, hall);
      if (chance(0.5)) {
        final shop = chamber(2);
        join(control, shop, pick(kit.ways));
        far = shop;
      } else {
        far = control;
      }
    } else {
      // Level 2: the stairs down, the far chamber.
      final drop = spec(name, 2, 'descent', 0, 0, 5.6);
      stairs(hall, drop, long: roll(9, 10) * 2, wide: roll(6, 8) * 2);
      final deep = chamber(2);
      join(drop, deep, kit.way);
      far = deep;
    }
    for (var i = roll(0, 2); i > 0; i--) {
      join(hall, side(1), pick(kit.ways));
    }
    if (chance(0.3)) join(entrance, side(1), pick(kit.ways));
    for (var i = roll(0, 1); i > 0; i--) {
      join(far, side(2), pick(kit.ways));
    }
    // The hoard, behind a locked door or not.
    final hoard = spec(
      name,
      2,
      'hoard',
      roll(6, 7) * 2,
      roll(5, 6) * 2,
      pick([3.2, 3.4]),
    );
    final locked = kit.door != null && chance(kit.lockChance);
    join(far, hoard, locked ? kit.door! : pick(kit.ways), locked: locked);

    final digs = [for (final s in specs) (s, _dress(s))];
    return _finish(
      name: name,
      kind: kit.kind,
      seed: seed,
      down: kit.down,
      rooms: [
        for (final (s, g) in digs)
          (_at(s.key, s.floor, s.role, g.d, (s.x, s.z)), g),
      ],
      links: links,
      outside: [BuildingEnd(entrance.key, 'outside')],
    );
  }

  // ----------------------------------------------------------- dressing

  /// The cells kept clear of things: in front of every way through and
  /// at the foot of every flight.
  Set<(int, int)> _clear(RoomDesign d) {
    final out = <(int, int)>{};
    for (final o in d.openings) {
      final (fx, fz) = o.wall.inward;
      final ix = fx.round(), iz = fz.round();
      for (final (cx, cz) in openingCells(d, o)) {
        for (var k = 0; k < 4; k++) {
          for (var j = -1; j <= 1; j++) {
            out.add((
              cx + ix * k + (ix == 0 ? j : 0),
              cz + iz * k + (iz == 0 ? j : 0),
            ));
          }
        }
      }
    }
    for (final k in d.decks) {
      for (final s in k.stairs) {
        // (The flight, a cell each side, and four past its foot.)
        final (dx, dz) = switch (s.side) {
          RoomWall.back => (0, -1),
          RoomWall.front => (0, 1),
          RoomWall.left => (-1, 0),
          RoomWall.right => (1, 0),
        };
        for (final (cx, cz) in s.cells(k)) {
          for (var n = 0; n <= 4; n++) {
            for (var j = -1; j <= 1; j++) {
              out.add((cx + dx * n + dz.abs() * j, cz + dz * n + dx.abs() * j));
            }
          }
        }
      }
    }
    return out;
  }

  /// The cut corners of a rough room, kept off its ways through.
  Set<(int, int)> _cut(_Spec s) {
    List<(int, int)> corner(bool right, bool front) {
      // (How far along each wall a notch may run: up to the nearest
      // way through, and never into a ledge.)
      var ax = s.w ~/ 3, az = s.d ~/ 3;
      for (final o in s.openings) {
        final n = o.width;
        if (o.wall == (front ? RoomWall.front : RoomWall.back)) {
          ax = math.min(ax, (right ? s.w - (o.at + n) : o.at) - 2);
        }
        if (o.wall == (right ? RoomWall.right : RoomWall.left)) {
          az = math.min(az, (front ? s.d - (o.at + n) : o.at) - 2);
        }
      }
      final k = s.deckWall;
      if (k != null) {
        final near =
            k == (front ? RoomWall.front : RoomWall.back) ||
            k == (right ? RoomWall.right : RoomWall.left);
        if (near) return const [];
        // (And off the foot of the flight.)
        if (k.alongX) {
          az = math.min(az, s.d - 15);
        } else {
          ax = math.min(ax, s.w - 15);
        }
      }
      if (ax < 2 || az < 2 || chance(0.2)) return const [];
      final a = roll(2, math.min(5, ax)), b = roll(2, math.min(3, az));
      if (a >= 3 && b < az && chance(0.6)) {
        return [(a, b), (roll(1, a - 1), roll(b + 1, math.min(b + 2, az)))];
      }
      return [(a, b)];
    }

    return _notches(
      s.w,
      s.d,
      backLeft: corner(false, false),
      backRight: corner(true, false),
      frontLeft: corner(false, true),
      frontRight: corner(true, true),
    );
  }

  _Dig _dress(_Spec s) {
    final outer = s.floor == 1 && s.role != 'side';
    final decks = [...s.decks];
    // (A raised platform in the middle of a chamber.)
    final pw = math.min(roll(3, 4) * 2, s.w - 12);
    final pd = math.min(roll(3, 4) * 2, s.d - 12);
    if (s.role == 'chamber' &&
        !s.tall &&
        pw >= 4 &&
        pd >= 4 &&
        chance(kit.platforms)) {
      final px = roll(6, s.w - 6 - pw), pz = roll(6, s.d - 6 - pd);
      final side = pick(RoomWall.values);
      decks.add(
        RoomDeck(
          id: 'island',
          x: px,
          z: pz,
          width: pw,
          depth: pd,
          height: 1.0,
          solid: true,
          finish: kit.deckFinish,
          lip: kit.deckFinish == null ? null : 0.25,
          stairs: [
            RoomStair(
              id: 'steps',
              side: side,
              at: (side.alongX ? px : pz) + roll(1, 3),
              width: 2,
            ),
          ],
        ),
      );
    }
    final g = _Dig(
      RoomDesign(
        name: s.name,
        width: s.w,
        depth: s.d,
        height: s.h,
        floor: s.look.$1,
        walls: s.look.$2,
        ceiling: s.look.$3,
        rough: kit.rough,
        crumbled: kit.crumbled && outer,
        vaulted: kit.vaulted && !s.tall,
        cut: kit.rough ? _cut(s) : const {},
        openings: s.openings,
        decks: decks,
      ),
    );
    final clear = _clear(g.d);
    // (One thing, where it fits: true if it went in.)
    bool put(String type, {bool free = false, int level = 0}) {
      final t = roomObjectType(type);
      if (t == null) return false;
      for (var i = 0; i < 12; i++) {
        final int x, z, turn;
        if (t.mount == RoomMount.wall) {
          final wall = pick(RoomWall.values);
          final at = roll(1, s.along(wall) - 2);
          (x, z, turn) = switch (wall) {
            RoomWall.back => (at, 0, 0),
            RoomWall.left => (0, at, 1),
            RoomWall.front => (at, s.d - 1, 2),
            RoomWall.right => (s.w - 1, at, 3),
          };
        } else if (level == 1) {
          final k = g.d.deck('island')!;
          (x, z, turn) = (
            roll(k.x, k.x + k.width - 1),
            roll(k.z, k.z + k.depth - 1),
            r.nextInt(4),
          );
        } else {
          (x, z, turn) = (roll(1, s.w - 2), roll(1, s.d - 2), r.nextInt(4));
        }
        final (next, _) = placeObject(g.d, type, x, z, turn, level: level);
        if (next == null) continue;
        if (!free &&
            t.mount == RoomMount.floor &&
            objectCells(next.objects.last).any(clear.contains)) {
          continue;
        }
        g.d = next;
        return true;
      }
      return false;
    }

    bool item(String preset, {int level = 0}) {
      for (var i = 0; i < 12; i++) {
        final int x, z;
        if (level == 1) {
          final k = g.d.deck('island')!;
          (x, z) = (roll(k.x, k.x + k.width - 2), roll(k.z, k.z + k.depth - 2));
        } else {
          // (Chests and barrels stand by the walls.)
          final wall = pick(RoomWall.values);
          final at = roll(1, s.along(wall) - 3);
          (x, z) = switch (wall) {
            RoomWall.back => (at, roll(1, 2)),
            RoomWall.left => (roll(1, 2), at),
            RoomWall.front => (at, s.d - roll(3, 4)),
            RoomWall.right => (s.w - roll(3, 4), at),
          };
        }
        final before = g.d;
        try {
          g.item(preset, x, z, r.nextInt(4), level: level);
        } on StateError {
          continue;
        }
        if (objectCells(g.d.objects.last).any(clear.contains)) {
          g.d = before;
          continue;
        }
        return true;
      }
      return false;
    }

    final stuff = kit.stuff[s.role] ?? kit.stuff['*']!;
    final island = g.d.deck('island') != null;
    // (Rows of pillars down a chamber.)
    if (kit.rows != null && s.role == 'chamber' && chance(0.7)) {
      final step = roll(5, 7);
      final zs = [roll(3, 5), s.d - roll(5, 7)];
      for (var x = roll(3, 5); x < s.w - 4; x += step) {
        for (final z in zs) {
          final (next, _) = placeObject(g.d, kit.rows!, x, z, 0);
          if (next == null) continue;
          if (objectCells(next.objects.last).any(clear.contains)) continue;
          g.d = next;
        }
      }
    }
    // (Water: a channel down the middle, clear at both ends.)
    if (kit.water != null && s.role == 'chamber' && !island && chance(0.7)) {
      final t = roomObjectType(kit.water!)!;
      final alongX = s.w >= s.d;
      final len = alongX ? s.w : s.d;
      final across = (alongX ? s.d : s.w) ~/ 2 - t.d ~/ 2;
      for (var a = roll(5, 7); a + t.w <= len - 5; a += t.w) {
        final (next, _) = alongX
            ? placeObject(g.d, kit.water!, a, across, 0)
            : placeObject(g.d, kit.water!, across, a, 1);
        if (next == null) continue;
        if (objectCells(next.objects.last).any(clear.contains)) continue;
        g.d = next;
        if (chance(0.35)) break;
      }
    }
    final count = switch (s.role) {
      'chamber' => roll(4, 8),
      'entrance' => roll(3, 5),
      'hoard' => roll(1, 3),
      _ => roll(2, 4),
    };
    for (var i = 0; i < count; i++) {
      put(pick(stuff));
    }
    if (kit.wall.isNotEmpty) {
      for (var i = roll(2, 4); i > 0; i--) {
        put(pick(kit.wall));
      }
    }
    if (kit.covers.isNotEmpty) {
      for (var i = roll(1, 3); i > 0; i--) {
        put(pick(kit.covers), free: true);
      }
    }
    if (island && chance(0.7)) {
      if (!chance(0.5) || !item(pick(kit.items), level: 1)) {
        put(pick(stuff), level: 1);
      }
    }
    switch (s.role) {
      case 'hoard':
        if (!item(pick(kit.hoard))) throw const _Retry('no hoard');
        for (var i = roll(1, 2); i > 0; i--) {
          item(pick(kit.items));
        }
      case 'side':
        for (var i = roll(0, 2); i > 0; i--) {
          item(pick(kit.items));
        }
      case 'entrance' || 'chamber':
        if (chance(0.35)) item(pick(kit.items));
    }
    // (The lever that opens the locked door.)
    if (lock != null && lock!.$1 == s) {
      String? lever;
      for (var i = 0; i < 40 && lever == null; i++) {
        final x = roll(1, s.w - 2), z = roll(1, s.d - 2);
        if (clear.contains((x, z))) continue;
        final (next, _) = placeObject(g.d, 'lgLever', x, z, r.nextInt(4));
        if (next == null) continue;
        g.d = next;
        lever = next.objects.last.id;
      }
      if (lever == null) throw const _Retry('no lever');
      g.unlocks(lever, lock!.$2);
    }
    // Marked spots: on open floor, away from the ways through.
    final taken = <(int, int)>{
      for (final o in g.d.objects)
        if (WalkMap.blocks(roomObjectType(o.type)!)) ...objectCells(o),
    };
    bool open(int x, int z) {
      for (var i = -1; i <= 1; i++) {
        for (var j = -1; j <= 1; j++) {
          final c = (x + i, z + j);
          if (!g.d.isFloor(c.$1, c.$2) || taken.contains(c)) return false;
          if (g.d.deckAt(c.$1, c.$2) != null) return false;
        }
      }
      return !clear.contains((x, z));
    }

    void mark(MarkKind kind) {
      for (var i = 0; i < 40; i++) {
        final x = roll(2, s.w - 3), z = roll(2, s.d - 3);
        if (!open(x, z)) continue;
        g.mark(kind, x, z, facing: r.nextInt(8) * 45);
        for (var a = -1; a <= 1; a++) {
          for (var b = -1; b <= 1; b++) {
            taken.add((x + a, z + b));
          }
        }
        return;
      }
      throw const _Retry('no open floor for a mark');
    }

    switch (s.role) {
      case 'entrance':
        mark(MarkKind.npc);
      case 'chamber':
        for (var i = roll(1, 3); i > 0; i--) {
          mark(MarkKind.npc);
        }
        if (s.floor == 2 || chance(0.3)) mark(MarkKind.chest);
      case 'side':
        mark(MarkKind.chest);
        if (chance(0.5)) mark(MarkKind.npc);
      case 'hoard':
        mark(MarkKind.npc);
        if (!kit.down) mark(MarkKind.chest);
      default:
        mark(MarkKind.npc);
        if (!kit.down) mark(MarkKind.chest);
    }
    return g;
  }
}

/// A new dungeon of [kind] from [seed]: tried until one walks.
RoomBuilding _fresh(String kind, int seed) {
  final kit = _kits[kind]!;
  Object? last;
  for (var t = 0; t < 60; t++) {
    try {
      final b = _Fresh(kit, seed, t).build();
      final problems = dungeonProblems(b);
      if (problems.isEmpty) return b;
      last = problems.first;
    } on _Retry catch (e) {
      last = e;
    } on StateError catch (e) {
      last = e;
    }
  }
  throw StateError('No $kind dungeon from $seed: $last');
}

// ------------------------------------------------------------- checking

/// What is wrong with dungeon [b] for someone walking it (empty: all is
/// well): every way through has its other end, the rooms of a level do
/// not lie over each other, nothing stands in a doorway, every room's
/// ways through, lever, chests and people can be walked to from where
/// one comes in, and from outside every room can be reached, a locked
/// door only after the lever that opens it.
List<String> dungeonProblems(RoomBuilding b) {
  final out = <String>[];
  final ends = <BuildingEnd>{...b.outside};
  for (final l in b.links) {
    for (final e in [l.a, l.b]) {
      final d = b.room(e.room)?.design;
      if (d == null) {
        out.add('${e.room}: no such room');
        continue;
      }
      if (d.opening(e.thing)?.kind != OpeningKind.door &&
          d.deck(e.thing) == null) {
        out.add('${e.room}: no way ${e.thing}');
      }
      if (!ends.add(e)) out.add('${e.room} ${e.thing}: linked twice');
    }
  }
  for (final r in b.rooms) {
    for (final o in r.design.openings) {
      if (o.kind != OpeningKind.door) continue;
      if (!ends.contains(BuildingEnd(r.key, o.id))) {
        out.add('${r.key}: ${o.id} leads nowhere');
      }
    }
  }
  if (out.isNotEmpty) return out;
  // The plan: no two rooms of a level over each other.
  for (final (i, p) in b.rooms.indexed) {
    for (final q in b.rooms.skip(i + 1)) {
      if (p.floor != q.floor) continue;
      final pd = p.design, qd = q.design;
      if (p.x < q.x + qd.width &&
          q.x < p.x + pd.width &&
          p.z < q.z + qd.depth &&
          q.z < p.z + pd.depth) {
        out.add('${p.key} lies over ${q.key}');
      }
    }
  }
  // Each room, walked.
  final leverOk = <(String, String)>{}; // (room, door) with a lever reached
  for (final r in b.rooms) {
    final d = r.design;
    if (repairRoom(d) != d) out.add('${r.key}: not a sound room');
    final blocked = <(int, int)>{
      for (final o in d.objects)
        if (o.level == 0 && WalkMap.blocks(roomObjectType(o.type)!))
          ...objectCells(o),
    };
    for (final o in d.openings) {
      if (o.kind != OpeningKind.door) continue;
      final (fx, fz) = o.wall.inward;
      final ix = fx.round(), iz = fz.round();
      for (final (cx, cz) in openingCells(d, o)) {
        for (var k = 0; k < 2; k++) {
          if (blocked.contains((cx + ix * k, cz + iz * k))) {
            out.add('${r.key}: something stands in doorway ${o.id}');
          }
        }
      }
    }
    final m = WalkMap(d);
    final ways = [
      for (final e in ends)
        if (e.room == r.key) e.thing,
    ];
    if (ways.isEmpty) {
      out.add('${r.key}: no way in');
      continue;
    }
    final (sx, sz, sy, _) = arrivalSpot(m, ways.first);
    if (!m.fits(sx, sz, sy)) {
      out.add('${r.key}: no room to stand at ${ways.first}');
      continue;
    }
    final seen = _walked(m, sx, sz, sy);
    bool reached(double x, double z, double? y, double within) {
      for (final (px, pz, py) in seen) {
        if (y != null && (py - y).abs() > WalkMap.climb) continue;
        final dx = px - x, dz = pz - z;
        if (dx * dx + dz * dz <= within * within) return true;
      }
      return false;
    }

    for (final w in ways.skip(1)) {
      final (x, z, y, _) = arrivalSpot(m, w);
      if (!reached(x, z, y, 0.3)) out.add('${r.key}: $w cannot be walked to');
    }
    for (final k in d.marks) {
      if (k.kind == MarkKind.start || k.kind == MarkKind.exit) continue;
      // (A person's spot is stood on; a chest's is stood beside.)
      if (!reached(k.x, k.z, null, k.kind == MarkKind.chest ? 1.0 : 0.3)) {
        out.add('${r.key}: a ${k.kind.name} spot cannot be walked to');
      }
    }
    for (final o in d.objects) {
      final t = roomObjectType(o.type)!;
      // (Chests and barrels: stood beside.)
      final holds = o.item != null;
      final unlocks = [
        for (final l in o.links)
          if (l.action == 'unlock') l.target,
      ];
      if (!holds && unlocks.isEmpty) continue;
      final cells = objectCells(o);
      var cx = 0.0, cz = 0.0;
      for (final (x, z) in cells) {
        final (px, pz) = d.cellCentre(x, z);
        cx += px / cells.length;
        cz += pz / cells.length;
      }
      final reach = 0.9 + math.max(t.w, t.d) * RoomDesign.cell / 2;
      final (ox, oz) = cells.first;
      final top = o.level == 1 ? d.deckAt(ox, oz)?.height : 0.0;
      if (!reached(cx, cz, top, reach)) {
        out.add('${r.key}: ${o.id} cannot be walked to');
      } else {
        for (final door in unlocks) {
          leverOk.add((r.key, door));
        }
      }
    }
    for (final o in d.openings) {
      if (o.locked && !leverOk.contains((r.key, o.id))) {
        out.add('${r.key}: locked door ${o.id} has no lever to walk to');
      }
    }
  }
  // From outside, room to room: a locked door only once its lever's
  // room has been reached.
  final got = <String>{for (final e in b.outside) e.room};
  for (var more = true; more;) {
    more = false;
    for (final l in b.links) {
      for (final (from, to) in [(l.a, l.b), (l.b, l.a)]) {
        if (!got.contains(from.room) || got.contains(to.room)) continue;
        // (One door, locked from either side: open once a lever for
        // it has been reached.)
        var shut = false, opened = false;
        for (final e in [from, to]) {
          if (b.room(e.room)!.design.opening(e.thing)?.locked ?? false) {
            shut = true;
            if (got.contains(e.room) && leverOk.contains((e.room, e.thing))) {
              opened = true;
            }
          }
        }
        if (shut && !opened) continue;
        got.add(to.room);
        more = true;
      }
    }
  }
  for (final r in b.rooms) {
    if (!got.contains(r.key)) out.add('${r.key} cannot be reached');
  }
  if (!b.rooms.any((r) => r.role == 'hoard')) out.add('no hoard');
  return out;
}

/// Everywhere a person can walk to in [m] from ([x], [z], [y]): points a
/// quarter of a cell apart, each with its height.
List<(double, double, double)> _walked(
  WalkMap m,
  double x,
  double z,
  double y,
) {
  const step = RoomDesign.cell / 4;
  final d = m.design;
  final x0 = -d.widthM / 2 + step / 2, z0 = -d.depthM / 2 + step / 2;
  final seen = <(int, int, int)>{};
  final out = <(double, double, double)>[];
  final todo = <(int, int, double)>[];
  void visit(int i, int j, double from) {
    final px = x0 + i * step, pz = z0 + j * step;
    final h = m.standAt(px, pz, from);
    if (h == null) return;
    if (!seen.add((i, j, (h * 20).round()))) return;
    if (!m.fits(px, pz, h)) return;
    out.add((px, pz, h));
    todo.add((i, j, h));
  }

  final i0 = ((x - x0) / step).round(), j0 = ((z - z0) / step).round();
  for (var a = -2; a <= 2; a++) {
    for (var c = -2; c <= 2; c++) {
      visit(i0 + a, j0 + c, y);
    }
  }
  while (todo.isNotEmpty) {
    final (i, j, h) = todo.removeLast();
    // (One point on or two: a quarter of a metre at most, so a point
    // that falls on a step's edge is stepped over as a walker does.)
    for (final n in const [1, 2]) {
      visit(i + n, j, h);
      visit(i - n, j, h);
      visit(i, j + n, h);
      visit(i, j - n, h);
    }
  }
  return out;
}

// ------------------------------------------------------------ the list

/// The fresh dungeons made so far (the newest last, [freshDungeonCap]
/// at most): walk mode and the whole-place export know them beside the
/// ready ones ([roomBuildings]).
final List<RoomBuilding> freshDungeons = [];

/// The most fresh dungeons kept at once.
const freshDungeonCap = 12;

/// The dungeon of [kind] from number [seed], kept in [freshDungeons]
/// (the kind's own number: its ready dungeon, not kept twice).
RoomBuilding freshDungeon(String kind, int seed) {
  if (seed == dungeonSeeds[kind]) return dungeonOf(kind);
  for (final b in freshDungeons) {
    if (b.dungeon == kind && b.seed == seed) return b;
  }
  final b = generateDungeon(kind, seed: seed);
  freshDungeons.add(b);
  if (freshDungeons.length > freshDungeonCap) freshDungeons.removeAt(0);
  return b;
}

/// The fresh dungeon a room called [roomName] is of, made again from
/// the number in its name (`Hollow Grotto 4821: Mouth`: cave 4821), so
/// a room saved from one still finds its dungeon. Null: not one's room.
RoomBuilding? freshDungeonNamed(String roomName) {
  final m = RegExp(r'^(\S+) (\S+) (\d{1,9}): .+').firstMatch(roomName);
  if (m == null) return null;
  for (final kit in _kits.values) {
    if (!kit.first.contains(m[1]) || !kit.last.contains(m[2])) continue;
    final RoomBuilding b;
    try {
      b = freshDungeon(kit.kind, int.parse(m[3]!));
    } on StateError {
      return null;
    }
    return b.roomNamed(roomName) == null ? null : b;
  }
  return null;
}
