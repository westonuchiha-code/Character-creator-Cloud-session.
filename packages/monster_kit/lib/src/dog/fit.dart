// Fit markers for a dog's or a cat's moves: which of them bring a paw
// into its own body on this build, and how far, for a game to read.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../model.dart';
import 'spec.dart';

/// How deep a paw is in the body before it counts, and before it is
/// clearly seen (shares of the animal's size, `game`'s size slider).
const petPawYellow = 0.04, petPawRed = 0.08;

/// A paw's deepest place in the body in one move: which paw, how deep (a
/// share of the size) and when (seconds).
typedef PawDepth = ({String paw, double depth, double at});

/// The deepest any paw goes into the body in each of [m]'s moves (a dog
/// or a cat), by move id; a move that keeps them all out is not listed.
Map<String, PawDepth> petPawDepths(MonsterModel m) {
  final s = DogSpec(m.design);
  final bind = {for (final j in m.joints) j.name: j.bind};
  final paws = [
    for (final p in m.pieces)
      if (p.name.startsWith('paw')) (p.joint, _corners(p)),
  ];
  final z0 = s.trunk.point(-1, 0).z, z1 = s.trunk.point(1, 0).z;
  // (The body's section every so often along it: its middle, half its
  // height and half its width.)
  const cuts = 32;
  final sections = [
    for (var k = 0; k <= cuts; k++)
      () {
        final at = k / cuts * 2 - 1;
        final top = s.trunk.point(at, 0).y, low = s.trunk.point(at, math.pi).y;
        final wide = s.trunk.point(at, math.pi / 2).x.abs();
        return ((top + low) / 2, (top - low) / 2, wide);
      }(),
  ];
  final out = <String, PawDepth>{};
  for (final c in m.clips) {
    for (var i = 0; i < c.times.length; i += 2) {
      final world = _pose(m, bind, c, i);
      final body = [
        for (final j in const ['body', 'loin', 'chest'])
          (Matrix4.inverted(world[j]!), bind[j]! - bind['body']!),
      ];
      for (final (joint, corners) in paws) {
        for (final v in corners) {
          final p = world[joint]!.transformed3(v);
          for (final (back, from) in body) {
            final q = back.transformed3(p) + from;
            final f = (q.z - z0) / (z1 - z0);
            if (f < 0.08 || f > 0.92) continue;
            final (mid, tall, wide) = sections[(f * cuts).round()];
            final x = q.x / wide, y = (q.y - mid) / tall;
            final deep =
                (1 - math.sqrt(x * x + y * y)) * math.min(wide, tall) / s.u;
            if (deep > (out[c.id]?.depth ?? 0)) {
              out[c.id] = (paw: joint, depth: deep, at: c.times[i]);
            }
          }
        }
      }
    }
  }
  return out;
}

/// The file's `fitMarkers.moves` block for [m] (EXPORTS.md, Fit markers).
Map<String, Object?> petFitMarkers(MonsterModel m) {
  final u = DogSpec(m.design).u;
  final deep = petPawDepths(m);
  return {
    'moves': {
      'profile': 'moves',
      'version': 'fit-profile/1',
      'blocks': false,
      'clips': {
        for (final c in m.clips)
          if (deep[c.id] case final d? when d.depth > petPawYellow)
            c.id: {
              'marker': d.depth > petPawRed ? 'red' : 'yellow',
              'conflicts': [
                {
                  'code': 'pawInBody',
                  'level': d.depth > petPawRed ? 'red' : 'yellow',
                  'part': d.paw,
                  'into': 'body',
                  'mm': (d.depth * u * 1000).round(),
                  'share': double.parse(d.depth.toStringAsFixed(3)),
                  'at': double.parse(d.at.toStringAsFixed(2)),
                },
              ],
            }
          else
            c.id: {'marker': 'green', 'conflicts': const <Object?>[]},
      },
    },
  };
}

/// Every different corner of [p], in its joint's space.
List<Vector3> _corners(MonsterPiece p) {
  final seen = <(double, double, double)>{};
  final pos = p.mesh.positions;
  return [
    for (var i = 0; i + 2 < pos.length; i += 3)
      if (seen.add((pos[i], pos[i + 1], pos[i + 2])))
        Vector3(pos[i], pos[i + 1], pos[i + 2]),
  ];
}

Map<String, Matrix4> _pose(
  MonsterModel m,
  Map<String, Vector3> bind,
  MonsterClip c,
  int i,
) {
  final out = <String, Matrix4>{};
  for (final j in m.joints) {
    final r = c.rotations[j.name]!;
    final up = j.parent;
    final local = Matrix4.compose(
      up == null
          ? Vector3(
              c.rootPlace[i * 3],
              c.rootPlace[i * 3 + 1],
              c.rootPlace[i * 3 + 2],
            )
          : j.bind - bind[up]!,
      Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]),
      Vector3.all(1),
    );
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}
