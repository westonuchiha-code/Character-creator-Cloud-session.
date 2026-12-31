/// What lines a road at any angle (master list step 10j8): a wall of
/// cedars or a cut rock face ([RoomLining]) set out along a street's
/// side, round its curves and up its slopes, or along a line of cells,
/// so a road is closed in the whole way, not only where a straight
/// catalogue piece fits (those turn in quarter turns). A run is built a
/// span at a time (8 m or so, `lining_<id>_<n>` in the room's file), the
/// spans meeting without a seam (forest_linings.dart shapes them;
/// build.dart builds them, glb_export.dart writes `linings`: each run's
/// line, depth and height, for a game's collision).
library;

import 'dart:math' as math;

import 'build.dart' show buildingInsideAny, buildingsNear;
import 'design.dart';
import 'street_objects.dart' show LiningPoint, liningDepth, liningFront;
import 'read.dart';

/// The most linings in one area.
const maxLinings = 24;

/// What a lining is.
enum LiningKind {
  cedars('Wall of cedars', 'ntfCedarWall', 13, 8, 18),
  rock('Cut rock face', 'ntfRockFace', 4.6, 1.5, 9),
  pines('Wall of dark pines', 'ntdPineWall', 15, 8, 20),
  bank('Earth bank', 'ntdEarthBank', 1.5, 0.5, 4);

  const LiningKind(this.label, this.object, this.height, this.low, this.high);
  final String label;

  /// The catalogue object it is 8 m of, straight (its colourways).
  final String object;

  /// Its own height (m: a wall's trees, a rock face), and the least and
  /// the most.
  final double height, low, high;

  static LiningKind byName(Object? v) {
    for (final k in values) {
      if (k.name == v) return k;
    }
    return cedars;
  }
}

/// A lining: its [kind], [colourway] (its catalogue object's) and
/// [height] (m; null: its kind's own), and where it goes, one of: along
/// street [street] on its right side or its left ([right]; of the way
/// the street is laid), from [from] to [to] along it (0..1), [out]
/// metres beyond its pavement or guardrail; or along [points] (cells, a
/// line through their middles, its front facing right of the way it is
/// drawn). Where it would cross another road, a building, a bridge,
/// water or the area's edge, it stops and starts again past it.
class RoomLining {
  const RoomLining({
    required this.id,
    this.kind = LiningKind.cedars,
    this.colourway,
    this.height,
    this.street,
    this.right = false,
    this.from = 0,
    this.to = 1,
    this.out = 0.5,
    this.points = const [],
  });
  final String id;
  final LiningKind kind;
  final String? colourway;
  final double? height;
  final String? street;
  final bool right;
  final double from, to, out;
  final List<(int, int)> points;

  static const maxOut = 12.0, maxPoints = 24;

  /// How high it stands (m).
  double get tall => (height ?? kind.height).clamp(kind.low, kind.high);

  RoomLining copyWith({
    LiningKind? kind,
    String? Function()? colourway,
    double? Function()? height,
    bool? right,
    double? from,
    double? to,
    double? out,
  }) => RoomLining(
    id: id,
    kind: kind ?? this.kind,
    colourway: colourway == null ? this.colourway : colourway(),
    height: height == null ? this.height : height(),
    street: street,
    right: right ?? this.right,
    from: from ?? this.from,
    to: to ?? this.to,
    out: out ?? this.out,
    points: points,
  );

  /// This lining as it is saved: its numbers within their limits, to
  /// the ten-thousandth a file keeps.
  RoomLining fitted([AreaLimits? limits]) {
    final a = round4(from.clamp(0.0, 1.0));
    return RoomLining(
      id: id,
      kind: kind,
      colourway: colourway,
      height: switch (height) {
        final h? => round4(h.clamp(kind.low, kind.high)),
        null => null,
      },
      street: street,
      right: street != null && right,
      from: street == null ? 0 : a,
      to: street == null ? 1 : round4(to.clamp(a, 1.0)),
      out: street == null ? 0.5 : round4(out.clamp(0.0, maxOut)),
      points: street == null
          ? points.take((limits ?? AreaLimits.usual).liningPoints).toList()
          : const [],
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'colourway': ?colourway,
    if (height case final h?) 'height': round4(h),
    if (street != null) ...{
      'street': street,
      'side': right ? 'right' : 'left',
      'from': round4(from),
      'to': round4(to),
      'out': round4(out),
    },
    if (street == null)
      'points': [
        for (final (x, z) in points) [x, z],
      ],
  };

  static RoomLining? fromJson(Object? j, [AreaLimits? limits]) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    final kind = LiningKind.byName(j['kind']);
    final street = j['street'];
    final from = (numOf(j['from'])?.toDouble() ?? 0).clamp(0.0, 1.0);
    return RoomLining(
      id: id,
      kind: kind,
      colourway: j['colourway'] is String ? j['colourway'] as String : null,
      height: numOf(j['height'])?.toDouble().clamp(kind.low, kind.high),
      street: street is String ? street : null,
      right: j['side'] == 'right',
      from: from,
      to: (numOf(j['to'])?.toDouble() ?? 1).clamp(from, 1.0),
      out: (numOf(j['out'])?.toDouble() ?? 0.5).clamp(0.0, maxOut),
      points: [
        if (street is! String && j['points'] is List)
          for (final p in (j['points'] as List).take(
            (limits ?? AreaLimits.usual).liningPoints,
          ))
            if (p case [final int x, final int z]) (x, z),
      ],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomLining &&
      other.id == id &&
      other.kind == kind &&
      other.colourway == colourway &&
      other.height == height &&
      other.street == street &&
      other.right == right &&
      other.from == from &&
      other.to == to &&
      other.out == out &&
      other.points.length == points.length &&
      [for (var i = 0; i < points.length; i++) other.points[i] == points[i]]
          .every((e) => e);

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    colourway,
    height,
    street,
    right,
    from,
    to,
    out,
    Object.hashAll(points),
  );
}

/// A span of a lining as laid: its node (`lining_<id>`), where its own
/// space starts in the room (x, z; its heights are the room's), its
/// points there (forest_linings.dart) and whether it is a run's first
/// or last (its ends closed).
class LiningSpan {
  const LiningSpan({
    required this.id,
    required this.index,
    required this.x,
    required this.z,
    required this.points,
    required this.first,
    required this.last,
  });
  final String id;
  final int index;
  final double x, z;
  final List<LiningPoint> points;
  final bool first, last;

  /// Its line in the room (x, y, z).
  List<(double, double, double)> get line => [
    for (final p in points) (x + p.x, p.y0, z + p.z),
  ];
}

/// A lining laid: its spans.
class LiningLayout {
  const LiningLayout(this.lining, this.spans);
  final RoomLining lining;
  final List<LiningSpan> spans;
}

final _layouts = Expando<List<LiningLayout>>();

/// [d]'s linings, each laid a span at a time (see [RoomLining]).
List<LiningLayout> liningLayout(RoomDesign d) =>
    _layouts[d.land] ??= [for (final l in d.linings) _lay(d, l)];

/// How long a span is (points a metre apart).
const _spanPoints = 8;

LiningLayout _lay(RoomDesign d, RoomLining l) {
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final net = d.streets.isEmpty ? null : streetNetOf(d);
  final depth = liningDepth(l.kind.object);
  final front = liningFront(l.kind.object);
  bool free(double x, double z) {
    if (x.abs() > hw - 0.1 || z.abs() > hd - 0.1) return false;
    if (net != null && net.paved(x, z, past: 0) < 0.15) return false;
    if (waterSurfaceAt(d, x, z) != null) return false;
    for (final b in buildingsNear(d, x, z)) {
      if (buildingInsideAny(d, b, x, z) > -0.3) return false;
    }
    return true;
  }

  // (The line: each point, the way back from the road there, usable.)
  final line = <(double, double, double, double, bool)>[];
  void add(double x, double z, double bx, double bz, bool ok) {
    final use =
        ok &&
        free(x - bx * front, z - bz * front) &&
        free(x, z) &&
        free(x + bx * depth / 2, z + bz * depth / 2) &&
        free(x + bx * depth, z + bz * depth);
    line.add((x, z, bx, bz, use));
  }

  if (l.street case final sid?) {
    final i = net?.streets.indexWhere((s) => s.id == sid) ?? -1;
    if (net != null && i >= 0) {
      final st = net.streets[i];
      final len = net.length(i);
      final s0 = len * l.from, s1 = len * l.to;
      final n = math.max(1, (s1 - s0).round());
      final sg = l.right ? 1.0 : -1.0;
      for (var k = 0; k <= n && s1 - s0 >= 2; k++) {
        final s = s0 + (s1 - s0) * k / n;
        final (x, z, fx, fz) = net.frameAt(i, s);
        final sc = net.sectionAt(i, s);
        final off =
            (l.right ? sc.right : sc.left) +
            st.walk +
            (st.rails.on(right: l.right) ? railOut + 0.5 : 0.4) +
            l.out +
            front;
        final bx = -fz * sg, bz = fx * sg;
        add(
          x + bx * off,
          z + bz * off,
          bx,
          bz,
          !net.isOffLand(i, s) && net.slipGrown(i, s) >= 1,
        );
      }
    }
  } else if (l.points.length >= 2) {
    (double, double) mid((int, int) c) => (
      (c.$1 + 0.5) * RoomDesign.cell - hw,
      (c.$2 + 0.5) * RoomDesign.cell - hd,
    );
    final ps = [for (final c in l.points) mid(c)];
    // (Each stretch's way back: left of the way it is drawn.)
    (double, double) backOf(int k) {
      final dx = ps[k + 1].$1 - ps[k].$1, dz = ps[k + 1].$2 - ps[k].$2;
      final len = math.max(1e-6, math.sqrt(dx * dx + dz * dz));
      return (dz / len, -dx / len);
    }

    for (var k = 0; k + 1 < ps.length; k++) {
      final (ax, az) = ps[k];
      final (cx, cz) = ps[k + 1];
      final len = math.sqrt((cx - ax) * (cx - ax) + (cz - az) * (cz - az));
      if (len < 0.5) continue;
      final n = math.max(1, len.round());
      final (bx, bz) = backOf(k);
      for (var q = k == 0 ? 0 : 1; q <= n; q++) {
        var (ux, uz) = (bx, bz);
        // (A corner: the two ways back joined, as long as a mitre.)
        if (q == n && k + 2 < ps.length) {
          final (nx, nz) = backOf(k + 1);
          final mx = bx + nx, mz = bz + nz;
          final ml = math.sqrt(mx * mx + mz * mz);
          if (ml > 0.5) {
            final cosHalf = ml / 2;
            final scale = math.min(1.6, 1 / cosHalf) / ml;
            (ux, uz) = (mx * scale, mz * scale);
          }
        }
        add(ax + (cx - ax) * q / n, az + (cz - az) * q / n, ux, uz, true);
      }
    }
  }

  // (An earth bank is as high as the land it holds up, and runs out where
  // the land does; on level ground it stands [RoomLining.tall] high.)
  final holds =
      l.kind != LiningKind.bank ||
      line.any(
        (q) =>
            groundHeight(d, q.$1 + q.$3 * depth, q.$2 + q.$4 * depth) >
            groundHeight(d, q.$1, q.$2) + 0.3,
      );

  // (Spans: the usable stretches, cut every [_spanPoints] points.)
  final spans = <LiningSpan>[];
  var arc = 0.0;
  final arcs = <double>[];
  for (var k = 0; k < line.length; k++) {
    if (k > 0) {
      final dx = line[k].$1 - line[k - 1].$1, dz = line[k].$2 - line[k - 1].$2;
      arc += math.sqrt(dx * dx + dz * dz);
    }
    arcs.add(arc);
  }
  var k = 0;
  while (k < line.length) {
    if (!line[k].$5) {
      k++;
      continue;
    }
    var end = k;
    while (end + 1 < line.length && line[end + 1].$5) {
      end++;
    }
    // (A stretch of at least 2 m.)
    if (end - k >= 2) {
      var a = k;
      while (a < end) {
        var b = math.min(end, a + _spanPoints);
        if (end - b < 3) b = end;
        final (ox, oz, _, _, _) = line[a];
        spans.add(
          LiningSpan(
            id: '${l.id}_${spans.length + 1}',
            index: spans.length,
            x: ox,
            z: oz,
            first: a == k,
            last: b == end,
            points: [
              for (var q = a; q <= b; q++)
                () {
                  final (x, z, bx, bz, _) = line[q];
                  final y0 = groundHeight(d, x, z);
                  final land = groundHeight(d, x + bx * depth, z + bz * depth);
                  return (
                    x: x - ox,
                    z: z - oz,
                    bx: bx,
                    bz: bz,
                    y0: y0,
                    y1: !holds
                        ? y0 + l.tall
                        : l.kind == LiningKind.bank
                        ? y0 +
                              (land - y0) *
                                  _runsOut(
                                    math.min(
                                      arcs[q] - arcs[k],
                                      arcs[end] - arcs[q],
                                    ),
                                  )
                        : land,
                    arc: arcs[q],
                    i: q,
                  );
                }(),
            ],
          ),
        );
        a = b;
      }
    }
    k = end + 1;
  }
  return LiningLayout(l, spans);
}

/// How much of an earth bank stands [from] m from its end: over its last
/// 2 m it goes down into the slope, so a way up beside it has no cut end.
double _runsOut(double from) {
  final t = (from / 2).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// The node of span [id] in a room's file.
String liningNode(String id) => 'lining_$id';

/// Each lining as a game reads it: its kind, catalogue object, colourway
/// and height, how deep it stands behind its line, and its spans: each
/// one's node and its line in the room ([x, y, z] a metre apart: the
/// front of a rock face, a wall of cedars' trunks), the way back from
/// the road at each point. Solid: a car does not go through it.
List<Map<String, Object?>> liningGameData(RoomDesign d) => [
  for (final run in liningLayout(d))
    if (run.spans.isNotEmpty)
      {
        'id': run.lining.id,
        'kind': run.lining.kind.name,
        'object': run.lining.kind.object,
        'colourway': run.lining.colourway ?? 'original',
        'street': ?run.lining.street,
        if (run.lining.street != null)
          'side': run.lining.right ? 'right' : 'left',
        'height': round4(run.lining.tall),
        'depth': liningDepth(run.lining.kind.object),
        'solid': true,
        'spans': [
          for (final s in run.spans)
            {
              'node': liningNode(s.id),
              'line': [
                for (final (x, y, z) in s.line)
                  [round4(x), round4(y), round4(z)],
              ],
              'back': [
                for (final p in s.points) [round4(p.bx), round4(p.bz)],
              ],
              if (run.lining.kind == LiningKind.bank)
                'top': [for (final p in s.points) round4(p.y1)],
            },
        ],
      },
];
