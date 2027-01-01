// How the realistic bodies stand (`idle`): people of a person's build, at
// ease. The arms hang by their own weight close to the sides, a soft bend
// in the elbows, the palms to the thighs and the fingers loosely curled;
// the legs are all but straight, the weight settles over one foot and
// comes back over the other, and the chest rises and falls with the
// breath. (The base set's stand holds the arms out, as its big hands and
// short bodies need.) How far out the arms hang is found for each figure
// and what it wears, once for the whole loop ([hangAtEase]).
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'moves.dart';
import 'moves_body.dart';
import 'rig.dart';
import 'spacing.dart';

/// Two slow breaths, the weight over to one side and back.
const realisticIdleSeconds = 6.0;

/// [m], or for `idle` the realistic bodies' own.
Move realisticMove(Move m) => m.id == 'idle' ? _idle : m;

/// The shapes the hands have as they hang.
const realisticIdleHands = {'L': 'relaxed', 'R': 'relaxed'};

// Breath in at 1.2 and 4.2 s, out by 3 and 6.
List<(double, double, double, double)> _breath(
  double x,
  double y,
  double z, {
  double by = 1,
  double side = 0,
}) => [
  for (final (t, up, w) in const [
    (0.0, 0.0, 0.6),
    (1.3, 1.0, 1.0),
    (3.0, 0.0, -0.5),
    (4.3, 1.0, -1.0),
    (6.0, 0.0, 0.6),
  ])
    (t, x - by * up, y, z + side * w),
];

/// The arms of [clip] (a stand built for [rig]) hung at one angle for all
/// of it: the closest to the sides that is clear of the figure's body and
/// clothes at every moment. (Given room moment by moment, a hand hopped
/// out from a jacket's hem and back with each breath.)
AnimationClip hangAtEase(AnimationClip clip, Character rig) {
  restPose(rig);
  measureRoom(rig.root);
  final n = (clip.duration * 30).round();
  final times = [for (var i = 0; i <= n; i++) clip.duration * i / n];
  Quaternion turn(String joint, int i, double out) {
    final (x, y, z) =
        _idle.keys[(i * 2).clamp(0, _idle.keys.length - 1)].$2[joint]!;
    final side = joint.endsWith('L') ? 1.0 : -1.0;
    return euler(x, y, z + (joint.startsWith('upper') ? side * out : 0));
  }

  const arms = ['upperArmL', 'lowerArmL', 'upperArmR', 'lowerArmR'];
  bool clear(double out) {
    for (var i = 0; i < n; i += 6) {
      restPose(rig);
      clip.apply(times[i]);
      for (final a in arms) {
        rig.joints[a]!.rotation = turn(a, i, out);
      }
      if (armOverlap(rig.root, hipsWhole: true).$1 > 0.002) return false;
    }
    return true;
  }

  var out = 0.0;
  while (out < _mostOut && !clear(out)) {
    out += 1;
  }
  restPose(rig);
  // (Something wide at the sides: the arms as they were given room.)
  if (out >= _mostOut) return clip;
  final own = {for (final a in arms) rig.joints[a]!};
  return AnimationClip(
    clip.name,
    [
      for (final c in clip.channels)
        if (c.path != AnimPath.rotation || !own.contains(c.target)) c,
      for (final a in arms)
        Channel(
          rig.joints[a]!,
          AnimPath.rotation,
          Float32List.fromList(times),
          Float32List.fromList([
            for (var i = 0; i <= n; i++)
              if (turn(a, i, out) case final q) ...[q.x, q.y, q.z, q.w],
          ]),
        ),
    ],
    duration: clip.duration,
    loop: clip.loop,
  );
}

/// The furthest out (degrees) an arm still hangs.
const _mostOut = 26.0;

final _idle = scoredMove(
  const Move('idle', 'Stand', realisticIdleSeconds, []),
  BodyScore(
    s: const {
      'lx': [0, 0.012],
      'rx': [0, -0.012],
      'lz': [0, -0.01],
      'rz': [0, 0.03],
      'lyaw': [0, 7],
      'ryaw': [0, 11],
      'px': [0, 0.017, 1.3, 0.028, 3.0, -0.014, 4.3, -0.028, 6.0, 0.017],
      'pr': [0, 1.4, 1.3, 2.4, 3.0, -1.2, 4.3, -2.4, 6.0, 1.4],
      'py': [
        0, -0.0025, 1.3, -0.0015, 3.0, -0.003, 4.3, -0.0015, 6.0, -0.0025, //
      ],
      'pz': [0, 0.0],
    },
    j: {
      'spine': _breath(0.5, 0, 0, by: 1.2, side: -1.8),
      'chest': _breath(1.5, 0, 0, by: 3.4, side: -1.2),
      'neck': _breath(1, 0, 0, by: -2.4),
      'head': const [
        (0, 1, 1, 0.4), (1.6, 0, 3, 0.8), (3.2, 1.5, 0, -0.4), //
        (4.6, 0.5, -3, -0.8), (6, 1, 1, 0.4),
      ],
      'upperArmL': _breath(3, -14, 1.5, by: -0.6),
      'upperArmR': _breath(4, 14, -1.5, by: -0.6),
      'lowerArmL': _breath(-13, 0, 0, by: 1.4),
      'lowerArmR': _breath(-15, 0, 0, by: 1.4),
      'handL': const [(0, 0, 0, 0)],
      'handR': const [(0, 0, 0, 0)],
    },
  ),
);
