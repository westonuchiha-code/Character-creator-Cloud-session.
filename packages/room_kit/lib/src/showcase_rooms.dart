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

/// A late-'90s teen bedroom: the bed in the back corner under fairy
/// lights, a crate for a nightstand with the clock radio, the door desk
/// under the window with the see-through computer and the phone, an
/// inflatable chair on the round rug facing the little TV and its
/// console, CDs by the bed, clothes dropped where they came off, posters
/// and stickers over every wall.
final RoomDesign teenBedroomShowcase = _room(
  const RoomDesign(
    name: 'Teen bedroom, 1999',
    width: 10,
    depth: 9,
    height: 2.5,
    floor: 'pkCarpet',
    walls: 'phPaperLilac',
    ceiling: 'phPaperCeiling',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.back,
        at: 7,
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
    const _Put('skRug', 4, 3, 0, cw: 'tangerine'),
    const _Put('skBed', 0, 0, 0, state: {'alt': true}, cw: 'bubblegum'),
    const _Put('skCratePurple', 2, 0, 0),
    const _Put('vtClockRadio', 2, 0, 0, cw: 'clearGrape'),
    // The desk under the window.
    const _Put('skDoorDesk', 3, 0, 0),
    const _Put('skConeLamp', 3, 0, 0, state: _on, cw: 'limeVinyl'),
    const _Put('ctAllInOne', 4, 0, 0, cw: 'clearBlueberry'),
    const _Put('tpSlimCase', 6, 1, 0, cw: 'aqua'),
    const _Put('skChair', 4, 2, 2),
    // The TV corner.
    const _Put('skCratePink', 9, 3, 0),
    const _Put('skCrt', 9, 3, 3, state: _on, cw: 'putty'),
    const _Put('skConsole', 8, 4, 3),
    const _Put('skGamepad', 7, 5, 3),
    const _Put('skBeanbagRing', 4, 4, 1, cw: 'pinkTeal'),
    // CDs and music by the bed.
    const _Put('sgCdAcrylic', 2, 1, 0, cw: 'pink'),
    const _Put('agBoomBall', 2, 4, 1, cw: 'limePurple'),
    const _Put('tpJewelCase', 3, 5, 0),
    const _Put('tpCassette', 3, 3, 0),
    const _Put('sdCanOpen', 6, 6, 0, cw: 'tangerine'),
    const _Put('sdCanCrushed', 7, 7, 0, cw: 'tangerine'),
    // Storage on the left wall.
    const _Put('skBookcase', 0, 6, 1, cw: 'grapeSoda'),
    const _Put('skBookcase', 0, 7, 1, cw: 'grapeSoda'),
    const _Put('skPlant', 0, 6, 1),
    const _Put('books', 0, 7, 1),
    // Clothes where they came off.
    const _Put('skHoodie', 2, 6, 0),
    const _Put('skSocks', 6, 7, 0),
    const _Put('skTee', 8, 2, 0),
    const _Put('skPendant', 4, 4, 0, state: _off, cw: 'bubblegum'),
    // The walls.
    const _Put('grLights', 0, 0, 1, state: _on),
    const _Put('skPoster_skater', 0, 0, 0),
    const _Put('skSticker_star', 2, 0, 0),
    const _Put('skPoster_cat', 9, 0, 0),
    const _Put('skSticker_sun', 9, 6, 3),
    const _Put('skPoster_star', 9, 1, 3),
    const _Put('skPoster_bolt', 9, 3, 3),
    const _Put('dc_stickers', 9, 4, 3),
    const _Put('skPoster_bridge', 2, 8, 2),
    const _Put('skPoster_flame', 5, 8, 2),
    const _Put('skSticker_alien', 7, 8, 2),
  ],
);

/// A hi-fi and record listening den: the separates on a crate and the
/// turntable between the cubbies at the back, the clear speakers up on
/// the cubby, the reel-to-reel on its own crate, records filed in the
/// cubbies down the left wall and in a bin and on a stand in front of
/// them, a leather beanbag and a club chair on a round rug facing the
/// music, sleeves and records left out on the floor round them, one
/// low lamp and the valve radio's dial for light.
final RoomDesign listeningDenShowcase = _room(
  const RoomDesign(
    name: 'Listening den',
    width: 8,
    depth: 7,
    height: 2.4,
    floor: 'phBoardFloor',
    walls: 'phLeatherWall',
    ceiling: 'phBoardCeiling',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.right,
        at: 4,
        width: 2,
        style: 'slatted',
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
    const _Put('skRug', 2, 2, 0, cw: 'rustSky'),
    // The music wall at the back.
    const _Put('skBookcase', 1, 0, 0, cw: 'cyanNavy'),
    const _Put('ctSpeakers', 1, 0, 0, cw: 'clearSmoke'),
    const _Put('crate', 2, 0, 0),
    const _Put('agHifiStack', 2, 0, 0, cw: 'graphite'),
    const _Put('vrTurntable', 3, 0, 0, cw: 'black'),
    const _Put('crate', 4, 0, 0),
    const _Put('vtReelDeck', 4, 0, 0, cw: 'silver'),
    const _Put('skBookcase', 5, 0, 0, cw: 'cyanNavy'),
    const _Put('vtValveRadio', 5, 0, 0, state: {'alt': true}, cw: 'blondeOak'),
    const _Put('sgCdTower', 6, 0, 0, cw: 'walnut'),
    // Records down the left wall.
    const _Put('skBookcase', 0, 1, 1, cw: 'cyanNavy'),
    const _Put('skBookcase', 0, 2, 1, cw: 'cyanNavy'),
    const _Put('skBookcase', 0, 3, 1, cw: 'cyanNavy'),
    const _Put('skPlant', 0, 3, 1),
    const _Put('vrRecordBin', 1, 2, 1, cw: 'smoke'),
    const _Put('vrRecordStand', 1, 4, 1, cw: 'gold'),
    // Where you sit and listen.
    const _Put('skBeanbagLeather', 2, 3, 2, cw: 'oxblood'),
    const _Put('skBeanbagClub', 5, 2, 2, cw: 'graphite'),
    const _Put('crate', 5, 4, 0, cw: 'mustardPanel'),
    const _Put('skConeLamp', 5, 4, 0, state: _on, cw: 'mustardPanel'),
    // Left out on the floor.
    const _Put('vrRecordSleeve', 3, 2, 0, cw: 'kraft'),
    const _Put('vrInnerPaper', 4, 2, 0, cw: 'kraft'),
    const _Put('vrRecord', 2, 2, 0, cw: 'bone'),
    const _Put('vrRecordSleeve', 4, 6, 0, state: {'alt': true}),
    const _Put('vrSingle', 2, 6, 0, cw: 'pink'),
    const _Put('sdGlass', 5, 5, 0, cw: 'rootBeer'),
    const _Put('sdGlass', 1, 3, 0, cw: 'cherry'),
    const _Put('skPendant', 3, 3, 0, state: _off, cw: 'mustardPanel'),
    // The walls.
    const _Put('skPoster_bridge', 7, 0, 0),
    const _Put('skPoster_flame', 0, 5, 1),
    const _Put('skPoster_cat', 7, 3, 3),
  ],
);

/// A corner shop's back room: stock stacked on crates along the back
/// wall under the glass blocks, the old drinks machine pushed in beside
/// them, the staff lockers by the door through to the shop, the bench
/// on the right wall where the till's takings are counted, with its
/// chair, the filing cabinet and the notice board, a delivery half
/// unpacked in the middle of the floor, and a butt by the back door.
final RoomDesign stockRoomShowcase = _room(
  const RoomDesign(
    name: 'Corner shop stock room',
    width: 10,
    depth: 8,
    height: 2.8,
    floor: 'pkConcrete',
    walls: 'skaterPlaster',
    ceiling: 'phBoardCeiling',
    openings: [
      RoomOpening(
        id: 'backDoor',
        kind: OpeningKind.door,
        wall: RoomWall.back,
        at: 7,
        width: 2,
        style: 'steel',
        hingeLeft: false,
      ),
      RoomOpening(
        id: 'shopDoor',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 5,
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
    const _Put('crate', 0, 1, 0),
    const _Put('sdCase', 0, 1, 0, cw: 'tangerine'),
    const _Put('crate', 1, 1, 0),
    const _Put('skBox', 1, 1, 0, cw: 'mustardPanel'),
    const _Put('sdCase', 2, 1, 0, cw: 'teal'),
    const _Put('tbCarton', 3, 1, 0, cw: 'violet'),
    // The old drinks machine, waiting to go.
    const _Put('grVending', 4, 0, 0, state: _off, cw: 'cherryCola'),
    // The staff lockers by the shop door.
    const _Put('grLockers', 0, 2, 1, cw: 'rustSky'),
    // The bench where the takings are counted.
    const _Put('grWorkbench', 8, 2, 3, cw: 'rustSky'),
    const _Put('mnBrick', 9, 2, 0, cw: 'beigeBrick'),
    const _Put('mnLoose', 8, 3, 0, cw: 'beigeBrick'),
    const _Put('mnBundle', 9, 4, 0, cw: 'beigeBrick'),
    const _Put('sgTapeBox', 8, 5, 3, cw: 'grey'),
    const _Put('apOfficeChair', 7, 3, 1, cw: 'cyanNavy'),
    const _Put('apFiler', 9, 7, 3, cw: 'cyanNavy'),
    // A delivery half unpacked.
    const _Put('skBox', 4, 4, 0, cw: 'bubblegum'),
    const _Put('sdCase', 5, 4, 0, cw: 'kraft'),
    const _Put('sdCase', 5, 3, 0, cw: 'lime'),
    const _Put('tbCarton', 4, 3, 0, cw: 'tangerine'),
    const _Put('sdCan', 3, 4, 0, cw: 'limeGold'),
    const _Put('sdBottle2L', 6, 5, 0, cw: 'cherryCola'),
    const _Put('dc_spill', 3, 5, 0),
    const _Put('tbCigButt', 7, 2, 0),
    const _Put('sdCanCrushed', 2, 6, 0),
    const _Put('skPendant', 5, 3, 0, cw: 'mustardPanel'),
    // The walls.
    const _Put('apNoticeBoard', 9, 5, 3, cw: 'mustardPanel'),
    const _Put('apKeyBoard', 9, 0, 0, cw: 'cyanNavy'),
    const _Put('dc_crack', 6, 0, 0),
    const _Put('skPoster_bolt', 0, 7, 1),
  ],
);

/// A garage hangout in a tin garage: the shutter half up, the bench on
/// the back wall where old radios get fixed (the scope, a tray of valves,
/// the boombox playing), a stool at it, the mural and crates of records
/// in the back corner, the taped sofa along the left wall under the deck
/// rack facing a little TV on a crate, a beanbag and a crate table on a
/// rug between, party lights strung along the right wall past the
/// window, cans and a hoodie dropped where people sat.
final RoomDesign garageHangoutShowcase = _room(
  const RoomDesign(
    name: 'Tin garage hangout',
    width: 12,
    depth: 8,
    height: 3.0,
    floor: 'pkConcrete',
    walls: 'pkCorrugated',
    ceiling: 'pkCorrugated',
    openings: [
      RoomOpening(
        id: 'shutter1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 3,
        width: 6,
        style: 'shutter',
        lift: 0.5,
      ),
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 1,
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
    const _Put('skRug', 2, 3, 0, cw: 'mustardPanel'),
    // The back corner: the mural, records and stuff on crates.
    const _Put('grMural', 0, 0, 0),
    const _Put('crate', 2, 0, 0),
    const _Put('vrRecordBin', 2, 0, 0, cw: 'lime'),
    const _Put('crate', 3, 0, 0, cw: 'cyanNavy'),
    const _Put('skCrateLime', 3, 0, 0, cw: 'tangerine'),
    const _Put('skBox', 4, 0, 0, cw: 'grapeSoda'),
    // The bench: fixing old radios with the boombox on.
    const _Put('grWorkbench', 7, 0, 0, cw: 'rustSky'),
    const _Put(
      'vtScopeBench',
      8,
      0,
      0,
      state: {'alt': true},
      cw: 'tealMustard',
    ),
    const _Put('vtValveTray', 9, 1, 0, cw: 'mustardTeal'),
    const _Put('obBoombox', 10, 0, 0, state: _on, cw: 'tangerine'),
    const _Put('skStool', 8, 2, 0, cw: 'mustardPanel'),
    // The sofa corner.
    const _Put('grSofa', 0, 3, 1, cw: 'limeVinyl'),
    const _Put('skCratePink', 3, 4, 0, cw: 'grapeSoda'),
    const _Put('sdCanOpen', 3, 4, 0, cw: 'graphite'),
    const _Put('skBeanbag', 4, 5, 1, cw: 'rustSky'),
    const _Put('crate', 6, 4, 0),
    const _Put('ctTv', 6, 4, 3, state: {'alt': true}, cw: 'clearBlueberry'),
    const _Put('skGamepad', 5, 4, 3),
    // Dropped where people sat.
    const _Put('sdCanCrushed', 1, 7, 0, cw: 'graphite'),
    const _Put('sdCan', 5, 3, 0, cw: 'tealCopper'),
    const _Put('skHoodie', 9, 6, 0),
    const _Put('tbCigButt', 9, 4, 0),
    const _Put('tbCigButt', 10, 5, 0),
    const _Put('dc_spill', 8, 5, 0),
    const _Put('skPendant', 3, 4, 0, cw: 'mallTeal'),
    const _Put('skPendant', 8, 2, 0, state: _off, cw: 'mallTeal'),
    // The walls.
    const _Put('grLights', 11, 3, 3, state: _on, cw: 'bubblegum'),
    const _Put('skDeckRack', 0, 3, 1, cw: 'tangerine'),
    const _Put('skDeck_alien', 6, 0, 0),
    const _Put('skPoster_flame', 11, 0, 0),
    const _Put('skSticker_bolt', 11, 0, 3),
    const _Put('dc_teal_drip', 0, 6, 1),
  ],
);

/// A small arcade corner: a row of uprights along the back under two
/// strings of party lights with the drinks machine at the end, a stool
/// pulled up to three of them, two sit-down drivers side by side down
/// the left wall, two motorbikes down the right, the queue rope by the
/// door, and what a busy evening leaves on the floor: cans, butts and a
/// dropped stack of coins. The screens light the room.
final RoomDesign arcadeCornerShowcase = _room(
  const RoomDesign(
    name: 'Arcade corner',
    width: 12,
    depth: 10,
    height: 2.8,
    floor: 'pkRubber',
    walls: 'pkPaperStars',
    ceiling: 'phBoardCeiling',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.right,
        at: 7,
        width: 2,
        style: 'porthole',
      ),
    ],
  ),
  [
    // The uprights along the back.
    const _Put('grArcade', 0, 0, 0, state: _on),
    const _Put('grArcadeAlt', 2, 0, 0, state: _on),
    const _Put('acUprightBlank', 4, 0, 0, state: _on, cw: 'grapeSoda'),
    const _Put('grArcade', 6, 0, 0, state: _on, cw: 'bubblegum'),
    const _Put('grArcadeAlt', 8, 0, 0, state: _off, cw: 'tangerine'),
    const _Put('grVending', 10, 0, 0, state: _on, cw: 'cyanNavy'),
    const _Put('skStool', 1, 2, 0, cw: 'bubblegum'),
    const _Put('skStool', 4, 2, 0, cw: 'mustardPanel'),
    const _Put('skStool', 7, 2, 0, cw: 'cyanNavy'),
    // Drivers down the left wall, bikes down the right.
    const _Put('acDriverTealBlank', 0, 3, 1, state: _on),
    const _Put('acDriverBurgundyBlank', 0, 5, 1, state: _on),
    const _Put('acBikeYellowBlank', 8, 3, 3, state: _on),
    const _Put('acBikeBlueBlank', 8, 5, 3, state: _on, cw: 'grapeSoda'),
    // The queue rope by the door.
    const _Put('acStanchions', 5, 8, 0, cw: 'cherryCola'),
    // A busy evening's leavings.
    const _Put('mnCoins', 5, 2, 0, cw: 'copper'),
    const _Put('sdCanOpen', 6, 4, 0, cw: 'limeGold'),
    const _Put('sdCanCrushed', 5, 6, 0, cw: 'tangerine'),
    const _Put('sdCan', 11, 2, 0, cw: 'tealCopper'),
    const _Put('tbCigButt', 3, 7, 0),
    const _Put('tbCigButt', 7, 7, 0),
    const _Put('tbCigButt', 2, 2, 0),
    const _Put('dc_spill', 4, 5, 0),
    // The walls.
    const _Put('grLights', 0, 0, 0, state: _on, cw: 'bubblegum'),
    const _Put('grLights', 5, 0, 0, state: _on, cw: 'mallTeal'),
    const _Put('skPoster_star', 0, 8, 1),
    const _Put('dc_stickers', 11, 0, 3),
    const _Put('skPoster_bolt', 11, 3, 3),
    const _Put('dc_cyan_tag', 0, 0, 1),
  ],
);

/// The showcase rooms, in order.
List<RoomDesign> get showcaseRooms => [
  teenBedroomShowcase,
  listeningDenShowcase,
  stockRoomShowcase,
  garageHangoutShowcase,
  arcadeCornerShowcase,
];
