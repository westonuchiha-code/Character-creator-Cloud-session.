/// Five showcase rooms, built only from objects the Room Creator has
/// from the owner's photos and packs: a late-'90s teen bedroom, a hi-fi
/// and record listening den, a corner shop's stock room, a garage
/// hangout and a small arcade corner. They load with the other samples.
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
const _off = <String, Object?>{'on': false};

/// A late-'90s teen bedroom, 6 × 5 m: the bed in the back corner under
/// fairy lights, a crate for a nightstand with the clock radio, the door
/// desk under the window with the see-through computer, an inflatable
/// chair on the round rug facing the little TV and its console on the
/// right wall, a teardrop beanbag for a friend, CDs and the boombox by
/// the bed, records of a week's clothes on the floor, posters and
/// stickers over every wall, and room to walk round it all.
final RoomDesign teenBedroomShowcase = _room(
  const RoomDesign(
    name: 'Teen bedroom, 1999',
    width: 12,
    depth: 10,
    height: 2.5,
    floor: 'pkCarpet',
    walls: 'phPaperLilac',
    ceiling: 'phPaperCeiling',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.back,
        at: 9,
        width: 2,
        style: 'entry',
        hingeLeft: false,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 4,
        width: 3,
        style: 'slider',
      ),
    ],
  ),
  [
    const _Put('skRug', 5, 3, 0, cw: 'tangerine'),
    const _Put('skBed', 0, 0, 0, state: {'alt': true}, cw: 'bubblegum'),
    const _Put('skCratePurple', 2, 0, 0),
    const _Put('vtClockRadio', 2, 0, 0, cw: 'clearGrape'),
    const _Put('sgCdAcrylic', 2, 1, 0, cw: 'pink'),
    // The desk under the window.
    const _Put('skDoorDesk', 4, 0, 0),
    const _Put('skConeLamp', 4, 0, 0, state: _on, cw: 'limeVinyl'),
    const _Put('ctAllInOne', 5, 0, 0, cw: 'clearBlueberry'),
    const _Put('tpSlimCase', 7, 1, 0, cw: 'aqua'),
    const _Put('skChair', 5, 2, 2),
    // The TV on the right wall, the chairs facing it.
    const _Put('skCratePink', 11, 4, 0),
    const _Put('skCrt', 11, 4, 3, state: _on, cw: 'putty'),
    const _Put('skConsole', 10, 5, 3),
    const _Put('skGamepad', 9, 6, 3),
    const _Put('skBeanbagRing', 6, 4, 1, cw: 'pinkTeal'),
    const _Put('skBeanbagPear', 8, 7, 1, cw: 'acidLime'),
    // Music by the bed.
    const _Put('agBoomBall', 2, 5, 1, cw: 'limePurple'),
    const _Put('tpCassette', 3, 4, 0),
    const _Put('tpJewelCase', 3, 6, 0),
    // Storage on the left wall.
    const _Put('skBookcase', 0, 6, 1, cw: 'grapeSoda'),
    const _Put('skBookcase', 0, 7, 1, cw: 'grapeSoda'),
    const _Put('skPlant', 0, 6, 1),
    const _Put('books', 0, 7, 1),
    // Clothes and cans where they were left.
    const _Put('skHoodie', 2, 8, 0),
    const _Put('skSocks', 6, 8, 0),
    const _Put('skTee', 9, 3, 0),
    const _Put('sdCanOpen', 7, 2, 0, cw: 'tangerine'),
    const _Put('sdCanCrushed', 10, 8, 0, cw: 'tangerine'),
    const _Put('skPendant', 6, 4, 0, state: _off, cw: 'bubblegum'),
    // The walls.
    const _Put('grLights', 0, 0, 1, state: _on),
    const _Put('skPoster_skater', 0, 0, 0),
    const _Put('skSticker_star', 2, 0, 0),
    const _Put('skPoster_cat', 11, 0, 0),
    const _Put('skPoster_star', 11, 1, 3),
    const _Put('skPoster_bolt', 11, 3, 3),
    const _Put('dc_stickers', 11, 6, 3),
    const _Put('skSticker_sun', 11, 8, 3),
    const _Put('skPoster_bridge', 2, 9, 2),
    const _Put('skPoster_flame', 5, 9, 2),
    const _Put('skSticker_alien', 8, 9, 2),
  ],
);

/// A hi-fi and record listening den, 7 × 5.5 m, down a few steps: the
/// separates, turntable and reel-to-reel along the back between the
/// cubbies, the clear speakers up on one, records filed in cubbies down
/// the left wall with a bin and a stand in front, a leather beanbag and
/// a club chair on a round rug facing the music, the taped sofa on the
/// right wall for whoever is just hanging out, a crate of tapes and a
/// walkman by the door at the back, sleeves left out by the deck, a low
/// lamp and the valve radio's dial for light.
final RoomDesign listeningDenShowcase = _room(
  const RoomDesign(
    name: 'Listening den',
    width: 14,
    depth: 11,
    height: 2.4,
    floor: 'phBoardFloor',
    walls: 'phLeatherWall',
    ceiling: 'phBoardCeiling',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.back,
        at: 11,
        width: 2,
        style: 'slatted',
        hingeLeft: false,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 1,
        width: 2,
        style: 'glassBlock',
      ),
    ],
  ),
  [
    const _Put('skRug', 4, 3, 0, cw: 'rustSky'),
    // The music wall at the back.
    const _Put('skBookcase', 2, 0, 0, cw: 'cyanNavy'),
    const _Put('ctSpeakers', 2, 0, 0, cw: 'clearSmoke'),
    const _Put('crate', 3, 0, 0),
    const _Put('agHifiStack', 3, 0, 0, cw: 'graphite'),
    const _Put('vrTurntable', 4, 0, 0, cw: 'black'),
    const _Put('crate', 5, 0, 0),
    const _Put('vtReelDeck', 5, 0, 0, cw: 'silver'),
    const _Put('skBookcase', 6, 0, 0, cw: 'cyanNavy'),
    const _Put('vtValveRadio', 6, 0, 0, state: {'alt': true}, cw: 'blondeOak'),
    const _Put('sgCdTower', 7, 0, 0, cw: 'walnut'),
    // Records down the left wall.
    for (var z = 1; z <= 5; z++) _Put('skBookcase', 0, z, 1, cw: 'cyanNavy'),
    const _Put('skPlant', 0, 5, 1),
    const _Put('vrRecordBin', 1, 2, 1, cw: 'smoke'),
    const _Put('vrRecordStand', 1, 4, 1, cw: 'gold'),
    // Where you sit and listen.
    const _Put('skBeanbagLeather', 4, 4, 2, cw: 'oxblood'),
    const _Put('skBeanbagClub', 8, 3, 2, cw: 'graphite'),
    const _Put('crate', 7, 5, 0, cw: 'mustardPanel'),
    const _Put('skConeLamp', 7, 5, 0, state: _on, cw: 'mustardPanel'),
    // The sofa on the right wall.
    const _Put('grSofa', 12, 3, 3, cw: 'tangerine'),
    const _Put('skCratePink', 10, 5, 0, cw: 'grapeSoda'),
    const _Put('tpCdStack', 10, 5, 0, cw: 'smoke'),
    // Tapes by the door.
    const _Put('crate', 13, 0, 0),
    const _Put('ctWalkman', 13, 0, 0, cw: 'clearIce'),
    const _Put('sgTapeBox', 13, 1, 0, cw: 'grey'),
    // Left out on the floor.
    const _Put('vrRecordSleeve', 4, 1, 0, cw: 'kraft'),
    const _Put('vrInnerPaper', 5, 1, 0, cw: 'kraft'),
    const _Put('vrRecord', 3, 2, 0, cw: 'bone'),
    const _Put('vrSingle', 2, 7, 0, cw: 'pink'),
    const _Put('sdGlass', 9, 6, 0, cw: 'rootBeer'),
    const _Put('sdGlass', 3, 5, 0, cw: 'cherry'),
    const _Put('skPendant', 5, 4, 0, state: _off, cw: 'mustardPanel'),
    const _Put('skPendant', 11, 4, 0, cw: 'mustardPanel'),
    // The walls.
    const _Put('skPoster_bridge', 9, 0, 0),
    const _Put('skPoster_flame', 0, 7, 1),
    const _Put('skPoster_cat', 13, 4, 3),
  ],
);

/// A corner shop's stock room, 6.5 × 5 m: stock stacked on crates along
/// the back wall under the glass blocks and in a run down the middle,
/// an aisle either side, the old drinks machine pushed in at the back,
/// the staff lockers by the door through to the shop, the bench on the
/// right wall where the takings are counted, with its chair, the filing
/// cabinet and the notice board, a delivery half unpacked in front, and
/// a butt by the back door.
final RoomDesign stockRoomShowcase = _room(
  const RoomDesign(
    name: 'Corner shop stock room',
    width: 13,
    depth: 10,
    height: 2.8,
    floor: 'pkConcrete',
    walls: 'skaterPlaster',
    ceiling: 'phBoardCeiling',
    openings: [
      RoomOpening(
        id: 'backDoor',
        kind: OpeningKind.door,
        wall: RoomWall.back,
        at: 9,
        width: 2,
        style: 'steel',
        hingeLeft: false,
      ),
      RoomOpening(
        id: 'shopDoor',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 7,
        width: 2,
        style: 'entry',
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 2,
        width: 2,
        style: 'glassBlock',
      ),
    ],
  ),
  [
    // Stock along the back wall, on crates off the floor.
    const _Put('crate', 0, 0, 0),
    const _Put('tbCarton', 0, 0, 0, cw: 'teal'),
    const _Put('crate', 1, 0, 0, cw: 'mustardPanel'),
    const _Put('sdCase', 1, 0, 0, cw: 'kraft'),
    const _Put('crate', 2, 0, 0),
    const _Put('skCrateLime', 2, 0, 0, cw: 'rustSky'),
    const _Put('crate', 3, 0, 0, cw: 'mustardPanel'),
    const _Put('sdCase', 3, 0, 0, cw: 'lime'),
    const _Put('crate', 4, 0, 0),
    const _Put('skBox', 4, 0, 0, cw: 'mustardPanel'),
    const _Put('sdCase', 0, 1, 0, cw: 'tangerine'),
    // A run of stock down the middle, an aisle each side.
    const _Put('crate', 3, 4, 0),
    const _Put('sdCase', 3, 4, 0, cw: 'tangerine'),
    const _Put('crate', 4, 4, 0, cw: 'mustardPanel'),
    const _Put('tbCarton', 4, 4, 0, cw: 'violet'),
    const _Put('crate', 5, 4, 0),
    const _Put('skCratePink', 5, 4, 0, cw: 'mallTeal'),
    const _Put('crate', 6, 4, 0, cw: 'mustardPanel'),
    const _Put('sdCase', 6, 4, 0, cw: 'teal'),
    // The old drinks machine, waiting to go.
    const _Put('grVending', 6, 0, 0, state: _off, cw: 'cherryCola'),
    // The staff lockers by the shop door.
    const _Put('grLockers', 0, 4, 1, cw: 'rustSky'),
    // The bench where the takings are counted.
    const _Put('grWorkbench', 11, 3, 3, cw: 'rustSky'),
    const _Put('mnBrick', 12, 3, 0, cw: 'beigeBrick'),
    const _Put('mnLoose', 11, 4, 0, cw: 'beigeBrick'),
    const _Put('mnBundle', 12, 5, 0, cw: 'beigeBrick'),
    const _Put('sgTapeBox', 11, 6, 3, cw: 'grey'),
    const _Put('apOfficeChair', 10, 4, 1, cw: 'cyanNavy'),
    const _Put('apFiler', 12, 9, 3, cw: 'cyanNavy'),
    // A delivery half unpacked in front.
    const _Put('skBox', 4, 7, 0, cw: 'bubblegum'),
    const _Put('sdCase', 5, 7, 0, cw: 'kraft'),
    const _Put('sdCase', 5, 8, 0, cw: 'lime'),
    const _Put('tbCarton', 4, 8, 0, cw: 'tangerine'),
    const _Put('sdBottle2L', 6, 8, 0, cw: 'cherryCola'),
    const _Put('dc_spill', 7, 7, 0),
    const _Put('tbCigButt', 9, 2, 0),
    const _Put('skPendant', 4, 2, 0, cw: 'mustardPanel'),
    const _Put('skPendant', 9, 5, 0, cw: 'mustardPanel'),
    // The walls.
    const _Put('apNoticeBoard', 12, 7, 3, cw: 'mustardPanel'),
    const _Put('apKeyBoard', 12, 0, 0, cw: 'cyanNavy'),
    const _Put('dc_crack', 8, 0, 0),
  ],
);

/// A garage hangout in a double tin garage, 8 × 6 m: the left half is
/// the hangout (the taped sofa under the mural facing a little TV on a
/// crate, a beanbag and a crate table on a rug, the deck rack over it),
/// the right half is the bay behind the shutter, half up, kept clear
/// for whatever gets wheeled in, an oil spill and paint splat on its
/// floor. The bench on the back wall is where old radios get fixed (the
/// scope, a tray of valves, the boombox playing), records on crates
/// and the drinks machine beside it, the lockers, two arcade cabinets
/// and party lights down the right wall.
final RoomDesign garageHangoutShowcase = _room(
  const RoomDesign(
    name: 'Tin garage hangout',
    width: 16,
    depth: 12,
    height: 3.0,
    floor: 'pkConcrete',
    walls: 'pkCorrugated',
    ceiling: 'pkCorrugated',
    openings: [
      RoomOpening(
        id: 'shutter1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 8,
        width: 6,
        style: 'shutter',
        lift: 0.5,
      ),
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 8,
        width: 2,
        style: 'steel',
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 1,
        width: 2,
        style: 'round',
      ),
    ],
  ),
  [
    // The hangout.
    const _Put('skRug', 1, 2, 0, cw: 'mustardPanel'),
    const _Put('grMural', 0, 0, 0),
    const _Put('grSofa', 1, 0, 0, cw: 'limeVinyl'),
    const _Put('skCratePink', 2, 3, 0, cw: 'grapeSoda'),
    const _Put('sdCanOpen', 2, 3, 0, cw: 'graphite'),
    const _Put('skBeanbag', 5, 2, 3, cw: 'rustSky'),
    const _Put('crate', 2, 6, 0),
    const _Put('ctTv', 2, 6, 2, state: {'alt': true}, cw: 'clearBlueberry'),
    const _Put('skGamepad', 3, 4, 2),
    const _Put('skDeckRack', 0, 3, 1, cw: 'tangerine'),
    // Records and stuff on crates by the bench.
    const _Put('crate', 6, 0, 0),
    const _Put('vrRecordBin', 6, 0, 0, cw: 'lime'),
    const _Put('crate', 7, 0, 0, cw: 'cyanNavy'),
    const _Put('skCrateLime', 7, 0, 0, cw: 'tangerine'),
    const _Put('skBox', 5, 6, 0, cw: 'grapeSoda'),
    const _Put('grVending', 8, 0, 0, state: _on, cw: 'tangerine'),
    // The bench: fixing old radios with the boombox on.
    const _Put('grWorkbench', 10, 0, 0, cw: 'rustSky'),
    const _Put(
      'vtScopeBench',
      11,
      0,
      0,
      state: {'alt': true},
      cw: 'tealMustard',
    ),
    const _Put('vtValveTray', 12, 1, 0, cw: 'mustardTeal'),
    const _Put('obBoombox', 13, 0, 0, state: _on, cw: 'tangerine'),
    const _Put('skStool', 11, 2, 0, cw: 'mustardPanel'),
    // Down the right wall.
    const _Put('grLockers', 15, 3, 3, cw: 'mustardPanel'),
    const _Put('grArcade', 14, 7, 3, state: _on),
    const _Put('grArcadeAlt', 14, 9, 3, state: _on, cw: 'rustSky'),
    // The bay's floor, and what got dropped.
    const _Put('dc_spill', 10, 6, 0),
    const _Put('dc_splat', 12, 8, 0),
    const _Put('skHoodie', 6, 7, 0),
    const _Put('sdCanCrushed', 2, 10, 0, cw: 'graphite'),
    const _Put('sdCan', 4, 2, 0, cw: 'tealCopper'),
    const _Put('tbCigButt', 9, 4, 0),
    const _Put('tbCigButt', 13, 4, 0),
    const _Put('skPendant', 3, 3, 0, cw: 'mallTeal'),
    const _Put('skPendant', 11, 3, 0, cw: 'mallTeal'),
    const _Put('skPendant', 11, 8, 0, state: _off, cw: 'mallTeal'),
    // The walls.
    const _Put('grLights', 15, 6, 3, state: _on, cw: 'bubblegum'),
    const _Put('skDeck_alien', 9, 0, 0),
    const _Put('skPoster_flame', 14, 0, 0),
    const _Put('skSticker_bolt', 15, 0, 3),
    const _Put('dc_teal_drip', 0, 10, 1),
  ],
);

/// An arcade, 20 × 14 m: a row of uprights along the back wall under
/// strings of party lights, with stools pulled up and the drinks
/// machines at the end; an island of uprights back to back down the
/// middle, aisles all round; sit-down drivers in linked pairs down the
/// left wall, motorbikes and pods down the right; the motion sim in the
/// front corner behind its queue rope; the door on the left near the
/// front. What a busy evening leaves on the floor: cans, butts, coins.
final RoomDesign arcadeShowcase = _room(
  RoomDesign(
    name: 'Arcade',
    width: 40,
    depth: 28,
    height: 3.2,
    floor: 'pkRubber',
    walls: 'pkPaperStars',
    ceiling: 'phBoardCeiling',
    openings: const [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 22,
        width: 2,
        style: 'porthole',
      ),
    ],
  ),
  [
    // The back row.
    for (final (i, (type, cw)) in _backRow.indexed)
      _Put(type, 4 + i * 2, 0, 0, state: _on, cw: cw),
    const _Put('grVending', 30, 0, 0, state: _on, cw: 'cyanNavy'),
    const _Put('grVending', 32, 0, 0, state: _on, cw: 'tangerine'),
    const _Put('skStool', 5, 2, 0, cw: 'bubblegum'),
    const _Put('skStool', 9, 2, 0, cw: 'mustardPanel'),
    const _Put('skStool', 15, 2, 0, cw: 'cyanNavy'),
    const _Put('skStool', 21, 2, 0, cw: 'bubblegum'),
    // The island down the middle, back to back.
    for (final (i, (type, cw)) in _island.indexed) ...[
      _Put(type, 12 + i * 2, 9, 2, state: _on, cw: cw),
    ],
    for (final (i, (type, cw)) in _island.reversed.indexed) ...[
      _Put(type, 12 + i * 2, 11, 0, state: _on, cw: cw),
    ],
    // Drivers down the left wall, in linked pairs.
    const _Put('acDriverTealBlank', 0, 6, 1, state: _on),
    const _Put('acDriverBurgundyBlank', 0, 8, 1, state: _on),
    const _Put('acDriverTealBlank', 0, 13, 1, state: _on, cw: 'tangerine'),
    const _Put('acDriverBurgundyBlank', 0, 15, 1, state: _on, cw: 'cyanNavy'),
    // Bikes and pods down the right wall.
    const _Put('acBikeYellowBlank', 36, 5, 3, state: _on),
    const _Put('acBikeBlueBlank', 36, 7, 3, state: _on, cw: 'grapeSoda'),
    const _Put('acPodBlueBlank', 36, 11, 3, state: _on),
    const _Put('acPodRedBlank', 36, 15, 3, state: _on),
    // The motion sim in the front corner behind its rope.
    const _Put('acSimBlank', 33, 21, 3, state: _on, cw: 'cyanNavy'),
    const _Put('acStanchions', 29, 20, 1, cw: 'cherryCola'),
    const _Put('acStanchions', 29, 24, 1, cw: 'cherryCola'),
    // A busy evening's leavings.
    const _Put('mnCoins', 7, 3, 0, cw: 'copper'),
    const _Put('sdCanOpen', 19, 6, 0, cw: 'limeGold'),
    const _Put('tbCigButt', 26, 14, 0),
    const _Put('dc_spill', 22, 18, 0),
    // The walls.
    const _Put('grLights', 4, 0, 0, state: _on, cw: 'bubblegum'),
    const _Put('grLights', 12, 0, 0, state: _on, cw: 'mallTeal'),
    const _Put('grLights', 20, 0, 0, state: _on, cw: 'rustSky'),
  ],
);

/// The arcade's back row of uprights (type, colourway).
const _backRow = <(String, String?)>[
  ('grArcade', null),
  ('grArcadeAlt', null),
  ('acUprightBlank', 'grapeSoda'),
  ('grArcade', 'bubblegum'),
  ('grArcadeAlt', 'tangerine'),
  ('acUprightBlank', 'cherryCola'),
  ('grArcade', 'mustardPanel'),
  ('grArcadeAlt', 'rustSky'),
  ('acUprightBlank', 'mustardPanel'),
];

/// One side of the arcade's middle island (type, colourway).
const _island = <(String, String?)>[
  ('grArcadeAlt', 'mustardPanel'),
  ('grArcade', 'grapeSoda'),
  ('acUprightBlank', null),
  ('grArcade', null),
  ('grArcadeAlt', 'tangerine'),
];

/// The showcase rooms, in order.
List<RoomDesign> get showcaseRooms => [
  teenBedroomShowcase,
  listeningDenShowcase,
  stockRoomShowcase,
  garageHangoutShowcase,
  arcadeShowcase,
];
