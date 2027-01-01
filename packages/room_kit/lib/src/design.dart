/// A room as the Room Creator makes one: plain data, saved as JSON of
/// its own Asset Locker kind ([RoomDesign.kind], `room`).
///
/// Grid: the floor is [RoomDesign.width] × [RoomDesign.depth] cells of
/// [RoomDesign.cell] metres. The room's middle is at x = z = 0, the floor
/// at y = 0; x runs left to right, z from the back wall (-z) to the
/// front (+z). Cell (0, 0) is the back left corner.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'ground.dart';
import 'area_backdrop.dart';
import 'battle.dart';
import 'marks.dart';
import 'pits.dart';
import 'water.dart';
import 'room_sky.dart';
import 'buildings.dart';
import 'fences.dart';
import 'arena.dart';
import 'closures.dart';
import 'linings.dart';
import 'landforms.dart';
import 'streets.dart';
import 'tracks.dart';
import 'terrain.dart';
import 'limits.dart';
import 'packed.dart';
import 'platforms.dart' show RoomPlatform;
import 'read.dart';
import 'window_looks.dart';

export 'area_backdrop.dart';
export 'ground.dart';
export 'grade.dart';
export 'battle.dart';
export 'marks.dart';
export 'pits.dart';
export 'water.dart';
export 'room_sky.dart';
export 'buildings.dart';
export 'fences.dart';
export 'arena.dart';
export 'closures.dart';
export 'linings.dart';
export 'landforms.dart';
export 'limits.dart';
export 'rails.dart';
export 'road_data.dart';
export 'road_crest.dart';
export 'road_fork.dart';
export 'road_hill.dart';
export 'mural_art.dart' show MuralArt, MuralColours;
export 'road_mural.dart';
export 'road_tunnel.dart';
export 'road_viaduct.dart';
export 'streets.dart';
export 'tracks.dart';
export 'sky_tracks.dart';
export 'terrain.dart';

/// The four walls. [inward] is the way the wall's inside faces.
enum RoomWall {
  back('Back'),
  left('Left'),
  right('Right'),
  front('Front');

  const RoomWall(this.label);
  final String label;

  /// The inside's facing as (x, z).
  (double, double) get inward => switch (this) {
    RoomWall.back => (0, 1),
    RoomWall.front => (0, -1),
    RoomWall.left => (1, 0),
    RoomWall.right => (-1, 0),
  };

  /// Whether it runs along x (the back and the front).
  bool get alongX => this == RoomWall.back || this == RoomWall.front;

  static RoomWall byName(Object? n) =>
      values.firstWhere((w) => w.name == n, orElse: () => RoomWall.back);
}

/// What fills an opening.
enum OpeningKind {
  door('Door'),
  window('Window');

  const OpeningKind(this.label);
  final String label;
}

/// A style of door or window: its id (as saved), name, kind, width in
/// cells and where its hole goes (metres up: [bottom] to [top]; trim
/// stands round the hole inside its cells). The pack's sizes (the
/// owner's kitchen and garage pack, Shared/START_HERE.md) are translated
/// to our grid: cells of 0.5 m, doors 2.1 m (Juno is 1.54 m), window
/// heads at a door's height.
class OpeningStyle {
  const OpeningStyle(
    this.id,
    this.label,
    this.kind,
    this.cells,
    this.bottom,
    this.top, {
    this.roll = false,
    this.leaf = true,
    this.tall,
    this.minCells = 0,
    this.maxCells = 0,
    this.glass = 'leaded',
    this.tint = 'honey',
  });
  final String id, label;
  final OpeningKind kind;
  final int cells;
  final double bottom, top;

  /// A roll-up shutter (it lifts: [RoomOpening.lift]) instead of a leaf
  /// on hinges.
  final bool roll;

  /// Whether the doorway has anything in it (false: an open passage, a
  /// bare hole through the wall in the wall's own finish: a cave's gap,
  /// a ruin's archway; nothing opens or locks).
  final bool leaf;

  /// Whether it has a leaf on hinges.
  bool get hinged => kind == OpeningKind.door && !roll && leaf;

  /// A tall window's shape (null: not one). Its width ([minCells] to
  /// [maxCells]), its height, its sill and its glass are each window's
  /// own ([cells], [bottom], [top], [glass], [tint]: a new one's).
  final TallShape? tall;
  final int minCells, maxCells;
  final String glass, tint;
}

/// The shapes of the tall windows ([OpeningStyle.tall]; windows.dart).
enum TallShape { rect, arch, pointed, round }

/// The door and window styles (after the plain door and window, which
/// have no style id), in the order of the picture grid.
const openingStyles = <OpeningStyle>[
  OpeningStyle('entry', 'Panel door', OpeningKind.door, 2, 0, 2.1),
  OpeningStyle('plank', 'Plank door', OpeningKind.door, 2, 0, 2.1),
  OpeningStyle('porthole', 'Porthole door', OpeningKind.door, 2, 0, 2.1),
  OpeningStyle('steel', 'Steel door', OpeningKind.door, 2, 0, 2.1),
  OpeningStyle('slatted', 'Louvred door', OpeningKind.door, 2, 0, 2.1),
  OpeningStyle(
    'shutter',
    'Roll-up shutter',
    OpeningKind.door,
    6,
    0,
    2.3,
    roll: true,
  ),
  OpeningStyle('taped', 'Taped window', OpeningKind.window, 3, 0.9, 2.1),
  OpeningStyle('slider', 'Sliding window', OpeningKind.window, 3, 0.95, 2.1),
  OpeningStyle('round', 'Round window', OpeningKind.window, 2, 1.05, 2.05),
  OpeningStyle('glassBlock', 'Glass blocks', OpeningKind.window, 2, 1.0, 2.0),
  OpeningStyle('arch', 'Arched window', OpeningKind.window, 2, 0.75, 2.1),
  OpeningStyle('factory', 'Factory window', OpeningKind.window, 4, 0.8, 2.1),
  // Open doorways (no leaf): dungeons' and halls' ways through.
  OpeningStyle(
    'passage',
    'Open passage',
    OpeningKind.door,
    3,
    0,
    2.4,
    leaf: false,
  ),
  OpeningStyle(
    'archway',
    'Open archway',
    OpeningKind.door,
    3,
    0,
    2.6,
    leaf: false,
  ),
  OpeningStyle(
    'tallLeaded',
    'Tall leaded window',
    OpeningKind.window,
    3,
    0.8,
    3.8,
    tall: TallShape.rect,
    minCells: 2,
    maxCells: 12,
  ),
  OpeningStyle(
    'tallPointed',
    'Tall pointed window',
    OpeningKind.window,
    3,
    0.8,
    4.4,
    tall: TallShape.pointed,
    minCells: 2,
    maxCells: 8,
  ),
  OpeningStyle(
    'tallRound',
    'Big round window',
    OpeningKind.window,
    5,
    1.2,
    3.7,
    tall: TallShape.round,
    minCells: 2,
    maxCells: 12,
  ),
  OpeningStyle(
    'tallColoured',
    'Tall coloured window',
    OpeningKind.window,
    4,
    0.8,
    4.4,
    tall: TallShape.arch,
    minCells: 2,
    maxCells: 8,
    glass: 'shards',
    tint: 'candy',
  ),
];

/// The style with [id] (null: none, or the plain door or window).
OpeningStyle? openingStyle(String? id) {
  if (id == null) return null;
  for (final s in openingStyles) {
    if (s.id == id) return s;
  }
  return null;
}

/// A door or a window in a wall: [at] cells along it (along +x for the
/// back and front walls, +z for the sides), [width] cells wide, of
/// [style] (null: the plain door or window of [kind]). A door is open or
/// closed ([open]), swings into the room or out ([swingIn]) on hinges at
/// its left or right end ([hingeLeft], seen from inside); a roll-up
/// shutter is [lift] of the way up (0 down, 1 up).
class RoomOpening {
  const RoomOpening({
    required this.id,
    required this.kind,
    required this.wall,
    required this.at,
    this.width = 2,
    this.open = false,
    this.swingIn = true,
    this.hingeLeft = true,
    this.style,
    this.lift = 0,
    this.locked = false,
    this.line,
    this.tall,
    this.sillAt,
    this.glass,
    this.tint,
    this.light,
    this.power = 1,
    this.level = 0,
    this.pane,
  });
  final String id;
  final OpeningKind kind;
  final RoomWall wall;
  final int at, width;

  /// The grid line its wall stands on (z for the back and front, x for
  /// the sides; null: the room's outer wall on that side: 0 for the back
  /// and left, the depth or width for the front and right). A shaped
  /// room's inner walls need it ([RoomDesign.lineOf]).
  final int? line;
  final bool open, swingIn, hingeLeft;

  /// A door that is locked (shut: a key or a lever opens it in a game).
  final bool locked;
  final String? style;

  /// A window's look (window_looks.dart; null: its style's own glass).
  final InsideWindow? pane;
  final double lift;

  /// A tall window's own height and sill (metres; null: its style's),
  /// its glass's pattern and colours ([windowGlass], [windowTints] in
  /// windows.dart; null: its style's). Where the wall is lower than it
  /// is, it is built as tall as fits and keeps its own height.
  final double? tall, sillAt;
  final String? glass, tint;

  /// The colour of the light a window throws into the room (null: none),
  /// and how strong it is (1: as a lamp). It shines on the floor, the
  /// decks and the walls in the window's own shape and glass, and softly
  /// on what stands round (window_build.dart).
  final int? light;
  final double power;

  /// The floor it is over: the room's (0), or the deck along its wall
  /// there (1: a door onto a gallery, a window over it): its heights are
  /// from that floor ([RoomDesign.floorOf]).
  final int level;

  /// The range of a tall window's height and sill, their step, and the
  /// steps of [power].
  static const minTall = 0.8, maxTall = 6.6, minSill = 0.2, maxSill = 4.0;
  static const tallStep = 0.2;
  static const minPower = 0.25, maxPower = 2.0;

  /// Whether it throws light into the room.
  bool get shines => kind == OpeningKind.window && light != null;

  /// Its glass's pattern and colours (a tall window's).
  String get glassPattern => glass ?? styleInfo?.glass ?? 'leaded';
  String get glassTint => tint ?? styleInfo?.tint ?? 'honey';

  /// A new opening of style [s] (null: plain [kind]) at [at] on [wall].
  factory RoomOpening.of(
    String id,
    OpeningStyle? s,
    RoomWall wall,
    int at, {
    OpeningKind kind = OpeningKind.door,
  }) => RoomOpening(
    id: id,
    kind: s?.kind ?? kind,
    wall: wall,
    at: at,
    width: s?.cells ?? 2,
    style: s?.id,
  );

  /// A door's height, a window's sill and top (metres).
  static const doorHeight = 2.1, sill = 0.9, windowTop = 2.1;

  OpeningStyle? get styleInfo => openingStyle(style);

  double get bottom =>
      (styleInfo?.tall == null ? null : sillAt) ??
      styleInfo?.bottom ??
      (kind == OpeningKind.door ? 0 : sill);
  double get top =>
      _tallTop ??
      styleInfo?.top ??
      (kind == OpeningKind.door ? doorHeight : windowTop);

  double? get _tallTop {
    final s = styleInfo;
    if (s?.tall == null) return null;
    // (A round one is as high as it is wide.)
    return bottom +
        (s!.tall == TallShape.round
            ? width * RoomDesign.cell - 0.3
            : tall ?? s.top - s.bottom);
  }

  /// Whether it is a door with a leaf on hinges (the plain door too).
  bool get hinged => kind == OpeningKind.door && (styleInfo?.hinged ?? true);

  /// Whether it is an open passage (a doorway with nothing in it).
  bool get passage => kind == OpeningKind.door && styleInfo?.leaf == false;

  /// Whether it is a roll-up shutter.
  bool get roll => styleInfo?.roll ?? false;

  /// The states a door can be in (a window: none). A shutter's `half`
  /// is half up.
  List<String> get states => kind != OpeningKind.door || passage
      ? const []
      : roll
      ? const ['closed', 'half', 'open', 'locked']
      : const ['closed', 'open', 'locked'];

  /// Its state now (a window: null).
  String? get value {
    if (kind != OpeningKind.door || passage) return null;
    if (locked) return 'locked';
    if (roll) return lift >= 1 ? 'open' : (lift > 0 ? 'half' : 'closed');
    return open ? 'open' : 'closed';
  }

  /// In state [v] (one of [states]): a locked door is shut.
  RoomOpening withValue(String v) {
    if (!states.contains(v)) return this;
    return roll
        ? copyWith(
            locked: v == 'locked',
            lift: v == 'open' ? 1 : (v == 'half' ? 0.5 : 0),
          )
        : copyWith(locked: v == 'locked', open: v == 'open');
  }

  /// Its logic for glTF extras: `state`, `states` and the `flags` it is
  /// drawn by.
  Map<String, Object?> get logicExtras => {
    'state': value,
    'states': states,
    'flags': roll ? {'lift': lift} : {'open': open},
  };

  RoomOpening copyWith({
    String? id,
    OpeningKind? kind,
    RoomWall? wall,
    int? at,
    int? width,
    bool? open,
    bool? swingIn,
    bool? hingeLeft,
    String? Function()? style,
    double? lift,
    bool? locked,
    int? Function()? line,
    double? Function()? tall,
    double? Function()? sillAt,
    String? Function()? glass,
    String? Function()? tint,
    int? Function()? light,
    double? power,
    int? level,
    InsideWindow? Function()? pane,
  }) => RoomOpening(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    wall: wall ?? this.wall,
    at: at ?? this.at,
    width: width ?? this.width,
    open: open ?? this.open,
    swingIn: swingIn ?? this.swingIn,
    hingeLeft: hingeLeft ?? this.hingeLeft,
    style: style == null ? this.style : style(),
    lift: lift ?? this.lift,
    locked: locked ?? this.locked,
    line: line == null ? this.line : line(),
    tall: tall == null ? this.tall : tall(),
    sillAt: sillAt == null ? this.sillAt : sillAt(),
    glass: glass == null ? this.glass : glass(),
    tint: tint == null ? this.tint : tint(),
    light: light == null ? this.light : light(),
    power: power ?? this.power,
    level: level ?? this.level,
    pane: pane == null ? this.pane : pane(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'wall': wall.name,
    if (line != null) 'line': line,
    'at': at,
    'width': width,
    if (style != null) 'style': style,
    if (hinged) ...{
      'open': open,
      'swing': swingIn ? 'in' : 'out',
      'hinge': hingeLeft ? 'left' : 'right',
    },
    if (roll) 'lift': lift,
    if (locked && kind == OpeningKind.door) 'locked': true,
    if (styleInfo?.tall != null) ...{
      'height': ?tall,
      'sill': ?sillAt,
      'glass': ?glass,
      'tint': ?tint,
    },
    if (shines) ...{'light': colourHex(light!), if (power != 1) 'power': power},
    if (level != 0) 'level': level,
    if (pane != null && kind == OpeningKind.window) 'pane': pane!.toJson(),
  };

  static RoomOpening? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    final s = openingStyle(j['style'] is String ? j['style'] as String : null);
    return RoomOpening(
      id: id,
      kind:
          s?.kind ??
          (j['kind'] == 'window' ? OpeningKind.window : OpeningKind.door),
      wall: RoomWall.byName(j['wall']),
      at: numOf(j['at'])?.toInt() ?? 0,
      width: s != null && s.tall == null
          ? s.cells
          : numOf(j['width'])?.toInt() ?? s?.cells ?? 2,
      open: j['open'] == true,
      swingIn: j['swing'] != 'out',
      hingeLeft: j['hinge'] != 'right',
      style: s?.id,
      lift: (numOf(j['lift'])?.toDouble() ?? 0).clamp(0.0, 1.0),
      locked: j['locked'] == true,
      line: numOf(j['line'])?.toInt(),
      tall: s?.tall == null ? null : numOf(j['height'])?.toDouble(),
      sillAt: s?.tall == null ? null : numOf(j['sill'])?.toDouble(),
      glass: s?.tall != null && j['glass'] is String
          ? j['glass'] as String
          : null,
      tint: s?.tall != null && j['tint'] is String ? j['tint'] as String : null,
      light: colourFromHex(j['light']),
      power: (numOf(j['power'])?.toDouble() ?? 1).clamp(minPower, maxPower),
      level: numOf(j['level']) == 1 ? 1 : 0,
      pane: InsideWindow.fromJson(j['pane']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomOpening &&
      other.id == id &&
      other.kind == kind &&
      other.wall == wall &&
      other.at == at &&
      other.width == width &&
      other.open == open &&
      other.swingIn == swingIn &&
      other.hingeLeft == hingeLeft &&
      other.style == style &&
      other.lift == lift &&
      other.locked == locked &&
      other.line == line &&
      other.tall == tall &&
      other.sillAt == sillAt &&
      other.glass == glass &&
      other.tint == tint &&
      other.light == light &&
      other.power == power &&
      other.level == level &&
      other.pane == pane;

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    wall,
    at,
    width,
    open,
    swingIn,
    hingeLeft,
    style,
    lift,
    locked,
    line,
    Object.hash(tall, sillAt, glass, tint, light, power, level),
    pane,
  );
}

/// A link from an object to another thing in the room ([target]: an
/// object's or a door's id): what a game does to the target when the
/// object is used ([action], one of [linkActions]): a switch toggles a
/// lamp, a lever opens a door, a key unlocks a chest.
class RoomLink {
  const RoomLink(this.target, [this.action = 'toggle']);
  final String target, action;

  RoomLink withAction(String a) => RoomLink(target, a);

  Map<String, Object?> toJson() => {'target': target, 'action': action};

  static RoomLink? fromJson(Object? j) {
    if (j is! Map) return null;
    final t = j['target'], a = j['action'];
    if (t is! String || t.isEmpty) return null;
    return RoomLink(t, a is String && linkActions.contains(a) ? a : 'toggle');
  }

  @override
  bool operator ==(Object other) =>
      other is RoomLink && other.target == target && other.action == action;

  @override
  int get hashCode => Object.hash(target, action);
}

/// What a link can do to its target: `toggle` steps it between its
/// first two states (off/on, closed/open), the rest set one state
/// ([linkActionState]).
const linkActions = ['toggle', 'on', 'off', 'open', 'close', 'unlock', 'lock'];

/// The state each action (but `toggle`) leaves its target in.
const linkActionState = {
  'on': 'on',
  'off': 'off',
  'open': 'open',
  'close': 'closed',
  'unlock': 'closed',
  'lock': 'locked',
};

/// The actions that make sense on a target that can be in [states].
List<String> linkActionsFor(List<String> states) => [
  for (final a in linkActions)
    if (a == 'toggle'
        ? states.length >= 2
        : a == 'unlock'
        ? states.contains('locked')
        : states.contains(linkActionState[a]))
      a,
];

/// An item in a container: an [id] for a game ("coins"), its [name] as
/// shown, how many ([count]).
class RoomItem {
  const RoomItem(this.id, this.name, [this.count = 1]);
  final String id, name;
  final int count;

  /// The most of one item, and of items in one container.
  static const maxCount = 99, maxItems = 12;

  /// An item called [name] (its id made from the name).
  factory RoomItem.named(String name, [int count = 1]) =>
      RoomItem(itemId(name), name.trim(), count);

  /// "Spray can!" -> `spray_can`.
  static String itemId(String name) {
    final s = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return s.isEmpty ? 'item' : s;
  }

  RoomItem withCount(int n) => RoomItem(id, name, n.clamp(1, maxCount));

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'count': count};

  static RoomItem? fromJson(Object? j) {
    if (j is! Map) return null;
    final name = j['name'], id = j['id'];
    if (name is! String || name.trim().isEmpty) return null;
    return RoomItem(
      id is String && id.isNotEmpty ? id : itemId(name),
      name.trim(),
      (numOf(j['count'])?.toInt() ?? 1).clamp(1, maxCount),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomItem &&
      other.id == id &&
      other.name == name &&
      other.count == count;

  @override
  int get hashCode => Object.hash(id, name, count);
}

/// An object in the room: one of the catalogue's [type]s, its footprint's
/// first cell ([x], [z]: the back left of the footprint as turned),
/// [turn] quarter turns (anticlockwise seen from above; 0 faces +z, the
/// front), what it stands on ([on]: another object's id; null: the
/// floor), its logic [tags] (from its type), its state ([value]: one of
/// its type's states, "on", "locked"...; null: it has none), the
/// [state] flags it is drawn by ("on" for a light, "open" for a
/// container, "alt" for a swapped look), its [links] to other things,
/// what it holds ([contents]) and what it says ([text]: a sign, a note).
/// An item made in the Item Creator carries its whole design ([item]:
/// the item's JSON) and a type of [itemObjectType]'s (room_items.dart).
class PlacedObject {
  const PlacedObject({
    required this.id,
    required this.type,
    required this.x,
    required this.z,
    this.turn = 0,
    this.on,
    this.tags = const [],
    this.state = const {},
    this.value,
    this.links = const [],
    this.contents = const [],
    this.text,
    this.level = 0,
    this.colourway,
    this.item,
    this.car,
    this.platform,
  });
  final String id, type;

  /// A moving platform's own numbers (null: not one, platforms.dart).
  final RoomPlatform? platform;

  /// A Car Creator car's design (its JSON, kind `car`, its damage in
  /// it; null: not a placed car, room_cars.dart).
  final Map<String, Object?>? car;

  /// An Item Creator item's design (its JSON, kind `item`; null: one of
  /// the catalogue's objects).
  final Map<String, Object?>? item;
  final int x, z, turn;

  /// Its colourway's id (colourways.dart: [colourwaysOf] its type; null:
  /// the type's own look, as every room before colourways had).
  final String? colourway;

  /// The level it stands on: 0 the floor, 1 a deck (a mezzanine:
  /// [RoomDesign.decks]).
  final int level;
  final String? on;
  final List<String> tags;
  final Map<String, Object?> state;
  final String? value;
  final List<RoomLink> links;
  final List<RoomItem> contents;
  final String? text;

  /// The most links from one object, and the longest text.
  static const maxLinks = 8, maxText = 200;

  bool flag(String key) => state[key] == true;

  /// Whether state [v] glows (a light on, a screen of static, a ride
  /// running with its bulbs lit) and whether it is open (an empty chest
  /// stands open).
  static bool glows(String? v) => v == 'on' || v == 'static' || v == 'running';
  static bool opens(String? v) => v == 'open' || v == 'empty';

  /// In state [v], its flags following: on while it glows, open while
  /// open.
  PlacedObject withValue(String? v) => copyWith(
    value: () => v,
    state: {
      ...state,
      if (state.containsKey('on')) 'on': glows(v),
      if (state.containsKey('open')) 'open': opens(v),
      if (state.containsKey('running')) 'running': v == 'running',
    },
  );

  /// Its link to [target] (null: none).
  RoomLink? linkTo(String target) {
    for (final l in links) {
      if (l.target == target) return l;
    }
    return null;
  }

  PlacedObject copyWith({
    String? id,
    String? type,
    int? x,
    int? z,
    int? turn,
    String? Function()? on,
    List<String>? tags,
    Map<String, Object?>? state,
    String? Function()? value,
    List<RoomLink>? links,
    List<RoomItem>? contents,
    String? Function()? text,
    int? level,
    String? Function()? colourway,
    Map<String, Object?>? Function()? item,
    Map<String, Object?>? Function()? car,
    RoomPlatform? Function()? platform,
  }) => PlacedObject(
    id: id ?? this.id,
    type: type ?? this.type,
    x: x ?? this.x,
    z: z ?? this.z,
    turn: turn ?? this.turn,
    on: on == null ? this.on : on(),
    tags: tags ?? this.tags,
    state: state ?? this.state,
    value: value == null ? this.value : value(),
    links: links ?? this.links,
    contents: contents ?? this.contents,
    text: text == null ? this.text : text(),
    level: level ?? this.level,
    colourway: colourway == null ? this.colourway : colourway(),
    item: item == null ? this.item : item(),
    car: car == null ? this.car : car(),
    platform: platform == null ? this.platform : platform(),
  );

  PlacedObject withState(String key, Object? value) =>
      copyWith(state: {...state, key: value});

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type,
    'x': x,
    'z': z,
    'turn': turn,
    'on': on,
    'tags': tags,
    if (value != null) 'state': value,
    'flags': state,
    if (links.isNotEmpty) 'links': [for (final l in links) l.toJson()],
    if (contents.isNotEmpty) 'contents': [for (final c in contents) c.toJson()],
    if (text != null) 'text': text,
    if (level != 0) 'level': level,
    if (colourway != null) 'colourway': colourway,
    if (item != null) 'item': item,
    if (car != null) 'car': car,
    if (platform != null) 'platform': platform!.toJson(),
  };

  /// Reads an object back: version 2 (`state` its value, `flags`) or
  /// version 1 (`state` the flags; repairRoom gives it the value they
  /// mean).
  static PlacedObject? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], type = j['type'];
    if (id is! String || type is! String || id.isEmpty) return null;
    final v = j['state'];
    final state = v is Map ? v : j['flags'];
    return PlacedObject(
      id: id,
      type: type,
      x: numOf(j['x'])?.toInt() ?? 0,
      z: numOf(j['z'])?.toInt() ?? 0,
      turn: (numOf(j['turn'])?.toInt() ?? 0) % 4,
      on: j['on'] is String ? j['on'] as String : null,
      tags: [
        if (j['tags'] is List)
          for (final t in j['tags'] as List)
            if (t is String) t,
      ],
      state: state is Map
          ? {for (final e in state.entries) '${e.key}': e.value}
          : const {},
      value: v is String ? v : null,
      links: [
        if (j['links'] is List)
          for (final l in j['links'] as List) ?RoomLink.fromJson(l),
      ],
      contents: [
        if (j['contents'] is List)
          for (final c in j['contents'] as List) ?RoomItem.fromJson(c),
      ],
      text: j['text'] is String ? j['text'] as String : null,
      level: j['level'] == 1 ? 1 : 0,
      colourway: j['colourway'] is String ? j['colourway'] as String : null,
      item: j['item'] is Map
          ? {for (final e in (j['item'] as Map).entries) '${e.key}': e.value}
          : null,
      car: j['car'] is Map
          ? {for (final e in (j['car'] as Map).entries) '${e.key}': e.value}
          : null,
      platform: RoomPlatform.fromJson(j['platform']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlacedObject &&
      other.id == id &&
      other.type == type &&
      other.x == x &&
      other.z == z &&
      other.turn == turn &&
      other.on == on &&
      _listEq(other.tags, tags) &&
      _mapEq(other.state, state) &&
      other.value == value &&
      _listEq(other.links, links) &&
      _listEq(other.contents, contents) &&
      other.text == text &&
      other.level == level &&
      other.colourway == colourway &&
      _itemEq(other.item, item) &&
      _itemEq(other.car, car) &&
      other.platform == platform;

  @override
  int get hashCode => Object.hash(
    id,
    type,
    x,
    z,
    turn,
    on,
    Object.hashAll(tags),
    Object.hashAllUnordered([
      for (final e in state.entries) Object.hash(e.key, e.value),
    ]),
    value,
    Object.hashAll(links),
    Object.hashAll(contents),
    text,
    level,
    colourway,
    item == null ? null : jsonEncode(item),
  );
}

bool _itemEq(Map<String, Object?>? a, Map<String, Object?>? b) =>
    identical(a, b) ||
    (a != null && b != null && jsonEncode(a) == jsonEncode(b));

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _mapEq(Map<String, Object?> a, Map<String, Object?> b) {
  if (a.length != b.length) return false;
  for (final e in a.entries) {
    if (!b.containsKey(e.key) || b[e.key] != e.value) return false;
  }
  return true;
}

/// The look a room is built in: the same room and things in either.
enum RoomStyle {
  /// Bright, painted: as every room was always made.
  normal('Normal'),

  /// Natural: worn wood, faded paint, the photo tiles on everything,
  /// shade where things meet (realistic_look.dart, realistic_build.dart),
  /// for the non-anime characters.
  realistic('Realistic');

  const RoomStyle(this.label);
  final String label;
}

/// A room: its size in cells, its height, the floor, wall and ceiling
/// finishes (ids of [roomFinishes]), its doors and windows, and the
/// objects in it. Version 3 adds bigger spaces: a floor plan that is
/// not a rectangle ([cut]: the cells of the [width] Ã— [depth] grid that
/// are not floor; the walls follow the outline), outdoor areas
/// ([outdoor]: no ceiling, a low [fence] or none for walls, a [sky]),
/// and decks one level up ([decks]: mezzanines, with stairs and ramps).
/// Version 4 adds outdoor ground: patches of other ground, raised, sunk
/// or sloped ([areas]), and paths ([paths]); an outdoor area can be
/// bigger ([maxOutdoorSize]). Version 5 adds the sculpted [terrain]
/// (terrain.dart): outdoors, a height field painted with blended grounds
/// in place of the patches, and an optional [battle] set-up (battle.dart:
/// the party's and enemies' spots, the battle camera, a far backdrop).
/// Version 6 is an outdoor area past 100 m a side ([limits]), its terrain
/// and plan packed; everything else is still saved as version 5.
class RoomDesign {
  const RoomDesign({
    required this.name,
    this.width = 10,
    this.depth = 8,
    this.height = 2.6,
    this.floor = 'oak',
    this.walls = 'cream',
    this.ceiling = 'whitePlaster',
    this.openings = const [],
    this.objects = const [],
    this.cut = const {},
    this.outdoor = false,
    this.fence = 0,
    this.sky = defaultSky,
    this.skyFade,
    this.time,
    this.lighting,
    this.decks = const [],
    this.areas = const [],
    this.paths = const [],
    this.streets = const [],
    this.tracks = const [],
    this.arenas = const [],
    this.landforms = const [],
    this.buildings = const [],
    this.fenceRuns = const [],
    this.closures = const [],
    this.linings = const [],
    this.wires = false,
    RoomTerrain? terrain,
    this.battle,
    this.marks = const [],
    this.waters = const [],
    this.pits = const [],
    this.rough = false,
    this.crumbled = false,
    this.openSky = false,
    this.vaulted = false,
    this.trim = WallTrim.none,
    this.lamps = RoomLamps.standard,
    this.snow = 0,
    this.wet = 0,
    this.backdrop = AreaBackdrop.none,
    this.style = RoomStyle.normal,
  }) : sculpted = terrain;

  /// The Asset Locker kind, and the file format's version (5:
  /// `terrain`, `battle`; 4: `areas`
  /// and `paths`, outdoor ground; 3: `plan`,
  /// `outdoor`, `fence`, `sky`, `decks`, openings' `line` and objects'
  /// `level`; 2: objects' `state` is a value, with `flags`, `links`,
  /// `contents` and `text`; doors can be `locked`. Versions 1 to 3
  /// still read.)
  static const kind = 'room', version = 5;

  /// The version an area past 100 m a side is saved as: its terrain and
  /// its plan are packed, which older Creators cannot read.
  static const worldVersion = 6;

  /// Metres a cell.
  static const cell = 0.5;

  /// Room sizes in cells (80: 40 m, a mall's hall; outdoors 6144:
  /// 3072 m, a whole world, 32 of its export's 96 m tiles), and heights
  /// in metres (30 m: a tower's hall with ledges all the way up).
  static const minSize = 6, maxSize = 80, maxOutdoorSize = 6144;

  /// An outdoor area up to this many cells a side (100 m: a park or a few
  /// streets) is one area; bigger, it is a world: its [limits] grow with
  /// it.
  static const areaSize = 200;

  /// The biggest size indoors or out.
  static int maxSizeFor(bool outdoor) => outdoor ? maxOutdoorSize : maxSize;
  static const minHeight = 2.2, maxHeight = 30.0;

  /// The most objects a room up to [smallArea] floor cells (a 12 m
  /// square) can hold: engine3d sorts triangles with no depth buffer, so
  /// a room stays small enough to sort every frame. A bigger space gets
  /// one more for every [cellsPerObject] cells (12 m²) over that, up to
  /// [maxObjectsBig] ([objectCap]; past 100 m a side as many for each
  /// 100 m square, [limits]): spread out, things overlap less on
  /// screen, and the fog and the screen's edge leave the far ones out.
  /// The triangle counter shows what a game would pay.
  static const maxObjects = 60, maxObjectsBig = 200;
  static const smallArea = 576, cellsPerObject = 48;

  /// The most ground patches and paths (more in a world: [limits]).
  static const maxAreas = 24, maxPaths = 12;

  /// The most doors and windows in a small room, and in the biggest
  /// ([openingCap]: one more for every 8 cells of wall over 96).
  static const maxOpenings = 12, maxOpeningsBig = 32;

  /// The most decks, and a fence's heights (0: none).
  static const maxDecks = 24;

  /// The most pits in one room.
  static const maxPits = 24;
  static const maxFence = 2.0, minFence = 0.6;

  /// A clear day.
  static const defaultSky = 0xFF8CC8F0;

  final String name;
  final int width, depth;
  final double height;
  final String floor, walls, ceiling;
  final List<RoomOpening> openings;
  final List<PlacedObject> objects;

  /// The cells of the grid that are not floor (empty: the whole
  /// rectangle is floor).
  final Set<(int, int)> cut;

  /// An outdoor area: no ceiling; the walls are a [fence] that high
  /// (metres; 0: none) and doors in it are gateways.
  final bool outdoor;
  final double fence;

  /// The sky's colour (outdoors; overhead, when it has a [skyFade]).
  final int sky;

  /// The sky fading to another colour at the horizon, maybe with a glow
  /// (outdoors; null: one colour).
  final SkyFade? skyFade;

  /// The time of day it was set to (outdoors; null: none, its sky and
  /// light as chosen by hand): [withTimeOfDay] sets the sky, the light
  /// and the lamps for it, and the export carries every time's look and
  /// files for a game to blend between (room_sky.dart).
  final DayTime? time;

  /// The lighting look it is shown in (a lighting_kit look's or shot's
  /// id: EXPORTS.md, Lighting), indoors or out, or null: its own light.
  /// Saved as `lighting` and named in its .glb's extras; a game may use
  /// it or any other look of the set.
  final String? lighting;

  /// Raised decks (one level up), each with its stairs and ramps.
  final List<RoomDeck> decks;

  /// Outdoor ground: patches over the base ground ([floor]), the later
  /// on top, and paths over them.
  final List<GroundArea> areas;
  final List<RoomPath> paths;

  /// Streets (outdoors): roads with kerbs and pavements (streets.dart).
  final List<RoomStreet> streets;

  /// Race tracks (outdoors): pieces snapped end to end, with their
  /// barriers, kerbs, gantry and what a racing game needs (tracks.dart).
  final List<RoomTrack> tracks;

  /// Arenas (outdoors, on a terrain): a floor with banked sides, a ring
  /// wall and gates (arena.dart).
  final List<RoomArena> arenas;

  /// Levels and ramps (outdoors, on a terrain): hard-edged ground
  /// (landforms.dart).
  final List<RoomLandform> landforms;

  /// Buildings seen from outside (outdoors): houses, shops, apartment
  /// blocks (buildings.dart).
  final List<AreaBuilding> buildings;

  /// Fences that break (outdoors): runs of picket, farm or steel bar
  /// fence along streets, round building lots or along lines of cells
  /// (fences.dart). Not [fence], an outdoor area's own walls.
  final List<RoomFence> fenceRuns;

  /// Streets closed off by something a car smashes through (outdoors;
  /// closures.dart).
  final List<RoomClosure> closures;

  /// What lines its roads at any angle: walls of cedars, cut rock faces
  /// (outdoors, linings.dart).
  final List<RoomLining> linings;

  /// Wires hung from pole to pole between its utility poles (outdoors,
  /// wire_build.dart; a node of their own, `pole_wires`).
  final bool wires;

  /// The sculpted, painted ground (outdoors; null: flat ground with
  /// [areas]) as the brush left it. With a terrain the area has no
  /// patches.
  final RoomTerrain? sculpted;

  /// The ground as it lies: [sculpted], with the [arenas] worked into it.
  RoomTerrain? get terrain => arenas.isEmpty ? sculpted : arenaTerrain(this);

  /// The battle set-up (null: none): where the party and the enemies
  /// stand, the battle camera, outdoors a far backdrop.
  final RoomBattle? battle;

  /// Marked spots (marks.dart): where the player starts, the exits,
  /// where people stand, where chests go.
  final List<RoomMark> marks;

  /// Lakes and rivers on an outdoor terrain (water.dart).
  final List<RoomWater> waters;

  /// Pits in the floor (indoor rooms: pits.dart).
  final List<RoomPit> pits;

  /// Rough rock (indoors: a cave): the walls bulge unevenly into the
  /// room in low-poly facets (their foot wanders over the floor's edge)
  /// and the ceiling hangs down in lumps, the doorways' edges kept
  /// straight (build.dart, rough_build.dart).
  final bool rough;

  /// A ruin open to the sky: no ceiling, and the walls' tops broken down
  /// in courses (lower in places, whole round every door and window and
  /// by whatever is set against them). Indoor rooms only (build.dart,
  /// rough_build.dart).
  final bool crumbled;

  /// A walled yard: an indoor room with no ceiling, its walls whole to
  /// their full [height] and thick enough to have a top
  /// ([roomWallDepth], build.dart), under a [sky] with its light and
  /// [time] of day as an outdoor area has. Everything else is as in any
  /// room (its finishes, doors, decks, [pits]); [rough] and [crumbled]
  /// walls stay so.
  final bool openSky;

  /// Whether it stands under a [sky]: outdoors, or a yard ([openSky]).
  bool get hasSky => outdoor || openSky;

  /// An arched (barrel-vaulted) ceiling along the room's length, rising
  /// from its long walls to the full height in the middle (a sewer's
  /// tunnel, a cellar, a crypt); as low at the sides as its decks and
  /// doorways allow ([vaultRise], rough_build.dart). Indoor rooms only;
  /// a rough or crumbled room keeps its own.
  final bool vaulted;

  /// Its walls' second finish and mouldings ([WallTrim]). Indoor rooms
  /// only.
  final WallTrim trim;

  /// How bright its lamps are, how far they reach and how much light it
  /// has of its own ([RoomLamps]). Indoor rooms only.
  final RoomLamps lamps;

  /// Snow lying over the whole area (outdoors; 0: none, up to 1: deep):
  /// it settles on whatever faces up (roofs, ledges, sills, fences,
  /// benches, lamps, branches: snow_build.dart), icicles hang from the
  /// buildings' eaves, every ground turns wintry (snow, slush, icy
  /// paving: snow_ground.dart) and the buildings' walls frost. Nothing
  /// else changes: with none, the area is built as it always was.
  final double snow;

  /// The snow's steps offered: (name, depth).
  static const snowLevels = [
    ('None', 0.0),
    ('Dusting', 0.35),
    ('Snowy', 0.7),
    ('Deep', 1.0),
  ];

  /// Whether snow lies on it ([snow], outdoors only).
  bool get snowy => outdoor && snow > 0;

  /// How wet it is after rain (outdoors; 0: dry, up to 1: soaked): its
  /// streets' roads, pavements and kerbs darken and shine (wet_ground.dart)
  /// and its puddles show (puddles.dart), each tinted by the lights near
  /// it. Under snow it stays as the snow has it.
  final double wet;

  /// The far backdrop round it (outdoors; area_backdrop.dart): hills,
  /// mountains, a skyline or a harbour past its edge.
  final AreaBackdrop backdrop;

  /// The look the whole room is built in ([RoomStyle]; saved with it, and
  /// in its .glb).
  final RoomStyle style;

  /// Whether it is built in the realistic look.
  bool get realistic => style == RoomStyle.realistic;

  /// The wet steps offered: (name, how wet).
  static const wetLevels = [('Dry', 0.0), ('Damp', 0.5), ('Wet, puddles', 1.0)];

  /// Whether it is wet after rain ([wet], outdoors, no snow).
  bool get rainy => outdoor && wet > 0 && !snowy;

  /// Metres across and deep.
  double get widthM => width * cell;
  double get depthM => depth * cell;

  /// Whether cell ([x], [z]) is floor.
  bool isFloor(int x, int z) =>
      x >= 0 && z >= 0 && x < width && z < depth && !cut.contains((x, z));

  /// How many cells are floor.
  int get floorArea => width * depth - cut.length;

  /// Whether the room is a plain rectangle.
  bool get rectangular => cut.isEmpty;

  /// How high the walls are: the room's height, or outdoors the fence.
  double get wallHeight => outdoor ? fence : height;

  /// Whether it has walls at all.
  bool get hasWalls => !outdoor || fence > 0;

  /// How much it can hold of everything else: more the bigger it is past
  /// 100 m a side.
  AreaLimits get limits => AreaLimits.of(width, depth, outdoor);

  /// The most objects it can hold (see [maxObjects]).
  int get objectCap => floorArea <= smallArea
      ? maxObjects
      : math.min(
          limits.objects,
          maxObjects + (floorArea - smallArea) ~/ cellsPerObject,
        );

  /// The most doors and windows (see [maxOpenings]).
  int get openingCap {
    var len = 0;
    for (final r in wallRuns) {
      len += r.length;
    }
    return len <= 96
        ? maxOpenings
        : math.min(limits.openings, maxOpenings + (len - 96) ~/ 8);
  }

  /// The middle of cell ([x], [z]) on the floor, in metres.
  (double, double) cellCentre(num x, num z) =>
      ((x + 0.5) * cell - widthM / 2, (z + 0.5) * cell - depthM / 2);

  /// Cells along [w] (the outer rectangle's).
  int wallCells(RoomWall w) => w.alongX ? width : depth;

  /// The outer rectangle's line on side [w].
  int outerLine(RoomWall w) => switch (w) {
    RoomWall.back || RoomWall.left => 0,
    RoomWall.front => depth,
    RoomWall.right => width,
  };

  /// The grid line opening [o]'s wall stands on.
  int lineOf(RoomOpening o) => o.line ?? outerLine(o.wall);

  /// The straight runs of wall along the floor's outline (none outdoors
  /// without a fence), in order: by side, then line, then start.
  List<WallRun> get wallRuns =>
      hasWalls ? (_runs[this] ??= computeWallRuns(this)) : const [];
  static final _runs = Expando<List<WallRun>>('wallRuns');

  /// The run of wall a door or window of [side] on [line] covering
  /// [at] to [at] + [n] cells is in (null: none there).
  WallRun? runAt(RoomWall side, int line, int at, [int n = 1]) {
    for (final r in wallRuns) {
      if (r.side == side && r.line == line && r.from <= at && at + n <= r.to) {
        return r;
      }
    }
    return null;
  }

  /// The run [o] is in (null: it is not on a wall).
  WallRun? runOf(RoomOpening o) => runAt(o.wall, lineOf(o), o.at, o.width);

  /// How high the floor is that [o] is over (metres): 0, or the top of
  /// the deck along its wall there ([RoomOpening.level]).
  double floorOf(RoomOpening o) {
    if (o.level == 0) return 0;
    final l = lineOf(o);
    final (x, z) = switch (o.wall) {
      RoomWall.back => (o.at, l),
      RoomWall.front => (o.at, l - 1),
      RoomWall.left => (l, o.at),
      RoomWall.right => (l - 1, o.at),
    };
    return deckAt(x, z)?.height ?? 0;
  }

  /// The deck over cell ([x], [z]), if any.
  RoomDeck? deckAt(int x, int z) {
    for (final k in decks) {
      if (k.covers(x, z)) return k;
    }
    return null;
  }

  /// The pit cell ([x], [z]) is in, if any.
  RoomPit? pitAt(int x, int z) {
    for (final p in pits) {
      if (p.covers(x, z)) return p;
    }
    return null;
  }

  RoomPit? pit(String id) {
    for (final p in pits) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Whether cell ([x], [z]) is floor to stand on: floor, and no pit.
  bool isGround(int x, int z) =>
      isFloor(x, z) && (pits.isEmpty || pitAt(x, z) == null);

  RoomDeck? deck(String id) {
    for (final k in decks) {
      if (k.id == id) return k;
    }
    return null;
  }

  PlacedObject? object(String id) {
    if (objects.length > 64) return _objectsById()[id];
    for (final o in objects) {
      if (o.id == id) return o;
    }
    return null;
  }

  // (By their ids, how many of them are in: repairRoom's list grows.)
  static final _byId = Expando<(Map<String, PlacedObject>, List<int>)>();
  Map<String, PlacedObject> _objectsById() {
    final (map, done) = _byId[objects] ??= ({}, [0]);
    for (; done[0] < objects.length; done[0]++) {
      final o = objects[done[0]];
      map.putIfAbsent(o.id, () => o);
    }
    return map;
  }

  RoomOpening? opening(String id) {
    for (final o in openings) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// The links that point at [target], each with the id of the object
  /// it is from.
  List<(String, RoomLink)> linksTo(String target) => [
    for (final o in objects)
      for (final l in o.links)
        if (l.target == target) (o.id, l),
  ];

  /// An id not used yet ([prefix] then a number).
  String freeId(String prefix) {
    final used = {
      for (final o in objects) o.id,
      for (final o in openings) o.id,
      for (final k in decks) ...[k.id, for (final s in k.stairs) s.id],
      for (final a in areas) a.id,
      for (final p in paths) p.id,
      for (final s in streets) s.id,
      for (final t in tracks) t.id,
      for (final a in arenas) a.id,
      for (final f in landforms) f.id,
      for (final b in buildings) b.id,
      for (final f in fenceRuns) f.id,
      for (final c in closures) c.id,
      for (final l in linings) l.id,
      for (final w in waters) w.id,
      for (final p in pits) ...[p.id, for (final s in p.stairs) s.id],
    };
    for (var n = 1; ; n++) {
      if (!used.contains('$prefix$n')) return '$prefix$n';
    }
  }

  RoomDesign copyWith({
    String? name,
    int? width,
    int? depth,
    double? height,
    String? floor,
    String? walls,
    String? ceiling,
    List<RoomOpening>? openings,
    List<PlacedObject>? objects,
    Set<(int, int)>? cut,
    bool? outdoor,
    double? fence,
    int? sky,
    SkyFade? Function()? skyFade,
    DayTime? Function()? time,
    String? Function()? lighting,
    List<RoomDeck>? decks,
    List<GroundArea>? areas,
    List<RoomPath>? paths,
    List<RoomStreet>? streets,
    List<RoomTrack>? tracks,
    List<RoomArena>? arenas,
    List<RoomLandform>? landforms,
    List<AreaBuilding>? buildings,
    List<RoomFence>? fenceRuns,
    List<RoomClosure>? closures,
    List<RoomLining>? linings,
    bool? wires,
    RoomTerrain? Function()? terrain,
    RoomBattle? Function()? battle,
    List<RoomMark>? marks,
    List<RoomWater>? waters,
    List<RoomPit>? pits,
    bool? rough,
    bool? crumbled,
    bool? openSky,
    bool? vaulted,
    WallTrim? trim,
    RoomLamps? lamps,
    double? snow,
    double? wet,
    AreaBackdrop? backdrop,
    RoomStyle? style,
  }) => _onLandOf(
    RoomDesign(
      name: name ?? this.name,
      width: width ?? this.width,
      depth: depth ?? this.depth,
      height: height ?? this.height,
      floor: floor ?? this.floor,
      walls: walls ?? this.walls,
      ceiling: ceiling ?? this.ceiling,
      openings: openings ?? this.openings,
      objects: objects ?? this.objects,
      cut: cut ?? this.cut,
      outdoor: outdoor ?? this.outdoor,
      fence: fence ?? this.fence,
      sky: sky ?? this.sky,
      skyFade: skyFade == null ? this.skyFade : skyFade(),
      time: time == null ? this.time : time(),
      lighting: lighting == null ? this.lighting : lighting(),
      decks: decks ?? this.decks,
      areas: areas ?? this.areas,
      paths: paths ?? this.paths,
      streets: streets ?? this.streets,
      tracks: tracks ?? this.tracks,
      arenas: arenas ?? this.arenas,
      landforms: landforms ?? this.landforms,
      buildings: buildings ?? this.buildings,
      fenceRuns: fenceRuns ?? this.fenceRuns,
      closures: closures ?? this.closures,
      linings: linings ?? this.linings,
      wires: wires ?? this.wires,
      terrain: terrain == null ? sculpted : terrain(),
      battle: battle == null ? this.battle : battle(),
      marks: marks ?? this.marks,
      waters: waters ?? this.waters,
      pits: pits ?? this.pits,
      rough: rough ?? this.rough,
      crumbled: crumbled ?? this.crumbled,
      openSky: openSky ?? this.openSky,
      vaulted: vaulted ?? this.vaulted,
      trim: trim ?? this.trim,
      lamps: lamps ?? this.lamps,
      snow: snow ?? this.snow,
      wet: wet ?? this.wet,
      backdrop: backdrop ?? this.backdrop,
      style: style ?? this.style,
    ),
  );

  /// What the ground's shape is worked out for (its streets, water,
  /// levels, linings: caches are kept by this): the design itself, or,
  /// where it is a copy with only other things, doors, marks or another
  /// name, the design it was copied from. A room filled a thing at a
  /// time has its land worked out once, not once a thing.
  RoomDesign get land => _land[this] ?? this;
  static final _land = Expando<RoomDesign>('land');

  /// [c], a copy of this one, on this one's land if it is the same.
  RoomDesign _onLandOf(RoomDesign c) {
    if (outdoor &&
        c.outdoor &&
        c.width == width &&
        c.depth == depth &&
        c.height == height &&
        c.floor == floor &&
        c.fence == fence &&
        c.wires == wires &&
        c.snow == snow &&
        c.wet == wet &&
        identical(c.cut, cut) &&
        identical(c.decks, decks) &&
        identical(c.areas, areas) &&
        identical(c.paths, paths) &&
        identical(c.streets, streets) &&
        identical(c.tracks, tracks) &&
        identical(c.arenas, arenas) &&
        identical(c.landforms, landforms) &&
        identical(c.buildings, buildings) &&
        identical(c.fenceRuns, fenceRuns) &&
        identical(c.closures, closures) &&
        identical(c.linings, linings) &&
        identical(c.sculpted, sculpted) &&
        identical(c.waters, waters)) {
      _land[c] = land;
    }
    return c;
  }

  /// This design with [was]'s own lists wherever its equal theirs, so
  /// where nothing of the ground's shape changed it is on [was]'s
  /// [land] (a design made whole again after a thing was moved).
  RoomDesign keptFrom(RoomDesign was) {
    List<T> kept<T>(List<T> old, List<T> now) {
      if (identical(old, now) || old.length != now.length) return now;
      for (var i = 0; i < now.length; i++) {
        if (old[i] != now[i]) return now;
      }
      return old;
    }

    return was._onLandOf(
      copyWith(
        decks: kept(was.decks, decks),
        areas: kept(was.areas, areas),
        paths: kept(was.paths, paths),
        streets: kept(was.streets, streets),
        tracks: kept(was.tracks, tracks),
        landforms: kept(was.landforms, landforms),
        buildings: kept(was.buildings, buildings),
        fenceRuns: kept(was.fenceRuns, fenceRuns),
        closures: kept(was.closures, closures),
        linings: kept(was.linings, linings),
        waters: kept(was.waters, waters),
      ),
    );
  }

  /// [o] in place of the object with its id.
  RoomDesign withObject(PlacedObject o) =>
      copyWith(objects: [for (final x in objects) x.id == o.id ? o : x]);

  RoomDesign withOpening(RoomOpening o) =>
      copyWith(openings: [for (final x in openings) x.id == o.id ? o : x]);

  RoomDesign withDeck(RoomDeck k) =>
      copyWith(decks: [for (final x in decks) x.id == k.id ? k : x]);

  RoomDesign withPit(RoomPit p) =>
      copyWith(pits: [for (final x in pits) x.id == p.id ? p : x]);

  RoomDesign withArea(GroundArea a) =>
      copyWith(areas: [for (final x in areas) x.id == a.id ? a : x]);

  RoomDesign withPath(RoomPath p) =>
      copyWith(paths: [for (final x in paths) x.id == p.id ? p : x]);

  /// The floor plan as rows (one a z, the back first): `#` floor, `.`
  /// not.
  List<String> get planRows => [
    for (var z = 0; z < depth; z++)
      String.fromCharCodes([
        for (var x = 0; x < width; x++) isFloor(x, z) ? 0x23 : 0x2E,
      ]),
  ];

  Map<String, Object?> toJson() => {
    'kind': kind,
    'version': limits.big ? worldVersion : version,
    'name': name,
    'width': width,
    'depth': depth,
    'cell': cell,
    'height': height,
    'floor': floor,
    'walls': walls,
    'ceiling': ceiling,
    // (A world's plan packed: a character a cell is 16 million at 2 km.)
    if (cut.isNotEmpty)
      'plan': limits.big ? packBytes(utf8.encode(planRows.join())) : planRows,
    if (outdoor) ...{'outdoor': true, 'fence': fence, 'sky': colourHex(sky)},
    if (openSky && !outdoor) ...{'openSky': true, 'sky': colourHex(sky)},
    if (hasSky && skyFade != null) 'skyFade': skyFade!.toJson(),
    if (hasSky && time != null) 'time': time!.name,
    if (lighting != null) 'lighting': lighting,
    if (realistic) 'style': style.name,
    'openings': [for (final o in openings) o.toJson()],
    'objects': [for (final o in objects) o.toJson()],
    if (decks.isNotEmpty) 'decks': [for (final k in decks) k.toJson()],
    if (areas.isNotEmpty) 'areas': [for (final a in areas) a.toJson()],
    if (paths.isNotEmpty) 'paths': [for (final p in paths) p.toJson()],
    if (outdoor && streets.isNotEmpty)
      'streets': [for (final s in streets) s.toJson()],
    if (outdoor && tracks.isNotEmpty)
      'tracks': [for (final t in tracks) t.toJson()],
    if (sculpted != null) 'terrain': sculpted!.toJson(),
    if (outdoor && sculpted != null && arenas.isNotEmpty)
      'arenas': [for (final a in arenas) a.toJson()],
    if (outdoor && sculpted != null && landforms.isNotEmpty)
      'landforms': [for (final f in landforms) f.toJson()],
    if (outdoor && buildings.isNotEmpty)
      'buildings': [for (final b in buildings) b.toJson()],
    if (outdoor && fenceRuns.isNotEmpty)
      'fenceRuns': [for (final f in fenceRuns) f.toJson()],
    if (outdoor && closures.isNotEmpty)
      'closures': [for (final c in closures) c.toJson()],
    if (outdoor && linings.isNotEmpty)
      'linings': [for (final l in linings) l.toJson()],
    if (outdoor && wires) 'wires': true,
    if (battle != null) 'battle': battle!.toJson(),
    if (marks.isNotEmpty) 'marks': [for (final m in marks) m.toJson()],
    if (outdoor && waters.isNotEmpty)
      'waters': [for (final w in waters) w.toJson()],
    if (!outdoor && pits.isNotEmpty) 'pits': [for (final p in pits) p.toJson()],
    if (rough && !outdoor) 'rough': true,
    if (crumbled && !outdoor) 'crumbled': true,
    if (vaulted && !outdoor) 'vaulted': true,
    if (!trim.plain && !outdoor) 'wallTrim': trim.toJson(),
    if (lamps != RoomLamps.standard && !outdoor) 'lamps': lamps.toJson(),
    if (snowy) 'snow': snow,
    if (outdoor && wet > 0) 'wet': wet,
    if (outdoor && backdrop != AreaBackdrop.none) 'backdrop': backdrop.name,
  };

  /// Reads a room back (null: not a room).
  static RoomDesign? fromJson(Object? j) {
    if (j is! Map || j['kind'] != kind) return null;
    final outdoor = j['outdoor'] == true;
    final openSky = !outdoor && j['openSky'] == true;
    int size(Object? v, int fallback) =>
        (numOf(v)?.toInt() ?? fallback).clamp(minSize, maxSizeFor(outdoor));
    final w = size(j['width'], 10), dp = size(j['depth'], 8);
    final limits = AreaLimits.of(w, dp, outdoor);
    final cut = <(int, int)>{};
    final packed = j['plan'] is String
        ? unpackBytes(j['plan'] as String, w * dp)
        : null;
    if (packed != null) {
      for (var z = 0; z < dp; z++) {
        for (var x = 0; x < w; x++) {
          if (packed[z * w + x] != 0x23) cut.add((x, z));
        }
      }
    }
    if (j['plan'] is List) {
      final rows = j['plan'] as List;
      for (var z = 0; z < dp; z++) {
        final row = z < rows.length && rows[z] is String
            ? rows[z] as String
            : '';
        for (var x = 0; x < w; x++) {
          if (x >= row.length || row.codeUnitAt(x) != 0x23) cut.add((x, z));
        }
      }
    }
    return RoomDesign(
      name: j['name'] is String ? j['name'] as String : 'Room',
      width: w,
      depth: dp,
      height: (numOf(j['height'])?.toDouble() ?? 2.6).clamp(
        minHeight,
        maxHeight,
      ),
      floor: j['floor'] is String ? j['floor'] as String : 'oak',
      walls: j['walls'] is String ? j['walls'] as String : 'cream',
      ceiling: j['ceiling'] is String ? j['ceiling'] as String : 'whitePlaster',
      openings: [
        if (j['openings'] is List)
          for (final o in j['openings'] as List) ?RoomOpening.fromJson(o),
      ],
      objects: [
        if (j['objects'] is List)
          for (final o in j['objects'] as List) ?PlacedObject.fromJson(o),
      ],
      cut: cut,
      outdoor: outdoor,
      fence: outdoor
          ? (numOf(j['fence'])?.toDouble() ?? 0).clamp(0.0, maxFence)
          : 0,
      // (As it is saved: a sky is an outdoor area's.)
      sky: outdoor || openSky
          ? colourFromHex(j['sky']) ?? defaultSky
          : defaultSky,
      skyFade: outdoor || openSky ? SkyFade.fromJson(j['skyFade']) : null,
      time: outdoor || openSky
          ? DayTime.values.where((t) => t.name == j['time']).firstOrNull
          : null,
      lighting: j['lighting'] is String ? j['lighting'] as String : null,
      decks: [
        if (j['decks'] is List)
          for (final k in j['decks'] as List) ?RoomDeck.fromJson(k),
      ],
      areas: [
        if (j['areas'] is List)
          for (final a in j['areas'] as List) ?GroundArea.fromJson(a),
      ],
      paths: [
        if (j['paths'] is List)
          for (final p in j['paths'] as List) ?RoomPath.fromJson(p),
      ],
      streets: [
        if (outdoor && j['streets'] is List)
          for (final s in j['streets'] as List) ?RoomStreet.fromJson(s, limits),
      ],
      tracks: [
        if (outdoor && j['tracks'] is List)
          for (final t in j['tracks'] as List) ?RoomTrack.fromJson(t, limits),
      ],
      arenas: [
        if (outdoor && j['arenas'] is List)
          for (final a in j['arenas'] as List) ?RoomArena.fromJson(a),
      ],
      terrain: outdoor ? RoomTerrain.fromJson(j['terrain']) : null,
      landforms: [
        if (outdoor && j['landforms'] is List)
          for (final f in j['landforms'] as List) ?RoomLandform.fromJson(f),
      ],
      buildings: [
        if (outdoor && j['buildings'] is List)
          for (final b in j['buildings'] as List) ?AreaBuilding.fromJson(b),
      ],
      fenceRuns: [
        if (outdoor && j['fenceRuns'] is List)
          for (final f in j['fenceRuns'] as List)
            ?RoomFence.fromJson(f, limits),
      ],
      closures: [
        if (outdoor && j['closures'] is List)
          for (final c in j['closures'] as List) ?RoomClosure.fromJson(c),
      ],
      linings: [
        if (outdoor && j['linings'] is List)
          for (final l in j['linings'] as List) ?RoomLining.fromJson(l, limits),
      ],
      wires: outdoor && j['wires'] == true,
      battle: RoomBattle.fromJson(j['battle']),
      marks: [
        if (j['marks'] is List)
          for (final m in j['marks'] as List) ?RoomMark.fromJson(m),
      ],
      waters: [
        if (outdoor && j['waters'] is List)
          for (final w in j['waters'] as List) ?RoomWater.fromJson(w, limits),
      ],
      pits: [
        if (!outdoor && j['pits'] is List)
          for (final p in j['pits'] as List) ?RoomPit.fromJson(p),
      ],
      rough: !outdoor && j['rough'] == true,
      crumbled: !outdoor && j['crumbled'] == true,
      openSky: openSky,
      vaulted: !outdoor && j['vaulted'] == true,
      trim: outdoor ? WallTrim.none : WallTrim.fromJson(j['wallTrim']),
      lamps: outdoor ? RoomLamps.standard : RoomLamps.fromJson(j['lamps']),
      snow: outdoor ? (numOf(j['snow'])?.toDouble() ?? 0).clamp(0.0, 1.0) : 0,
      wet: outdoor ? (numOf(j['wet'])?.toDouble() ?? 0).clamp(0.0, 1.0) : 0,
      backdrop: outdoor
          ? AreaBackdrop.byName(j['backdrop'])
          : AreaBackdrop.none,
      style: j['style'] == RoomStyle.realistic.name
          ? RoomStyle.realistic
          : RoomStyle.normal,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomDesign &&
      other.name == name &&
      other.width == width &&
      other.depth == depth &&
      other.height == height &&
      other.floor == floor &&
      other.walls == walls &&
      other.ceiling == ceiling &&
      _listEq(other.openings, openings) &&
      _listEq(other.objects, objects) &&
      other.cut.length == cut.length &&
      other.cut.containsAll(cut) &&
      other.outdoor == outdoor &&
      other.fence == fence &&
      other.sky == sky &&
      other.skyFade == skyFade &&
      other.time == time &&
      other.lighting == lighting &&
      _listEq(other.decks, decks) &&
      _listEq(other.areas, areas) &&
      _listEq(other.paths, paths) &&
      _listEq(other.streets, streets) &&
      _listEq(other.tracks, tracks) &&
      _listEq(other.arenas, arenas) &&
      _listEq(other.landforms, landforms) &&
      _listEq(other.buildings, buildings) &&
      _listEq(other.fenceRuns, fenceRuns) &&
      _listEq(other.closures, closures) &&
      _listEq(other.linings, linings) &&
      other.wires == wires &&
      other.sculpted == sculpted &&
      other.battle == battle &&
      _listEq(other.marks, marks) &&
      _listEq(other.waters, waters) &&
      _listEq(other.pits, pits) &&
      other.rough == rough &&
      other.crumbled == crumbled &&
      other.openSky == openSky &&
      other.vaulted == vaulted &&
      other.trim == trim &&
      other.lamps == lamps &&
      other.snow == snow &&
      other.wet == wet &&
      other.backdrop == backdrop &&
      other.style == style;

  @override
  int get hashCode => Object.hash(
    name,
    width,
    depth,
    height,
    floor,
    walls,
    ceiling,
    Object.hashAll(openings),
    Object.hashAll(objects),
    Object.hashAllUnordered(cut),
    outdoor,
    fence,
    sky,
    skyFade,
    Object.hashAll(decks),
    Object.hashAll(areas),
    Object.hashAll(paths),
    Object.hash(
      Object.hashAll(streets),
      Object.hashAll(landforms),
      Object.hashAll(buildings),
      Object.hashAll(tracks),
      Object.hashAll(arenas),
      Object.hashAll(fenceRuns),
      Object.hashAll(closures),
      Object.hashAll(linings),
      wires,
    ),
    sculpted,
    Object.hash(
      battle,
      Object.hashAll(marks),
      Object.hashAll(waters),
      Object.hashAll(pits),
      rough,
      crumbled,
      openSky,
      vaulted,
      trim,
      lamps,
      snow,
      wet,
      backdrop,
      time,
      style,
    ),
  );
}

/// An opaque colour as `#RRGGBB`.
String colourHex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// `#RRGGBB` as an opaque colour (null: not one).
int? colourFromHex(Object? v) {
  if (v is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v)) return null;
  return 0xFF000000 | int.parse(v.substring(1), radix: 16);
}

/// A straight run of wall along the floor's outline: on [side] (the way
/// its inside faces: a `back` run has the floor in front of it, +z), on
/// grid line [line] (z for back and front runs, x for the sides), from
/// cell [from] to [to] along it (x for back and front, z for the sides).
/// [name] is its node's name: `wall_<side>` when it is the only run on
/// that side (a rectangle's walls), else `wall_<side>_<line>_<from>`.
class WallRun {
  const WallRun(this.side, this.line, this.from, this.to, this.name);
  final RoomWall side;
  final int line, from, to;
  final String name;

  int get length => to - from;

  /// Whether the run starts at a corner that turns out (convex: the
  /// floor stops there) rather than in (an L's inner corner). Runs go
  /// round the floor one way: back +x, right +z, front -x, left -z; each
  /// starts where the one before it ends.
  bool convexStart(RoomDesign d) => switch (side) {
    RoomWall.back => !d.isFloor(from - 1, line),
    RoomWall.right => !d.isFloor(line - 1, from - 1),
    RoomWall.front => !d.isFloor(to, line - 1),
    RoomWall.left => !d.isFloor(line, to),
  };

  /// The floor cell inside the run at [a] cells along it.
  (int, int) insideCell(int a) => switch (side) {
    RoomWall.back => (a, line),
    RoomWall.front => (a, line - 1),
    RoomWall.left => (line, a),
    RoomWall.right => (line - 1, a),
  };

  Map<String, Object?> toJson() => {
    'name': name,
    'wall': side.name,
    'line': line,
    'from': from,
    'to': to,
  };
}

/// An indoor room's light: how bright its lamps are and how far they
/// reach (times what each lamp has of its own), and how much light the
/// room has without them (1: soft daylight, the floor already fully
/// lit; less: darker, so the lamps' pools show). [standard]: as every
/// room was.
class RoomLamps {
  const RoomLamps({this.brightness = 1, this.reach = 1, this.daylight = 1});
  static const standard = RoomLamps();
  final double brightness, reach, daylight;

  static const minBrightness = 0.1, maxBrightness = 3.0;
  static const minReach = 0.3, maxReach = 3.0;
  static const minDaylight = 0.1, maxDaylight = 1.0;
  static const brightnessStep = 0.1, reachStep = 0.1, daylightStep = 0.05;

  static double _on(double v, double low, double high, double step) {
    final n = (1 / step).round();
    return (v.clamp(low, high) * n).round() / n;
  }

  RoomLamps copyWith({double? brightness, double? reach, double? daylight}) =>
      RoomLamps(
        brightness: _on(
          brightness ?? this.brightness,
          minBrightness,
          maxBrightness,
          brightnessStep,
        ),
        reach: _on(reach ?? this.reach, minReach, maxReach, reachStep),
        daylight: _on(
          daylight ?? this.daylight,
          minDaylight,
          maxDaylight,
          daylightStep,
        ),
      );

  Map<String, Object?> toJson() => {
    if (brightness != 1) 'brightness': brightness,
    if (reach != 1) 'reach': reach,
    if (daylight != 1) 'daylight': daylight,
  };

  static RoomLamps fromJson(Object? j) => j is! Map
      ? standard
      : standard.copyWith(
          brightness: numOf(j['brightness'])?.toDouble(),
          reach: numOf(j['reach'])?.toDouble(),
          daylight: numOf(j['daylight'])?.toDouble(),
        );

  @override
  bool operator ==(Object other) =>
      other is RoomLamps &&
      other.brightness == brightness &&
      other.reach == reach &&
      other.daylight == daylight;

  @override
  int get hashCode => Object.hash(brightness, reach, daylight);
}

/// An indoor room's dressed walls: one side in a finish of its own, a
/// lower band in a second finish, a skirting and a cornice
/// (wall_trim_build.dart). [none]: the walls in one finish, as they are.
class WallTrim {
  const WallTrim({
    this.wall,
    this.wallFinish,
    this.band,
    this.bandHeight = 1.0,
    this.rail = true,
    this.skirting,
    this.cornice,
    this.colour,
  });
  static const none = WallTrim();

  /// The side whose walls are in [wallFinish] (every run of wall facing
  /// that way); null: none.
  final RoomWall? wall;
  final String? wallFinish;

  /// The lower band's finish (null: none), how high it reaches (metres),
  /// and whether a rail runs along its top.
  final String? band;
  final double bandHeight;
  final bool rail;

  /// The skirting's and the cornice's style ([skirtingStyles],
  /// [corniceStyles]; null: none), and the colour of both and the rail
  /// (null: [wallTrimColour]).
  final String? skirting, cornice;
  final int? colour;

  static const minBand = 0.4, maxBand = 2.0, bandStep = 0.1;
  static const skirtingStyles = [
    ('board', 'Plain board'),
    ('tall', 'Tall, stepped'),
    ('stone', 'Stone blocks'),
  ];
  static const corniceStyles = [
    ('cove', 'Curved'),
    ('stepped', 'Stepped'),
    ('blocks', 'Row of blocks'),
  ];

  /// Whether it changes nothing.
  bool get plain =>
      (wall == null || wallFinish == null) && band == null && !moulded;

  /// Whether it has a skirting, a rail or a cornice.
  bool get moulded =>
      skirting != null || cornice != null || (band != null && rail);

  /// The finishes it adds to the walls'.
  Set<String> get finishes => {if (wall != null) ?wallFinish, ?band};

  WallTrim copyWith({
    RoomWall? Function()? wall,
    String? Function()? wallFinish,
    String? Function()? band,
    double? bandHeight,
    bool? rail,
    String? Function()? skirting,
    String? Function()? cornice,
    int? Function()? colour,
  }) => WallTrim(
    wall: wall == null ? this.wall : wall(),
    wallFinish: wallFinish == null ? this.wallFinish : wallFinish(),
    band: band == null ? this.band : band(),
    bandHeight: bandHeight ?? this.bandHeight,
    rail: rail ?? this.rail,
    skirting: skirting == null ? this.skirting : skirting(),
    cornice: cornice == null ? this.cornice : cornice(),
    colour: colour == null ? this.colour : colour(),
  );

  Map<String, Object?> toJson() => {
    if (wall != null && wallFinish != null) ...{
      'wall': wall!.name,
      'wallFinish': wallFinish,
    },
    if (band != null) ...{
      'band': band,
      'bandHeight': bandHeight,
      if (!rail) 'rail': false,
    },
    'skirting': ?skirting,
    'cornice': ?cornice,
    if (colour != null) 'colour': colourHex(colour!),
  };

  static WallTrim fromJson(Object? j) {
    if (j is! Map) return none;
    String? one(List<(String, String)> styles, Object? id) =>
        styles.any((s) => s.$1 == id) ? id! as String : null;
    final wall = RoomWall.values.where((w) => w.name == j['wall']).firstOrNull;
    final own = j['wallFinish'], band = j['band'];
    final h = numOf(j['bandHeight'])?.toDouble() ?? 1.0;
    return WallTrim(
      wall: own is String ? wall : null,
      wallFinish: own is String && wall != null ? own : null,
      band: band is String ? band : null,
      bandHeight: (h.clamp(minBand, maxBand) * 10).round() / 10,
      rail: j['rail'] != false,
      skirting: one(skirtingStyles, j['skirting']),
      cornice: one(corniceStyles, j['cornice']),
      colour: colourFromHex(j['colour']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WallTrim &&
      other.wall == wall &&
      other.wallFinish == wallFinish &&
      other.band == band &&
      other.bandHeight == bandHeight &&
      other.rail == rail &&
      other.skirting == skirting &&
      other.cornice == cornice &&
      other.colour == colour;

  @override
  int get hashCode => Object.hash(
    wall,
    wallFinish,
    band,
    bandHeight,
    rail,
    skirting,
    cornice,
    colour,
  );
}

/// The skirting, rail and cornice unless they have a colour of their own.
const wallTrimColour = 0xFFF0E6D2;

/// The runs of wall round [d]'s floor (see [RoomDesign.wallRuns]).
List<WallRun> computeWallRuns(RoomDesign d) {
  if (d.rectangular) {
    // (A plain rectangle: one run a side.)
    return [
      WallRun(RoomWall.back, 0, 0, d.width, 'wall_back'),
      WallRun(RoomWall.left, 0, 0, d.depth, 'wall_left'),
      WallRun(RoomWall.right, d.width, 0, d.depth, 'wall_right'),
      WallRun(RoomWall.front, d.depth, 0, d.width, 'wall_front'),
    ];
  }
  final raw = <(RoomWall, int, int, int)>[];
  void scan(
    RoomWall side,
    int lines,
    int along,
    bool Function(int l, int a) edge,
  ) {
    for (var l = 0; l <= lines; l++) {
      int? start;
      for (var a = 0; a <= along; a++) {
        final e = a < along && edge(l, a);
        if (e && start == null) start = a;
        if (!e && start != null) {
          raw.add((side, l, start, a));
          start = null;
        }
      }
    }
  }

  scan(
    RoomWall.back,
    d.depth,
    d.width,
    (z, x) => d.isFloor(x, z) && !d.isFloor(x, z - 1),
  );
  scan(
    RoomWall.left,
    d.width,
    d.depth,
    (x, z) => d.isFloor(x, z) && !d.isFloor(x - 1, z),
  );
  scan(
    RoomWall.right,
    d.width,
    d.depth,
    (x, z) => d.isFloor(x - 1, z) && !d.isFloor(x, z),
  );
  scan(
    RoomWall.front,
    d.depth,
    d.width,
    (z, x) => d.isFloor(x, z - 1) && !d.isFloor(x, z),
  );
  final count = <RoomWall, int>{};
  for (final r in raw) {
    count[r.$1] = (count[r.$1] ?? 0) + 1;
  }
  return [
    for (final (side, line, from, to) in raw)
      WallRun(
        side,
        line,
        from,
        to,
        count[side] == 1
            ? 'wall_${side.name}'
            : 'wall_${side.name}_${line}_$from',
      ),
  ];
}

/// Why [cut] is no floor plan for a [w] Ã— [d] grid (null: it is one): it
/// must leave floor, all in one piece (cells joined by their sides), and
/// no two floor cells may touch by a corner alone (the walls there would
/// cross).
String? planProblem(Set<(int, int)> cut, int w, int d) {
  // (Nothing cut: the whole rectangle.)
  if (cut.isEmpty && w > 0 && d > 0) return null;
  // (1: floor; 0: not; 2: floor reached from the first.)
  final cells = Uint8List(w * d);
  for (var i = 0; i < cells.length; i++) {
    cells[i] = 1;
  }
  for (final (x, z) in cut) {
    if (x >= 0 && z >= 0 && x < w && z < d) cells[z * w + x] = 0;
  }
  bool f(int x, int z) =>
      x >= 0 && z >= 0 && x < w && z < d && cells[z * w + x] != 0;
  final first = cells.indexOf(1);
  if (first < 0) return 'The room needs some floor';
  final todo = [first];
  cells[first] = 2;
  while (todo.isNotEmpty) {
    final p = todo.removeLast(), x = p % w, z = p ~/ w;
    for (final (nx, nz) in [(x + 1, z), (x - 1, z), (x, z + 1), (x, z - 1)]) {
      if (f(nx, nz) && cells[nz * w + nx] == 1) {
        cells[nz * w + nx] = 2;
        todo.add(nz * w + nx);
      }
    }
  }
  if (cells.contains(1)) return 'The floor must stay in one piece';
  for (var z = -1; z < d; z++) {
    for (var x = -1; x < w; x++) {
      final a = f(x, z), b = f(x + 1, z), c = f(x, z + 1), e = f(x + 1, z + 1);
      if ((a && e && !b && !c) || (b && c && !a && !e)) {
        return 'Floor cells may not meet at a corner only';
      }
    }
  }
  return null;
}

/// A deck one level up (a mezzanine, a stage, a raised platform): cells
/// [x], [z] to [x] + [width], [z] + [depth], its top [height] metres up,
/// a solid parapet round its open edges, columns under it, and its
/// [stairs] (stairs and ramps) down to the floor.
class RoomDeck {
  static String? _styleIn(List<(String, String)> styles, Object? id) =>
      styles.any((s) => s.$1 == id) ? id! as String : null;

  const RoomDeck({
    required this.id,
    required this.x,
    required this.z,
    this.width = 6,
    this.depth = 4,
    this.height = 2.4,
    this.stairs = const [],
    this.solid = false,
    this.finish,
    this.lip,
    this.columns,
    this.arches,
    this.rail,
    this.trim,
  });
  final String id;
  final int x, z, width, depth;
  final double height;
  final List<RoomStair> stairs;

  /// A solid ledge's sides in a finish of their own (a sewer walkway's
  /// concrete face along brick walls); null: the walls' finish.
  final String? finish;

  /// A solid ledge's lip, its height (metres, 0 to [parapet] in steps
  /// of 0.05; 0: none): a sewer walkway's low kerb. Null: the full
  /// [parapet].
  final double? lip;

  /// The style of its columns ([columnStyles]; null: slim square posts),
  /// the arches between them along its open edges ([archStyles]; null:
  /// none), what stands along those edges ([railStyles]; null: the solid
  /// parapet), and the colour of all three (null: [deckTrimColour], pale
  /// stone). A solid ledge has no columns or arches.
  final String? columns, arches, rail;
  final int? trim;

  /// The styles: (id, name).
  static const columnStyles = [
    ('pier', 'Stone piers'),
    ('round', 'Round columns'),
    ('twisted', 'Twisted columns'),
    ('blocks', 'Stacked blocks'),
  ];
  static const archStyles = [
    ('round', 'Round arches'),
    ('pointed', 'Pointed arches'),
    ('low', 'Low arches'),
  ];
  static const railStyles = [
    ('banister', 'Banister'),
    ('iron', 'Iron rail'),
    ('open', 'Nothing'),
  ];

  /// How high its parapet (or lip, or rail) stands over its top.
  double get parapetHeight => rail != null
      ? (rail == 'open' ? 0 : parapet)
      : solid && lip != null
      ? lip!
      : parapet;

  /// A solid ledge (a cave's rock shelf, a ruin's raised dais): filled
  /// down to the floor, its sides in the walls' finish, no columns and
  /// nothing under it; false: a built deck on columns.
  final bool solid;

  /// Its heights (metres, in steps of [heightStep]), its smallest size
  /// (cells), the most stairs and ramps on one, the slab's thickness,
  /// the parapet's height and thickness, and the headroom kept over it
  /// under a ceiling.
  static const minHeight = 1.0, maxHeight = 24.0, heightStep = 0.2;
  static const minSize = 2, maxStairs = 4;
  static const slab = 0.2, parapet = 1.0, parapetThickness = 0.1;
  static const headroom = 2.0;

  bool covers(int cx, int cz) =>
      cx >= x && cz >= z && cx < x + width && cz < z + depth;

  /// The grid line of its edge on [side] (z for back and front, x for
  /// the sides), and the cells along that edge (from, to).
  int edgeLine(RoomWall side) => switch (side) {
    RoomWall.back => z,
    RoomWall.front => z + depth,
    RoomWall.left => x,
    RoomWall.right => x + width,
  };
  (int, int) edgeSpan(RoomWall side) =>
      side.alongX ? (x, x + width) : (z, z + depth);

  RoomDeck copyWith({
    String? id,
    int? x,
    int? z,
    int? width,
    int? depth,
    double? height,
    List<RoomStair>? stairs,
    bool? solid,
    String? Function()? finish,
    double? Function()? lip,
    String? Function()? columns,
    String? Function()? arches,
    String? Function()? rail,
    int? Function()? trim,
  }) => RoomDeck(
    id: id ?? this.id,
    x: x ?? this.x,
    z: z ?? this.z,
    width: width ?? this.width,
    depth: depth ?? this.depth,
    height: height ?? this.height,
    stairs: stairs ?? this.stairs,
    solid: solid ?? this.solid,
    finish: finish == null ? this.finish : finish(),
    lip: lip == null ? this.lip : lip(),
    columns: columns == null ? this.columns : columns(),
    arches: arches == null ? this.arches : arches(),
    rail: rail == null ? this.rail : rail(),
    trim: trim == null ? this.trim : trim(),
  );

  RoomDeck withStair(RoomStair s) =>
      copyWith(stairs: [for (final x in stairs) x.id == s.id ? s : x]);

  Map<String, Object?> toJson() => {
    'id': id,
    'x': x,
    'z': z,
    'width': width,
    'depth': depth,
    'height': height,
    'stairs': [for (final s in stairs) s.toJson()],
    if (solid) 'solid': true,
    if (solid && finish != null) 'finish': finish,
    if (solid && lip != null) 'lip': lip,
    if (!solid) ...{'columns': ?columns, 'arches': ?arches},
    'rail': ?rail,
    if (trim != null) 'trim': colourHex(trim!),
  };

  static RoomDeck? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    return RoomDeck(
      id: id,
      x: numOf(j['x'])?.toInt() ?? 0,
      z: numOf(j['z'])?.toInt() ?? 0,
      width: numOf(j['width'])?.toInt() ?? 6,
      depth: numOf(j['depth'])?.toInt() ?? 4,
      height: numOf(j['height'])?.toDouble() ?? 2.4,
      stairs: [
        if (j['stairs'] is List)
          for (final s in j['stairs'] as List) ?RoomStair.fromJson(s),
      ],
      solid: j['solid'] == true,
      finish: j['solid'] == true && j['finish'] is String
          ? j['finish'] as String
          : null,
      lip: j['solid'] == true && numOf(j['lip']) != null
          ? (j['lip'] as num).toDouble()
          : null,
      columns: _styleIn(columnStyles, j['columns']),
      arches: _styleIn(archStyles, j['arches']),
      rail: _styleIn(railStyles, j['rail']),
      trim: colourFromHex(j['trim']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomDeck &&
      other.id == id &&
      other.x == x &&
      other.z == z &&
      other.width == width &&
      other.depth == depth &&
      other.height == height &&
      other.solid == solid &&
      other.finish == finish &&
      other.lip == lip &&
      other.columns == columns &&
      other.arches == arches &&
      other.rail == rail &&
      other.trim == trim &&
      _listEq(other.stairs, stairs);

  @override
  int get hashCode => Object.hash(
    id,
    x,
    z,
    width,
    depth,
    height,
    Object.hashAll(stairs),
    solid,
    finish,
    lip,
    columns,
    arches,
    rail,
    trim,
  );
}

/// Stairs or a ramp ([ramp]) down from a deck's edge on [side] to the
/// floor, or to a lower deck beside it ([base]: that deck's height): [at] cells along that edge (x for the back and front edges, z
/// for the sides), [width] cells wide. They run out from the edge, away
/// from the deck, [length] cells.
class RoomStair {
  const RoomStair({
    required this.id,
    this.ramp = false,
    this.side = RoomWall.front,
    this.at = 0,
    this.width = 2,
    this.base = 0,
  });
  final String id;
  final bool ramp;
  final RoomWall side;
  final int at, width;

  /// How high its foot stands (metres): 0 the floor, else the top of the
  /// lower deck it comes down on.
  final double base;

  /// How far it rises from its foot to deck [k].
  double riseOf(RoomDeck k) => k.height - base;

  static const minWidth = 1, maxWidth = 8;

  /// Steps rise at most this much (metres) and are this deep or a little
  /// deeper; a ramp rises this much a cell (1 in 2.5).
  static const maxRise = 0.2, stepRun = 0.25, rampRise = 0.2;

  /// The steps up a rise of [height] metres ([riseOf]; a ramp: none).
  int steps(double height) =>
      ramp ? 0 : (height / maxRise - 1e-6).ceil().clamp(1, 200);

  /// Cells it runs out from the deck.
  int length(double height) => ramp
      ? (height / rampRise - 1e-6).ceil()
      : (steps(height) * stepRun / RoomDesign.cell - 1e-6).ceil();

  /// Each step's rise and depth (metres).
  double rise(double height) => ramp ? 0 : height / steps(height);
  double run(double height) =>
      ramp ? 0 : length(height) * RoomDesign.cell / steps(height);

  /// The cells it stands on (the floor's, or the lower deck's), from
  /// deck [k].
  Set<(int, int)> cells(RoomDeck k) {
    final n = length(riseOf(k)), l = k.edgeLine(side);
    return {
      for (var a = at; a < at + width; a++)
        for (var i = 0; i < n; i++)
          switch (side) {
            RoomWall.back => (a, l - 1 - i),
            RoomWall.front => (a, l + i),
            RoomWall.left => (l - 1 - i, a),
            RoomWall.right => (l + i, a),
          },
    };
  }

  RoomStair copyWith({
    String? id,
    bool? ramp,
    RoomWall? side,
    int? at,
    int? width,
    double? base,
  }) => RoomStair(
    id: id ?? this.id,
    ramp: ramp ?? this.ramp,
    side: side ?? this.side,
    at: at ?? this.at,
    width: width ?? this.width,
    base: base ?? this.base,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': ramp ? 'ramp' : 'stairs',
    'side': side.name,
    'at': at,
    'width': width,
    if (base != 0) 'base': base,
  };

  static RoomStair? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    return RoomStair(
      id: id,
      ramp: j['kind'] == 'ramp',
      side: RoomWall.byName(j['side']),
      at: numOf(j['at'])?.toInt() ?? 0,
      width: numOf(j['width'])?.toInt() ?? 2,
      base: numOf(j['base'])?.toDouble() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomStair &&
      other.id == id &&
      other.ramp == ramp &&
      other.side == side &&
      other.at == at &&
      other.width == width &&
      other.base == base;

  @override
  int get hashCode => Object.hash(id, ramp, side, at, width, base);
}

/// Rounds to 4 decimals (metres in files).
double round4(double v) => (v * 10000).round() / 10000;

/// [turn] quarter turns as radians about +y.
double turnAngle(int turn) => (turn % 4) * math.pi / 2;
