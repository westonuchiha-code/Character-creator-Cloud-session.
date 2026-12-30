// The lines a game stops cars by along its roads and tracks (`roads`'
// rails, parapets, tunnel walls, faces and piers, `tracks`' barriers and
// gantries), read back from the .glb: none is in a lane at a car's width
// and height, and where a wall is drawn there is a line, with no gap
// between two a car slips through.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Matrix4, Node, Vector3;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_faces.dart';

const _bend = RoadPieceKind.curve;

/// A wall's line: its points along its foot, how high it stands at each,
/// how far it reaches to both sides of the line.
typedef _Line = ({
  String what,
  List<Vector3> at,
  List<double> high,
  double half,
});

Vector3 _v(Object? p) {
  final l = (p! as List).cast<num>();
  return Vector3(l[0].toDouble(), l[1].toDouble(), l[2].toDouble());
}

List<double> _n(Object? l) => [
  for (final v in l! as List) (v as num).toDouble(),
];

/// Where [s] is on a street's middle line, and the way it goes there.
(Vector3, Vector3) _at(Map road, double s) {
  final c = road['centreLine'] as Map;
  final ss = _n(c['s']);
  final ps = [for (final p in c['points'] as List) _v(p)];
  var k = 1;
  while (k < ss.length - 1 && ss[k] < s) {
    k++;
  }
  final f = ((s - ss[k - 1]) / (ss[k] - ss[k - 1])).clamp(0.0, 1.0);
  final way = ps[k] - ps[k - 1]
    ..y = 0;
  return (ps[k - 1] + (ps[k] - ps[k - 1]) * f, way.normalized());
}

/// [soft]: the marker posts' too, which a car knocks flat.
List<_Line> _lines(Map extras, {bool soft = false}) {
  final out = <_Line>[];
  for (final r in (extras['roads'] as List? ?? const []).cast<Map>()) {
    for (final w in (r['rails'] as List).cast<Map>()) {
      final at = [for (final p in w['points'] as List) _v(p)];
      out.add((
        what: '${r['id']} rail ${w['side']} ${w['from']}-${w['to']}',
        at: at,
        high: [for (final _ in at) (w['height'] as num).toDouble()],
        half: 0.05,
      ));
    }
    for (final b in (r['bridges'] as List).cast<Map>()) {
      for (final w in (b['parapets'] as List).cast<Map>()) {
        final at = [for (final p in w['points'] as List) _v(p)];
        final ss = _n(w['s']);
        final t = (w['thickness'] as num).toDouble() / 2;
        // (Its points are along its inner foot: its middle.)
        final side = w['side'] == 'right' ? 1.0 : -1.0;
        out.add((
          what: '${b['id']} parapet ${w['side']} ${ss.first}-${ss.last}',
          at: [
            for (final (k, p) in at.indexed)
              () {
                final way = _at(r, ss[k]).$2;
                return p + Vector3(-way.z, 0, way.x) * (t * side);
              }(),
          ],
          high: [for (final _ in at) (w['height'] as num).toDouble()],
          half: t,
        ));
      }
      for (final p in (b['piers'] as List).cast<Map>()) {
        final at = _v(p['position']);
        out.add((
          what: '${b['id']} pier',
          at: [at, at],
          high: [for (var k = 0; k < 2; k++) (p['height'] as num).toDouble()],
          half: (p['size'] as num) / 2,
        ));
      }
    }
    for (final t in (r['tunnels'] as List? ?? const []).cast<Map>()) {
      final inside = (t['inside'] as List).cast<Map>();
      for (final side in const ['left', 'right']) {
        out.add((
          what: '${t['id']} tunnel wall $side',
          at: [
            for (final i in inside)
              () {
                final (c, way) = _at(r, (i['s'] as num).toDouble());
                final o =
                    (i[side] as num).toDouble() * (side == 'right' ? 1 : -1);
                return c + Vector3(-way.z, 0, way.x) * o;
              }(),
          ],
          high: [for (final _ in inside) (t['wall'] as num).toDouble()],
          half: 0,
        ));
      }
    }
    for (final f in (r['faces'] as List? ?? const []).cast<Map>()) {
      if (f['solid'] != true) continue;
      out.add((
        what: '${r['id']} face ${f['side']} ${f['where']} ${f['from']}',
        at: [for (final p in f['line'] as List) _v(p)],
        high: _n(f['height']),
        half: 0,
      ));
    }
  }
  for (final t in (extras['tracks'] as List? ?? const []).cast<Map>()) {
    for (final w in (t['barriers'] as List).cast<Map>()) {
      if (w['solid'] != true && !soft) continue;
      final at = [for (final p in w['points'] as List) _v(p)];
      out.add((
        what: '${t['id']} ${w['style']} ${w['side']} ${w['from']}-${w['to']}',
        at: at,
        high: [for (final _ in at) (w['height'] as num).toDouble()],
        half: (w['thickness'] as num) / 2,
      ));
    }
    if (((t['start'] as Map)['gantry']) case final Map g) {
      for (final p in g['legs'] as List) {
        out.add((
          what: '${t['id']} gantry leg',
          at: [_v(p), _v(p)],
          high: const [5, 5],
          half: ((g['legSize'] as List)[0] as num) / 2,
        ));
      }
    }
  }
  return out;
}

/// Every line's pieces by the four-metre squares they are in.
class _Walls {
  _Walls(this.lines) {
    for (final (i, l) in lines.indexed) {
      for (var k = 0; k + 1 < l.at.length; k++) {
        final a = l.at[k], b = l.at[k + 1];
        for (
          var x = ((math.min(a.x, b.x) - 2) / 4).floor();
          x <= ((math.max(a.x, b.x) + 2) / 4).floor();
          x++
        ) {
          for (
            var z = ((math.min(a.z, b.z) - 2) / 4).floor();
            z <= ((math.max(a.z, b.z) + 2) / 4).floor();
            z++
          ) {
            (_in[(x, z)] ??= []).add((i, k));
          }
        }
      }
    }
  }
  final List<_Line> lines;
  final _in = <(int, int), List<(int, int)>>{};

  /// The nearest line standing anywhere between [low] and [high] over
  /// ([x], [z]): how far its side is (within two metres), and which.
  (double, String)? near(
    double x,
    double z,
    double low,
    double high, {
    int? but,
  }) {
    (double, String)? best;
    for (final (i, k)
        in _in[((x / 4).floor(), (z / 4).floor())] ?? const <(int, int)>[]) {
      if (i == but) continue;
      final l = lines[i];
      final a = l.at[k], b = l.at[k + 1];
      final dx = b.x - a.x, dz = b.z - a.z;
      final q = dx * dx + dz * dz;
      final f = q < 1e-9
          ? 0.0
          : (((x - a.x) * dx + (z - a.z) * dz) / q).clamp(0.0, 1.0);
      final foot = a.y + (b.y - a.y) * f;
      if (foot > high) continue;
      if (foot + l.high[k] + (l.high[k + 1] - l.high[k]) * f < low) continue;
      final off =
          math.sqrt(
            math.pow(a.x + dx * f - x, 2) + math.pow(a.z + dz * f - z, 2),
          ) -
          l.half;
      if (off < (best?.$1 ?? 2)) best = (off, l.what);
    }
    return best;
  }
}

/// Every place on an upright face of the nodes [name] takes, a hand or
/// two apart.
Iterable<(Vector3, String)> _faces(
  Node root,
  bool Function(String) name,
) sync* {
  final todo = <(Node, Matrix4)>[(root, Matrix4.identity())];
  while (todo.isNotEmpty) {
    final (n, parent) = todo.removeLast();
    final world = parent * n.local;
    for (final c in n.children) {
      todo.add((c, world));
    }
    final m = n.mesh;
    if (m == null || !name(n.name)) continue;
    for (var i = 0; i + 2 < m.indices.length; i += 3) {
      final [a, b, c] = [
        for (var k = 0; k < 3; k++)
          world.transformed3(
            Vector3(
              m.positions[m.indices[i + k] * 3],
              m.positions[m.indices[i + k] * 3 + 1],
              m.positions[m.indices[i + k] * 3 + 2],
            ),
          ),
      ];
      final up = (b - a).cross(c - a);
      if (up.length < 1e-6 || up.y.abs() / up.length > 0.5) continue;
      final most = <double>[
        (b - a).length,
        (c - a).length,
        (c - b).length,
      ].reduce(math.max);
      final cut = math.max(1, (most / 0.35).ceil());
      for (var u = 0; u <= cut; u++) {
        for (var v = 0; v <= cut - u; v++) {
          yield (a + (b - a) * (u / cut) + (c - a) * (v / cut), n.name);
        }
      }
    }
  }
}

/// The ground, roads and decks as drawn, by the two-metre squares they
/// are in.
class _Floor {
  _Floor(Node root) {
    final todo = <(Node, Matrix4)>[(root, Matrix4.identity())];
    while (todo.isNotEmpty) {
      final (n, parent) = todo.removeLast();
      final world = parent * n.local;
      for (final c in n.children) {
        todo.add((c, world));
      }
      final m = n.mesh;
      if (m == null) continue;
      for (var i = 0; i + 2 < m.indices.length; i += 3) {
        final [a, b, c] = [
          for (var k = 0; k < 3; k++)
            world.transformed3(
              Vector3(
                m.positions[m.indices[i + k] * 3],
                m.positions[m.indices[i + k] * 3 + 1],
                m.positions[m.indices[i + k] * 3 + 2],
              ),
            ),
        ];
        final up = (b - a).cross(c - a);
        if (up.length < 1e-9 || up.y / up.length < 0.8) continue;
        for (
          var x = (math.min(a.x, math.min(b.x, c.x)) / 2).floor();
          x <= (math.max(a.x, math.max(b.x, c.x)) / 2).floor();
          x++
        ) {
          for (
            var z = (math.min(a.z, math.min(b.z, c.z)) / 2).floor();
            z <= (math.max(a.z, math.max(b.z, c.z)) / 2).floor();
            z++
          ) {
            (_in[(x, z)] ??= []).add((a, b, c));
          }
        }
      }
    }
  }
  final _in = <(int, int), List<(Vector3, Vector3, Vector3)>>{};

  /// The floor nearest [y] at ([x], [z]) that a wheel goes on to from
  /// there (up or down half a metre: where a slip road levels out beside
  /// a banked road there is a step between them), if there is one.
  double? from(double x, double y, double z) {
    double? best;
    for (final (a, b, c)
        in _in[((x / 2).floor(), (z / 2).floor())] ??
            const <(Vector3, Vector3, Vector3)>[]) {
      final den = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
      if (den.abs() < 1e-10) continue;
      final u = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / den;
      final v = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / den;
      if (u < -1e-3 || v < -1e-3 || u + v > 1.001) continue;
      final h = u * a.y + v * b.y + (1 - u - v) * c.y;
      if ((h - y).abs() > 0.5) continue;
      if (best == null || (h - y).abs() < (best - y).abs()) best = h;
    }
    return best;
  }
}

/// [d]'s lines against its lanes and what is drawn: what is wrong.
Future<({List<String> wrong, int lanes, int drawn})> _check(
  RoomDesign design, {
  void Function(Map extras)? change,
}) async {
  // (Without the chevron boards: signs out behind the edge, in the
  // barriers' own mesh.)
  final d = design.copyWith(
    tracks: [for (final t in design.tracks) t.copyWith(chevrons: false)],
  );
  final g = await exportedRoads(d);
  final extras = g.json['extras'] as Map;
  change?.call(extras);
  final walls = _Walls(_lines(extras));
  final all = _Walls(_lines(extras, soft: true));
  final floor = _Floor(g.node);
  final wrong = <String>[];
  void bad(String what, Vector3 at) => wrong.add(
    '$what at ${at.x.toStringAsFixed(2)}, ${at.y.toStringAsFixed(2)}, '
    '${at.z.toStringAsFixed(2)}',
  );
  var lanes = 0;
  // A car in the middle of each lane, wherever a whole one is on it.
  for (final r in g.roads) {
    for (final l in (r['lanes'] as List).cast<Map>()) {
      final cars = l['cars'];
      if (cars == null) continue;
      final [from, to] = _n(cars);
      final s = _n(l['s']);
      final ps = [for (final p in l['points'] as List) _v(p)];
      for (var k = 0; k + 1 < ps.length; k++) {
        final n = math.max(1, ((ps[k + 1] - ps[k]).length / 0.5).ceil());
        for (var j = 0; j < n; j++) {
          final at = s[k] + (s[k + 1] - s[k]) * j / n;
          if (at < from || at > to) continue;
          final p = ps[k] + (ps[k + 1] - ps[k]) * (j / n);
          lanes++;
          final w = walls.near(p.x, p.z, p.y + 0.35, p.y + 1.5);
          if (w != null && w.$1 < carRoomWide) {
            bad('lane ${l['id']}: ${w.$2} is ${w.$1.toStringAsFixed(2)} m', p);
          }
        }
      }
    }
  }
  // The whole width of a track, over its surface.
  final laid = trackLinesOf(d);
  for (final l in laid) {
    for (final q in l.samples) {
      if (q.gap) continue;
      for (var o = -q.width / 2 + 0.95; o <= q.width / 2 - 0.95; o += 0.5) {
        final (x, y, z) = q.at(o);
        lanes++;
        final w = walls.near(x, z, y + 0.35, y + 1.5);
        if (w != null && w.$1 < 0.9) {
          bad(
            'track: ${w.$2} is ${w.$1.toStringAsFixed(2)} m',
            Vector3(x, y, z),
          );
        }
      }
    }
  }
  // Each drawn wall at a car's bumper has its line.
  final net = streetNetOf(d);
  var drawn = 0;
  for (final (p, node) in _faces(
    g.node,
    (n) =>
        !n.contains('lamp') &&
        !n.contains('_ground_') &&
        (n.startsWith('street_rails') ||
            n.startsWith('street_bridge') ||
            n.startsWith('street_tunnel') && n.endsWith('_lining') ||
            n.startsWith('track_') && n.contains('barriers')),
  )) {
    // (Seen from each road it is beside: a car's bumper there.)
    final roads = <double>[];
    for (final i in net.streetsNear(p.x, p.z)) {
      final sp = net.spot(i, p.x, p.z);
      if (sp.s <= 0.05 || sp.s >= net.length(i) - 0.05) continue;
      final (lo, hi) = roadEdges(net, i, sp.s);
      if (sp.o < lo - 6 || sp.o > hi + 6) continue;
      final up = p.y - streetSurfaceAt(d, net, i, sp.s, sp.o.clamp(lo, hi));
      if (up > 0.4 && up < 0.7) roads.add(p.y - up);
    }
    for (final l in laid) {
      for (final q in l.samples) {
        final (x, _, z) = q.at(0);
        final dx = p.x - x, dz = p.z - z;
        if (dx * dx + dz * dz > math.pow(q.width / 2 + 1.2, 2)) continue;
        if ((dx * q.fx + dz * q.fz).abs() > 1) continue;
        final up =
            p.y -
            q.y((-dx * q.fz + dz * q.fx).clamp(-q.width / 2, q.width / 2));
        if (up > 0.4 && up < 0.7) roads.add(p.y - up);
      }
    }
    for (final y in roads) {
      drawn++;
      final w = all.near(p.x, p.z, y + 0.35, y + 1.5);
      // (A marker post stands 0.4 m behind its line.)
      if (w == null || w.$1 > 0.41) {
        bad('$node drawn, no line (${w?.$1.toStringAsFixed(2)} ${w?.$2})', p);
      }
    }
  }
  // A car leaving a road sideways where it has a rail or is a bridge or a
  // tunnel: it meets a line, or it is on another road.
  for (final (i, st) in net.streets.indexed) {
    final len = net.length(i);
    for (final right in const [false, true]) {
      final side = right ? 1.0 : -1.0;
      final railed =
          st.rails == StreetRails.both ||
          st.rails == (right ? StreetRails.right : StreetRails.left);
      double? from;
      for (var s = 3.0; s <= len; s += 0.25) {
        final walled =
            s < len - 3 &&
            (railed ||
                net.bridges(i).any((b) => s > b.$1 && s < b.$2) ||
                net.tunnels(i).any((t) => s > t.$1 && s < t.$2)) &&
            !st.railGaps.any(
              (g) =>
                  s > g.from - 0.5 &&
                  s < g.to + 0.5 &&
                  (g.side == StreetRails.both ||
                      (g.side == StreetRails.right) == right),
            );
        var out = false;
        if (walled) {
          final (lo, hi) = roadEdges(net, i, s);
          final (x, z, fx, fz) = net.frameAt(i, s);
          out = true;
          var y = streetSurfaceAt(d, net, i, s, (right ? hi : lo));
          final road = y;
          // (Where another street meets it the rail stops: not its own slip
          // road, or the road it is one of.)
          {
            final at = right ? hi + st.walk : lo - st.walk;
            final px = x - fz * at, pz = z + fx * at;
            for (final j in net.streetsNear(px, pz)) {
              if (j == i || net.slipOf(i) == j || net.slipOf(j) == i) continue;
              if (net.outerOf(j, px, pz) > 2.8) continue;
              final there = streetSurfaceAt(d, net, j, net.spot(j, px, pz).s);
              if ((there - road).abs() < 2) out = false;
            }
          }
          // (Across the open floor between a road and its slip road, as
          // far as it is drawn.)
          var open = true;
          var missing = 0;
          for (var o = 0.0; o < 14 && out; o += 0.2) {
            final at = (right ? hi : -lo) + o;
            final px = x - fz * at * side, pz = z + fx * at * side;
            if (open) {
              final on = floor.from(px, y, pz);
              if (on == null) {
                // (A wheel rolls over a crack at a step's foot.)
                open = ++missing < 3;
              } else {
                missing = 0;
                y = on;
              }
            }
            if (!open && o >= st.walk + 3) break;
            final foot = open ? y : road;
            final w = walls.near(px, pz, foot + 0.35, foot + 1.5);
            if (w != null && w.$1 < 0.3) out = false;
            for (final j in net.streetsNear(px, pz)) {
              if (j == i || !open) continue;
              final sp = net.spot(j, px, pz);
              if (sp.s <= 0.05 || sp.s >= net.length(j) - 0.05) continue;
              final (jl, jr) = roadEdges(net, j, sp.s);
              if (sp.o < jl || sp.o > jr) continue;
              final over = streetSurfaceAt(d, net, j, sp.s, sp.o) - y;
              if (over.abs() < 0.5) out = false;
            }
            if (px.abs() > d.widthM / 2 - 1 || pz.abs() > d.depthM / 2 - 1) {
              out = false;
            }
          }
        }
        if (out) {
          from ??= s;
        } else if (from != null) {
          // (Narrower than a car: 1.4 metres.)
          if (s - from > 1.4) {
            final (x, z, _, _) = net.frameAt(i, (from + s) / 2);
            bad(
              '${st.id} ${right ? 'right' : 'left'} open from '
              '${from.toStringAsFixed(1)} to ${s.toStringAsFixed(1)}',
              Vector3(x, 0, z),
            );
          }
          from = null;
        }
      }
    }
  }
  for (final l in laid) {
    for (final q in l.samples) {
      if (q.gap) continue;
      for (final right in const [false, true]) {
        if (!l.sideAt(q.piece, right: right).solid) continue;
        final side = right ? 1 : -1;
        final (x, _, z) = q.at((q.width / 2 + trackBarrierOut) * side);
        final y = q.y(q.width / 2 * side);
        final w = walls.near(x, z, y + 0.35, y + 1.5);
        if (w == null || w.$1 > 0.35) {
          bad('track ${right ? 'right' : 'left'} open', Vector3(x, y, z));
        }
      }
    }
  }
  return (wrong: wrong, lanes: lanes, drawn: drawn);
}

const _wide = RoomDesign(
  name: 'Wide',
  width: 360,
  depth: 360,
  floor: 'phGrass',
  outdoor: true,
);

RoomDesign _area(List<RoomStreet> streets) =>
    _wide.copyWith(terrain: () => RoomTerrain.flat(_wide), streets: streets);

RoomStreet _road(
  String id,
  List<RoadPiece> pieces, {
  (int, int) start = (160, 40),
  StreetRails rails = StreetRails.both,
  ViaductLook? viaduct,
  TunnelLook tunnel = const TunnelLook(),
  int lanes = 2,
}) => RoomStreet(
  id: id,
  points: [start],
  walk: 0,
  crossings: false,
  edges: true,
  rails: rails,
  viaduct: viaduct,
  tunnel: tunnel,
  pieces: pieces,
).withLanes(forward: lanes, backward: lanes, lane: 3.5);

RoomStreet _slip(RoadSlip slip, List<RoadPiece> pieces, {bool rail = true}) =>
    RoomStreet(
      id: 'off',
      points: const [(10, 10)],
      pieces: pieces,
      walk: 0,
      crossings: false,
      edges: true,
      rails: rail ? StreetRails.both : StreetRails.none,
      slip: slip,
    ).withLanes(forward: 1, backward: 0, lane: 3.5).fitted;

final _roads = <String, RoomDesign>{
  for (final look in [null, const ViaductLook(lit: true)])
    for (final rails in [StreetRails.none, StreetRails.both])
      '${look == null ? 'a bridge' : 'a viaduct'} banked round its bend, '
          'rails ${rails.name}': _area([
        _road('v', viaduct: look, rails: rails, const [
          RoadPiece(length: 40, rise: 6.4),
          RoadPiece(length: 30, bridge: true, rise: 1),
          RoadPiece(kind: _bend, radius: 60, angle: -80, bank: 8, bridge: true),
          RoadPiece(length: 30, bridge: true),
          RoadPiece(length: 40, rise: -7),
        ]),
      ]),
  for (final mouth in TunnelMouth.values)
    'a tunnel round an S curve, ${mouth.name}': _area([
      _road('t', tunnel: TunnelLook(mouth: mouth), const [
        RoadPiece(length: 24),
        RoadPiece(kind: _bend, radius: 40, angle: 60, rise: -2.2, tunnel: true),
        RoadPiece(kind: _bend, radius: 40, angle: -50, rise: 2, tunnel: true),
        RoadPiece(length: 24),
      ]),
    ]),
  'a mountain road and its hairpin': _area([
    _road(
      'm',
      lanes: 1,
      start: (160, 80),
      const [
        RoadPiece(
          length: 90,
          rise: 9,
          hill: RoadHill(side: HillSide.left, high: 7),
        ),
        RoadPiece(
          kind: _bend,
          radius: 15,
          angle: -180,
          bank: 8,
          rise: 3,
          hill: RoadHill(),
        ),
        RoadPiece(
          length: 90,
          rise: 9,
          hill: RoadHill(side: HillSide.right, high: 6),
        ),
      ],
    ),
  ]),
  for (final kind in SlipKind.values)
    for (final viaduct in [false, true])
      'a slip road ${kind.name} a banked ${viaduct ? 'viaduct' : 'bridge'}':
          _area([
            _road('h', viaduct: viaduct ? const ViaductLook() : null, const [
              RoadPiece(length: 34, rise: 4.4),
              RoadPiece(
                kind: _bend,
                radius: 60,
                angle: 60,
                bridge: true,
                bank: 5,
              ),
              RoadPiece(length: 34, rise: -4.4),
            ]),
            _slip(
              RoadSlip(
                street: 'h',
                at: 44,
                beside: 24,
                right: kind == SlipKind.off,
                kind: kind,
              ),
              [
                RoadPiece(
                  kind: _bend,
                  radius: 45,
                  angle: kind == SlipKind.off ? 40 : -40,
                  bridge: true,
                ),
                const RoadPiece(length: 34, rise: -4.4),
              ],
            ),
          ]),
  'a road parting in two on level ground': _area([
    _road('h', const [
      RoadPiece(length: 20),
      RoadPiece(kind: _bend, radius: 60, angle: -90, bank: 6, rise: 2),
      RoadPiece(length: 30),
    ]),
    _slip(const RoadSlip(street: 'h', at: 30, beside: 26), const [
      RoadPiece(kind: _bend, radius: 40, angle: 50, rise: -1.5),
      RoadPiece(length: 30),
    ]),
  ]),
};

/// A lap whose far side runs through the air, walled all the way.
final _sky = _wide.copyWith(
  terrain: () => RoomTerrain.flat(_wide),
  tracks: const [
    RoomTrack(
      id: 'o',
      x: 100,
      z: 130,
      width: 8,
      left: TrackSide.guardrail,
      right: TrackSide.concrete,
      sky: TrackSky(support: TrackSupport.pylons),
      pieces: [
        TrackPiece(length: 40),
        TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: -90),
        TrackPiece(length: 30, rise: 5, floats: true),
        TrackPiece(length: 10, floats: true, left: TrackSide.tyres),
        TrackPiece(length: 10, floats: true, right: TrackSide.fence),
        TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: -90),
        TrackPiece(length: 40),
        TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: -90),
        TrackPiece(length: 50),
        TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: -90),
      ],
    ),
  ],
);

/// Each kind of fault in [wrong] once (its numbers left out), with the
/// first of them.
Map<String, String> _kinds(List<String> wrong) {
  final out = <String, String>{};
  for (final w in wrong) {
    final kind = w
        .split(' at ')
        .first
        .split(' (')
        .first
        .replaceAll(RegExp(r'[\d.]+'), '#');
    out[kind] ??= w;
  }
  return out;
}

/// What is known to be wrong (CREATOR_PROBLEMS.md, 12-30): beside a slip
/// road. A fault put right is taken out here; a new one fails.
const _known = {
  // The end of a slip road's deck stands as a low step beside its road.
  'a slip road off a banked bridge': {
    'street_bridge_off_#_concrete drawn, no line',
  },
  'a slip road off a banked viaduct': {
    'street_bridge_off_#_concrete drawn, no line',
  },
  // No rail on a slip road's outer side, nor on its road just before it,
  // until the slip road is as wide as its lane.
  'a road parting in two on level ground': {
    'h right open from # to #',
    'off right open from # to #',
  },
};

void main() {
  for (final MapEntry(key: name, value: d) in {
    ..._roads,
    'a walled lap through the air': _sky,
    for (final d in roomSamples)
      if (d.streets.isNotEmpty || d.tracks.isNotEmpty) d.name: d,
  }.entries) {
    test('$name: no line in a lane, a line at every wall', () async {
      final r = await _check(d);
      expect(r.lanes, greaterThan(20));
      final kinds = _kinds(r.wrong);
      expect(kinds.keys.toSet(), _known[name] ?? const {}, reason: '$kinds');
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  // The check sees what it is for.
  test('a rail across the road is seen; a length of rail gone, too', () async {
    final d = _roads['a bridge banked round its bend, rails both']!;
    final across = _kinds(
      (await _check(
        d,
        change: (e) {
          final road = (e['roads'] as List).first as Map;
          final rail = (road['rails'] as List).first as Map;
          final other = (road['rails'] as List).last as Map;
          final p = (rail['points'] as List)[20] as List;
          final q = (other['points'] as List)[20] as List;
          (road['rails'] as List).add({
            ...rail,
            'points': [p, q],
          });
        },
      )).wrong,
    );
    expect(across.keys, contains(startsWith('lane ')));
    final gone = _kinds(
      (await _check(
        // (A road with nothing behind its rail: a bridge has its parapet.)
        _roads['a road parting in two on level ground']!,
        change: (e) {
          final road = (e['roads'] as List).first as Map;
          final rail = (road['rails'] as List).cast<Map>().firstWhere(
            (r) => r['side'] == 'left',
          );
          final ps = rail['points'] as List;
          // (Two pieces of it, two or three metres apart.)
          (road['rails'] as List).add({
            ...rail,
            'points': ps.sublist(ps.length ~/ 2 + 3),
          });
          rail['points'] = ps.sublist(0, ps.length ~/ 2);
        },
      )).wrong,
    );
    expect(gone.keys, contains('h left open from # to #'));
    expect(gone.keys, contains(startsWith('street_rails_h')));
  });

  test('a track\'s wall in its way is seen; one gone, too', () async {
    Map wall(Map e) =>
        (((e['tracks'] as List).first as Map)['barriers'] as List).first as Map;
    final across = _kinds(
      (await _check(
        _sky,
        change: (e) => wall(e)['points'] = [
          for (final p in wall(e)['points'] as List)
            [(p as List)[0], p[1], (p[2] as num) + 3],
        ],
      )).wrong,
    );
    expect(across.keys, contains(startsWith('track: ')));
    final gone = _kinds(
      (await _check(
        _sky,
        change: (e) =>
            (((e['tracks'] as List).first as Map)['barriers'] as List).removeAt(
              0,
            ),
      )).wrong,
    );
    expect(gone.keys, contains(contains(' open')));
    expect(gone.keys, contains(contains('drawn, no line')));
  });
}
