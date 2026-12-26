/// Ready-made rooms from the owner's JRPG pictures (2026-12-26), each
/// with its marked spots (where the player comes in, the way out, where
/// people stand): a bunker bar, an inn, a travel shop, a palace hall, a vehicle
/// workshop, a clinic and an underground lab; and, outdoors, a town
/// square, a railway yard, a market village, a graveyard, a roadside
/// camp, desert ruins and a windmill farm. They load with the other samples. The
/// places are the pictures'; every design is our own.
library;

import 'catalogue.dart';
import 'colourways.dart';
import 'design.dart';
import 'rules.dart';

/// One thing to place: its type, cell, turn, and optionally its flags
/// ([state]) and colourway ([cw]).
class _Put {
  const _Put(this.type, this.x, this.z, this.turn, {this.state, this.cw});
  final String type;
  final int x, z, turn;
  final Map<String, Object?>? state;
  final String? cw;
}

/// [d] with each of [items] placed in turn (a showcase room that does
/// not fit, or names a colourway its type lacks, is a mistake: it
/// throws).
RoomDesign _room(RoomDesign d, List<_Put> items) {
  for (final p in items) {
    final (next, problem) = placeObject(
      d,
      p.type,
      p.x,
      p.z,
      p.turn,
      state: p.state,
    );
    if (next == null) {
      throw StateError('${d.name}: ${p.type} at ${p.x}, ${p.z}: $problem');
    }
    d = next;
    if (p.cw case final cw?) {
      final t = roomObjectType(p.type)!;
      if (!colourwaysOf(t).any((w) => w.id == cw)) {
        throw StateError('${d.name}: ${p.type} has no colourway $cw');
      }
      final o = d.objects.last;
      d = d.copyWith(
        objects: [
          for (final x in d.objects)
            if (x.id == o.id) x.copyWith(colourway: () => cw) else x,
        ],
      );
    }
  }
  return d;
}

const _on = <String, Object?>{'on': true};

/// A bunker bar, 7 x 5.5 m: corrugated steel walls and a plate floor; the long
/// counter in front of two shelves of bottles along the back wall with
/// stools pulled up; drums, barrels and crates for tables all over the
/// floor, bottles huddled on every one and stools round them; a music
/// box glowing on the left wall, a notice board by the steel door on
/// the right. Marked: the way in, the barkeeper behind the counter and
/// two drinkers at the tables.
final RoomDesign bunkerBarRoom = _room(
  const RoomDesign(
    name: 'Bunker bar',
    width: 14,
    depth: 11,
    height: 2.8,
    floor: 'dgTreadPlate',
    walls: 'pkCorrugated',
    ceiling: 'pkCorrugated',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.right,
        at: 8,
        width: 2,
        style: 'steel',
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 2.6, 1.5, facing: 270),
      RoomMark(MarkKind.exit, 3.25, 1.5, facing: 90),
      RoomMark(MarkKind.npc, 0.5, -2.1, facing: 0),
      RoomMark(MarkKind.npc, -2.4, 0.4, facing: 90),
      RoomMark(MarkKind.npc, 0.2, 2.0, facing: 315),
    ],
  ),
  [
    // The back bar.
    const _Put('tvShelf', 3, 0, 0),
    const _Put('tvShelf', 7, 0, 0, cw: 'steel'),
    const _Put('tvCounter', 4, 2, 0),
    const _Put('tvBottles', 5, 2, 0),
    const _Put('tvBottles', 8, 3, 2, cw: 'gold'),
    const _Put('tvStool', 4, 4, 0),
    const _Put('tvStool', 6, 4, 0, cw: 'mustard'),
    const _Put('tvStool', 7, 4, 0),
    const _Put('tvStool', 9, 4, 0, cw: 'teal'),
    const _Put('wcDrum', 11, 0, 0),
    const _Put('tkCrate', 0, 0, 0),
    // The left: the music box, a barrel and a drum to drink at.
    const _Put('tvMusicBox', 0, 3, 1, state: _on),
    const _Put('vgBarrel', 2, 5, 0),
    const _Put('tvBottles', 2, 5, 0),
    const _Put('tvStool', 1, 7, 0, cw: 'grape'),
    const _Put('tvStool', 4, 6, 0),
    const _Put('wcDrumTable', 1, 8, 0),
    const _Put('tvBottles', 1, 9, 1, cw: 'red'),
    const _Put('tvStool', 3, 9, 0, cw: 'mustard'),
    // The middle and the right: crates and a drum.
    const _Put('wcCrateTable', 6, 7, 0),
    const _Put('tvBottles', 7, 7, 3, cw: 'blue'),
    const _Put('tvStool', 6, 9, 0, cw: 'teal'),
    const _Put('tvStool', 8, 9, 0),
    const _Put('tvStool', 5, 7, 0, cw: 'black'),
    const _Put('wcDrumTable', 10, 6, 0),
    const _Put('tvBottles', 10, 6, 0, cw: 'lime'),
    const _Put('tvStool', 12, 6, 0, cw: 'grape'),
    const _Put('tvStool', 10, 5, 0),
    const _Put('vgBarrel', 10, 9, 0, cw: 'tar'),
    const _Put('tvBottles', 10, 9, 0),
    const _Put('vgNotice', 13, 2, 3),
    // Lamps, and what a night leaves.
    const _Put('skPendant', 5, 3, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 8, 3, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 2, 6, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 10, 7, 0, state: _on, cw: 'mallTeal'),
    const _Put('dc_spill', 8, 6, 0),
    const _Put('dc_splat', 3, 7, 0),
  ],
);

/// An inn, 8 x 6 m: boarded walls and floor; two beds against the back
/// wall with a bedside table and a lamp between them, a round table
/// under a cloth with chairs and a glass-front cabinet on the right; in
/// front, two quilted sofas facing over a glass table on a rug with an
/// armchair at its end, a folding screen, the keeper's desk by the
/// door, plants in the corners. Marked: the way in, the keeper at the
/// desk, a guest on a sofa and a place for a chest.
final RoomDesign innRoom = _room(
  const RoomDesign(
    name: 'Inn',
    width: 16,
    depth: 12,
    height: 2.8,
    floor: 'phBoardFloor',
    walls: 'phBoardPanels',
    ceiling: 'phBoardCeiling',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 9,
        width: 2,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.left,
        at: 2,
        width: 2,
      ),
      RoomOpening(
        id: 'window2',
        kind: OpeningKind.window,
        wall: RoomWall.left,
        at: 7,
        width: 2,
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0.9, 2.2, facing: 180),
      RoomMark(MarkKind.exit, 0.9, 2.75, facing: 0),
      RoomMark(MarkKind.npc, 3.4, 1.9, facing: 270),
      RoomMark(MarkKind.npc, -1.6, 0.9, facing: 0),
      RoomMark(MarkKind.chest, -3.6, -0.2, facing: 90),
    ],
  ),
  [
    const _Put('rug', 3, 7, 0),
    // The beds.
    const _Put('inBed', 1, 0, 0),
    const _Put('inBedside', 3, 0, 0),
    const _Put('tableLamp', 3, 0, 0, state: _on),
    const _Put('inBedside', 4, 0, 0),
    const _Put('books', 4, 0, 0),
    const _Put('inBed', 5, 0, 0, cw: 'sky'),
    const _Put('inScreen', 7, 2, 1, cw: 'peach'),
    // The table and the cabinet.
    const _Put('inClothTable', 10, 1, 0),
    const _Put('bkBasket', 10, 1, 0),
    const _Put('ktWoodChair', 9, 3, 2),
    const _Put('ktWoodChair', 12, 2, 3),
    const _Put('ktWoodChair', 10, 0, 0),
    const _Put('inGlassCabinet', 15, 1, 3),
    const _Put('plant', 15, 0, 0),
    // The lounge.
    const _Put('inSofa', 3, 5, 0),
    const _Put('hmCoffeeGlass', 3, 8, 0),
    const _Put('inSofa', 3, 10, 2, cw: 'teal'),
    const _Put('armchair', 7, 7, 3),
    const _Put('floorLamp', 2, 7, 0, state: _on),
    const _Put('plant', 0, 11, 0),
    const _Put('skPlant', 0, 5, 0),
    // The keeper's desk.
    const _Put('counter', 13, 7, 3),
    const _Put('books', 13, 8, 0),
    const _Put('apOfficeChair', 15, 8, 3),
    const _Put('hlUrn', 15, 11, 0, cw: 'jade'),
    const _Put('crate', 12, 11, 0),
    const _Put('skPendant', 4, 3, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 11, 4, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 8, 9, 0, state: _on, cw: 'mallTeal'),
  ],
);

/// A travel shop, 8 x 7 m: flagstones and teal walls; the round
/// counter round its painted pillar in the middle of the floor, books
/// and a box of sweets on it; bookshelves all down the right wall, a
/// crystal ball glowing before them; crates of fruit and a barrel down
/// the left; map boards and a hanging sign along the back; rugs, a
/// rope across the way to the back room, urns in the corners. Marked:
/// the way in, the keeper at the counter, a reader at the shelves and
/// a place for a chest.
final RoomDesign travelShopRoom = _room(
  const RoomDesign(
    name: 'Travel shop',
    width: 16,
    depth: 14,
    height: 3.2,
    floor: 'dgRuinFlags',
    walls: 'skaterTeal',
    ceiling: 'beams',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 7,
        width: 2,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.left,
        at: 9,
        width: 2,
        style: 'round',
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0, 2.7, facing: 180),
      RoomMark(MarkKind.exit, 0, 3.25, facing: 0),
      RoomMark(MarkKind.npc, -0.4, 1.9, facing: 0),
      RoomMark(MarkKind.npc, 2.8, -1.4, facing: 90),
      RoomMark(MarkKind.chest, -3.2, 2.6, facing: 90),
    ],
  ),
  [
    const _Put('rug', 6, 10, 0),
    const _Put('skRug', 11, 5, 0),
    const _Put('avRoundCounter', 5, 3, 0),
    const _Put('books', 7, 8, 0),
    const _Put('cnDisplay', 9, 8, 0),
    const _Put('books', 5, 5, 1),
    // The back wall.
    const _Put('hlUrn', 0, 0, 0),
    const _Put('hlMapBoard', 1, 0, 0),
    const _Put('vgHangSign', 6, 0, 0),
    const _Put('hlMapBoard', 10, 0, 0, cw: 'sunset'),
    const _Put('hlUrn', 14, 0, 0, cw: 'ruby'),
    // The left: fruit and a barrel.
    const _Put('hlFruitCrate', 0, 2, 1),
    const _Put('hlFruitCrate', 0, 4, 1, cw: 'citrus'),
    const _Put('hlFruitCrate', 2, 3, 0, cw: 'berry'),
    const _Put('vgBarrel', 0, 6, 0, cw: 'sea'),
    const _Put('hlFruitCrate', 0, 11, 1, cw: 'melon'),
    const _Put('plant', 0, 13, 0),
    // The right: books to the ceiling, the ball, the rope.
    const _Put('shelf', 15, 1, 3),
    const _Put('shelf', 15, 3, 3),
    const _Put('shelf', 15, 5, 3),
    const _Put('shelf', 15, 7, 3),
    const _Put('skBookcase', 15, 9, 3),
    const _Put('avCrystalBall', 13, 9, 0, state: _on),
    const _Put('acStanchions', 12, 2, 0),
    const _Put('avLantern', 12, 12, 0, state: _on),
    const _Put('crate', 14, 12, 0),
    const _Put('books', 14, 12, 0),
    const _Put('plant', 15, 13, 0),
    const _Put('skPendant', 3, 4, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 12, 4, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 4, 10, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 11, 10, 0, state: _on, cw: 'mallTeal'),
  ],
);

/// A palace hall, 8 x 12 m and 4 m tall: a black and white checker
/// floor, a carpet runner from the door to the throne between two rows
/// of stone pillars, braziers burning down both sides, banners on the
/// walls, urns and benches, and a flower gate glowing on the back
/// wall beside the throne: the way on. Marked: the way in, who sits the
/// throne and two guards, and the gate as a way out.
final RoomDesign palaceHallRoom = _room(
  const RoomDesign(
    name: 'Palace hall',
    width: 16,
    depth: 24,
    height: 4,
    floor: 'palaceChecker',
    walls: 'marble',
    ceiling: 'whitePlaster',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 7,
        width: 2,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.left,
        at: 8,
        width: 2,
      ),
      RoomOpening(
        id: 'window2',
        kind: OpeningKind.window,
        wall: RoomWall.left,
        at: 17,
        width: 2,
      ),
      RoomOpening(
        id: 'window3',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 12,
        width: 2,
      ),
      RoomOpening(
        id: 'window4',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 19,
        width: 2,
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0, 5.2, facing: 180),
      RoomMark(MarkKind.exit, 0, 5.75, facing: 0),
      RoomMark(MarkKind.exit, 2.25, -5.2, facing: 0),
      RoomMark(MarkKind.npc, 0, -4.6, facing: 0),
      RoomMark(MarkKind.npc, -1.6, -3.9, facing: 0),
      RoomMark(MarkKind.npc, 1.6, -3.9, facing: 0),
    ],
  ),
  [
    const _Put('hlRunner', 6, 0, 0),
    const _Put('hlRunner', 6, 8, 0),
    const _Put('hlRunner', 6, 16, 0),
    const _Put('hlThrone', 7, 1, 0),
    const _Put('hlUrn', 5, 1, 0, cw: 'ruby'),
    const _Put('hlUrn', 10, 1, 0, cw: 'ruby'),
    const _Put('avBanner', 3, 0, 0),
    const _Put('hlFlowerGate', 10, 0, 0),
    // The pillars and the fires between them.
    for (final z in [4, 9, 14, 19]) ...[
      _Put('dgPillar', 3, z, 0),
      _Put('dgPillar', 11, z, 0),
    ],
    for (final z in [7, 12, 17]) ...[
      _Put('avBrazier', 3, z, 0, state: _on),
      _Put('avBrazier', 11, z, 0, state: _on),
    ],
    // Along the walls.
    const _Put('tsBench', 0, 4, 1, cw: 'plum'),
    const _Put('tsBench', 0, 12, 1, cw: 'plum'),
    const _Put('tsBench', 15, 7, 3, cw: 'plum'),
    const _Put('tsBench', 15, 15, 3, cw: 'plum'),
    const _Put('tsPlanter', 0, 21, 1),
    const _Put('tsPlanter', 14, 20, 3),
    const _Put('hlUrn', 0, 0, 0, cw: 'white'),
    const _Put('hlUrn', 15, 0, 0, cw: 'white'),
    const _Put('hlUrn', 0, 10, 0, cw: 'violet'),
    const _Put('hlUrn', 15, 13, 0, cw: 'violet'),
    const _Put('plant', 5, 23, 0),
    const _Put('plant', 10, 23, 0),
  ],
);

/// A vehicle workshop, 19 x 23 m and 5 m tall: ten bays marked on the
/// concrete, five down each side of a wide walkway, each big enough for
/// a truck or a tank and left empty for a game's own vehicles, a blank
/// plate at each for its number; fuel pumps, a hoist, jacks, tyres and
/// drums by the roller door at the front; a bench, tool chests and
/// lockers along the back. Marked: the way in, a mechanic at the bench
/// and one on the walkway.
final RoomDesign workshopRoom = _room(
  const RoomDesign(
    name: 'Vehicle workshop',
    width: 38,
    depth: 46,
    height: 5,
    floor: 'phConcrete',
    walls: 'pkCorrugated',
    ceiling: 'pkCorrugated',
    openings: [
      RoomOpening(
        id: 'shutter1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 16,
        width: 6,
        style: 'shutter',
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0, 10.2, facing: 180),
      RoomMark(MarkKind.exit, 0, 11.25, facing: 0),
      RoomMark(MarkKind.npc, -4.5, -10.2, facing: 180),
      RoomMark(MarkKind.npc, 1.2, -2, facing: 270),
    ],
  ),
  [
    for (var i = 0; i < 5; i++) ...[
      _Put('wkBay', 1, 3 + i * 8, 1, cw: i.isEven ? null : 'aqua'),
      _Put('wkBay', 23, 3 + i * 8, 3, cw: i.isEven ? 'aqua' : null),
      _Put('wkBayPlate', 15, 3 + i * 8, 1, cw: i.isEven ? 'orange' : null),
      _Put('wkBayPlate', 22, 3 + i * 8, 3, cw: i.isEven ? null : 'orange'),
    ],
    // The back: the bench and the tools.
    const _Put('gtPegboard', 2, 0, 0),
    const _Put('grWorkbench', 7, 0, 0),
    const _Put('gtChest', 13, 0, 0),
    const _Put('gtToolBox', 17, 0, 0),
    const _Put('gtChest', 20, 0, 0),
    const _Put('grLockers', 25, 0, 0),
    const _Put('wcDrum', 30, 0, 0),
    const _Put('wcTyres', 33, 0, 0),
    const _Put('tkCrate', 35, 0, 0),
    // The front, each side of the roller door.
    const _Put('wcTyres', 1, 43, 0),
    const _Put('wcTyres', 3, 44, 0),
    const _Put('wkHoist', 6, 43, 0),
    const _Put('wkFuelPump', 11, 44, 2, state: _on),
    const _Put('wkFuelPump', 25, 44, 2, state: _on, cw: 'mint'),
    const _Put('wkJack', 28, 43, 0),
    const _Put('wcDrum', 31, 43, 0),
    const _Put('tkCrate', 34, 43, 0),
    const _Put('wkJack', 17, 20, 1, cw: 'teal'),
    // What gets left at a bay's wall end.
    const _Put('wcTyres', 1, 9, 0),
    const _Put('gtToolBox', 1, 19, 1),
    const _Put('wcDrum', 1, 25, 0),
    const _Put('wcTyres', 35, 17, 0),
    const _Put('wcDrum', 35, 33, 0),
    const _Put('gtToolBox', 36, 11, 3),
    const _Put('dc_spill', 19, 12, 0),
    const _Put('dc_splat', 17, 30, 0),
    for (var i = 0; i < 5; i++)
      _Put('skPendant', 18, 6 + i * 8, 0, state: _on, cw: 'mallTeal'),
  ],
);

/// A clinic, 6 x 5 m: two steel beds against the back wall with a
/// curtain drawn beside each and a stool at each, the medicine cabinets
/// and a sink, the doctor's desk and chair on the right with a filing
/// cabinet, chairs to wait on by the door. Marked: the way in, the
/// doctor at the desk and someone in a bed.
final RoomDesign clinicRoom = _room(
  const RoomDesign(
    name: 'Clinic',
    width: 12,
    depth: 10,
    height: 2.8,
    floor: 'pkLinoleum',
    walls: 'mint',
    ceiling: 'ceilingTiles',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 6,
        width: 2,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.left,
        at: 2,
        width: 2,
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0.5, 1.7, facing: 180),
      RoomMark(MarkKind.exit, 0.5, 2.25, facing: 0),
      RoomMark(MarkKind.npc, 1.9, 0.2, facing: 90),
      RoomMark(MarkKind.npc, -2.0, -1.4, facing: 0),
    ],
  ),
  [
    const _Put('wkClinicBed', 1, 0, 0),
    const _Put('wkCurtain', 3, 0, 1),
    const _Put('wkClinicBed', 4, 0, 0, cw: 'sun'),
    const _Put('wkCurtain', 6, 0, 1, cw: 'coral'),
    const _Put('skStool', 0, 2, 0),
    const _Put('skStool', 4, 4, 0),
    const _Put('wkMedCabinet', 7, 0, 0),
    const _Put('wkMedCabinet', 9, 0, 0, cw: 'coral'),
    const _Put('plant', 11, 0, 0),
    // The doctor's side.
    const _Put('desk', 10, 3, 3),
    const _Put('books', 10, 3, 0),
    const _Put('tableLamp', 11, 5, 0, state: _on),
    const _Put('apOfficeChair', 9, 4, 1),
    const _Put('ktSchoolChair', 8, 4, 3),
    const _Put('apFiler', 11, 7, 3),
    const _Put('apFiler', 11, 8, 3),
    // The wash corner and the waiting chairs.
    const _Put('ktSink', 0, 5, 1),
    const _Put('apBasket', 0, 7, 0),
    const _Put('ktSchoolChair', 1, 9, 2),
    const _Put('ktSchoolChair', 2, 9, 2),
    const _Put('ktSchoolChair', 3, 9, 2),
    const _Put('smallPlant', 4, 9, 0),
    const _Put('crate', 9, 9, 0),
    const _Put('books', 9, 9, 0),
    const _Put('skPendant', 2, 2, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 5, 2, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 8, 6, 0, state: _on, cw: 'mallTeal'),
    const _Put('dc_splat', 6, 7, 0),
  ],
);

/// An underground lab, 10 x 10 m: a great chamber of light at the back,
/// a lit ramp and walkway leading up into it from the door; a yellow
/// tank machine and a bank of generators to the left of it, two glass
/// tubes and a second bank to the right, a control desk facing it, a
/// work bench, lockers, drums and a round hatch in the floor. No lamps, and shown in
/// the ship interior look, so the machines are what light it. Marked:
/// the way in, a way down through the hatch, someone at the desk,
/// someone at the tank machine, a place for a chest.
final RoomDesign labRoom = _room(
  const RoomDesign(
    name: 'Underground lab',
    width: 20,
    depth: 20,
    height: 3.6,
    floor: 'dgTreadPlate',
    walls: 'dgFactoryTeal',
    ceiling: 'pkCorrugated',
    lighting: 'sciFiBlue',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 9,
        width: 2,
        style: 'steel',
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0, 4, facing: 180),
      RoomMark(MarkKind.exit, 0, 4.75, facing: 0),
      RoomMark(MarkKind.exit, -3.2, 2.7, facing: 0, to: ''),
      RoomMark(MarkKind.npc, 2.6, 0.2, facing: 90),
      RoomMark(MarkKind.npc, -2.1, -1, facing: 270),
      RoomMark(MarkKind.chest, 4.2, 4.4, facing: 270),
    ],
  ),
  [
    // The way up into the light.
    const _Put('lbChamber', 7, 1, 0, state: _on),
    const _Put('lbWalkway', 8, 7, 0, state: _on),
    const _Put('lbRamp', 8, 11, 0, state: _on),
    const _Put('bkFloorLight', 9, 16, 0, state: _on),
    // Left of it: the tank, the generators.
    const _Put('lbGenerators', 1, 0, 0, state: _on),
    const _Put('lbTank', 0, 4, 1, state: _on),
    const _Put('dgPipes', 0, 11, 1),
    const _Put('inCabinet', 4, 4, 1),
    const _Put('bkHatch', 2, 14, 0),
    // Right of it: the tubes, the second bank, the desk.
    const _Put('lbGenerators', 14, 0, 0, state: _on),
    const _Put('bkTube', 17, 3, 0, state: _on, cw: 'ice'),
    const _Put('bkTube', 17, 7, 0, state: _on, cw: 'cherry'),
    const _Put('lbDesk', 16, 11, 3, state: _on),
    const _Put('apOfficeChair', 14, 12, 1),
    const _Put('dgPanel', 19, 15, 3),
    const _Put('bkLockers', 19, 17, 3),
    // By the door.
    const _Put('wcDrum', 0, 18, 0),
    const _Put('wcDrum', 2, 18, 0),
    const _Put('tvBottles', 2, 18, 0, cw: 'gold'),
    const _Put('wcDrum', 0, 16, 0, cw: 'rust'),
    const _Put('tkCrate', 16, 16, 0),
    const _Put('crate', 6, 18, 0),
    const _Put('books', 6, 18, 0),
    const _Put('grWorkbench', 12, 18, 2),
    const _Put('vtScopeBench', 13, 18, 2, state: {'alt': true}),
    const _Put('dc_spill', 5, 12, 0),
  ],
);

/// A town square, 20 x 16 m, outdoors on paving: the octagonal fountain
/// in the middle inside a ring of iron railing open on four sides,
/// benches and planters round it, twin-arm lamps at the corners, stone
/// steps up to a hall along the back between standing columns, a
/// notice board, a signpost, a market stall and trees at the edges.
/// Marked: the way in at the front, the ways out left and right, people
/// by the fountain and at the stall.
final RoomDesign townSquareArea = _room(
  const RoomDesign(
    name: 'Town square',
    width: 40,
    depth: 32,
    floor: 'paving',
    walls: 'hedge',
    outdoor: true,
    backdrop: AreaBackdrop.skyline,
    marks: [
      RoomMark(MarkKind.start, 0, 7, facing: 180),
      RoomMark(MarkKind.exit, 0, 7.75, facing: 0),
      RoomMark(MarkKind.exit, -9.75, 0, facing: 270),
      RoomMark(MarkKind.exit, 9.75, 0, facing: 90),
      RoomMark(MarkKind.npc, -2.6, 1.2, facing: 45),
      RoomMark(MarkKind.npc, 6.2, 4.2, facing: 180),
      RoomMark(MarkKind.npc, 0.8, -5.4, facing: 0),
    ],
  ),
  [
    const _Put('tsFountain', 17, 13, 0),
    // The railing round it, open in the middle of each side.
    for (final x in [12, 24]) ...[
      _Put('tsRailing', x, 10, 0),
      _Put('tsRailing', x, 21, 0),
    ],
    for (final z in [11, 17]) ...[
      _Put('tsRailing', 11, z, 1),
      _Put('tsRailing', 28, z, 3),
    ],
    const _Put('tsBench', 13, 12, 1),
    const _Put('tsBench', 26, 16, 3),
    const _Put('tsBench', 18, 20, 2),
    const _Put('tsPlanter', 14, 19, 0),
    const _Put('tsPlanter', 23, 11, 0, cw: 'flame'),
    // The corners' lamps.
    const _Put('tsTwinLamp', 8, 8, 0, state: _on),
    const _Put('tsTwinLamp', 29, 8, 0, state: _on),
    const _Put('tsTwinLamp', 8, 23, 0, state: _on),
    const _Put('tsTwinLamp', 29, 23, 0, state: _on),
    // The back: steps between columns.
    const _Put('tsSteps', 18, 2, 0),
    const _Put('tsSteps', 14, 2, 0),
    const _Put('tsSteps', 22, 2, 0),
    const _Put('tsColumn', 12, 1, 0),
    const _Put('tsColumn', 26, 1, 0),
    const _Put('hlUrn', 11, 3, 0, cw: 'jade'),
    const _Put('hlUrn', 28, 3, 0, cw: 'jade'),
    const _Put('avBanner', 9, 1, 0),
    const _Put('avBanner', 29, 1, 0),
    // The edges.
    const _Put('vgStall', 30, 25, 2),
    const _Put('hlFruitCrate', 28, 27, 0, cw: 'citrus'),
    const _Put('vgBarrel', 36, 26, 0),
    const _Put('vgNotice', 3, 26, 0),
    const _Put('vgSignpost', 2, 14, 0),
    const _Put('avWell', 33, 4, 0),
    const _Put('ntTreeRound', 2, 2, 0),
    const _Put('ntTreeSpread', 33, 12, 0),
    const _Put('ntTreeTall', 2, 20, 0),
    const _Put('ntHedge', 36, 18, 1),
    const _Put('ntHedge', 4, 6, 0),
    const _Put('ntHedge', 6, 6, 0),
    const _Put('sfBench', 3, 9, 1),
  ],
);

/// A railway yard, 26 x 18 m, outdoors on dry earth: a line right
/// through at the back with an engine and two vans on it, the station
/// house before it with lamps, a bench and crates under its roof, a
/// siding along the front with an ore wagon and a tank wagon up to its
/// buffer stop, signals, and a camp of drums, sacks and a scaffold in
/// the open ground before it. Marked: the way in, the way out along the
/// line, someone at the station door, a yard hand by the wagons, a place
/// for a chest.
final RoomDesign railYardArea = _room(
  const RoomDesign(
    name: 'Railway yard',
    width: 52,
    depth: 36,
    floor: 'phEarth',
    walls: 'hedge',
    outdoor: true,
    backdrop: AreaBackdrop.mesas,
    marks: [
      RoomMark(MarkKind.start, 0, 7.6, facing: 180),
      RoomMark(MarkKind.exit, 0, 8.75, facing: 0),
      RoomMark(MarkKind.exit, -12.75, -6.5, facing: 270),
      RoomMark(MarkKind.npc, -3.5, -1.6, facing: 0),
      RoomMark(MarkKind.npc, 5, 3.6, facing: 180),
      RoomMark(MarkKind.chest, 11.5, 6.5, facing: 270),
    ],
  ),
  [
    // The line through, and its train.
    for (var x = 0; x < 52; x += 4) _Put('bkTrack', x, 3, 1),
    const _Put('rwEngine', 27, 3, 1, state: _on),
    const _Put('rwVan', 16, 3, 1),
    const _Put('rwVan', 5, 3, 1, cw: 'sea'),
    // The station.
    const _Put('rwStation', 14, 8, 0, state: _on),
    const _Put('tsBench', 25, 11, 0),
    const _Put('tkCrate', 11, 9, 0),
    const _Put('tkCrate', 11, 11, 0),
    const _Put('vgBarrel', 9, 11, 0),
    const _Put('tsTwinLamp', 26, 8, 0, state: _on, cw: 'black'),
    const _Put('tsTwinLamp', 6, 10, 0, state: _on, cw: 'black'),
    // The siding.
    for (var x = 24; x < 52; x += 4) _Put('bkTrack', x, 17, 1),
    const _Put('bkBuffer', 21, 17, 3),
    const _Put('rwOpen', 27, 17, 1),
    const _Put('rwTanker', 38, 17, 1),
    const _Put('bkSignal', 21, 14, 0, state: _on),
    const _Put('bkSignal', 45, 9, 0, state: _on),
    // The open ground.
    const _Put('avScaffold', 40, 11, 0),
    const _Put('wcSacks', 34, 13, 0),
    const _Put('wcDrum', 38, 13, 0),
    const _Put('wcDrum', 31, 13, 0, cw: 'rust'),
    const _Put('wcTent', 4, 22, 0),
    const _Put('avCampfire', 13, 24, 0, state: _on),
    const _Put('wcDrumTable', 16, 22, 0),
    const _Put('tvBottles', 16, 22, 0),
    const _Put('wcCrateTable', 12, 28, 0),
    const _Put('wcTyres', 2, 28, 0),
    const _Put('wcTyres', 4, 30, 0),
    const _Put('avWarnPosts', 31, 23, 0),
    const _Put('avCart', 38, 24, 0),
    const _Put('wcSandbags', 44, 26, 0),
    const _Put('vgSignpost', 30, 30, 0),
    const _Put('wlStones', 44, 30, 0),
    const _Put('wlShrub', 48, 12, 0),
    const _Put('wlShrub', 1, 16, 0),
    const _Put('wlDryBush', 2, 12, 0),
    const _Put('wlDryBush', 36, 31, 0),
  ],
);

/// A market village, 22 x 18 m, outdoors on grass: one long run of
/// eight striped stalls side by side right across it, crates of fruit,
/// barrels and sacks along its foot; behind them two windmills, huts
/// and trees over the awnings; in front an open green with a well,
/// benches, a hand cart and the signpost at the way in. Marked: the way
/// in, the ways out left and right, a buyer at three of the stalls, a
/// villager at the well.
final RoomDesign marketVillageArea = _room(
  const RoomDesign(
    name: 'Market village',
    width: 44,
    depth: 36,
    floor: 'phGrass',
    walls: 'hedge',
    outdoor: true,
    backdrop: AreaBackdrop.woodedHills,
    marks: [
      RoomMark(MarkKind.start, 0, 7.6, facing: 180),
      RoomMark(MarkKind.exit, 0, 8.75, facing: 0),
      RoomMark(MarkKind.exit, -10.75, 3, facing: 270),
      RoomMark(MarkKind.exit, 10.75, 3, facing: 90),
      RoomMark(MarkKind.npc, -7.5, 0.6, facing: 180),
      RoomMark(MarkKind.npc, 0, 0.6, facing: 180),
      RoomMark(MarkKind.npc, 7.5, 0.6, facing: 180),
      RoomMark(MarkKind.npc, -4.8, 3.8, facing: 90),
      RoomMark(MarkKind.chest, 9.5, -7.5, facing: 180),
    ],
  ),
  [
    // Behind the stalls, over their awnings.
    const _Put('shWindmill', 6, 2, 0),
    const _Put('avHut', 17, 1, 0),
    const _Put('shWindmill', 27, 1, 0, cw: 'brick'),
    const _Put('ntTreeRound', 39, 4, 0),
    const _Put('ntTreeTall', 2, 4, 0),
    // The run of stalls.
    for (final (i, cw) in const [
      'sky',
      'sky',
      null,
      null,
      'teal',
      'teal',
      'sky',
      'sky',
    ].indexed)
      _Put('vgStall', 2 + 5 * i, 11, 0, cw: cw),
    // Along their foot.
    for (final (x, cw) in const [
      (3, null),
      (5, 'citrus'),
      (13, 'berry'),
      (18, null),
      (20, 'melon'),
      (28, 'citrus'),
      (33, 'plum'),
      (35, null),
    ])
      _Put('hlFruitCrate', x, 15, 0, cw: cw),
    const _Put('vgBarrel', 8, 15, 0),
    const _Put('vgBarrel', 10, 15, 0, cw: 'wine'),
    const _Put('wcSacks', 23, 15, 0),
    const _Put('vgBarrel', 30, 15, 0, cw: 'sea'),
    const _Put('vgBarrel', 38, 15, 0),
    const _Put('hlUrn', 16, 15, 0, cw: 'ruby'),
    // The green.
    const _Put('avWell', 9, 22, 0),
    const _Put('tsBench', 4, 22, 0),
    const _Put('tsBench', 29, 22, 0),
    const _Put('avCart', 36, 20, 1),
    const _Put('avHay', 38, 25, 0),
    const _Put('vgNotice', 15, 29, 0),
    const _Put('vgSignpost', 26, 28, 0),
    const _Put('tsTwinLamp', 12, 26, 0, state: _on),
    const _Put('tsTwinLamp', 33, 26, 0, state: _on),
    const _Put('ntBushBerry', 2, 27, 0),
    const _Put('ntBushRound', 38, 31, 0),
    const _Put('ntFlowerMound', 6, 28, 0),
    const _Put('ntFlowerMound', 34, 30, 0),
    for (final (x, z) in const [(5, 31), (20, 23), (31, 32), (41, 29), (1, 19)])
      _Put('ntGrassPatch', x, z, 0),
  ],
);

/// An old graveyard, 18 x 14 m, outdoors on grass gone wild: cracked
/// slabs winding up the middle from a stone arch, leaning stones and
/// broken ones set unevenly each side, three open graves, clumps of
/// glowing flowers, tall grass and dry bushes over everything, two
/// standing columns and a brazier at the far end, dark trees and
/// railing round it. Made to be seen at night as well as by day (any
/// time of day loads on it). Marked: the way in, a mourner on the path,
/// where an enemy climbs out, a place for a chest at the columns.
final RoomDesign graveyardArea = _room(
  const RoomDesign(
    name: 'Graveyard',
    width: 36,
    depth: 28,
    floor: 'phGrass',
    walls: 'hedge',
    outdoor: true,
    backdrop: AreaBackdrop.woodedHills,
    marks: [
      RoomMark(MarkKind.start, 0, 5.4, facing: 180),
      RoomMark(MarkKind.exit, 0, 6.6, facing: 0),
      RoomMark(MarkKind.npc, -1.2, -1.2, facing: 90),
      RoomMark(MarkKind.npc, 5.2, 0.6, facing: 270),
      RoomMark(MarkKind.chest, 0, -5, facing: 0),
    ],
  ),
  [
    const _Put('vgArch', 15, 25, 0),
    // The path of slabs.
    for (final (x, z) in const [(16, 20), (15, 16), (16, 12), (17, 8)])
      _Put('gvSlabs', x, z, 0),
    const _Put('gvSlabs', 10, 13, 1),
    // The graves, none quite in a row.
    const _Put('gvOpenGrave', 9, 18, 0),
    const _Put('gvOpenGrave', 26, 12, 0),
    const _Put('gvOpenGrave', 4, 6, 0),
    for (final (x, z, cw) in const [
      (3, 4, null),
      (9, 5, 'night'),
      (13, 9, null),
      (5, 16, 'night'),
      (22, 6, null),
      (30, 4, 'night'),
      (24, 18, null),
      (29, 20, null),
    ])
      _Put('gvTallStone', x, z, 0, cw: cw),
    for (final (x, z, cw) in const [
      (7, 12, 'slate'),
      (3, 13, null),
      (22, 10, 'slate'),
      (31, 10, null),
      (27, 7, 'slate'),
      (6, 21, null),
      (23, 22, 'slate'),
    ])
      _Put('vgHeadstone', x, z, 0, cw: cw),
    const _Put('vgBrokenStone', 16, 5, 0),
    const _Put('vgBrokenStone', 30, 17, 0, cw: 'slate'),
    const _Put('vgBrokenStone', 9, 24, 0, cw: 'slate'),
    // What glows.
    for (final (x, z) in const [
      (14, 20),
      (21, 14),
      (12, 11),
      (25, 4),
      (2, 18),
      (32, 13),
      (21, 25),
      (7, 2),
    ])
      _Put('gvGlowFlowers', x, z, 0),
    const _Put('avLantern', 14, 24, 0, state: _on),
    const _Put('avLantern', 21, 24, 0, state: _on),
    // The far end.
    const _Put('tsColumn', 14, 1, 0),
    const _Put('tsColumn', 20, 1, 0),
    const _Put('avBrazier', 17, 1, 0, state: _on),
    // Gone wild.
    for (final (x, z) in const [
      (1, 10),
      (5, 24),
      (14, 6),
      (20, 18),
      (28, 23),
      (33, 7),
      (24, 14),
      (14, 22),
    ])
      _Put('ntGrassTall', x, z, 0),
    for (final (x, z) in const [(2, 21), (22, 3), (32, 19), (10, 9)])
      _Put('ntGrassPatch', x, z, 0),
    const _Put('ntFern', 25, 25, 0),
    const _Put('wlDryBush', 32, 23, 0),
    const _Put('wlDryBush', 1, 24, 0),
    const _Put('ntTreeCypress', 10, 1, 0),
    const _Put('ntTreeCypress', 24, 1, 0),
    const _Put('ntTreeCypress', 32, 1, 0),
    const _Put('ntRockMossy', 28, 1, 0),
    for (final z in const [5, 14]) _Put('tsRailing', 0, z, 1, cw: 'black'),
    for (final z in const [9, 15]) _Put('tsRailing', 35, z, 3, cw: 'black'),
  ],
);

/// A camp in a clearing by the road, 20 x 17 m, outdoors: trodden earth
/// in the grass, army tents in a half ring with trees close behind
/// them, drums and crates stacked by each, a campfire in the middle
/// with tables and stools round it, sandbags and braziers at the way in
/// and a lookout scaffold. Marked: the way in, three people at the
/// fire, one on watch, a place for a chest.
final RoomDesign roadCampArea = _room(
  const RoomDesign(
    name: 'Roadside camp',
    width: 40,
    depth: 34,
    floor: 'phGrass',
    walls: 'hedge',
    outdoor: true,
    backdrop: AreaBackdrop.woodedHills,
    areas: [
      GroundArea(
        id: 'area1',
        x: 6,
        z: 11,
        width: 28,
        depth: 17,
        ground: 'phEarth',
      ),
      GroundArea(
        id: 'area2',
        x: 17,
        z: 28,
        width: 7,
        depth: 6,
        ground: 'phEarth',
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0, 7.2, facing: 180),
      RoomMark(MarkKind.exit, 0, 8.2, facing: 0),
      RoomMark(MarkKind.npc, -1.4, 1.2, facing: 90),
      RoomMark(MarkKind.npc, 1.4, 1.2, facing: 270),
      RoomMark(MarkKind.npc, 0, -0.4, facing: 0),
      RoomMark(MarkKind.npc, 6.4, 4.6, facing: 180),
      RoomMark(MarkKind.chest, -6, -3, facing: 0),
    ],
  ),
  [
    const _Put('avCampfire', 19, 18, 0, state: _on),
    // The tents, their drums and crates, the trees behind.
    const _Put('wcTent', 8, 9, 0),
    const _Put('wcTent', 17, 8, 0),
    const _Put('wcTent', 26, 9, 0),
    const _Put('wcTent', 2, 16, 1),
    const _Put('wcDrum', 6, 10, 0),
    const _Put('wcDrum', 6, 12, 0, cw: 'rust'),
    const _Put('wcDrum', 15, 9, 0),
    const _Put('tkCrate', 23, 9, 0),
    const _Put('wcDrum', 32, 10, 0),
    const _Put('wcDrum', 32, 12, 0, cw: 'rust'),
    const _Put('tkCrate', 34, 11, 0),
    const _Put('ntTreeRound', 4, 3, 0),
    const _Put('ntTreeRound', 11, 3, 0),
    const _Put('ntTreeRound', 18, 3, 0),
    const _Put('ntTreeRound', 25, 3, 0),
    const _Put('ntTreeRound', 32, 3, 0),
    const _Put('ntTreeRound', 36, 11, 0),
    const _Put('ntTreeRound', 33, 29, 0),
    // Round the fire.
    const _Put('wcDrumTable', 14, 17, 0),
    const _Put('tvBottles', 14, 17, 0),
    const _Put('wcCrateTable', 23, 18, 0),
    const _Put('tvBottles', 24, 18, 0, cw: 'gold'),
    const _Put('tvStool', 16, 20, 0),
    const _Put('tvStool', 22, 20, 0, cw: 'mustard'),
    const _Put('wcDrum', 19, 14, 0),
    const _Put('wcSacks', 27, 15, 0),
    const _Put('wcSacks', 11, 21, 0),
    const _Put('wcTyres', 11, 15, 0),
    const _Put('wcTyres', 9, 16, 0),
    // The way in.
    const _Put('wcSandbags', 8, 28, 0),
    const _Put('wcSandbags', 12, 28, 0),
    const _Put('wcSandbags', 25, 28, 0),
    const _Put('wcSandbags', 29, 28, 0),
    const _Put('avScaffold', 30, 24, 0),
    const _Put('avBanner', 7, 25, 0),
    const _Put('avBanner', 28, 26, 0),
    const _Put('avBrazier', 16, 26, 0, state: _on),
    const _Put('avBrazier', 23, 26, 0, state: _on),
    // The edges.
    const _Put('avCart', 35, 16, 0),
    const _Put('vgBarrel', 28, 20, 0),
    const _Put('tkCrate', 2, 26, 0),
    const _Put('ntBushRound', 36, 30, 0),
    const _Put('ntBushRound', 2, 30, 0),
    const _Put('ntGrassTall', 6, 31, 0),
    const _Put('ntGrassTall', 28, 31, 0),
    const _Put('ntGrassTall', 36, 24, 0),
  ],
);

/// A farmhouse kitchen, 7 x 5.5 m: a worn board floor, a big table laid
/// for a meal in the middle; the wide cupboard and the fridge along the
/// back wall, the range, the sink and jars on shelves along the right.
/// Marked: the way in, the cook at the range, someone at the table.
final RoomDesign farmKitchenRoom = _room(
  const RoomDesign(
    name: 'Farmhouse kitchen',
    width: 14,
    depth: 11,
    height: 2.7,
    floor: 'phBoardFloor',
    walls: 'cream',
    ceiling: 'beams',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 3,
        width: 2,
        style: 'plank',
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.left,
        at: 4,
        width: 3,
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, -1.5, 1.8, facing: 180),
      RoomMark(MarkKind.exit, -1.5, 2.45, facing: 0),
      RoomMark(MarkKind.npc, 1.9, -0.9, facing: 90),
      RoomMark(MarkKind.npc, -0.2, 1.3, facing: 180),
    ],
  ),
  [
    const _Put('rug', 5, 4, 0),
    // The back wall: the cupboard, the fridge.
    const _Put('inGlassCabinet', 1, 0, 0),
    const _Put('inGlassCabinet', 4, 0, 0),
    const _Put('ktFridge', 7, 0, 0),
    const _Put('wcSacks', 9, 0, 0),
    // The range, the sink.
    const _Put('ktRange', 12, 2, 3),
    const _Put('ktKettle', 12, 2, 0),
    const _Put('ktSink', 12, 4, 3),
    const _Put('counter', 12, 6, 3),
    const _Put('bkBasket', 12, 7, 0),
    const _Put('ktJarShelves', 13, 6, 3),
    // The table, laid.
    const _Put('table', 5, 4, 0),
    const _Put('fdDonburi', 5, 5, 0),
    const _Put('fdSetTray', 6, 4, 0),
    const _Put('mug', 7, 5, 0),
    const _Put('ktWoodChair', 5, 3, 0),
    const _Put('ktWoodChair', 7, 3, 0),
    const _Put('ktWoodChair', 4, 5, 1),
    const _Put('ktWoodChair', 8, 4, 3),
    const _Put('skPendant', 6, 5, 0, state: _on, cw: 'mallTeal'),
    // Round the walls.
    const _Put('inBedside', 0, 2, 1),
    const _Put('tableLamp', 0, 2, 0, state: _on),
    const _Put('vgBarrel', 0, 8, 0),
    const _Put('hlFruitCrate', 8, 9, 0),
    const _Put('hlFruitCrate', 10, 9, 0),
    const _Put('crate', 13, 10, 0),
    const _Put('hmWallClock', 10, 0, 0),
    const _Put('hlUrn', 0, 0, 0, cw: 'jade'),
    const _Put('plant', 13, 0, 0),
  ],
);

/// A grand reception room, 11 x 8 m: pale marble, a dark panelled wall
/// with double doors, a long table on a rug with chairs down both
/// sides, padded sofas, glass cabinets, palms and urns along the walls,
/// wall lamps between them. Marked: the way in, the double doors as a
/// second way out, the host at the head of the table, a guest on the
/// sofa, a guard.
final RoomDesign receptionRoom = _room(
  const RoomDesign(
    name: 'Reception room',
    width: 22,
    depth: 16,
    height: 3.2,
    floor: 'marble',
    walls: 'phLeatherWall',
    ceiling: 'whitePlaster',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 4,
        width: 3,
      ),
      RoomOpening(
        id: 'door2',
        kind: OpeningKind.door,
        wall: RoomWall.back,
        at: 6,
        width: 3,
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, -2.7, 2.9, facing: 180),
      RoomMark(MarkKind.exit, -2.7, 3.7, facing: 0),
      RoomMark(MarkKind.exit, -1.7, -3.7, facing: 180, to: ''),
      RoomMark(MarkKind.npc, 2.6, -2.2, facing: 0),
      RoomMark(MarkKind.npc, -4, 0.6, facing: 90),
      RoomMark(MarkKind.npc, -0.2, -3.2, facing: 0),
    ],
  ),
  [
    // The table on its rug, chairs down both sides.
    const _Put('hlRunner', 13, 5, 0, cw: 'jade'),
    const _Put('ofMeetingTable', 13, 7, 1),
    for (final z in const [7, 9, 11]) ...[
      _Put('ktWoodChair', 12, z, 1, cw: 'mustardPanel'),
      _Put('ktWoodChair', 16, z, 3, cw: 'mustardPanel'),
    ],
    const _Put('bkBasket', 14, 9, 0),
    // The sofas.
    const _Put('rug', 3, 7, 1),
    const _Put('inSofa', 0, 6, 1),
    const _Put('inSofa', 0, 11, 1),
    const _Put('hmCoffeeGlass', 3, 8, 1),
    const _Put('armchair', 7, 7, 3),
    const _Put('armchair', 7, 10, 3),
    // The back wall.
    const _Put('inGlassCabinet', 1, 0, 0),
    const _Put('hlUrn', 5, 0, 0),
    const _Put('hlUrn', 9, 0, 0),
    const _Put('inGlassCabinet', 11, 0, 0),
    const _Put('inGlassCabinet', 15, 0, 0),
    const _Put('plant', 0, 0, 0),
    const _Put('plant', 19, 0, 0),
    const _Put('floorLamp', 10, 0, 0, state: _on),
    const _Put('floorLamp', 4, 0, 0, state: _on),
    // The right wall.
    const _Put('hmDresser', 21, 4, 3),
    const _Put('tableLamp', 21, 4, 0, state: _on),
    const _Put('hmMirrorTall', 21, 7, 3),
    const _Put('floorLamp', 21, 6, 0, state: _on),
    const _Put('plant', 21, 14, 0),
    const _Put('plant', 0, 15, 0),
    const _Put('inGlassCabinet', 21, 10, 3),
  ],
);

/// A concrete loading yard, 24 x 18 m, outdoors: a corrugated two-floor
/// workshop and a big bare shed with an open bay across the back, a
/// container beside them, tyres, drums, crates and pallets along their
/// feet, barriers and striped posts at the bay, a fuel pump, the middle
/// left open. Marked: the way in, a way out by the left side, a driver
/// by the bay, a trader at the workshop door, a place for a chest.
final RoomDesign loadingYardArea = _room(
  const RoomDesign(
    name: 'Loading yard',
    width: 48,
    depth: 36,
    floor: 'phConcrete',
    walls: 'hedge',
    outdoor: true,
    backdrop: AreaBackdrop.skyline,
    buildings: [
      AreaBuilding(
        id: 'workshop',
        x: 4,
        z: 1,
        width: 16,
        depth: 11,
        storey: 3.2,
        ground: GroundFloor.shop,
        upper: UpperFloors.windows,
        wall: WallFinish.metal,
        wallColour: 0xFF5C9088,
        trim: 0xFFF0DCB0,
        accent: 0xFFE8704C,
        roofColour: 0xFF50586C,
        fireEscape: true,
        acUnits: true,
      ),
      AreaBuilding(
        id: 'shed',
        x: 23,
        z: 1,
        width: 17,
        depth: 12,
        floors: 1,
        storey: 4.4,
        ground: GroundFloor.garage,
        upper: UpperFloors.plain,
        wall: WallFinish.cast,
        wallColour: 0xFFC8B8A8,
        trim: 0xFF484858,
        accent: 0xFFF0B838,
        roofColour: 0xFF686470,
        shutter: ShutterState.open,
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0, 7.6, facing: 180),
      RoomMark(MarkKind.exit, 0, 8.75, facing: 0),
      RoomMark(MarkKind.exit, -11.75, 2, facing: 270),
      RoomMark(MarkKind.npc, 3.2, -1, facing: 180),
      RoomMark(MarkKind.npc, -6.2, -1.6, facing: 0),
      RoomMark(MarkKind.chest, 10, 5.5, facing: 270),
    ],
  ),
  [
    const _Put('inContainer', 42, 2, 0),
    // Along the walls' feet.
    const _Put('wcTyres', 20, 13, 0),
    const _Put('wcTyres', 20, 15, 0),
    const _Put('wcDrum', 1, 11, 0),
    const _Put('wcDrum', 1, 13, 0, cw: 'rust'),
    const _Put('vgBarrel', 1, 8, 0),
    const _Put('vgBarrel', 1, 6, 0, cw: 'tar'),
    const _Put('tkCrate', 4, 14, 0),
    const _Put('tkCrate', 6, 14, 0),
    const _Put('crate', 8, 14, 0),
    // The bay.
    const _Put('avWarnPosts', 22, 18, 1),
    const _Put('avWarnPosts', 41, 20, 1),
    const _Put('sfBarricade', 39, 18, 0),
    const _Put('dgPallet', 40, 14, 0),
    const _Put('dgPallet', 42, 16, 0),
    const _Put('tkCrate', 44, 16, 0),
    const _Put('sfCone', 26, 18, 0),
    const _Put('tkCrate', 31, 14, 0),
    const _Put('wcDrum', 33, 14, 0, cw: 'rust'),
    const _Put('wcDrum', 32, 16, 0),
    const _Put('dgPallet', 29, 25, 0),
    const _Put('tkCrate', 27, 26, 0),
    const _Put('sfCone', 36, 18, 0),
    // The sides.
    const _Put('wkFuelPump', 45, 21, 3),
    const _Put('wkFuelPump', 45, 24, 3),
    const _Put('sfBinBags', 44, 27, 0),
    const _Put('sfBinSquare', 44, 29, 0),
    const _Put('inYardLight', 3, 18, 0, state: _on),
    const _Put('inYardLight', 43, 19, 0, state: _on),
    const _Put('cbBarrier', 1, 27, 0),
    const _Put('cbBarrier', 5, 27, 0),
    const _Put('cbCrates', 2, 19, 0),
    const _Put('sfLampTall', 43, 31, 0, state: _on),
    const _Put('sfLampTall', 13, 31, 0, state: _on),
    const _Put('avCart', 10, 27, 0),
    const _Put('wcSacks', 14, 28, 0),
    const _Put('dc_spill', 28, 22, 0),
    const _Put('dc_spill', 16, 20, 0),
    const _Put('wcDrumTable', 32, 28, 0),
    const _Put('tvBottles', 32, 28, 0),
  ],
);

/// A dockside, 28 x 20 m, outdoors on worn asphalt with open water
/// beyond: two long green sheds with rounded iron roofs, containers and
/// crates stacked between them, a jetty edge with posts and boats at the
/// left, lamps, nets. Marked: the way in, a way out between the sheds,
/// a docker at the crates, someone looking over the water, a place for a
/// chest.
final RoomDesign docksideArea = _room(
  const RoomDesign(
    name: 'Dockside',
    width: 56,
    depth: 40,
    floor: 'phAsphaltGrey',
    walls: 'hedge',
    outdoor: true,
    backdrop: AreaBackdrop.harbour,
    buildings: [
      AreaBuilding(
        id: 'shed1',
        x: 14,
        z: 2,
        width: 18,
        depth: 12,
        floors: 1,
        storey: 3.8,
        ground: GroundFloor.garage,
        upper: UpperFloors.plain,
        roof: BuildingRoof.pitched,
        wall: WallFinish.metal,
        wallColour: 0xFF7CA870,
        trim: 0xFFF0E8D0,
        accent: 0xFFE87850,
        roofColour: 0xFF587890,
        roofFinish: RoofFinish.metal,
        shutter: ShutterState.closed,
      ),
      AreaBuilding(
        id: 'shed2',
        x: 42,
        z: 12,
        width: 18,
        depth: 12,
        facing: BuildingFacing.left,
        floors: 1,
        storey: 3.8,
        ground: GroundFloor.garage,
        upper: UpperFloors.plain,
        roof: BuildingRoof.pitched,
        wall: WallFinish.metal,
        wallColour: 0xFF7CA870,
        trim: 0xFFF0E8D0,
        accent: 0xFF58A8C8,
        roofColour: 0xFF587890,
        roofFinish: RoofFinish.metal,
        shutter: ShutterState.open,
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0, 8.6, facing: 180),
      RoomMark(MarkKind.exit, 0, 9.75, facing: 0),
      RoomMark(MarkKind.exit, 5, -9.75, facing: 180),
      RoomMark(MarkKind.npc, 3.4, -1.6, facing: 0),
      RoomMark(MarkKind.npc, -10.4, 1, facing: 270),
      RoomMark(MarkKind.chest, 12.6, -7.6, facing: 0),
    ],
  ),
  [
    // Between the sheds.
    const _Put('inContainer', 33, 0, 0),
    const _Put('inContainer', 43, 0, 1),
    const _Put('tkCrate', 36, 15, 0),
    const _Put('tkCrate', 34, 17, 0),
    const _Put('tkCrate', 37, 17, 0),
    const _Put('dgPallet', 33, 15, 0),
    const _Put('wcDrum', 12, 13, 0),
    const _Put('wcDrum', 12, 11, 0, cw: 'rust'),
    // The water's edge.
    for (final z in const [4, 10, 16, 22, 28, 34]) _Put('shMooring', 0, z, 0),
    const _Put('shNetRack', 5, 3, 0),
    const _Put('shBoat', 3, 6, 0),
    const _Put('bcRowboat', 3, 24, 0),
    const _Put('bcLifeRingPost', 3, 18, 1),
    const _Put('bcLifeRingPost', 3, 33, 1),
    const _Put('shNetRack', 6, 33, 0),
    const _Put('hlFruitCrate', 8, 5, 0),
    const _Put('vgBarrel', 8, 8, 0),
    const _Put('vgBarrel', 8, 10, 0, cw: 'tar'),
    // The yard.
    const _Put('inYardLight', 10, 16, 0, state: _on),
    const _Put('inYardLight', 39, 31, 0, state: _on),
    const _Put('sfLampTall', 10, 31, 0, state: _on),
    const _Put('avWarnPosts', 16, 17, 0),
    const _Put('avWarnPosts', 27, 17, 0),
    const _Put('sfCone', 38, 19, 0),
    const _Put('sfCone', 38, 28, 0),
    const _Put('cbBarrier', 44, 33, 0),
    const _Put('cbBarrier', 48, 33, 0),
    const _Put('wcTyres', 52, 33, 0),
    const _Put('wcSacks', 15, 33, 0),
    const _Put('avCart', 20, 30, 0),
    const _Put('dc_spill', 30, 24, 0),
    const _Put('sfBench', 44, 36, 0),
  ],
);

/// Desert ruins, 24 x 18 m, outdoors on hardpan: buttes and rock
/// mounds round the edge, the low walls, frames and fallen slabs of a
/// lost building in the middle with broken pillars and a chest inside,
/// scattered stones, shrubs and dry bushes, a brazier at the way in.
/// Marked: the way in, two ways out, where enemies wait among the
/// walls, and the chest.
final RoomDesign desertRuinsArea = _room(
  const RoomDesign(
    name: 'Desert ruins',
    width: 48,
    depth: 36,
    floor: 'wlHardpan',
    walls: 'hedge',
    outdoor: true,
    backdrop: AreaBackdrop.mesas,
    marks: [
      RoomMark(MarkKind.start, 0, 7.6, facing: 180),
      RoomMark(MarkKind.exit, 0, 8.6, facing: 0),
      RoomMark(MarkKind.exit, 11.6, -2, facing: 90),
      RoomMark(MarkKind.npc, -3, 0, facing: 0),
      RoomMark(MarkKind.npc, 3.5, -1.5, facing: 0),
      RoomMark(MarkKind.npc, 0.5, 3, facing: 0),
      RoomMark(MarkKind.chest, 0, -2, facing: 0),
    ],
  ),
  [
    // The rocks round the edge.
    const _Put('wlButte', 1, 1, 0),
    const _Put('wlButte', 38, 2, 0),
    const _Put('wlMound', 12, 0, 0),
    const _Put('wlMound', 26, 1, 0),
    const _Put('wlButte', 0, 24, 0),
    const _Put('wlMound', 38, 28, 0),
    const _Put('wlMound', 1, 12, 1),
    // The ruin.
    const _Put('wlRuinWall', 14, 9, 0),
    const _Put('wlRuinWall', 26, 9, 0),
    const _Put('wlRuinFrame', 21, 9, 0),
    const _Put('wlRuinWall', 12, 12, 1),
    const _Put('wlRuinWall', 31, 12, 3),
    const _Put('wlRuinFrame', 13, 19, 1),
    const _Put('wlRuinWall', 17, 22, 0),
    const _Put('wlRuinSlab', 26, 22, 0),
    const _Put('wlRuinSlab', 19, 15, 0),
    const _Put('dgPillarBroken', 17, 13, 0),
    const _Put('dgPillar', 27, 13, 0),
    const _Put('tsColumn', 28, 18, 0),
    const _Put('avChest', 23, 13, 0),
    const _Put('hlUrn', 21, 13, 0, cw: 'white'),
    // The open ground.
    const _Put('avBrazier', 21, 30, 0, state: _on),
    const _Put('avBrazier', 26, 30, 0, state: _on),
    const _Put('wlStones', 8, 16, 0),
    const _Put('wlStones', 34, 20, 0),
    const _Put('wlStones', 20, 26, 0),
    const _Put('wlShrub', 9, 28, 0),
    const _Put('wlShrub', 36, 12, 0),
    const _Put('wlShrub', 16, 31, 0),
    const _Put('wlDryBush', 32, 25, 0),
    const _Put('wlDryBush', 6, 21, 0),
    const _Put('wlDryBush', 22, 4, 0),
    const _Put('vgSignpost', 28, 31, 0),
  ],
);

/// A windmill farm, 22 x 16 m, outdoors on grass: the windmill at the
/// back with sacks and barrels at its door, a thatched hut and a well
/// beside it, a fenced plot of sunflowers and tall grass, hay heaps
/// and a hand cart, a crate of fruit by the gate, a signpost at the
/// way in. Marked: the way in, the miller at the door, a farmhand in
/// the plot, and a place for a chest behind the hay.
final RoomDesign windmillFarmArea = _room(
  const RoomDesign(
    name: 'Windmill farm',
    width: 44,
    depth: 32,
    floor: 'phGrass',
    walls: 'hedge',
    outdoor: true,
    backdrop: AreaBackdrop.hills,
    marks: [
      RoomMark(MarkKind.start, 0, 7, facing: 180),
      RoomMark(MarkKind.exit, 0, 7.75, facing: 0),
      RoomMark(MarkKind.npc, 0, -3, facing: 0),
      RoomMark(MarkKind.npc, 6.5, 2.5, facing: 270),
      RoomMark(MarkKind.chest, -8, 4.2, facing: 0),
    ],
  ),
  [
    const _Put('shWindmill', 17, 2, 0),
    const _Put('wcSacks', 13, 8, 0),
    const _Put('vgBarrel', 27, 8, 0),
    const _Put('vgBarrel', 29, 7, 0, cw: 'sea'),
    const _Put('avHut', 2, 2, 0),
    const _Put('avWell', 5, 13, 0),
    // The plot: a fence round sunflowers and tall grass.
    for (final x in [28, 34]) ...[
      _Put('fcFarm', x, 12, 0),
      _Put('fcFarm', x, 24, 0),
    ],
    for (final z in [13, 19]) _Put('fcFarm', 40, z, 3),
    for (final (i, z) in const [13, 15, 17, 19, 21].indexed)
      for (var x = 28 + i % 2; x < 39; x += 2)
        _Put(i == 2 ? 'ntGrassTall' : 'ntSunflower', x, z, 0),
    // A rail fence along the way in, the grass grown up against it.
    for (final x in const [1, 7]) _Put('fcFarm', x, 20, 0),
    for (final x in const [0, 3, 6, 9]) _Put('ntGrassTall', x, 18, 0),
    for (final (x, z) in const [(17, 18), (21, 21), (25, 16), (14, 15)])
      _Put('ntGrassPatch', x, z, 0),
    // Hay, the cart and what is for sale.
    const _Put('avHay', 2, 22, 0),
    const _Put('avHay', 7, 24, 0),
    const _Put('avHay', 3, 27, 0),
    const _Put('avCart', 14, 19, 0),
    const _Put('hlFruitCrate', 20, 24, 0),
    const _Put('hlFruitCrate', 18, 27, 0, cw: 'citrus'),
    const _Put('vgSignpost', 24, 27, 0),
    const _Put('tsBench', 10, 13, 0),
    const _Put('avLantern', 19, 9, 0, state: _on),
    const _Put('avLantern', 24, 9, 0, state: _on),
    // The edges.
    const _Put('ntTreeSpread', 37, 4, 0),
    const _Put('ntTreePine', 13, 28, 0),
    const _Put('ntTreeTall', 40, 28, 0),
    const _Put('ntBushBerry', 31, 2, 0),
    const _Put('ntFlowerMound', 30, 27, 0),
    const _Put('ntFlowerMound', 12, 3, 0),
    const _Put('ntRockFlat', 20, 15, 0),
    const _Put('ntGrassTuft', 23, 20, 0),
  ],
);

/// The rooms from the JRPG pictures, in order.
List<RoomDesign> get jrpgRooms => [
  bunkerBarRoom,
  innRoom,
  travelShopRoom,
  palaceHallRoom,
  workshopRoom,
  clinicRoom,
  labRoom,
  townSquareArea,
  railYardArea,
  marketVillageArea,
  graveyardArea,
  roadCampArea,
  desertRuinsArea,
  windmillFarmArea,
  farmKitchenRoom,
  receptionRoom,
  loadingYardArea,
  docksideArea,
];
