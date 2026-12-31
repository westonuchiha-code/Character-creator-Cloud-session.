// Turning on the way: the walk and the run round a curve (loops a game
// blends with the straight ones by how fast it turns), and turning back in
// a walk. All of them are moves_gait.dart's walk and run with the same
// steps laid along a curve ([gaitAlong]), at the same moments as the
// straight ones, so a game changes from one to the other at the same place
// in the loop. (Turning back in a run is `runTurn`, moves_platform.dart.)
import 'dart:math' as math;

import 'moves.dart';
import 'moves_gait.dart';

/// Degrees a second each loop turns (+ to the left) at its own speed.
const turningRates = <String, double>{
  'walkTurnLeft': 90,
  'walkTurnRight': -90,
  'runTurnLeft': 150,
  'runTurnRight': -150,
};

/// The turns that end on another heading (degrees, + to the left).
const turningBack = <String, double>{
  'walkAboutLeft': 180,
  'walkAboutRight': -180,
};

const turningIds = [
  'walkTurnLeft', 'walkTurnRight', 'runTurnLeft', 'runTurnRight', //
  'walkAboutLeft', 'walkAboutRight',
];

/// What a turn back is played from and into: the walk, and how far into it.
const turningJoins = <String, ({(String, double) from, (String, double) next})>{
  'walkAboutLeft': (from: ('walk', 0), next: ('walk', 0.5)),
  'walkAboutRight': (from: ('walk', 0.5), next: ('walk', 0)),
};

const _walk = 1.0, _run = 0.62;

Move _round(String id, String label, double cycle, Gait g, double lean) {
  final rate = turningRates[id]!, side = rate.sign;
  return gaitAlong(
    id,
    label,
    g,
    GaitPath(
      from: 0,
      to: 1,
      seconds: (p) => p * cycle,
      along: (p) => p * g.speed,
      heading: (p) => p * cycle * rate,
      leanIn: (_) => side * lean,
      look: (_) => side * 16,
      onSpot: true,
    ),
  );
}

/// Round to face back in three shorter, quicker steps, the last of them
/// already walking away.
Move _about(String id, String label, double from) {
  const cycles = 1.5;
  final total = turningBack[id]!;
  double part(double p) => ((p - from) / cycles).clamp(0.0, 1.0);
  // (1 less [by] of a hump over the turn, added up)
  double humped(double p, double by) {
    final u = part(p);
    return p -
        by * cycles * (u / 2 - math.sin(2 * math.pi * u) / (4 * math.pi));
  }

  double hump(double p) => math.pow(math.sin(math.pi * part(p)), 2).toDouble();
  return gaitAlong(
    id,
    label,
    walkGait,
    GaitPath(
      from: from,
      to: from + cycles,
      seconds: (p) => humped(p, 0.34) * _walk,
      along: (p) => humped(p, 0.62) * walkGait.speed,
      heading: (p) {
        final u = ((part(p) - 0.08) / 0.84).clamp(0.0, 1.0);
        return total * u * u * u * (u * (6 * u - 15) + 10);
      },
      leanIn: (p) => total.sign * 5 * hump(p),
      look: (p) => total.sign * 34 * hump((p - from) * 1.25 + from),
    ),
  );
}

final turningMoves = <Move>[
  _round('walkTurnLeft', 'Walk, turning left (loop)', _walk, walkGait, 6),
  _round('walkTurnRight', 'Walk, turning right (loop)', _walk, walkGait, 6),
  _round('runTurnLeft', 'Run, turning left (loop)', _run, runGait, 13),
  _round('runTurnRight', 'Run, turning right (loop)', _run, runGait, 13),
  _about('walkAboutLeft', 'Turn back in a walk, by the left (once)', 0),
  _about('walkAboutRight', 'Turn back in a walk, by the right (once)', 0.5),
];
