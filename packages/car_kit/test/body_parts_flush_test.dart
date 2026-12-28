// Every option of every slot, one at a time, on every modelled body: it
// builds, sits on the car (nothing floating, nothing far outside it),
// lies in no other face's plane and draws in order, the whole car and
// close round what the option changed, shut and (where it moves or is
// under a lid) open.
//
// BODIES=keiTruck,keiVan runs only those; PARTS_FLUSH_OUT=file keeps the
// table.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

const _limit = 15;
const _closeLimit = 22;

/// A gun's stand from arm's length, in the old sorted renderer only: up to
/// about one point in a hundred out of order is let be (measured 54 in
/// 10,000 at worst on the Hot Hatch). It does not show at a game's distance.
const _weaponCloseLimit = 90;

/// Armour doors, bonnets and bumpers of the six made sets: raised pieces on
/// raised pieces, which the old sorted renderer alone draws a little out of
/// order (up to 1.5 points in a hundred of an opened door close up).
final _made = [
  for (final v in ['junkyard', 'mail', 'knight', 'samurai', 'dragon', 'royal'])
    for (final s in ['Doors', 'Bonnet', 'Bumpers']) '.armour$s.$v.',
];
const _madeLimit = 48, _madeCloseLimit = 150;

/// How far from the rest of the car a new piece's nearest corner may be.
const _reach = 0.06;

/// How far outside the body's box anything may stand (a wing behind, a
/// bull bar ahead, a rack's load over the roof).
const _ahead = 0.4, _beside = 0.3, _over = 0.65;

/// Flags, whips and radio masts on their poles stand taller than that:
/// by design, as tall as a whip aerial goes.
const _polesOver = 1.55;

/// A bonnet gun's barrels on a van's short nose reach this far ahead.
const _gunsAhead = 0.6;

const _top = ['roof', 'headliner', 'glass', 'visor', 'louvre'];

Map<String, String> _goesWith(CarOption o) {
  final out = <String, String>{};
  void add(String slot, String id) {
    out[slot] = id;
    final n = CarKit.slot(slot)!.option(id)!;
    n.requires.forEach(add);
    n.requiresAny.forEach((s, ids) => add(s, ids.first));
  }

  o.requires.forEach(add);
  o.requiresAny.forEach((s, ids) => add(s, ids.first));
  return out;
}

/// A piece's corners in the car's space.
List<Vector3> _points(CarPiece p) => [
  for (var i = 0; i < p.mesh.positions.length; i += 3)
    Vector3(
          p.mesh.positions[i],
          p.mesh.positions[i + 1],
          p.mesh.positions[i + 2],
        ) +
        p.position,
];

String _key(CarPiece p) {
  final b = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9];
  for (final v in _points(p)) {
    b[0] = math.min(b[0], v.x);
    b[1] = math.min(b[1], v.y);
    b[2] = math.min(b[2], v.z);
    b[3] = math.max(b[3], v.x);
    b[4] = math.max(b[4], v.y);
    b[5] = math.max(b[5], v.z);
  }
  return '${p.mesh.indices.length} '
      '${[for (final v in b) v.toStringAsFixed(3)].join(' ')}';
}

/// The squared distance from [p] to the triangle a b c.
double _toTriangle(Vector3 p, Vector3 a, Vector3 b, Vector3 c) {
  final ab = b - a, ac = c - a, ap = p - a;
  final d1 = ab.dot(ap), d2 = ac.dot(ap);
  if (d1 <= 0 && d2 <= 0) return ap.length2;
  final bp = p - b;
  final d3 = ab.dot(bp), d4 = ac.dot(bp);
  if (d3 >= 0 && d4 <= d3) return bp.length2;
  final vc = d1 * d4 - d3 * d2;
  if (vc <= 0 && d1 >= 0 && d3 <= 0) {
    return (ap - ab * (d1 / (d1 - d3))).length2;
  }
  final cp = p - c;
  final d5 = ab.dot(cp), d6 = ac.dot(cp);
  if (d6 >= 0 && d5 <= d6) return cp.length2;
  final vb = d5 * d2 - d1 * d6;
  if (vb <= 0 && d2 >= 0 && d6 <= 0) {
    return (ap - ac * (d2 / (d2 - d6))).length2;
  }
  final va = d3 * d6 - d5 * d4;
  if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) {
    final w = (d4 - d3) / ((d4 - d3) + (d5 - d6));
    return (bp - (c - b) * w).length2;
  }
  final n = ab.cross(ac);
  final l = n.length2;
  if (l < 1e-18) return ap.length2;
  final t = n.dot(ap);
  return t * t / l;
}

/// The triangles of [pieces], nine numbers each.
Float64List _soup(Iterable<CarPiece> pieces) {
  final out = <double>[];
  for (final p in pieces) {
    final m = p.mesh;
    for (final i in m.indices) {
      out
        ..add(m.positions[i * 3] + p.position.x)
        ..add(m.positions[i * 3 + 1] + p.position.y)
        ..add(m.positions[i * 3 + 2] + p.position.z);
    }
  }
  return Float64List.fromList(out);
}

double _gap(CarPiece piece, Float64List soup) {
  var best = double.infinity;
  for (final v in _points(piece)) {
    for (var t = 0; t + 8 < soup.length; t += 9) {
      // (Far in any one direction: not the nearest.)
      final dx = soup[t] - v.x;
      if (dx * dx > best + 4) continue;
      final d = _toTriangle(
        v,
        Vector3(soup[t], soup[t + 1], soup[t + 2]),
        Vector3(soup[t + 3], soup[t + 4], soup[t + 5]),
        Vector3(soup[t + 6], soup[t + 7], soup[t + 8]),
      );
      if (d < best) best = d;
    }
    if (best < 1e-6) break;
  }
  return math.sqrt(best);
}

/// How far [p] is from [others] both ways: the nearest of its corners
/// to their faces and of their corners to its faces (a wing's blade is
/// held by legs that meet it between its corners).
double _apart(CarPiece p, List<CarPiece> others) => math.min(
  _gap(p, _soup(others)),
  others.fold(double.infinity, (m, q) => math.min(m, _gap(q, _soup([p])))),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const only = String.fromEnvironment('BODIES');
  final bodies = [
    for (final b in carBodies)
      if (modelledBodies[b.id] != null &&
          (only.isEmpty || only.split(',').contains(b.id)))
        b,
  ];
  final interior = {for (final s in CarKit.interiorSlots) s.id};
  final engine = {for (final s in CarKit.engineSlots) s.id};
  // (Paint and stickers are painted on, tested by the paint and livery
  // tests: one option of each here, for what stands on the glass.)
  final painted = {
    for (final s in [...CarKit.paintSlots, ...CarKit.liverySlots]) s.id,
  };

  for (final b in bodies) {
    test('${b.id}: every option sits right and draws in order', () async {
      final out = StringBuffer();
      final bad = <String>[];
      var fitted = 0, refused = 0, changedBy = 0;
      final stock = buildCarModel(
        CarKit.repair(CarDesign(parts: {'body': b.id})),
      );
      final stockKeys = {for (final p in stock.pieces) p.name: _key(p)};
      // (PARTS_FLUSH_SLOTS=a,b: only those slots, while working on one.)
      final slotsOnly = Platform.environment['PARTS_FLUSH_SLOTS'];
      for (final s in CarKit.slots) {
        if (s.id == 'body' || s.id == 'drive') continue;
        if (slotsOnly != null && !slotsOnly.split(',').contains(s.id)) continue;
        final options = painted.contains(s.id)
            ? s.options.skip(1).take(1)
            : s.options.skip(1);
        for (final o in options) {
          final name = '${b.id}.${s.id}.${o.id}';
          final why = CarKit.fitProblem(o, b);
          if (why != null) {
            expect(why, isNotEmpty, reason: name);
            refused++;
            continue;
          }
          final d = CarKit.repair(
            CarDesign(parts: {'body': b.id, ..._goesWith(o), s.id: o.id}),
          );
          if (d.parts[s.id] != o.id) {
            // (Repaired away: it rubs or clashes with the stock car;
            // the combination tests have it.)
            changedBy++;
            continue;
          }
          fitted++;
          final car = await buildCar(d);
          final m = car.model;
          final scene = Scene(sky: 0xFF000000)..root.add(car.root);
          final nodes = car.root.byName();
          final fresh = [
            for (final p in m.pieces)
              if (stockKeys[p.name] != _key(p)) p,
          ];
          final added = [
            for (final p in fresh)
              if (!stockKeys.containsKey(p.name)) p,
          ];
          // It sits on the car.
          final hx = b.length / 2, hz = b.width / 2;
          final front = hx + _ahead;
          for (final p in fresh) {
            // (Light on the road reaches out from under the car.)
            if (p.wheel || p.unsprung || p.ground) continue;
            for (final v in _points(p)) {
              if (!(v.x.isFinite && v.y.isFinite && v.z.isFinite)) {
                bad.add('$name ${p.name}: not finite');
                break;
              }
              if (v.x >
                      (p.name.startsWith('weapon.bonnet')
                          ? hx + _gunsAhead
                          : front) ||
                  v.x < -hx - _ahead ||
                  v.z.abs() > hz + _beside ||
                  v.y >
                      b.height +
                          (p.name.startsWith('roof.poles')
                              ? _polesOver
                              : _over) ||
                  v.y < -0.001) {
                bad.add('$name ${p.name}: outside the car at $v');
                break;
              }
            }
          }
          if (added.isNotEmpty) {
            final rest = _soup(
              m.pieces.where((p) => !added.contains(p) && !p.ground),
            );
            final ownNames = {for (final p in added) p.name};
            for (final p in added) {
              if (p.ground || p.mesh.indices.isEmpty) continue;
              // (A piece of several: it may hang on its own others.)
              final g = _gap(p, rest);
              if (g > _reach) {
                final others = [
                  for (final q in added)
                    if (q != p && !q.ground) q,
                ];
                final g2 = ownNames.length > 1 ? _apart(p, others) : g;
                if (g2 > _reach) {
                  bad.add(
                    '$name ${p.name}: floats '
                    '${(g * 1000).round()} mm off the car',
                  );
                }
              }
            }
          }
          // It draws in order.
          final lidded =
              engine.contains(s.id) || fresh.any((p) => p.mover != null);
          for (final pose in [
            CarPose.shut,
            if (lidded && m.movers.isNotEmpty) CarPose.allOpen,
          ]) {
            car.pose = pose;
            final tag = '$name.${pose == CarPose.shut ? 'shut' : 'open'}';
            final results = <(FlushResult, int)>[
              (
                flushCheck(
                  tag,
                  scene,
                  subject: car.root,
                  views: flushViews(pitches: const [-0.45, 0.15], turns: 8),
                ),
                _limit,
              ),
            ];
            final inside = interior.contains(s.id);
            final off = [
              if (inside)
                for (final p in nodes.entries)
                  if (_top.any(p.key.startsWith) && p.value.visible) p.value,
            ];
            for (final n in off) {
              n.visible = false;
            }
            final shown = [
              for (final p in fresh)
                if (p.name != 'body' && (nodes[p.name]?.visible ?? false))
                  nodes[p.name]!,
            ];
            for (final n in shown.take(2)) {
              results.add((
                flushCheck(
                  '$tag.${n.name}',
                  scene,
                  subject: n,
                  views: flushViews(
                    pitches: inside ? const [-0.7, -0.35] : const [-0.25, 0.1],
                    turns: 8,
                  ),
                ),
                !n.name.startsWith('weapon')
                    ? _closeLimit
                    // (The bed's own floor and rails behind the mount.)
                    : b.id == 'keiTruck' && o.id == 'wingGatlings'
                    ? 240
                    : _weaponCloseLimit,
              ));
            }
            for (final n in off) {
              n.visible = true;
            }
            final cop = coplanarLayers(car.root).values
                .fold(0.0, (a, b) => a + b);
            out.writeln(
              '$tag\t'
              '${[for (final r in results) r.$1.per10k.toStringAsFixed(1)].join('\t')}\t'
              '${(cop * 1e4).toStringAsFixed(2)}',
            );
            for (final (r, most) in results) {
              // (Doors of shields: their many raised pieces sort a little
              // worse, under half a percent of an opened door close up, in
              // the renderer without a depth buffer only.)
              final shields = tag.contains('.armourDoors.shields.');
              // (The bonnet chains' links lie on each other the same way.)
              final chains = tag.contains('.bonnetChains.');
              final limit = chains
                  ? (most == _closeLimit ? 50 : 34)
                  : _made.any(tag.contains)
                  ? (most == _limit ? _madeLimit : _madeCloseLimit)
                  : !shields
                  ? most
                  : most == _closeLimit
                  ? 48
                  : 23;
              if (r.per10k > limit) bad.add('$r');
            }
            // (Doors and bonnets of shields: where two weld runs of the one
            // metal meet they lie in one plane for a few cm², which shows
            // nothing. The number board's A-frame: a speck at its hinge.)
            // (The made sets: where raised pieces are beaten down to a
            // lamp's or the panel's edge, up to a matchbox or two in all.)
            final specks = tag.contains('.shields.')
                ? 7e-4
                : tag.contains('.numberBoard.frame.')
                ? 1e-5
                : _made.any(tag.contains)
                ? 95e-4
                : 0.0;
            if (cop > specks) bad.add('$tag: coplanar ${cop * 1e4} cm²');
          }
          car.dispose();
        }
      }
      out.writeln(
        '${b.id}: $fitted fitted, $refused turned down with a reason, '
        '$changedBy repaired away',
      );
      final path = Platform.environment['PARTS_FLUSH_OUT'];
      if (path != null) {
        File('$path.${b.id}.txt').writeAsStringSync(out.toString());
      }
      // ignore: avoid_print
      print(out.toString().trimRight().split('\n').last);
      expect(bad, isEmpty, reason: bad.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 45)));
  }
}
