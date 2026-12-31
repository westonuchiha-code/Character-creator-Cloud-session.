/// Buildings seen from outside, for outdoor areas: houses, shops and
/// apartment blocks made from a kit, standing on the ground (streets,
/// levels and ramps) with their fronts to the pavement.
///
/// A building has a form ([BuildingForm]): boxy, with rounded ends (a
/// pill or capsule), stacked shipping containers, a dome, a half-dome
/// against its back, a cone dome, an arch hut (a half barrel), or a
/// round tower with a disc on top, so one street can mix town blocks
/// with rounded buildings. Roofs can be rounded at the edge or a big
/// rounded overhang (thatch, sod, shingles), in a finish of their own
/// ([RoofFinish]); a boxy or rounded house can stand raised over a deck
/// with steps and railings ([AreaBuilding.deck]), its doors and french
/// windows arched ([AreaBuilding.arches]).
///
/// A building is a footprint of cells ([AreaBuilding.x], [z], [width]
/// along its front, [depth] front to back), the side its front faces
/// ([AreaBuilding.facing]), a number of floors of a set height, and its
/// parts: the ground floor ([GroundFloor]: a shopfront with a big window,
/// a shutter and a blank sign board; a house front; a lobby; plain), the
/// floors above ([UpperFloors]: windows, outside walkways with a door to
/// each flat, balconies, plain), side stairs up to the walkways, a roof
/// ([BuildingRoof]: flat with a parapet and maybe rooftop clutter,
/// pitched, a shed roof) and finishes from the owner's photo tiles
/// ([WallFinish]), each recoloured. Its ground floor stands at the
/// ground's height just in front of its middle (the pavement), a plinth
/// running down to the lowest ground under it.
///
/// Every door is a named point a game can use to load a room: its key
/// ([BuildingDoor.key]) and the room linked to it
/// ([AreaBuilding.rooms], a room's name). Windows can be lit
/// ([AreaBuilding.lit]): both looks are in the .glb. A sign board is a
/// blank picture slot. building_build.dart builds them.
library;

import 'dart:math' as math;

import 'design.dart';
import 'read.dart';
import 'shop_signs.dart' show shopSign;
import 'window_looks.dart';

/// The side a building's front faces (front: +z, toward the area's
/// front; left: -x).
enum BuildingFacing {
  front('Front'),
  back('Back'),
  left('Left'),
  right('Right');

  const BuildingFacing(this.label);
  final String label;

  /// The turn about +y from facing +z (radians).
  double get yaw => switch (this) {
    front => 0,
    back => math.pi,
    right => math.pi / 2,
    left => -math.pi / 2,
  };
}

/// A building's overall shape.
enum BuildingForm {
  box('Boxy'),
  rounded('Rounded ends'),
  containers('Stacked containers'),
  dome('Dome'),
  halfDome('Half-dome'),
  cone('Cone dome'),
  arch('Arch hut'),
  tower('Round tower'),

  /// A wall round its footprint with a gate in its front, its yard open
  /// (other buildings can stand in it), round towers at its corners
  /// ([AreaBuilding.corners]).
  walled('Walled compound');

  const BuildingForm(this.label);
  final String label;

  /// Whether its walls are flat fronts (box, rounded, containers): it
  /// has floors of facade parts and a roof. A dome, a half-dome, a cone
  /// and a tower have band windows round them and an arched porch door;
  /// an arch hut's door and windows are in its flat front end.
  bool get fronted => this == box || this == rounded || this == containers;

  /// Whether it is rounded all round (the porch door kinds).
  bool get round =>
      this == dome || this == halfDome || this == cone || this == tower;
}

/// What a building's ground floor is.
enum GroundFloor {
  shop('Shopfront'),
  house('House front'),
  lobby('Lobby'),
  garage('Garage (roll-up door)'),
  stall('Market stall'),
  bays('Service bays'),

  /// Wide glass double doors that open, side by side in the middle of the
  /// front (one pair on a narrow building), under a concrete canopy on two
  /// posts, up two low steps: a school's front doors. Behind them a plain
  /// entry [BuildingPlan.entryDepth] deep.
  entrance('School entrance'),
  plain('Plain');

  const GroundFloor(this.label);
  final String label;
}

/// What the floors over the ground floor are.
enum UpperFloors {
  windows('Windows'),
  walkways('Outside walkways'),
  balconies('Balconies'),
  bands('Band windows'),
  portholes('Round windows'),
  glass('Glass curtain wall'),

  /// Wide sliding windows in rows, a pier between each two and a thin
  /// concrete ledge over them.
  classrooms('Classroom windows'),
  plain('Plain');

  const UpperFloors(this.label);
  final String label;
}

/// A building's roof.
enum BuildingRoof {
  flat('Flat, with a parapet'),
  pitched('Pitched'),
  shed('Shed (one slope)'),
  round('Rounded edge'),
  overhang('Rounded overhang');

  const BuildingRoof(this.label);
  final String label;
}

/// A wall's finish (a photo tile, recoloured).
enum WallFinish {
  brick('Brick', 0xFFA4583E),
  stucco('Render', 0xFFE4D2AE),
  siding('Siding', 0xFF8CB4C4),
  cast('Concrete', 0xFFB4B0A8),
  tiles('Tiles', 0xFF5E9CA4),
  metal('Corrugated metal', 0xFFE8C43C, 'sheet'),
  boards('Timber boards', 0xFFC4965E),
  cob('Cob', 0xFFD0884C, 'stucco'),

  /// Round logs laid one on another, a mountain cabin's (the snowy
  /// town, step 10c): its picture painted, not a photo tile.
  logs('Logs', 0xFF9A6238),

  /// Smooth plaster, painted even, with only faint marks under the window
  /// sills and along its foot: its picture painted, not a photo tile.
  plaster('Smooth plaster', 0xFFFBF4E2);

  const WallFinish(this.label, this.colour, [this._tile]);
  final String label;

  /// Its colour unless one is chosen.
  final int colour;
  final String? _tile;

  /// Its photo tile.
  String get tile => _tile ?? name;
}

/// A roof's finish (standard: the roof kind's own: concrete on a flat
/// roof, shingles on a pitched one, corrugated metal on a shed roof,
/// thatch on a rounded overhang).
enum RoofFinish {
  standard('Standard', ''),
  concrete('Concrete', 'cast'),
  shingle('Shingles', 'shingle'),
  metal('Corrugated metal', 'sheet'),
  thatch('Thatch', 'thatch'),
  sod('Sod (grass)', 'sod');

  const RoofFinish(this.label, this._tile);
  final String label;
  final String _tile;

  /// Its photo tile on roof [roof].
  String tileOn(BuildingRoof roof) => _tile.isNotEmpty
      ? _tile
      : switch (roof) {
          BuildingRoof.flat || BuildingRoof.round => 'cast',
          BuildingRoof.pitched => 'shingle',
          BuildingRoof.shed => 'sheet',
          BuildingRoof.overhang => 'thatch',
        };
}

/// A shopfront's, a stall's or a garage's rolling shutter (a garage's
/// door: none or closed, shut; open, up), a compound's gate.
enum ShutterState {
  none('None'),
  open('Open'),
  closed('Closed');

  const ShutterState(this.label);
  final String label;
}

/// Which of a building's ground-floor walls can be broken through
/// (building_breaks.dart): none, its front, or all round it. Each
/// breakable stretch of plain wall (and each shop window) is exported in
/// every state (intact, cracked, holed, caved) and as chunks.
enum BreakWalls {
  none('None'),
  front('Its front'),
  all('All round');

  const BreakWalls(this.label);
  final String label;
}

/// At most this many buildings in an area, wings on one, and houses
/// in a terraced row.
const maxBuildings = 48, maxWings = 4, maxUnits = 8;

/// A building: see the library comment.
class AreaBuilding {
  const AreaBuilding({
    required this.id,
    required this.x,
    required this.z,
    this.width = 16,
    this.depth = 16,
    this.facing = BuildingFacing.front,
    this.form = BuildingForm.box,
    this.floors = 2,
    this.storey = 3.0,
    this.ground = GroundFloor.house,
    this.upper = UpperFloors.windows,
    this.roof = BuildingRoof.flat,
    this.wall = WallFinish.stucco,
    this.wallColour,
    this.trim = 0xFFF0ECE2,
    this.accent = 0xFF3E6A8C,
    this.roofColour = 0xFF5A5660,
    this.roofFinish = RoofFinish.standard,
    this.shutter = ShutterState.none,
    this.sign = true,
    this.stairs = false,
    this.clutter = true,
    this.arches = false,
    this.deck = false,
    this.beams = false,
    this.lit = false,
    this.awning = false,
    this.acUnits = false,
    this.fireEscape = false,
    this.breakWalls = BreakWalls.none,
    this.screen = false,
    this.signPicture,
    this.timbered = false,
    this.roofStairs = false,
    this.corners = true,
    this.crown = false,
    this.clockTower = false,
    this.roofFence = false,
    this.doorsAlong = 0,
    this.backDoor = false,
    this.leftDoor = false,
    this.rightDoor = false,
    this.paving = 0,
    this.pavingFront = false,
    this.units = 1,
    this.wings = const [],
    this.rooms = const {},
    this.windows = const BuildingWindows(),
  });

  final String id;

  /// The footprint: its back left cell, its size along the front
  /// ([width]) and front to back ([depth]), in cells.
  final int x, z, width, depth;
  final BuildingFacing facing;
  final BuildingForm form;

  /// Floors (the ground floor one of them) and each one's height (m).
  /// A walled compound's wall is [floors] × [storey] high.
  final int floors;
  final double storey;
  final GroundFloor ground;
  final UpperFloors upper;
  final BuildingRoof roof;
  final WallFinish wall;

  /// The wall's colour (null: its finish's own), the trim's (window
  /// frames, parapet, railings), the accent's (doors, shop frame) and
  /// the roof's.
  final int? wallColour;
  final int trim, accent, roofColour;
  final RoofFinish roofFinish;

  /// A shopfront's, a stall's or a garage's shutter (a compound's gate),
  /// whether it has a sign board (a blank picture slot), side stairs up
  /// to outside walkways, and rooftop clutter (a water tank,
  /// air-conditioning units) on a flat roof. On a dome, a half-dome or a
  /// tower, [clutter] is a little round turret and an antenna.
  final ShutterState shutter;
  final bool sign, stairs, clutter;

  /// The ready picture on its sign board, by its id (shop_signs.dart), lit
  /// at night with its windows; null: blank, for a game's own.
  final String? signPicture;

  /// Whether it is a kind with a board for [signPicture], and has it: a
  /// shop's, or the band over an auto shop's bays.
  bool get hasSignBoard =>
      sign &&
      (ground == GroundFloor.shop ||
          (ground == GroundFloor.bays && form.fronted));

  /// Arched tops on its doors and french windows (boxy and rounded
  /// forms; the others' doors are always arched).
  final bool arches;

  /// A boxy, rounded or container building raised over a timber deck
  /// along its front, with steps down at its left end and railings.
  final bool deck;

  /// Timber beam ends sticking out of a boxy or rounded building's front
  /// and back under its roof line (adobe).
  final bool beams;

  /// Its windows lit (night): most of them, a scatter left dark.
  final bool lit;

  /// A striped awning over its ground floor's front (over a house's
  /// door), air-conditioning units hung under some upper windows, a
  /// metal fire escape down its right side (three floors or more), a big
  /// blank screen over its upper front (a picture slot, glowing at
  /// night), timber framing on its upper walls, outside stairs up its
  /// right side to a flat roof, and a lit band round its parapet at night
  /// ([crown]).
  final bool awning, acUnits, fireEscape, screen, timbered, roofStairs, crown;

  /// A tower in the middle of the front, standing a little out from it and
  /// up over a flat roof, with a plain round clock (no numbers) on its
  /// face (a boxy building 10 m wide or more, with no outside walkways).
  /// The clock's hands are parts of their own a game can turn.
  final bool clockTower;

  /// Cells a school entrance and a clock tower are moved along the front
  /// from its middle (to the right as it is drawn from the front; below 0,
  /// to the left), as far as the front has room ([BuildingPlan.doorsAt]).
  final int doorsAlong;

  /// A door in its back and in its left and right sides (as seen from its
  /// front), besides the front's own: a house's door (a school's: a pair
  /// of its glass doors that open; a compound's: a gate), each with a step
  /// down to the ground. Where one stands: [BuildingPlan.otherDoor].
  final bool backDoor, leftDoor, rightDoor;

  /// Whether it has a door asked for on [side] besides the front's.
  bool doorOn(DoorSide side) => switch (side) {
    DoorSide.front => false,
    DoorSide.back => backDoor,
    DoorSide.left => leftDoor,
    DoorSide.right => rightDoor,
  };

  /// A bar fence round a flat roof, inside its parapet.
  final bool roofFence;

  /// A walled compound's round corner towers.
  final bool corners;

  /// Which ground-floor walls can be broken through ([BreakWalls]).
  final BreakWalls breakWalls;

  /// A pavement round it on the land ([paving] metres wide out from its
  /// walls, 0: none; at most [maxPaving]), or only across its front
  /// ([pavingFront]): the streets' own pavement (their slabs, a kerb at
  /// its edge), joining theirs where they meet, so it sits on its lot
  /// like the buildings along a street. Built with the area's streets
  /// (an area with at least one).
  final double paving;
  final bool pavingFront;
  static const maxPaving = 6.0;

  /// A terraced row: its front split into this many houses side by side,
  /// each standing level on the ground in front of it (stepping down a
  /// slope), each in its own shade.
  final int units;

  /// Wings joined to it (see [BuildingWing]).
  final List<BuildingWing> wings;

  /// The room each door leads to (a door's key: a room's name; a wing's
  /// or a terraced house's doors keyed with its prefix, 'w1_door').
  final Map<String, String> rooms;

  /// How its windows look (window_looks.dart): none of them seen
  /// through.
  final BuildingWindows windows;

  static const maxFloors = 30, minSize = 6, maxSize = 80;
  static const minStorey = 2.6, maxStorey = 4.5;

  /// How deep an outside walkway is (m).
  static const walkwayDepth = 1.4;

  /// How wide the side stairs are, both flights (m).
  static const stairsWidth = 2.3;

  /// How deep a deck is and how high it stands (m).
  static const deckDepth = 2.4, deckHeight = 0.76;

  int get colour => wallColour ?? wall.colour;

  /// The footprint's size in cells across x and along z.
  (int, int) get cells =>
      facing == BuildingFacing.front || facing == BuildingFacing.back
      ? (width, depth)
      : (depth, width);

  AreaBuilding copyWith({
    String? id,
    int? x,
    int? z,
    int? width,
    int? depth,
    BuildingFacing? facing,
    BuildingForm? form,
    int? floors,
    double? storey,
    GroundFloor? ground,
    UpperFloors? upper,
    BuildingRoof? roof,
    WallFinish? wall,
    int? Function()? wallColour,
    int? trim,
    int? accent,
    int? roofColour,
    RoofFinish? roofFinish,
    ShutterState? shutter,
    bool? sign,
    String? Function()? signPicture,
    bool? stairs,
    bool? clutter,
    bool? arches,
    bool? deck,
    bool? beams,
    bool? lit,
    bool? awning,
    bool? acUnits,
    bool? fireEscape,
    BreakWalls? breakWalls,
    bool? screen,
    bool? timbered,
    bool? roofStairs,
    bool? corners,
    bool? crown,
    bool? clockTower,
    bool? roofFence,
    int? doorsAlong,
    bool? backDoor,
    bool? leftDoor,
    bool? rightDoor,
    double? paving,
    bool? pavingFront,
    int? units,
    List<BuildingWing>? wings,
    Map<String, String>? rooms,
    BuildingWindows? windows,
  }) => AreaBuilding(
    id: id ?? this.id,
    x: x ?? this.x,
    z: z ?? this.z,
    width: width ?? this.width,
    depth: depth ?? this.depth,
    facing: facing ?? this.facing,
    form: form ?? this.form,
    floors: floors ?? this.floors,
    storey: storey ?? this.storey,
    ground: ground ?? this.ground,
    upper: upper ?? this.upper,
    roof: roof ?? this.roof,
    wall: wall ?? this.wall,
    wallColour: wallColour == null ? this.wallColour : wallColour(),
    trim: trim ?? this.trim,
    accent: accent ?? this.accent,
    roofColour: roofColour ?? this.roofColour,
    roofFinish: roofFinish ?? this.roofFinish,
    shutter: shutter ?? this.shutter,
    sign: sign ?? this.sign,
    signPicture: signPicture == null ? this.signPicture : signPicture(),
    stairs: stairs ?? this.stairs,
    clutter: clutter ?? this.clutter,
    arches: arches ?? this.arches,
    deck: deck ?? this.deck,
    beams: beams ?? this.beams,
    lit: lit ?? this.lit,
    awning: awning ?? this.awning,
    acUnits: acUnits ?? this.acUnits,
    fireEscape: fireEscape ?? this.fireEscape,
    breakWalls: breakWalls ?? this.breakWalls,
    screen: screen ?? this.screen,
    timbered: timbered ?? this.timbered,
    roofStairs: roofStairs ?? this.roofStairs,
    corners: corners ?? this.corners,
    crown: crown ?? this.crown,
    clockTower: clockTower ?? this.clockTower,
    roofFence: roofFence ?? this.roofFence,
    doorsAlong: doorsAlong ?? this.doorsAlong,
    backDoor: backDoor ?? this.backDoor,
    leftDoor: leftDoor ?? this.leftDoor,
    rightDoor: rightDoor ?? this.rightDoor,
    paving: paving ?? this.paving,
    pavingFront: pavingFront ?? this.pavingFront,
    units: units ?? this.units,
    wings: wings ?? this.wings,
    rooms: rooms ?? this.rooms,
    windows: windows ?? this.windows,
  );

  /// Its own parts kept within their limits (no place, no wings: what a
  /// wing's part is).
  AreaBuilding _fitted() => copyWith(
    width: width.clamp(minSize, maxSize).toInt(),
    depth: depth.clamp(minSize, maxSize).toInt(),
    floors: floors.clamp(1, maxFloors).toInt(),
    doorsAlong: doorsAlong.clamp(-maxSize ~/ 2, maxSize ~/ 2).toInt(),
    storey: (storey.clamp(minStorey, maxStorey) * 10).round() / 10,
    trim: 0xFF000000 | trim,
    accent: 0xFF000000 | accent,
    roofColour: 0xFF000000 | roofColour,
    wallColour: () => wallColour == null ? null : 0xFF000000 | wallColour!,
    paving: (paving.clamp(0.0, maxPaving) * 2).round() / 2,
    // (Each terraced house at least a minimum width.)
    units: units
        .clamp(1, math.max(1, math.min(maxUnits, width ~/ minSize)))
        .toInt(),
  );

  /// Kept within its limits and inside [d]'s grid; links only for its
  /// own doors.
  AreaBuilding fittedTo(RoomDesign d) {
    final b = _fitted().copyWith(
      wings: [
        for (final w in wings.take(maxWings))
          w.copyWith(
            part: w.part._fitted().copyWith(
              id: '',
              x: 0,
              z: 0,
              facing: BuildingFacing.front,
              units: 1,
              wings: const [],
              rooms: const {},
              lit: lit,
            ),
          ),
      ],
    );
    final (cx, cz) = b.cells;
    final keys = {for (final o in buildingDoorKeys(b)) o};
    return b.copyWith(
      x: x.clamp(0, math.max(0, d.width - cx)).toInt(),
      z: z.clamp(0, math.max(0, d.depth - cz)).toInt(),
      rooms: {
        for (final e in rooms.entries)
          if (keys.contains(e.key) && e.value.isNotEmpty) e.key: e.value,
      },
    );
  }

  /// Its parts' JSON (what a wing's part saves).
  Map<String, Object?> _partJson() => {
    'width': width,
    'depth': depth,
    'form': form.name,
    'floors': floors,
    'storey': storey,
    'ground': ground.name,
    'upper': upper.name,
    'roof': roof.name,
    'wall': wall.name,
    if (wallColour != null) 'wallColour': colourHex(wallColour!),
    'trim': colourHex(trim),
    'accent': colourHex(accent),
    'roofColour': colourHex(roofColour),
    'roofFinish': roofFinish.name,
    'shutter': shutter.name,
    'sign': sign,
    'signPicture': ?signPicture,
    'stairs': stairs,
    'clutter': clutter,
    'arches': arches,
    'deck': deck,
    'beams': beams,
    'awning': awning,
    'acUnits': acUnits,
    'fireEscape': fireEscape,
    if (breakWalls != BreakWalls.none) 'breakWalls': breakWalls.name,
    'screen': screen,
    'timbered': timbered,
    'roofStairs': roofStairs,
    'corners': corners,
    'crown': crown,
    if (clockTower) 'clockTower': true,
    if (roofFence) 'roofFence': true,
    if (doorsAlong != 0) 'doorsAlong': doorsAlong,
    if (backDoor) 'backDoor': true,
    if (leftDoor) 'leftDoor': true,
    if (rightDoor) 'rightDoor': true,
    if (windows != const BuildingWindows()) 'windows': windows.toJson(),
  };

  Map<String, Object?> toJson() => {
    'id': id,
    'x': x,
    'z': z,
    'facing': facing.name,
    ..._partJson(),
    'lit': lit,
    if (paving > 0) 'paving': paving,
    if (paving > 0 && pavingFront) 'pavingFront': true,
    'units': units,
    if (wings.isNotEmpty) 'wings': [for (final w in wings) w.toJson()],
    if (rooms.isNotEmpty) 'rooms': rooms,
  };

  static AreaBuilding? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    return _fromJson(j, id);
  }

  static AreaBuilding _fromJson(Map j, String id) {
    T named<T extends Enum>(List<T> all, Object? v, T fallback) =>
        all.where((e) => e.name == v).firstOrNull ?? fallback;
    int whole(String k, int fallback) => numOf(j[k])?.toInt() ?? fallback;
    const plain = AreaBuilding(id: '', x: 0, z: 0);
    return AreaBuilding(
      id: id,
      x: whole('x', 0),
      z: whole('z', 0),
      width: whole('width', plain.width),
      depth: whole('depth', plain.depth),
      facing: named(BuildingFacing.values, j['facing'], plain.facing),
      form: named(BuildingForm.values, j['form'], plain.form),
      floors: whole('floors', plain.floors),
      storey: numOf(j['storey'])?.toDouble() ?? plain.storey,
      ground: named(GroundFloor.values, j['ground'], plain.ground),
      upper: named(UpperFloors.values, j['upper'], plain.upper),
      roof: named(BuildingRoof.values, j['roof'], plain.roof),
      wall: named(WallFinish.values, j['wall'], plain.wall),
      wallColour: colourFromHex(j['wallColour']),
      trim: colourFromHex(j['trim']) ?? plain.trim,
      accent: colourFromHex(j['accent']) ?? plain.accent,
      roofColour: colourFromHex(j['roofColour']) ?? plain.roofColour,
      roofFinish: named(RoofFinish.values, j['roofFinish'], plain.roofFinish),
      shutter: named(ShutterState.values, j['shutter'], plain.shutter),
      sign: j['sign'] != false,
      signPicture: shopSign('${j['signPicture']}')?.id,
      stairs: j['stairs'] == true,
      clutter: j['clutter'] != false,
      arches: j['arches'] == true,
      deck: j['deck'] == true,
      beams: j['beams'] == true,
      lit: j['lit'] == true,
      awning: j['awning'] == true,
      acUnits: j['acUnits'] == true,
      fireEscape: j['fireEscape'] == true,
      breakWalls: named(BreakWalls.values, j['breakWalls'], BreakWalls.none),
      screen: j['screen'] == true,
      timbered: j['timbered'] == true,
      roofStairs: j['roofStairs'] == true,
      corners: j['corners'] != false,
      crown: j['crown'] == true,
      clockTower: j['clockTower'] == true,
      roofFence: j['roofFence'] == true,
      doorsAlong: whole('doorsAlong', 0),
      backDoor: j['backDoor'] == true,
      leftDoor: j['leftDoor'] == true,
      rightDoor: j['rightDoor'] == true,
      paving: (numOf(j['paving'])?.toDouble() ?? 0)
          .clamp(0.0, maxPaving)
          .toDouble(),
      pavingFront: j['pavingFront'] == true,
      units: whole('units', 1),
      wings: [
        if (j['wings'] is List)
          for (final w in j['wings'] as List) ?BuildingWing.fromJson(w),
      ],
      rooms: {
        if (j['rooms'] is Map)
          for (final e in (j['rooms'] as Map).entries)
            if (e.key is String && e.value is String)
              e.key as String: e.value as String,
      },
      windows: BuildingWindows.fromJson(j['windows']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AreaBuilding &&
      other.id == id &&
      other.x == x &&
      other.z == z &&
      other.width == width &&
      other.depth == depth &&
      other.facing == facing &&
      other.form == form &&
      other.floors == floors &&
      other.storey == storey &&
      other.ground == ground &&
      other.upper == upper &&
      other.roof == roof &&
      other.wall == wall &&
      other.wallColour == wallColour &&
      other.trim == trim &&
      other.accent == accent &&
      other.roofColour == roofColour &&
      other.shutter == shutter &&
      other.sign == sign &&
      other.signPicture == signPicture &&
      other.stairs == stairs &&
      other.clutter == clutter &&
      other.arches == arches &&
      other.deck == deck &&
      other.beams == beams &&
      other.roofFinish == roofFinish &&
      other.lit == lit &&
      other.awning == awning &&
      other.acUnits == acUnits &&
      other.fireEscape == fireEscape &&
      other.breakWalls == breakWalls &&
      other.screen == screen &&
      other.timbered == timbered &&
      other.roofStairs == roofStairs &&
      other.corners == corners &&
      other.crown == crown &&
      other.clockTower == clockTower &&
      other.roofFence == roofFence &&
      other.doorsAlong == doorsAlong &&
      other.backDoor == backDoor &&
      other.leftDoor == leftDoor &&
      other.rightDoor == rightDoor &&
      other.paving == paving &&
      other.pavingFront == pavingFront &&
      other.units == units &&
      _listEq(other.wings, wings) &&
      other.windows == windows &&
      _mapEq(other.rooms, rooms);

  @override
  int get hashCode => Object.hash(
    Object.hash(id, x, z, width, depth, facing, floors, storey),
    Object.hash(ground, upper, roof, wall, wallColour, trim, accent),
    Object.hash(
      roofColour,
      shutter,
      sign,
      signPicture,
      stairs,
      clutter,
      arches,
      lit,
    ),
    Object.hash(form, deck, beams, roofFinish, units),
    Object.hash(awning, acUnits, fireEscape, screen, timbered, roofStairs),
    Object.hash(
      corners,
      crown,
      clockTower,
      roofFence,
      doorsAlong,
      Object.hash(backDoor, leftDoor, rightDoor),
      paving,
      pavingFront,
      Object.hashAll(wings),
      breakWalls,
      windows,
    ),
    Object.hashAllUnordered(rooms.entries.map((e) => '${e.key}=${e.value}')),
  );
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Where a wing joins its building: against its left or right side
/// (fronts level, set back by [BuildingWing.along]), against its back
/// (centred, moved along by [BuildingWing.along]) or standing on its
/// roof (centred, moved along and back).
enum WingSide {
  left('Left side'),
  right('Right side'),
  back('Back'),
  top('On the roof');

  const WingSide(this.label);
  final String label;
}

/// A wing joined to a building: a piece of its own, any form with its
/// own floors, roof, finishes and extras ([part]: its width along the
/// front and depth in cells, its parts as an [AreaBuilding]'s; its
/// place, facing and lighting are the building's). A dome on a box is a
/// dome wing on its roof; a tower beside a wing, a tower wing at its
/// side. Side and back wings stand on the building's ground floor;
/// terraced rows aside, its doors are keyed 'w1_door' and so on.
class BuildingWing {
  const BuildingWing({
    this.side = WingSide.right,
    this.along = 0,
    this.back = 0,
    required this.part,
  });

  final WingSide side;

  /// Cells it is moved along the side it joins (left, right: back from
  /// the front; back: to the right; top: to the right), and on a roof
  /// back from the middle.
  final int along, back;
  final AreaBuilding part;

  BuildingWing copyWith({
    WingSide? side,
    int? along,
    int? back,
    AreaBuilding? part,
  }) => BuildingWing(
    side: side ?? this.side,
    along: along ?? this.along,
    back: back ?? this.back,
    part: part ?? this.part,
  );

  Map<String, Object?> toJson() => {
    'side': side.name,
    'along': along,
    'back': back,
    ...part._partJson(),
  };

  static BuildingWing? fromJson(Object? j) {
    if (j is! Map) return null;
    return BuildingWing(
      side:
          WingSide.values.where((e) => e.name == j['side']).firstOrNull ??
          WingSide.right,
      along: numOf(j['along'])?.toInt() ?? 0,
      back: numOf(j['back'])?.toInt() ?? 0,
      part: AreaBuilding._fromJson({...j, 'x': 0, 'z': 0}, ''),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BuildingWing &&
      other.side == side &&
      other.along == along &&
      other.back == back &&
      other.part == part;

  @override
  int get hashCode => Object.hash(side, along, back, part);
}

/// One piece of a building as built: its body (an [AreaBuilding] in the
/// area's cells, facing the building's way), the prefix of its doors'
/// keys, and whether it stands on the building's roof ([onTop]) or on
/// the main body's ground floor ([joined]: a side or back wing).
class BuildingPiece {
  const BuildingPiece(
    this.body,
    this.prefix, {
    this.onTop = false,
    this.joined = false,
  });
  final AreaBuilding body;
  final String prefix;
  final bool onTop, joined;
}

final _piecesOf = Expando<List<BuildingPiece>>();

/// [b]'s pieces: itself (or, a terraced row, each house), then each wing.
List<BuildingPiece> buildingPieces(AreaBuilding b) =>
    _piecesOf[b] ??= List.unmodifiable(_buildingPieces(b));

List<BuildingPiece> _buildingPieces(AreaBuilding b) {
  if (b.wings.isEmpty && b.units <= 1) return [BuildingPiece(b, '')];
  final out = <BuildingPiece>[];
  // (A footprint offset (cells from its back left, in its own space)
  // placed in the area's cells.)
  AreaBuilding placed(AreaBuilding part, String id, int dx, int dz) {
    final W = b.width, D = b.depth, w = part.width, dp = part.depth;
    final (px, pz) = switch (b.facing) {
      BuildingFacing.front => (dx, dz),
      BuildingFacing.back => (W - dx - w, D - dz - dp),
      BuildingFacing.right => (dz, W - dx - w),
      BuildingFacing.left => (D - dz - dp, dx),
    };
    return part.copyWith(
      id: id,
      x: b.x + px,
      z: b.z + pz,
      facing: b.facing,
      lit: b.lit,
      units: 1,
      wings: const [],
      rooms: const {},
    );
  }

  if (b.units <= 1) {
    out.add(BuildingPiece(b.copyWith(wings: const [], rooms: const {}), ''));
  } else {
    final n = b.units, step = b.width ~/ n;
    for (var k = 0; k < n; k++) {
      final w = k == n - 1 ? b.width - step * (n - 1) : step;
      final shade = _unitShade(b.colour, b.trim, k);
      out.add(
        BuildingPiece(
          placed(
            b.copyWith(
              width: w,
              wallColour: () => shade,
              // (A side door only where its side is open: not on a wall
              // it shares.)
              leftDoor: b.leftDoor && k == 0,
              rightDoor: b.rightDoor && k == n - 1,
            ),
            '${b.id}_u${k + 1}',
            step * k,
            0,
          ),
          'u${k + 1}_',
        ),
      );
    }
  }
  for (final (k, wing) in b.wings.indexed) {
    final part = wing.part;
    final w = part.width, dp = part.depth;
    final (dx, dz) = switch (wing.side) {
      WingSide.left => (-w, b.depth - dp - wing.along),
      WingSide.right => (b.width, b.depth - dp - wing.along),
      WingSide.back => ((b.width - w) ~/ 2 + wing.along, -dp),
      WingSide.top => (
        (b.width - w) ~/ 2 + wing.along,
        (b.depth - dp) ~/ 2 - wing.back,
      ),
    };
    out.add(
      BuildingPiece(
        placed(part, '${b.id}_w${k + 1}', dx, dz),
        'w${k + 1}_',
        onTop: wing.side == WingSide.top,
        joined: wing.side != WingSide.top,
      ),
    );
  }
  return [for (final p in out) _uncovered(p, out)];
}

/// [p] without its back or side doors that would open onto another of the
/// building's pieces [all] (a wing against that wall).
BuildingPiece _uncovered(BuildingPiece p, List<BuildingPiece> all) {
  final b = p.body;
  if (p.onTop || !(b.backDoor || b.leftDoor || b.rightDoor)) return p;
  const c = RoomDesign.cell;
  final (cx, cz) = b.cells;
  final mx = (b.x + cx / 2) * c, mz = (b.z + cz / 2) * c;
  final sn = math.sin(b.facing.yaw), cs = math.cos(b.facing.yaw);
  final covered = <DoorSide>{};
  for (final o in buildingDoors(b)) {
    if (o.side == DoorSide.front) continue;
    for (final t in const [-0.5, 0.0, 0.5]) {
      final (ax, az) = o.side.place(o.width * t, 0.5);
      final x = o.x + ax, z = o.z + az;
      final rx = mx + x * cs + z * sn, rz = mz - x * sn + z * cs;
      for (final q in all) {
        if (identical(q, p) || q.onTop) continue;
        final (qx, qz) = q.body.cells;
        if (rx > q.body.x * c &&
            rx < (q.body.x + qx) * c &&
            rz > q.body.z * c &&
            rz < (q.body.z + qz) * c) {
          covered.add(o.side);
        }
      }
    }
  }
  if (covered.isEmpty) return p;
  return BuildingPiece(
    b.copyWith(
      backDoor: b.backDoor && !covered.contains(DoorSide.back),
      leftDoor: b.leftDoor && !covered.contains(DoorSide.left),
      rightDoor: b.rightDoor && !covered.contains(DoorSide.right),
    ),
    p.prefix,
    onTop: p.onTop,
    joined: p.joined,
  );
}

/// The back and side doors asked for on [b] (and on its wings, a wing's
/// after its prefix: 'w1_') that have no wall to stand in: a wing or
/// outside stairs are there, or the wall is too low or too short.
List<(String, DoorSide)> missingDoors(AreaBuilding b) {
  final pieces = buildingPieces(b);
  bool has(DoorSide s, bool Function(BuildingPiece) of) =>
      pieces.any((p) => of(p) && buildingDoors(p.body).any((o) => o.side == s));
  return [
    for (final s in DoorSide.values) ...[
      if (b.doorOn(s) && !has(s, (p) => !p.prefix.startsWith('w'))) ('', s),
      for (final (k, w) in b.wings.indexed)
        if (w.part.doorOn(s) && !has(s, (p) => p.prefix == 'w${k + 1}_'))
          ('w${k + 1}_', s),
    ],
  ];
}

/// Terraced house [k]'s wall colour: the row's, toward its trim, a
/// shade darker, or toward blue, in turn.
int _unitShade(int c, int trim, int k) {
  int mix(int a, int b, double t) {
    int ch(int s) =>
        (((a >> s) & 255) + (((b >> s) & 255) - ((a >> s) & 255)) * t).round();
    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  return switch (k % 4) {
    0 => c,
    1 => mix(c, trim, 0.5),
    2 => mix(c, 0xFF000000, 0.22),
    _ => mix(mix(c, 0xFF3E6A8C, 0.35), trim, 0.2),
  };
}

/// Every door key of [b], its pieces' prefixes on.
List<String> buildingDoorKeys(AreaBuilding b) => [
  for (final p in buildingPieces(b))
    for (final o in buildingDoors(p.body)) '${p.prefix}${o.key}',
];

bool _mapEq(Map<String, String> a, Map<String, String> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

/// Which of a building's walls a door is in, seen from its front: the way
/// out through it is ([ox], [oz]) in the building's own space.
enum DoorSide {
  front(0, 1),
  back(0, -1),
  left(-1, 0),
  right(1, 0);

  const DoorSide(this.ox, this.oz);
  final int ox, oz;

  /// How far it is turned from the front (radians about the upright axis).
  double get yaw => switch (this) {
    front => 0,
    back => math.pi,
    left => -math.pi / 2,
    right => math.pi / 2,
  };

  /// The place (x, z) [a] along its wall (to the right, looking at the
  /// wall from outside) and [o] out from the middle; [along] and [out]
  /// undo it.
  (double, double) place(double a, double o) =>
      (a * oz + o * ox, o * oz - a * ox);
  double along(double x, double z) => x * oz - z * ox;
  double out(double x, double z) => x * ox + z * oz;
}

/// A building's door: its [key], its floor, and where it is in the
/// building's own space (metres: x along the front, z toward the front,
/// its ground floor's floor at y 0; it faces +z there, or out through the
/// [side] it is in). [depth]: how far in the open floor behind a back or
/// side pair of a school's doors goes (0: a door that is only its face).
class BuildingDoor {
  const BuildingDoor(
    this.key,
    this.floor,
    this.x,
    this.y,
    this.z,
    this.width, {
    this.side = DoorSide.front,
    this.depth = 0,
  });
  final String key;
  final int floor;
  final double x, y, z, width;
  final DoorSide side;
  final double depth;
}

/// How far a back or side door's step stands over its floor (a slab seen
/// on the ground, not a kerb to trip on).
const doorStepTop = 0.01;

/// The step at a back or side door whose floor is [drop] metres over the
/// ground outside: how many rises down to the ground (0: level with it, a
/// flat slab), how deep the slab at the door is and how far out it all
/// reaches (m).
({int rises, double slab, double reach}) doorStep(double drop) {
  if (drop <= 0.04) return (rises: 0, slab: 0.55, reach: 0.55);
  final n = (drop / 0.19).ceil();
  return (rises: n, slab: 0.9, reach: 0.9 + (n - 1) * 0.3);
}

/// The sizes a building is laid out by, in its own space (metres): its
/// width along the front, its depth, and where the front walls stand.
class BuildingPlan {
  BuildingPlan(this.b)
    : w = b.width * RoomDesign.cell,
      dz = b.depth * RoomDesign.cell;

  final AreaBuilding b;
  final double w, dz;

  bool get walkways =>
      b.form == BuildingForm.box &&
      b.upper == UpperFloors.walkways &&
      b.floors > 1;
  bool get stairs => walkways && b.stairs && w >= 8;

  /// Whether it stands raised over a deck.
  bool get deck => b.deck && b.form.fronted && dz >= 7;

  /// Whether it has a school entrance ([GroundFloor.entrance]), and
  /// whether that has its porch (a slab, two steps, a canopy): not over a
  /// deck, nor on a building too shallow for it.
  bool get entrance => b.form.fronted && b.ground == GroundFloor.entrance;
  bool get porch => entrance && !deck && dz >= 7;

  /// Whether a clock tower stands in the middle of its front.
  bool get clockTower =>
      b.clockTower &&
      b.form == BuildingForm.box &&
      b.roof == BuildingRoof.flat &&
      !walkways &&
      w >= 10 &&
      dz >= 7;

  /// Whether a fence stands round its roof.
  bool get roofFence =>
      b.roofFence && b.form == BuildingForm.box && b.roof == BuildingRoof.flat;

  /// How high its ground floor stands over the pavement (a deck's, a
  /// porch's).
  double get lift => deck
      ? AreaBuilding.deckHeight
      : porch
      ? porchHeight
      : 0;

  /// A porch's height (two steps), how far its slab runs out from the
  /// doors and its lower step past that; how high its canopy hangs.
  static const porchHeight = 0.3, porchDepth = 2.2, porchStep = 0.4;
  static const canopyHeight = 2.95;

  /// How far a clock tower stands out from the front, and how high it goes
  /// over the roof.
  static const towerOut = 0.8, towerUp = 3.4;

  /// How far the front walls stand back from the footprint's front.
  double get setBack {
    if (deck) return AreaBuilding.deckDepth;
    final out = clockTower ? towerOut : 0.0;
    return porch ? out + porchDepth + porchStep : out;
  }

  bool get _threePairs => body(0).$2 - body(0).$1 >= 9.5;
  double get _towerHalf => math.min(3.8, (body(0).$2 - body(0).$1) / 2 - 1.2);

  /// The middle of a school entrance and a clock tower along the front:
  /// the front's own, moved by [AreaBuilding.doorsAlong] as far as there
  /// is wall for them.
  double get doorsAt {
    final (x0, x1, _, _) = body(0);
    final pairs = _threePairs ? 3 : 1;
    final doors = pairs * (pairWidth + pairPost) / 2 - pairPost / 2 + 0.9;
    final half = math.max(
      entrance ? doors : 0.0,
      clockTower ? _towerHalf : 0.0,
    );
    final room = math.max(0.0, (x1 - x0) / 2 - half - 0.4);
    return (x0 + x1) / 2 +
        (b.doorsAlong * RoomDesign.cell).clamp(-room, room).toDouble();
  }

  /// A school entrance's doors: each pair's key and middle along the
  /// front, the middle one 'door' (three pairs where there is room, one
  /// on a narrow front), each [pairWidth] wide with a post between.
  List<(String, double)> get entryPairs {
    if (!entrance) return const [];
    final c = doorsAt;
    const step = pairWidth + pairPost;
    return [
      ('door', c),
      if (_threePairs) ...[('door_left', c - step), ('door_right', c + step)],
    ];
  }

  static const pairWidth = 1.8, pairPost = 0.2;

  /// The porch's slab's sides (x).
  (double, double) get porchSide {
    final (a, c) = entrySpan;
    final (x0, x1, _, _) = body(0);
    return (math.max(x0, a - 0.9), math.min(x1, c + 0.9));
  }

  /// The entrance's opening: its left and right ends along the front.
  (double, double) get entrySpan {
    final pairs = entryPairs;
    final c = pairs.first.$2;
    final half = pairs.length * (pairWidth + pairPost) / 2 - pairPost / 2;
    return (c - half, c + half);
  }

  /// Where the entrance's doors stand (z), how high they are, and how far
  /// in the entry behind them goes.
  double get entryFront => body(0).$4 + (clockTower ? towerOut : 0);
  double get entryHeight => math.min(2.3, b.storey - 0.35);
  double get entryDepth => math.min(3.0, entryFront + dz / 2 - 0.6);

  /// The clock tower's sides (x).
  (double, double) get tower {
    final c = doorsAt;
    return (c - _towerHalf, c + _towerHalf);
  }

  /// Where the roof stairs come up through the parapet (z; both 0:
  /// none).
  (double, double) get roofGap {
    if (!b.roofStairs) return (0, 0);
    final steps = (wallTop / 0.2).ceil();
    final run = math.min(0.3, (front + dz / 2 - 1.2) / steps);
    final z = front - 0.2 - steps * run;
    return (z - 0.9, z);
  }

  /// The roof fence's straight runs (x0, z0, x1, z1), just inside the
  /// parapet: open where roof stairs come up, and in front of a clock
  /// tower's sides.
  List<(double, double, double, double)> get fenceRuns {
    if (!roofFence) return const [];
    const i = 0.34;
    final x0 = -w / 2 + i, x1 = w / 2 - i, z0 = -dz / 2 + i, z1 = front - i;
    final (g0, g1) = roofGap;
    final (t0, t1) = clockTower ? tower : (0.0, 0.0);
    return [
      (x0, z0, x1, z0),
      if (clockTower) ...[
        (x0, z1, t0, z1),
        (t1, z1, x1, z1),
      ] else
        (x0, z1, x1, z1),
      (x0, z0, x0, z1),
      if (g1 > g0) ...[
        (x1, z0, x1, g0),
        (x1, g1, x1, z1),
      ] else
        (x1, z0, x1, z1),
    ];
  }

  static const fenceHeight = 1.9;

  /// Where its body's front stands with no walkways (a deck's or a
  /// porch's back).
  double get front => dz / 2 - setBack;

  /// A rounded building's corner radius (its ends' radius when they are
  /// half round); 0 for the others.
  double get corner => b.form == BuildingForm.rounded
      ? math.min((front + dz / 2) / 2, w / 2 - 1.0)
      : 0;

  /// The z of the middle of a rounded building's body.
  double get middle => (front - dz / 2) / 2;

  /// The body's sides (x) and back and front (z) on floor [level] (the
  /// ground floor 0): outside walkways set the front back; side stairs
  /// take the right end. A rounded building's: its flat front and back
  /// (between its round corners).
  (double, double, double, double) body(int level) {
    if (b.form == BuildingForm.rounded) {
      return (-w / 2 + corner, w / 2 - corner, -dz / 2, front);
    }
    if (b.form == BuildingForm.containers) {
      // (Each floor a container a little shorter than the footprint,
      // every other one set over to the right.)
      final cut = math.min(w * 0.2, 3.0);
      return level.isOdd
          ? (-w / 2 + cut, w / 2, -dz / 2, front)
          : (-w / 2, w / 2 - cut, -dz / 2, front);
    }
    final x1 = w / 2 - (stairs ? AreaBuilding.stairsWidth : 0);
    final shopFront =
        level == 0 &&
        (b.ground == GroundFloor.shop || b.ground == GroundFloor.entrance);
    final f = walkways && !shopFront
        ? front - AreaBuilding.walkwayDepth
        : front;
    return (-w / 2, x1, -dz / 2, f);
  }

  /// Flats on each walkway floor (each about 4 m wide).
  int get flats {
    final (x0, x1, _, _) = body(1);
    return math.max(1, ((x1 - x0) / 4).floor());
  }

  /// The building's height to the top of its walls (m).
  double get wallTop => b.floors * b.storey;

  /// A dome's half sizes across (x) and front to back (z), the z of its
  /// middle (a half-dome's is near the back, its flat wall there) and
  /// its height.
  (double, double, double, double) get dome {
    // (A dome a little squashed; a cone taller.)
    final h = b.floors * b.storey + (b.form == BuildingForm.cone ? 1.6 : 0.6);
    if (b.form == BuildingForm.halfDome) {
      return (w / 2 - 0.6, dz - 0.9, -dz / 2 + 0.3, h);
    }
    return (w / 2 - 0.6, dz / 2 - 0.6, 0, h);
  }

  /// A garage door's width, and whether a door for people fits beside it.
  (double, bool) get garage {
    final (x0, x1, _, _) = body(0);
    final len = x1 - x0;
    final gw = math.min(3.0, len - 1.0);
    return (gw, len >= gw + 2.4);
  }

  /// An auto shop's ground floor ([GroundFloor.bays]): its office's width
  /// at the left end of the front (a glass door and a window), and its
  /// service bays' middles along the front (from the body's left end),
  /// each [bayWidth] wide with a pillar between: as many as fit, the run
  /// of them in the middle of what is left.
  (double, List<double>) get serviceBays {
    final (x0, x1, _, _) = body(0);
    final len = x1 - x0;
    const office = 2.8, step = bayWidth + bayPillar;
    final n = math.max(1, ((len - office - bayPillar) / step).floor());
    final run = n * step - bayPillar;
    final start = office + (len - office - run) / 2;
    return (
      office,
      [for (var k = 0; k < n; k++) start + k * step + bayWidth / 2],
    );
  }

  static const bayWidth = 3.0, bayPillar = 0.45;

  /// A service bay's door height in a storey [s] high (room over it for
  /// the sign band).
  static double bayHeight(double s) => math.min(3.0, s - 1.1);

  /// A walled compound's gate width, its wall's thickness and height,
  /// and its corner towers' radius.
  double get gate => math.min(3.2, w - 2.0);
  static const wallThick = 0.45;
  double get towerR => (math.min(w, dz) * 0.12).clamp(1.0, 2.2);

  /// A walled compound's corner towers' middles (each a little out past
  /// its corner, the corner inside it).
  List<(double, double)> get towers {
    final ix = w / 2 - towerR * 0.7, iz = dz / 2 - towerR * 0.7;
    return [(-ix, -iz), (ix, -iz), (ix, iz), (-ix, iz)];
  }

  /// A round tower's radius.
  double get towerRadius => math.min(w, dz) / 2 - 0.6;

  /// Where the front of a dome's, a half-dome's, a cone's or a tower's
  /// arched porch stands (z).
  double get porchFront =>
      b.form == BuildingForm.tower ? towerRadius + 0.5 : dz / 2 - 0.1;

  /// How wide a back or side house door is, and how much wall it needs.
  static const otherWidth = 1.0, otherWall = 1.9;

  /// How far a back or side door's arched porch stands out from a round
  /// wall (a dome's, a tower's, a rounded end's, an arch hut's side).
  static const otherPorch = 0.4;

  /// Whether the door in [side] (not the front) stands in an arched porch.
  bool porchOn(DoorSide side) => switch (b.form) {
    BuildingForm.dome || BuildingForm.cone || BuildingForm.tower => true,
    BuildingForm.halfDome => side != DoorSide.back,
    BuildingForm.rounded ||
    BuildingForm.arch => side == DoorSide.left || side == DoorSide.right,
    _ => false,
  };

  /// Where outside stairs leave its right wall free: from its back to here
  /// (z).
  double get rightWallTo {
    final f = body(0).$4;
    if (stairs) {
      final long = ((b.storey / 2) / 0.19).ceil() * 0.28 + 1.1;
      return body(1).$4 - long - 0.1;
    }
    if (b.roofStairs &&
        b.form == BuildingForm.box &&
        b.roof == BuildingRoof.flat) {
      return roofGap.$1 - 0.1;
    }
    return f;
  }

  /// The door in its [side] (its back, its left or its right wall), in the
  /// middle of the wall; null where there is no wall for one.
  /// ([taken]: the floors already open behind other doors, x0, z0, x1, z1.)
  BuildingDoor? _otherDoor(
    DoorSide side,
    List<(double, double, double, double)> taken,
  ) {
    final name = side.name;
    BuildingDoor at(double x, double z, [double width = otherWidth]) =>
        BuildingDoor('${name}_door', 0, x, 0, z, width, side: side);
    final back = side == DoorSide.back;
    final sx = side.ox.toDouble();
    switch (b.form) {
      case BuildingForm.walled:
        final wide = math.min(3.2, (back ? w : dz) - 2.0);
        return BuildingDoor(
          '${name}_gate',
          0,
          sx * w / 2,
          0,
          back ? -dz / 2 : 0,
          wide,
          side: side,
        );
      case BuildingForm.tower:
        final r = towerRadius + otherPorch;
        return at(sx * r, back ? -r : 0);
      case BuildingForm.arch:
        if (back) return at(0, -dz / 2);
        // (A low hut's side is all roof.)
        if (arch.$2 < 3) return null;
        return at(sx * (arch.$1 + otherPorch), 0);
      case BuildingForm.dome || BuildingForm.cone || BuildingForm.halfDome:
        final (rx, rz, mz, _) = dome;
        if (b.form == BuildingForm.halfDome) {
          if (back) return at(0, mz);
          // (Beside its flat back.)
          return rz < 2.4 ? null : at(sx * (rx + otherPorch), mz + 1.15);
        }
        return at(sx * (rx + otherPorch), back ? mz - rz - otherPorch : mz);
      case BuildingForm.rounded when !back:
        return at(sx * (w / 2 + otherPorch), middle);
      case BuildingForm.box || BuildingForm.containers || BuildingForm.rounded:
        final (x0, x1, zb, zf) = body(0);
        final x = back
            ? (x0 + x1) / 2
            : side == DoorSide.left
            ? x0
            : x1;
        final to = side == DoorSide.right ? rightWallTo : zf;
        if (!back && to - zb < otherWall) return null;
        final z = back ? zb : (zb + to) / 2;
        if (!entrance) return at(x, z);
        // (A school's: a pair of its doors, an entry behind them as deep
        // as there is room for; no room: a house door.)
        final long = back ? x1 - x0 : to - zb;
        const half = pairWidth / 2;
        var deep = math.min(3.0, (back ? zf - zb : x1 - x0) - 0.6);
        for (final (ax, az, cx, cz) in taken) {
          final a = [side.along(ax - x, az - z), side.along(cx - x, cz - z)]
            ..sort();
          if (a.last < -half - 0.2 || a.first > half + 0.2) continue;
          final o = math.max(
            side.out(ax - x, az - z),
            side.out(cx - x, cz - z),
          );
          deep = math.min(deep, -o - 0.4);
        }
        if (long < pairWidth + 0.9 || deep < 1.2) return at(x, z);
        return BuildingDoor(
          '${name}_door',
          0,
          x,
          0,
          z,
          pairWidth,
          side: side,
          depth: deep,
        );
    }
  }

  /// Its back and side doors ([AreaBuilding.backDoor] and so on), where
  /// there is wall for them.
  late final List<BuildingDoor> otherDoors = () {
    final out = <BuildingDoor>[];
    final taken = [
      if (entrance)
        (entrySpan.$1, entryFront - entryDepth, entrySpan.$2, entryFront),
    ];
    for (final side in DoorSide.values) {
      if (!b.doorOn(side)) continue;
      final o = _otherDoor(side, taken);
      if (o == null) continue;
      out.add(o);
      if (o.depth > 0) taken.add(otherEntry(o));
    }
    return out;
  }();

  /// The open floor behind [o], a back or side pair of a school's doors
  /// (x0, z0, x1, z1).
  static (double, double, double, double) otherEntry(BuildingDoor o) {
    final (ax, az) = o.side.place(-o.width / 2, 0);
    final (cx, cz) = o.side.place(o.width / 2, -o.depth);
    return (
      o.x + math.min(ax, cx),
      o.z + math.min(az, cz),
      o.x + math.max(ax, cx),
      o.z + math.max(az, cz),
    );
  }

  /// An arch hut's half width and height.
  (double, double) get arch =>
      (w / 2 - 0.1, math.min(w / 2 - 0.1, b.floors * b.storey + 1.0));
}

/// [b]'s doors (in its own space: see [BuildingDoor]): its front's, then
/// its back's and its sides'.
List<BuildingDoor> buildingDoors(AreaBuilding b) {
  final p = BuildingPlan(b);
  return [..._frontDoors(b, p), ...p.otherDoors];
}

List<BuildingDoor> _frontDoors(AreaBuilding b, BuildingPlan p) {
  final doors = <BuildingDoor>[];
  if (b.form == BuildingForm.arch) {
    if (b.ground != GroundFloor.plain) {
      final width = b.ground == GroundFloor.house ? 1.0 : 1.6;
      doors.add(BuildingDoor('door', 0, 0, 0, p.dz / 2, width));
    }
    return doors;
  }
  if (b.form == BuildingForm.walled) {
    doors.add(BuildingDoor('gate', 0, 0, 0, p.dz / 2, p.gate));
    return doors;
  }
  if (!b.form.fronted) {
    final width = switch (b.ground) {
      GroundFloor.plain => 0.0,
      GroundFloor.house => 1.0,
      _ => 1.6,
    };
    if (width > 0) {
      doors.add(BuildingDoor('door', 0, 0, 0, p.porchFront, width));
    }
    return doors;
  }
  final (gx0, gx1, _, gFront) = p.body(0);
  switch (b.ground) {
    case GroundFloor.shop:
      // (Beside the shop window, at its right.)
      doors.add(BuildingDoor('door', 0, gx1 - 1.6, 0, gFront, 1.2));
    case GroundFloor.house:
      doors.add(BuildingDoor('door', 0, (gx0 + gx1) / 2, 0, gFront, 1.0));
    case GroundFloor.lobby:
      doors.add(BuildingDoor('door', 0, (gx0 + gx1) / 2, 0, gFront, 1.8));
    case GroundFloor.garage:
      final (gw, side) = p.garage;
      doors.add(BuildingDoor('garage', 0, gx0 + 0.5 + gw / 2, 0, gFront, gw));
      if (side) doors.add(BuildingDoor('door', 0, gx1 - 0.9, 0, gFront, 0.9));
    case GroundFloor.stall:
      doors.add(
        BuildingDoor('door', 0, (gx0 + gx1) / 2, 0, gFront, gx1 - gx0 - 1.0),
      );
    case GroundFloor.bays:
      // (The office's glass door, then each bay's roll-up door.)
      final (_, mids) = p.serviceBays;
      doors.add(BuildingDoor('door', 0, gx0 + 1.0, 0, gFront, 1.0));
      for (final (k, m) in mids.indexed) {
        doors.add(
          BuildingDoor(
            'bay_${k + 1}',
            0,
            gx0 + m,
            0,
            gFront,
            BuildingPlan.bayWidth,
          ),
        );
      }
    case GroundFloor.entrance:
      for (final (key, x) in p.entryPairs) {
        doors.add(
          BuildingDoor(key, 0, x, 0, p.entryFront, BuildingPlan.pairWidth),
        );
      }
    case GroundFloor.plain:
      break;
  }
  if (p.walkways) {
    for (var f = 1; f < b.floors; f++) {
      final (x0, x1, _, front) = p.body(f);
      final n = p.flats, step = (x1 - x0) / n;
      for (var k = 0; k < n; k++) {
        doors.add(
          BuildingDoor(
            'flat_${f + 1}${(k + 1).toString().padLeft(2, '0')}',
            f,
            x0 + step * k + step * 0.3,
            f * b.storey,
            front,
            0.9,
          ),
        );
      }
    }
  }
  return doors;
}

/// [b]'s footprint in [d] (room space metres: x0, z0, x1, z1).
(double, double, double, double) buildingRect(RoomDesign d, AreaBuilding b) {
  final (cx, cz) = b.cells;
  final x0 = b.x * RoomDesign.cell - d.widthM / 2;
  final z0 = b.z * RoomDesign.cell - d.depthM / 2;
  return (x0, z0, x0 + cx * RoomDesign.cell, z0 + cz * RoomDesign.cell);
}

/// How far ([x], [z]) in [d]'s room space is inside [b]'s footprint
/// (m; below 0: outside). Rounded forms by their own shape.
double buildingInside(RoomDesign d, AreaBuilding b, double x, double z) {
  final (x0, z0, x1, z1) = buildingRect(d, b);
  final cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
  final s = math.sin(b.facing.yaw), c = math.cos(b.facing.yaw);
  // (Into its own space: the turn undone.)
  final dx = x - cx, dzr = z - cz;
  final lx = dx * c - dzr * s, lz = dx * s + dzr * c;
  final p = BuildingPlan(b);
  // (A deck along the front.)
  final deck = p.deck
      ? math.min(p.w / 2 - lx.abs(), math.min(p.dz / 2 - lz, lz - p.front))
      : math.max(
          // (A porch's slab, a clock tower's foot.)
          p.porch
              ? math.min(
                  p.porchSide.$2 - lx,
                  math.min(
                    lx - p.porchSide.$1,
                    math.min(
                      p.entryFront + BuildingPlan.porchDepth - lz,
                      lz + p.dz / 2,
                    ),
                  ),
                )
              : double.negativeInfinity,
          p.clockTower
              ? math.min(
                  p.tower.$2 - lx,
                  math.min(
                    lx - p.tower.$1,
                    math.min(
                      p.front + BuildingPlan.towerOut - lz,
                      lz + p.dz / 2,
                    ),
                  ),
                )
              : double.negativeInfinity,
        );
  double box(double x0, double x1, double z0, double z1) =>
      math.min(math.min(lx - x0, x1 - lx), math.min(lz - z0, z1 - lz));
  switch (b.form) {
    case BuildingForm.box:
      // (Side stairs stand on the land.)
      final x1 = p.stairs ? p.w / 2 - AreaBuilding.stairsWidth : p.w / 2;
      return math.max(deck, box(-p.w / 2, x1, -p.dz / 2, p.front));
    case BuildingForm.containers:
      final (x0, x1, z0, z1) = p.body(0);
      return math.max(deck, box(x0, x1, z0, z1));
    case BuildingForm.arch:
      final (rx, _) = p.arch;
      return box(-rx, rx, -p.dz / 2, p.dz / 2);
    case BuildingForm.rounded:
      final r = p.corner;
      final hd = (p.front + p.dz / 2) / 2;
      final qx = lx.abs() - (p.w / 2 - r),
          qz = (lz - p.middle).abs() - (hd - r);
      final out = math.sqrt(
        math.pow(math.max(qx, 0), 2) + math.pow(math.max(qz, 0), 2),
      );
      return math.max(deck, r - out - math.min(0.0, math.max(qx, qz)));
    case BuildingForm.dome:
    case BuildingForm.halfDome:
    case BuildingForm.cone:
      final (rx, rz, mz, _) = p.dome;
      if (b.form == BuildingForm.halfDome && lz < mz) {
        // (Behind its flat wall: how far from the wall, past its ends too.)
        final past = math.max(0.0, lx.abs() - rx);
        return -math.sqrt(past * past + (mz - lz) * (mz - lz));
      }
      final k = math.sqrt(math.pow(lx / rx, 2) + math.pow((lz - mz) / rz, 2));
      return (1 - k) * math.min(rx, rz);
    case BuildingForm.tower:
      return p.towerRadius - math.sqrt(lx * lx + lz * lz);
    case BuildingForm.walled:
      // (Its wall's band round the footprint, and its corner towers.)
      const t = BuildingPlan.wallThick;
      final hw = p.w / 2, hd = p.dz / 2;
      final ring = math.min(
        box(-hw, hw, -hd, hd),
        -box(-hw + t, hw - t, -hd + t, hd - t),
      );
      var towers = double.negativeInfinity;
      if (b.corners) {
        for (final (cx, czz) in p.towers) {
          towers = math.max(
            towers,
            p.towerR - math.sqrt(math.pow(lx - cx, 2) + math.pow(lz - czz, 2)),
          );
        }
      }
      return math.max(ring, towers);
  }
}

/// A point of [b]'s own space ([x], [y] over its ground floor, [z]) in
/// [d]'s room space, its ground floor at [base].
(double, double, double) buildingToRoom(
  RoomDesign d,
  AreaBuilding b,
  double base,
  double x,
  double y,
  double z,
) {
  final (x0, z0, x1, z1) = buildingRect(d, b);
  final cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
  final s = math.sin(b.facing.yaw), c = math.cos(b.facing.yaw);
  return (cx + x * c + z * s, base + y, cz - x * s + z * c);
}

/// A building's colourway: its wall, trim, accent (doors, frames, signs,
/// a dome's band) and roof (a dome's or a tower's cap) colours.
class BuildingColourway {
  const BuildingColourway(
    this.id,
    this.label,
    this.wall,
    this.trim,
    this.accent,
    this.roof,
  );
  final String id, label;
  final int wall, trim, accent, roof;

  /// [b] in these colours (its finishes kept).
  AreaBuilding on(AreaBuilding b) => b.copyWith(
    wallColour: () => wall,
    trim: trim,
    accent: accent,
    roofColour: roof,
  );
}

/// Bold colourways for every building (one plain and faithful: 'plain').
const buildingColourways = [
  BuildingColourway(
    'capsule',
    'Capsule white, red cap',
    0xFFF2F0EA,
    0xFF2E4A6A,
    0xFF2F7FD0,
    0xFFE0483C,
  ),
  BuildingColourway(
    'mint',
    'Mint and coral',
    0xFF9ED8C0,
    0xFFF4F0E6,
    0xFFF0704C,
    0xFF2F8A7A,
  ),
  BuildingColourway(
    'lemon',
    'Lemon and grape',
    0xFFF2D24A,
    0xFFF8F4EA,
    0xFF6A4AB0,
    0xFF6A4AB0,
  ),
  BuildingColourway(
    'bubblegum',
    'Bubblegum and teal',
    0xFFF4B4C8,
    0xFFFFF6F0,
    0xFF2FA8A0,
    0xFFE04888,
  ),
  BuildingColourway(
    'tangerine',
    'Tangerine and green',
    0xFFF08A3C,
    0xFFF6EEDC,
    0xFF2E5A8C,
    0xFF3A9A5A,
  ),
  BuildingColourway(
    'sky',
    'Sky and sun',
    0xFF7EB8E8,
    0xFFF6F2E8,
    0xFFF2C434,
    0xFFF2C434,
  ),
  BuildingColourway(
    'neon',
    'Night neon',
    0xFF3A3450,
    0xFFE84AA0,
    0xFF4AE0C8,
    0xFF2A2638,
  ),
  BuildingColourway(
    'plain',
    'Plain',
    0xFFE4D2AE,
    0xFFF0ECE2,
    0xFF3E6A8C,
    0xFF5A5660,
  ),
];

/// Starting points for a new building: each a kind of building put
/// together from the kit's parts at a typical size. Every size, part and
/// colour can be changed after (they are not fixed presets).
enum BuildingType {
  house('House'),
  shop('Corner shop'),
  mainStreet('Brick main street shop'),
  stall('Market stall'),
  garage('Garage'),
  workshop('Workshop'),
  autoShop('Auto shop'),
  school('Japanese school (anime)'),
  shack('Corrugated shack'),
  terrace('Terraced row'),
  flats('Walk-up flats'),
  cityBlock('City block'),
  nightBlock('Narrow night block'),
  screenBlock('Block with a big screen'),
  office('Office tower'),
  glassTower('Round glass tower'),
  inn('Inn'),
  adobe('Adobe house'),
  desertStack('Stacked desert house'),
  fort('Walled fort'),
  capsule('Capsule block'),
  domeHouse('House with a dome'),
  domeComplex('Dome complex'),
  towerWing('Tower and wing'),
  hut('Arch hut'),
  containers('Stacked containers'),
  cabin('Log cabin');

  const BuildingType(this.label);
  final String label;

  /// This kind of building with its back left cell at ([x], [z]).
  AreaBuilding make(String id, int x, int z) {
    final b = AreaBuilding(id: id, x: x, z: z);
    return switch (this) {
      house => b.copyWith(
        width: 18,
        depth: 16,
        roof: BuildingRoof.pitched,
        wall: WallFinish.siding,
      ),
      shop => b.copyWith(
        width: 16,
        depth: 18,
        ground: GroundFloor.shop,
        shutter: ShutterState.open,
        awning: true,
        clutter: false,
      ),
      mainStreet => b.copyWith(
        width: 20,
        depth: 20,
        wall: WallFinish.brick,
        ground: GroundFloor.shop,
        awning: true,
        clutter: false,
        trim: 0xFFF2E8D0,
        accent: 0xFF2E6A4A,
      ),
      stall => b.copyWith(
        width: 10,
        depth: 7,
        floors: 1,
        ground: GroundFloor.stall,
        roof: BuildingRoof.shed,
        wall: WallFinish.boards,
        awning: true,
        sign: false,
        accent: 0xFFD8483C,
      ),
      garage => b.copyWith(
        width: 14,
        depth: 14,
        floors: 1,
        storey: 3.4,
        ground: GroundFloor.garage,
        roof: BuildingRoof.shed,
        wall: WallFinish.cast,
        roofFinish: RoofFinish.metal,
      ),
      workshop => b.copyWith(
        width: 20,
        depth: 18,
        floors: 2,
        storey: 3.6,
        ground: GroundFloor.garage,
        shutter: ShutterState.open,
        upper: UpperFloors.bands,
        roof: BuildingRoof.pitched,
        roofFinish: RoofFinish.metal,
        wall: WallFinish.metal,
        wallColour: () => 0xFF7C98A8,
        clutter: false,
      ),
      // A low auto shop: the office at the left, three service bays with
      // roll-up doors, a sign band over them (master list 10j3).
      autoShop => b.copyWith(
        width: 28,
        depth: 20,
        floors: 1,
        storey: 3.9,
        ground: GroundFloor.bays,
        shutter: ShutterState.open,
        roof: BuildingRoof.flat,
        wall: WallFinish.stucco,
        wallColour: () => 0xFFE8E6E0,
        accent: 0xFF2E5CA8,
        trim: 0xFFD83A30,
        clutter: false,
      ),
      school => b.copyWith(
        width: 68,
        depth: 26,
        floors: 3,
        storey: 3.6,
        ground: GroundFloor.entrance,
        upper: UpperFloors.classrooms,
        roof: BuildingRoof.flat,
        wall: WallFinish.plaster,
        trim: 0xFFFFFFFF,
        accent: 0xFF2E7C8C,
        roofColour: 0xFF8C9C9A,
        clockTower: true,
        roofFence: true,
        sign: false,
      ),
      shack => b.copyWith(
        width: 8,
        depth: 8,
        floors: 1,
        storey: 2.6,
        roof: BuildingRoof.shed,
        wall: WallFinish.metal,
        wallColour: () => 0xFFA87A5A,
        roofColour: 0xFF8C8C84,
        roofFinish: RoofFinish.metal,
      ),
      terrace => b.copyWith(
        width: 48,
        depth: 16,
        units: 5,
        roof: BuildingRoof.pitched,
        wall: WallFinish.brick,
      ),
      flats => b.copyWith(
        width: 24,
        depth: 18,
        floors: 4,
        upper: UpperFloors.walkways,
        stairs: true,
        wall: WallFinish.cast,
        wallColour: () => 0xFFE6E0D2,
      ),
      cityBlock => b.copyWith(
        width: 28,
        depth: 24,
        floors: 6,
        ground: GroundFloor.shop,
        awning: true,
        wall: WallFinish.cast,
        wallColour: () => 0xFFD8C8A8,
        acUnits: true,
      ),
      nightBlock => b.copyWith(
        width: 12,
        depth: 18,
        floors: 7,
        ground: GroundFloor.shop,
        shutter: ShutterState.closed,
        upper: UpperFloors.balconies,
        wall: WallFinish.tiles,
        wallColour: () => 0xFF4A4060,
        trim: 0xFFE84AA0,
        accent: 0xFF4AE0C8,
        acUnits: true,
        fireEscape: true,
        crown: true,
      ),
      screenBlock => b.copyWith(
        width: 24,
        depth: 20,
        floors: 8,
        ground: GroundFloor.lobby,
        wall: WallFinish.cast,
        wallColour: () => 0xFF8C9AA8,
        screen: true,
        crown: true,
        acUnits: true,
      ),
      office => b.copyWith(
        width: 24,
        depth: 24,
        floors: 16,
        storey: 3.6,
        ground: GroundFloor.lobby,
        upper: UpperFloors.glass,
        wall: WallFinish.cast,
        wallColour: () => 0xFFC8CCD0,
        trim: 0xFF6C7884,
        crown: true,
      ),
      glassTower => b.copyWith(
        width: 22,
        depth: 22,
        floors: 14,
        form: BuildingForm.tower,
        ground: GroundFloor.lobby,
        wall: WallFinish.tiles,
        wallColour: () => 0xFF2E8AA8,
        roof: BuildingRoof.flat,
      ),
      inn => b.copyWith(
        width: 20,
        depth: 16,
        roof: BuildingRoof.pitched,
        timbered: true,
        wall: WallFinish.stucco,
        wallColour: () => 0xFFEFE4C8,
        accent: 0xFF7A3E2A,
        roofColour: 0xFF6E5A4A,
      ),
      adobe => b.copyWith(
        width: 16,
        depth: 14,
        floors: 1,
        wall: WallFinish.cob,
        beams: true,
        arches: true,
        clutter: false,
      ),
      desertStack => b.copyWith(
        width: 18,
        depth: 16,
        floors: 1,
        wall: WallFinish.cob,
        beams: true,
        arches: true,
        clutter: false,
        roofStairs: true,
        wings: const [
          BuildingWing(
            side: WingSide.top,
            along: -2,
            back: 2,
            part: AreaBuilding(
              id: '',
              x: 0,
              z: 0,
              width: 10,
              depth: 8,
              floors: 1,
              wall: WallFinish.cob,
              beams: true,
              arches: true,
              clutter: false,
            ),
          ),
        ],
      ),
      fort => b.copyWith(
        width: 40,
        depth: 36,
        floors: 1,
        storey: 3.6,
        form: BuildingForm.walled,
        wall: WallFinish.cob,
        shutter: ShutterState.closed,
        roof: BuildingRoof.overhang,
        roofColour: 0xFFD06A3A,
      ),
      capsule => b.copyWith(
        width: 22,
        depth: 14,
        floors: 3,
        form: BuildingForm.rounded,
        upper: UpperFloors.bands,
        roof: BuildingRoof.round,
        wallColour: () => 0xFFF2F0EA,
        accent: 0xFF2F7FD0,
      ),
      domeHouse => b.copyWith(
        width: 16,
        depth: 14,
        roof: BuildingRoof.pitched,
        wallColour: () => 0xFFF2F0EA,
        roofColour: 0xFFE0483C,
        wings: const [
          BuildingWing(
            side: WingSide.right,
            part: AreaBuilding(
              id: '',
              x: 0,
              z: 0,
              width: 14,
              depth: 14,
              floors: 1,
              form: BuildingForm.dome,
              ground: GroundFloor.plain,
              wallColour: 0xFFF2F0EA,
              roofColour: 0xFFE0483C,
            ),
          ),
        ],
      ),
      domeComplex => b.copyWith(
        width: 22,
        depth: 22,
        floors: 2,
        form: BuildingForm.dome,
        ground: GroundFloor.lobby,
        wallColour: () => 0xFFF2F0EA,
        roofColour: 0xFF2F7FD0,
        wings: const [
          BuildingWing(
            side: WingSide.left,
            along: 4,
            part: AreaBuilding(
              id: '',
              x: 0,
              z: 0,
              width: 14,
              depth: 10,
              floors: 1,
              form: BuildingForm.rounded,
              ground: GroundFloor.plain,
              upper: UpperFloors.bands,
              roof: BuildingRoof.round,
              wallColour: 0xFFF2F0EA,
              accent: 0xFF2F7FD0,
            ),
          ),
          BuildingWing(
            side: WingSide.right,
            along: 4,
            part: AreaBuilding(
              id: '',
              x: 0,
              z: 0,
              width: 12,
              depth: 12,
              floors: 1,
              form: BuildingForm.halfDome,
              ground: GroundFloor.plain,
              wallColour: 0xFFF2F0EA,
              roofColour: 0xFF2F7FD0,
            ),
          ),
        ],
      ),
      towerWing => b.copyWith(
        width: 18,
        depth: 14,
        floors: 2,
        roof: BuildingRoof.flat,
        wall: WallFinish.stucco,
        wallColour: () => 0xFFF2D24A,
        accent: 0xFF6A4AB0,
        wings: const [
          BuildingWing(
            side: WingSide.left,
            part: AreaBuilding(
              id: '',
              x: 0,
              z: 0,
              width: 10,
              depth: 10,
              floors: 5,
              form: BuildingForm.tower,
              ground: GroundFloor.plain,
              wallColour: 0xFFF2D24A,
              roofColour: 0xFF6A4AB0,
            ),
          ),
        ],
      ),
      hut => b.copyWith(
        width: 12,
        depth: 18,
        floors: 1,
        form: BuildingForm.arch,
        wall: WallFinish.metal,
        wallColour: () => 0xFFB4B8B0,
      ),
      containers => b.copyWith(
        width: 14,
        depth: 7,
        floors: 3,
        form: BuildingForm.containers,
        wall: WallFinish.metal,
        upper: UpperFloors.portholes,
      ),
      // (A mountain cabin: one floor of logs under a steep shingle roof,
      // a deck along its front, warm windows.)
      cabin => b.copyWith(
        width: 14,
        depth: 12,
        floors: 1,
        roof: BuildingRoof.pitched,
        wall: WallFinish.logs,
        trim: 0xFFE8DCC0,
        accent: 0xFFC8402E,
        roofColour: 0xFF4A4650,
        deck: true,
        clutter: false,
        sign: false,
      ),
    };
  }
}

/// Looks any building can be given, from the same parts: its finishes,
/// roof, colours and extras (its form, size and floors kept; its wings
/// too).
enum BuildingStyle {
  futurist('Round futurist'),
  adobe('Desert adobe'),
  city('Dense city'),
  rpg('Storybook town');

  const BuildingStyle(this.label);
  final String label;

  /// [b] in this style (its wings too).
  AreaBuilding on(AreaBuilding b) {
    final s = _part(b);
    return s.copyWith(
      wings: [for (final w in b.wings) w.copyWith(part: _part(w.part))],
    );
  }

  AreaBuilding _part(AreaBuilding b) {
    final fronted = b.form.fronted;
    return switch (this) {
      futurist => b.copyWith(
        wall: WallFinish.stucco,
        wallColour: () => 0xFFF2F0EA,
        trim: 0xFF2E4A6A,
        accent: 0xFF2F7FD0,
        roofColour: 0xFFE0483C,
        roof: fronted ? BuildingRoof.round : b.roof,
        roofFinish: RoofFinish.standard,
        upper: b.upper == UpperFloors.windows ? UpperFloors.bands : b.upper,
        arches: true,
        beams: false,
        timbered: false,
        acUnits: false,
      ),
      adobe => b.copyWith(
        wall: WallFinish.cob,
        wallColour: () => null,
        trim: 0xFFF2E6CC,
        accent: 0xFF2E6A8C,
        roofColour: 0xFFB0603A,
        roof: fronted ? BuildingRoof.flat : b.roof,
        roofFinish: RoofFinish.standard,
        upper: b.upper == UpperFloors.glass ? UpperFloors.windows : b.upper,
        arches: true,
        beams: true,
        timbered: false,
        acUnits: false,
        screen: false,
        crown: false,
      ),
      city => b.copyWith(
        wall: b.floors >= 4 ? WallFinish.cast : WallFinish.brick,
        wallColour: () => b.floors >= 4 ? 0xFFD8C8A8 : null,
        trim: 0xFFF0ECE2,
        accent: 0xFFE84AA0,
        roofColour: 0xFF4A4A52,
        roof: fronted ? BuildingRoof.flat : b.roof,
        roofFinish: RoofFinish.standard,
        arches: false,
        beams: false,
        timbered: false,
        acUnits: b.floors >= 2,
        fireEscape: b.floors >= 3,
        clutter: true,
        awning: b.ground != GroundFloor.plain,
      ),
      rpg => b.copyWith(
        wall: WallFinish.stucco,
        wallColour: () => 0xFFEFE4C8,
        trim: 0xFFF6F0E0,
        accent: 0xFF7A3E2A,
        roofColour: 0xFF6E5A4A,
        roof: fronted ? BuildingRoof.pitched : b.roof,
        roofFinish: b.floors <= 1 ? RoofFinish.thatch : RoofFinish.shingle,
        upper: b.upper == UpperFloors.glass ? UpperFloors.windows : b.upper,
        arches: false,
        beams: false,
        timbered: true,
        acUnits: false,
        fireEscape: false,
        screen: false,
        crown: false,
      ),
    };
  }
}
