// Road tunnels (road_tunnel.dart, tunnel_build.dart): any piece of a
// street in a tunnel, curved, climbing, banked, two lanes or four, its
// mouths in concrete or rock, the land closed over it. Everything is
// measured on the exported .glb read back.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Matrix4, Node, Vector3, loadGltf;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbFloats, glbUshorts;

/// 200 m of grass with [streets] on it, a hill [hill] metres high across
/// it.
RoomDesign _area(List<RoomStreet> streets, {double hill = 0, DayTime? time}) {
  final d = RoomDesign(
    name: 'Tunnels',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
    time: time,
  );
  final t = RoomTerrain.flat(d);
  for (var k = 0; k < t.nz; k++) {
    for (var i = 0; i < t.nx; i++) {
      final x = i * RoomTerrain.spacing - 50 - 14;
      final z = k * RoomTerrain.spacing - 50 + 2;
      final r = x * x / 900 + z * z / 420;
      t.heights[k * t.nx + i] = hill * math.exp(-r * r);
    }
  }
  return d.copyWith(terrain: () => t, streets: streets);
}

RoomStreet _road(
  List<RoadPiece> pieces, {
  double walk = 0,
  int lanes = 1,
  double median = 0,
  TunnelLook look = const TunnelLook(),
  String id = 'r',
  (int, int) start = (150, 14),
  int heading = 0,
}) => RoomStreet(
  id: id,
  points: [start],
  walk: walk,
  heading: heading,
  crossings: false,
  rails: StreetRails.both,
  tunnel: look,
  pieces: pieces,
).withLanes(forward: lanes, backward: lanes, lane: 3.5, median: median);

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

  /// Every face's height over ([x], [z]).
  List<double> all(double x, double z) {
    final out = <double>[];
    _over(x, z, (_, y) {
      out.add(y);
      return y;
    });
    return out;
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
      best = pick(best ?? y, y);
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

bool _land(String n) => !n.startsWith('street_') && !n.contains('sky');
bool _own(String n) =>
    n.startsWith('street_tunnel_') &&
    !n.contains('_mouth') &&
    !n.contains('_lamp') &&
    !n.endsWith('_under') &&
    !n.endsWith('_lining');

void main() {
  test('saved with the design; a piece not in one saves as it did', () {
    final s = _road(
      const [RoadPiece(length: 20), RoadPiece(length: 20, tunnel: true)],
      look: const TunnelLook(mouth: TunnelMouth.rock, light: TunnelLight.pink),
    );
    expect(RoomStreet.fromJson(s.toJson()), s);
    expect(s.copyWith(tunnel: const TunnelLook()), isNot(s));
    expect(s.pieces[0].toJson().containsKey('tunnel'), isFalse);
    expect(
      _road(const [RoadPiece(length: 20)]).toJson().containsKey('tunnel'),
      isFalse,
    );
  });

  RoadPiece curve(
    double angle, {
    double r = 34,
    double rise = 0,
    double b = 0,
  }) => RoadPiece(
    kind: RoadPieceKind.curve,
    radius: r,
    angle: angle,
    rise: rise,
    bank: b,
    tunnel: true,
  );
  for (final (what, d) in [
    (
      'two lanes, an S curve, falling and climbing under flat land',
      _area([
        _road([
          const RoadPiece(length: 16),
          curve(60, rise: -2.2),
          curve(-40, rise: 1.6),
          const RoadPiece(length: 14),
        ]),
      ]),
    ),
    (
      'four lanes banked 12 degrees through a hill, rock mouths',
      _area(hill: 13, [
        _road(
          [
            const RoadPiece(length: 14),
            curve(65, r: 55, b: 12),
            const RoadPiece(length: 14),
          ],
          lanes: 2,
          look: const TunnelLook(mouth: TunnelMouth.rock),
          start: (166, 6),
        ),
      ]),
    ),
    (
      'pavements and a median, straight, climbing through a hill',
      _area(hill: 9, [
        _road(
          const [
            RoadPiece(length: 25),
            RoadPiece(length: 40, tunnel: true, rise: 3),
            RoadPiece(length: 20),
          ],
          lanes: 2,
          median: 2,
          walk: 2,
          start: (128, 14),
        ),
      ]),
    ),
  ]) {
    test('$what: road whole, clear inside, closed over', () async {
      final g = await _export(d);
      final net = streetNetOf(d);
      final (a, b) = net.tunnels(0).single;
      final data = (g.roads.single['tunnels'] as List).single as Map;
      expect(data['mouths'], {'start': true, 'end': true});
      expect(data['clearance'], greaterThan(3.8));
      expect(g.roads.single['marks'], isEmpty);
      final road = _Faces(g.node, _own);
      final land = _Faces(g.node, _land);
      final mouth = _Faces(g.node, (n) => n.contains('_mouth_'));
      final lining = _Faces(g.node, (n) => n.endsWith('_lining'));
      final lamps = _Faces(g.node, (n) => n.endsWith('_lamps'));
      // (The kerbs' upright faces are not in it, their tops are.)
      var off = 0.0, low = double.infinity, cover = double.infinity;
      var inWay = 0, open = 0;
      for (var s = a - 3; s < b + 3; s += 0.41) {
        final (x, z, fx, fz) = net.frameAt(0, s);
        final t = tunnelSection(net, 0, s);
        final sc = net.sectionAt(0, s);
        for (var o = -t.left + 0.05; o < t.right; o += 0.33) {
          final px = x - fz * o, pz = z + fx * o;
          final y = streetSurfaceAt(d, net, 0, s, o);
          final roof = y + tunnelRoofAt(t, o);
          final within = s > a + 0.05 && s < b - 0.05;
          final onRoad = o > -sc.left + 0.02 && o < sc.right - 0.02;
          final median =
              (o - sc.divide).abs() < 1.05 && net.streets.single.median > 0;
          if (within) {
            final top = road.top(px, pz) ?? lining.all(px, pz).reduce(math.min);
            if (onRoad && !median) {
              off = math.max(off, (top - y).abs());
            }
            // Its arch over it, where the data says.
            final up = lining.all(px, pz).where((v) => v > y + 2).toList();
            if ((o - t.mid).abs() > t.half - 0.7) {
              // (By its walls: too steep to ask its height.)
            } else if (up.isEmpty) {
              open++;
            } else {
              low = math.min(low, up.reduce(math.min) - roof);
            }
          }
          // Nothing of the land or the mouths in the way, from three metres
          // before it to three metres past it.
          for (final v in [...land.all(px, pz), ...mouth.all(px, pz)]) {
            if (v > y + (onRoad ? 0.06 : 0.45) && v < roof - 0.09) inWay++;
          }
          // The hill (or the mouth's wall) over it all the way.
          if (within) {
            final over = math.max(
              land.top(px, pz) ?? -99,
              mouth.top(px, pz) ?? -99,
            );
            cover = math.min(cover, over - roof);
          }
        }
      }
      // (On a hill its climb turns a little by the mouths, within one of
      // its half-metre faces.)
      expect(off, lessThan(0.015), reason: 'road off its height');
      expect(road.crack, lessThan(0.2), reason: 'kerbs only');
      expect(open, 0, reason: 'no roof over it');
      expect(low, greaterThan(-0.09));
      expect(inWay, 0, reason: 'something in the tunnel');
      expect(cover, greaterThan(0.3), reason: 'hill not closed over it');
      // Lamps all along it, clear of every car.
      final at = (data['lamps'] as List).cast<Map>();
      expect(at.length, greaterThanOrEqualTo(((b - a) / 9).floor()));
      for (final l in at) {
        final [x, y, z] = (l['position'] as List).cast<num>();
        final under = lamps.top(x.toDouble(), z.toDouble());
        expect(under, isNotNull);
        expect(under, closeTo(y, 0.04));
        final sp = net.spot(0, x.toDouble(), z.toDouble());
        expect(y - streetSurfaceAt(d, net, 0, sp.s, sp.o), greaterThan(4));
      }
      // Every lane runs through it whole, on its road; no rail inside.
      for (final l in (g.roads.single['lanes'] as List).cast<Map>()) {
        for (final p in (l['points'] as List).cast<List>()) {
          final [x, y, z] = p.cast<num>();
          final sp = net.spot(0, x.toDouble(), z.toDouble());
          if (sp.s < a + 0.1 || sp.s > b - 0.1) continue;
          expect(road.top(x.toDouble(), z.toDouble()), closeTo(y, 0.03));
        }
      }
      for (final r in (g.roads.single['rails'] as List).cast<Map>()) {
        final [f, ...] = (r['s'] as List).cast<num>();
        final e = (r['s'] as List).last as num;
        expect(e < a + 0.5 || f > b - 0.5, isTrue, reason: 'rail inside');
      }
    });
  }

  test('a hill there already stays as it was over it', () {
    final d = _area(hill: 13, [
      _road(
        const [RoadPiece(length: 14), RoadPiece(length: 60, tunnel: true)],
        start: (128, 14),
      ),
    ]);
    final bare = d.copyWith(streets: const []);
    var seen = 0;
    for (var s = 30.0; s < 60; s += 2) {
      final (x, z, _, _) = streetNetOf(d).frameAt(0, s);
      final (i, k) = (
        (x + d.widthM / 2) / RoomDesign.cell,
        (z + d.depthM / 2) / RoomDesign.cell,
      );
      final was = soilAtGrid(bare, i, k);
      if (was < 8) continue;
      seen++;
      expect(soilAtGrid(d, i, k), closeTo(was, 1e-9));
    }
    expect(seen, greaterThan(3));
  });

  test('its own light: lit inside at noon and at night alike; drawn as it '
      'is in the .glb', () {
    List<int> middle(RoomDesign d) {
      final glb = exportRoomGlb(d);
      final j = glbJson(glb);
      final node = (j['nodes'] as List).cast<Map>().firstWhere(
        (n) => n['name'] == 'street_tunnel_r_0_lining',
      );
      final mesh = (j['meshes'] as List)[node['mesh'] as int] as Map;
      final prim = (mesh['primitives'] as List).single as Map;
      final at = prim['attributes'] as Map;
      final material = (j['materials'] as List)[prim['material'] as int] as Map;
      expect(material['extensions'], contains('KHR_materials_unlit'));
      final colours = glbUshorts(j, glbBin(glb), at['COLOR_0'] as int);
      final pos = glbFloats(j, glbBin(glb), at['POSITION'] as int);
      final per = colours.length ~/ (pos.length ~/ 3);
      final net = streetNetOf(d);
      final (a, b) = net.tunnels(0).single;
      return [
        for (var i = 0; i < pos.length ~/ 3; i++)
          if (net.spot(0, pos[i * 3], pos[i * 3 + 2]).s case final s
              when s > a + 16 && s < b - 16)
            colours[i * per],
      ];
    }

    RoomDesign at(DayTime t) => _area([
      _road(const [
        RoadPiece(length: 14),
        RoadPiece(length: 60, tunnel: true),
        RoadPiece(length: 14),
      ]),
    ], time: t);
    final noon = middle(at(DayTime.day));
    final night = middle(at(DayTime.night));
    expect(noon, isNotEmpty);
    expect(noon, night);
    // (Never black, and the lamps' pools on the walls.)
    expect(noon.reduce(math.min), greaterThan(1500));
    expect(noon.reduce(math.max), greaterThan(noon.reduce(math.min) * 2));
  });

  test('a road over it is held up; too low over it or joining inside is '
      'marked', () async {
    final under = _road(
      const [
        RoadPiece(length: 20),
        RoadPiece(length: 20, rise: -2.5),
        RoadPiece(length: 34, tunnel: true),
        RoadPiece(length: 20, rise: 2.5),
      ],
      start: (100, 4),
    );
    RoomStreet over(double rise) => _road(
      [
        RoadPiece(length: 34, rise: rise),
        const RoadPiece(length: 26),
        RoadPiece(length: 30, rise: -rise),
      ],
      id: 'o',
      start: (10, 116),
      heading: 90,
    );
    List<Map> marks(List<RoomStreet> s) =>
        ((glbJson(exportRoomGlb(_area(s)))['extras']! as Map)['roads'] as List)
            .cast<Map>()
            .firstWhere((r) => r['id'] == 'r')['marks']
            .cast<Map>()
            .toList();
    expect(marks([under, over(4)]), isEmpty);
    final low = marks([under, over(1)]);
    expect(low.single['kind'], 'thinRoof');
    expect(low.single['street'], 'o');
    // The road over it whole on its land.
    final d = _area([under, over(4)]);
    final g = await _export(d);
    final net = streetNetOf(d);
    final top = _Faces(g.node, (n) => n.startsWith('street_'));
    for (var s = 36.0; s < 58; s += 0.7) {
      final (x, z, _, _) = net.frameAt(1, s);
      expect(top.top(x, z), closeTo(streetSurfaceAt(d, net, 1, s), 0.03));
    }
    final side = _road(
      const [RoadPiece(length: 40)],
      id: 'side',
      start: (20, 116),
      heading: 90,
    );
    final flat = _road(
      const [RoadPiece(length: 30), RoadPiece(length: 50, tunnel: true)],
      start: (100, 4),
    );
    expect(marks([flat, side]).single['kind'], 'joinsInTunnel');
  });
}
