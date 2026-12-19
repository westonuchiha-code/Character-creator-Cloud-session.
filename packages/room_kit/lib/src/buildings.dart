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
  tower('Round tower');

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
  cob('Cob', 0xFFD0884C, 'stucco');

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

/// A shopfront's rolling shutter.
enum ShutterState {
  none('None'),
  open('Open'),
  closed('Closed');

  const ShutterState(this.label);
  final String label;
}

/// At most this many buildings in an area.
const maxBuildings = 24;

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
    this.rooms = const {},
  });

  final String id;

  /// The footprint: its back left cell, its size along the front
  /// ([width]) and front to back ([depth]), in cells.
  final int x, z, width, depth;
  final BuildingFacing facing;
  final BuildingForm form;

  /// Floors (the ground floor one of them) and each one's height (m).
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

  /// A shopfront's shutter, whether it has a sign board (a blank
  /// picture slot), side stairs up to outside walkways, and rooftop
  /// clutter (a water tank, air-conditioning units) on a flat roof.
  /// On a dome, a half-dome or a tower, [clutter] is a little round
  /// turret and an antenna.
  final ShutterState shutter;
  final bool sign, stairs, clutter;

  /// Arched tops on its doors and french windows (boxy and rounded
  /// forms; the others' doors are always arched).
  final bool arches;

  /// A boxy, rounded or container building raised over a timber deck
  /// along its front, with steps down at its left end and railings.
  final bool deck;

  /// Timber beam ends sticking out of a boxy or rounded building's front
  /// and back under its roof line (adobe).
  final bool beams;

  /// Its windows lit (night).
  final bool lit;

  /// The room each door leads to (a door's key: a room's name).
  final Map<String, String> rooms;

  static const maxFloors = 8, minSize = 8, maxSize = 80;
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
    bool? stairs,
    bool? clutter,
    bool? arches,
    bool? deck,
    bool? beams,
    bool? lit,
    Map<String, String>? rooms,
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
    stairs: stairs ?? this.stairs,
    clutter: clutter ?? this.clutter,
    arches: arches ?? this.arches,
    deck: deck ?? this.deck,
    beams: beams ?? this.beams,
    lit: lit ?? this.lit,
    rooms: rooms ?? this.rooms,
  );

  /// Kept within its limits and inside [d]'s grid; links only for its
  /// own doors.
  AreaBuilding fittedTo(RoomDesign d) {
    final w = width.clamp(minSize, maxSize).toInt();
    final dp = depth.clamp(minSize, maxSize).toInt();
    final b = copyWith(
      width: w,
      depth: dp,
      floors: floors.clamp(1, maxFloors).toInt(),
      storey: (storey.clamp(minStorey, maxStorey) * 10).round() / 10,
      trim: 0xFF000000 | trim,
      accent: 0xFF000000 | accent,
      roofColour: 0xFF000000 | roofColour,
      wallColour: () => wallColour == null ? null : 0xFF000000 | wallColour!,
    );
    final (cx, cz) = b.cells;
    final keys = {for (final o in buildingDoors(b)) o.key};
    return b.copyWith(
      x: x.clamp(0, math.max(0, d.width - cx)).toInt(),
      z: z.clamp(0, math.max(0, d.depth - cz)).toInt(),
      rooms: {
        for (final e in rooms.entries)
          if (keys.contains(e.key) && e.value.isNotEmpty) e.key: e.value,
      },
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'x': x,
    'z': z,
    'width': width,
    'depth': depth,
    'facing': facing.name,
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
    'stairs': stairs,
    'clutter': clutter,
    'arches': arches,
    'deck': deck,
    'beams': beams,
    'lit': lit,
    if (rooms.isNotEmpty) 'rooms': rooms,
  };

  static AreaBuilding? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    T named<T extends Enum>(List<T> all, Object? v, T fallback) =>
        all.where((e) => e.name == v).firstOrNull ?? fallback;
    int whole(String k, int fallback) => (j[k] as num?)?.toInt() ?? fallback;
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
      storey: (j['storey'] as num?)?.toDouble() ?? plain.storey,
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
      stairs: j['stairs'] == true,
      clutter: j['clutter'] != false,
      arches: j['arches'] == true,
      deck: j['deck'] == true,
      beams: j['beams'] == true,
      lit: j['lit'] == true,
      rooms: {
        if (j['rooms'] is Map)
          for (final e in (j['rooms'] as Map).entries)
            if (e.key is String && e.value is String)
              e.key as String: e.value as String,
      },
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
      other.stairs == stairs &&
      other.clutter == clutter &&
      other.arches == arches &&
      other.deck == deck &&
      other.beams == beams &&
      other.roofFinish == roofFinish &&
      other.lit == lit &&
      _mapEq(other.rooms, rooms);

  @override
  int get hashCode => Object.hash(
    Object.hash(id, x, z, width, depth, facing, floors, storey),
    Object.hash(ground, upper, roof, wall, wallColour, trim, accent),
    Object.hash(roofColour, shutter, sign, stairs, clutter, arches, lit),
    Object.hash(form, deck, beams, roofFinish),
    Object.hashAllUnordered(rooms.entries.map((e) => '${e.key}=${e.value}')),
  );
}

bool _mapEq(Map<String, String> a, Map<String, String> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

/// A building's door: its [key], its floor, and where it is in the
/// building's own space (metres: x along the front, z toward the front,
/// its ground floor's floor at y 0; it faces +z there).
class BuildingDoor {
  const BuildingDoor(this.key, this.floor, this.x, this.y, this.z, this.width);
  final String key;
  final int floor;
  final double x, y, z, width;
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

  /// How high its ground floor stands over the pavement (a deck's).
  double get lift => deck ? AreaBuilding.deckHeight : 0;

  /// Where its body's front stands with no walkways (a deck's back).
  double get front => dz / 2 - (deck ? AreaBuilding.deckDepth : 0);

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
    final shopFront = level == 0 && b.ground == GroundFloor.shop;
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

  /// A round tower's radius.
  double get towerRadius => math.min(w, dz) / 2 - 0.6;

  /// Where the front of a dome's, a half-dome's, a cone's or a tower's
  /// arched porch stands (z).
  double get porchFront =>
      b.form == BuildingForm.tower ? towerRadius + 0.5 : dz / 2 - 0.1;

  /// An arch hut's half width and height.
  (double, double) get arch =>
      (w / 2 - 0.1, math.min(w / 2 - 0.1, b.floors * b.storey + 1.0));
}

/// [b]'s doors (in its own space: see [BuildingDoor]).
List<BuildingDoor> buildingDoors(AreaBuilding b) {
  final p = BuildingPlan(b);
  final doors = <BuildingDoor>[];
  if (b.form == BuildingForm.arch) {
    if (b.ground != GroundFloor.plain) {
      final width = b.ground == GroundFloor.house ? 1.0 : 1.6;
      doors.add(BuildingDoor('door', 0, 0, 0, p.dz / 2, width));
    }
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
      : double.negativeInfinity;
  double box(double x0, double x1, double z0, double z1) =>
      math.min(math.min(lx - x0, x1 - lx), math.min(lz - z0, z1 - lz));
  switch (b.form) {
    case BuildingForm.box:
      return math.max(deck, box(-p.w / 2, p.w / 2, -p.dz / 2, p.front));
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
      if (b.form == BuildingForm.halfDome && lz < mz) return lz - mz;
      final k = math.sqrt(math.pow(lx / rx, 2) + math.pow((lz - mz) / rz, 2));
      return (1 - k) * math.min(rx, rz);
    case BuildingForm.tower:
      return p.towerRadius - math.sqrt(lx * lx + lz * lz);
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
