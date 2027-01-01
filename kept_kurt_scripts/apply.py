S='/tmp/claude-0/s/954265419635/scratchpad/'
s=open(S+'v0.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a,s.count(a)); s=s.replace(a,b)
r("const _cupLeanMost = 30;","const _cupLeanMost = 60;"); r("deg * 0.0004","deg * 0.0001")
open('packages/character_kit/lib/src/facet/weapons_vape.dart','w').write(s)
p='apps/character_creator/lib/src/moves/hand_place.dart'; s=open(p).read()
r("""  // How deep (metres) a ball [r] round at [p] is in the trunk in pose [w].
""","""  // The fore arm and its sleeve round the bone, from the wrist up.
  final sleeve = _Sleeve.of(root, arm, rest);

  // How deep (metres) a ball [r] round at [p] is in the trunk in pose [w].
""")
r("""      final d = deepest + 0.006 * fig;
      if (d > 0) c += 10000 * d / fig;
      c += 600 * above / size;
""","""      final d = deepest + 0.006 * fig;
      if (d > 0) c += 10000 * d / fig;
      c += 600 * above / size;
      // (nor through the arm that holds it: a big one stands up beside the
      // wrist, so the wrist cannot bend that way)
      final own = sleeve.holds(wandAll, got.$2.conjugated() * a.turn);
      if (own > 0) c += 10000 * own / size;
""")
r("""/// A way of holding a vape wand to the lips ([_vape])""","""/// The fore arm as it is worn (the skin and what is over it), about its
/// bone, with the arm hanging at rest: how far it reaches from the bone
/// toward the palm's side, its back, the thumb's side and the other, slice
/// by slice from the wrist to the elbow.
class _Sleeve {
  _Sleeve._(this.arm, this.reach);

  factory _Sleeve.of(Node root, _Arm arm, Map<String, Matrix4> rest) {
    final wrist = rest[arm.hand.name]!.getTranslation();
    final reach = [for (var i = 0; i < _slices; i++) Float64List(4)];
    for (final p in _skinOf(root, arm.lower)) {
      final q = p - wrist;
      final u = -q.dot(arm.d0) / arm.l2 * _slices;
      final n = q.dot(arm.n0), t = q.dot(arm.t0);
      // (a ring's own slice and the ones it runs to)
      for (var i = u.floor() - 1; i <= u.floor() + 1; i++) {
        if (i < 0 || i >= _slices) continue;
        final r = reach[i];
        r[0] = math.max(r[0], n);
        r[1] = math.max(r[1], -n);
        r[2] = math.max(r[2], t);
        r[3] = math.max(r[3], -t);
      }
    }
    return _Sleeve._(arm, reach);
  }

  static const _slices = 8;
  final _Arm arm;
  final List<Float64List> reach;

  /// How deep (metres, at the worst) any of [pts] (from the hand joint, the
  /// hand hanging at rest) is in the fore arm, the hand turned by [turn]
  /// against it.
  double holds(List<Vector3> pts, Quaternion turn) {
    final m = turn.asRotationMatrix();
    var deepest = 0.0;
    for (final p in pts) {
      final q = m.transformed(p);
      final u = -q.dot(arm.d0) / arm.l2 * _slices;
      if (u < 0 || u >= _slices) continue;
      final r = reach[u.floor()];
      final n = q.dot(arm.n0), t = q.dot(arm.t0);
      final rn = n > 0 ? r[0] : r[1], rt = t > 0 ? r[2] : r[3];
      if (rn <= 0 || rt <= 0) continue;
      final e = math.sqrt(n * n / (rn * rn) + t * t / (rt * rt));
      deepest = math.max(deepest, (1 - e) * math.min(rn, rt));
    }
    return deepest;
  }
}

/// A way of holding a vape wand to the lips ([_vape])""")
open(p,'w').write(s)
p='apps/character_creator/lib/src/moves/gear_moves.dart'; s=open(p).read()
r("""      return _keyed(m, _wandCasts);
""","""      final cast = _keyed(m, _wandCasts);
      return m.id == 'defendMagic' ? _wandWall(cast) : cast;
""")
r("""/// The battle idles that, unarmed, put the fists up.""","""/// Defensive magic with a wand: the empty hand's keys fold it back to the
/// shoulder, which with a wand in it would point the wand down into the
/// chest. The wand is drawn back upright beside the shoulder, clear of it,
/// then raised upright before the caster, the wrist straight.
Move _wandWall(Move m) {
  final ends = {0.0, m.duration};
  final first = m.keys.map((k) => k.$1).firstWhere((t) => !ends.contains(t));
  return Move(
    m.id,
    m.label,
    m.duration,
    [
      for (final (t, k) in m.keys)
        if (ends.contains(t))
          (t, k)
        else
          (t, {...k, ...(t == first ? _wandDrawn : _wandRaised)}),
    ],
    loop: m.loop,
    rig: m.rig,
    levelFeet: m.levelFeet,
    grounded: m.grounded,
    floorSlack: m.floorSlack,
  );
}

final Pose _wandDrawn = _armPose(
  'R',
  upper: Vector3(-0.6, -0.75, -0.25),
  fore: Vector3(-0.25, 0.3, 0.9),
  blade: Vector3(-0.25, 1, -0.2),
);
final Pose _wandRaised = _armPose(
  'R',
  upper: Vector3(-0.3, -0.35, 0.9),
  fore: Vector3(-0.05, 0.2, 1),
  blade: Vector3(-0.1, 1, -0.1),
);

/// The battle idles that, unarmed, put the fists up.""")
r("""  // Raising the guard, the wand drawn back by the shoulder (in the stance
  // too, with its cast): further out and back, past the turned head and
  // clear of the chest.
  'defendMagic@vape': (75, -75, 0, 0),
""",""); r("  'gearStance@vape': (75, -75, 0, 0),\n","")
open(p,'w').write(s)
