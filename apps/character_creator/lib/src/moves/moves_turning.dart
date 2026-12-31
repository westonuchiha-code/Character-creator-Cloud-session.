// Turning on the way: the walk and the run round a curve (loops a game
// blends with the straight ones by how fast it turns), and turning back in
// each. All of them are moves_gait.dart's walk and run with the same
// steps laid along a curve ([gaitAlong]), at the same moments as the
// straight ones, so a game changes from one to the other at the same place
// in the loop. (`runTurn`, moves_platform.dart, is the other way back in a
// run: a skid, the arms thrown out, as a platform game's.)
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
  'runAboutLeft': 180,
  'runAboutRight': -180,
};

const turningIds = [
  'walkTurnLeft', 'walkTurnRight', 'runTurnLeft', 'runTurnRight', //
  'walkAboutLeft', 'walkAboutRight', 'runAboutLeft', 'runAboutRight',
];

/// What a turn back is played from and into: the walk or the run,
/// and how far into it (seconds).
const turningJoins = <String, ({(String, double) from, (String, double) next})>{
  'walkAboutLeft': (from: ('walk', 0), next: ('walk', 0.5)),
  'walkAboutRight': (from: ('walk', 0.5), next: ('walk', 0)),
  'runAboutLeft': (from: ('run', 0), next: ('run', 0)),
  'runAboutRight': (from: ('run', _run / 2), next: ('run', _run / 2)),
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

/// Round to face back in [cycles] of two shorter, quicker steps each, the
/// last already going away: three in a walk, four in a run.
Move _about(
  String id,
  String label,
  double from, {
  Gait gait = walkGait,
  double cycle = _walk,
  double cycles = 1.5,
  double quicker = 0.34,
  double shorter = 0.62,
  double lean = 5,
}) {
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
    gait,
    GaitPath(
      from: from,
      to: from + cycles,
      seconds: (p) => humped(p, quicker) * cycle,
      along: (p) => humped(p, shorter) * gait.speed,
      heading: (p) {
        final u = ((part(p) - 0.08) / 0.84).clamp(0.0, 1.0);
        return total * u * u * u * (u * (6 * u - 15) + 10);
      },
      leanIn: (p) => total.sign * lean * hump(p),
      look: (p) => total.sign * 34 * hump((p - from) * 1.25 + from),
    ),
  );
}

Move _runAbout(String id, String label, double from) => _about(
  id,
  label,
  from,
  gait: runGait,
  cycle: _run,
  cycles: 2,
  quicker: 0.2,
  shorter: 0.7,
  lean: 14,
);

final turningMoves = <Move>[
  _round('walkTurnLeft', 'Walk, turning left (loop)', _walk, walkGait, 6),
  _round('walkTurnRight', 'Walk, turning right (loop)', _walk, walkGait, 6),
  _round('runTurnLeft', 'Run, turning left (loop)', _run, runGait, 13),
  _round('runTurnRight', 'Run, turning right (loop)', _run, runGait, 13),
  _about('walkAboutLeft', 'Turn back in a walk, by the left (once)', 0),
  _about('walkAboutRight', 'Turn back in a walk, by the right (once)', 0.5),
  _runAbout('runAboutLeft', 'Turn back in a run, by the left (once)', 0),
  _runAbout('runAboutRight', 'Turn back in a run, by the right (once)', 0.5),
];
