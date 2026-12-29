/// Hard-edged ground on a terrain, beside its smooth hills: flat raised
/// levels (a plaza, a platform) and straight planar ramps between
/// heights, each edged with a standing wall or a straight sloped bank
/// that meets the land in a sharp crease.
///
/// A landform is a rectangle of cells ([RoomLandform.x], [z], [width],
/// [depth]) and a top: a level is flat at [RoomLandform.height]; a ramp
/// rises in a straight plane from [RoomLandform.low] at one end to
/// [RoomLandform.height] at the other ([RoomLandform.rise]: the side it
/// rises toward). Heights are over the area's zero, not over the land,
/// so a level is flat however the land under it runs. Round the top,
/// its [RoomLandform.edge]: a wall straight down to whatever is lower
/// next to it, or a bank sloping down at [RoomLandform.angle] (its
/// corners hipped) until it meets the land. The ground is the highest of
/// the land and the landforms ([landformHeight]); what is lower is
/// under it. Streets, paths and objects lie on that ground, so a street
/// can run up a ramp. landform_build.dart builds them.
library;

import 'dart:math' as math;

import 'design.dart';
import 'near_grid.dart';
import 'read.dart';

/// A landform's shape: flat, or a straight slope.
enum LandformKind {
  level('Level'),
  ramp('Ramp');

  const LandformKind(this.label);
  final String label;
}

/// How a landform's top meets the lower ground round it.
enum LandEdge {
  wall('Wall'),
  bank('Bank');

  const LandEdge(this.label);
  final String label;
}

/// The side a ramp rises toward (back: -z, left: -x).
enum RampRise {
  back('To the back'),
  front('To the front'),
  left('To the left'),
  right('To the right');

  const RampRise(this.label);
  final String label;
}

/// At most this many landforms in an area.
const maxLandforms = 16;

/// A level or a ramp: see the library comment.
class RoomLandform {
  const RoomLandform({
    required this.id,
    required this.x,
    required this.z,
    this.kind = LandformKind.level,
    this.width = 12,
    this.depth = 12,
    this.height = 1.5,
    this.low = 0,
    this.rise = RampRise.back,
    this.edge = LandEdge.wall,
    this.angle = 40,
    this.top = 'phPavement',
    this.side = 'phConcrete',
    this.trim = true,
    this.cap = defaultCoping,
  });

  final String id;
  final LandformKind kind;

  /// The rectangle: its back left cell and its size in cells.
  final int x, z, width, depth;

  /// The top's height (a ramp's high end) and a ramp's low end (metres
  /// over the area's zero).
  final double height, low;
  final RampRise rise;
  final LandEdge edge;

  /// A bank's slope (degrees from flat).
  final double angle;

  /// The top's ground and the edge's (wall or bank) ground (finish ids).
  final String top, side;

  /// A wall's trim: a coping along its top (a strip standing a little
  /// proud, in [cap]'s colour) and faint panel joints down its face.
  /// Off: a plain wall.
  final bool trim;

  /// The coping's colour.
  final int cap;

  /// The coping's colour unless one is chosen: pale precast stone.
  static const defaultCoping = 0xFFE2D8C4;

  /// The coping strip: how wide over the top, how far proud of it and
  /// how far it overhangs the wall's face (metres).
  static const copingWidth = 0.3, copingRise = 0.06, copingOverhang = 0.04;

  static const minSize = 2, maxSize = 160;
  static const maxHeight = 12.0, minAngle = 15.0, maxAngle = 75.0;

  RoomLandform copyWith({
    String? id,
    LandformKind? kind,
    int? x,
    int? z,
    int? width,
    int? depth,
    double? height,
    double? low,
    RampRise? rise,
    LandEdge? edge,
    double? angle,
    String? top,
    String? side,
    bool? trim,
    int? cap,
  }) => RoomLandform(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    x: x ?? this.x,
    z: z ?? this.z,
    width: width ?? this.width,
    depth: depth ?? this.depth,
    height: height ?? this.height,
    low: low ?? this.low,
    rise: rise ?? this.rise,
    edge: edge ?? this.edge,
    angle: angle ?? this.angle,
    top: top ?? this.top,
    side: side ?? this.side,
    trim: trim ?? this.trim,
    cap: cap ?? this.cap,
  );

  /// Kept within its limits and inside [d]'s grid.
  RoomLandform fittedTo(RoomDesign d) {
    final w = width.clamp(minSize, math.max(minSize, d.width)).toInt();
    final dp = depth.clamp(minSize, math.max(minSize, d.depth)).toInt();
    return copyWith(
      width: w,
      depth: dp,
      x: x.clamp(0, math.max(0, d.width - w)).toInt(),
      z: z.clamp(0, math.max(0, d.depth - dp)).toInt(),
      height: (height.clamp(0.0, maxHeight) * 100).round() / 100,
      low: (low.clamp(0.0, maxHeight) * 100).round() / 100,
      angle: angle.clamp(minAngle, maxAngle).roundToDouble(),
      cap: 0xFF000000 | cap,
    );
  }

  /// The ramp's slope (degrees from flat; a level's: 0).
  double get slopeDegrees {
    if (kind == LandformKind.level) return 0;
    final run =
        (rise == RampRise.back || rise == RampRise.front ? depth : width) *
        RoomDesign.cell;
    return math.atan2((height - low).abs(), run) * 180 / math.pi;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'x': x,
    'z': z,
    'width': width,
    'depth': depth,
    'height': height,
    if (kind == LandformKind.ramp) ...{'low': low, 'rise': rise.name},
    'edge': edge.name,
    if (edge == LandEdge.bank) 'angle': angle,
    if (edge == LandEdge.wall) ...{
      'trim': trim,
      if (trim) 'cap': colourHex(cap),
    },
    'top': top,
    'side': side,
  };

  static RoomLandform? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    T named<T extends Enum>(List<T> all, Object? v, T fallback) =>
        all.where((e) => e.name == v).firstOrNull ?? fallback;
    int whole(String k, int fallback) => numOf(j[k])?.toInt() ?? fallback;
    double num_(String k, double fallback) =>
        numOf(j[k])?.toDouble() ?? fallback;
    return RoomLandform(
      id: id,
      kind: named(LandformKind.values, j['kind'], LandformKind.level),
      x: whole('x', 0),
      z: whole('z', 0),
      width: whole('width', 12),
      depth: whole('depth', 12),
      height: num_('height', 1.5),
      low: num_('low', 0),
      rise: named(RampRise.values, j['rise'], RampRise.back),
      edge: named(LandEdge.values, j['edge'], LandEdge.wall),
      angle: num_('angle', 40),
      top: j['top'] is String ? j['top'] as String : 'phPavement',
      side: j['side'] is String ? j['side'] as String : 'phConcrete',
      trim: j['trim'] != false,
      cap: colourFromHex(j['cap']) ?? defaultCoping,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomLandform &&
      other.id == id &&
      other.kind == kind &&
      other.x == x &&
      other.z == z &&
      other.width == width &&
      other.depth == depth &&
      other.height == height &&
      other.low == low &&
      other.rise == rise &&
      other.edge == edge &&
      other.angle == angle &&
      other.top == top &&
      other.side == side &&
      other.trim == trim &&
      other.cap == cap;

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    x,
    z,
    width,
    depth,
    height,
    low,
    rise,
    edge,
    angle,
    top,
    side,
    trim,
    cap,
  );
}

/// A landform worked out in metres (room space: x right, z toward the
/// front, the area's middle at 0).
class LandformShape {
  LandformShape(RoomDesign d, this.form)
    : x0 = form.x * RoomDesign.cell - d.widthM / 2,
      z0 = form.z * RoomDesign.cell - d.depthM / 2,
      x1 = (form.x + form.width) * RoomDesign.cell - d.widthM / 2,
      z1 = (form.z + form.depth) * RoomDesign.cell - d.depthM / 2,
      slope = form.edge == LandEdge.wall
          ? double.infinity
          : math.tan(form.angle * math.pi / 180);

  final RoomLandform form;

  /// The top's rectangle (metres).
  final double x0, z0, x1, z1;

  /// How much a bank falls a metre out (infinite: a wall).
  final double slope;

  /// The top's height over ([x], [z]) inside the rectangle (outside it,
  /// at the nearest point of its edge).
  double topAt(double x, double z) {
    final f = form;
    if (f.kind == LandformKind.level) return f.height;
    final px = x.clamp(x0, x1), pz = z.clamp(z0, z1);
    final t = switch (f.rise) {
      RampRise.back => (z1 - pz) / (z1 - z0),
      RampRise.front => (pz - z0) / (z1 - z0),
      RampRise.left => (x1 - px) / (x1 - x0),
      RampRise.right => (px - x0) / (x1 - x0),
    };
    return f.low + (f.height - f.low) * t;
  }

  /// How far ([x], [z]) is outside the rectangle (the larger of the two
  /// ways: banks meet at hipped corners); 0 inside.
  double outside(double x, double z) => math
      .max(math.max(x0 - x, x - x1), math.max(z0 - z, z - z1))
      .clamp(0.0, double.infinity);

  /// Its ground's height at ([x], [z]): the top, or its bank falling
  /// away (minus infinity past a wall or where it gives out).
  double heightAt(double x, double z) {
    final o = outside(x, z);
    if (o <= 0) return topAt(x, z);
    if (slope.isInfinite) return double.negativeInfinity;
    return topAt(x, z) - slope * o;
  }

  /// The top's normal-free plane: its rise a metre along x and along z.
  (double, double) get topGradient {
    final f = form;
    if (f.kind == LandformKind.level) return (0, 0);
    final dh = f.height - f.low;
    return switch (f.rise) {
      RampRise.back => (0, -dh / (z1 - z0)),
      RampRise.front => (0, dh / (z1 - z0)),
      RampRise.left => (-dh / (x1 - x0), 0),
      RampRise.right => (dh / (x1 - x0), 0),
    };
  }

  /// The highest point of its top (metres).
  double get peak => math.max(form.height, form.low);
}

/// [d]'s landforms worked out (only on a terrain, outdoors).
class LandformSet {
  LandformSet._(this.shapes, double bottom)
    : _grid = BoxGrid([
        for (final s in shapes)
          () {
            // (A wall's a little past its edge; a bank's out to where it
            // is under everything.)
            final r = s.slope.isInfinite
                ? 4.0
                : math.max(4.0, (s.peak - bottom) / s.slope);
            return (s.x0 - r, s.z0 - r, s.x1 + r, s.z1 + r);
          }(),
      ]);

  factory LandformSet.of(RoomDesign d) {
    final t = d.terrain;
    if (!d.outdoor || t == null || d.landforms.isEmpty) {
      return LandformSet._(const [], 0);
    }
    // (Under the deepest water dug in the lowest land.)
    return LandformSet._([
      for (final f in d.landforms) LandformShape(d, f),
    ], math.min(0.0, t.span.$1) - 20);
  }

  final List<LandformShape> shapes;
  final BoxGrid _grid;

  /// The landforms that may have ground of their own (or their edge) at
  /// ([x], [z]), in order: the rest are nowhere near it.
  Iterable<int> near(double x, double z) => _grid.at(x, z);

  bool get isEmpty => shapes.isEmpty;

  /// The highest landform ground at ([x], [z]) (minus infinity: none),
  /// leaving out the one at [except].
  double heightAt(double x, double z, {int except = -1}) {
    var h = double.negativeInfinity;
    for (final i in _grid.at(x, z)) {
      if (i == except) continue;
      final v = shapes[i].heightAt(x, z);
      if (v > h) h = v;
    }
    return h;
  }
}

final _sets = Expando<LandformSet>();

/// [d]'s landforms (worked out once a design).
LandformSet landformsOf(RoomDesign d) => _sets[d.land] ??= LandformSet.of(d);

/// The highest landform ground at room-space ([x], [z]) of [d] (minus
/// infinity where there is none).
double landformHeight(RoomDesign d, double x, double z) {
  if (d.landforms.isEmpty) return double.negativeInfinity;
  return landformsOf(d).heightAt(x, z);
}
