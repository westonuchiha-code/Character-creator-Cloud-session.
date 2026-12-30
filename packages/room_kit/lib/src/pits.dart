/// Pits in an indoor room's floor ([RoomPit]): holes of any place and
/// size on the grid, dry, standing in water or bottomless, their edges
/// marked, with stairs down into them. Kept in the room's design
/// ([RoomDesign.pits]); built by pit_build.dart, placed by rules.dart,
/// told to a game by [pitInfo].
library;

import 'dart:math' as math;

import 'design.dart';
import 'read.dart';

/// How a pit's edge is marked on the floor round it.
enum PitEdge {
  /// A band of stone laid flush with the floor.
  border('Stone border'),

  /// A low kerb standing up round it (open where stairs go down).
  kerb('Low kerb'),

  /// The floor runs right up to the hole.
  none('None');

  const PitEdge(this.label);
  final String label;

  static PitEdge byName(Object? v) {
    for (final e in values) {
      if (e.name == v) return e;
    }
    return border;
  }
}

/// What stands in a pit.
enum PitLiquid {
  water('Water', 0xFF3E7C8C),

  /// The sewers' dark murky water.
  sewage('Sewage', 0xFF383C30);

  const PitLiquid(this.label, this.colour);
  final String label;

  /// The colour a new one has.
  final int colour;

  static PitLiquid? byName(Object? v) {
    for (final e in values) {
      if (e.name == v) return e;
    }
    return null;
  }
}

/// A pit in the floor over cells [x], [z] to [x] + [width], [z] + [depth]:
/// [deep] metres down to its floor, or [bottomless] (its walls go down
/// into the dark). Pits that touch open into each other (an L, a pool's
/// shallow and deep end).
class RoomPit {
  const RoomPit({
    required this.id,
    required this.x,
    required this.z,
    this.width = 4,
    this.depth = 4,
    this.deep = 3,
    this.bottomless = false,
    this.walls,
    this.floor,
    this.edge = PitEdge.border,
    this.edgeColour,
    this.liquid,
    this.level = 0.4,
    this.colour,
    this.stairs = const [],
  });
  final String id;
  final int x, z, width, depth;

  /// How far down its floor is (metres).
  final double deep;
  final bool bottomless;

  /// Its sides' finish (a wall or a floor finish; null: the room's
  /// walls'), and its floor's (null: the room's floor's).
  final String? walls, floor;

  final PitEdge edge;

  /// The edge's colour (null: one that stands out from the floor).
  final int? edgeColour;

  /// What stands in it (null: dry), its surface [level] metres under the
  /// room's floor, in [colour] (null: the liquid's own).
  final PitLiquid? liquid;
  final double level;
  final int? colour;

  /// Stairs and ramps down into it: each from the pit's edge on its
  /// [RoomStair.side], running into the pit, [RoomStair.at] cells along
  /// that edge.
  final List<RoomStair> stairs;

  static const minDeep = 0.5, maxDeep = 20.0, deepStep = 0.1;
  static const minLevel = 0.05, levelStep = 0.05, maxStairs = 4;

  /// How far down a bottomless pit is drawn: black by there.
  static const darkAt = 14.0;

  /// The edge's width, and how high a kerb stands (metres).
  static const edgeWidth = 0.25, kerbHeight = 0.15;

  /// Water at least this deep is swum in (metres).
  static const swimDepth = 1.2;

  /// How far down it is built.
  double get built => bottomless ? darkAt : deep;

  bool get wet => liquid != null && !bottomless;

  /// Its liquid's depth (0: dry), and its colour.
  double get liquidDepth => wet ? deep - level : 0;
  int get liquidColour => colour ?? liquid?.colour ?? PitLiquid.water.colour;

  /// What someone falling in meets: `fall` (no floor), `water` or
  /// `floor`.
  String get lands => bottomless ? 'fall' : (wet ? 'water' : 'floor');

  bool covers(int cx, int cz) =>
      cx >= x && cz >= z && cx < x + width && cz < z + depth;

  bool overlaps(RoomPit o) =>
      x < o.x + o.width &&
      o.x < x + width &&
      z < o.z + o.depth &&
      o.z < z + depth;

  /// Whether they share a length of edge.
  bool touches(RoomPit o) {
    final ox = math.min(x + width, o.x + o.width) - math.max(x, o.x);
    final oz = math.min(z + depth, o.z + o.depth) - math.max(z, o.z);
    return (ox == 0 && oz > 0) || (oz == 0 && ox > 0);
  }

  /// Whether its liquid would stand open in the side of [o], or [o]'s in
  /// its own: they touch, and one's surface is over the other's floor
  /// with no like surface there to meet it.
  bool spills(RoomPit o) {
    if (!touches(o)) return false;
    if (wet &&
        o.wet &&
        liquid == o.liquid &&
        (level - o.level).abs() < 1e-6 &&
        liquidColour == o.liquidColour) {
      return false;
    }
    bool over(RoomPit a, RoomPit b) => a.wet && a.level < b.built - 1e-6;
    return over(this, o) || over(o, this);
  }

  Set<(int, int)> get cells => {
    for (var i = x; i < x + width; i++)
      for (var j = z; j < z + depth; j++) (i, j),
  };

  /// One of its flights as a deck's: the floor beside the pit's edge as
  /// a deck at height 0, and the flight down from it to the pit's floor.
  (RoomDeck, RoomStair) flight(RoomStair s) {
    final (dx, dz) = switch (s.side) {
      RoomWall.back => (0, -1),
      RoomWall.front => (0, depth),
      RoomWall.left => (-1, 0),
      RoomWall.right => (width, 0),
    };
    return (
      RoomDeck(
        id: id,
        x: x + dx,
        z: z + dz,
        width: s.side.alongX ? width : 1,
        depth: s.side.alongX ? 1 : depth,
        height: 0,
        solid: true,
      ),
      RoomStair(
        id: s.id,
        ramp: s.ramp,
        side: switch (s.side) {
          RoomWall.back => RoomWall.front,
          RoomWall.front => RoomWall.back,
          RoomWall.left => RoomWall.right,
          RoomWall.right => RoomWall.left,
        },
        at: s.at,
        width: s.width,
        base: -deep,
      ),
    );
  }

  /// The pit's cells flight [s] stands on.
  Set<(int, int)> stairCells(RoomStair s) {
    final (k, f) = flight(s);
    return f.cells(k);
  }

  /// The floor cells at the top of [s] (kept clear).
  Set<(int, int)> stairTop(RoomStair s) => {
    for (var a = s.at; a < s.at + s.width; a++)
      switch (s.side) {
        RoomWall.back => (a, z - 1),
        RoomWall.front => (a, z + depth),
        RoomWall.left => (x - 1, a),
        RoomWall.right => (x + width, a),
      },
  };

  (int, int) edgeSpan(RoomWall side) =>
      side.alongX ? (x, x + width) : (z, z + depth);

  RoomPit copyWith({
    String? id,
    int? x,
    int? z,
    int? width,
    int? depth,
    double? deep,
    bool? bottomless,
    String? Function()? walls,
    String? Function()? floor,
    PitEdge? edge,
    int? Function()? edgeColour,
    PitLiquid? Function()? liquid,
    double? level,
    int? Function()? colour,
    List<RoomStair>? stairs,
  }) => RoomPit(
    id: id ?? this.id,
    x: x ?? this.x,
    z: z ?? this.z,
    width: width ?? this.width,
    depth: depth ?? this.depth,
    deep: deep ?? this.deep,
    bottomless: bottomless ?? this.bottomless,
    walls: walls == null ? this.walls : walls(),
    floor: floor == null ? this.floor : floor(),
    edge: edge ?? this.edge,
    edgeColour: edgeColour == null ? this.edgeColour : edgeColour(),
    liquid: liquid == null ? this.liquid : liquid(),
    level: level ?? this.level,
    colour: colour == null ? this.colour : colour(),
    stairs: stairs ?? this.stairs,
  );

  RoomPit withStair(RoomStair s) =>
      copyWith(stairs: [for (final x in stairs) x.id == s.id ? s : x]);

  Map<String, Object?> toJson() => {
    'id': id,
    'x': x,
    'z': z,
    'width': width,
    'depth': depth,
    'deep': deep,
    if (bottomless) 'bottomless': true,
    if (walls != null) 'walls': walls,
    if (floor != null) 'floor': floor,
    'edge': edge.name,
    if (edgeColour != null) 'edgeColour': colourHex(edgeColour!),
    if (liquid != null) 'liquid': liquid!.name,
    // (Kept while it is dry, for when it is filled again.)
    if (liquid != null || level != 0.4) 'level': level,
    if (colour != null) 'colour': colourHex(colour!),
    if (stairs.isNotEmpty) 'stairs': [for (final s in stairs) s.toJson()],
  };

  static RoomPit? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    int n(Object? v, int or) => numOf(v)?.toInt() ?? or;
    return RoomPit(
      id: id,
      x: n(j['x'], 0),
      z: n(j['z'], 0),
      width: n(j['width'], 4),
      depth: n(j['depth'], 4),
      deep: numOf(j['deep'])?.toDouble() ?? 3,
      bottomless: j['bottomless'] == true,
      walls: j['walls'] is String ? j['walls'] as String : null,
      floor: j['floor'] is String ? j['floor'] as String : null,
      edge: PitEdge.byName(j['edge']),
      edgeColour: colourFromHex(j['edgeColour']),
      liquid: PitLiquid.byName(j['liquid']),
      level: numOf(j['level'])?.toDouble() ?? 0.4,
      colour: colourFromHex(j['colour']),
      stairs: [
        if (j['stairs'] is List)
          for (final s in j['stairs'] as List) ?RoomStair.fromJson(s),
      ],
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! RoomPit || other.stairs.length != stairs.length) return false;
    for (var i = 0; i < stairs.length; i++) {
      if (other.stairs[i] != stairs[i]) return false;
    }
    return other.id == id &&
        other.x == x &&
        other.z == z &&
        other.width == width &&
        other.depth == depth &&
        other.deep == deep &&
        other.bottomless == bottomless &&
        other.walls == walls &&
        other.floor == floor &&
        other.edge == edge &&
        other.edgeColour == edgeColour &&
        other.liquid == liquid &&
        other.level == level &&
        other.colour == colour;
  }

  @override
  int get hashCode => Object.hash(
    id,
    x,
    z,
    width,
    depth,
    deep,
    bottomless,
    walls,
    floor,
    edge,
    edgeColour,
    liquid,
    level,
    colour,
    Object.hashAll(stairs),
  );
}

/// How much of the room's light reaches [down] metres into pit [p] (1 at
/// the floor): less the deeper and the narrower it is; a bottomless
/// pit's sides are black by [RoomPit.darkAt].
double pitLight(RoomPit p, double down) {
  if (down <= 0) return 1;
  final across = math.min(p.width, p.depth) * RoomDesign.cell;
  final q = down / (0.5 + 0.45 * across);
  final open = 1 / (1 + math.pow(q, 1.5));
  if (p.bottomless) {
    final t = (1 - down / RoomPit.darkAt).clamp(0.0, 1.0);
    return 0.85 * open * t * t;
  }
  return 0.15 + 0.77 * open;
}

/// The rectangles (cells: x0, z0, x1, z1) that cover every cell of [d]
/// that [keep] says: runs along x, joined down z while they match.
List<(int, int, int, int)> planRects(
  RoomDesign d,
  bool Function(int x, int z) keep,
) {
  final out = <(int, int, int, int)>[];
  var open = <(int, int), int>{};
  for (var z = 0; z <= d.depth; z++) {
    final now = <(int, int), int>{};
    for (var x = 0; z < d.depth && x < d.width; x++) {
      if (!keep(x, z)) continue;
      final from = x;
      while (x < d.width && keep(x, z)) {
        x++;
      }
      now[(from, x)] = open.remove((from, x)) ?? z;
    }
    for (final MapEntry(key: (a, b), value: from) in open.entries) {
      out.add((a, from, b, z));
    }
    open = now;
  }
  return out;
}
