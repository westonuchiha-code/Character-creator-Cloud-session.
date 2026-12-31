/// Arenas on an outdoor area's terrain: a floor for cars to crash about
/// on, closed in by banked sides that throw them back, a ring wall along
/// its rim, gates they come in by and something in its middle to jump
/// off. (Its floodlights and built ramps are ordinary things placed in it.)
///
/// An arena ([RoomArena]) is a closed line on the ground, the floor's
/// edge ([RoomArena.outline]: an oval, a stadium, a rounded box, an
/// octagon, a kidney, a peanut, or any line of cells), round its middle.
/// Its floor lies level at [RoomArena.level] (over the area's zero:
/// below the land, a pit; at it, a ground inside a raised bank). Past the
/// line the bank curves up [RoomArena.bank] metres over
/// [RoomArena.bankWidth], steeper the higher it goes; behind it a crest,
/// then the outside falling (or rising) to the land's own shape. At each
/// gate a way in is cut through, straight from the floor to the land.
///
/// It is worked into the terrain itself ([arenaTerrain]: the sculpted
/// heights and paint as they were, the arena's over them), so whatever
/// reads the terrain (streets, water, puddles, things standing on it, the
/// file's ground and skid marks) has it, and taking the arena away gives
/// the land back. arena_build.dart builds what stands on it, and
/// arena_data.dart says what a game needs of it.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'design.dart';
import 'read.dart';

/// At most this many arenas in an area up to 100 m a side (more in a bigger
/// one: [AreaLimits.arenas]).
const maxArenas = 4;

/// The shape of an arena's floor.
enum ArenaOutline {
  oval('Oval'),
  stadium('Long, round ends'),
  box('Rounded box'),
  octagon('Eight sides'),
  kidney('Kidney'),
  peanut('Peanut'),
  drawn('Drawn');

  const ArenaOutline(this.label);
  final String label;
}

/// What stands along an arena's rim: the catalogue object its wall is
/// made of, how long one piece is along the wall, how high and thick it
/// stands (metres), and the quarter turn that lays it along the wall.
enum ArenaWall {
  none('None', '', 0, 0, 0),
  bigTyres('Big tyres', 'arTyres', 3.3, 0.84, 1.1),
  blocks('Concrete blocks', 'arBlocks', 2.4, 1.2, 0.6),
  safety('Safety wall', 'tkJersey', 2, 0.82, 0.6),
  containers('Containers', 'inContainer', 6.2, 2.59, 2.44, turned: true);

  const ArenaWall(
    this.label,
    this.object,
    this.length,
    this.height,
    this.thickness, {
    this.turned = false,
  });
  final String label, object;
  final double length, height, thickness;
  final bool turned;
}

/// What stands at an arena's gates.
enum ArenaGate {
  open('Open'),
  arch('Arch'),
  shut('Arch and wire gate');

  const ArenaGate(this.label);
  final String label;
}

/// What is in the middle of an arena's floor.
enum ArenaMiddle {
  none('Nothing'),
  mound('Dirt mound'),
  table('Flat-topped jump'),
  ridge('Ridge to jump'),
  crater('Crater');

  const ArenaMiddle(this.label);
  final String label;
}

/// An arena: see the library comment. Sizes in metres.
class RoomArena {
  const RoomArena({
    required this.id,
    required this.x,
    required this.z,
    this.outline = ArenaOutline.oval,
    this.points = const [],
    this.width = 60,
    this.length = 44,
    this.turn = 0,
    this.level = 0,
    this.bank = 2,
    this.bankWidth = 5,
    this.crest = 3,
    this.bumps = 0.12,
    this.floor = 'phDirt',
    this.patches = '',
    this.side = 'phEarth',
    this.wall = ArenaWall.bigTyres,
    this.wallAtFoot = false,
    this.wallColourway,
    this.gates = 2,
    this.gateTurn = 90,
    this.gateWidth = 5,
    this.gate = ArenaGate.arch,
    this.gateColourway,
    this.middle = ArenaMiddle.none,
    this.middleHeight = 1.5,
    this.middleSize = 14,
    this.starts = 8,
    this.rim = '',
    this.drops = 0,
    this.dropTurn = 0,
    this.dropWidth = 10,
    this.dropLow = 0,
  });

  final String id;

  /// The cell its middle is in.
  final int x, z;
  final ArenaOutline outline;

  /// A drawn outline's corners (cells, in order round it).
  final List<(int, int)> points;

  /// The floor's size across and back to front, before it is turned
  /// [turn] degrees about its middle (a drawn one goes by its points).
  final double width, length, turn;

  /// The floor's height over the area's zero; the bank's height over the
  /// floor and how far out it runs; the flat top behind it.
  final double level, bank, bankWidth, crest;

  /// How high the floor's low, wide bumps stand.
  final double bumps;

  /// The grounds (finish ids): the floor's, patches lying over it ('':
  /// none), and the banks'.
  final String floor, patches, side;

  /// The wall, along the bank's top or its foot.
  final ArenaWall wall;
  final bool wallAtFoot;
  final String? wallColourway;

  /// How many gates, evenly round it, the first [gateTurn] degrees round
  /// from its right (0: right, 90: front), how wide, and what stands at
  /// them.
  final int gates;
  final double gateTurn, gateWidth;
  final ArenaGate gate;
  final String? gateColourway;

  /// What is in its middle, how high (a crater: deep) and how far
  /// across.
  final ArenaMiddle middle;
  final double middleHeight, middleSize;

  /// How many cars it has start places for.
  final int starts;

  static const minSize = 20.0, maxSize = 400.0;
  static const minLevel = -6.0, maxLevel = 6.0;
  static const maxBank = 10.0, minBankWidth = 2.0, maxBankWidth = 30.0;
  static const minCrest = 1.5, maxCrest = 14.0, maxBumps = 0.4;
  static const maxGates = 8, minGate = 3.5, maxGate = 12.0;
  static const minMiddle = 6.0, maxMiddle = 30.0;
  static const minMiddleHeight = 0.5, maxMiddleHeight = 4.0;
  static const minStarts = 2, maxStarts = 24;
  static const maxDrops = 8, minDrop = 4.0, maxDrop = 40.0;

  /// The ground of the flat top behind the bank, all round (empty: the
  /// banks' own): a road round the rim, as wide as [crest]. With one, the
  /// sides of the gates' ways in are gentle enough to drive over.
  final String rim;

  /// How many places round it the rim is open (no wall, evenly round from
  /// [dropTurn] degrees), to drop in off the rim or drive out over it, how
  /// wide, and how far down the rim comes there: 0, not at all, to 1, down
  /// to the floor.
  final int drops;
  final double dropTurn, dropWidth, dropLow;

  RoomArena copyWith({
    String? id,
    int? x,
    int? z,
    ArenaOutline? outline,
    List<(int, int)>? points,
    double? width,
    double? length,
    double? turn,
    double? level,
    double? bank,
    double? bankWidth,
    double? crest,
    double? bumps,
    String? floor,
    String? patches,
    String? side,
    ArenaWall? wall,
    bool? wallAtFoot,
    String? Function()? wallColourway,
    int? gates,
    double? gateTurn,
    double? gateWidth,
    ArenaGate? gate,
    String? Function()? gateColourway,
    ArenaMiddle? middle,
    double? middleHeight,
    double? middleSize,
    int? starts,
    String? rim,
    int? drops,
    double? dropTurn,
    double? dropWidth,
    double? dropLow,
  }) => RoomArena(
    id: id ?? this.id,
    x: x ?? this.x,
    z: z ?? this.z,
    outline: outline ?? this.outline,
    points: points ?? this.points,
    width: width ?? this.width,
    length: length ?? this.length,
    turn: turn ?? this.turn,
    level: level ?? this.level,
    bank: bank ?? this.bank,
    bankWidth: bankWidth ?? this.bankWidth,
    crest: crest ?? this.crest,
    bumps: bumps ?? this.bumps,
    floor: floor ?? this.floor,
    patches: patches ?? this.patches,
    side: side ?? this.side,
    wall: wall ?? this.wall,
    wallAtFoot: wallAtFoot ?? this.wallAtFoot,
    wallColourway: wallColourway == null ? this.wallColourway : wallColourway(),
    gates: gates ?? this.gates,
    gateTurn: gateTurn ?? this.gateTurn,
    gateWidth: gateWidth ?? this.gateWidth,
    gate: gate ?? this.gate,
    gateColourway: gateColourway == null ? this.gateColourway : gateColourway(),
    middle: middle ?? this.middle,
    middleHeight: middleHeight ?? this.middleHeight,
    middleSize: middleSize ?? this.middleSize,
    starts: starts ?? this.starts,
    rim: rim ?? this.rim,
    drops: drops ?? this.drops,
    dropTurn: dropTurn ?? this.dropTurn,
    dropWidth: dropWidth ?? this.dropWidth,
    dropLow: dropLow ?? this.dropLow,
  );

  /// Kept within its limits, its middle inside [d]'s grid.
  RoomArena fittedTo(RoomDesign d) {
    double r(double v) => (v * 100).round() / 100;
    double turned(double v) => r((v % 360 + 360) % 360);
    final pts = [
      for (final (px, pz) in points)
        (px.clamp(0, d.width - 1).toInt(), pz.clamp(0, d.depth - 1).toInt()),
    ];
    return copyWith(
      x: x.clamp(0, d.width - 1).toInt(),
      z: z.clamp(0, d.depth - 1).toInt(),
      outline: outline == ArenaOutline.drawn && pts.length < 3
          ? ArenaOutline.oval
          : outline,
      points: pts,
      width: r(width.clamp(minSize, maxSize)),
      length: r(length.clamp(minSize, maxSize)),
      turn: turned(turn),
      level: r(
        level.clamp(
          d.sculpted?.lowest ?? minLevel,
          (d.sculpted?.highest ?? maxLevel) - maxBank,
        ),
      ),
      bank: r(bank.clamp(0.0, maxBank)),
      bankWidth: r(bankWidth.clamp(minBankWidth, maxBankWidth)),
      crest: r(crest.clamp(minCrest, maxCrest)),
      bumps: r(bumps.clamp(0.0, maxBumps)),
      gates: gates.clamp(0, maxGates).toInt(),
      gateTurn: turned(gateTurn),
      gateWidth: r(gateWidth.clamp(minGate, maxGate)),
      middleHeight: r(middleHeight.clamp(minMiddleHeight, maxMiddleHeight)),
      middleSize: r(middleSize.clamp(minMiddle, maxMiddle)),
      starts: starts.clamp(minStarts, maxStarts).toInt(),
      drops: drops.clamp(0, maxDrops).toInt(),
      dropTurn: turned(dropTurn),
      dropWidth: r(dropWidth.clamp(minDrop, maxDrop)),
      dropLow: r(dropLow.clamp(0.0, 1.0)),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'x': x,
    'z': z,
    'outline': outline.name,
    if (points.isNotEmpty)
      'points': [
        for (final (a, b) in points) [a, b],
      ],
    'width': width,
    'length': length,
    'turn': turn,
    'level': level,
    'bank': bank,
    'bankWidth': bankWidth,
    'crest': crest,
    'bumps': bumps,
    'floor': floor,
    if (patches.isNotEmpty) 'patches': patches,
    'side': side,
    'wall': wall.name,
    if (wallAtFoot) 'wallAtFoot': true,
    'wallColourway': ?wallColourway,
    'gates': gates,
    'gateTurn': gateTurn,
    'gateWidth': gateWidth,
    'gate': gate.name,
    'gateColourway': ?gateColourway,
    'middle': middle.name,
    'middleHeight': middleHeight,
    'middleSize': middleSize,
    'starts': starts,
    if (rim.isNotEmpty) 'rim': rim,
    if (drops > 0) ...{
      'drops': drops,
      'dropTurn': dropTurn,
      'dropWidth': dropWidth,
      'dropLow': dropLow,
    },
  };

  static RoomArena? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    final a = RoomArena(id: id, x: 0, z: 0);
    T named<T extends Enum>(List<T> all, Object? v, T fallback) =>
        all.where((e) => e.name == v).firstOrNull ?? fallback;
    double n(String k, double fallback) => numOf(j[k])?.toDouble() ?? fallback;
    int i(String k, int fallback) => numOf(j[k])?.toInt() ?? fallback;
    String s(String k, String fallback) =>
        j[k] is String ? j[k] as String : fallback;
    String? way(String k) => j[k] is String ? j[k] as String : null;
    return RoomArena(
      id: id,
      x: i('x', 0),
      z: i('z', 0),
      outline: named(ArenaOutline.values, j['outline'], a.outline),
      points: [
        if (j['points'] case final List all)
          for (final p in all)
            if (p is List && p.length == 2 && p[0] is num && p[1] is num)
              ((p[0] as num).toInt(), (p[1] as num).toInt()),
      ],
      width: n('width', a.width),
      length: n('length', a.length),
      turn: n('turn', a.turn),
      level: n('level', a.level),
      bank: n('bank', a.bank),
      bankWidth: n('bankWidth', a.bankWidth),
      crest: n('crest', a.crest),
      bumps: n('bumps', a.bumps),
      floor: s('floor', a.floor),
      patches: s('patches', ''),
      side: s('side', a.side),
      wall: named(ArenaWall.values, j['wall'], a.wall),
      wallAtFoot: j['wallAtFoot'] == true,
      wallColourway: way('wallColourway'),
      gates: i('gates', a.gates),
      gateTurn: n('gateTurn', a.gateTurn),
      gateWidth: n('gateWidth', a.gateWidth),
      gate: named(ArenaGate.values, j['gate'], a.gate),
      gateColourway: way('gateColourway'),
      middle: named(ArenaMiddle.values, j['middle'], a.middle),
      middleHeight: n('middleHeight', a.middleHeight),
      middleSize: n('middleSize', a.middleSize),
      starts: i('starts', a.starts),
      rim: j['rim'] is String ? j['rim'] as String : a.rim,
      drops: i('drops', a.drops),
      dropTurn: n('dropTurn', a.dropTurn),
      dropWidth: n('dropWidth', a.dropWidth),
      dropLow: n('dropLow', a.dropLow),
    );
  }

  List<Object?> get _all => [
    id, x, z, outline, width, length, turn, level, bank, bankWidth, //
    crest, bumps, floor, patches, side, wall, wallAtFoot, wallColourway,
    gates, gateTurn, gateWidth, gate, gateColourway, middle, middleHeight,
    middleSize, starts, rim, drops, dropTurn, dropWidth, dropLow, ...points,
  ];

  @override
  bool operator ==(Object other) {
    if (other is! RoomArena) return false;
    final a = _all, b = other._all;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_all);
}

/// A point of an arena's edge: where it is (room space), the way out of
/// the arena there ([nx], [nz], a unit) and how far round it is.
typedef ArenaEdge = ({double x, double z, double nx, double nz, double s});

/// A gate laid out: the edge it is at, how wide, and how far out its way
/// in runs from the floor's edge to the land.
class ArenaGateway {
  const ArenaGateway(this.edge, this.width, this.reach);
  final ArenaEdge edge;
  final double width, reach;
}

/// An arena worked out in metres on [d]'s land (room space).
class ArenaShape {
  ArenaShape(RoomDesign d, this.arena)
    : cx = (arena.x + 0.5) * RoomDesign.cell - d.widthM / 2,
      cz = (arena.z + 0.5) * RoomDesign.cell - d.depthM / 2,
      _soil = _soilOf(d) {
    final raw = _outline(d);
    // (Its middle, for a drawn one: the middle of its points.)
    if (arena.outline == ArenaOutline.drawn) {
      var mx = 0.0, mz = 0.0;
      for (final (x, z) in raw) {
        mx += x;
        mz += z;
      }
      cx = mx / raw.length;
      cz = mz / raw.length;
    }
    // (Anticlockwise seen with +z down the page or not: the way out is on
    // the right of the way round when its area is positive.)
    var area = 0.0;
    for (var i = 0; i < raw.length; i++) {
      final (ax, az) = raw[i];
      final (bx, bz) = raw[(i + 1) % raw.length];
      area += ax * bz - bx * az;
    }
    final line = area >= 0 ? raw : raw.reversed.toList();
    final at = <double>[0];
    for (var i = 0; i < line.length; i++) {
      final (ax, az) = line[i];
      final (bx, bz) = line[(i + 1) % line.length];
      at.add(at.last + math.sqrt(_sq(bx - ax) + _sq(bz - az)));
    }
    around = at.last;
    final n = math.max(24, around.round());
    var k = 0;
    final pts = <(double, double)>[];
    for (var i = 0; i < n; i++) {
      final s = around * i / n;
      while (at[k + 1] <= s) {
        k++;
      }
      final t = (s - at[k]) / math.max(1e-9, at[k + 1] - at[k]);
      final (ax, az) = line[k];
      final (bx, bz) = line[(k + 1) % line.length];
      pts.add((ax + (bx - ax) * t, az + (bz - az) * t));
    }
    for (var i = 0; i < n; i++) {
      final (ax, az) = pts[(i + n - 1) % n];
      final (bx, bz) = pts[(i + 1) % n];
      final l = math.max(1e-9, math.sqrt(_sq(bx - ax) + _sq(bz - az)));
      edge.add((
        x: pts[i].$1,
        z: pts[i].$2,
        nx: (bz - az) / l,
        nz: -(bx - ax) / l,
        s: around * i / n,
      ));
    }
    final a = arena;
    for (var g = 0; g < a.gates; g++) {
      final deg = a.turn + a.gateTurn + 360 * g / a.gates;
      final w = deg * math.pi / 180;
      final e = _toward(math.cos(w), math.sin(w));
      final out = a.bankWidth + a.crest + 1;
      final land = _soil(e.x + e.nx * out, e.z + e.nz * out);
      gates.add(
        ArenaGateway(
          e,
          a.gateWidth,
          math.max(
            out + _fall(e.x + e.nx * out, e.z + e.nz * out),
            (a.level - land).abs() * 5,
          ),
        ),
      );
    }
    for (var k = 0; k < a.drops; k++) {
      final w = (a.turn + a.dropTurn + 360 * k / a.drops) * math.pi / 180;
      drops.add(_toward(math.cos(w), math.sin(w)));
    }
    var x0 = double.infinity, z0 = double.infinity;
    var x1 = -double.infinity, z1 = -double.infinity;
    for (final e in edge) {
      x0 = math.min(x0, e.x);
      z0 = math.min(z0, e.z);
      x1 = math.max(x1, e.x);
      z1 = math.max(z1, e.z);
    }
    _box = (x0, z0, x1, z1);
  }

  final RoomArena arena;

  /// Its middle.
  double cx, cz;

  /// Its floor's edge, a point every metre or so round it, and its
  /// length.
  final edge = <ArenaEdge>[];
  late final double around;
  final gates = <ArenaGateway>[];

  /// Where its rim is open to drop in (or drive out) over.
  final drops = <ArenaEdge>[];
  final double Function(double x, double z) _soil;
  late final (double, double, double, double) _box;

  static double _sq(double v) => v * v;
  static double _smooth(double t) {
    final k = t.clamp(0.0, 1.0);
    return k * k * (3 - 2 * k);
  }

  /// The land as sculpted, no arena in it.
  static double Function(double, double) _soilOf(RoomDesign d) {
    final t = d.sculpted;
    if (t == null) return (_, _) => 0;
    return (x, z) => t.heightAtPoint(
      (x + d.widthM / 2) / d.widthM * (t.nx - 1),
      (z + d.depthM / 2) / d.depthM * (t.nz - 1),
    );
  }

  List<(double, double)> _outline(RoomDesign d) {
    final a = arena.width / 2, b = arena.length / 2;
    if (arena.outline == ArenaOutline.drawn && arena.points.length >= 3) {
      var p = [
        for (final (x, z) in arena.points)
          (
            (x + 0.5) * RoomDesign.cell - d.widthM / 2,
            (z + 0.5) * RoomDesign.cell - d.depthM / 2,
          ),
      ];
      // (Its corners cut off again and again: rounded.)
      for (var k = 0; k < 3; k++) {
        p = [
          for (var i = 0; i < p.length; i++) ...[
            () {
              final (ax, az) = p[i];
              final (bx, bz) = p[(i + 1) % p.length];
              return (ax * 0.75 + bx * 0.25, az * 0.75 + bz * 0.25);
            }(),
            () {
              final (ax, az) = p[i];
              final (bx, bz) = p[(i + 1) % p.length];
              return (ax * 0.25 + bx * 0.75, az * 0.25 + bz * 0.75);
            }(),
          ],
        ];
      }
      return p;
    }
    // A box with round corners of [r].
    List<(double, double)> rounded(double r) => [
      for (final (sx, sz, from) in const [
        (1.0, 1.0, 0.0),
        (-1.0, 1.0, 90.0),
        (-1.0, -1.0, 180.0),
        (1.0, -1.0, 270.0),
      ])
        for (var k = 0; k <= 12; k++)
          () {
            final w = (from + 90 * k / 12) * math.pi / 180;
            return (
              sx * (a - r) + r * math.cos(w),
              sz * (b - r) + r * math.sin(w),
            );
          }(),
    ];
    List<(double, double)> polar((double, double) Function(double t) f) => [
      for (var k = 0; k < 240; k++) f(k / 240 * 2 * math.pi),
    ];
    final least = math.min(a, b);
    final local = switch (arena.outline) {
      ArenaOutline.oval ||
      ArenaOutline.drawn => polar((t) => (a * math.cos(t), b * math.sin(t))),
      ArenaOutline.stadium => rounded(least),
      ArenaOutline.box => rounded(least * 0.4),
      ArenaOutline.octagon => [
        for (final (x, z) in const [
          (1.0, 0.0),
          (0.0, 1.0),
          (-1.0, 0.0),
          (0.0, -1.0),
        ]) ...[
          (
            x != 0 ? x * a : z * (a - least * 0.586),
            z != 0 ? z * b : -x * (b - least * 0.586),
          ),
          (
            x != 0 ? x * a : -z * (a - least * 0.586),
            z != 0 ? z * b : x * (b - least * 0.586),
          ),
        ],
      ],
      ArenaOutline.kidney => polar(
        (t) => (
          a * math.cos(t),
          b * (0.8 * math.sin(t) + 0.4 * math.cos(2 * t) + 0.285) / 0.915,
        ),
      ),
      ArenaOutline.peanut => polar((t) {
        final c = math.cos(t);
        return (a * c, b * math.sin(t) * (0.35 + 1.1 * c * c) / 0.643);
      }),
    };
    final w = arena.turn * math.pi / 180;
    final cs = math.cos(w), sn = math.sin(w);
    return [
      for (final (x, z) in local) (cx + x * cs - z * sn, cz + x * sn + z * cs),
    ];
  }

  /// The edge's point farthest the way ([ux], [uz]) from its middle.
  ArenaEdge _toward(double ux, double uz) {
    var best = edge.first, most = -double.infinity;
    for (final e in edge) {
      final dx = e.x - cx, dz = e.z - cz;
      // (The one most nearly straight that way.)
      final l = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
      final v = (dx * ux + dz * uz) / l;
      if (v > most) {
        most = v;
        best = e;
      }
    }
    return best;
  }

  /// The edge [s] metres round it.
  ArenaEdge edgeAt(double s) {
    final n = edge.length;
    final f = (s / around * n) % n;
    final i = f.floor() % n, t = f - f.floor();
    final a = edge[i], b = edge[(i + 1) % n];
    final nx = a.nx + (b.nx - a.nx) * t, nz = a.nz + (b.nz - a.nz) * t;
    final l = math.max(1e-9, math.sqrt(nx * nx + nz * nz));
    return (
      x: a.x + (b.x - a.x) * t,
      z: a.z + (b.z - a.z) * t,
      nx: nx / l,
      nz: nz / l,
      s: (s % around + around) % around,
    );
  }

  /// How far ([x], [z]) is outside the floor's edge (below 0: on the
  /// floor).
  double outside(double x, double z) {
    var best = double.infinity;
    var inside = false;
    for (var i = 0; i < edge.length; i++) {
      final a = edge[i], b = edge[(i + 1) % edge.length];
      final dx = b.x - a.x, dz = b.z - a.z;
      final l2 = dx * dx + dz * dz;
      final t = l2 == 0
          ? 0.0
          : (((x - a.x) * dx + (z - a.z) * dz) / l2).clamp(0.0, 1.0);
      final d2 = _sq(x - a.x - dx * t) + _sq(z - a.z - dz * t);
      if (d2 < best) best = d2;
      if ((a.z > z) != (b.z > z) && x < a.x + (z - a.z) / dz * dx) {
        inside = !inside;
      }
    }
    final o = math.sqrt(best);
    return inside ? -o : o;
  }

  /// Whether ([x], [z]) is on it or within [round] metres of its floor (each
  /// way).
  bool near(double x, double z, double round) {
    final (x0, z0, x1, z1) = _box;
    return x > x0 - round && x < x1 + round && z > z0 - round && z < z1 + round;
  }

  /// The top of its bank.
  double get top => arena.level + arena.bank;

  /// How far out the ground takes to come from the crest to the land.
  double _fall(double x, double z) => _fallTo(_soil(x, z), top);
  static double _fallTo(double soil, double top) =>
      ((top - soil).abs() * 1.5).clamp(1.5, 90.0);

  /// How far out its longest way in reaches.
  late final double _reach = gates.fold(0, (m, g) => math.max(m, g.reach));

  /// How wide the slope is either side of where the rim comes down.
  double get dropSlope => 1 + arena.bank * arena.dropLow * 3;

  /// How far down the rim is at ([x], [z]) (0..1).
  double _lowAt(double x, double z) {
    if (arena.dropLow == 0) return 0;
    var most = 0.0;
    for (final e in drops) {
      final u = (x - e.x) * e.nx + (z - e.z) * e.nz;
      final v = ((x - e.x) * -e.nz + (z - e.z) * e.nx).abs();
      if (u < -2) continue;
      final k = 1 - _smooth((v - arena.dropWidth / 2) / dropSlope);
      most = math.max(most, k * arena.dropLow);
    }
    return most;
  }

  /// How much of the rim's road is at ([x], [z]) (0..1).
  double rimAt(double x, double z) {
    if (arena.rim.isEmpty) return 0;
    final (x0, z0, x1, z1) = _box;
    if (x < x0 - rim || x > x1 + rim || z < z0 - rim || z > z1 + rim) return 0;
    final o = outside(x, z);
    return _smooth(o - arena.bankWidth + 0.5) * _smooth(rim - o + 0.5);
  }

  /// How steep the bank is at its top (degrees).
  double get steepest =>
      math.atan2(2 * arena.bank, arena.bankWidth) * 180 / math.pi;

  /// How far past its floor's edge it reaches: its bank and its crest.
  double get rim => arena.bankWidth + arena.crest;

  /// Where its wall stands, out from the floor's edge.
  double get wallOut {
    final half = arena.wall.thickness / 2;
    return arena.wallAtFoot
        ? half + 0.1
        : math.min(arena.bankWidth + half + 0.15, rim - half * 0.5);
  }

  /// The middle's own height over the floor at ([x], [z]).
  double middleAt(double x, double z) {
    final a = arena;
    final dx = x - cx, dz = z - cz;
    final r = a.middleSize / 2;
    final e = math.sqrt(dx * dx + dz * dz) / r;
    switch (a.middle) {
      case ArenaMiddle.none:
        return 0;
      case ArenaMiddle.mound:
        return a.middleHeight * _smooth(1 - e);
      case ArenaMiddle.crater:
        // (A low lip round it.)
        final lip = 0.25 * a.middleHeight * _smooth(1 - (e - 1).abs() / 0.3);
        return lip - a.middleHeight * _smooth(1.15 - e);
      case ArenaMiddle.table:
        return a.middleHeight * ((1 - e) / 0.55).clamp(0.0, 1.0);
      case ArenaMiddle.ridge:
        // (Along the arena's own back to front, jumped across it.)
        final w = a.turn * math.pi / 180;
        final u = (dx * math.cos(w) + dz * math.sin(w)).abs() / (r * 0.6);
        final v = (dz * math.cos(w) - dx * math.sin(w)).abs() / r;
        return a.middleHeight *
            ((1 - u) / 0.8).clamp(0.0, 1.0) *
            ((1.25 - v) / 0.35).clamp(0.0, 1.0);
    }
  }

  /// The floor's bumps at ([x], [z]): low and wide.
  double _bump(double x, double z) =>
      arena.bumps *
      (math.sin(x * 0.61 + z * 0.23) * 0.5 +
          math.sin(z * 0.73 - x * 0.31 + 1.7) * 0.5);

  /// The ground at ([x], [z]) with the arena in it ([soil]: without), and
  /// how much of it is floor and bank ground (0..1 each); null where it
  /// reaches no more.
  ({double y, double floor, double side})? groundAt(
    double x,
    double z,
    double soil,
  ) {
    final a = arena;
    final (x0, z0, x1, z1) = _box;
    final far = math.max(rim + _fallTo(soil, this.top), _reach + 2);
    if (x < x0 - far || x > x1 + far || z < z0 - far || z > z1 + far) {
      return null;
    }
    final o = outside(x, z);
    // (The rim comes down where it is open.)
    final low = _lowAt(x, z);
    final bank = a.bank * (1 - low), top = a.level + bank;
    final fall = _fallTo(soil, top);
    double y, floor, side;
    if (o <= 0) {
      final m = middleAt(x, z);
      y = a.level + _bump(x, z) * _smooth(-o / 3) + m;
      floor = 1;
      // (A dirt mound in the banks' ground where it stands up.)
      side = 0;
      if (a.middle != ArenaMiddle.none) {
        side = _smooth(m.abs() / (a.middleHeight * 0.4));
        floor = 1 - side;
      }
    } else {
      final t = o / a.bankWidth;
      if (o <= rim) {
        y = a.level + (t < 1 ? bank * t * t : bank);
      } else {
        y = top + (soil - top) * _smooth((o - rim) / fall);
      }
      side = _smooth(o);
      floor = 1 - side;
      if (o > rim) {
        side = 1 - _smooth((o - rim) / (fall * 0.8));
        floor = 0;
      }
    }
    var here = o <= rim + fall;
    for (final g in gates) {
      final e = g.edge;
      final u = (x - e.x) * e.nx + (z - e.z) * e.nz;
      final v = ((x - e.x) * -e.nz + (z - e.z) * e.nx).abs();
      if (u < 0 || u > g.reach + 2 || v > g.width / 2 + gateSlope) continue;
      final k = 1 - _smooth((v - g.width / 2) / gateSlope);
      if (k <= 0) continue;
      // (Down its way in: straight from the floor to the land.)
      final way = a.level + (soil - a.level) * (u / g.reach).clamp(0.0, 1.0);
      y += (way - y) * k;
      final worn = k * (1 - _smooth((u - g.reach) / 2));
      side *= 1 - worn;
      floor += (1 - floor) * worn;
      here = true;
    }
    return here ? (y: y, floor: floor, side: side) : null;
  }

  /// How wide the slope is either side of a gate's way in (long enough to
  /// drive over where a road runs round the rim).
  double get gateSlope =>
      arena.rim.isEmpty ? 1.6 : math.max(1.6, arena.bank * 3.5);

  /// How much of its patches' ground lies at ([x], [z]) of its floor
  /// (0..1): wandering pools of it.
  double patchAt(double x, double z) {
    // (On a big floor bigger pools, unevenly spread and none alike: small
    // ones over and over would show as a pattern.)
    final (x0, z0, x1, z1) = _box;
    final big = (math.min(x1 - x0, z1 - z0) / 70 - 1).clamp(0.0, 3.0);
    var more = 0.0;
    if (big > 0) {
      final wx = x + big * 9 * math.sin(z * 0.047 + 1.3 * math.sin(x * 0.029));
      final wz = z + big * 9 * math.sin(x * 0.053 + 1.7 * math.sin(z * 0.023));
      more = big * 0.9 * math.sin(wx * 0.037 + 0.8) * math.sin(wz * 0.043 + 2);
      x = wx / (1 + big * 0.7);
      z = wz / (1 + big * 0.7);
    }
    final v =
        more +
        math.sin(x * 0.19 + math.sin(z * 0.13) * 1.6) +
        math.sin(z * 0.23 + math.sin(x * 0.17 + 2) * 1.4) +
        0.5 * math.sin((x + z) * 0.41);
    return _smooth((v - 0.35) / 0.7);
  }

  /// Its wall's pieces: each one's middle, the way along it (a unit) and
  /// its length, in runs between the gates.
  late final List<List<ArenaPiece>> wallRuns = _wallRuns();

  List<List<ArenaPiece>> _wallRuns() {
    final w = arena.wall;
    if (w == ArenaWall.none) return const [];
    // (The line it stands on, a point every metre or so.)
    final out = wallOut;
    // (On a bank it ends where the gate's side slope begins.)
    final beside = arena.wallAtFoot || arena.bank < 0.4 ? 0.35 : gateSlope;
    // (Open where a gate's way in is: by where the points are, so a wall
    // farther out than the edge leaves the same gap.)
    bool open(double x, double z) =>
        gates.any((g) {
          final e = g.edge;
          final u = (x - e.x) * e.nx + (z - e.z) * e.nz;
          final v = ((x - e.x) * -e.nz + (z - e.z) * e.nx).abs();
          return u > -2 && u < g.reach && v < g.width / 2 + beside;
        }) ||
        drops.any((e) {
          final u = (x - e.x) * e.nx + (z - e.z) * e.nz;
          final v = ((x - e.x) * -e.nz + (z - e.z) * e.nx).abs();
          final side = arena.dropLow > 0 && !arena.wallAtFoot
              ? dropSlope
              : 0.35;
          return u > -2 && v < arena.dropWidth / 2 + side;
        });
    const step = 0.1;
    final n = (around / step).floor();
    final pts = [
      for (var i = 0; i < n; i++)
        () {
          final e = edgeAt(around * i / n);
          return (e.x + e.nx * out, e.z + e.nz * out);
        }(),
    ];
    final shut = [for (final (x, z) in pts) !open(x, z)];
    final from = shut.indexOf(false);
    final runs = <List<(double, double)>>[];
    if (from < 0) {
      runs.add([...pts, pts.first]);
    } else {
      List<(double, double)>? run;
      for (var k = 0; k <= n; k++) {
        final i = (from + k) % n;
        if (shut[i] && k < n) {
          (run ??= []).add(pts[i]);
        } else if (run != null) {
          runs.add(run);
          run = null;
        }
      }
    }
    final all = <List<ArenaPiece>>[];
    for (final run in runs) {
      final at = <double>[0];
      for (var i = 1; i < run.length; i++) {
        at.add(
          at.last +
              math.sqrt(
                _sq(run[i].$1 - run[i - 1].$1) + _sq(run[i].$2 - run[i - 1].$2),
              ),
        );
      }
      final count = (at.last / w.length + 0.02).floor();
      if (count < 1) continue;
      final each = at.last / count;
      (double, double) point(double s) {
        var i = 0;
        while (i + 2 < at.length && at[i + 1] < s) {
          i++;
        }
        final t = ((s - at[i]) / math.max(1e-9, at[i + 1] - at[i])).clamp(
          0.0,
          1.0,
        );
        final (ax, az) = run[i];
        final (bx, bz) = run[i + 1];
        return (ax + (bx - ax) * t, az + (bz - az) * t);
      }

      all.add([
        for (var k = 0; k < count; k++)
          () {
            final a = point(each * k), b = point(each * (k + 1));
            final dx = b.$1 - a.$1, dz = b.$2 - a.$2;
            final l = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
            return ArenaPiece(
              (a.$1 + b.$1) / 2,
              (a.$2 + b.$2) / 2,
              dx / l,
              dz / l,
              l,
            );
          }(),
      ]);
    }
    return all;
  }
}

/// A piece of an arena's wall: its middle, the way along it and how long
/// it is given.
class ArenaPiece {
  const ArenaPiece(this.x, this.z, this.dx, this.dz, this.length);
  final double x, z, dx, dz, length;
}

final _shapes = Expando<List<ArenaShape>>();

/// [d]'s arenas laid out (only outdoors, on a terrain; made once a
/// design).
List<ArenaShape> arenaShapesOf(RoomDesign d) => _shapes[d.land] ??= [
  if (d.outdoor && d.sculpted != null)
    for (final a in d.arenas) ArenaShape(d, a),
];

/// The most grounds a terrain with its arenas in it has painted over its
/// base (a digit each in the skid marks' grid).
const _mostGrounds = 9;

final _terrains = Expando<RoomTerrain>();
(RoomTerrain, List<RoomArena>, double, double, String, RoomTerrain)? _last;

/// [d]'s terrain with its arenas worked into it: their heights, and their
/// grounds painted. (The sculpted one, [RoomDesign.sculpted], stays as it
/// is.)
RoomTerrain? arenaTerrain(RoomDesign d) {
  final t = d.sculpted;
  if (t == null || !d.outdoor || d.arenas.isEmpty) return t;
  if (_terrains[d.land] case final made?) return made;
  // (A copy with other things on the same land: the same terrain.)
  if (_last case (final a, final b, final w, final l, final f, final made)
      when identical(a, t) &&
          identical(b, d.arenas) &&
          w == d.widthM &&
          l == d.depthM &&
          f == d.floor) {
    return _terrains[d.land] = made;
  }
  final made = _worked(d, t);
  _last = (t, d.arenas, d.widthM, d.depthM, d.floor, made);
  return _terrains[d.land] = made;
}

RoomTerrain _worked(RoomDesign d, RoomTerrain t) {
  final nx = t.nx, nz = t.nz, n = nx * nz;
  final heights = Float32List.fromList(t.heights);
  final grounds = [...t.grounds];
  final weights = [
    for (var g = 0; g < t.grounds.length; g++)
      Uint8List.fromList(t.paint.sublist(g * n, (g + 1) * n)),
  ];
  // (Which layer a ground is: -1 the base.)
  int layer(String id) {
    if (id == d.floor) return -1;
    final had = grounds.indexOf(id);
    if (had >= 0) return had;
    if (grounds.length >= _mostGrounds) return -1;
    grounds.add(id);
    weights.add(Uint8List(n));
    return grounds.length - 1;
  }

  void paint(int p, int into, double k) {
    if (k <= 0) return;
    for (var g = 0; g < weights.length; g++) {
      if (g != into) weights[g][p] = (weights[g][p] * (1 - k)).round();
    }
    if (into >= 0) {
      weights[into][p] = (weights[into][p] + (255 - weights[into][p]) * k)
          .round();
      // (Never more than whole.)
      var sum = 0;
      for (final w in weights) {
        sum += w[p];
      }
      if (sum > 255) weights[into][p] -= sum - 255;
    }
  }

  for (final s in arenaShapesOf(d)) {
    final a = s.arena;
    final floor = layer(a.floor), side = layer(a.side);
    final patch = a.patches.isEmpty ? null : layer(a.patches);
    final road = a.rim.isEmpty ? null : layer(a.rim);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        final p = j * nx + i;
        final x = i * d.widthM / (nx - 1) - d.widthM / 2;
        final z = j * d.depthM / (nz - 1) - d.depthM / 2;
        final g = s.groundAt(x, z, heights[p]);
        if (g == null) continue;
        heights[p] = g.y.clamp(t.lowest, t.highest).toDouble();
        final all = (g.floor + g.side).clamp(0.0, 1.0);
        paint(p, side, all);
        if (all > 0) paint(p, floor, g.floor / all);
        if (patch != null) paint(p, patch, g.floor * s.patchAt(x, z));
        if (road != null) paint(p, road, s.rimAt(x, z));
      }
    }
  }
  return RoomTerrain(
    nx: nx,
    nz: nz,
    heights: heights,
    grounds: grounds,
    paint: Uint8List.fromList([for (final w in weights) ...w]),
  );
}

/// Why [a] does not sit well in [d] (null: it does).
String? arenaProblem(RoomDesign d, RoomArena a) {
  if (d.terrain == null) return 'An arena needs a terrain.';
  final s = ArenaShape(d, a);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  for (final e in s.edge) {
    final x = e.x + e.nx * s.rim, z = e.z + e.nz * s.rim;
    if (x.abs() > hw || z.abs() > hd) {
      return 'Its bank runs past the edge of the area: make it smaller, '
          'move it, or make the area bigger.';
    }
  }
  return null;
}
