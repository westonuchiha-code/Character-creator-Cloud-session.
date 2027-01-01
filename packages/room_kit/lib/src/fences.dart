/// Fences that break, laid along streets, round building lots or along a
/// line of cells (master list step 10j5, step 1): a run of one kind of
/// fence ([RoomFence]: a picket fence, a farm's post-and-rail fence or a
/// steel bar fence, fence_props.dart) set out a panel at a time, each
/// panel a straight length between two posts, so a run follows a street's
/// curves (the panels short chords of it) and the land's slopes (each
/// panel's parts lifted by the ground under them, posts upright). Every
/// panel is an object of its own in the room's file (`obj_<run>_<n>`),
/// with its damage states and its break data, so a game breaks each one
/// by itself ([fenceLayout]; build.dart builds them, glb_export.dart
/// writes `fenceRuns`).
library;

import 'dart:math' as math;

import 'build.dart' show buildingInsideAny, buildingsNear;
import 'design.dart';
import 'street_objects.dart'
    show fenceDefaultLength, fenceGates, gateLength, fenceStates, gateStates;
import 'read.dart';

/// The most fence runs in one area.
const maxFenceRuns = 32;

/// What kind of fence a run is.
enum FenceKind {
  picket('Picket fence', 'fcPicket'),
  farm('Farm fence', 'fcFarm'),
  metal('Steel bar fence', 'fcMetal', gateObject: 'fcMetalGate'),
  chain('Chain-link fence', 'fcChain', gateObject: 'fcChainGate');

  const FenceKind(this.label, this.object, {this.gateObject});
  final String label;

  /// Its panel's catalogue object (fence_props.dart).
  final String object;

  /// Its gate's (null: none: a way in is left open).
  final String? gateObject;

  static FenceKind? byName(Object? v) {
    for (final k in values) {
      if (k.name == v) return k;
    }
    return null;
  }
}

/// Which sides of a street a run lines (left and right of the way the
/// street is laid).
enum FenceSides {
  both('Both sides'),
  left('Left side'),
  right('Right side');

  const FenceSides(this.label);
  final String label;

  bool on({required bool right}) =>
      this == both || this == (right ? FenceSides.right : FenceSides.left);

  static FenceSides byName(Object? v) {
    for (final k in values) {
      if (k.name == v) return k;
    }
    return both;
  }
}

/// A run of fence: its [kind] and [colourway] (the fence's colourways,
/// fence_props.dart), and where it goes, one of: along street [street]
/// on its [sides], at the back of its pavements (past its guardrail on a
/// side that has one; a metre off its road with no pavement); round
/// building [building]'s lot, [yard] metres out from its walls (past its
/// paving), with a [gate] in front of its door (a steel double gate on a
/// steel fence, an opening as wide on the others); or along
/// [points] (cells, a line through their middles; its front faces right
/// of the way it is drawn; with a [gate] in the middle of its longest
/// stretch). Where it would cross a road, a pavement,
/// another building, a bridge or the area's edge, it stops and starts
/// again past it.
class RoomFence {
  const RoomFence({
    required this.id,
    this.kind = FenceKind.picket,
    this.colourway,
    this.street,
    this.sides = FenceSides.both,
    this.building,
    this.yard = 1.5,
    this.gate = true,
    this.points = const [],
  });
  final String id;
  final FenceKind kind;
  final String? colourway;
  final String? street;
  final FenceSides sides;
  final String? building;
  final double yard;
  final bool gate;
  final List<(int, int)> points;

  static const maxYard = 8.0, maxPoints = 24;

  RoomFence copyWith({
    FenceKind? kind,
    String? Function()? colourway,
    FenceSides? sides,
    double? yard,
    bool? gate,
  }) => RoomFence(
    id: id,
    kind: kind ?? this.kind,
    colourway: colourway == null ? this.colourway : colourway(),
    street: street,
    sides: sides ?? this.sides,
    building: building,
    yard: yard ?? this.yard,
    gate: gate ?? this.gate,
    points: points,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'colourway': ?colourway,
    if (street != null) ...{'street': street, 'sides': sides.name},
    if (street == null && building != null) ...{
      'building': building,
      'yard': yard,
      'gate': gate,
    },
    if (street == null && building == null) ...{
      'gate': gate,
      'points': [
        for (final (x, z) in points) [x, z],
      ],
    },
  };

  static RoomFence? fromJson(Object? j, [AreaLimits? limits]) {
    if (j is! Map) return null;
    final id = j['id'], kind = FenceKind.byName(j['kind']);
    if (id is! String || id.isEmpty || kind == null) return null;
    final street = j['street'], building = j['building'];
    final pts = <(int, int)>[
      if (j['points'] is List)
        for (final p in j['points'] as List)
          if (p is List &&
              p.length == 2 &&
              numOf(p[0]) != null &&
              numOf(p[1]) != null)
            ((p[0] as num).round(), (p[1] as num).round()),
    ];
    if (street is! String && building is! String && pts.length < 2) {
      return null;
    }
    final cw = j['colourway'];
    return RoomFence(
      id: id,
      kind: kind,
      colourway: cw is String ? cw : null,
      street: street is String ? street : null,
      sides: FenceSides.byName(j['sides']),
      building: street is String
          ? null
          : (building is String ? building : null),
      yard: (numOf(j['yard'])?.toDouble() ?? 1.5).clamp(0.5, maxYard),
      gate: j['gate'] != false,
      points: street is String || building is String
          ? const []
          : pts.take((limits ?? AreaLimits.usual).fencePoints).toList(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomFence &&
      other.id == id &&
      other.kind == kind &&
      other.colourway == colourway &&
      other.street == street &&
      other.sides == sides &&
      other.building == building &&
      other.yard == yard &&
      other.gate == gate &&
      _pointsEq(other.points, points);

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    colourway,
    street,
    sides,
    building,
    yard,
    gate,
    Object.hashAll(points),
  );
}

bool _pointsEq(List<(int, int)> a, List<(int, int)> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// One panel of a run as laid: its id (its node is `obj_<id>`), its
/// catalogue object (the fence's panel, or the gate), its feet at its two
/// post middles ([a] to [b], room space metres, on the ground), whether
/// it has its own post at [a] ([left]) and at [b] ([right]), and its
/// place in the run.
class FencePanel {
  const FencePanel({
    required this.id,
    required this.object,
    required this.a,
    required this.b,
    required this.left,
    required this.right,
    required this.index,
  });
  final String id, object;
  final (double, double, double) a, b;
  final bool left, right;
  final int index;

  double get length {
    final dx = b.$1 - a.$1, dz = b.$3 - a.$3;
    return math.sqrt(dx * dx + dz * dz);
  }

  /// Its middle on the ground (x, z).
  (double, double) get middle => ((a.$1 + b.$1) / 2, (a.$3 + b.$3) / 2);

  /// Its turn about +Y (radians): its own +x runs from [a] to [b], its
  /// front (+z) faces right of that.
  double get turn => math.atan2(-(b.$3 - a.$3), b.$1 - a.$1);

  bool get gate => fenceGates.contains(object);

  List<String> get states => gate ? gateStates : fenceStates;
}

/// A run as laid: its panels in order and what does not work well
/// ([marks]: `steep`, a panel on ground climbing more than 1 in 4 along
/// it: its infill shears to follow it).
class FenceRunLayout {
  const FenceRunLayout(this.fence, this.panels, this.marks);
  final RoomFence fence;
  final List<FencePanel> panels;
  final List<Map<String, Object?>> marks;
}

/// The steepest a panel's ground climbs along it before it is marked.
const fenceSteep = 0.25;

final _layouts = Expando<List<FenceRunLayout>>();

/// [d]'s fence runs, each laid a panel at a time (see [RoomFence]).
List<FenceRunLayout> fenceLayout(RoomDesign d) =>
    _layouts[d.land] ??= [for (final f in d.fenceRuns) _lay(d, f)];

/// A leg of a run: points along it (x, z) every quarter metre or so,
/// each usable or not.
typedef _Leg = List<(double, double, bool)>;

FenceRunLayout _lay(RoomDesign d, RoomFence f) {
  final legs = <_Leg>[];
  // (The gates: where each one goes, a to b.)
  final gates = <((double, double), (double, double))>[];
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final net = d.streets.isEmpty ? null : streetNetOf(d);
  bool inArea(double x, double z) => x.abs() < hw - 0.2 && z.abs() < hd - 0.2;
  // (Every building, its wings and terraced houses too, by its own
  // shape: a fence stops 0.3 m short of any wall, its own lot's too.)
  bool clearOfBuildings(double x, double z) {
    for (final b in buildingsNear(d, x, z)) {
      if (buildingInsideAny(d, b, x, z) > -0.3) return false;
    }
    return true;
  }

  bool clearOfStreets(double x, double z, [int? own]) {
    if (net == null) return true;
    for (final j in net.streetsNear(x, z)) {
      if (j == own) continue;
      if (net.outerOf(j, x, z) < 1.0) return false;
    }
    return net.paved(x, z, past: 0) > 0.1;
  }

  /// A straight leg from [p] to [q], each point checked by [ok].
  _Leg straight(
    (double, double) p,
    (double, double) q,
    bool Function(double, double) ok,
  ) {
    final dx = q.$1 - p.$1, dz = q.$2 - p.$2;
    final l = math.sqrt(dx * dx + dz * dz);
    final n = math.max(1, (l / 0.25).ceil());
    return [
      for (var k = 0; k <= n; k++)
        () {
          final x = p.$1 + dx * k / n, z = p.$2 + dz * k / n;
          return (x, z, ok(x, z));
        }(),
    ];
  }

  if (f.street case final sid?) {
    final i = net?.streets.indexWhere((s) => s.id == sid) ?? -1;
    if (net != null && i >= 0) {
      final st = net.streets[i];
      final len = net.length(i);
      final n = math.max(2, (len / 0.25).ceil());
      for (final right in const [false, true]) {
        if (!f.sides.on(right: right)) continue;
        final leg = <(double, double, bool)>[];
        // (Laid so the road is on its right: its front faces the road.
        // On the street's right side that is against the way it runs.)
        for (var k = 0; k <= n; k++) {
          final s = len * (right ? n - k : k) / n;
          final (x, z, fx, fz) = net.frameAt(i, s);
          final sc = net.sectionAt(i, s);
          final edge = right ? sc.right : sc.left;
          final out =
              edge +
              st.walk +
              (st.rails.on(right: right)
                  ? railOut + 0.8
                  : (st.walk > 0 ? 0.3 : 1.0));
          final sg = right ? 1.0 : -1.0;
          final px = x - fz * out * sg, pz = z + fx * out * sg;
          final ok =
              inArea(px, pz) &&
              !net.isOffLand(i, s) &&
              net.slipGrown(i, s) >= 1 &&
              clearOfStreets(px, pz, i) &&
              net.outer(px, pz, past: 0) > 0.1 &&
              clearOfBuildings(px, pz);
          leg.add((px, pz, ok));
        }
        legs.add(leg);
      }
    }
  } else if (f.building case final bid?) {
    final b = d.buildings.where((x) => x.id == bid).firstOrNull;
    if (b != null) {
      final yard = math.max(f.yard, b.paving + 0.4);
      // (Round everything it stands on: its wings too.)
      var (x0r, z0r, x1r, z1r) = buildingRect(d, b);
      for (final pc in buildingPieces(b)) {
        if (pc.onTop) continue;
        final (a0, b0, a1, b1) = buildingRect(d, pc.body);
        x0r = math.min(x0r, a0);
        z0r = math.min(z0r, b0);
        x1r = math.max(x1r, a1);
        z1r = math.max(z1r, b1);
      }
      final x0 = x0r - yard, z0 = z0r - yard;
      final x1 = x1r + yard, z1 = z1r + yard;
      // (Round it clockwise seen from above, so each panel's front, on
      // its right, faces out: front side, right, back, left as the area
      // has them, starting from the middle of the side its front faces.)
      final ring = [(x0, z1), (x1, z1), (x1, z0), (x0, z0)];
      final startSide = switch (b.facing) {
        BuildingFacing.front => 0,
        BuildingFacing.right => 1,
        BuildingFacing.back => 2,
        BuildingFacing.left => 3,
      };
      final p0 = ring[startSide], p1 = ring[(startSide + 1) % 4];
      final sl = math.sqrt(
        math.pow(p1.$1 - p0.$1, 2) + math.pow(p1.$2 - p0.$2, 2),
      );
      final ux = (p1.$1 - p0.$1) / sl, uz = (p1.$2 - p0.$2) / sl;
      final half = f.gate && sl > gateLength + 1 ? gateLength / 2 : 0.0;
      // (The way in: straight out from its door, wherever that is along
      // the front: a wing widens the lot on one side only, a shop's door
      // is beside its window. In the middle with no door, and with a row
      // of service bays: cars go to all of them.)
      var way = sl / 2;
      final doors = buildingDoors(b);
      if (half > 0 && doors.isNotEmpty && b.ground != GroundFloor.bays) {
        final o = doors.first;
        final (ox, _, oz) = buildingToRoom(d, b, 0, o.x, 0, o.z);
        way = ((ox - p0.$1) * ux + (oz - p0.$2) * uz).clamp(
          half + 0.5,
          sl - half - 0.5,
        );
      }
      final mx = p0.$1 + ux * way, mz = p0.$2 + uz * way;
      final from = (mx + ux * half, mz + uz * half);
      final to = (mx - ux * half, mz - uz * half);
      bool ok(double x, double z) =>
          inArea(x, z) && clearOfStreets(x, z) && clearOfBuildings(x, z);
      final stops = [
        from,
        for (var k = 1; k <= 4; k++) ring[(startSide + k) % 4],
        to,
      ];
      for (var k = 0; k + 1 < stops.length; k++) {
        legs.add(straight(stops[k], stops[k + 1], ok));
      }
      if (half > 0 &&
          f.kind.gateObject != null &&
          ok(to.$1, to.$2) &&
          ok(from.$1, from.$2) &&
          ok(mx, mz)) {
        gates.add((to, from));
      }
    }
  } else if (f.points.length >= 2) {
    final pts = [for (final (x, z) in f.points) d.cellCentre(x, z)];
    bool ok(double x, double z) =>
        inArea(x, z) && clearOfStreets(x, z) && clearOfBuildings(x, z);
    // (A gate in the middle of its longest leg, if it fits.)
    var longest = -1;
    var most = gateLength + 1;
    for (var k = 0; k + 1 < pts.length; k++) {
      final l = math.sqrt(
        math.pow(pts[k + 1].$1 - pts[k].$1, 2) +
            math.pow(pts[k + 1].$2 - pts[k].$2, 2),
      );
      if (f.gate && l > most) {
        most = l;
        longest = k;
      }
    }
    for (var k = 0; k + 1 < pts.length; k++) {
      final p = pts[k], q = pts[k + 1];
      if (k != longest) {
        legs.add(straight(p, q, ok));
        continue;
      }
      final mx = (p.$1 + q.$1) / 2, mz = (p.$2 + q.$2) / 2;
      final ux = (q.$1 - p.$1) / most, uz = (q.$2 - p.$2) / most;
      const h = gateLength / 2;
      final g0 = (mx - ux * h, mz - uz * h), g1 = (mx + ux * h, mz + uz * h);
      legs
        ..add(straight(p, g0, ok))
        ..add(straight(g1, q, ok));
      if (f.kind.gateObject != null &&
          ok(g0.$1, g0.$2) &&
          ok(g1.$1, g1.$2) &&
          ok(mx, mz)) {
        gates.add((g0, g1));
      }
    }
  }

  // Each usable stretch of each leg in panels of about the fence's length.
  final l0 = fenceDefaultLength(f.kind.object);
  final spans = <((double, double), (double, double), String)>[];
  for (final leg in legs) {
    var k = 0;
    while (k < leg.length) {
      if (!leg[k].$3) {
        k++;
        continue;
      }
      final run = <(double, double)>[];
      while (k < leg.length && leg[k].$3) {
        run.add((leg[k].$1, leg[k].$2));
        k++;
      }
      // (Its length along it, point to point.)
      final at = <double>[0];
      for (var j = 1; j < run.length; j++) {
        at.add(
          at.last +
              math.sqrt(
                math.pow(run[j].$1 - run[j - 1].$1, 2) +
                    math.pow(run[j].$2 - run[j - 1].$2, 2),
              ),
        );
      }
      final len = at.last;
      if (len < 0.8) continue;
      final n = math.max(1, (len / l0).round());
      (double, double) pointAt(double s) {
        var j = 1;
        while (j < at.length - 1 && at[j] < s) {
          j++;
        }
        final t = ((s - at[j - 1]) / math.max(1e-9, at[j] - at[j - 1])).clamp(
          0.0,
          1.0,
        );
        return (
          run[j - 1].$1 + (run[j].$1 - run[j - 1].$1) * t,
          run[j - 1].$2 + (run[j].$2 - run[j - 1].$2) * t,
        );
      }

      for (var p = 0; p < n; p++) {
        spans.add((
          pointAt(len * p / n),
          pointAt(len * (p + 1) / n),
          f.kind.object,
        ));
      }
    }
  }
  for (final (a, b) in gates) {
    spans.add((a, b, f.kind.gateObject!));
  }
  // Whose post stands where: a gate has both of its own; any other
  // panel its left one, and its right one only where nothing goes on.
  bool same((double, double) p, (double, double) q) =>
      (p.$1 - q.$1).abs() < 0.02 && (p.$2 - q.$2).abs() < 0.02;
  final panels = <FencePanel>[];
  final marks = <Map<String, Object?>>[];
  (double, double, double) foot((double, double) p) =>
      (p.$1, groundHeight(d, p.$1, p.$2), p.$2);
  for (final (i, (a, b, object)) in spans.indexed) {
    final isGate = fenceGates.contains(object);
    bool gateAt((double, double) p) => spans.any(
      (s) => fenceGates.contains(s.$3) && (same(s.$1, p) || same(s.$2, p)),
    );
    final left = isGate || !gateAt(a);
    final right =
        isGate ||
        (!gateAt(b) &&
            !spans.any((s) => !fenceGates.contains(s.$3) && same(s.$1, b)));
    final panel = FencePanel(
      id: '${f.id}_${i + 1}',
      object: object,
      a: foot(a),
      b: foot(b),
      left: left,
      right: right,
      index: i,
    );
    panels.add(panel);
    final rise = (panel.b.$2 - panel.a.$2).abs() / math.max(0.1, panel.length);
    if (rise > fenceSteep) {
      marks.add({
        'kind': 'steep',
        'node': 'obj_${panel.id}',
        'rise': (rise * 1000).round() / 1000,
        'note':
            'its ground climbs more than 1 in 4 along it: the infill '
            'shears to follow the slope (posts stay upright)',
      });
    }
  }
  return FenceRunLayout(f, panels, marks);
}

/// What a game needs of [d]'s fence runs (the .glb's `fenceRuns`): each
/// run's kind, colourway and where it goes, and its panels in order:
/// node, object, index, its two post feet (`from`, `to`), `length`, its
/// turn (`yaw`, degrees about +Y), the way it runs (`along`) and its
/// front (`front`, level units), its own posts, the panels it shares a
/// post with (`prev`, `next`), its states and the state it is in; and
/// what does not work well (`marks`).
List<Map<String, Object?>> fenceGameData(RoomDesign d) {
  double r(double v) => (v * 1000).round() / 1000;
  List<double> v3((double, double, double) p) => [r(p.$1), r(p.$2), r(p.$3)];
  return [
    for (final run in fenceLayout(d))
      {
        'id': run.fence.id,
        'kind': run.fence.kind.name,
        'object': run.fence.kind.object,
        'colourway': run.fence.colourway ?? 'original',
        ...switch (run.fence) {
          RoomFence(street: final s?) => {
            'along': 'street',
            'street': s,
            'sides': run.fence.sides.name,
          },
          RoomFence(building: final b?) => {
            'along': 'lot',
            'building': b,
            'yard': run.fence.yard,
            'gate': run.fence.gate,
          },
          _ => {
            'along': 'points',
            'points': [
              for (final (x, z) in run.fence.points) [x, z],
            ],
          },
        },
        'panels': [
          for (final p in run.panels)
            () {
              final l = p.length;
              final ux = (p.b.$1 - p.a.$1) / l, uz = (p.b.$3 - p.a.$3) / l;
              bool at((double, double, double) x, (double, double, double) y) =>
                  (x.$1 - y.$1).abs() < 0.02 && (x.$3 - y.$3).abs() < 0.02;
              final prev = run.panels.where((q) => q != p && at(q.b, p.a));
              final next = run.panels.where((q) => q != p && at(q.a, p.b));
              return {
                'node': 'obj_${p.id}',
                'id': p.id,
                'object': p.object,
                'index': p.index,
                'from': v3(p.a),
                'to': v3(p.b),
                'length': r(l),
                'yaw': r(p.turn * 180 / math.pi),
                'along': [r(ux), 0, r(uz)],
                'front': [r(-uz), 0, r(ux)],
                'posts': {'from': p.left, 'to': p.right},
                'prev': prev.isEmpty ? null : 'obj_${prev.first.id}',
                'next': next.isEmpty ? null : 'obj_${next.first.id}',
                'states': p.states,
                'state': 'intact',
              };
            }(),
        ],
        'marks': run.marks,
      },
  ];
}
