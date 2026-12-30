/// Six ready-made rooms: a small apartment's living room, an office
/// lobby with its doors, a bedroom, the skater bedroom, the kitchen and
/// the garage hangout. (`samples/*.room.json` are these,
/// written out by test/samples_test.dart.)
library;

import 'battle_places.dart';
import 'beach_snow_samples.dart';
import 'design.dart';
import 'forest_sample.dart';
import 'heights_sample.dart';
import 'industrial_sample.dart';
import 'arena_samples.dart';
import 'junkyard_sample.dart';
import 'outdoor_sample.dart';
import 'pond_sample.dart';
import 'road_sample.dart';
import 'town_edge_sample.dart';
import 'sky_track_sample.dart';
import 'yard_sample.dart';
import 'track_sample.dart';
import 'rules.dart';
import 'jrpg_rooms.dart';
import 'platform_hall.dart';
import 'showcase_rooms.dart';

export 'battle_places.dart'
    show
        battlePlaces,
        battlePlaceHugeClear,
        battlePlacesMissed,
        desertRoadBattle,
        greatHallBattle,
        townStreetBattle;
export 'forest_sample.dart' show forestSample;
export 'heights_sample.dart' show sunkenHallSample;
export 'yard_sample.dart' show castleYardSample;
export 'industrial_sample.dart' show industrialSample;
export 'arena_samples.dart'
    show arenaSamplesMissed, bangerSample, drainedPoolSample;
export 'junkyard_sample.dart'
    show junkyardSample, junkyardSampleMissed, junkyardWreckSpots;
export 'outdoor_sample.dart' show meadowHollowSample;
export 'pond_sample.dart' show boatPondSample;
export 'beach_snow_samples.dart' show beachTownSample, snowTownSample;
export 'town_edge_sample.dart' show townEdgeSample;
export 'road_sample.dart' show interchangeSample, roadSample, townStreetsSample;
export 'track_sample.dart' show trackSample, sampleCircuit;
export 'sky_track_sample.dart' show skyTrackSample, sampleSkyTrack;
export 'jrpg_rooms.dart';
export 'showcase_rooms.dart';

/// Places each of [items] (type, x, z, turn, state) in turn: a sample
/// that does not fit is a mistake here, so it throws.
RoomDesign _fill(
  RoomDesign d,
  List<(String, int, int, int, Map<String, Object?>?)> items, {
  int level = 0,
}) {
  for (final (type, x, z, turn, state) in items) {
    final (next, problem) = placeObject(
      d,
      type,
      x,
      z,
      turn,
      state: state,
      level: level,
    );
    if (next == null) {
      throw StateError('${d.name}: $type at $x, $z: $problem');
    }
    d = next;
  }
  return d;
}

/// The cells from ([x0], [z0]) up to ([x1], [z1]) (not taking those).
Set<(int, int)> _block(int x0, int z0, int x1, int z1) => {
  for (var x = x0; x < x1; x++)
    for (var z = z0; z < z1; z++) (x, z),
};

/// An L-shaped loft (bigger spaces): the front right quarter is not
/// floor, so the walls turn an inner corner; a door and a window sit on
/// the inner walls. Bed and wardrobe at the back, a TV corner round the
/// rug, a dining table in the front leg.
final RoomDesign lShapedSample = _fill(
  RoomDesign(
    name: 'L-shaped loft',
    width: 16,
    depth: 14,
    height: 2.8,
    floor: 'oak',
    walls: 'cream',
    ceiling: 'whitePlaster',
    cut: _block(9, 7, 16, 14),
    openings: const [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        line: 7,
        at: 13,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        line: 9,
        at: 9,
        width: 3,
      ),
      RoomOpening(
        id: 'window2',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 9,
        width: 3,
      ),
      RoomOpening(
        id: 'door2',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 9,
      ),
    ],
  ),
  [
    ('bed', 1, 1, 0, null),
    ('wardrobe', 5, 0, 0, null),
    ('rug', 9, 2, 0, null),
    ('armchair', 13, 2, 3, null),
    ('tvStand', 9, 6, 2, null),
    ('plant', 15, 0, 0, null),
    ('table', 2, 9, 0, null),
    ('chair', 3, 8, 0, null),
    ('chair', 3, 11, 2, null),
    ('floorLamp', 7, 12, 0, null),
    ('skWallShelf', 8, 12, 3, null),
  ],
);

/// A big hall (bigger spaces: 32 × 24 m, 6 m high, a mall's size): a
/// shutter and doors at the front, a front desk, arcades and a vending
/// machine along the back, planters down the middle, seats round them.
final RoomDesign bigHallSample = _fill(
  const RoomDesign(
    name: 'Big hall',
    width: 64,
    depth: 48,
    height: 6.0,
    floor: 'marble',
    walls: 'white',
    ceiling: 'ceilingTiles',
    openings: [
      RoomOpening(
        id: 'shutter1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 28,
        width: 6,
        style: 'shutter',
        lift: 1,
      ),
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 10,
        style: 'entry',
      ),
      RoomOpening(
        id: 'door2',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 52,
        style: 'entry',
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.left,
        at: 10,
        width: 4,
        style: 'factory',
      ),
      RoomOpening(
        id: 'window2',
        kind: OpeningKind.window,
        wall: RoomWall.left,
        at: 30,
        width: 4,
        style: 'factory',
      ),
      RoomOpening(
        id: 'window3',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 10,
        width: 4,
        style: 'factory',
      ),
      RoomOpening(
        id: 'window4',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 30,
        width: 4,
        style: 'factory',
      ),
    ],
  ),
  [
    ('counter', 30, 20, 0, null),
    ('grArcade', 20, 0, 0, null),
    ('grArcadeAlt', 22, 0, 0, null),
    ('grArcade', 24, 0, 0, null),
    ('grVending', 40, 0, 0, null),
    ('grVending', 42, 0, 0, null),
    ('plant', 12, 12, 0, null),
    ('plant', 24, 12, 0, null),
    ('plant', 40, 12, 0, null),
    ('plant', 52, 12, 0, null),
    ('plant', 12, 32, 0, null),
    ('plant', 24, 32, 0, null),
    ('plant', 40, 32, 0, null),
    ('plant', 52, 32, 0, null),
    ('chair', 13, 12, 3, null),
    ('chair', 25, 12, 3, null),
    ('chair', 39, 12, 1, null),
    ('chair', 51, 12, 1, null),
    ('chair', 13, 32, 3, null),
    ('chair', 25, 32, 3, null),
    ('chair', 39, 32, 1, null),
    ('chair', 51, 32, 1, null),
    ('table', 4, 24, 0, null),
    ('table', 57, 24, 0, null),
    ('floorLamp', 2, 2, 0, null),
    ('floorLamp', 61, 2, 0, null),
    ('crate', 60, 44, 0, null),
    ('crate', 61, 44, 0, null),
  ],
);

/// An outdoor yard (bigger spaces): grass inside a 1 m hedge with a
/// gateway at the front, under a clear sky: a picnic table, plants,
/// crates and a beanbag.
final RoomDesign yardSample = _fill(
  const RoomDesign(
    name: 'Back yard',
    width: 24,
    depth: 20,
    floor: 'grass',
    walls: 'hedge',
    outdoor: true,
    backdrop: AreaBackdrop.hills,
    fence: 1.0,
    openings: [
      RoomOpening(
        id: 'gate1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 10,
        width: 4,
      ),
    ],
  ),
  [
    ('table', 10, 8, 0, null),
    ('chair', 11, 7, 0, null),
    ('chair', 11, 10, 2, null),
    ('plant', 1, 1, 0, null),
    ('plant', 22, 1, 0, null),
    ('skPlant', 1, 17, 0, null),
    ('crate', 20, 15, 0, null),
    ('crate', 21, 15, 0, null),
    ('skBeanbag', 4, 8, 0, null),
  ],
);

/// A mezzanine (bigger spaces): a 5 m high brick loft with a deck along
/// the back, 2.6 m up, reached by stairs and by a ramp; a front desk
/// under the deck, a beanbag corner and a lamp on it.
final RoomDesign mezzanineSample = _fill(
  _fill(
    const RoomDesign(
      name: 'Mezzanine',
      width: 24,
      depth: 20,
      height: 5.0,
      floor: 'oak',
      walls: 'brick',
      ceiling: 'beams',
      openings: [
        RoomOpening(
          id: 'door1',
          kind: OpeningKind.door,
          wall: RoomWall.left,
          at: 14,
        ),
        RoomOpening(
          id: 'window1',
          kind: OpeningKind.window,
          wall: RoomWall.front,
          at: 8,
          width: 3,
        ),
      ],
      decks: [
        RoomDeck(
          id: 'deck1',
          x: 0,
          z: 0,
          width: 24,
          depth: 6,
          height: 2.6,
          stairs: [
            RoomStair(id: 'stairs1', side: RoomWall.front, at: 4, width: 3),
            RoomStair(
              id: 'ramp1',
              ramp: true,
              side: RoomWall.front,
              at: 17,
              width: 3,
            ),
          ],
        ),
      ],
    ),
    [
      ('counter', 9, 1, 0, null),
      ('rug', 9, 9, 0, null),
      ('armchair', 10, 13, 2, null),
      ('plant', 22, 18, 0, null),
      ('floorLamp', 1, 18, 0, null),
    ],
  ),
  [
    ('skBeanbag', 10, 1, 0, null),
    ('skBeanbag', 13, 1, 0, null),
    ('floorLamp', 0, 0, 0, null),
    ('skPlant', 23, 0, 0, null),
  ],
  level: 1,
);

final RoomDesign livingRoomSample = _fill(
  const RoomDesign(
    name: 'Living room',
    width: 12,
    depth: 10,
    height: 2.6,
    floor: 'oak',
    walls: 'cream',
    ceiling: 'whitePlaster',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 6,
        width: 2,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 2,
        width: 3,
      ),
      RoomOpening(
        id: 'window2',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 7,
        width: 3,
      ),
    ],
  ),
  [
    ('rug', 4, 4, 0, null),
    ('sofa', 4, 1, 0, null),
    ('table', 5, 4, 0, null),
    ('mug', 6, 4, 0, null),
    ('tvStand', 4, 8, 2, null),
    ('tv', 4, 8, 2, null),
    ('smallPlant', 6, 8, 0, null),
    ('floorLamp', 9, 1, 0, null),
    ('armchair', 9, 4, 3, null),
    ('shelf', 0, 2, 1, null),
    ('books', 0, 2, 1, null),
    ('plant', 11, 0, 0, null),
  ],
);

final RoomDesign officeLobbySample = _fill(
  const RoomDesign(
    name: 'Office lobby',
    width: 16,
    depth: 12,
    height: 3.2,
    floor: 'marble',
    walls: 'officeGrey',
    ceiling: 'ceilingTiles',
    openings: [
      RoomOpening(
        id: 'entrance',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 4,
        width: 2,
      ),
      RoomOpening(
        id: 'offices',
        kind: OpeningKind.door,
        wall: RoomWall.back,
        at: 12,
        width: 2,
        hingeLeft: false,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 2,
        width: 3,
      ),
      RoomOpening(
        id: 'window2',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 7,
        width: 3,
      ),
    ],
  ),
  [
    ('counter', 6, 2, 0, null),
    ('chair', 7, 1, 0, null),
    ('tableLamp', 9, 2, 0, null),
    ('mug', 6, 2, 0, null),
    ('rug', 6, 7, 0, null),
    ('bench', 10, 8, 3, null),
    ('bench', 4, 8, 1, null),
    ('plant', 1, 1, 0, null),
    ('plant', 14, 1, 0, null),
    ('floorLamp', 14, 10, 0, null),
    ('table', 1, 9, 0, null),
    ('books', 2, 9, 0, null),
  ],
);

final RoomDesign bedroomSample = _fill(
  const RoomDesign(
    name: 'Bedroom',
    width: 10,
    depth: 10,
    height: 2.5,
    floor: 'blueCarpet',
    walls: 'stripes',
    ceiling: 'whitePlaster',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.right,
        at: 6,
        width: 2,
        open: true,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 6,
        width: 3,
      ),
    ],
  ),
  [
    ('bed', 1, 0, 0, null),
    ('crate', 4, 0, 0, null),
    ('tableLamp', 4, 0, 0, {'on': true}),
    ('desk', 6, 0, 0, {'open': true}),
    ('books', 8, 0, 0, null),
    ('chair', 7, 2, 2, null),
    ('wardrobe', 0, 6, 1, null),
    ('rug', 3, 5, 0, null),
    ('plant', 9, 9, 0, null),
  ],
);

/// The ready-made rooms, as the Load screen lists them.
/// The skater bedroom (after the owner's concept pack's room.png): a
/// bed under graffiti, a cubby, a CRT on a crate, a beanbag on a round
/// rug, a door desk under the window, decks and posters on the walls, a
/// pendant over the middle, clothes on the floor.
final RoomDesign skaterBedroomSample = _fill(
  const RoomDesign(
    name: 'Skater bedroom',
    width: 9,
    depth: 8,
    height: 2.6,
    floor: 'skaterOak',
    walls: 'skaterTeal',
    ceiling: 'skaterPlaster',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 5,
        width: 2,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 2,
        width: 3,
      ),
    ],
  ),
  [
    ('skRug', 2, 3, 0, null),
    ('skBed', 0, 0, 0, null),
    ('skBookcase', 2, 0, 0, null),
    ('skPlant', 2, 0, 0, null),
    ('skCratePink', 5, 0, 0, null),
    ('skCrt', 5, 0, 0, null),
    ('skConsole', 4, 1, 0, null),
    ('skGamepad', 4, 2, 0, null),
    ('skBeanbag', 3, 3, 0, null),
    ('skDoorDesk', 7, 2, 3, null),
    ('skStool', 6, 3, 0, null),
    ('skConeLamp', 8, 5, 0, null),
    ('skBox', 8, 6, 0, null),
    ('skCratePurple', 6, 0, 0, null),
    ('skCrateLime', 6, 0, 0, null),
    ('skChair', 6, 7, 0, null),
    ('skHoodie', 3, 6, 0, null),
    ('skTee', 5, 6, 0, null),
    ('skSocks', 2, 7, 0, null),
    ('skPendant', 4, 4, 0, null),
    ('skWallShelf', 0, 0, 0, null),
    ('skDeckRack', 2, 0, 0, null),
    ('skPoster_flame', 5, 0, 0, null),
    ('skPoster_skater', 6, 0, 0, null),
    ('skSticker_star', 8, 0, 0, null),
    ('skGraffiti', 0, 1, 1, null),
    ('skSticker_alien', 0, 4, 1, null),
    ('skPoster_cat', 8, 0, 3, null),
    ('skSticker_bolt', 8, 1, 3, null),
    ('skPoster_bolt', 8, 5, 3, null),
    ('skPoster_star', 8, 6, 3, null),
    ('skPoster_bridge', 6, 7, 2, null),
    ('skSticker_sun', 3, 7, 2, null),
  ],
);

/// The kitchen (after the owner's second pack's Kitchen/room.png): the
/// fridge, the range with its kettle and the sink along the back wall,
/// the jar shelves over the sink, decks beside them, the yellow table on
/// a round rug with two odd chairs, the pendant over it, a planter in
/// the corner, the taped window on the right. Kitchen tiles with their
/// border band on the walls, yellow linoleum on the floor.
final RoomDesign kitchenSample = _fill(
  const RoomDesign(
    name: 'Kitchen',
    width: 10,
    depth: 8,
    height: 2.8,
    floor: 'pkLinoleum',
    walls: 'pkKitchenBorder',
    ceiling: 'skaterPlaster',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 5,
        width: 2,
        style: 'entry',
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 2,
        width: 3,
        style: 'taped',
      ),
    ],
  ),
  [
    ('skRug', 4, 3, 0, null),
    ('ktFridge', 0, 0, 0, null),
    ('ktRange', 2, 0, 0, null),
    ('ktKettle', 2, 0, 0, null),
    ('ktSink', 4, 0, 0, null),
    ('ktJarShelves', 4, 0, 0, null),
    ('ktTable', 5, 4, 0, null),
    ('ktSchoolChair', 4, 4, 1, null),
    ('ktWoodChair', 7, 5, 3, null),
    ('skPendant', 5, 4, 0, null),
    ('ktPlanter', 9, 0, 0, null),
    ('skPlant', 9, 3, 0, null),
    ('skDeck_star', 6, 0, 0, null),
    ('skDeck_alien', 7, 0, 0, null),
    ('skDeck_wave', 8, 0, 0, null),
    ('skPoster_skater', 0, 2, 1, null),
    ('skPoster_flame', 0, 4, 1, null),
    ('skPoster_bolt', 9, 1, 3, null),
    ('skSticker_star', 9, 5, 3, null),
    ('skPoster_cat', 9, 6, 3, null),
  ],
);

/// The garage hangout (after the pack's Garage/room.png): lockers along
/// the left wall facing in, the sofa under the mural, both arcades and
/// the vending machine at the back right, the workbench along the right
/// wall under the window with the spray kit on it, a rug, a beanbag and
/// a crate table in the middle, party lights over the lockers, paint
/// splatted on the floor and dripping down the wall. Painted brick,
/// spattered concrete, a corrugated ceiling; the front shutter half up,
/// the factory window on the right.
final RoomDesign garageSample = _fill(
  const RoomDesign(
    name: 'Garage hangout',
    width: 12,
    depth: 10,
    height: 3.0,
    floor: 'pkConcrete',
    walls: 'pkPaintedBrick',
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
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.right,
        at: 1,
        width: 4,
        style: 'factory',
      ),
    ],
  ),
  [
    ('skRug', 3, 3, 0, null),
    ('grLockers', 0, 1, 1, null),
    ('grSofa', 2, 0, 0, null),
    ('grMural', 1, 0, 0, null),
    ('grArcade', 6, 0, 0, null),
    ('grArcadeAlt', 8, 0, 0, null),
    ('grVending', 10, 0, 0, null),
    ('grWorkbench', 10, 4, 3, null),
    ('grSprayKit', 11, 4, 3, null),
    ('grLights', 0, 4, 1, null),
    ('skBeanbag', 6, 3, 0, null),
    ('skCratePink', 4, 4, 0, null),
    ('skCrateLime', 1, 6, 0, null),
    ('skPlant', 0, 0, 0, null),
    ('skStool', 9, 5, 0, null),
    ('skPendant', 4, 4, 0, null),
    ('skSticker_alien', 0, 0, 0, null),
    ('skPoster_star', 7, 0, 0, null),
    ('skPoster_flame', 9, 0, 0, null),
    ('skPoster_bolt', 11, 6, 3, null),
    ('dc_splat', 1, 7, 0, null),
    ('dc_spill', 8, 7, 0, null),
    ('dc_pink_drip', 11, 7, 3, null),
  ],
);

/// The RiverFlair fun park (our homage to a 1990s mall's indoor park): a
/// 30 × 24 m hall, 7 m high. At the back the biplane ride (left) and the
/// carousel, both running; on the right the mini train's loop round the
/// pond's ground (left open for the pond, its lighthouse and boats
/// later), the engine and two cars on its right side; at the front the
/// kart rink (four hover-karts on its floor inside its bumper wall) and
/// the semi's guide-lane oval with two semis; benches, plants and lamps
/// between; the doors at the front.
final RoomDesign funParkSample = _fill(
  const RoomDesign(
    name: 'RiverFlair fun park',
    width: 60,
    depth: 48,
    height: 7.0,
    floor: 'marble',
    walls: 'cream',
    ceiling: 'ceilingTiles',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 44,
        width: 2,
        style: 'entry',
      ),
      RoomOpening(
        id: 'door2',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 52,
        width: 2,
        style: 'entry',
      ),
    ],
  ),
  [
    ('rdBiplanes', 1, 1, 0, _running),
    ('rdCarousel', 25, 1, 0, _running),
    // The train's loop round the pond (x 40-59, z 1-24).
    ('rdTrackCurve', 40, 1, 0, null),
    ('rdTrackCurve', 54, 1, 1, null),
    ('rdTrackCurve', 40, 19, 3, null),
    ('rdTrackCurve', 54, 19, 2, null),
    ('rdTrack', 46, 1, 1, null),
    ('rdTrack', 50, 1, 1, null),
    ('rdTrack', 46, 23, 1, null),
    ('rdTrack', 50, 23, 1, null),
    for (final z in [7, 11, 15]) ...[
      ('rdTrack', 40, z, 0, null),
      ('rdTrack', 58, z, 0, null),
    ],
    ('rdEngine', 58, 6, 2, _running),
    ('rdCar', 58, 11, 2, _rolling),
    ('rdCar', 58, 15, 2, _rolling),
    // The kart rink (x 1-14, z 29-42).
    for (final (x, z) in [(2, 30), (8, 30), (2, 36), (8, 36)])
      ('rdRinkFloor', x, z, 0, null),
    for (final x in [2, 8]) ...[
      ('rdRinkWall', x, 29, 0, null),
      ('rdRinkWall', x, 42, 2, null),
    ],
    for (final z in [30, 36]) ...[
      ('rdRinkWall', 1, z, 1, null),
      ('rdRinkWall', 14, z, 3, null),
    ],
    for (final (x, z) in [(1, 29), (14, 29), (1, 42), (14, 42)])
      ('rdRinkCorner', x, z, 0, null),
    ('rdKartCream', 3, 31, 0, _rolling),
    ('rdKartMint', 9, 32, 1, _rolling),
    ('rdKartMustard', 4, 37, 3, null),
    ('rdKartPink', 9, 38, 2, null),
    // The semis' guide lane (x 17-40, z 28-43).
    ('rdLaneCurve', 17, 28, 0, null),
    ('rdLaneCurve', 33, 28, 1, null),
    ('rdLaneCurve', 17, 36, 3, null),
    ('rdLaneCurve', 33, 36, 2, null),
    ('rdLane', 25, 28, 1, null),
    ('rdLane', 29, 28, 1, null),
    ('rdLane', 25, 41, 1, null),
    ('rdLane', 29, 41, 1, null),
    ('rdSemi', 26, 28, 3, _running),
    ('rdSemi', 27, 41, 1, _running),
    // Between: benches, plants, lamps, a vending machine.
    ('bench', 26, 18, 0, null),
    ('bench', 32, 18, 0, null),
    ('plant', 24, 16, 0, null),
    ('plant', 38, 16, 0, null),
    ('grVending', 44, 28, 0, null),
    ('floorLamp', 42, 44, 0, null),
    ('floorLamp', 57, 44, 0, null),
  ],
);

// (A running ride's flags: lit too when it has lamps or bulbs.)
const _running = <String, Object?>{'on': true, 'running': true};
const _rolling = <String, Object?>{'running': true};

List<RoomDesign> get roomSamples => [
  livingRoomSample,
  officeLobbySample,
  bedroomSample,
  skaterBedroomSample,
  kitchenSample,
  garageSample,
  lShapedSample,
  bigHallSample,
  yardSample,
  mezzanineSample,
  funParkSample,
  boatPondSample,
  meadowHollowSample,
  townEdgeSample,
  beachTownSample,
  snowTownSample,
  trackSample,
  skyTrackSample,
  roadSample,
  interchangeSample,
  townStreetsSample,
  forestSample,
  industrialSample,
  junkyardSample,
  bangerSample,
  drainedPoolSample,
  ...battlePlaces,
  ...showcaseRooms,
  ...jrpgRooms,
  sunkenHallSample,
  castleYardSample,
  platformHallSample,
];

/// What a new room starts as.
const startRoom = RoomDesign(
  name: 'My room',
  width: 10,
  depth: 8,
  openings: [
    RoomOpening(
      id: 'door1',
      kind: OpeningKind.door,
      wall: RoomWall.left,
      at: 3,
      width: 2,
    ),
    RoomOpening(
      id: 'window1',
      kind: OpeningKind.window,
      wall: RoomWall.back,
      at: 4,
      width: 2,
    ),
  ],
);
