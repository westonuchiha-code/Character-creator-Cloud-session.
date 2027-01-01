/// Moving platforms: a placed object of any size that carries its own
/// numbers ([PlacedObject.platform]), what it is made of and how it
/// moves (platform_motion.dart). Its type ([platformObjectType]) is made
/// from them, so everything that places, turns, links and builds objects
/// does the same with a platform.
///
/// platform_fit.dart keeps its way out of the walls and writes what a
/// game reads.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import 'catalogue.dart';
import 'dungeon_workings.dart' show platformShape;
import 'platform_motion.dart';

/// What a platform is made of (each in the four dungeon finishes).
enum PlatformMade {
  stone('Stone slab', 0.22),
  boards('Wooden boards', 0.18),
  grid('Metal grid', 0.14),
  magic('Floating magic', 0.2);

  const PlatformMade(this.label, this.thick);
  final String label;

  /// How thick it is at its thinnest (metres).
  final double thick;
}

/// The start of every platform's type id.
const platformTypePrefix = 'platform-';

/// Whether [type] is a moving platform's.
bool isPlatformType(String type) => type.startsWith(platformTypePrefix);

double _cm(double v) => (v * 100).round() / 100;

/// A platform's own numbers: what it is made of, its size (cells of half
/// a metre across and along, 1 to 8 m; its thickness), how high its top
/// is over what it stands over, and how it moves.
class RoomPlatform {
  const RoomPlatform({
    this.made = PlatformMade.stone,
    this.width = 4,
    this.depth = 4,
    this.thick = 0,
    this.top = 1,
    this.motion = const PlatformMotion(),
    this.throughWalls = false,
    this.ceiling = false,
    this.round = false,
  });

  /// A new one that moves as [kind], at a height that suits it.
  factory RoomPlatform.of(PlatformMade made, [PlatformKind? kind]) =>
      const RoomPlatform().copyWith(made: made).moving(kind ?? .glide);

  final PlatformMade made;
  final int width, depth;

  /// Round, not square: as wide each way ([width]).
  final bool round;

  /// Metres (the least its [made] can be: [PlatformMade.thick]).
  final double thick;

  /// Its top where it rests, metres over the floor: at least [thick], so
  /// it stands clear of it; down to 0 (level with the floor) and under it
  /// where all of it is over a pit ([platformIn]).
  final double top;
  final PlatformMotion motion;

  /// Whether its way may go through walls, floors and things (else it
  /// stops short of them).
  final bool throughWalls;

  /// swing, drop: hung from the ceiling (else from a frame of its own).
  /// [platformIn] says: its chains reach the ceiling or they do not.
  final bool ceiling;

  /// Cells a side: 1 m to 8 m (a hung one 1.5 m along at least: its
  /// frame's posts stand inside its footprint).
  static const minCells = 2, maxCells = 16, minHung = 3;

  /// [minTop]: as far down as the deepest pit goes.
  static const maxThick = 3.0, minTop = -20.0, maxTop = 40.0;

  /// How far over a hung bridge its chains are made fast.
  static const dropChain = 0.5;

  /// Whether it hangs on chains.
  bool get hung =>
      motion.kind == PlatformKind.swing || motion.kind == PlatformKind.drop;

  /// How high its chains are made fast (metres over the floor).
  double get pivot => motion.kind == PlatformKind.swing
      ? top + motion.hang
      : top + motion.rise + dropChain;

  RoomPlatform copyWith({
    PlatformMade? made,
    int? width,
    int? depth,
    double? thick,
    double? top,
    PlatformMotion? motion,
    bool? throughWalls,
    bool? ceiling,
    bool? round,
  }) => RoomPlatform(
    made: made ?? this.made,
    width: width ?? this.width,
    depth: depth ?? this.depth,
    thick: thick ?? this.thick,
    top: top ?? this.top,
    motion: motion ?? this.motion,
    throughWalls: throughWalls ?? this.throughWalls,
    ceiling: ceiling ?? this.ceiling,
    round: round ?? this.round,
  );

  /// It moving as [kind] instead, that kind's own numbers and a height
  /// that suits it.
  RoomPlatform moving(PlatformKind kind) => copyWith(
    motion: PlatformMotion.of(kind),
    thick: kind == PlatformKind.crush ? 0.8 : 0,
    top: switch (kind) {
      PlatformKind.spring => 0.3,
      PlatformKind.drop => 0.4,
      PlatformKind.sink || PlatformKind.crumble => 1.5,
      // (Up under the ceiling: brought down to it where it is lower.)
      PlatformKind.crush => 4,
      _ => 1,
    },
  ).tidied();

  /// Every number in its range.
  RoomPlatform tidied() {
    final m = motion.tidied();
    final t = _cm(thick.clamp(made.thick, maxThick));
    final least = hung ? minHung : minCells;
    final w = width.clamp(round ? least : minCells, maxCells);
    return copyWith(
      width: w,
      depth: round ? w : depth.clamp(least, maxCells),
      thick: t,
      top: _cm(top.clamp(minTop, maxTop)),
      motion: m.copyWith(hang: _cm(m.hang), rise: _cm(m.rise)),
    );
  }

  /// Its solid box's size (a round one's: the box round it): across, thick, along (metres). A little under
  /// its cells, so two side by side do not touch; one hung in a frame
  /// leaves room for the posts.
  (double, double, double) get size {
    const gap = 0.02;
    final z = depth * 0.5 - (hung && !ceiling ? 0.36 : gap);
    return (round ? z : width * 0.5 - gap, thick, z);
  }

  /// The type id that says its shape: what it is made of, its cells, its
  /// top and thickness (cm), and a hung one's chains (how far up a bridge
  /// hangs, where they are made fast, `c` the ceiling or `f` a frame):
  /// `platform-stone-4x4-100t22`, `platform-grid-4x4-100t14-s0-300c`; under
  /// the floor, `m` before the number: `platform-stone-4x4-m80t22`.
  String get typeId {
    String cm(double v) {
      final n = (v * 100).round();
      return n < 0 ? 'm${-n}' : '$n';
    }

    final up = motion.kind == PlatformKind.drop ? cm(motion.rise) : '0';
    return '$platformTypePrefix${made.name}-${width}x$depth-${cm(top)}'
        't${cm(thick)}${round ? 'r' : ''}'
        '${hung ? '-${motion.kind == PlatformKind.drop ? 'd' : 's'}$up'
                  '-${cm(pivot)}${ceiling ? 'c' : 'f'}' : ''}';
  }

  Map<String, Object?> toJson() => {
    'made': made.name,
    'width': width,
    'depth': depth,
    if (round) 'round': true,
    'thick': thick,
    'top': top,
    if (throughWalls) 'throughWalls': true,
    if (ceiling) 'ceiling': true,
    'motion': motion.toJson(),
  };

  /// Reads one back (null: not one).
  static RoomPlatform? fromJson(Object? j) {
    if (j is! Map) return null;
    final motion = PlatformMotion.fromJson(j['motion']);
    if (motion == null) return null;
    double n(Object? v, double or) =>
        v is num && v.isFinite ? v.toDouble() : or;
    return RoomPlatform(
      made: PlatformMade.values.firstWhere(
        (m) => m.name == j['made'],
        orElse: () => PlatformMade.stone,
      ),
      width: n(j['width'], 4).toInt(),
      depth: n(j['depth'], 4).toInt(),
      thick: n(j['thick'], 0),
      top: n(j['top'], 1),
      motion: motion,
      throughWalls: j['throughWalls'] == true,
      ceiling: j['ceiling'] == true,
      round: j['round'] == true,
    ).tidied();
  }

  @override
  bool operator ==(Object other) =>
      other is RoomPlatform &&
      other.made == made &&
      other.width == width &&
      other.depth == depth &&
      other.thick == thick &&
      other.top == top &&
      other.motion == motion &&
      other.throughWalls == throughWalls &&
      other.ceiling == ceiling &&
      other.round == round;

  @override
  int get hashCode =>
      Object.hash(made, width, depth, thick, top, motion, throughWalls, round);
}

/// How a platform's shape is built (dungeon_workings.dart's
/// [platformShape]): metres, its top at [top].
class PlatformBuild {
  const PlatformBuild({
    required this.made,
    required this.width,
    required this.depth,
    required this.top,
    required this.thick,
    this.hung = false,
    this.swings = false,
    this.up = 0,
    this.pivot = 0,
    this.ceiling = false,
    this.room = 0,
    this.round = false,
  });
  final PlatformMade made;
  final double width, depth, top, thick, up, pivot;
  final bool hung, swings, ceiling, round;

  /// Its footprint's depth, posts and all.
  final double room;

  /// How far either side of its middle its chains hang.
  double get chainAt => depth / 2 - 0.08;
}

final _types = <String, RoomObjectType>{};

/// Why one hung in a frame cannot be over a pit.
const platformFramePit = 'Its frame needs a floor: there is a pit there';

/// Whether the platform of type [id] may be over a pit: any but one hung
/// in a frame, whose posts need a floor.
bool platformOverPit(String id) => isPlatformType(id) && !id.endsWith('f');

/// The object type a platform's id stands for (null: not one's).
RoomObjectType? platformObjectType(String id) {
  if (!isPlatformType(id)) return null;
  if (_types[id] case final t?) return t;
  final m = RegExp(
    r'^platform-([a-z]+)-(\d+)x(\d+)-(m?\d+)t(\d+)(r)?(?:-([sd])(\d+)-(m?\d+)([cf]))?$',
  ).firstMatch(id);
  if (m == null) return null;
  final made = PlatformMade.values.where((v) => v.name == m[1]).firstOrNull;
  int n(int i) => int.parse(m[i]!.replaceFirst('m', '-'));
  final w = n(2), d = n(3);
  if (made == null ||
      math.min(w, d) < RoomPlatform.minCells ||
      math.max(w, d) > RoomPlatform.maxCells ||
      n(5) < 1 ||
      n(4) < RoomPlatform.minTop * 100 ||
      n(4) > RoomPlatform.maxTop * 100) {
    return null;
  }
  final round = m[6] != null, hung = m[7] != null, ceiling = m[10] == 'c';
  final z = d * 0.5 - (hung && !ceiling ? 0.36 : 0.02);
  final b = PlatformBuild(
    made: made,
    width: round ? z : w * 0.5 - 0.02,
    depth: z,
    top: n(4) / 100,
    thick: n(5) / 100,
    hung: hung,
    swings: m[7] == 's',
    up: hung ? n(8) / 100 : 0,
    pivot: hung ? n(9) / 100 : 0,
    ceiling: ceiling,
    room: d * 0.5,
    round: round,
  );
  // (A bridge starts hung up; everything else works from the start.)
  final bridge = m[7] == 'd';
  return _types[id] = RoomObjectType(
    id,
    'Platform',
    'Platforms',
    w,
    d,
    // (Nothing of one level with the floor or lower stands over it.)
    math.max(0, hung ? b.pivot + (ceiling ? 0 : 0.08) : b.top),
    (k) {
      platformShape(k, b);
      k.movable(
        'platform',
        Movable(Vector3(0, b.top, 0), info: const {'carries': true}),
      );
      if (b.swings) {
        for (final (i, s) in const [(0, -1.0), (1, 1.0)]) {
          k.movable(
            'chain$i',
            Movable(
              Vector3(0, b.pivot, s * b.chainAt),
              axis: Vector3(0, 0, 1),
              info: const {'swings': true},
            ),
          );
        }
      }
    },
    tags: RoomTags(
      swap: 'Ruin finish',
      looks: const ['Sewer finish', 'Factory finish'],
      stateList: bridge ? const ['off', 'on'] : const ['on', 'off'],
    ),
  );
}
