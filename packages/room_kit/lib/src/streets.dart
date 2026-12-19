/// Streets on outdoor ground: roads with kerbs and raised pavements,
/// laid on the land like paths (they follow it), that join where they
/// meet (a corner, a T, a crossroads: their kerbs run round in a curve),
/// with plain painted lines (a centre line, edge lines) and zebra
/// crossings at the junctions.
///
/// A street is a line of points (cells, as a path's) and its sizes: the
/// road's [RoomStreet.width], the pavement each side ([RoomStreet.walk];
/// 0: none) raised a kerb ([RoomStreet.kerb]) over the road, and a
/// [StreetStyle]: the town's (blue-black asphalt, warm slabs) or a plain
/// one (grey asphalt, concrete). The streets together make one shape
/// ([StreetNet]): the road where the nearest road is within its half
/// width (the joins rounded off, [streetCornerRadius]), the pavement
/// round it; street_build.dart builds it, and [streetRaise] lifts
/// whatever stands on a pavement.
library;

import 'dart:math' as math;

import 'design.dart';

/// A street's look: the town's own (asphalt with a blue-black cast, warm
/// paving slabs, a yellow centre line) or a plain one (grey asphalt,
/// concrete, white lines).
enum StreetStyle {
  town('Town'),
  plain('Plain');

  const StreetStyle(this.label);
  final String label;
}

/// A street's centre line.
enum StreetLine {
  none('None'),
  dashed('Dashed'),
  solid('Solid'),
  double('Double');

  const StreetLine(this.label);
  final String label;
}

/// How round the kerbs run where streets join (metres).
const streetCornerRadius = 2.5;

/// How far a road lies over the land (metres).
const streetLift = 0.02;

/// The kerbstone's width along the pavement's edge (metres).
const kerbWidth = 0.18;

/// A street: see the library comment.
class RoomStreet {
  const RoomStreet({
    required this.id,
    required this.points,
    this.width = 6,
    this.walk = 2.5,
    this.kerb = 0.12,
    this.style = StreetStyle.town,
    this.centre = StreetLine.dashed,
    this.edges = false,
    this.crossings = true,
  });
  final String id;
  final List<(int, int)> points;

  /// The road's width, the pavement's each side and the kerb's height
  /// (metres). Real ones: a lane 3-3.5 m (a two-lane town street 6-7 m,
  /// a one-way lane 3.5-4.5 m), a pavement 2-3 m, a kerb 10-15 cm; the
  /// defaults are a two-lane street's.
  final double width, walk, kerb;
  final StreetStyle style;
  final StreetLine centre;

  /// Edge lines along the road's sides.
  final bool edges;

  /// Zebra crossings where it meets another street.
  final bool crossings;

  static const maxPoints = 12;
  static const minWidth = 3.0, maxWidth = 14.0;
  static const maxWalk = 5.0, maxKerb = 0.25;

  RoomStreet copyWith({
    String? id,
    List<(int, int)>? points,
    double? width,
    double? walk,
    double? kerb,
    StreetStyle? style,
    StreetLine? centre,
    bool? edges,
    bool? crossings,
  }) => RoomStreet(
    id: id ?? this.id,
    points: points ?? this.points,
    width: width ?? this.width,
    walk: walk ?? this.walk,
    kerb: kerb ?? this.kerb,
    style: style ?? this.style,
    centre: centre ?? this.centre,
    edges: edges ?? this.edges,
    crossings: crossings ?? this.crossings,
  );

  /// Its sizes kept within their limits, at most [maxPoints] points.
  RoomStreet get fitted => copyWith(
    points: points.length > maxPoints ? points.sublist(0, maxPoints) : null,
    width: width.clamp(minWidth, maxWidth),
    walk: walk.clamp(0.0, maxWalk),
    kerb: kerb.clamp(0.0, maxKerb),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'width': width,
    'walk': walk,
    'kerb': kerb,
    'style': style.name,
    'centre': centre.name,
    'edges': edges,
    'crossings': crossings,
    'points': [
      for (final (x, z) in points) [x, z],
    ],
  };

  static RoomStreet? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    T named<T extends Enum>(List<T> all, Object? v, T fallback) =>
        all.where((e) => e.name == v).firstOrNull ?? fallback;
    double num_(String k, double fallback) =>
        (j[k] as num?)?.toDouble() ?? fallback;
    return RoomStreet(
      id: id,
      width: num_('width', 6),
      walk: num_('walk', 2.5),
      kerb: num_('kerb', 0.12),
      style: named(StreetStyle.values, j['style'], StreetStyle.town),
      centre: named(StreetLine.values, j['centre'], StreetLine.dashed),
      edges: j['edges'] == true,
      crossings: j['crossings'] != false,
      points: [
        if (j['points'] is List)
          for (final p in j['points'] as List)
            if (p is List && p.length == 2 && p[0] is num && p[1] is num)
              ((p[0] as num).toInt(), (p[1] as num).toInt()),
      ],
    ).fitted;
  }

  @override
  bool operator ==(Object other) {
    if (other is! RoomStreet ||
        other.id != id ||
        other.width != width ||
        other.walk != walk ||
        other.kerb != kerb ||
        other.style != style ||
        other.centre != centre ||
        other.edges != edges ||
        other.crossings != crossings ||
        other.points.length != points.length) {
      return false;
    }
    for (var i = 0; i < points.length; i++) {
      if (other.points[i] != points[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    width,
    walk,
    kerb,
    style,
    centre,
    edges,
    crossings,
    Object.hashAll(points),
  );
}

/// The most streets an area holds.
const maxStreets = 12;

/// A smooth minimum of [a] and [b]: the lesser, rounded off over [k]
/// where they are close (a kerb's curve where two roads join).
double smoothMin(double a, double b, double k) {
  if (k <= 0) return math.min(a, b);
  final h = math.max(k - (a - b).abs(), 0.0) / k;
  return math.min(a, b) - h * h * k / 4;
}

/// Where a point is next to a street's middle line: how far from it,
/// how far along it ([s], metres from its first point), how far to its
/// right ([o]), and the stretch it is nearest (its start, its direction).
typedef StreetSpot = ({
  double dist,
  double s,
  double o,
  double ax,
  double az,
  double ux,
  double uz,
  double s0,
});

/// The streets of a design as one shape: distance queries in metres
/// (room space).
class StreetNet {
  StreetNet._(this.streets, this._pts, this._along);

  /// [d]'s streets (those with two points or more).
  factory StreetNet.of(RoomDesign d) {
    final streets = [
      for (final s in d.streets)
        if (s.points.length >= 2) s,
    ];
    final pts = <List<(double, double)>>[];
    final along = <List<double>>[];
    for (final s in streets) {
      final p = [for (final (x, z) in s.points) d.cellCentre(x, z)];
      final a = <double>[0];
      for (var i = 1; i < p.length; i++) {
        a.add(
          a.last +
              math.sqrt(
                math.pow(p[i].$1 - p[i - 1].$1, 2) +
                    math.pow(p[i].$2 - p[i - 1].$2, 2),
              ),
        );
      }
      pts.add(p);
      along.add(a);
    }
    return StreetNet._(streets, pts, along);
  }

  final List<RoomStreet> streets;
  final List<List<(double, double)>> _pts;
  final List<List<double>> _along;

  bool get isEmpty => streets.isEmpty;

  /// Street [i]'s middle line's points (metres).
  List<(double, double)> line(int i) => _pts[i];

  /// Street [i]'s length (metres).
  double length(int i) => _along[i].last;

  /// The point [s] metres along street [i]'s middle line.
  (double, double) at(int i, double s) {
    final p = _pts[i], a = _along[i];
    for (var k = 1; k < p.length; k++) {
      if (s <= a[k] || k == p.length - 1) {
        final len = math.max(1e-9, a[k] - a[k - 1]);
        final t = ((s - a[k - 1]) / len).clamp(0.0, 1.0);
        return (
          p[k - 1].$1 + (p[k].$1 - p[k - 1].$1) * t,
          p[k - 1].$2 + (p[k].$2 - p[k - 1].$2) * t,
        );
      }
    }
    return p.last;
  }

  /// Where ([x], [z]) is next to street [i]'s middle line.
  StreetSpot spot(int i, double x, double z) {
    final p = _pts[i], a = _along[i];
    StreetSpot? best;
    for (var k = 1; k < p.length; k++) {
      final (ax, az) = p[k - 1];
      final (bx, bz) = p[k];
      final dx = bx - ax, dz = bz - az;
      final len = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
      final ux = dx / len, uz = dz / len;
      final t = ((x - ax) * ux + (z - az) * uz).clamp(0.0, len);
      final px = ax + ux * t, pz = az + uz * t;
      final dist = math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
      if (best == null || dist < best.dist) {
        best = (
          dist: dist,
          s: a[k - 1] + t,
          o: (x - ax) * -uz + (z - az) * ux,
          ax: ax,
          az: az,
          ux: ux,
          uz: uz,
          s0: a[k - 1],
        );
      }
    }
    return best!;
  }

  /// How far ([x], [z]) is outside street [i]'s road (less than 0:
  /// inside it).
  double roadOf(int i, double x, double z) =>
      spot(i, x, z).dist - streets[i].width / 2;

  /// How far ([x], [z]) is outside the roads (less than 0: on one), the
  /// joins rounded off.
  double road(double x, double z) {
    var f = double.infinity;
    for (var i = 0; i < streets.length; i++) {
      final v = roadOf(i, x, z);
      f = f.isInfinite ? v : smoothMin(f, v, streetCornerRadius);
    }
    return f;
  }

  /// How far ([x], [z]) is outside the streets with their pavements
  /// (less than 0: on a road or a pavement).
  double outer(double x, double z) {
    var f = double.infinity;
    for (var i = 0; i < streets.length; i++) {
      final v = roadOf(i, x, z) - streets[i].walk;
      f = f.isInfinite ? v : smoothMin(f, v, streetCornerRadius * 0.5);
    }
    return f;
  }

  /// The street whose road ([x], [z]) is nearest (its index).
  int nearest(double x, double z) {
    var best = 0, d = double.infinity;
    for (var i = 0; i < streets.length; i++) {
      final v = roadOf(i, x, z);
      if (v < d) {
        d = v;
        best = i;
      }
    }
    return best;
  }

  /// How far ([x], [z]) is outside every road but street [i]'s.
  double others(int i, double x, double z) {
    var f = double.infinity;
    for (var j = 0; j < streets.length; j++) {
      if (j != i) f = math.min(f, roadOf(j, x, z));
    }
    return f;
  }

  /// The kerb's height at ([x], [z]): the nearest street's.
  double kerbAt(double x, double z) => streets[nearest(x, z)].kerb;

  /// Where along street [i] its zebra crossings are: each the stretch
  /// ([s] from, to) just before it runs into another street's pavement,
  /// or just after it comes out of one.
  List<(double, double)> crossings(int i) {
    final st = streets[i];
    if (!st.crossings || streets.length < 2) return const [];
    const step = 0.25, long = 3.0;
    final len = length(i);
    bool inside(double s) {
      final (x, z) = at(i, s);
      for (var j = 0; j < streets.length; j++) {
        if (j != i && roadOf(j, x, z) - streets[j].walk < 0) return true;
      }
      return false;
    }

    final out = <(double, double)>[];
    var was = inside(0);
    for (var s = step; s <= len; s += step) {
      final now = inside(s);
      if (now != was) {
        final (a, b) = now
            ? (s - streetCornerRadius - long, s - streetCornerRadius)
            : (s + streetCornerRadius, s + streetCornerRadius + long);
        if (a >= 0 && b <= len) out.add((a, b));
      }
      was = now;
    }
    return out;
  }
}

final _nets = Expando<StreetNet>();

/// [d]'s streets as one shape (made once per list of streets).
StreetNet streetNetOf(RoomDesign d) => _nets[d.streets] ??= StreetNet.of(d);

/// How far a pavement lifts what stands at ([x], [z]) over the land
/// (metres): its kerb's height on a pavement, else 0.
double streetRaise(RoomDesign d, double x, double z) {
  if (d.streets.isEmpty) return 0;
  final n = streetNetOf(d);
  if (n.isEmpty) return 0;
  final o = n.outer(x, z);
  if (o >= 0) return 0;
  if (n.road(x, z) < 0) return 0;
  return n.kerbAt(x, z);
}
