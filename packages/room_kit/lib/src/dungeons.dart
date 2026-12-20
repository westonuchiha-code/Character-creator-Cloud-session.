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
import 'design.dart';
import 'logic.dart';
import 'room_items.dart' show itemTypeFor;
import 'rules.dart';
import 'walk.dart';

/// The dungeon kinds, in the order they were made.
const dungeonKinds = ['cave', 'ruin'];

/// Every dungeon kind's sample, made from its seed.
final List<RoomBuilding> dungeonBuildings = [
  for (final k in dungeonKinds) generateDungeon(k),
];

/// The sample dungeon of [kind] (one of [dungeonKinds]).
RoomBuilding dungeonOf(String kind) =>
    dungeonBuildings.firstWhere((b) => b.dungeon == kind);

/// Makes the dungeon of [kind] from [seed] (null: the kind's own).
RoomBuilding generateDungeon(String kind, {int? seed}) => switch (kind) {
  'cave' => _cave(seed ?? 1987),
  'ruin' => _ruin(seed ?? 1998),
  _ => throw ArgumentError.value(kind, 'kind', 'not a dungeon kind'),
};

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
  shrine.mark(MarkKind.chest, 10, 7, facing: 270);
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
