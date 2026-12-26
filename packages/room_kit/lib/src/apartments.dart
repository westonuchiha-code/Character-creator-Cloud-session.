/// The building generator's first building: Sunny Court, three floors of
/// eight units (22 studios, the laundry room and the management office),
/// a hall and a stairwell on each floor. Every room is a normal
/// [RoomDesign] (any game or the Room Creator opens one by itself); the
/// [RoomBuilding] says which room sits where on which floor and how
/// their doors and stairs join ([BuildingLink]). Made by
/// [generateApartments] from a seed, so it comes out the same every
/// time (`samples/apartments/` is it, written out by
/// test/apartments_test.dart). Walk mode follows the links
/// ([buildingTrip], [arrivalSpot]).
library;

import 'dart:math' as math;

import 'catalogue.dart';
import 'design.dart';
import 'dungeons.dart' show dungeonBuildings, freshDungeons, freshDungeonNamed;
import 'logic.dart';
import 'rules.dart';
import 'walk.dart';

// ---------------------------------------------------------------- the file

/// One room of a building: its [key] (`101`, `hall2`, `stairs3`), its
/// floor, its [role] (`studio`, `office`, `laundry`, `hall`, `stairs`),
/// the unit number and who lives there (studios), the room itself, and
/// where it sits on its floor's plan: cells ([x], [z]) of its back left
/// corner and its [turn] (quarter turns; 2: turned round, its front wall
/// on the plan's back).
class BuildingRoom {
  const BuildingRoom({
    required this.key,
    required this.floor,
    required this.role,
    required this.design,
    required this.x,
    required this.z,
    this.turn = 0,
    this.unit,
    this.resident,
    this.who,
  });
  final String key, role;
  final int floor, x, z, turn;
  final RoomDesign design;
  final String? unit, resident, who;

  /// Its file, beside the building's.
  String get file => '$key.room.json';

  /// Its exported model, beside the building's file (a whole place
  /// exported for a game: the Room Creator's "Export whole place").
  String get glbFile => '$key.glb';

  /// [glb]: also naming its exported model ([glbFile]).
  Map<String, Object?> toJson({bool glb = false}) => {
    'key': key,
    'file': file,
    if (glb) 'glb': glbFile,
    'name': design.name,
    'floor': floor,
    'role': role,
    'unit': ?unit,
    'resident': ?resident,
    'who': ?who,
    'plan': {
      'x': x,
      'z': z,
      'turn': turn,
      'width': design.width,
      'depth': design.depth,
    },
  };
}

/// One end of a link: a room's door (an opening's id) or deck (a deck's
/// id: standing on it is the top of the stairs).
class BuildingEnd {
  const BuildingEnd(this.room, this.thing);
  final String room, thing;

  Map<String, Object?> toJson() => {'room': room, 'thing': thing};

  @override
  bool operator ==(Object other) =>
      other is BuildingEnd && other.room == room && other.thing == thing;

  @override
  int get hashCode => Object.hash(room, thing);
}

/// Two ends that lead to each other: a door into a door (`door`), or the
/// top of a flight to the next floor's stairwell door (`stairs`).
class BuildingLink {
  const BuildingLink(this.a, this.b, {this.kind = 'door'});
  final BuildingEnd a, b;
  final String kind;

  Map<String, Object?> toJson() => {
    'kind': kind,
    'a': a.toJson(),
    'b': b.toJson(),
  };
}

/// A building: its rooms floor by floor and the links between them. The
/// file (`.building.json`, kind `building`) lists the floors (each with
/// its hall, stairwell and units), every room's file and place on its
/// floor's plan, and the links; the rooms are their own `.room.json`.
class RoomBuilding {
  RoomBuilding({
    required this.name,
    required this.seed,
    required this.rooms,
    required this.links,
    this.dungeon,
    this.down = false,
    this.outside = const [],
  });

  static const kind = 'building', version = 1;

  final String name;
  final int seed;
  final List<BuildingRoom> rooms;
  final List<BuildingLink> links;

  /// A dungeon's kind (`cave`, `ruin`, `sewer`, `factory`; null: a
  /// building). Its floors are levels.
  final String? dungeon;

  /// Whether its levels count downward (1 the top, where it is entered:
  /// a cave's or a sewer's deeper levels); false: floor 1 is the bottom.
  final bool down;

  /// The ways out to the world (doors linked to no room here: a game
  /// joins them to its own map).
  final List<BuildingEnd> outside;

  /// What its floors are called (`floor`, a dungeon's `level`).
  String get levelWord => dungeon == null ? 'floor' : 'level';

  int get floors => rooms.fold(0, (a, r) => math.max(a, r.floor));

  BuildingRoom? room(String key) {
    for (final r in rooms) {
      if (r.key == key) return r;
    }
    return null;
  }

  /// The room called [name] (a room is known by its name: walk mode has
  /// only the design).
  BuildingRoom? roomNamed(String name) {
    for (final r in rooms) {
      if (r.design.name == name) return r;
    }
    return null;
  }

  /// This building with the room called as [d] is replaced by [d] (a
  /// room of it changed in the Room Creator), if [d] still has every
  /// door and deck its links and ways out go through; else (and when no
  /// room is called so) this building as it is.
  RoomBuilding withRoom(RoomDesign d) {
    final r = roomNamed(d.name);
    if (r == null || r.design == d) return this;
    bool has(BuildingEnd e) =>
        e.room != r.key ||
        d.opening(e.thing) != null ||
        d.deck(e.thing) != null;
    if (!links.every((l) => has(l.a) && has(l.b)) || !outside.every(has)) {
      return this;
    }
    return RoomBuilding(
      name: name,
      seed: seed,
      dungeon: dungeon,
      down: down,
      outside: outside,
      links: links,
      rooms: [
        for (final x in rooms)
          x.key != r.key
              ? x
              : BuildingRoom(
                  key: x.key,
                  floor: x.floor,
                  role: x.role,
                  design: d,
                  x: x.x,
                  z: x.z,
                  turn: x.turn,
                  unit: x.unit,
                  resident: x.resident,
                  who: x.who,
                ),
      ],
    );
  }

  /// The link from [room]'s [thing] and the end it leads to.
  (BuildingLink, BuildingEnd)? across(String room, String thing) {
    final e = BuildingEnd(room, thing);
    for (final l in links) {
      if (l.a == e) return (l, l.b);
      if (l.b == e) return (l, l.a);
    }
    return null;
  }

  /// [glb]: each room also names its exported model (a whole place
  /// written out for a game, every room's `.glb` beside the file).
  Map<String, Object?> toJson({bool glb = false}) => {
    'kind': kind,
    'version': version,
    'name': name,
    'seed': seed,
    'cell': RoomDesign.cell,
    'dungeon': ?dungeon,
    if (dungeon != null) 'levelsCount': down ? 'down' : 'up',
    'floors': [
      for (var f = 1; f <= floors; f++)
        {
          'floor': f,
          if (room('hall$f') != null) 'hall': 'hall$f',
          if (room('stairs$f') != null) 'stairs': 'stairs$f',
          if (dungeon == null)
            'units': [
              for (final r in rooms)
                if (r.floor == f && r.unit != null) r.key,
            ]
          else
            'rooms': [
              for (final r in rooms)
                if (r.floor == f) r.key,
            ],
        },
    ],
    'rooms': [for (final r in rooms) r.toJson(glb: glb)],
    'links': [for (final l in links) l.toJson()],
    if (outside.isNotEmpty) 'outside': [for (final e in outside) e.toJson()],
  };
}

// ------------------------------------------------------------ walking it

/// The buildings walk mode knows.
List<RoomBuilding> get roomBuildings => [
  apartmentBuilding,
  ...dungeonBuildings,
  ...freshDungeons,
];

/// The building room [d] is (by its name), if any.
(RoomBuilding, BuildingRoom)? buildingRoomOf(RoomDesign d) {
  for (final b in roomBuildings) {
    final r = b.roomNamed(d.name);
    if (r != null) return (b, r);
  }
  // (A fresh dungeon's room, saved earlier: its dungeon is made again
  // from the number in its name.)
  final fresh = freshDungeonNamed(d.name);
  final r = fresh?.roomNamed(d.name);
  return r == null ? null : (fresh!, r);
}

/// Where going through [thing] of a building room leads: the room, the
/// thing arrived at there, and the prompt.
class BuildingTrip {
  const BuildingTrip(this.to, this.arrive, this.label);
  final BuildingRoom to;
  final String arrive, label;
}

/// The way on from thing [thing] (a door, or a deck: the top of the
/// stairs) of room [d], if it is a building's room and the thing is
/// linked.
BuildingTrip? buildingTrip(RoomDesign d, String thing) {
  final found = buildingRoomOf(d);
  if (found == null) return null;
  final (b, from) = found;
  final hit = b.across(from.key, thing);
  if (hit == null) return null;
  final (link, end) = hit;
  final to = b.room(end.room);
  if (to == null) return null;
  final word = b.levelWord;
  final label = link.kind == 'stairs'
      ? (to.floor > from.floor) != b.down
            ? 'Go up to $word ${to.floor}'
            : 'Go down to $word ${to.floor}'
      : to.role == 'hall'
      ? 'Go out to the hall'
      : to.role == 'stairs'
      ? 'Go to the stairs'
      : from.role == 'stairs'
      ? 'Go to the floor ${to.floor} hall'
      : 'Go in to ${to.design.name}';
  return BuildingTrip(to, end.thing, label);
}

/// The deck someone at ([x], [z]) standing [y] high is on (its id), if
/// any.
String? deckUnder(RoomDesign d, double x, double z, double y) {
  final cx = ((x + d.widthM / 2) / RoomDesign.cell).floor();
  final cz = ((z + d.depthM / 2) / RoomDesign.cell).floor();
  final k = d.deckAt(cx, cz);
  if (k == null || (y - k.height).abs() > 0.1) return null;
  return k.id;
}

/// Where someone arriving at [thing] of [m]'s room stands, how high, and
/// which way they face (radians about +y, 0 is +z): a step inside a
/// door, facing in; on a deck by the top of its first flight, facing
/// down it.
(double, double, double, double) arrivalSpot(WalkMap m, String thing) {
  final d = m.design;
  final o = d.opening(thing);
  if (o != null) {
    final cells = openingCells(d, o);
    final mid = cells.length ~/ 2;
    final (cx, cz) = cells[mid];
    final (ix, iz) = o.wall.inward;
    // (Between the door's two middle cells: in line with it.)
    final half = cells.length.isEven ? -0.5 : 0.0;
    final ax = o.wall.alongX ? cx + half : cx + ix * 1.5;
    final az = o.wall.alongX ? cz + iz * 1.5 : cz + half;
    final (x, z) = d.cellCentre(ax, az);
    final p = m.nearestFit(x, z, 0, reach: 3) ?? m.start();
    return (p.$1, p.$2, p.$3, math.atan2(ix, iz));
  }
  final k = d.deck(thing);
  if (k != null && k.stairs.isNotEmpty) {
    final s = k.stairs.first;
    final line = k.edgeLine(s.side);
    final mid = s.at + s.width / 2 - 0.5;
    final (ix, iz) = switch (s.side) {
      RoomWall.back => (0.0, -1.0),
      RoomWall.front => (0.0, 1.0),
      RoomWall.left => (-1.0, 0.0),
      RoomWall.right => (1.0, 0.0),
    };
    // (On the deck, a cell back from the top step.)
    final back = switch (s.side) {
      RoomWall.front || RoomWall.right => line - 2,
      _ => line + 1,
    };
    final (cx, cz) = s.side.alongX ? (mid, back) : (back, mid);
    final (x, z) = d.cellCentre(cx, cz);
    final p = m.nearestFit(x, z, k.height, reach: 2) ?? m.start();
    return (p.$1, p.$2, p.$3, math.atan2(ix, iz));
  }
  final p = m.start();
  return (p.$1, p.$2, p.$3, 0);
}

// ------------------------------------------------------------ generating

/// Sunny Court, as [generateApartments] makes it.
final RoomBuilding apartmentBuilding = generateApartments();

/// A studio's size (cells: 7 × 6 m), a hall's, a stairwell's, the
/// rooms' heights and the stairwell's landing.
const _unitW = 14, _unitD = 12, _hallD = 6, _stairW = 12, _stairD = 12;
const _unitH = 2.7, _stairH = 5.4, _landingH = 2.8;

/// Places things in a room as it is being made: [mirror] flips it left
/// to right (the plan is written for the unmirrored room).
class _Maker {
  _Maker(this.d, {this.mirror = false});
  RoomDesign d;
  final bool mirror;

  /// Puts [type] at ([x], [z]) turned [turn] (unmirrored coordinates);
  /// its id. Something that does not fit is a mistake here: it throws.
  String put(
    String type,
    int x,
    int z,
    int turn, {
    Map<String, Object?>? state,
    String? text,
    int level = 0,
  }) {
    final t = roomObjectType(type)!;
    var (mx, mt) = (x, turn % 4);
    if (mirror) {
      final (fw, _) = t.footprint(turn);
      mx = d.width - x - fw;
      mt = switch (mt) {
        1 => 3,
        3 => 1,
        _ => mt,
      };
      // (The shower's walls are behind it and on its left: in the
      // front left corner it turns to the left wall.)
      if (type == 'apShower') mt = 1;
    }
    final (next, problem) = placeObject(
      d,
      type,
      mx,
      z,
      mt,
      state: state,
      level: level,
    );
    if (next == null) {
      throw StateError('${d.name}: $type at $x, $z: $problem');
    }
    d = next;
    final id = d.objects.last.id;
    if (text != null) d = setText(d, id, text);
    return id;
  }

  void link(String from, String to) {
    final (next, problem) = toggleLink(d, from, to);
    if (next == null) throw StateError('${d.name}: $from -> $to: $problem');
    d = next;
  }

  /// An opening at [at] on [wall] (mirrored: from the other end, the
  /// left wall the right).
  RoomOpening opening(RoomOpening o) {
    if (!mirror) return o;
    final wall = switch (o.wall) {
      RoomWall.left => RoomWall.right,
      RoomWall.right => RoomWall.left,
      _ => o.wall,
    };
    final at = o.wall.alongX ? d.width - o.at - o.width : o.at;
    return o.copyWith(
      wall: wall,
      at: at,
      hingeLeft: o.kind == OpeningKind.door ? !o.hingeLeft : o.hingeLeft,
    );
  }
}

/// Who lives in a studio and how: the finishes, the door and window
/// styles, the base furniture's kinds, and their own things ([extras],
/// unmirrored coordinates; [r] is the unit's own random).
class _Tenant {
  const _Tenant(
    this.unit,
    this.name,
    this.who, {
    required this.walls,
    required this.floor,
    required this.ceiling,
    this.door = 'entry',
    this.window = 'slider',
    this.mirror = false,
    this.bed = 'bed',
    this.store = 'wardrobe',
    this.kitchen = 'mint',
    this.table = 'cafe',
    this.tv = 'tv',
    this.seat = 'sofa',
    this.desk = 'desk',
    this.rug = 'rug',
    this.corner = 'floorLamp',
    this.extras,
  });
  final String unit, name, who;
  final String walls, floor, ceiling, door, window;
  final bool mirror;
  final String bed, store, kitchen, table, tv, seat, desk, rug, corner;
  final void Function(_Maker m, math.Random r)? extras;
}

/// A studio, 7 × 6 m (the unmirrored plan): the door at the front (the
/// hall's side), two windows at the back. TV corner and seat at the back
/// left, the desk between the windows, the bed at the back right with
/// storage on the right wall, the bathroom corner (shower, toilet,
/// basin) at the front right, the kitchen at the front left with the
/// table by it, a pendant in the middle on a switch by the door.
RoomDesign _studio(_Tenant t, int seed) {
  final r = math.Random(seed * 1009 + int.parse(t.unit));
  final win = openingStyle(t.window)!;
  final probe = _Maker(
    RoomDesign(
      name: '${t.unit} ${t.name} (${t.who})',
      width: _unitW,
      depth: _unitD,
      height: _unitH,
      floor: t.floor,
      walls: t.walls,
      ceiling: t.ceiling,
    ),
    mirror: t.mirror,
  );
  final m = _Maker(
    probe.d.copyWith(
      openings: [
        probe.opening(
          RoomOpening.of('entry', openingStyle(t.door), RoomWall.front, 5),
        ),
        probe.opening(RoomOpening.of('window1', win, RoomWall.back, 1)),
        probe.opening(RoomOpening.of('window2', win, RoomWall.back, 8)),
      ],
    ),
    mirror: t.mirror,
  );
  const crates = ['skCratePink', 'skCrateLime', 'skCratePurple', 'crate'];
  // The rug first: things stand on it.
  switch (t.rug) {
    case 'rug':
      m.put('rug', 1, 1, 1);
    case 'round':
      m.put('skRug', 1, 1, 0);
  }
  // The TV corner and the seat facing it.
  switch (t.tv) {
    case 'tv':
      m.put('tvStand', 0, 1, 1);
      m.put('tv', 0, 1, 1, state: {'on': r.nextBool()});
    case 'crt':
      m.put('skCratePink', 0, 2, 1);
      m.put('skCrt', 0, 2, 1);
      m.put('skConsole', 1, 2, 1);
      m.put('skGamepad', 2, 3, 1);
  }
  switch (t.seat) {
    case 'sofa' || 'grSofa':
      m.put(t.seat, 4, 1, 3);
    case 'armchair':
      m.put('armchair', 4, 2, 3);
    case 'beanbag':
      m.put('skBeanbag', 3, 2, 0);
  }
  if (t.corner.isNotEmpty) m.put(t.corner, 0, 0, 0);
  // The bed, a nightstand with a lamp.
  if (t.bed == 'skBed') {
    m.put('skBed', 11, 0, 0, state: {'alt': r.nextBool()});
  } else {
    m.put('bed', 10, 0, 0);
  }
  m.put(crates[r.nextInt(crates.length)], 13, 0, 0);
  m.put(r.nextBool() ? 'tableLamp' : 'skConeLamp', 13, 0, 0);
  // Storage on the right wall.
  switch (t.store) {
    case 'wardrobe':
      m.put('wardrobe', 13, 4, 3);
      m.put('shelf', 13, 6, 3);
      m.put('books', 13, 6, 3);
    case 'lockers':
      m.put('grLockers', 13, 4, 3);
    case 'cubby':
      m.put('skBookcase', 13, 4, 3);
      m.put('skBookcase', 13, 5, 3);
      m.put('skPlant', 13, 4, 3);
      m.put('books', 13, 5, 3);
  }
  // The desk between the windows.
  switch (t.desk) {
    case 'desk':
      m.put('desk', 6, 0, 0);
      m.put('chair', 7, 2, 2);
    case 'door':
      m.put('skDoorDesk', 6, 0, 0);
      m.put('skChair', 7, 2, 2);
  }
  // The bathroom corner.
  m.put('apShower', 12, 10, 2);
  m.put('apToilet', 11, 10, 2);
  m.put('apBasin', 13, 8, 3);
  // The kitchen corner.
  switch (t.kitchen) {
    case 'mint' || 'wood':
      m.put(
        t.kitchen == 'mint' ? 'apKitchenette' : 'apKitchenetteWood',
        0,
        10,
        2,
      );
      m.put('ktFridge', 0, 8, 1);
    case 'trio':
      m.put('ktSink', 0, 10, 2);
      m.put('ktRange', 2, 10, 2);
      m.put('ktKettle', 2, 10, 2);
      m.put('ktJarShelves', 0, 11, 2);
      m.put('ktFridge', 0, 8, 1);
  }
  switch (t.table) {
    case 'cafe':
      m.put('ktTable', 3, 6, 0);
      m.put('ktSchoolChair', 2, 6, 1);
      m.put('ktWoodChair', 5, 7, 3);
    case 'table':
      m.put('table', 2, 6, 0);
      m.put('chair', 3, 5, 0);
      m.put('chair', 3, 8, 2);
  }
  // The pendant, on the switch by the door.
  final pendant = m.put('skPendant', 7, 6, 0);
  final sw = m.put('lgSwitch', 7, 11, 2);
  m.link(sw, pendant);
  t.extras?.call(m, r);
  return m.d;
}

/// The management office, by the street door: the front desk facing the
/// door with its screen, the manager's desk with the computer, filing
/// cabinets, the key board and the notice board, a bench for visitors.
RoomDesign _office() {
  final m = _Maker(
    const RoomDesign(
      name: '101 Office',
      width: _unitW,
      depth: _unitD,
      height: _unitH,
      floor: 'greyCarpet',
      walls: 'walnut',
      ceiling: 'ceilingTiles',
      openings: [
        RoomOpening(
          id: 'entry',
          kind: OpeningKind.door,
          wall: RoomWall.front,
          at: 5,
          style: 'entry',
        ),
        RoomOpening(
          id: 'window1',
          kind: OpeningKind.window,
          wall: RoomWall.back,
          at: 9,
          width: 3,
          style: 'slider',
        ),
      ],
    ),
  );
  m.put('rug', 8, 8, 0);
  m.put('counter', 5, 6, 0);
  m.put('apComputer', 6, 6, 0, state: {'on': true});
  m.put('lgNote', 8, 7, 0, text: 'Back in 5 minutes! Ring the bell.');
  m.put('apOfficeChair', 6, 5, 0);
  m.put('desk', 1, 0, 0);
  m.put('apComputer', 1, 0, 0, state: {'on': true});
  m.put('mug', 3, 1, 0);
  m.put('tableLamp', 3, 0, 0);
  m.put('apOfficeChair', 2, 2, 2);
  for (final z in [1, 2, 3]) {
    m.put('apFiler', 13, z, 3);
  }
  m.put('smallPlant', 13, 1, 3);
  m.put('apKeyBoard', 5, 0, 0);
  m.put(
    'apNoticeBoard',
    6,
    0,
    0,
    text: 'Bins go out Tuesday. Laundry 7am-10pm. Rent due on the 1st!',
  );
  m.put(
    'lgSign',
    0,
    2,
    1,
    text: 'SUNNY COURT management. Knock, then come in.',
  );
  m.put('bench', 0, 6, 1);
  m.put('floorLamp', 0, 5, 0);
  m.put('plant', 0, 10, 0);
  m.put('plant', 13, 10, 0);
  m.put('crate', 12, 0, 0);
  m.put('books', 12, 0, 0);
  m.put('skPoster_bridge', 13, 6, 3);
  m.put('apFiler', 13, 7, 3);
  final p1 = m.put('skPendant', 3, 3, 0);
  final p2 = m.put('skPendant', 9, 5, 0);
  final sw = m.put('lgSwitch', 8, 11, 2);
  m.link(sw, p1);
  m.link(sw, p2);
  return m.d;
}

/// The laundry room: washers and dryers along the back, a vending
/// machine, the folding table with baskets, a bench and the rules.
RoomDesign _laundry() {
  final m = _Maker(
    const RoomDesign(
      name: '108 Laundry',
      width: _unitW,
      depth: _unitD,
      height: _unitH,
      floor: 'checker',
      walls: 'pkBathroom',
      ceiling: 'ceilingTiles',
      openings: [
        RoomOpening(
          id: 'entry',
          kind: OpeningKind.door,
          wall: RoomWall.front,
          at: 5,
          style: 'porthole',
        ),
        RoomOpening(
          id: 'window1',
          kind: OpeningKind.window,
          wall: RoomWall.back,
          at: 9,
          width: 2,
          style: 'glassBlock',
        ),
      ],
    ),
  );
  for (final x in [0, 2, 4]) {
    m.put('apWasher', x, 0, 0, state: {'open': x == 2});
  }
  for (final x in [6, 8, 10]) {
    m.put('apDryer', x, 0, 0, state: {'open': x == 8});
  }
  m.put('apBasket', 0, 0, 0);
  m.put('apBasket', 10, 1, 0);
  m.put('grVending', 12, 0, 0);
  m.put('skWallShelf', 2, 0, 0);
  m.put('table', 5, 5, 0);
  m.put('apBasket', 5, 5, 0);
  m.put('apBasket', 7, 6, 0);
  m.put('skTee', 6, 5, 0);
  m.put('apBasket', 1, 3, 0);
  m.put('bench', 0, 5, 1);
  m.put(
    'apNoticeBoard',
    0,
    5,
    1,
    text: 'LOST: one green sock. FOUND: three green socks.',
  );
  m.put(
    'lgSign',
    9,
    11,
    2,
    text: 'LAUNDRY 7am-10pm. Clean the lint trap! No dyeing.',
  );
  m.put('dc_spill', 9, 8, 0);
  m.put('skSocks', 2, 9, 0);
  m.put('plant', 13, 10, 0);
  m.put('ktWoodChair', 12, 8, 3);
  m.put('ktSchoolChair', 12, 6, 3);
  m.put('obBoombox', 6, 6, 0, state: {'on': true});
  final p1 = m.put('skPendant', 3, 3, 0);
  final p2 = m.put('skPendant', 9, 3, 0);
  final sw = m.put('lgSwitch', 8, 11, 2);
  m.link(sw, p1);
  m.link(sw, p2);
  return m.d;
}

/// A floor's hall, 28 × 3 m: four unit doors on each side (their cells
/// [doors]: (unit, wall, at)), the stairs door at the right end, the
/// street door (floor 1) or a window at the left; pendants down the
/// middle, plants at the ends, a bench, the notice board.
RoomDesign _hall(int floor, List<(String, RoomWall, int, String)> doors) {
  const looks = [
    ('stripes', 'terracotta'),
    ('mint', 'blueCarpet'),
    ('pkPaperBolts', 'pkCarpet'),
  ];
  final (walls, fl) = looks[floor - 1];
  final m = _Maker(
    RoomDesign(
      name: 'Hall, floor $floor',
      width: _unitW * 4,
      depth: _hallD,
      height: _unitH,
      floor: fl,
      walls: walls,
      ceiling: 'ceilingTiles',
      openings: [
        for (final (unit, wall, at, style) in doors)
          RoomOpening(
            id: 'd$unit',
            kind: OpeningKind.door,
            wall: wall,
            at: at,
            style: style,
            swingIn: false,
          ),
        const RoomOpening(
          id: 'stairs',
          kind: OpeningKind.door,
          wall: RoomWall.right,
          at: 2,
          style: 'steel',
        ),
        if (floor == 1)
          const RoomOpening(
            id: 'street',
            kind: OpeningKind.door,
            wall: RoomWall.left,
            at: 2,
            style: 'entry',
          )
        else
          const RoomOpening(
            id: 'window1',
            kind: OpeningKind.window,
            wall: RoomWall.left,
            at: 2,
            style: 'round',
          ),
      ],
    ),
  );
  final lamps = [
    for (var i = 0; i < 8; i++) m.put('skPendant', 3 + i * 7, 2, 0),
  ];
  for (final (x, z) in [(0, 0), (0, 5), (55, 0), (55, 5)]) {
    m.put(floor == 2 ? 'skPlant' : 'plant', x, z, 0);
  }
  m.put('bench', 10, 0, 0);
  m.put('bench', 38, 0, 0);
  m.put(
    'apNoticeBoard',
    24,
    0,
    0,
    text: 'Floor $floor: quiet after 10pm. Lost cat answers to "Sir".',
  );
  m.put('lgSign', 52, 0, 0, text: 'FLOOR $floor');
  switch (floor) {
    case 1:
      m.put('apMailboxes', 1, 5, 2);
      m.put('dc_cyan_tag', 36, 5, 2);
      m.put('rug', 1, 1, 1);
    case 2:
      m.put('grVending', 26, 0, 0);
      m.put('dc_stickers', 45, 5, 2);
    case 3:
      m.put('dc_crack', 17, 5, 2);
      m.put('dc_stickers_alt', 45, 0, 0);
  }
  final sw = m.put('lgSwitch', 54, 5, 2);
  for (final l in lamps) {
    m.link(sw, l);
  }
  return m.d;
}

/// A floor's stairwell, 6 × 6 m and 5.4 m high: a landing along the back
/// (2.8 m up, the next floor) and its flight down the middle, the hall's
/// door on the left, the door down to the floor below at the front
/// (floors 2 and up). The top floor's landing is the roof's (shut).
RoomDesign _stairs(int floor, int floors) {
  final m = _Maker(
    RoomDesign(
      name: 'Stairs, floor $floor',
      width: _stairW,
      depth: _stairD,
      height: _stairH,
      floor: 'concrete',
      walls: 'pkPaintedBrick',
      ceiling: 'pkConcrete',
      openings: [
        const RoomOpening(
          id: 'hall',
          kind: OpeningKind.door,
          wall: RoomWall.left,
          at: 7,
          style: 'steel',
        ),
        if (floor > 1)
          const RoomOpening(
            id: 'down',
            kind: OpeningKind.door,
            wall: RoomWall.front,
            at: 2,
            style: 'steel',
          ),
        const RoomOpening(
          id: 'window1',
          kind: OpeningKind.window,
          wall: RoomWall.right,
          at: 6,
          style: 'glassBlock',
        ),
      ],
      decks: const [
        RoomDeck(
          id: 'landing',
          x: 0,
          z: 0,
          width: _stairW,
          depth: 4,
          height: _landingH,
          stairs: [
            RoomStair(id: 'flight', side: RoomWall.front, at: 7, width: 3),
          ],
        ),
      ],
    ),
  );
  m.put('plant', 0, 11, 0);
  m.put('floorLamp', 11, 11, 0);
  m.put('lgSign', 5, 11, 2, text: 'FLOOR $floor');
  m.put(floor.isOdd ? 'dc_teal_drip' : 'dc_pink_tag', 11, 9, 3);
  m.put('skPendant', 4, 7, 0);
  m.put('skPlant', 0, 0, 0, level: 1);
  m.put('skPlant', 11, 0, 0, level: 1);
  if (floor == floors) {
    m.put('lgNote', 5, 1, 0, level: 1, text: 'ROOF: staff only. Door shut.');
  }
  return m.d;
}

/// The 22 tenants (units 102-107, 201-208, 301-308).
final _tenants = <_Tenant>[
  _Tenant(
    '102',
    'Mika',
    'gamer',
    walls: 'pkPaperBolts',
    floor: 'pkCarpet',
    ceiling: 'skaterPlaster',
    door: 'porthole',
    window: 'round',
    tv: 'crt',
    seat: 'beanbag',
    rug: 'round',
    bed: 'skBed',
    store: 'lockers',
    kitchen: 'trio',
    table: 'none',
    extras: (m, r) {
      m.put('apComputer', 6, 0, 0, state: {'on': true});
      m.put('grArcade', 11, 4, 3, state: {'on': true});
      m.put('acUprightBlank', 11, 6, 3, state: {'on': true});
      m.put('grLights', 0, 3, 1);
      m.put('skPoster_star', 12, 0, 0);
      m.put('skSticker_bolt', 13, 0, 0);
      m.put('dc_stickers', 13, 1, 3);
      m.put('skPoster_bolt', 9, 11, 2);
      m.put('mug', 8, 1, 0);
    },
  ),
  _Tenant(
    '103',
    'Dee',
    'skater',
    walls: 'skaterTeal',
    floor: 'skaterOak',
    ceiling: 'skaterPlaster',
    door: 'plank',
    window: 'taped',
    mirror: true,
    seat: 'grSofa',
    desk: 'door',
    rug: 'round',
    bed: 'skBed',
    store: 'cubby',
    extras: (m, r) {
      m.put('skDeckRack', 4, 0, 0);
      m.put('skDeck_alien', 12, 0, 0);
      m.put('skDeck_star', 13, 0, 0);
      m.put('skGraffiti', 0, 4, 1);
      m.put('dc_cyan_tag', 8, 11, 2);
      m.put('skPoster_skater', 13, 1, 3);
      m.put('skHoodie', 9, 7, 0);
      m.put('skSocks', 8, 5, 0);
      m.put('skStool', 9, 4, 0);
      m.put('obBoombox', 9, 0, 0);
    },
  ),
  _Tenant(
    '104',
    'Rosa',
    'plant lover',
    walls: 'mint',
    floor: 'terracotta',
    ceiling: 'beams',
    window: 'arch',
    seat: 'armchair',
    desk: 'none',
    kitchen: 'wood',
    corner: 'plant',
    extras: (m, r) {
      m.put('skBookcase', 6, 0, 0);
      m.put('skPlant', 6, 0, 0);
      m.put('plant', 7, 0, 0);
      m.put('plant', 7, 4, 0);
      m.put('plant', 9, 4, 0);
      m.put('plant', 12, 4, 0);
      m.put('plant', 8, 9, 0);
      m.put('skPlant', 10, 6, 0);
      m.put('smallPlant', 3, 6, 0);
      m.put('smallPlant', 4, 7, 0);
      m.put('ktPlanter', 0, 5, 1);
      m.put('ktPlanter', 0, 6, 1);
      m.put('ktPlanter', 9, 11, 2);
      m.put('skPoster_bridge', 13, 2, 3);
    },
  ),
  _Tenant(
    '105',
    'Mr. Okafor',
    'neat',
    walls: 'cream',
    floor: 'oak',
    ceiling: 'whitePlaster',
    table: 'table',
    extras: (m, r) {
      m.put('shelf', 4, 0, 0);
      m.put('books', 4, 0, 0);
      m.put('smallPlant', 5, 0, 0);
      m.put('books', 6, 0, 0);
      m.put('tableLamp', 8, 0, 0);
      m.put('mug', 7, 1, 0);
      m.put('lgNote', 3, 6, 0, text: 'Shoes off, please. Thank you.');
      m.put('floorLamp', 12, 4, 0);
      m.put('skPoster_bridge', 0, 5, 1);
      m.put('plant', 12, 7, 0);
    },
  ),
  _Tenant(
    '106',
    'Jojo',
    'messy',
    walls: 'pkPeelingBrick',
    floor: 'pkRubber',
    ceiling: 'pkConcrete',
    door: 'slatted',
    window: 'taped',
    mirror: true,
    tv: 'crt',
    seat: 'grSofa',
    desk: 'door',
    rug: 'none',
    store: 'cubby',
    kitchen: 'trio',
    corner: 'skBox',
    extras: (m, r) {
      m.put('skTee', 8, 5, 0);
      m.put('skSocks', 10, 8, 0);
      m.put('skHoodie', 7, 7, 0);
      m.put('skBox', 9, 4, 0);
      m.put('skBox', 12, 5, 0);
      m.put('skCrateLime', 10, 5, 0);
      m.put('dc_spill', 8, 9, 0);
      m.put('dc_splat', 2, 4, 0);
      m.put('mug', 3, 6, 0);
      m.put('dc_crack', 13, 0, 0);
      m.put('lgNote', 11, 8, 0, text: 'Rent?? Ask Mr. Okafor to lend me some.');
    },
  ),
  _Tenant(
    '107',
    'Lou',
    'musician',
    walls: 'pkPaintedBrick',
    floor: 'concrete',
    ceiling: 'pkCorrugated',
    door: 'steel',
    window: 'factory',
    tv: 'none',
    seat: 'beanbag',
    desk: 'door',
    rug: 'round',
    bed: 'skBed',
    store: 'lockers',
    extras: (m, r) {
      m.put('skCratePink', 0, 1, 0);
      m.put('obBoombox', 0, 1, 0, state: {'on': true});
      m.put('skCrateLime', 0, 2, 0);
      m.put('skCratePurple', 9, 4, 0);
      m.put('obBoombox', 9, 4, 0);
      m.put('obBoombox', 7, 0, 0);
      m.put('skStool', 8, 4, 0);
      m.put('skBeanbag', 11, 4, 0);
      m.put('grLights', 0, 3, 1);
      m.put('skPoster_flame', 12, 0, 0);
      m.put('skPoster_star', 13, 0, 0);
      m.put('dc_pink_tag', 8, 11, 2);
    },
  ),
  _Tenant(
    '201',
    'Ivy',
    'painter',
    walls: 'white',
    floor: 'pkConcrete',
    ceiling: 'whitePlaster',
    door: 'plank',
    window: 'factory',
    mirror: true,
    tv: 'none',
    seat: 'armchair',
    desk: 'none',
    rug: 'none',
    bed: 'skBed',
    kitchen: 'trio',
    table: 'table',
    extras: (m, r) {
      m.put('grWorkbench', 6, 0, 0);
      m.put('grSprayKit', 7, 0, 0);
      m.put('grMural', 0, 1, 1);
      m.put('dc_splat', 8, 5, 0);
      m.put('dc_spill', 10, 8, 0);
      m.put('dc_pink_drip', 8, 11, 2);
      m.put('dc_teal_drip', 13, 1, 3);
      m.put('skStool', 8, 2, 0);
      m.put('skPoster_bridge', 12, 0, 0);
      m.put('plant', 12, 4, 0);
    },
  ),
  _Tenant(
    '202',
    'Ben',
    'bookworm',
    walls: 'walnut',
    floor: 'greyCarpet',
    ceiling: 'beams',
    window: 'arch',
    tv: 'none',
    seat: 'armchair',
    kitchen: 'wood',
    table: 'table',
    extras: (m, r) {
      m.put('shelf', 4, 0, 0);
      m.put('books', 4, 0, 0);
      m.put('floorLamp', 4, 1, 0);
      m.put('skBookcase', 12, 4, 0);
      m.put('skBookcase', 12, 5, 0);
      m.put('books', 12, 4, 0);
      m.put('books', 12, 5, 0);
      m.put('books', 6, 0, 0);
      m.put('tableLamp', 8, 0, 0);
      m.put('books', 2, 6, 0);
      m.put('mug', 4, 7, 0);
      m.put('skPoster_cat', 0, 5, 1);
      m.put('shelf', 0, 1, 1);
      m.put('books', 0, 1, 1);
    },
  ),
  _Tenant(
    '203',
    'Sunny',
    'arcade collector',
    walls: 'pkPaperOrbit',
    floor: 'checker',
    ceiling: 'ceilingTiles',
    door: 'porthole',
    window: 'glassBlock',
    mirror: true,
    desk: 'none',
    rug: 'none',
    bed: 'skBed',
    store: 'cubby',
    table: 'none',
    extras: (m, r) {
      m.put('acUprightBlank', 6, 0, 0, state: {'on': true});
      m.put('grArcade', 11, 4, 3, state: {'on': true});
      m.put('grArcadeAlt', 11, 6, 3, state: {'on': r.nextBool()});
      m.put('grLights', 0, 3, 1);
      m.put('skStool', 8, 2, 0);
      m.put('skPoster_bolt', 12, 0, 0);
      m.put('dc_stickers', 9, 11, 2);
      m.put('obBoombox', 8, 0, 0);
    },
  ),
  _Tenant(
    '204',
    'Nana Pearl',
    'grandma',
    walls: 'stripes',
    floor: 'blueCarpet',
    ceiling: 'whitePlaster',
    door: 'plank',
    window: 'arch',
    kitchen: 'wood',
    table: 'table',
    extras: (m, r) {
      m.put('armchair', 11, 4, 3);
      m.put('floorLamp', 12, 6, 0);
      m.put('smallPlant', 2, 6, 0);
      m.put('mug', 3, 6, 0);
      m.put('mug', 4, 7, 0);
      m.put('lgNote', 2, 7, 0, text: 'Bingo Thursday! Bring the lucky pen.');
      m.put('books', 6, 0, 0);
      m.put('tableLamp', 8, 0, 0);
      m.put('skPoster_cat', 0, 5, 1);
      m.put('ktPlanter', 0, 6, 1);
      m.put('plant', 9, 4, 0);
    },
  ),
  _Tenant(
    '205',
    'Kai',
    'night owl DJ',
    walls: 'pkPaperStars',
    floor: 'pkCarpet',
    ceiling: 'skaterPlaster',
    door: 'porthole',
    window: 'round',
    tv: 'crt',
    seat: 'beanbag',
    desk: 'door',
    rug: 'round',
    bed: 'skBed',
    store: 'lockers',
    table: 'none',
    extras: (m, r) {
      m.put('grLights', 0, 3, 1);
      m.put('obBoombox', 6, 0, 0, state: {'on': true});
      m.put('obBoombox', 9, 0, 0, state: {'on': true});
      m.put('skConeLamp', 8, 1, 0);
      m.put('skBeanbag', 9, 4, 0);
      m.put('skPoster_star', 12, 0, 0);
      m.put('skSticker_sun', 13, 0, 0);
      m.put('dc_cyan_tag', 8, 11, 2);
      m.put('floorLamp', 12, 4, 0);
    },
  ),
  _Tenant(
    '206',
    'Tess',
    'minimalist',
    walls: 'whitePlaster',
    floor: 'marble',
    ceiling: 'whitePlaster',
    door: 'steel',
    window: 'slider',
    mirror: true,
    tv: 'none',
    desk: 'none',
    rug: 'none',
    extras: (m, r) {
      m.put('plant', 12, 4, 0);
      m.put('smallPlant', 3, 6, 0);
      m.put('skPoster_bridge', 5, 0, 0);
    },
  ),
  _Tenant(
    '207',
    'Gus',
    'tinkerer',
    walls: 'pkCorrugated',
    floor: 'pkConcrete',
    ceiling: 'pkCorrugated',
    door: 'steel',
    window: 'factory',
    seat: 'grSofa',
    desk: 'none',
    rug: 'none',
    store: 'lockers',
    kitchen: 'trio',
    extras: (m, r) {
      m.put('grWorkbench', 6, 0, 0);
      m.put('grSprayKit', 7, 0, 0);
      m.put('crate', 11, 4, 0);
      m.put('crate', 12, 4, 0);
      m.put('skBox', 11, 5, 0);
      m.put('lgLever', 10, 5, 0);
      m.put('dc_spill', 8, 6, 0);
      m.put('dc_crack', 12, 0, 0);
      m.put('skStool', 8, 2, 0);
      m.put('lgKey', 3, 6, 0);
    },
  ),
  _Tenant(
    '208',
    'Pip',
    'cat person',
    walls: 'skaterPlaster',
    floor: 'pkCarpet',
    ceiling: 'skaterPlaster',
    window: 'round',
    mirror: true,
    seat: 'beanbag',
    rug: 'round',
    store: 'cubby',
    extras: (m, r) {
      m.put('skPoster_cat', 0, 5, 1);
      m.put('skPoster_cat', 12, 0, 0);
      m.put('skSticker_star', 13, 0, 0);
      m.put('skBeanbag', 9, 4, 0);
      m.put('skBox', 10, 7, 0);
      m.put('skSocks', 8, 8, 0);
      m.put('dc_stickers', 8, 11, 2);
      m.put('plant', 12, 4, 0);
      m.put('mug', 3, 6, 0);
    },
  ),
  _Tenant(
    '301',
    'Vee',
    'snack fiend',
    walls: 'brick',
    floor: 'checker',
    ceiling: 'whitePlaster',
    door: 'slatted',
    window: 'taped',
    tv: 'crt',
    seat: 'grSofa',
    desk: 'none',
    rug: 'none',
    kitchen: 'trio',
    extras: (m, r) {
      m.put('grVending', 11, 4, 3, state: {'on': true});
      m.put('skBox', 9, 4, 0);
      m.put('skBox', 10, 4, 0);
      m.put('mug', 3, 6, 0);
      m.put('mug', 4, 7, 0);
      m.put('dc_spill', 8, 7, 0);
      m.put('skPoster_flame', 5, 0, 0);
      m.put('obBoombox', 7, 0, 0);
    },
  ),
  _Tenant(
    '302',
    'Marco',
    'chef',
    walls: 'pkKitchenBorder',
    floor: 'pkLinoleum',
    ceiling: 'skaterPlaster',
    window: 'taped',
    mirror: true,
    desk: 'none',
    kitchen: 'trio',
    extras: (m, r) {
      m.put('table', 7, 5, 0);
      m.put('ktKettle', 7, 5, 0);
      m.put('mug', 8, 6, 0);
      m.put('books', 9, 5, 0);
      m.put('ktPlanter', 0, 5, 1);
      m.put('ktPlanter', 0, 6, 1);
      m.put('ktPlanter', 0, 7, 1);
      m.put('plant', 12, 4, 0);
      m.put('smallPlant', 3, 6, 0);
      m.put('skPoster_flame', 5, 0, 0);
    },
  ),
  _Tenant(
    '303',
    'Zed',
    'sci-fi nerd',
    walls: 'pkPaperOrbit',
    floor: 'greyCarpet',
    ceiling: 'ceilingTiles',
    door: 'porthole',
    window: 'round',
    tv: 'crt',
    seat: 'beanbag',
    rug: 'round',
    bed: 'skBed',
    store: 'cubby',
    table: 'none',
    extras: (m, r) {
      m.put('apComputer', 6, 0, 0, state: {'on': true});
      m.put('skConeLamp', 8, 1, 0);
      m.put('skSticker_alien', 12, 0, 0);
      m.put('skSticker_alien', 13, 0, 0);
      m.put('skPoster_star', 0, 5, 1);
      m.put('skDeck_alien', 5, 0, 0);
      m.put('dc_cyan_tag', 8, 11, 2);
      m.put('lgKey', 9, 6, 0);
      m.put('floorLamp', 12, 4, 0);
    },
  ),
  _Tenant(
    '304',
    'Lin',
    'student',
    walls: 'pkChalkboard',
    floor: 'oak',
    ceiling: 'whitePlaster',
    window: 'slider',
    mirror: true,
    tv: 'none',
    seat: 'beanbag',
    rug: 'none',
    extras: (m, r) {
      m.put('apComputer', 6, 0, 0, state: {'on': true});
      m.put('books', 8, 0, 0);
      m.put('tableLamp', 8, 1, 0);
      m.put(
        'apNoticeBoard',
        0,
        5,
        1,
        text: 'Exam Friday!! Library 9-5. Call Mum.',
      );
      m.put('shelf', 4, 0, 0);
      m.put('books', 4, 0, 0);
      m.put('mug', 3, 6, 0);
      m.put('lgNote', 4, 7, 0, text: 'Flash cards: chapter 4 to 9.');
      m.put('skBox', 12, 4, 0);
    },
  ),
  _Tenant(
    '305',
    'Bea',
    'water lover',
    walls: 'pkBathroom',
    floor: 'terracotta',
    ceiling: 'whitePlaster',
    window: 'glassBlock',
    desk: 'none',
    rug: 'none',
    corner: 'plant',
    extras: (m, r) {
      m.put('pdFountain', 8, 4, 0, state: {'on': true, 'running': true});
      m.put('plant', 7, 4, 0);
      m.put('plant', 11, 4, 0);
      m.put('skPlant', 11, 6, 0);
      m.put('skPoster_bridge', 0, 5, 1);
      m.put('ktPlanter', 5, 0, 0);
      m.put('smallPlant', 3, 6, 0);
    },
  ),
  _Tenant(
    '306',
    'Rex',
    'punk rocker',
    walls: 'brick',
    floor: 'concrete',
    ceiling: 'pkConcrete',
    door: 'steel',
    window: 'factory',
    mirror: true,
    tv: 'crt',
    seat: 'grSofa',
    desk: 'none',
    rug: 'none',
    store: 'lockers',
    extras: (m, r) {
      m.put('skPoster_bolt', 0, 5, 1);
      m.put('skPoster_flame', 0, 6, 1);
      m.put('dc_pink_tag', 8, 11, 2);
      m.put('dc_crack', 12, 0, 0);
      m.put('skCratePurple', 9, 4, 0);
      m.put('obBoombox', 9, 4, 0, state: {'on': true});
      m.put('skHoodie', 7, 6, 0);
      m.put('dc_splat', 10, 7, 0);
      m.put('grLights', 13, 0, 3);
    },
  ),
  _Tenant(
    '307',
    'Momo',
    'kawaii fan',
    walls: 'pkPaperStars',
    floor: 'pkCarpet',
    ceiling: 'skaterPlaster',
    window: 'arch',
    seat: 'beanbag',
    rug: 'round',
    bed: 'skBed',
    store: 'cubby',
    extras: (m, r) {
      m.put('skPoster_cat', 0, 5, 1);
      m.put('skSticker_star', 12, 0, 0);
      m.put('skSticker_sun', 13, 0, 0);
      m.put('skSticker_wave', 5, 0, 0);
      m.put('skCratePink', 9, 4, 0);
      m.put('skPlant', 9, 4, 0);
      m.put('skBeanbag', 10, 6, 0);
      m.put('dc_stickers', 8, 11, 2);
      m.put('smallPlant', 3, 6, 0);
    },
  ),
  _Tenant(
    '308',
    'Ash',
    'just moved in',
    walls: 'cream',
    floor: 'oak',
    ceiling: 'whitePlaster',
    window: 'slider',
    mirror: true,
    tv: 'none',
    seat: 'none',
    desk: 'none',
    rug: 'none',
    table: 'none',
    corner: 'skBox',
    extras: (m, r) {
      for (final (x, z) in [(4, 2), (5, 2), (4, 4), (7, 4), (8, 4), (9, 6)]) {
        m.put('skBox', x, z, 0);
      }
      m.put('crate', 6, 0, 0);
      m.put('crate', 7, 0, 0);
      m.put('mug', 6, 0, 0);
      m.put('lgNote', 7, 0, 0, text: 'TO DO: unpack. Buy a sofa. Say hi.');
    },
  ),
];

/// Makes the building from [seed]: three floors of eight units round a
/// hall, the stairwell at the hall's right end. Odd units on the hall's
/// back (north) side, even ones turned round on its front side, 101 the
/// office by the street door, 108 the laundry by the stairs.
RoomBuilding generateApartments({int seed = 1999}) {
  final rooms = <BuildingRoom>[];
  final links = <BuildingLink>[];
  const floors = 3;
  final byUnit = {for (final t in _tenants) t.unit: t};
  for (var f = 1; f <= floors; f++) {
    final doors = <(String, RoomWall, int, String)>[];
    for (var i = 0; i < 8; i++) {
      // (Odd units on the back side, left to right; even on the front.)
      final north = i.isEven;
      final col = i ~/ 2;
      final unit = '$f${(i + 1).toString().padLeft(2, '0')}';
      final t = byUnit[unit];
      final RoomDesign d;
      final String role;
      if (unit == '101') {
        d = _office();
        role = 'office';
      } else if (unit == '108') {
        d = _laundry();
        role = 'laundry';
      } else {
        d = _studio(t!, seed);
        role = 'studio';
      }
      final door = d.opening('entry')!;
      final x = col * _unitW;
      rooms.add(
        BuildingRoom(
          key: unit,
          floor: f,
          role: role,
          design: d,
          x: x,
          z: north ? 0 : _unitD + _hallD,
          turn: north ? 0 : 2,
          unit: unit,
          resident: t?.name,
          who: t?.who,
        ),
      );
      doors.add((
        unit,
        north ? RoomWall.back : RoomWall.front,
        north ? x + door.at : x + _unitW - door.at - door.width,
        door.style ?? 'entry',
      ));
      links.add(
        BuildingLink(
          BuildingEnd(unit, 'entry'),
          BuildingEnd('hall$f', 'd$unit'),
        ),
      );
    }
    rooms.add(
      BuildingRoom(
        key: 'hall$f',
        floor: f,
        role: 'hall',
        design: _hall(f, doors),
        x: 0,
        z: _unitD,
      ),
    );
    // (The stairwell's hall door in line with the hall's stairs door.)
    rooms.add(
      BuildingRoom(
        key: 'stairs$f',
        floor: f,
        role: 'stairs',
        design: _stairs(f, floors),
        x: _unitW * 4,
        z: _unitD + 2 - 7,
      ),
    );
    links.add(
      BuildingLink(
        BuildingEnd('hall$f', 'stairs'),
        BuildingEnd('stairs$f', 'hall'),
      ),
    );
    if (f > 1) {
      links.add(
        BuildingLink(
          BuildingEnd('stairs${f - 1}', 'landing'),
          BuildingEnd('stairs$f', 'down'),
          kind: 'stairs',
        ),
      );
    }
  }
  return RoomBuilding(
    name: 'Sunny Court',
    seed: seed,
    rooms: rooms,
    links: links,
  );
}
