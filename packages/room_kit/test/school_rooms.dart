// Rooms with all of it together: tall windows throwing light, doors and
// windows over decks, dressed columns, arches and rails, dressed walls
// and the lamps' own light, in a walled yard under the sky and in a tall
// hall, with pits, a pool and decks one above the other.
import 'package:room_kit/room_kit.dart';

RoomOpening schoolOpening(
  String id,
  String style,
  RoomWall wall,
  int at, {
  int level = 0,
  int? width,
  double? tall,
  double? sill,
  bool open = false,
  int? light,
}) => RoomOpening.of(id, openingStyle(style), wall, at).copyWith(
  level: level,
  width: width,
  tall: () => tall,
  sillAt: () => sill,
  open: open,
  light: () => light,
);

const _pits = [
  RoomPit(id: 'chasm', x: 11, z: 8, width: 6, depth: 6, deep: 5),
  RoomPit(
    id: 'pool',
    x: 19,
    z: 9,
    width: 4,
    depth: 5,
    deep: 1,
    liquid: PitLiquid.water,
    level: 0.3,
  ),
  RoomPit(id: 'dark', x: 11, z: 18, width: 6, depth: 6, bottomless: true),
];

/// A gallery along the back 4 m up on arches, one on its left 2 m up
/// with a flight from the one to the other, and a solid ledge.
List<RoomDeck> _decks({required bool dressed}) => [
  RoomDeck(
    id: 'high',
    x: 0,
    z: 0,
    width: 30,
    depth: 5,
    height: 4,
    columns: dressed ? 'round' : null,
    arches: dressed ? 'pointed' : null,
    rail: dressed ? 'banister' : null,
    stairs: const [
      RoomStair(id: 'over', side: RoomWall.front, at: 0, width: 3, base: 2),
    ],
  ),
  RoomDeck(
    id: 'low',
    x: 0,
    z: 5,
    width: 5,
    depth: 16,
    height: 2,
    rail: dressed ? 'iron' : null,
    columns: dressed ? 'pier' : null,
    stairs: const [
      RoomStair(id: 'floor', side: RoomWall.right, at: 16, width: 3),
    ],
  ),
  const RoomDeck(
    id: 'ledge',
    x: 24,
    z: 18,
    width: 6,
    depth: 6,
    height: 1,
    solid: true,
    lip: 0.2,
  ),
];

/// The yard ([yard]) or the hall.
RoomDesign schoolRoom({required bool yard, bool dressed = true}) {
  final light = yard ? null : 0xFFFFD890;
  var d = RoomDesign(
    name: yard ? 'School yard' : 'School hall',
    width: 30,
    depth: 28,
    height: yard ? 9 : 12,
    openSky: yard,
    floor: 'dgRuinFlags',
    walls: 'dgRuinCourses',
    pits: _pits,
    decks: _decks(dressed: dressed),
    trim: WallTrim(
      wall: RoomWall.right,
      wallFinish: 'dgRuinRose',
      band: 'dgSewerTile',
      skirting: dressed ? 'stone' : null,
      cornice: dressed ? 'blocks' : null,
      rail: dressed,
    ),
    lamps: RoomLamps(brightness: 1.5, reach: 1.4, daylight: yard ? 1 : 0.4),
    openings: [
      schoolOpening('gate', 'archway', RoomWall.front, 12),
      schoolOpening('under', 'archway', RoomWall.back, 9),
      schoolOpening(
        'upDoor',
        'plank',
        RoomWall.back,
        10,
        level: 1,
        open: dressed,
      ),
      schoolOpening(
        'upWindow',
        'tallColoured',
        RoomWall.back,
        16,
        level: 1,
        width: 5,
        tall: 3.4,
        sill: 0.8,
        light: light,
      ),
      schoolOpening(
        'tall',
        'tallPointed',
        RoomWall.right,
        9,
        width: 4,
        tall: 6,
        sill: 1.2,
        light: light,
      ),
      schoolOpening(
        'round',
        'tallRound',
        RoomWall.front,
        20,
        width: 5,
        sill: 3,
        light: light,
      ),
      schoolOpening(
        'plainTall',
        'tallLeaded',
        RoomWall.left,
        22,
        width: 4,
        tall: 5,
        sill: 1,
        light: light,
      ),
    ],
  );
  d = repairRoom(yard ? withTimeOfDay(d, DayTime.day) : d);
  for (final (t, x, z, turn, level) in const [
    ('dwTorch', 8, 0, 0, 1),
    ('dwTorch', 13, 0, 0, 1),
    ('dwTorch', 14, 0, 0, 0),
    ('dwTorch', 0, 12, 1, 1),
    ('dwTorch', 10, 27, 2, 0),
    ('dwTorch', 17, 27, 2, 0),
    ('dwBrazier', 20, 16, 0, 0),
  ]) {
    final (next, why) = placeObject(d, t, x, z, turn, level: level);
    if (next == null) throw StateError('$t at $x, $z: $why');
    d = next;
  }
  return d;
}
