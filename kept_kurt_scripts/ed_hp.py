p='lib/src/moves/gear_moves.dart'; s=open(p).read()
s=s.replace("""        _uprightWand(k, switch (_stanceWand.where(
          (p) => t > p.$1 && t < p.$2,
        )) {
          final at when at.isEmpty => 0,
          final at => at.first.$3 ? 1 : ((big - 0.2) / 0.3).clamp(0.0, 1.0),
        }),
""","""        switch (_stanceWand.where((p) => t > p.$1 && t < p.$2)) {
          final at when at.isEmpty => k,
          final at when at.first.$3 => _uprightWand(k, (_) => 1),
          _ => _uprightWand(k, (up) {
            final x = ((up - 0.2) / 0.3).clamp(0.0, 1.0);
            return x * x * (3 - 2 * x) * ((big - 0.2) / 0.3).clamp(0.0, 1.0);
          }),
        },
""")
s=s.replace("""/// [k] with the wand in the right hand stood up by [much] (0 to 1), as far
/// as the hand is raised and the wrist goes ([_uprightBend]): the elbow and
/// the wrist stay where they are, the fore arm turning on itself.
Pose _uprightWand(Pose k, double much) {""","""/// [k] with the wand in the right hand stood up by [much] (0 to 1, by how
/// far the fore arm points up: 1, straight up), as far as the wrist goes
/// ([_uprightBend]): the elbow and the wrist stay where they are, the fore
/// arm turning on itself.
Pose _uprightWand(Pose k, double Function(double up) much) {""")
s=s.replace("""  final raised = ((along.y - 0.2) / 0.3).clamp(0.0, 1.0);
  final part = much * raised * raised * (3 - 2 * raised);
""","""  final part = much(along.y);
""")
s=s.replace("the wrist stands the wand up while the hand is raised, so it does not","the wrist stands the wand up where the hand is raised, so it does not")
open(p,'w').write(s)

p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp0.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)>=1,a[:80]
    s=s.replace(a,b) if n==0 else s.replace(a,b,n)
# keepArm
r("""/// side too (the arm hanging). False: it was clear of them.
bool clearWand(""","""/// side too (the arm hanging). [keepArm]: the arm stays as it is keyed and
/// the wrist alone gives the wand room (the arm only where no wrist does).
/// False: it was clear of them.
bool clearWand(""")
r("""  bool leg = false,
}) {
  final was = {for""","""  bool leg = false,
  bool keepArm = false,
}) {
  final was = {for""")
r("""  final moved = _vape(root, joints, clip, count, toRest, (_) => 0, leg: leg);
""","""  final moved = _vape(
    root,
    joints,
    clip,
    count,
    toRest,
    (_) => 0,
    leg: leg,
    keepArm: keepArm,
  );
""")
r("""/// the wand's side is in its way as the trunk is. False: every key is as it
/// was.
""","""/// the wand's side is in its way as the trunk is. [keepArm]: [clearWand]'s.
/// False: every key is as it was.
""")
r("""  bool leg = false,
}) {
  final head = joints['head'], hips""","""  bool leg = false,
  bool keepArm = false,
}) {
  final head = joints['head'], hips""")
r("""    void clear(_WandKey k) {
      if (k.free) return;
""","""    void clear(_WandKey k) {
      if (k.free) return;
      if (keepArm && wristOnly(k)) return;
""")
r("""    // The key's wand taken out of the arm and the figure, from where the
    // arm and the wrist are.
""","""    // The key's wand taken out of the arm and the figure by the wrist, the
    // arm as it is: the least turning that does it, the wrist no further
    // bent than it goes (or than it is keyed). False: none does.
    bool wristOnly(_WandKey k) {
      bool clear(Quaternion q) =>
          sleeve.holds(wandAll, q, 0) <= 0 &&
          deepAt(k, k.turn, q, -0.5 * k.room).$1 <= -0.5 * k.room;
      double swing(Quaternion q) => _rot(q, arm.d0.clone()).dot(arm.d0);
      if (clear(k.bend)) return true;
      final most = math.min(math.cos(_wristMost), swing(k.bent) - 1e-6);
      for (final deg in const [1.0, 2, 3, 5, 7, 10, 14, 19, 25, 32, 40, 50, 60]) {
        var least = double.infinity;
        Quaternion? best;
        for (final axis in _round) {
          final q = (Quaternion.axisAngle(axis, deg * math.pi / 180) * k.bend)
            ..normalize();
          if (swing(q) < most) continue;
          // (of those that do, the nearest to how it is keyed)
          final far = _along(q * k.bent.conjugated()).length;
          if (far < least && clear(q)) (least, best) = (far, q);
        }
        if (best == null) continue;
        k.bend = best;
        return true;
      }
      return false;
    }

    // The key's wand taken out of the arm and the figure, from where the
    // arm and the wrist are.
""")
r("""const _wandLead = 0.3;
""","""const _wandLead = 0.3;

/// How far the wrist bends (radians) to give a wand room.
const _wristMost = 75 * math.pi / 180;
""")
# shell cache
r("""  /// The part of [root] that goes with [joint].
  factory _Shell.of(Node root, Node joint, Map<String, Matrix4> rest) {
""","""  /// The part of [root] that goes with [joint]: measured once for a figure
  /// (every clip made for it asks again), and again if its skin or how it
  /// stands is another.
  factory _Shell.of(Node root, Node joint, Map<String, Matrix4> rest) {
    final by = <Object>[];
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, _) {
        if (n.skin case final skin? when n.mesh != null) {
          by
            ..add(skin)
            ..add(skin.bindPositions);
        }
      });
    }
    final at = rest[joint.name]!;
    final known = (_known[root] ??= {})[joint.name];
    if (known != null &&
        known.at == at &&
        known.by.length == by.length &&
        by.indexed.every((e) => identical(e.$2, known.by[e.$1]))) {
      return known.shell;
    }
    final shell = _Shell._measured(root, joint, rest);
    _known[root]![joint.name] = (shell: shell, at: at.clone(), by: by);
    return shell;
  }

  static final _known =
      Expando<Map<String, ({_Shell shell, Matrix4 at, List<Object> by})>>();

  factory _Shell._measured(
    Node root,
    Node joint,
    Map<String, Matrix4> rest,
  ) {
""")
# bunches
r("""/// The fore arm as it is worn (the skin and what is over it), from the
/// wrist up to the elbow.
class _Sleeve {""","""/// Some of a wand's points that are near each other: a ball round them.
typedef _Bunch = ({Vector3 at, double r, List<Vector3> pts});

final _bunched = Expando<List<_Bunch>>();

/// [pts] in bunches, along the wand (found once): a bunch far from what is
/// looked at is passed over whole.
List<_Bunch> _bunches(List<Vector3> pts) => _bunched[pts] ??= () {
  if (pts.isEmpty) return const <_Bunch>[];
  final mid =
      pts.fold(Vector3.zero(), (Vector3 a, p) => a + p) / pts.length.toDouble();
  var end = pts.first;
  for (final p in pts) {
    if (p.distanceTo(mid) > end.distanceTo(mid)) end = p;
  }
  final along = (end - mid).normalized();
  final by = [...pts]..sort((a, b) => a.dot(along).compareTo(b.dot(along)));
  const size = 14;
  return [
    for (var i = 0; i < by.length; i += size)
      () {
        final some = by.sublist(i, math.min(i + size, by.length));
        final at =
            some.fold(Vector3.zero(), (Vector3 a, p) => a + p) /
            some.length.toDouble();
        final r = some.fold(0.0, (d, p) => math.max(d, p.distanceTo(at)));
        return (at: at, r: r + 1e-5, pts: some);
      }(),
  ];
}();

/// The fore arm as it is worn (the skin and what is over it), from the
/// wrist up to the elbow.
class _Sleeve {""")
r("""    for (final p in pts) {
      q.setFrom(p);
      m.transform(q);
      q.add(wrist);
      if (q.y < wrist.y - 0.002) continue;
      deepest = math.max(deepest, shell.deep(q) + off);
      if (deepest > most) break;
    }
    return deepest;
""","""    for (final b in _bunches(pts)) {
      q.setFrom(b.at);
      m.transform(q);
      q.add(wrist);
      if (q.y + b.r < wrist.y - 0.002 || !shell.near(q, b.r, deepest - off)) {
        continue;
      }
      for (final p in b.pts) {
        q.setFrom(p);
        m.transform(q);
        q.add(wrist);
        if (q.y < wrist.y - 0.002) continue;
        deepest = math.max(deepest, shell.deep(q) + off);
        if (deepest > most) return deepest;
      }
    }
    return deepest;
""")
a=s.index("  // (the point that was too deep last: looked at first)")
b=s.index("  // The wand in the figure in pose [w], the hand joint at [hand]")
s=s[:a]+"""  // (the point that was too deep last: looked at first)
  Vector3? bad;

  // The deepest any of [pts] (of the wand) is in the figure in pose [w], the
  // hand at [m] (more than [least]), and the way out of it; [withHead]: the
  // head too. [most]: no more is asked than whether it is deeper than that.
  (double, Vector3?) deepestIn(
    Map<String, Matrix4> w,
    Matrix4 m,
    List<Vector3> pts,
    double least, {
    bool withHead = false,
    double most = double.infinity,
  }) {
    final mid = m.transformed3(wandMid.clone());
    final of = [
      for (final f in framesOf(w, shells))
        if (f.shell.near(f.inv.transformed3(mid.clone()), wandFar, least)) f,
    ];
    final headC = withHead
        ? w[head.name]!.transformed3(Vector3(0, headH * 0.45, 0))
        : null;
    if (of.isEmpty &&
        (headC == null || mid.distanceTo(headC) - wandFar > headH * 0.4 - least)) {
      return (least, null);
    }
    final p = Vector3.zero();
    var deepest = least, x = 0.0, z = 0.0;
    _In? at;
    Vector3? out;
    void look(Vector3 from, List<_In> of) {
      p.setFrom(from);
      m.transform3(p);
      final deep = shellAt(of, p);
      if (headC != null) {
        c
          ..setFrom(p)
          ..sub(headC);
        final far = c.length, e = headH * 0.4 - far;
        if (e > deep && far > 1e-4) {
          if (e > deepest) {
            deepest = e;
            at = null;
            out = c.normalized();
          }
          return;
        }
      }
      if (hit == null || deep <= deepest) return;
      deepest = deep;
      (at, x, z) = (hit, hitX, hitZ);
    }

    if (most < double.infinity && bad != null) {
      look(bad!, of);
      if (deepest > most) return (deepest, null);
    }
    final near = <_In>[];
    for (final b in _bunches(pts)) {
      p.setFrom(b.at);
      m.transform3(p);
      near.clear();
      for (final f in of) {
        q.setFrom(p);
        f.inv.transform3(q);
        if (f.shell.near(q, b.r, deepest)) near.add(f);
      }
      if (near.isEmpty &&
          (headC == null || p.distanceTo(headC) - b.r > headH * 0.4 - deepest)) {
        continue;
      }
      for (final v in b.pts) {
        look(v, near);
        if (deepest > most) {
          bad = v;
          return (deepest, null);
        }
      }
    }
    return (deepest, at == null ? out : wayOut(at!, x, z));
  }

"""+s[b:]
# wandIn
r("""    final q = Vector3.zero();
    for (final p in pts) {
      q.setFrom(p);
      hand.transform3(q);
      final d = q - lipsAt;
      above += math.max(0.0, d.dot(up) + 0.01 * size);
""","""    final q = Vector3.zero(), axis = tab.normalized();
    // (what is further off than this does not count)
    const off = 0.02;
    bool aside(_Bunch b) {
      q.setFrom(b.at);
      hand.transform3(q);
      final least = math.max(deepest, -off), mid = q.clone();
      if ((mid - lipsAt).dot(up) + b.r + 0.01 * size > 0 ||
          mid.distanceTo(lipsAt) - b.r < 0.05 * fig ||
          headH * 0.4 - mid.distanceTo(headC) + b.r > least) {
        return false;
      }
      final from = mid - ta;
      if ((from - axis * from.dot(axis)).length - b.r < 0.16 * fig) {
        return false;
      }
      for (final of in [trunkAt, thighsAt]) {
        for (final f in of) {
          q.setFrom(mid);
          f.inv.transform3(q);
          if (f.shell.near(q, b.r, least)) return false;
        }
      }
      return true;
    }

    for (final p in [
      for (final b in _bunches(pts))
        if (!aside(b)) ...b.pts,
    ]) {
      q.setFrom(p);
      hand.transform3(q);
      final d = q - lipsAt;
      above += math.max(0.0, d.dot(up) + 0.01 * size);
""")
open(p,'w').write(s)
p='lib/src/moves/moves.dart'; s=open(p).read()
s=s.replace("""      _dense(c, clip, keys.length, const ['upperArmR', 'lowerArmR', 'handR']),
      () => restPose(c),
    );""","""      _dense(c, clip, keys.length, const ['upperArmR', 'lowerArmR', 'handR']),
      () => restPose(c),
      keepArm: armKept.contains(m.id),
    );""")
s=s.replace("""/// Between keys far apart an arm can""","""/// The moves whose arms are held as they are keyed whatever wand is in the
/// hand: the battle stance, seen the whole fight long. The wrist gives the
/// wand room there ([clearWand]).
const armKept = {'gearStance'};

/// Between keys far apart an arm can""",1)
open(p,'w').write(s)
