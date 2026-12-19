part of 'gltf_export.dart';

// Moving parts of what is worn (a propeller cap, antennae, a halo,
// dangling earrings, loose locs: `FacetMover`) in the .glb. Each is a
// node of its own, `mover_<name>`, at its pivot (a child of the joint it
// rides on), holding its facets as a mesh in its own frame (not skinned,
// no skin joints of its own): turning the node turns the part about its
// pivot, as the stage turns its node (`FacetCharacter.animate`).
//
// Spin and bob are pure functions of time: every clip keys them from its
// start ([moverClipRate]). Springs and hangs follow the body: they are
// one-joint swaying chains (`extras.swayChains`, part `mover`) for a
// game's spring physics, with the stage's own spring as numbers.

/// One moving part as an export writes it.
class _MoverOut {
  _MoverOut(this.mover, this.mesh, this.node, this.slot);
  final FacetMover mover;

  /// Its facets, in the bind pose (where it is at rest).
  final FacetMesh mesh;

  /// Its joint's (and mesh's) name: `mover_<name>`.
  final String node;

  /// The accessory slot it comes from (null: the hair's).
  final String? slot;

  bool get keyed => mover.kind == MoverKind.spin || mover.kind == MoverKind.bob;
}

List<_MoverOut> _moversOf(FacetModel model) {
  final used = <String>{};
  return [
    for (final (i, (m, fm)) in model.movers.indexed)
      _MoverOut(
        m,
        fm,
        _uniqueName('mover_${m.name}', used),
        i < model.moverSlots.length ? model.moverSlots[i] : null,
      ),
  ];
}

String _uniqueName(String n, Set<String> used) {
  var s = n;
  for (var k = 2; !used.add(s); k++) {
    s = '${n}_$k';
  }
  return s;
}

/// The joint (and node) name each of [model]'s moving parts gets in its
/// .glb, in [FacetModel.movers] order: `mover_<name>`.
List<String> facetMoverNodes(FacetModel model) => [
  for (final m in _moversOf(model)) m.node,
];

/// The rate (turns or bobs a second) a clip of [duration] seconds keys
/// mover [m] at: its own, or in a looping clip the nearest whole number
/// of turns (at least one) over the clip, so the loop has no jump.
double moverClipRate(FacetMover m, double duration, {required bool loop}) {
  if (!loop || duration <= 0) return m.rate;
  final cycles = math.max(1, (m.rate * duration).round());
  return cycles / duration;
}

/// Mover [m]'s turn (spin) at [time] seconds, at [rate]: as the stage
/// turns it.
Quaternion moverSpinAt(FacetMover m, double time, double rate) =>
    Quaternion.axisAngle(m.axis, 2 * math.pi * (rate * time + m.phase));

/// How far along its axis mover [m] (a bob) is from rest at [time].
double moverBobAt(FacetMover m, double time, double rate) =>
    m.length * math.sin(2 * math.pi * (rate * time + m.phase));

/// What a moving part does, as its joint's (and mesh's) extras say.
Map<String, Object?> _moverExtras(_MoverOut o) {
  final m = o.mover;
  return {
    'mover': m.kind.name,
    'joint': facetJoints[m.joint],
    'pivot': [_round(m.pivot.x), _round(m.pivot.y), _round(m.pivot.z)],
    'axis': [_round(m.axis.x), _round(m.axis.y), _round(m.axis.z)],
    'rate': m.rate,
    'phase': m.phase,
    'length': _round(m.length),
    'slot': o.slot ?? 'hair',
    if (o.keyed) 'keyed': true,
  };
}

/// A spring or hang as a one-joint swaying chain (`extras.swayChains`).
Map<String, Object?> _moverChain(_MoverOut o) {
  final m = o.mover;
  final hang = m.kind == MoverKind.hang;
  return {
    'name': o.node,
    'joints': [o.node],
    'parent': facetJoints[m.joint],
    'part': 'mover',
    'mover': m.kind.name,
    'length': _round(m.length),
    // (Suggested, in the same style as the other chains.)
    'stiffness': hang ? 0.6 : 1.0,
    'damping': 0.3,
    'gravity': hang ? 0.5 : 0.0,
    // The stage's own spring, exactly: the tip ([length] out along the
    // joint's turned `axis`) is pulled home at `frequency` (Hz) with
    // `dampingRatio`; home sways sideways by `idleSway.reach` metres at
    // `idleSway.rate` Hz; a hang's home is that share of the way to
    // hanging along the body's (root's) upright axis instead.
    'spring': {
      'frequency': m.rate,
      'dampingRatio': moverDampingRatio,
      'idleSway': {
        'rate': moverIdleSwayRate,
        'reach': _round(m.length * moverIdleSway),
      },
      'bodyUpright': hang ? hangBodyShare : 0.0,
    },
  };
}

/// The file's extras about the moving parts.
Map<String, Object?> _moversFileExtras(
  List<_MoverOut> movers, {
  bool equipment = false,
}) => {
  'joints': [for (final o in movers) o.node],
  'keyed': [
    for (final o in movers)
      if (o.keyed) o.node,
  ],
  'swaying': [
    for (final o in movers)
      if (!o.keyed) o.node,
  ],
  'how': equipment
      ? 'Each moving part is a node of its own at its pivot, under the '
            'piece it goes with (extras: mover, axis, rate, phase, length), '
            'its mesh in its own frame. spin (turns about axis, rate turns '
            'a second) and bob (moves along axis, length metres, rate a '
            'second) each have a looping animation named after the node: '
            'one turn or bob, to play while it is worn. spring and hang '
            'are one-joint swaying chains (swayChains, part mover) for a '
            'game\'s spring physics.'
      : 'Each moving part is a node of its own at its pivot, a child of its '
            'joint (extras: mover, axis, rate, phase, length), holding its '
            'mesh in its own frame (not skinned). spin (turns about axis, rate turns a second) and bob (moves '
            'along axis, length metres, rate a second) are keyed in every clip '
            'from its start (phase is where they are at time 0); in a looping '
            'clip the rate is rounded to a whole number of turns or bobs over '
            'the clip so it loops without a jump. spring and hang are one-joint '
            'swaying chains (swayChains, part mover) for a game\'s spring '
            'physics; clips leave them at rest.',
};

/// Keys the spin and bob movers ([nodeOf]: node index by name; [restOf]:
/// where a mover's node is at rest, in its parent's frame) into a clip of
/// [duration] seconds.
void _keyMovers(
  List<_MoverOut> movers,
  Map<String, int> nodeOf,
  Vector3 Function(FacetMover m) restOf,
  double duration,
  bool loop,
  void Function(
    int node,
    String path,
    Float32List times,
    Float32List v,
    int w,
    String type,
  )
  keyed,
) {
  for (final o in movers) {
    if (!o.keyed) continue;
    final m = o.mover;
    final rate = moverClipRate(m, duration, loop: loop);
    // (At most an eighth of a turn between keys: a straight slerp
    // between them turns the right way.)
    final perSecond = math.max(30.0, rate * 8);
    final n = math.max(2, (duration * perSecond).ceil() + 1);
    final times = Float32List(n);
    for (var k = 0; k < n; k++) {
      times[k] = duration * k / (n - 1);
    }
    final node = nodeOf[o.node]!;
    if (m.kind == MoverKind.spin) {
      final v = Float32List(n * 4);
      for (var k = 0; k < n; k++) {
        final q = moverSpinAt(m, times[k], rate);
        v.setAll(k * 4, [q.x, q.y, q.z, q.w]);
      }
      keyed(node, 'rotation', times, v, 4, 'VEC4');
    } else {
      final rest = restOf(m);
      final v = Float32List(n * 3);
      for (var k = 0; k < n; k++) {
        final p = rest + m.axis * moverBobAt(m, times[k], rate);
        v.setAll(k * 3, [p.x, p.y, p.z]);
      }
      keyed(node, 'translation', times, v, 3, 'VEC3');
    }
  }
}
