p='lib/src/moves/moves_ground.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r("""/// Move [m] with its hips and legs as legs [l] walk it.
Move groundKeys(Move m, LegSize l) {
  final g =""","""/// Standing still on a slope: how much it climbs ahead and to the left
/// (metres a metre), each ankle ahead of the hips (left, right), and how
/// far the body leans and the head looks down.
class SlopeStand {
  const SlopeStand(
    this.facing, {
    this.ahead = 0,
    this.left = 0,
    required this.feet,
    required this.lean,
    this.look = 0,
  });

  /// `up`, `down`, or the side the slope goes up on.
  final String facing;
  final double ahead, left;
  final (double, double) feet;
  final double lean, look;
}

const groundStands = <String, SlopeStand>{
  'standUpSlope': SlopeStand('up', ahead: 0.4, feet: (0.07, -0.05), lean: 6),
  'standDownSlope': SlopeStand(
    'down',
    ahead: -0.4,
    feet: (-0.05, 0.07),
    lean: -3,
    look: 5,
  ),
  'standSlopeLeft': SlopeStand(
    'left',
    left: 0.4,
    feet: (0.02, -0.02),
    lean: 1,
  ),
  'standSlopeRight': SlopeStand(
    'right',
    left: -0.4,
    feet: (-0.02, 0.02),
    lean: 1,
  ),
};

/// Seconds a stand on a slope takes: the realistic bodies' own stand, so
/// its arms hang the same.
const slopeStandSeconds = 6.0;

/// Every move on ground that is not flat.
final groundIds = [...groundGaits.keys, ...groundStands.keys];

/// How they move the root (moves_remix.dart's fieldRoot).
const groundRoots = <String, String>{
  'walkUpSlope': 'ground',
  'walkDownSlope': 'ground',
  'walkUpGentle': 'ground',
  'walkDownGentle': 'ground',
  'walkUpStairs': 'ground',
  'walkDownStairs': 'ground',
  'walkUpStairsLow': 'ground',
  'walkDownStairsLow': 'ground',
  'runUpSlope': 'ground',
  'runDownSlope': 'ground',
  'runUpGentle': 'ground',
  'runDownGentle': 'ground',
  'runUpStairs': 'ground',
  'runDownStairs': 'ground',
  'runUpStairsLow': 'ground',
  'runDownStairsLow': 'ground',
  'standUpSlope': 'ground',
  'standDownSlope': 'ground',
  'standSlopeLeft': 'ground',
  'standSlopeRight': 'ground',
};

/// The clips by how steep the ground is, for a game to mix the two either
/// side of its own slope or stairs (EXPORTS.md, Slopes and stairs).
Map<String, Object?> groundClipSet() {
  double deg(double grade) => _round(math.atan(grade) * _deg, 10);
  List<Map<String, Object?>> slopes(bool runs) =>
      [
        {'degrees': 0.0, 'clip': runs ? 'run' : 'walk'},
        for (final MapEntry(key: id, value: g) in groundGaits.entries)
          if (!g.stairs && g.runs == runs)
            {'degrees': deg(g.grade), 'clip': id},
      ]..sort(
        (a, b) => (a['degrees']! as double).compareTo(b['degrees']! as double),
      );
  List<Map<String, Object?>> stairs(bool runs) => [
    for (final MapEntry(key: id, value: g) in groundGaits.entries)
      if (g.stairs && g.runs == runs)
        {'rise': g.rise, 'run': g.run, 'stepsEach': g.stepsEach, 'clip': id},
  ];
  return {
    'slope': {
      'walk': slopes(false),
      'run': slopes(true),
      'stand': [
        {'facing': 'flat', 'degrees': 0.0, 'clip': 'idle'},
        for (final MapEntry(key: id, value: g) in groundStands.entries)
          {
            'facing': g.facing,
            'degrees': deg(math.max(g.ahead.abs(), g.left.abs())),
            'clip': id,
          },
      ],
    },
    'stairs': {'walk': stairs(false), 'run': stairs(true)},
  };
}

double _round(double v, int per) => (v * per).roundToDouble() / per;

/// A turn as a pose's three angles (rig.dart's euler).
(double, double, double) _angles(Matrix3 m) => (
  math.asin((-m.entry(1, 2)).clamp(-1.0, 1.0)) * _deg,
  math.atan2(m.entry(0, 2), m.entry(2, 2)) * _deg,
  math.atan2(m.entry(1, 0), m.entry(1, 1)) * _deg,
);

/// Move [m] with the feet of legs [l] flat on the slope, the weight going
/// over from one to the other and back.
Move _standKeys(Move m, LegSize l) {
  final g = groundStands[m.id]!, n = m.keys.length - 1, k = l.scale;
  final up = Vector3(-g.left, 1, -g.ahead)..normalize();
  // (How each foot stands: its toes a little out, its sole on the slope.)
  Matrix3 foot(double side) {
    final yaw = 7 * side / _deg;
    final ahead = Vector3(math.sin(yaw), 0, math.cos(yaw));
    final z = (ahead - up * ahead.dot(up))..normalize();
    return Matrix3.columns(up.cross(z), up, z);
  }

  Vector3 ankle(double side) {
    final x = side * l.hipX * 1.12;
    final z = k * (side > 0 ? g.feet.$1 : g.feet.$2);
    return Vector3(x, x * g.left + z * g.ahead, z) + up * l.ankleY;
  }

  // (The weight, a little to one side and back; the chest's breath.)
  Vector3 hips(double p) => Vector3(
    0.011 * k * math.cos(2 * math.pi * p),
    0,
    k * (g.feet.$1 + g.feet.$2) / 2,
  );
  final reach = l.leg * 0.992;
  var height = double.infinity;
  for (var i = 0; i < n; i++) {
    for (final side in const [1.0, -1.0]) {
      final d = ankle(side) - hips(i / n) - Vector3(side * l.hipX, 0, 0);
      height = math.min(
        height,
        d.y + math.sqrt(reach * reach - d.x * d.x - d.z * d.z),
      );
    }
  }
  Pose legs(int i) {
    final at = hips(i / n)
      ..y = height - 0.002 * k * (1 - math.cos(4 * math.pi * i / n));
    Pose one(String name, double side) {
      final f = foot(side);
      final d = ankle(side) - at - Vector3(side * l.hipX, 0, 0);
      final long = math.min(d.length, l.leg * 0.998);
      final a = l.thigh, b = l.shin;
      final knee = math.acos(
        ((a * a + b * b - long * long) / (2 * a * b)).clamp(-1.0, 1.0),
      );
      final inside = math.acos(
        ((a * a + long * long - b * b) / (2 * a * long)).clamp(-1.0, 1.0),
      );
      // (The knee over the toes.)
      final y = -d.normalized();
      final x = y.cross(
        Vector3(math.sin(7 * side / _deg), 0, math.cos(7 * side / _deg)),
      )..normalize();
      final line = Matrix3.columns(x, y, x.cross(y));
      final thigh = line.multiplied(Matrix3.rotationX(-inside));
      final shin = thigh.multiplied(Matrix3.rotationX(math.pi - knee));
      return {
        'upperLeg$name': _angles(thigh),
        'lowerLeg$name': ((math.pi - knee) * _deg, 0, 0),
        'foot$name': _angles(shin.transposed().multiplied(f)),
      };
    }

    return {
      'lift': ((at.y - l.hipY) / l.size, 0, 0),
      'slide': (at.x / l.size, at.z / l.size, 0),
      ...one('L', 1),
      ...one('R', -1),
    };
  }

  return Move(
    m.id,
    m.label,
    m.duration,
    [
      for (final (i, (t, pose)) in m.keys.indexed)
        (t, {...pose, ...legs(i % n)}),
    ],
    loop: m.loop,
    rig: m.rig,
  );
}

/// Move [m] with its hips and legs as legs [l] walk it.
Move groundKeys(Move m, LegSize l) {
  if (groundStands.containsKey(m.id)) return _standKeys(m, l);
  final g =""")
r("import 'package:engine3d/engine3d.dart' show Quaternion, Vector3, Matrix3;\n","import 'package:engine3d/engine3d.dart' show Matrix3, Vector3;\n")
r("""  final g = groundGaits[id]!, root = groundRoot(id, l);
  return {
""","""  if (groundStands[id] case final stand?) {
    return {
      'ground': {
        'kind': 'slope',
        'gait': 'stand',
        'facing': stand.facing,
        'degrees': r(
          math.atan(math.max(stand.ahead.abs(), stand.left.abs())) * _deg,
        ),
      },
    };
  }
  final g = groundGaits[id]!, root = groundRoot(id, l);
  final gait = g.runs ? 'run' : 'walk';
  return {
""")
r("            'kind': 'stairs',\n","            'kind': 'stairs',\n            'gait': gait,\n")
r("        : {'kind': 'slope', 'degrees': r(math.atan(g.grade) * _deg)},","""        : {
            'kind': 'slope',
            'gait': gait,
            'degrees': r(math.atan(g.grade) * _deg),
          },""")
r("""final groundMoves = <Move>[
""","""Move _stand(String id, String label) {
  final g = groundStands[id]!;
  const n = 24, tau = 2 * math.pi;
  final keys = <(double, Pose)>[];
  for (var i = 0; i <= n; i++) {
    final p = (i % n) / n;
    // (Two slow breaths; the weight over to one side and back.)
    final up = 0.5 - 0.5 * math.cos(2 * tau * p), w = math.cos(tau * p);
    keys.add((
      slopeStandSeconds * i / n,
      {
        'spine': (g.lean * 0.5 - 1.2 * up, 0, -1.8 * w),
        'chest': (g.lean * 0.5 + 1.5 - 3 * up, 0, -1.2 * w),
        'neck': (-g.lean * 0.5 + g.look * 0.4 + 2 * up, 0, 1.2 * w),
        'head': (
          -g.lean * 0.5 + g.look * 0.6,
          3 * math.sin(tau * p),
          0.8 * w,
        ),
        'upperArmL': (2 - g.lean * 0.4, 0, 9 + up),
        'upperArmR': (3 - g.lean * 0.4, 0, -9 - up),
        'lowerArmL': (-10 - 1.5 * up, 0, 0),
        'lowerArmR': (-12 - 1.5 * up, 0, 0),
      },
    ));
  }
  return groundKeys(Move(id, label, slopeStandSeconds, keys), LegSize.base);
}

final groundMoves = <Move>[
""")
r("""  _made('walkDownStairs', 'Walk down stairs (loop)'),
""","""  _made('walkDownStairs', 'Walk down stairs (loop)'),
  _made('walkUpGentle', 'Walk up a gentle slope (loop)'),
  _made('walkDownGentle', 'Walk down a gentle slope (loop)'),
  _made('walkUpStairsLow', 'Walk up shallow steps (loop)'),
  _made('walkDownStairsLow', 'Walk down shallow steps (loop)'),
  _made('runUpSlope', 'Run up a slope (loop)'),
  _made('runDownSlope', 'Run down a slope (loop)'),
  _made('runUpGentle', 'Run up a gentle slope (loop)'),
  _made('runDownGentle', 'Run down a gentle slope (loop)'),
  _made('runUpStairs', 'Run up stairs, two at a time (loop)'),
  _made('runDownStairs', 'Run down stairs, two at a time (loop)'),
  _made('runUpStairsLow', 'Run up shallow steps, two at a time (loop)'),
  _made('runDownStairsLow', 'Run down shallow steps, two at a time (loop)'),
  _stand('standUpSlope', 'Stand on a slope, facing up (loop)'),
  _stand('standDownSlope', 'Stand on a slope, facing down (loop)'),
  _stand('standSlopeLeft', 'Stand across a slope, up on the left (loop)'),
  _stand('standSlopeRight', 'Stand across a slope, up on the right (loop)'),
""")
open(p,'w').write(s)

p='lib/src/moves/moves_remix.dart'; s=open(p).read()
r("import 'moves_human.dart';\n","import 'moves_ground.dart' show groundRoots;\nimport 'moves_human.dart';\n")
open(p,'w').write(s)
p='lib/src/moves/moves.dart'; s=open(p).read()
r("groundGaits.containsKey(m.id)","groundRoots.containsKey(m.id)")
open(p,'w').write(s)
p='lib/src/moves_picker.dart'; s=open(p).read()
r("!groundGaits.containsKey(m.id)","!groundIds.contains(m.id)"); r("these(groundGaits.keys)","these(groundIds)")
open(p,'w').write(s)
p='lib/src/glb_moves.dart'; s=open(p).read()
r("for (final id in groundGaits.keys) id: _f('locomotion')","for (final id in groundIds)\n    id: _f(groundStands.containsKey(id) ? 'idle' : 'locomotion')")
r("""    'energy': energyClipSet,
""","""    'energy': energyClipSet,
    // The slopes' and stairs' clips by how steep they are
    // (moves_ground.dart).
    'ground': groundClipSet(),
""")
open(p,'w').write(s)
p='lib/src/realistic_moves.dart'; s=open(p).read()
r("      if (id == 'idle' && body?.ps2 != null) ...realisticIdleHands,","      if ((id == 'idle' || groundStands.containsKey(id)) && body?.ps2 != null)\n        ...realisticIdleHands,")
r("""    settle:
        firstPersonOf""","""    settle: groundStands.containsKey(id)
        ? (body?.ps2 == null ? null : (clip) => hangAtEase(clip, on))
        : firstPersonOf""")
open(p,'w').write(s)
