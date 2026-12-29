// What a game reads of an area's ramps, closed roads and shortcuts
// (master list 10j5, step 3): the .glb's file extras `ramps`, `closures`
// and `shortcuts` (apps/character_creator/EXPORTS.md "Ramps, closed roads
// and shortcuts"), and each road's `closures` and `shortcuts` (road
// _data.dart's entries, linked here). Nothing here decides how a game
// plays them: the jump data is worked out at a range of speeds, and what
// does not work well is marked, not hidden.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Matrix4, Vector3;

import 'build.dart';
import 'catalogue.dart';
import 'design.dart';
import 'rules.dart' show objectPlacement;
import 'street_objects.dart' show rampSpecOf;

List<double> _p3(double x, double y, double z) => [
  round4(x),
  round4(y),
  round4(z),
];

/// The speeds a ramp's landings are worked out at (m/s): about 30 to
/// 110 km/h.
const rampSpeeds = [8.0, 12.0, 16.0, 20.0, 25.0, 30.0];

/// Gravity the jumps are worked out with (m/s²).
const rampGravity = 9.81;

/// What a game needs of [d]'s ramps: each one's node, its foot and lip
/// (world points), the lip's height over the ground, the angle it leaves
/// at, the way it leaves, the width a car can use, and where a car
/// leaving its lip at each of [rampSpeeds] (no air drag) lands, how far
/// and how long in the air, and whether that is clear: marked where it
/// comes down on a building or past the area's edge.
List<Map<String, Object?>> rampGameData(RoomDesign d) {
  final out = <Map<String, Object?>>[];
  final hw = d.widthM / 2, hd = d.depthM / 2;
  for (final o in d.objects) {
    final spec = rampSpecOf(o.type);
    final t = roomObjectType(o.type);
    if (spec == null || t == null) continue;
    final (x, y, z, turned) = objectPlacement(d, o);
    // (Jumped from any of its sides: each a ramp of its own.)
    for (var way = 0; way < spec.ways; way++) {
      final yaw = turned + way * 2 * math.pi / spec.ways;
      final fx = math.sin(yaw), fz = math.cos(yaw);
      final lip = Vector3(x + fx * spec.lipZ, y + spec.lip, z + fz * spec.lipZ);
      final foot = Vector3(
        x + fx * spec.foot,
        groundHeight(d, x + fx * spec.foot, z + fz * spec.foot),
        z + fz * spec.foot,
      );
      final a = spec.angle * math.pi / 180;
      final landings = <Map<String, Object?>>[];
      final blocked = <double>[], off = <double>[];
      for (final v in rampSpeeds) {
        final vh = v * math.cos(a), vy = v * math.sin(a);
        var tt = 0.0;
        var at = lip.clone();
        String? hit;
        String? building;
        var peak = lip.y;
        while (tt < 8) {
          tt += 0.02;
          at = Vector3(
            lip.x + fx * vh * tt,
            lip.y + vy * tt - rampGravity / 2 * tt * tt,
            lip.z + fz * vh * tt,
          );
          peak = math.max(peak, at.y);
          if (at.x.abs() > hw || at.z.abs() > hd) {
            hit = 'areaEdge';
            break;
          }
          for (final b in d.buildings) {
            if (buildingInsideAny(d, b, at.x, at.z) > 0) {
              hit = 'building';
              building = b.id;
              break;
            }
          }
          if (hit != null) break;
          if (tt > 0.05 && at.y <= groundHeight(d, at.x, at.z)) {
            at.y = groundHeight(d, at.x, at.z);
            break;
          }
        }
        final dx = at.x - lip.x, dz = at.z - lip.z;
        if (hit == 'building') blocked.add(v);
        if (hit == 'areaEdge') off.add(v);
        landings.add({
          'speed': v,
          'speedKmh': (v * 3.6).round(),
          'at': _p3(at.x, at.y, at.z),
          'distance': round4(math.sqrt(dx * dx + dz * dz)),
          'airtime': round4(tt),
          'peak': round4(peak - lip.y),
          'clear': hit == null,
          'blockedBy': ?hit,
          'building': ?building,
        });
      }
      final states = t.tags.stateList ?? const <String>[];
      out.add({
        'node': 'obj_${o.id}',
        'object': o.type,
        'label': t.label,
        if (spec.ways > 1) 'side': way,
        'foot': _p3(foot.x, foot.y, foot.z),
        'lip': _p3(lip.x, lip.y, lip.z),
        'lipHeight': round4(lip.y - groundHeight(d, lip.x, lip.z)),
        'angle': round4(spec.angle),
        'width': round4(spec.width),
        'direction': [round4(fx), 0, round4(fz)],
        'yaw': round4((yaw * 180 / math.pi + 360) % 360),
        'gravity': rampGravity,
        // (A ramp knocked down is no ramp: the states it still jumps in.)
        if (states.isNotEmpty)
          'jumpsIn': [
            for (final s in states)
              if (s != 'broken') s,
          ],
        'landings': landings,
        'marks': [
          if (blocked.isNotEmpty)
            {
              'kind': 'landingBlocked',
              'speeds': blocked,
              'note':
                  'at ${blocked.map((v) => '${(v * 3.6).round()}').join(', ')} '
                  'km/h a car leaving it hits or comes down on a building',
            },
          if (off.isNotEmpty)
            {
              'kind': 'landsOffArea',
              'speeds': off,
              'note':
                  'at ${off.map((v) => '${(v * 3.6).round()}').join(', ')} '
                  'km/h a car leaving it lands past the area\'s edge',
            },
        ],
      });
    }
  }
  return out;
}

/// What a game needs of [d]'s closed roads: each one's street, where
/// along it (s) and where it stands, the road's way and width there, the
/// pieces' nodes across it, and its marks.
List<Map<String, Object?>> closureGameData(RoomDesign d) => [
  for (final c in closureLayout(d))
    {
      'id': c.closure.id,
      'kind': c.closure.kind.name,
      'label': c.closure.kind.label,
      'street': c.closure.street,
      's': round4(c.s),
      'at': _p3(c.at.$1, c.at.$2, c.at.$3),
      'way': [round4(c.way.$1), 0, round4(c.way.$2)],
      'width': round4(c.left + c.right),
      if (c.closure.gate) 'gate': true,
      'colourway': ?c.closure.colourway,
      'nodes': [for (final p in c.pieces) 'obj_${p.id}'],
      'pieces': [
        for (final p in c.pieces)
          {
            'node': 'obj_${p.id}',
            'object': p.object,
            'at': _p3(p.x, p.y, p.z),
            if (p.length > 0) 'length': round4(p.length),
          },
      ],
      'marks': [
        if (c.closure.gate &&
            c.closure.kind == ClosureKind.chainLink &&
            !c.pieces.any((p) => p.object == 'fcChainGate'))
          {
            'kind': 'noGate',
            'note': 'the road is too narrow here for the gate: a plain fence',
          },
        if (c.closure.kind == ClosureKind.crates)
          {
            'kind': 'gapsBetween',
            'note':
                'the stacks leave narrow gaps a person slips through, not a '
                'car',
          },
      ],
    },
];

/// The breakable entries of [d]'s closures' pieces (the .glb's
/// `breakables`, each with its `closure`).
List<Map<String, Object?>> closureBreakables(RoomDesign d) => [
  for (final c in closureLayout(d))
    for (final p in c.pieces)
      if (closurePieceType(p)?.tags.breaks case final b?)
        {
          'node': 'obj_${p.id}',
          'object': p.object,
          'closure': c.closure.id,
          ...b.toJson(),
        },
];

/// Where ([x], [z]) is nearest a road: the street's id, the station
/// along it, the point on its middle line and how far outside its road
/// ([x], [z]) is (0: on it). Null: no streets.
Map<String, Object?>? _nearestRoad(RoomDesign d, double x, double z) {
  if (!d.outdoor || d.streets.isEmpty) return null;
  final net = streetNetOf(d);
  var best = -1;
  var off = double.infinity;
  for (var i = 0; i < net.streets.length; i++) {
    final o = net.roadOf(i, x, z);
    if (o < off) {
      off = o;
      best = i;
    }
  }
  if (best < 0) return null;
  final sp = net.spot(best, x, z);
  final (cx, cz, _, _) = net.frameAt(best, sp.s);
  return {
    'street': net.streets[best].id,
    's': round4(sp.s),
    'road': _p3(cx, groundHeight(d, cx, cz), cz),
    'offRoad': round4(math.max(0, off)),
  };
}

/// Where segments [a]-[b] and [c]-[e] cross (x, z; null: they don't).
(double, double)? _cross(
  (double, double) a,
  (double, double) b,
  (double, double) c,
  (double, double) e,
) {
  final rx = b.$1 - a.$1, rz = b.$2 - a.$2;
  final sx = e.$1 - c.$1, sz = e.$2 - c.$2;
  final den = rx * sz - rz * sx;
  if (den.abs() < 1e-12) return null;
  final t = ((c.$1 - a.$1) * sz - (c.$2 - a.$2) * sx) / den;
  final u = ((c.$1 - a.$1) * rz - (c.$2 - a.$2) * rx) / den;
  if (t < 0 || t > 1 || u < 0 || u > 1) return null;
  return (a.$1 + rx * t, a.$2 + rz * t);
}

/// The middle of each building wall section that breaks under [root]
/// (world x, y, z) by its node's name, and its building's id.
Map<String, (Vector3, String?)> _wallSections(RoomPart root) {
  final out = <String, (Vector3, String?)>{};
  void walk(RoomPart p, Matrix4 parent, String? building) {
    final m = parent * Matrix4.compose(p.position, p.rotation, Vector3.all(1));
    final b = p.extras['building'] is Map
        ? (p.extras['building']! as Map)['id'] as String?
        : building;
    if (p.extras['breakWall'] != null) {
      final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
      void bounds(RoomPart q, Matrix4 qm) {
        final mm = qm * Matrix4.compose(q.position, q.rotation, Vector3.all(1));
        if (q.mesh case final mesh?) {
          final ps = mesh.positions;
          for (var i = 0; i + 2 < ps.length; i += 3) {
            final v = mm.transformed3(Vector3(ps[i], ps[i + 1], ps[i + 2]));
            lo.setValues(
              math.min(lo.x, v.x),
              math.min(lo.y, v.y),
              math.min(lo.z, v.z),
            );
            hi.setValues(
              math.max(hi.x, v.x),
              math.max(hi.y, v.y),
              math.max(hi.z, v.z),
            );
          }
        }
        for (final c in q.children) {
          bounds(c, mm);
        }
      }

      bounds(p, parent);
      if (lo.x < 1e8) out[p.name] = ((lo + hi)..scale(0.5), b);
      return;
    }
    for (final c in p.children) {
      walk(c, m, b);
    }
  }

  walk(root, Matrix4.identity(), null);
  return out;
}

/// What a game needs of [d]'s shortcuts (paths marked `shortcut`): each
/// one's points (world, on the ground), width and length; where it
/// leaves the roads and where it rejoins them (the nearest road to each
/// end, how far off the road that end is); how much shorter it is than
/// keeping to the road between them (when both ends are on one street);
/// and what stands in its way in order along it (fence panels, closed
/// roads' pieces, objects that break, buildings: with the wall sections
/// that break where it goes in and out, if the building has them).
/// Marked: an end that does not reach a road, a building in its way
/// with no walls that break.
List<Map<String, Object?>> shortcutGameData(RoomDesign d, RoomPart root) {
  if (!d.outdoor) return const [];
  final out = <Map<String, Object?>>[];
  final walls = d.paths.any((p) => p.shortcut) ? _wallSections(root) : null;
  for (final path in d.paths) {
    if (!path.shortcut || path.points.length < 2) continue;
    final pts = [for (final (x, z) in path.points) d.cellCentre(x, z)];
    final width = path.width * RoomDesign.cell;
    var length = 0.0;
    for (var k = 0; k + 1 < pts.length; k++) {
      length += math.sqrt(
        math.pow(pts[k + 1].$1 - pts[k].$1, 2) +
            math.pow(pts[k + 1].$2 - pts[k].$2, 2),
      );
    }
    final marks = <Map<String, Object?>>[];
    Map<String, Object?>? end((double, double) p, String which) {
      final r = _nearestRoad(d, p.$1, p.$2);
      if (r == null) {
        marks.add({
          'kind': 'noRoad',
          'end': which,
          'note': 'there is no road in the area for its $which to join',
        });
        return null;
      }
      if ((r['offRoad']! as num) > width / 2 + 3) {
        marks.add({
          'kind': 'endOffRoad',
          'end': which,
          'note':
              'its $which is ${(r['offRoad']! as num).toStringAsFixed(1)} m '
              'from the nearest road',
        });
      }
      return r;
    }

    final entry = end(pts.first, 'entry'), exit = end(pts.last, 'exit');
    // (Along the path: how far along each thing in its way is.)
    final blocks = <(double, Map<String, Object?>)>[];
    final seen = <String>{};
    void block(double along, Map<String, Object?> b) {
      if (seen.add(b['node']! as String)) {
        blocks.add((along, b));
      }
    }

    // (Points along it every 0.5 m, with how far along each is.)
    final samples = <(double, double, double)>[];
    var run = 0.0;
    for (var k = 0; k + 1 < pts.length; k++) {
      final a = pts[k], b = pts[k + 1];
      final l = math.sqrt(math.pow(b.$1 - a.$1, 2) + math.pow(b.$2 - a.$2, 2));
      final n = math.max(1, (l / 0.5).ceil());
      for (var i = 0; i < n; i++) {
        final f = i / n;
        samples.add((
          a.$1 + (b.$1 - a.$1) * f,
          a.$2 + (b.$2 - a.$2) * f,
          run + l * f,
        ));
      }
      run += l;
      // Fence panels it crosses.
      for (final fr in fenceLayout(d)) {
        for (final p in fr.panels) {
          final c = _cross(a, b, (p.a.$1, p.a.$3), (p.b.$1, p.b.$3));
          if (c == null) continue;
          final along =
              run -
              l +
              math.sqrt(math.pow(c.$1 - a.$1, 2) + math.pow(c.$2 - a.$2, 2));
          block(along, {
            'kind': 'fence',
            'node': 'obj_${p.id}',
            'object': p.object,
            'fence': fr.fence.id,
            'at': _p3(c.$1, groundHeight(d, c.$1, c.$2), c.$2),
          });
        }
      }
    }
    samples.add((pts.last.$1, pts.last.$2, run));
    double nearest(double x, double z) {
      var best = double.infinity;
      var at = 0.0;
      for (final (sx, sz, s) in samples) {
        final dd = math.sqrt(math.pow(sx - x, 2) + math.pow(sz - z, 2));
        if (dd < best) {
          best = dd;
          at = s;
        }
      }
      return best < width / 2 + 1.0 ? at : -1;
    }

    // Closed roads' pieces and objects that break, near its line.
    for (final c in closureLayout(d)) {
      for (final p in c.pieces) {
        final along = nearest(p.x, p.z);
        if (along < 0) continue;
        block(along, {
          'kind': 'closure',
          'node': 'obj_${p.id}',
          'object': p.object,
          'closure': c.closure.id,
          'at': _p3(p.x, p.y, p.z),
        });
      }
    }
    for (final o in d.objects) {
      if (roomObjectType(o.type)?.tags.breaks == null) continue;
      final (x, y, z, _) = objectPlacement(d, o);
      final along = nearest(x, z);
      if (along < 0) continue;
      block(along, {
        'kind': 'object',
        'node': 'obj_${o.id}',
        'object': o.type,
        'at': _p3(x, y, z),
      });
    }
    // Buildings it runs into: where it goes in and comes out, and the
    // wall sections that break there.
    for (final b in d.buildings) {
      double? into, outOf;
      for (final (x, z, s) in samples) {
        if (buildingInsideAny(d, b, x, z) > 0) {
          into ??= s;
          outOf = s;
        }
      }
      if (into == null) continue;
      final near = <String>[];
      for (final (s0) in [into, outOf!]) {
        final (sx, sz, _) = samples.firstWhere((q) => q.$3 == s0);
        String? best;
        var bd = 3.0;
        for (final e in walls!.entries) {
          if (e.value.$2 != b.id) continue;
          final dd = math.sqrt(
            math.pow(e.value.$1.x - sx, 2) + math.pow(e.value.$1.z - sz, 2),
          );
          if (dd < bd) {
            bd = dd;
            best = e.key;
          }
        }
        if (best != null && !near.contains(best)) near.add(best);
      }
      block(into, {
        'kind': 'building',
        'node': 'building_${b.id}',
        'building': b.id,
        'breakWalls': b.breakWalls.name,
        'walls': near,
        'from': round4(into),
        'to': round4(outOf),
      });
      if (b.breakWalls == BreakWalls.none || near.isEmpty) {
        marks.add({
          'kind': 'throughBuilding',
          'building': b.id,
          'note':
              'it runs through ${b.id}, whose walls ${near.isEmpty ? 'do not break where it meets them' : 'do not break'}: '
              'a car cannot get through',
        });
      }
    }
    blocks.sort((p, q) => p.$1.compareTo(q.$1));
    // (Keeping to the road between its ends, when both are on one
    // street: how far, and how much the shortcut saves.)
    final same =
        entry != null && exit != null && entry['street'] == exit['street'];
    final byRoad = same
        ? ((entry['s']! as num) - (exit['s']! as num)).abs().toDouble()
        : null;
    out.add({
      'id': path.id,
      'ground': path.ground,
      'width': round4(width),
      'length': round4(length),
      'points': [
        for (final (x, z) in pts)
          _p3(x, groundHeight(d, x, z) + RoomPath.lift, z),
      ],
      'entry': entry,
      'exit': exit,
      if (byRoad != null) 'byRoad': round4(byRoad),
      if (byRoad != null) 'saves': round4(byRoad - length),
      'blocks': [
        for (final (along, b) in blocks) {...b, 'along': round4(along)},
      ],
      'marks': marks,
    });
  }
  return out;
}

/// [roads] (road_data.dart's entries) with the closures and shortcuts on
/// each: `closures` (id and station) and `shortcuts` (id, and whether it
/// leaves or rejoins that road, and where).
List<Map<String, Object?>> linkRoads(
  List<Map<String, Object?>> roads,
  List<Map<String, Object?>> closures,
  List<Map<String, Object?>> shortcuts,
) => [
  for (final r in roads)
    {
      ...r,
      'closures': [
        for (final c in closures)
          if (c['street'] == r['id']) {'id': c['id'], 's': c['s']},
      ],
      'shortcuts': [
        for (final s in shortcuts)
          for (final which in const ['entry', 'exit'])
            if ((s[which] as Map?)?['street'] == r['id'])
              {'id': s['id'], 'end': which, 's': (s[which]! as Map)['s']},
      ],
    },
];
