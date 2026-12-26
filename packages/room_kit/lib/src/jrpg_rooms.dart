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

/// An underground lab, 8 x 7 m: dark tiled walls and a plate floor;
/// three glass tubes of glowing liquid along the back wall with
/// switchgear and a control panel between them, lit panels in the floor
/// leading from the door to a round hatch in the middle, a press
/// machine and wall pipes on the left, a bench with a scope, a
/// computer, lockers and a bunk on the right. Marked: the way in, the
/// hatch as a way down, someone at the panel and one at the bench, and
/// a place for a chest.
final RoomDesign labRoom = _room(
  const RoomDesign(
    name: 'Underground lab',
    width: 16,
    depth: 14,
    height: 3.2,
    floor: 'dgTreadPlate',
    walls: 'dgSewerTile',
    ceiling: 'pkCorrugated',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 7,
        width: 2,
        style: 'steel',
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0, 2.7, facing: 180),
      RoomMark(MarkKind.exit, 0, 3.25, facing: 0),
      RoomMark(MarkKind.exit, 0, -0.2, facing: 180, to: ''),
      RoomMark(MarkKind.npc, 1.6, -2.3, facing: 0),
      RoomMark(MarkKind.npc, 2.6, 0.6, facing: 90),
      RoomMark(MarkKind.chest, -3.4, 2.8, facing: 90),
    ],
  ),
  [
    // The back wall: the tubes and what runs them.
    const _Put('bkTube', 1, 0, 0, state: _on),
    const _Put('inCabinet', 4, 0, 0),
    const _Put('bkTube', 7, 0, 0, state: _on, cw: 'cherry'),
    const _Put('dgPanel', 10, 0, 0),
    const _Put('bkTube', 12, 0, 0, state: _on, cw: 'ice'),
    // The floor: lit panels to the hatch.
    const _Put('bkHatch', 6, 5, 0),
    const _Put('bkFloorLight', 7, 10, 0, state: _on),
    const _Put('bkFloorLight', 7, 8, 0, state: _on),
    const _Put('bkFloorLight', 3, 6, 0, state: _on, cw: 'pink'),
    const _Put('bkFloorLight', 10, 6, 0, state: _on, cw: 'pink'),
    // The left: the press and the pipes.
    const _Put('dgPress', 0, 4, 1),
    const _Put('dgPipes', 0, 8, 1),
    const _Put('wcDrum', 0, 12, 0),
    const _Put('wcDrum', 2, 12, 0),
    const _Put('tvBottles', 2, 12, 0, cw: 'gold'),
    const _Put('bkSignal', 4, 12, 0, state: _on),
    // The right: the bench, the lockers and a bunk.
    const _Put('grWorkbench', 14, 4, 3),
    const _Put('vtScopeBench', 15, 4, 3, state: {'alt': true}),
    const _Put('apOfficeChair', 13, 5, 1),
    const _Put('apComputer', 14, 8, 3),
    const _Put('bkLockers', 15, 9, 3),
    const _Put('bkBunk', 12, 10, 0),
    const _Put('crate', 14, 13, 0),
    const _Put('books', 14, 13, 0),
    const _Put('skPendant', 4, 3, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 11, 3, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPendant', 7, 8, 0, state: _on, cw: 'mallTeal'),
    const _Put('dc_spill', 4, 9, 0),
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

/// A railway yard, 20 x 12 m, outdoors on gravel: two tracks side by
/// side ending in buffer stops, a signal post by each, a scaffold and
/// warning posts at the far end, drums, crates, tyres, sandbags and a
/// tent along the fence. Marked: the way in, the way out along the
/// line and a yard hand.
final RoomDesign railYardArea = _room(
  const RoomDesign(
    name: 'Railway yard',
    width: 40,
    depth: 24,
    floor: 'phGravel',
    walls: 'hedge',
    outdoor: true,
    marks: [
      RoomMark(MarkKind.start, -8, 5, facing: 180),
      RoomMark(MarkKind.exit, -8, 5.75, facing: 0),
      RoomMark(MarkKind.exit, 0, -5.75, facing: 180),
      RoomMark(MarkKind.npc, 4, 1, facing: 270),
    ],
  ),
  [
    // Two tracks down the yard (each length runs along z), a buffer
    // stop at the front end of each.
    for (final x in [14, 22]) ...[
      for (var z = 0; z < 16; z += 4) _Put('bkTrack', x, z, 0),
      _Put('bkBuffer', x, 16, 0),
      _Put('bkSignal', x + 5, 14, 0, state: _on),
    ],
    const _Put('avScaffold', 28, 2, 0),
    const _Put('avWarnPosts', 18, 20, 0),
    const _Put('wcDrum', 2, 2, 0),
    const _Put('wcDrum', 4, 2, 0),
    const _Put('wcDrumTable', 3, 5, 0),
    const _Put('tkCrate', 8, 1, 0),
    const _Put('tkCrate', 8, 3, 0),
    const _Put('wcTyres', 10, 6, 0),
    const _Put('wcSandbags', 2, 12, 0),
    const _Put('wcSandbags', 6, 12, 0),
    const _Put('wcTent', 32, 14, 0),
    const _Put('wcSacks', 34, 8, 0),
    const _Put('wcCrateTable', 30, 10, 0),
    const _Put('tvBottles', 31, 10, 0),
    const _Put('avCampfire', 28, 16, 0, state: _on),
    const _Put('tsTwinLamp', 12, 20, 0, state: _on, cw: 'black'),
    const _Put('tsTwinLamp', 27, 20, 0, state: _on, cw: 'black'),
    const _Put('wlShrub', 37, 2, 0),
    const _Put('wlStones', 36, 20, 0),
    const _Put('wlDryBush', 1, 20, 0),
    const _Put('vgSignpost', 4, 18, 0),
  ],
);

/// A market village, 22 x 18 m, outdoors on trodden dirt: three
/// thatched huts round a well, market stalls with crates of fruit and
/// barrels down the middle, a hay heap and a hand cart by the far hut,
/// a signpost at the way in, a notice board, banners and trees.
/// Marked: the way in, the ways out, a seller at each stall and a
/// villager at the well.
final RoomDesign marketVillageArea = _room(
  const RoomDesign(
    name: 'Market village',
    width: 44,
    depth: 36,
    floor: 'phDirt',
    walls: 'hedge',
    outdoor: true,
    marks: [
      RoomMark(MarkKind.start, 0, 8, facing: 180),
      RoomMark(MarkKind.exit, 0, 8.75, facing: 0),
      RoomMark(MarkKind.exit, -10.75, -2, facing: 270),
      RoomMark(MarkKind.npc, -4.2, 3.2, facing: 0),
      RoomMark(MarkKind.npc, 3.2, 3.2, facing: 0),
      RoomMark(MarkKind.npc, 0.5, -2.5, facing: 180),
      RoomMark(MarkKind.chest, 9.5, -7.5, facing: 180),
    ],
  ),
  [
    const _Put('avHut', 3, 2, 0),
    const _Put('avHut', 18, 1, 0),
    const _Put('avHut', 33, 3, 0),
    const _Put('avWell', 20, 12, 0),
    // The stalls and what they sell.
    const _Put('vgStall', 10, 22, 2),
    const _Put('hlFruitCrate', 8, 22, 0),
    const _Put('hlFruitCrate', 15, 23, 0, cw: 'citrus'),
    const _Put('vgBarrel', 8, 25, 0),
    const _Put('vgStall', 25, 22, 2),
    const _Put('hlFruitCrate', 30, 23, 0, cw: 'melon'),
    const _Put('vgBarrel', 23, 24, 0, cw: 'sea'),
    const _Put('vgBarrel', 31, 26, 0, cw: 'wine'),
    const _Put('tvBottles', 31, 26, 0),
    const _Put('vgStall', 34, 14, 3),
    const _Put('hlFruitCrate', 35, 19, 0, cw: 'berry'),
    // Round the huts.
    const _Put('avHay', 12, 4, 0),
    const _Put('avCart', 28, 4, 0),
    const _Put('wcSacks', 12, 8, 0),
    const _Put('vgBarrel', 1, 11, 0),
    const _Put('hlUrn', 16, 9, 0),
    const _Put('hlUrn', 26, 9, 0, cw: 'ruby'),
    const _Put('avBanner', 4, 12, 0),
    const _Put('avBanner', 41, 12, 0),
    const _Put('vgHangSign', 12, 12, 0),
    const _Put('vgNotice', 26, 30, 2),
    const _Put('vgSignpost', 17, 30, 0),
    const _Put('tsBench', 14, 16, 0),
    const _Put('tsBench', 24, 16, 0),
    const _Put('tsTwinLamp', 18, 18, 0, state: _on),
    const _Put('tsTwinLamp', 5, 18, 0, state: _on),
    const _Put('tsTwinLamp', 38, 24, 0, state: _on),
    const _Put('ntTreeRound', 2, 28, 0),
    const _Put('ntTreeTall', 39, 30, 0),
    const _Put('ntBushBerry', 6, 30, 0),
    const _Put('ntBushRound', 36, 32, 0),
    const _Put('ntFlowerMound', 3, 22, 0),
    const _Put('ntFlowerMound', 40, 20, 0),
  ],
);

/// A graveyard, 18 x 14 m, outdoors on grass: a stone arch at the way
/// in, four rows of headstones with broken ones among them, two
/// standing columns and urns at the far end by a brazier, lanterns
/// along the path, dry bushes, mossy boulders and railing down the
/// sides. Marked: the way in, a mourner, and a place for a chest
/// behind the columns.
final RoomDesign graveyardArea = _room(
  const RoomDesign(
    name: 'Graveyard',
    width: 36,
    depth: 28,
    floor: 'phGrass',
    walls: 'hedge',
    outdoor: true,
    marks: [
      RoomMark(MarkKind.start, 0, 5.4, facing: 180),
      RoomMark(MarkKind.exit, 0, 6.6, facing: 0),
      RoomMark(MarkKind.npc, -3.5, -1, facing: 180),
      RoomMark(MarkKind.chest, 0, -6, facing: 0),
    ],
  ),
  [
    const _Put('vgArch', 15, 24, 0),
    // The rows each side of the path.
    for (final (i, z) in [5, 10, 15, 20].indexed) ...[
      for (final (j, x) in [4, 8, 12].indexed)
        if ((i + j) % 4 == 3)
          _Put('vgBrokenStone', x - 1, z, 0)
        else
          _Put('vgHeadstone', x, z, 0, cw: (i + j).isEven ? null : 'slate'),
      for (final (j, x) in [22, 26, 30].indexed)
        if ((i + j) % 4 == 1)
          _Put('vgBrokenStone', x - 1, z, 0)
        else
          _Put('vgHeadstone', x, z, 0, cw: (i + j).isOdd ? null : 'rose'),
    ],
    for (final z in [8, 14, 20]) ...[
      _Put('avLantern', 16, z, 0, state: _on),
      _Put('avLantern', 19, z, 0, state: _on),
    ],
    // The far end.
    const _Put('tsColumn', 13, 1, 0),
    const _Put('tsColumn', 21, 1, 0),
    const _Put('avBrazier', 17, 2, 0, state: _on),
    const _Put('hlUrn', 15, 3, 0, cw: 'white'),
    const _Put('hlUrn', 20, 3, 0, cw: 'white'),
    const _Put('tsBench', 16, 5, 0),
    // The sides.
    for (final z in [6, 10, 14, 18]) ...[
      _Put('tsRailing', 0, z, 1, cw: 'black'),
      _Put('tsRailing', 35, z, 3, cw: 'black'),
    ],
    const _Put('wlDryBush', 1, 1, 0),
    const _Put('wlDryBush', 31, 23, 0),
    const _Put('ntRockMossy', 31, 1, 0),
    const _Put('ntRockTall', 2, 23, 0),
    const _Put('ntTreeCypress', 8, 1, 0),
    const _Put('ntTreeCypress', 27, 1, 0),
    const _Put('ntGrassTall', 6, 24, 0),
    const _Put('ntGrassTall', 28, 18, 0),
    const _Put('ntFern', 10, 23, 0),
  ],
);

/// A roadside camp, 20 x 15 m, outdoors on bare earth: four ridge tents
/// round a campfire, a sandbag wall and warning posts across the way
/// in, a lookout scaffold, drums, crate and drum tables with bottles,
/// sacks, tyres, a hand cart, banners. Marked: the way in, three people
/// at the fire and one on watch, and a chest in the back tent's shade.
final RoomDesign roadCampArea = _room(
  const RoomDesign(
    name: 'Roadside camp',
    width: 40,
    depth: 30,
    floor: 'phEarth',
    walls: 'hedge',
    outdoor: true,
    marks: [
      RoomMark(MarkKind.start, 0, 6.2, facing: 180),
      RoomMark(MarkKind.exit, 0, 7.2, facing: 0),
      RoomMark(MarkKind.npc, -1.4, 0.2, facing: 90),
      RoomMark(MarkKind.npc, 1.4, 0.2, facing: 270),
      RoomMark(MarkKind.npc, 0, -1.4, facing: 0),
      RoomMark(MarkKind.npc, 6.4, 3.6, facing: 180),
      RoomMark(MarkKind.chest, -6, -5.6, facing: 0),
    ],
  ),
  [
    const _Put('avCampfire', 19, 14, 0, state: _on),
    const _Put('wcTent', 5, 2, 0),
    const _Put('wcTent', 17, 1, 0, cw: 'sand'),
    const _Put('wcTent', 29, 2, 0),
    const _Put('wcTent', 2, 13, 1),
    // Round the fire.
    const _Put('wcDrumTable', 14, 13, 0),
    const _Put('tvBottles', 14, 13, 0),
    const _Put('wcCrateTable', 23, 14, 0),
    const _Put('tvBottles', 24, 14, 0, cw: 'gold'),
    const _Put('tvStool', 16, 16, 0),
    const _Put('tvStool', 22, 16, 0, cw: 'mustard'),
    const _Put('wcDrum', 19, 10, 0),
    const _Put('wcSacks', 25, 9, 0),
    const _Put('wcTyres', 12, 9, 0),
    const _Put('wcTyres', 10, 10, 0),
    // The way in.
    const _Put('wcSandbags', 10, 24, 0),
    const _Put('wcSandbags', 14, 24, 0),
    const _Put('wcSandbags', 24, 24, 0),
    const _Put('wcSandbags', 28, 24, 0),
    const _Put('avWarnPosts', 19, 26, 0),
    const _Put('avScaffold', 30, 20, 0),
    const _Put('avBanner', 9, 22, 0),
    const _Put('avBanner', 32, 24, 0),
    const _Put('avBrazier', 16, 22, 0, state: _on),
    const _Put('avBrazier', 23, 22, 0, state: _on),
    // The edges.
    const _Put('avCart', 35, 10, 0),
    const _Put('vgBarrel', 34, 17, 0),
    const _Put('vgBarrel', 36, 18, 0, cw: 'tar'),
    const _Put('tkCrate', 2, 22, 0),
    const _Put('tkCrate', 4, 23, 0),
    const _Put('wcDrum', 2, 25, 0),
    const _Put('wlStones', 34, 25, 0),
    const _Put('wlShrub', 1, 9, 0),
    const _Put('wlDryBush', 36, 1, 0),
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
    for (final z in [14, 17, 20])
      for (final x in [29, 31, 33, 35, 37])
        _Put(z == 17 ? 'ntGrassTall' : 'ntSunflower', x, z, 0),
    // Hay, the cart and what is for sale.
    const _Put('avHay', 2, 22, 0),
    const _Put('avHay', 7, 24, 0),
    const _Put('avHay', 3, 27, 0),
    const _Put('avCart', 12, 19, 0),
    const _Put('hlFruitCrate', 20, 24, 0),
    const _Put('hlFruitCrate', 18, 27, 0, cw: 'citrus'),
    const _Put('vgSignpost', 24, 27, 0),
    const _Put('tsBench', 10, 13, 0),
    const _Put('avLantern', 19, 9, 0, state: _on),
    const _Put('avLantern', 24, 9, 0, state: _on),
    // The edges.
    const _Put('ntTreeRound', 38, 2, 0),
    const _Put('ntTreePine', 13, 28, 0),
    const _Put('ntTreeTall', 40, 28, 0),
    const _Put('ntBushBerry', 34, 4, 0),
    const _Put('ntFlowerMound', 30, 27, 0),
    const _Put('ntFlowerMound', 12, 3, 0),
    const _Put('ntRockFlat', 20, 15, 0),
    const _Put('ntGrassTuft', 23, 20, 0),
    const _Put('ntGrassTuft', 9, 18, 0),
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
];
