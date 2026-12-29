// Banked curves (road_bank.dart): a curve piece leans into its turn,
// eased in and out, in plain and climbing curves and on bridges; the
// land, kerbs, pavements, guardrails, bridges and closed-road pieces
// follow it; a street running onto one meets it. Everything is measured
// on the exported .glb read back: its meshes and its `extras.roads`.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Matrix4, Node, Vector3, loadGltf;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _area(List<RoomStreet> streets, {List<RoomClosure>? closures}) {
  const d = RoomDesign(
    name: 'Banked',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
  );
  return d.copyWith(
    terrain: () => RoomTerrain.flat(d),
    streets: streets,
    closures: closures ?? const [],
  );
}

RoadPiece _curve(double bank, {double rise = 0, bool bridge = false}) =>
    RoadPiece(
      kind: RoadPieceKind.curve,
      radius: 40,
      angle: 90,
      bank: bank,
      rise: rise,
      bridge: bridge,
    );

RoomStreet _road(
  List<RoadPiece> pieces, {
  double walk = 0,
  StreetRails rails = StreetRails.none,
  int lanes = 1,
}) => RoomStreet(
  id: 'r',
  points: const [(150, 10)],
  walk: walk,
  crossings: false,
  rails: rails,
  pieces: pieces,
).withLanes(forward: lanes, backward: lanes, lane: 3.5);

/// The upward faces of the meshes in a read-back .glb whose names [name]
/// takes, to ask how high they are anywhere.
class _Faces {
  _Faces(Node root, bool Function(String) name) {
    void walk(Node n, Matrix4 parent) {
      final world = parent * n.local;
      final m = n.mesh;
      if (m != null && name(n.name)) {
        for (var i = 0; i + 2 < m.indices.length; i += 3) {
          Vector3 at(int k) {
            final v = m.indices[i + k] * 3;
            return world.transformed3(
              Vector3(m.positions[v], m.positions[v + 1], m.positions[v + 2]),
            );
          }

          final a = at(0), b = at(1), c = at(2);
          final up = (b - a).cross(c - a);
          if (up.y.abs() < 1e-7 || up.y.abs() / up.length < 0.3) continue;
          _tris.add((a, b, c));
          final t = _tris.length - 1;
          for (
            var x = _k([a.x, b.x, c.x], math.min);
            x <= _k([a.x, b.x, c.x], math.max);
            x++
          ) {
            for (
              var z = _k([a.z, b.z, c.z], math.min);
              z <= _k([a.z, b.z, c.z], math.max);
              z++
            ) {
              (_at[(x, z)] ??= []).add(t);
            }
          }
        }
      }
      for (final c in n.children) {
        walk(c, world);
      }
    }

    walk(root, Matrix4.identity());
  }
  final _tris = <(Vector3, Vector3, Vector3)>[];
  final _at = <(int, int), List<int>>{};
  static int _k(List<double> v, double Function(double, double) f) =>
      v.reduce(f).floor();

  /// The widest hair of daylight between two faces that touch: how far a
  /// corner of one lies over or under another it stands on.
  double get crack {
    var worst = 0.0;
    for (final (a, b, c) in _tris) {
      for (final p in [a, b, c]) {
        final hi = _over(p.x, p.z, math.max), lo = _over(p.x, p.z, math.min);
        worst = math.max(worst, hi! - lo!);
      }
    }
    return worst;
  }

  /// The highest face over ([x], [z]) (null: none).
  double? top(double x, double z) => _over(x, z, math.max);

  double? _over(double x, double z, double Function(double, double) pick) {
    double? best;
    for (final t in _at[(x.floor(), z.floor())] ?? const <int>[]) {
      final (a, b, c) = _tris[t];
      final den = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
      if (den.abs() < 1e-12) continue;
      final u = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / den;
      final v = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / den;
      final w = 1 - u - v;
      if (u < -1e-4 || v < -1e-4 || w < -1e-4) continue;
      final y = u * a.y + v * b.y + w * c.y;
      best = best == null ? y : pick(best, y);
    }
    return best;
  }
}

Future<({Node node, List<Map> roads, Map json})> _export(RoomDesign d) async {
  final Uint8List glb = exportRoomGlb(d);
  final j = glbJson(glb);
  return (
    node: await loadGltf(glb),
    roads: ((j['extras']! as Map)['roads'] as List).cast<Map>(),
    json: j,
  );
}

bool _street(String n) =>
    n.startsWith('street_') &&
    !n.startsWith('street_rails') &&
    !n.endsWith('_shine');

/// The most the exported road of street 0 is off its bank anywhere on
/// its road (metres), and the steepest it leans (degrees).
(double, double) _offBank(RoomDesign d, _Faces f) {
  final net = streetNetOf(d);
  var worst = 0.0, most = 0.0;
  for (var s = 0.6; s < net.length(0) - 0.6; s += 0.37) {
    final (x, z, fx, fz) = net.frameAt(0, s);
    final sc = net.sectionAt(0, s);
    double y(double o) => f.top(x - fz * o, z + fx * o)!;
    final mid = streetSurfaceAt(d, net, 0, s);
    final t = math.tan(net.bankAt(0, s) * math.pi / 180);
    for (var o = -sc.left + 0.1; o < sc.right - 0.1; o += 0.45) {
      worst = math.max(worst, (y(o) - (mid - o * t)).abs());
    }
    final l = y(-sc.left + 0.2), r = y(sc.right - 0.2);
    most = math.max(
      most,
      math.atan((l - r).abs() / (sc.left + sc.right - 0.4)) * 180 / math.pi,
    );
  }
  return (worst, most);
}

void main() {
  const straight = RoadPiece(length: 15);

  test('saved with the design; a level piece saves as it always did', () {
    final p = _curve(8).copyWith(bankEase: 20);
    expect(RoadPiece.fromJson(p.toJson()), p);
    expect(_curve(0).toJson().keys, isNot(contains('bank')));
    expect(_curve(0).toJson().keys, isNot(contains('bankEase')));
    expect(_curve(30).fitted.bank, RoadPiece.maxBank);
    expect(const RoadPiece(bank: 6).fitted.bank, 0, reason: 'a straight');
  });

  test('eased in and out; held through curves the same way', () {
    final d = _area([
      _road([straight, _curve(10), straight]),
    ]);
    final net = streetNetOf(d);
    final from = 15.0, to = 15 + 40 * math.pi / 2;
    expect(net.bankAt(0, from), closeTo(0, 1e-6));
    expect(net.bankAt(0, from + 7.5), closeTo(5, 1e-6));
    expect(net.bankAt(0, from + 15), closeTo(10, 1e-6));
    expect(net.bankAt(0, (from + to) / 2), closeTo(10, 1e-6));
    expect(net.bankAt(0, to), closeTo(0, 1e-6));
    expect(net.bankAt(0, to + 5), 0);
    // (A right turn: its right side the lower; a left turn, its left.)
    expect(net.tilt(0, 45, 3), lessThan(0));
    RoomStreet two(double angle) => _road([
      straight,
      _curve(10).copyWith(angle: 40),
      _curve(6).copyWith(angle: angle),
      straight,
    ]);
    final joint = 15 + 40 * 40 * math.pi / 180;
    expect(
      streetNetOf(_area([two(40)])).bankAt(0, joint),
      closeTo(6, 1e-6),
      reason: 'the same way: held at the lesser',
    );
    expect(
      streetNetOf(_area([two(-40)])).bankAt(0, joint),
      closeTo(0, 1e-6),
      reason: 'an S: level between them',
    );
  });

  for (final (what, pieces, walk, lanes) in [
    ('plain', [straight, _curve(12), straight], 0.0, 1),
    ('with pavements', [straight, _curve(8), straight], 2.0, 1),
    ('four lanes', [straight, _curve(12), straight], 0.0, 2),
    ('climbing', [straight, _curve(10, rise: 5), straight], 0.0, 1),
    ('falling', [straight, _curve(10, rise: -4), straight], 1.5, 1),
  ]) {
    test('in the .glb, $what: road, land and lanes lean as one', () async {
      final d = _area([_road(pieces, walk: walk, lanes: lanes)]);
      final e = await _export(d);
      final net = streetNetOf(d);
      final road = _Faces(e.node, _street);
      final (worst, most) = _offBank(d, road);
      final bank = pieces[1].bank;
      printOnFailure('off by $worst m, leans $most');
      expect(worst, lessThan(0.03));
      expect(most, closeTo(bank, 0.4));
      // (Its asphalt and its painted lines: no daylight between them.)
      final laid = _Faces(
        e.node,
        (n) =>
            n == 'street_ground_phAsphalt' ||
            n.startsWith('street_street_paint') && !n.endsWith('_shine'),
      );
      expect(laid.crack, lessThan(0.001));
      // The land beside it meets it (no gap, no wall) and never comes
      // through it.
      final land = _Faces(e.node, (n) => n == 'floor');
      var gap = 0.0, through = 0.0;
      for (var s = 1.0; s < net.length(0) - 1; s += 0.7) {
        final (x, z, fx, fz) = net.frameAt(0, s);
        final sc = net.sectionAt(0, s);
        for (final sg in const [-1.0, 1.0]) {
          final edge = (sg > 0 ? sc.right : sc.left) + walk;
          double? at(_Faces f, double o) =>
              f.top(x - fz * o * sg, z + fx * o * sg);
          final out = at(land, edge + 0.15);
          final rim = at(road, edge - 0.05);
          if (out == null || rim == null) {
            fail('nothing at the edge, $s m along');
          }
          final kerb = walk > 0 ? d.streets.single.kerb : streetLift;
          gap = math.max(gap, (out - (rim - kerb)).abs());
          for (var o = 0.0; o < edge; o += edge - o < 0.7 ? 0.03 : 0.5) {
            final l = at(land, o), r = at(road, o);
            if (l != null && r != null) through = math.max(through, l - r);
          }
        }
      }
      printOnFailure('gap $gap, through $through');
      expect(gap, lessThan(0.09));
      expect(through, lessThan(0.025));
      // What a game reads: the bank along it, each lane on the road.
      final r = e.roads.single;
      final data = r['bank'] as Map;
      expect(data['most'], closeTo(bank, 0.1));
      expect((data['degrees'] as List).length, (data['s'] as List).length);
      expect(((r['pieces'] as List)[1] as Map)['bank'], bank);
      for (final lane in (r['lanes'] as List).cast<Map>()) {
        for (final p in (lane['points'] as List).cast<List>().skip(1)) {
          final y = road.top(
            (p[0] as num).toDouble(),
            (p[2] as num).toDouble(),
          );
          if (y != null) expect(y, closeTo(p[1] as num, 0.03));
        }
      }
    });
  }

  test('on a bridge: deck, parapets and guardrails lean with it', () async {
    final d = _area([
      _road([
        const RoadPiece(length: 30, rise: 4),
        _curve(9, bridge: true),
        const RoadPiece(length: 20, rise: -2),
      ], rails: StreetRails.both),
    ]);
    final e = await _export(d);
    final net = streetNetOf(d);
    final deck = _Faces(e.node, (n) => _street(n) && !n.endsWith('_concrete'));
    final (worst, most) = _offBank(d, deck);
    expect(worst, lessThan(0.04));
    expect(most, closeTo(9, 0.4));
    final all = _Faces(e.node, (n) => n.startsWith('street_bridge'));
    const s = 30 + 40 * math.pi / 4;
    final (x, z, fx, fz) = net.frameAt(0, s);
    final (l, r) = bridgeEdges(net, 0, s);
    double top(double o) => all.top(x - fz * o, z + fx * o)!;
    final left = top(-l + bridgeParapetWidth / 2);
    final right = top(r - bridgeParapetWidth / 2);
    final t = math.tan(9 * math.pi / 180);
    expect(left - right, closeTo((l + r - bridgeParapetWidth) * t, 0.05));
    final rails = ((e.roads.single['rails']) as List).cast<Map>();
    double foot(String side) {
      final run = rails.firstWhere((q) => q['side'] == side);
      final ss = (run['s'] as List).cast<num>();
      final k = ss.indexWhere((v) => v >= s);
      return (((run['points'] as List)[k] as List)[1] as num).toDouble();
    }

    expect(foot('left') - foot('right'), closeTo((7 + 0.9) * t, 0.05));
  });

  test('a street running onto it meets its edge, both sides', () async {
    for (final outside in const [true, false]) {
      final base = _area([
        _road([straight, _curve(10), straight]),
      ]);
      final n0 = streetNetOf(base);
      const s = 15 + 40 * math.pi / 4;
      final (x, z, fx, fz) = n0.frameAt(0, s);
      final sg = outside ? -1.0 : 1.0;
      (double, double) cell(double o) => (
        (x - fz * o * sg + base.widthM / 2) / RoomDesign.cell,
        (z + fx * o * sg + base.depthM / 2) / RoomDesign.cell,
      );
      (int, int) c(double o) {
        final (a, b) = cell(o);
        return (a.round(), b.round());
      }

      final d = base.copyWith(
        streets: [
          base.streets.single,
          RoomStreet(
            id: 'side',
            points: [c(0), c(26)],
            walk: 0,
            crossings: false,
          ),
        ],
      );
      final e = await _export(d);
      final f = _Faces(e.node, _street);
      final net = streetNetOf(d);
      final (worst, _) = _offBank(d, f);
      expect(worst, lessThan(0.04), reason: 'the banked road is left whole');
      // No step driving off it onto the street.
      var step = 0.0;
      double? was;
      for (var o = 0.0; o < 24; o += 0.1) {
        final (sx, sz, _, _) = net.frameAt(1, o);
        final y = f.top(sx, sz)!;
        if (was != null) step = math.max(step, (y - was).abs());
        was = y;
      }
      expect(step, lessThan(0.024), reason: 'outside $outside');
      final marks = (e.roads.last['marks'] as List).cast<Map>();
      expect(marks.where((m) => m['kind'] == 'heightGap'), isEmpty);
    }
  });

  test('a closed road\'s pieces stand on it, leaning with it', () async {
    final d = _area(
      [
        _road([straight, _curve(12), straight]),
      ],
      closures: const [RoomClosure(id: 'shut', street: 'r', at: 0.5)],
    );
    final e = await _export(d);
    final road = _Faces(e.node, _street);
    final pieces = closureLayout(d).single.pieces;
    expect(pieces, isNotEmpty);
    final nodes = (e.json['nodes'] as List).cast<Map>();
    for (final p in pieces) {
      final n = nodes.firstWhere((q) => q['name'] == 'obj_${p.id}');
      final at = (n['translation'] as List).cast<num>();
      final y = road.top(at[0].toDouble(), at[2].toDouble());
      if (y != null) expect(at[1], closeTo(y, 0.04));
      final q = (n['rotation'] as List).cast<num>();
      // (How far its own up leans.)
      final up = 1 - 2 * (q[0] * q[0] + q[2] * q[2]);
      expect(math.acos(up) * 180 / math.pi, closeTo(12, 0.1));
    }
  });
}
