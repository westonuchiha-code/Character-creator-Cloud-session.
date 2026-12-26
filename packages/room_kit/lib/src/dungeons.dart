/// Dungeons: caves, ruins, sewers and factories, each several rooms on
/// two levels, joined by open passages, doors and a flight of stairs
/// down (or up) a ledge. Every room is a normal [RoomDesign] (any game
/// or the Room Creator opens one by itself) in its kind's photo finishes
/// (dungeon_finishes.dart); the [RoomBuilding] says which room sits
/// where on which level and how they join ([BuildingLink]), and which
/// passages lead out to the world ([RoomBuilding.outside]). Each room
/// carries its marked spots (marks.dart): where the player starts, an
/// exit at every way through (its `to` the room it leads to), where
/// people stand and where chests go. The hoards hold Item Creator chests
/// and barrels (whole designs: they export with the room).
///
/// Made by [generateDungeon] from a seed, the same every time
/// (`samples/dungeons/<kind>/` is each, written out by
/// test/dungeons_test.dart). Walk mode follows the links ([buildingTrip],
/// [arrivalSpot]).
library;

import 'dart:math' as math;

import 'package:item_kit/item_kit.dart' show GameItemDesign, chestPresets;

import 'apartments.dart';
import 'catalogue.dart';
import 'design.dart';
import 'logic.dart';
import 'room_items.dart' show itemTypeFor;
import 'rules.dart';
import 'walk.dart';

part 'dungeon_fresh.dart';

/// The dungeon kinds, in the order they were made.
const dungeonKinds = ['cave', 'ruin', 'sewer', 'factory'];

/// Each kind in a word, as shown.
const dungeonKindWords = {
  'cave': 'cave',
  'ruin': 'ruin',
  'sewer': 'sewer',
  'factory': 'factory',
};

/// Every dungeon kind's sample, made from its seed.
final List<RoomBuilding> dungeonBuildings = [
  for (final k in dungeonKinds) generateDungeon(k),
];

/// The sample dungeon of [kind] (one of [dungeonKinds]).
RoomBuilding dungeonOf(String kind) =>
    dungeonBuildings.firstWhere((b) => b.dungeon == kind);

/// Each kind's own number: its ready dungeon ([dungeonOf]).
const dungeonSeeds = {
  'cave': 1987,
  'ruin': 1998,
  'sewer': 2001,
  'factory': 2003,
};

/// Makes the dungeon of [kind] from [seed]: the kind's own number (or
/// null) is its ready dungeon; any other number makes a fresh one of the
/// kind (other rooms and sizes, the ways through, the locked door and
/// its lever, the chests, the water and the rubble somewhere else), the
/// same every time for the same number, checked by walking it
/// ([dungeonProblems]). A fresh one's name ends in its number.
RoomBuilding generateDungeon(String kind, {int? seed}) {
  final own = dungeonSeeds[kind];
  if (own == null) {
    throw ArgumentError.value(kind, 'kind', 'not a dungeon kind');
  }
  if (seed != null && seed != own) return _fresh(kind, seed);
  return switch (kind) {
    'cave' => _cave(own),
    'ruin' => _ruin(own),
    'sewer' => _sewer(own),
    _ => _factory(own),
  };
}

// ------------------------------------------------------------- helpers

/// Places things in a dungeon room as it is made.
class _Dig {
  _Dig(this.d);
  RoomDesign d;
  final marks = <RoomMark>[];

  /// Puts [type] at cells ([x], [z]) turned [turn]; its id. Something
  /// that does not fit is a mistake here: it throws.
  String put(String type, int x, int z, int turn, {int level = 0}) {
    final (next, problem) = placeObject(d, type, x, z, turn, level: level);
    if (next == null) throw StateError('${d.name}: $type at $x, $z: $problem');
    d = next;
    return d.objects.last.id;
  }

  /// Puts the Item Creator's ready-made [preset] (a chest, a crate, a
  /// barrel) at ([x], [z]) turned [turn]: its whole design goes with
  /// the room.
  String item(String preset, int x, int z, int turn, {int level = 0}) {
    final GameItemDesign p = chestPresets.firstWhere((p) => p.name == preset);
    final json = p.toJson();
    final type = itemTypeFor(json)!;
    final (next, problem) = placeObject(
      d,
      type,
      x,
      z,
      turn,
      level: level,
      from: PlacedObject(id: '', type: type, x: x, z: z, item: json),
    );
    if (next == null) throw StateError('${d.name}: $preset: $problem');
    d = next;
    return d.objects.last.id;
  }

  /// A lever (or switch) [from] that unlocks door [door] when pulled.
  void unlocks(String from, String door) {
    final (next, problem) = toggleLink(d, from, door);
    if (next == null) throw StateError('${d.name}: $from -> $door: $problem');
    d = setLinkAction(next, from, door, 'unlock');
  }

  /// A marked spot in cell ([cx], [cz]) (its middle), facing [facing]
  /// degrees (0: +z, toward the front wall).
  void mark(MarkKind kind, int cx, int cz, {int facing = 0}) {
    final (x, z) = d.cellCentre(cx, cz);
    marks.add(RoomMark(kind, _cm(x), _cm(z), facing: facing));
  }
}

double _cm(double v) => (v * 100).round() / 100;

/// Cells cut from the rectangle [w] × [d]: at each corner (back left,
/// back right, front left, front right) a stepped notch, its steps
/// (cells across, cells deep) from the corner outward, each one smaller
/// than the last (so the floor never meets at a corner only).
Set<(int, int)> _notches(
  int w,
  int d, {
  List<(int, int)> backLeft = const [],
  List<(int, int)> backRight = const [],
  List<(int, int)> frontLeft = const [],
  List<(int, int)> frontRight = const [],
}) {
  final out = <(int, int)>{};
  void corner(List<(int, int)> steps, bool right, bool front) {
    // (Step k: [a] cells along x, [b] along z, from the corner.)
    for (final (a, b) in steps) {
      for (var i = 0; i < a; i++) {
        for (var j = 0; j < b; j++) {
          out.add((right ? w - 1 - i : i, front ? d - 1 - j : j));
        }
      }
    }
  }

  corner(backLeft, false, false);
  corner(backRight, true, false);
  corner(frontLeft, false, true);
  corner(frontRight, true, true);
  return out;
}

/// A passage (an opening with no leaf) [id] of [style] on [wall] at
/// [at].
RoomOpening _way(
  String id,
  RoomWall wall,
  int at, {
  String style = 'passage',
}) => RoomOpening.of(id, openingStyle(style), wall, at);

/// Where room [b] goes on its level's plan so its opening [ob] meets
/// [a]'s opening [oa] (rooms unturned).
(int, int) _beside(
  BuildingRoom a,
  RoomOpening oa,
  RoomDesign b,
  RoomOpening ob,
) {
  final ad = a.design;
  return switch (oa.wall) {
    RoomWall.right => (a.x + ad.width, a.z + oa.at - ob.at),
    RoomWall.left => (a.x - b.width, a.z + oa.at - ob.at),
    RoomWall.front => (a.x + oa.at - ob.at, a.z + ad.depth),
    RoomWall.back => (a.x + oa.at - ob.at, a.z - b.depth),
  };
}

/// [deg] radians as degrees in steps of 45.
int _deg(double rad) {
  final d = (rad * 180 / math.pi / 45).round() * 45;
  return ((d % 360) + 360) % 360;
}

/// The finished dungeon: every way through gets an exit mark just
/// inside it, facing out, its `to` the room it leads to (a way out to
/// the world: no `to`), and the room entered from outside a start mark
/// where one arrives, facing in.
RoomBuilding _finish({
  required String name,
  required String kind,
  required int seed,
  required bool down,
  required List<(BuildingRoom, _Dig)> rooms,
  required List<BuildingLink> links,
  required List<BuildingEnd> outside,
}) {
  final byKey = {for (final (r, _) in rooms) r.key: r};
  final digs = {for (final (r, g) in rooms) r.key: g};
  void exit(BuildingEnd e, String to, {bool start = false}) {
    final g = digs[e.room]!;
    final (x, z, _, face) = arrivalSpot(WalkMap(g.d), e.thing);
    if (start) {
      g.marks.insert(
        0,
        RoomMark(MarkKind.start, _cm(x), _cm(z), facing: _deg(face)),
      );
    }
    g.marks.add(
      RoomMark(
        MarkKind.exit,
        _cm(x),
        _cm(z),
        facing: _deg(face + math.pi),
        to: to,
      ),
    );
  }

  for (final e in outside) {
    exit(e, '', start: true);
  }
  for (final l in links) {
    exit(l.a, byKey[l.b.room]!.design.name);
    exit(l.b, byKey[l.a.room]!.design.name);
  }
  return RoomBuilding(
    name: name,
    seed: seed,
    dungeon: kind,
    down: down,
    outside: outside,
    links: links,
    rooms: [
      for (final (r, g) in rooms)
        BuildingRoom(
          key: r.key,
          floor: r.floor,
          role: r.role,
          design: g.d.copyWith(marks: fitMarks(g.d, g.marks)),
          x: r.x,
          z: r.z,
        ),
    ],
  );
}

BuildingRoom _at(
  String key,
  int floor,
  String role,
  RoomDesign d,
  (int, int) xz,
) => BuildingRoom(
  key: key,
  floor: floor,
  role: role,
  design: d,
  x: xz.$1,
  z: xz.$2,
);

// ----------------------------------------------------------------- cave

/// Echo Cave: a cave mouth (in from outside) opening into a glowing
/// gallery with a side nook; from the gallery's far end a passage comes
/// out on a ledge high over the drop, a flight down to level 2, the
/// deep chamber and the hoard. Levels count downward.
RoomBuilding _cave(int seed) {
  const name = 'Echo Cave';
  // Level 1.
  final mouth = _Dig(
    RoomDesign(
      name: '$name: Mouth',
      rough: true,
      width: 16,
      depth: 14,
      height: 3.6,
      floor: 'dgCaveDirt',
      walls: 'dgCaveOchre',
      ceiling: 'dgCaveOchre',
      cut: _notches(
        16,
        14,
        backLeft: [(4, 2), (2, 4)],
        frontLeft: [(2, 2)],
        frontRight: [(3, 2), (1, 3)],
      ),
      openings: [
        _way('outside', RoomWall.front, 6, style: 'archway'),
        _way('gallery', RoomWall.right, 5, style: 'archway'),
      ],
    ),
  );
  mouth.put('ntFern', 3, 9, 0);
  mouth.put('ntFern', 10, 8, 1);
  mouth.put('ntGrassTuft', 2, 10, 0);
  mouth.put('ntRockBoulder', 5, 3, 0);
  mouth.put('ntRockPile', 10, 1, 2);
  mouth.mark(MarkKind.npc, 8, 6, facing: 0);

  final gallery = _Dig(
    RoomDesign(
      name: '$name: Glow Gallery',
      rough: true,
      width: 24,
      depth: 18,
      height: 4.0,
      floor: 'dgCaveScree',
      walls: 'dgCaveCrystal',
      ceiling: 'dgCaveCrystal',
      cut: _notches(
        24,
        18,
        backLeft: [(3, 3), (1, 5)],
        backRight: [(5, 2)],
        frontRight: [(4, 4), (2, 6)],
      ),
      openings: [
        _way('mouth', RoomWall.left, 8, style: 'archway'),
        _way('nook', RoomWall.back, 12, style: 'archway'),
        _way('down', RoomWall.front, 5, style: 'archway'),
      ],
    ),
  );
  // (The glow gallery: its crystals.)
  gallery.put('dgCrystals', 6, 4, 0);
  gallery.put('dgCrystals', 18, 6, 1);
  gallery.put('dgCrystals', 15, 13, 2);
  gallery.put('dgCrystals', 3, 13, 3);
  gallery.put('ntRockSmall', 11, 8, 0);
  gallery.mark(MarkKind.npc, 10, 11, facing: 270);
  gallery.mark(MarkKind.npc, 16, 9, facing: 225);

  final nook = _Dig(
    RoomDesign(
      name: '$name: Side Nook',
      rough: true,
      width: 12,
      depth: 10,
      height: 3.0,
      floor: 'dgCaveDirt',
      walls: 'dgCaveRock',
      ceiling: 'dgCaveRock',
      cut: _notches(12, 10, backLeft: [(3, 3)], backRight: [(2, 4), (4, 2)]),
      openings: [_way('gallery', RoomWall.front, 4, style: 'archway')],
    ),
  );
  nook.item('Old Crate', 1, 6, 1);
  nook.put('dgStalagmites', 9, 5, 3);
  nook.mark(MarkKind.chest, 6, 3, facing: 0);

  // Level 2: the drop's ledge is level 1's floor (3 m up).
  final drop = _Dig(
    RoomDesign(
      name: '$name: The Drop',
      rough: true,
      width: 14,
      depth: 18,
      height: 5.6,
      floor: 'dgCaveScree',
      walls: 'dgCaveRock',
      ceiling: 'dgCaveRock',
      cut: _notches(14, 18, frontRight: [(4, 3), (2, 5)]),
      openings: [_way('deep', RoomWall.left, 12, style: 'archway')],
      decks: const [
        RoomDeck(
          id: 'ledge',
          x: 0,
          z: 0,
          width: 14,
          depth: 4,
          height: 3.0,
          solid: true,
          stairs: [
            RoomStair(id: 'flight', side: RoomWall.front, at: 6, width: 3),
          ],
        ),
      ],
    ),
  );
  drop.put('ntRockBoulder', 2, 14, 0);
  drop.put('dgStalagmites', 11, 8, 1);
  drop.put('ntRockPile', 1, 9, 0);
  drop.mark(MarkKind.npc, 5, 14, facing: 90);

  final deep = _Dig(
    RoomDesign(
      name: '$name: Deep Chamber',
      rough: true,
      width: 22,
      depth: 18,
      height: 4.4,
      floor: 'dgCaveDirt',
      walls: 'dgCaveRock',
      ceiling: 'dgCaveRock',
      cut: _notches(
        22,
        18,
        backLeft: [(4, 4), (2, 6)],
        frontLeft: [(3, 3)],
        frontRight: [(5, 2)],
      ),
      openings: [
        _way('drop', RoomWall.right, 7, style: 'archway'),
        _way('hoard', RoomWall.back, 10, style: 'archway'),
      ],
    ),
  );
  deep.put('ntRockMossy', 6, 9, 0);
  deep.put('dgStalagmites', 15, 4, 0);
  deep.put('dgStalagmites', 18, 10, 2);
  deep.put('ntRockFlat', 9, 13, 1);
  deep.put('ntRockPile', 16, 13, 0);
  deep.mark(MarkKind.npc, 12, 8, facing: 90);
  deep.mark(MarkKind.npc, 8, 5, facing: 135);
  deep.mark(MarkKind.chest, 4, 12, facing: 90);

  final hoard = _Dig(
    RoomDesign(
      name: '$name: Hoard',
      rough: true,
      width: 14,
      depth: 12,
      height: 3.4,
      floor: 'dgCaveScree',
      walls: 'dgCaveCrystal',
      ceiling: 'dgCaveCrystal',
      cut: _notches(14, 12, backLeft: [(3, 2), (2, 3)], backRight: [(3, 3)]),
      openings: [_way('deep', RoomWall.front, 5, style: 'archway')],
    ),
  );
  hoard.item('Open Treasure', 6, 3, 0);
  hoard.item('Oak Barrel', 2, 6, 0);
  hoard.put('dgCrystals', 11, 5, 0);
  hoard.put('dgCrystals', 9, 8, 1);
  hoard.mark(MarkKind.npc, 6, 7, facing: 180);

  // The plan: level 1 from the mouth; level 2 from the drop, its ledge
  // just past the gallery's far wall.
  final rMouth = _at('mouth', 1, 'entrance', mouth.d, (0, 0));
  final rGallery = _at(
    'gallery',
    1,
    'chamber',
    gallery.d,
    _beside(
      rMouth,
      mouth.d.opening('gallery')!,
      gallery.d,
      gallery.d.opening('mouth')!,
    ),
  );
  final rNook = _at(
    'nook',
    1,
    'side',
    nook.d,
    _beside(
      rGallery,
      gallery.d.opening('nook')!,
      nook.d,
      nook.d.opening('gallery')!,
    ),
  );
  final down = gallery.d.opening('down')!;
  final rDrop = _at('drop', 2, 'descent', drop.d, (
    rGallery.x + down.at - 6,
    rGallery.z + gallery.d.depth,
  ));
  final rDeep = _at(
    'deep',
    2,
    'chamber',
    deep.d,
    _beside(rDrop, drop.d.opening('deep')!, deep.d, deep.d.opening('drop')!),
  );
  final rHoard = _at(
    'hoard',
    2,
    'hoard',
    hoard.d,
    _beside(rDeep, deep.d.opening('hoard')!, hoard.d, hoard.d.opening('deep')!),
  );
  return _finish(
    name: name,
    kind: 'cave',
    seed: seed,
    down: true,
    rooms: [
      (rMouth, mouth),
      (rGallery, gallery),
      (rNook, nook),
      (rDrop, drop),
      (rDeep, deep),
      (rHoard, hoard),
    ],
    links: const [
      BuildingLink(
        BuildingEnd('mouth', 'gallery'),
        BuildingEnd('gallery', 'mouth'),
      ),
      BuildingLink(
        BuildingEnd('gallery', 'nook'),
        BuildingEnd('nook', 'gallery'),
      ),
      BuildingLink(
        BuildingEnd('drop', 'ledge'),
        BuildingEnd('gallery', 'down'),
        kind: 'stairs',
      ),
      BuildingLink(BuildingEnd('drop', 'deep'), BuildingEnd('deep', 'drop')),
      BuildingLink(BuildingEnd('deep', 'hoard'), BuildingEnd('hoard', 'deep')),
    ],
    outside: const [BuildingEnd('mouth', 'outside')],
  );
}

// ----------------------------------------------------------------- ruin

/// Moss Ruin: a gatehouse (in from outside) onto a pillared court, open
/// to a shrine with a dais; from the court's far end steps come out on a
/// stone ledge over the crypt stair, down to level 2: the crypt (a lever
/// unlocks the vault's plank door) and the vault. Levels count downward.
RoomBuilding _ruin(int seed) {
  const name = 'Moss Ruin';
  RoomOpening arch(String id, RoomWall w, int at) =>
      _way(id, w, at, style: 'archway');
  // Level 1.
  final gate = _Dig(
    RoomDesign(
      name: '$name: Gatehouse',
      crumbled: true,
      width: 14,
      depth: 12,
      height: 3.6,
      floor: 'dgRuinFlags',
      walls: 'dgRuinBlocks',
      ceiling: 'dgRuinCourses',
      cut: _notches(14, 12, backLeft: [(2, 2)]),
      openings: [
        arch('outside', RoomWall.front, 5),
        arch('court', RoomWall.back, 5),
      ],
    ),
  );
  // (The gatehouse: a fallen-in inner wall, its rubble, weeds.)
  gate.put('dgRuinWall', 9, 2, 0);
  gate.put('dgRubble', 9, 4, 0);
  gate.put('ntFern', 1, 8, 0);
  gate.put('ntGrassTuft', 11, 9, 0);
  gate.put('dgPillarBroken', 1, 3, 0);
  gate.mark(MarkKind.npc, 9, 6, facing: 270);

  final court = _Dig(
    RoomDesign(
      name: '$name: Pillared Court',
      crumbled: true,
      width: 26,
      depth: 20,
      height: 4.4,
      floor: 'dgRuinMoss',
      walls: 'dgRuinRose',
      ceiling: 'dgRuinCourses',
      cut: _notches(26, 20, backRight: [(4, 3), (2, 5)]),
      openings: [
        arch('gate', RoomWall.front, 11),
        arch('shrine', RoomWall.left, 8),
        arch('down', RoomWall.back, 6),
      ],
    ),
  );
  // (Its pillars: three standing, one broken, its drums fallen.)
  for (final (x, z) in const [(6, 6), (6, 13), (18, 6)]) {
    court.put('dgPillar', x, z, 0);
  }
  court.put('dgPillarBroken', 18, 13, 0);
  court.put('dgFallenBlocks', 21, 10, 1);
  court.put('dgRuinWall', 1, 1, 0);
  court.put('dgRubble', 9, 16, 0);
  court.put('ntRockMossy', 22, 16, 0);
  court.put('ntFern', 2, 16, 0);
  court.put('ntGrassTuft', 15, 2, 0);
  court.mark(MarkKind.npc, 12, 10, facing: 180);
  court.mark(MarkKind.npc, 15, 4, facing: 225);

  final shrine = _Dig(
    RoomDesign(
      name: '$name: Shrine',
      width: 14,
      depth: 14,
      height: 3.6,
      floor: 'dgRuinFlags',
      walls: 'dgRuinCourses',
      ceiling: 'dgRuinCourses',
      openings: [arch('court', RoomWall.right, 5)],
      decks: const [
        RoomDeck(
          id: 'dais',
          x: 0,
          z: 3,
          width: 5,
          depth: 8,
          height: 1.0,
          solid: true,
          stairs: [
            RoomStair(id: 'steps', side: RoomWall.right, at: 6, width: 2),
          ],
        ),
      ],
    ),
  );
  shrine.item('Teal Coffer', 2, 6, 1, level: 1);
  shrine.put('dgPillar', 9, 1, 0);
  shrine.put('dgPillar', 9, 11, 0);
  shrine.put('dgRubble', 10, 5, 1);
  // (By the wall, clear of the rubble and of the ways round it.)
  shrine.mark(MarkKind.chest, 12, 10, facing: 270);
  shrine.mark(MarkKind.npc, 2, 9, facing: 90);

  // Level 2: the crypt stair's ledge is level 1's floor (3 m up), along
  // its front, under the court's far wall.
  final stair = _Dig(
    RoomDesign(
      name: '$name: Crypt Stair',
      width: 14,
      depth: 18,
      height: 5.6,
      floor: 'dgRuinFlags',
      walls: 'dgRuinBlocks',
      ceiling: 'dgRuinBlocks',
      openings: [arch('crypt', RoomWall.left, 2)],
      decks: const [
        RoomDeck(
          id: 'ledge',
          x: 0,
          z: 14,
          width: 14,
          depth: 4,
          height: 3.0,
          solid: true,
          stairs: [
            RoomStair(id: 'flight', side: RoomWall.back, at: 6, width: 3),
          ],
        ),
      ],
    ),
  );
  stair.put('dgFallenBlocks', 10, 1, 0);
  stair.put('dgRubble', 1, 8, 1);
  stair.mark(MarkKind.npc, 4, 5, facing: 90);

  final crypt = _Dig(
    RoomDesign(
      name: '$name: Crypt',
      width: 22,
      depth: 16,
      height: 3.6,
      floor: 'dgRuinFlags',
      walls: 'dgRuinCourses',
      ceiling: 'dgRuinCourses',
      openings: [
        arch('stair', RoomWall.right, 6),
        const RoomOpening(
          id: 'vault',
          kind: OpeningKind.door,
          wall: RoomWall.back,
          at: 10,
          style: 'plank',
          locked: true,
        ),
      ],
    ),
  );
  for (final (x, z) in const [(5, 4), (5, 11), (16, 11)]) {
    crypt.put('dgPillar', x, z, 0);
  }
  crypt.put('dgPillarBroken', 16, 4, 0);
  crypt.put('dgRubble', 1, 12, 0);
  crypt.put('dgFallenBlocks', 10, 12, 0);
  final lever = crypt.put('lgLever', 14, 1, 0);
  crypt.unlocks(lever, 'vault');
  crypt.mark(MarkKind.npc, 8, 8, facing: 90);
  crypt.mark(MarkKind.npc, 13, 8, facing: 270);
  crypt.mark(MarkKind.chest, 2, 2, facing: 90);

  final vault = _Dig(
    RoomDesign(
      name: '$name: Vault',
      width: 12,
      depth: 10,
      height: 3.2,
      floor: 'dgRuinMoss',
      walls: 'dgRuinRose',
      ceiling: 'dgRuinRose',
      openings: [
        const RoomOpening(
          id: 'crypt',
          kind: OpeningKind.door,
          wall: RoomWall.front,
          at: 5,
          style: 'plank',
          swingIn: false,
        ),
      ],
    ),
  );
  vault.item('Pirate Chest', 5, 2, 0);
  vault.item('Driftwood Chest', 1, 4, 1);
  vault.put('dgRubble', 8, 6, 0);
  vault.mark(MarkKind.npc, 5, 5, facing: 180);

  final rGate = _at('gate', 1, 'entrance', gate.d, (0, 0));
  final rCourt = _at(
    'court',
    1,
    'chamber',
    court.d,
    _beside(rGate, gate.d.opening('court')!, court.d, court.d.opening('gate')!),
  );
  final rShrine = _at(
    'shrine',
    1,
    'side',
    shrine.d,
    _beside(
      rCourt,
      court.d.opening('shrine')!,
      shrine.d,
      shrine.d.opening('court')!,
    ),
  );
  final down = court.d.opening('down')!;
  final rStair = _at('stair', 2, 'descent', stair.d, (
    rCourt.x + down.at - 6,
    rCourt.z - stair.d.depth,
  ));
  final rCrypt = _at(
    'crypt',
    2,
    'chamber',
    crypt.d,
    _beside(
      rStair,
      stair.d.opening('crypt')!,
      crypt.d,
      crypt.d.opening('stair')!,
    ),
  );
  final rVault = _at(
    'vault',
    2,
    'hoard',
    vault.d,
    _beside(
      rCrypt,
      crypt.d.opening('vault')!,
      vault.d,
      vault.d.opening('crypt')!,
    ),
  );
  return _finish(
    name: name,
    kind: 'ruin',
    seed: seed,
    down: true,
    rooms: [
      (rGate, gate),
      (rCourt, court),
      (rShrine, shrine),
      (rStair, stair),
      (rCrypt, crypt),
      (rVault, vault),
    ],
    links: const [
      BuildingLink(BuildingEnd('gate', 'court'), BuildingEnd('court', 'gate')),
      BuildingLink(
        BuildingEnd('court', 'shrine'),
        BuildingEnd('shrine', 'court'),
      ),
      BuildingLink(
        BuildingEnd('stair', 'ledge'),
        BuildingEnd('court', 'down'),
        kind: 'stairs',
      ),
      BuildingLink(
        BuildingEnd('stair', 'crypt'),
        BuildingEnd('crypt', 'stair'),
      ),
      BuildingLink(
        BuildingEnd('crypt', 'vault'),
        BuildingEnd('vault', 'crypt'),
      ),
    ],
    outside: const [BuildingEnd('gate', 'outside')],
  );
}

// ---------------------------------------------------------------- sewer

/// RoomOpening for a steel door [id] on [wall] at [at].
RoomOpening _steel(
  String id,
  RoomWall wall,
  int at, {
  bool locked = false,
  bool swingIn = true,
}) => RoomOpening(
  id: id,
  kind: OpeningKind.door,
  wall: wall,
  at: at,
  style: 'steel',
  locked: locked,
  swingIn: swingIn,
);

/// Old Drain: a tiled entry (a steel door in from the street) onto the
/// main tunnel, a raised walkway on each side of the channel, and
/// the pump room; from the tunnel an archway comes out on a ledge over
/// the overflow, down to level 2: the cistern (a raised island in the
/// middle; a lever unlocks the lair's steel door) and the lair. Levels
/// count downward.
RoomBuilding _sewer(int seed) {
  const name = 'Old Drain';
  // Level 1.
  final entry = _Dig(
    RoomDesign(
      name: '$name: Entry',
      width: 12,
      depth: 12,
      height: 3.4,
      floor: 'dgSewerGrime',
      walls: 'dgSewerTileGrimy',
      ceiling: 'dgSewerGrime',
      vaulted: true,
      openings: [
        _steel('outside', RoomWall.front, 5),
        _way('tunnel', RoomWall.right, 4),
      ],
    ),
  );
  entry.put('dgPipes', 1, 0, 0);
  entry.put('dgValve', 6, 0, 0);
  entry.put('dgValve', 0, 8, 1);
  entry.put('dgGrate', 5, 5, 0);
  entry.put('dgRubble', 1, 9, 0);
  entry.put('dgSewage', 4, 8, 0);
  entry.mark(MarkKind.npc, 8, 3, facing: 90);

  // (The channel down the middle, a walkway either side behind a low
  // kerb; a dry landing at each end where the ways in and out are.)
  const walk = 'dgRuinCourses';
  final tunnel = _Dig(
    RoomDesign(
      name: '$name: Main Tunnel',
      width: 36,
      depth: 12,
      height: 4.8,
      floor: 'dgSewerGrime',
      walls: 'dgSewerBrick',
      ceiling: 'dgSewerBrick',
      vaulted: true,
      openings: [
        _way('entry', RoomWall.left, 4),
        _steel('pump', RoomWall.right, 5),
        _way('down', RoomWall.front, 31, style: 'archway'),
      ],
      decks: const [
        RoomDeck(
          id: 'walkway',
          x: 5,
          z: 0,
          width: 24,
          depth: 4,
          height: 1.0,
          solid: true,
          finish: walk,
          lip: 0.25,
          stairs: [
            RoomStair(id: 'steps', side: RoomWall.left, at: 1, width: 2),
            RoomStair(id: 'steps3', side: RoomWall.right, at: 1, width: 2),
          ],
        ),
        RoomDeck(
          id: 'south',
          x: 5,
          z: 8,
          width: 24,
          depth: 4,
          height: 1.0,
          solid: true,
          finish: walk,
          lip: 0.25,
          stairs: [
            RoomStair(id: 'steps2', side: RoomWall.left, at: 9, width: 2),
            RoomStair(id: 'steps4', side: RoomWall.right, at: 9, width: 2),
          ],
        ),
      ],
    ),
  );
  for (final x in const [5, 13, 21]) {
    tunnel.put('dgChannel', x, 4, 0);
  }
  tunnel.put('dgGrate', 10, 1, 0, level: 1);
  tunnel.put('dgRubble', 20, 1, 0, level: 1);
  tunnel.put('dgGrate', 24, 9, 0, level: 1);
  tunnel.put('dgSewage', 12, 8, 0, level: 1);
  tunnel.put('dgPipes', 0, 7, 1);
  tunnel.put('dgValve', 0, 1, 1);
  tunnel.put('dgPipes', 30, 0, 0);
  tunnel.put('dgValve', 35, 9, 3);
  tunnel.mark(MarkKind.npc, 16, 2, facing: 90);
  tunnel.mark(MarkKind.npc, 26, 10, facing: 270);

  final pump = _Dig(
    RoomDesign(
      name: '$name: Pump Room',
      width: 14,
      depth: 12,
      height: 3.4,
      floor: 'dgSewerGrime',
      walls: 'dgSewerTileGrimy',
      ceiling: 'dgSewerGrime',
      vaulted: true,
      openings: [_steel('tunnel', RoomWall.left, 4, swingIn: false)],
    ),
  );
  pump.put('dgPipes', 1, 0, 0);
  pump.put('dgPanel', 6, 0, 0);
  pump.put('dgPipes', 9, 0, 0);
  pump.put('dgValve', 13, 3, 3);
  pump.put('dgValve', 13, 6, 3);
  pump.put('dgPress', 9, 7, 0);
  pump.put('dgGrate', 5, 6, 0);
  pump.item('Putty Drum', 1, 10, 0);
  pump.item('Supply Crate', 3, 10, 0);
  pump.mark(MarkKind.chest, 7, 10, facing: 0);
  pump.mark(MarkKind.npc, 6, 3, facing: 0);

  // Level 2: the overflow's ledge is level 1's floor (3 m up).
  final overflow = _Dig(
    RoomDesign(
      name: '$name: Overflow',
      width: 14,
      depth: 18,
      height: 5.6,
      floor: 'dgSewerGrime',
      walls: 'dgSewerBrick',
      ceiling: 'dgSewerBrick',
      openings: [_way('cistern', RoomWall.left, 12, style: 'archway')],
      decks: const [
        RoomDeck(
          id: 'ledge',
          x: 0,
          z: 0,
          width: 14,
          depth: 4,
          height: 3.0,
          solid: true,
          finish: walk,
          stairs: [
            RoomStair(id: 'flight', side: RoomWall.front, at: 6, width: 3),
          ],
        ),
      ],
    ),
  );
  overflow.put('dgSewage', 3, 13, 0);
  overflow.put('dgRubble', 10, 15, 0);
  overflow.put('dgPipes', 13, 8, 3);
  overflow.put('dgGrate', 10, 10, 0);
  overflow.mark(MarkKind.npc, 4, 11, facing: 90);

  final cistern = _Dig(
    RoomDesign(
      name: '$name: Cistern',
      width: 24,
      depth: 20,
      height: 4.6,
      floor: 'dgSewerGrime',
      walls: 'dgSewerBrick',
      ceiling: 'dgSewerBrick',
      vaulted: true,
      openings: [
        _way('overflow', RoomWall.right, 8, style: 'archway'),
        _steel('lair', RoomWall.back, 4, locked: true),
      ],
      decks: const [
        RoomDeck(
          id: 'island',
          x: 8,
          z: 6,
          width: 8,
          depth: 8,
          height: 1.0,
          solid: true,
          finish: walk,
          lip: 0.25,
          stairs: [
            RoomStair(id: 'steps', side: RoomWall.front, at: 11, width: 2),
          ],
        ),
      ],
    ),
  );
  final lever = cistern.put('lgLever', 1, 1, 0);
  cistern.unlocks(lever, 'lair');
  // (Round the island: standing water.)
  cistern.put('dgSewage', 1, 14, 0);
  cistern.put('dgSewage', 15, 15, 0);
  cistern.put('dgSewage', 3, 5, 1);
  cistern.put('dgSewage', 18, 4, 1);
  cistern.put('dgRubble', 20, 17, 0);
  cistern.put('dgRubble', 9, 8, 0, level: 1);
  cistern.put('dgPipes', 8, 0, 0);
  cistern.put('dgValve', 14, 0, 0);
  cistern.put('dgPipes', 23, 13, 3);
  cistern.mark(MarkKind.chest, 13, 9, facing: 0);
  cistern.mark(MarkKind.npc, 5, 16, facing: 45);
  cistern.mark(MarkKind.npc, 19, 4, facing: 225);

  final lair = _Dig(
    RoomDesign(
      name: '$name: Lair',
      width: 14,
      depth: 12,
      height: 3.4,
      floor: 'dgSewerGrime',
      walls: 'dgSewerBrick',
      ceiling: 'dgSewerGrime',
      vaulted: true,
      openings: [_steel('cistern', RoomWall.front, 4, swingIn: false)],
    ),
  );
  lair.item('Pirate Chest', 5, 2, 0);
  lair.item('Putty Drum', 10, 1, 0);
  lair.item('Supply Crate', 1, 2, 0);
  lair.put('dgPipes', 3, 0, 0);
  lair.put('dgGrate', 8, 7, 0);
  lair.put('dgRubble', 10, 9, 0);
  lair.put('dgFallenBlocks', 1, 8, 0);
  lair.mark(MarkKind.npc, 7, 7, facing: 180);

  final rEntry = _at('entry', 1, 'entrance', entry.d, (0, 0));
  final rTunnel = _at(
    'tunnel',
    1,
    'chamber',
    tunnel.d,
    _beside(
      rEntry,
      entry.d.opening('tunnel')!,
      tunnel.d,
      tunnel.d.opening('entry')!,
    ),
  );
  final rPump = _at(
    'pump',
    1,
    'side',
    pump.d,
    _beside(
      rTunnel,
      tunnel.d.opening('pump')!,
      pump.d,
      pump.d.opening('tunnel')!,
    ),
  );
  final down = tunnel.d.opening('down')!;
  final rOverflow = _at('overflow', 2, 'descent', overflow.d, (
    rTunnel.x + down.at - 6,
    rTunnel.z + tunnel.d.depth,
  ));
  final rCistern = _at(
    'cistern',
    2,
    'chamber',
    cistern.d,
    _beside(
      rOverflow,
      overflow.d.opening('cistern')!,
      cistern.d,
      cistern.d.opening('overflow')!,
    ),
  );
  final rLair = _at(
    'lair',
    2,
    'hoard',
    lair.d,
    _beside(
      rCistern,
      cistern.d.opening('lair')!,
      lair.d,
      lair.d.opening('cistern')!,
    ),
  );
  return _finish(
    name: name,
    kind: 'sewer',
    seed: seed,
    down: true,
    rooms: [
      (rEntry, entry),
      (rTunnel, tunnel),
      (rPump, pump),
      (rOverflow, overflow),
      (rCistern, cistern),
      (rLair, lair),
    ],
    links: const [
      BuildingLink(
        BuildingEnd('entry', 'tunnel'),
        BuildingEnd('tunnel', 'entry'),
      ),
      BuildingLink(
        BuildingEnd('tunnel', 'pump'),
        BuildingEnd('pump', 'tunnel'),
      ),
      BuildingLink(
        BuildingEnd('overflow', 'ledge'),
        BuildingEnd('tunnel', 'down'),
        kind: 'stairs',
      ),
      BuildingLink(
        BuildingEnd('overflow', 'cistern'),
        BuildingEnd('cistern', 'overflow'),
      ),
      BuildingLink(
        BuildingEnd('cistern', 'lair'),
        BuildingEnd('lair', 'cistern'),
      ),
    ],
    outside: const [BuildingEnd('entry', 'outside')],
  );
}

// -------------------------------------------------------------- factory

/// Rust Works: a loading dock (in from outside through a roll-up
/// shutter) onto the production hall, its presses, conveyors and steel
/// columns under a mezzanine along the back; a storeroom off the hall,
/// locked, opened by a switch on the hall's wall. From the mezzanine a
/// door up to level 2: the control room and the foreman's office over
/// the hall. Levels count upward (level 1 the ground).
RoomBuilding _factory(int seed) {
  const name = 'Rust Works';
  // Level 1.
  final dock = _Dig(
    RoomDesign(
      name: '$name: Loading Dock',
      width: 16,
      depth: 12,
      height: 4.4,
      floor: 'dgFactoryConcrete',
      walls: 'dgFactoryRust',
      ceiling: 'dgFactoryConcrete',
      openings: [
        const RoomOpening(
          id: 'outside',
          kind: OpeningKind.door,
          wall: RoomWall.back,
          at: 4,
          width: 6,
          style: 'shutter',
        ),
        _way('hall', RoomWall.right, 4),
      ],
    ),
  );
  // (In through the shutter: a conveyor running in, pallets waiting,
  // drums along the wall.)
  dock.put('dgConveyor', 6, 3, 1);
  dock.put('dgPallet', 1, 3, 0);
  dock.put('dgPallet', 1, 6, 0);
  dock.put('dgPallet', 1, 9, 0);
  dock.put('dgPallet', 4, 9, 0);
  dock.put('dgPallet', 10, 8, 0);
  dock.item('Putty Drum', 12, 1, 0);
  dock.item('Putty Drum', 14, 1, 0);
  dock.item('Supply Crate', 14, 10, 0);
  dock.put('crate', 12, 10, 0);
  dock.put('dgPanel', 0, 0, 1);
  dock.put('dgGirder', 12, 6, 0);
  dock.mark(MarkKind.npc, 11, 6, facing: 90);

  final hall = _Dig(
    RoomDesign(
      name: '$name: Production Hall',
      width: 28,
      depth: 18,
      height: 5.6,
      floor: 'dgFactoryCracked',
      walls: 'dgFactoryTeal',
      ceiling: 'dgFactoryConcrete',
      openings: [
        _way('dock', RoomWall.left, 8),
        _steel('store', RoomWall.right, 9, locked: true),
        const RoomOpening(
          id: 'win1',
          kind: OpeningKind.window,
          wall: RoomWall.front,
          at: 4,
          width: 4,
          style: 'factory',
        ),
        const RoomOpening(
          id: 'win2',
          kind: OpeningKind.window,
          wall: RoomWall.front,
          at: 18,
          width: 4,
          style: 'factory',
        ),
      ],
      decks: const [
        // (The mezzanine: steel on columns, up 3 m, along the back.)
        RoomDeck(
          id: 'mezz',
          x: 0,
          z: 0,
          width: 28,
          depth: 4,
          height: 3.0,
          stairs: [
            RoomStair(id: 'flight', side: RoomWall.front, at: 22, width: 3),
          ],
        ),
      ],
    ),
  );
  hall.put('dgConveyor', 4, 9, 0);
  hall.put('dgConveyor', 12, 9, 0);
  hall.put('dgPress', 2, 13, 0);
  hall.put('dgPress', 8, 13, 0);
  for (final x in const [20, 26]) {
    hall.put('dgGirder', x, 12, 0);
  }
  hall.put('dgPallet', 22, 14, 0);
  final lever = hall.put('lgLever', 27, 6, 3);
  hall.unlocks(lever, 'store');
  hall.mark(MarkKind.npc, 10, 7, facing: 180);
  hall.mark(MarkKind.npc, 18, 15, facing: 270);
  hall.mark(MarkKind.npc, 8, 2, facing: 0);

  final store = _Dig(
    RoomDesign(
      name: '$name: Storeroom',
      width: 12,
      depth: 10,
      height: 3.6,
      floor: 'dgTreadPlate',
      walls: 'dgFactoryRust',
      ceiling: 'dgFactoryConcrete',
      openings: [_steel('hall', RoomWall.left, 4, swingIn: false)],
    ),
  );
  // (Stock in rows: pallets, drums and crates, an aisle down the middle.)
  for (final x in const [4, 7]) {
    store.put('dgPallet', x, 1, 0);
    store.put('dgPallet', x, 7, 0);
  }
  store.item('Putty Drum', 10, 1, 0);
  store.item('Putty Drum', 10, 3, 0);
  store.item('Oak Barrel', 10, 5, 0);
  store.item('Supply Crate', 10, 7, 0);
  store.item('Supply Crate', 1, 8, 0);
  store.put('crate', 4, 4, 0);
  store.mark(MarkKind.chest, 3, 1, facing: 0);

  // Level 2: over the hall's back, its door onto the mezzanine.
  final control = _Dig(
    RoomDesign(
      name: '$name: Control Room',
      width: 14,
      depth: 10,
      height: 3.2,
      floor: 'dgTreadPlate',
      walls: 'dgFactoryTeal',
      ceiling: 'dgFactoryConcrete',
      openings: [
        _steel('down', RoomWall.front, 6),
        _steel('office', RoomWall.right, 4),
        const RoomOpening(
          id: 'view',
          kind: OpeningKind.window,
          wall: RoomWall.front,
          at: 1,
          width: 4,
          style: 'factory',
        ),
      ],
    ),
  );
  control.put('dgPanel', 1, 0, 0);
  control.put('dgPanel', 4, 0, 0);
  control.put('dgPanel', 7, 0, 0);
  control.put('dgPipes', 9, 0, 0);
  control.put('apFiler', 0, 7, 1);
  control.put('desk', 9, 6, 0);
  control.put('apOfficeChair', 10, 5, 2);
  control.mark(MarkKind.npc, 6, 4, facing: 180);

  final office = _Dig(
    RoomDesign(
      name: "$name: Foreman's Office",
      width: 10,
      depth: 10,
      height: 3.2,
      floor: 'dgFactoryConcrete',
      walls: 'dgFactoryRust',
      ceiling: 'dgFactoryConcrete',
      openings: [_steel('control', RoomWall.left, 4, swingIn: false)],
    ),
  );
  office.put('grWorkbench', 4, 0, 0);
  office.put('apFiler', 0, 7, 1);
  office.put('desk', 6, 4, 0);
  office.item('Supply Crate', 7, 7, 0);
  office.put('dgValve', 9, 7, 3);
  office.mark(MarkKind.chest, 5, 6, facing: 0);
  office.mark(MarkKind.npc, 3, 5, facing: 90);

  final rDock = _at('dock', 1, 'entrance', dock.d, (0, 0));
  final rHall = _at(
    'hall',
    1,
    'chamber',
    hall.d,
    _beside(rDock, dock.d.opening('hall')!, hall.d, hall.d.opening('dock')!),
  );
  final rStore = _at(
    'store',
    1,
    'hoard',
    store.d,
    _beside(rHall, hall.d.opening('store')!, store.d, store.d.opening('hall')!),
  );
  // (Level 2's control room stands over the hall's back, its door on
  // the mezzanine.)
  final rControl = _at('control', 2, 'ascent', control.d, (
    rHall.x + 8,
    rHall.z - control.d.depth,
  ));
  final rOffice = _at(
    'office',
    2,
    'side',
    office.d,
    _beside(
      rControl,
      control.d.opening('office')!,
      office.d,
      office.d.opening('control')!,
    ),
  );
  return _finish(
    name: name,
    kind: 'factory',
    seed: seed,
    down: false,
    rooms: [
      (rDock, dock),
      (rHall, hall),
      (rStore, store),
      (rControl, control),
      (rOffice, office),
    ],
    links: const [
      BuildingLink(BuildingEnd('dock', 'hall'), BuildingEnd('hall', 'dock')),
      BuildingLink(BuildingEnd('hall', 'store'), BuildingEnd('store', 'hall')),
      BuildingLink(
        BuildingEnd('hall', 'mezz'),
        BuildingEnd('control', 'down'),
        kind: 'stairs',
      ),
      BuildingLink(
        BuildingEnd('control', 'office'),
        BuildingEnd('office', 'control'),
      ),
    ],
    outside: const [BuildingEnd('dock', 'outside')],
  );
}
