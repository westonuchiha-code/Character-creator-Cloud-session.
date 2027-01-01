p='apps/character_creator/lib/src/moves/hand_place.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a,s.count(a)); s=s.replace(a,b)
r("""  // How deep (metres) a ball [r] round at [p] is in the trunk in pose [w].
""","""  // How deep (metres) a ball [r] round at [p] is in the trunk in pose [w],
  // and the way out of it there.
""")
r("  double inTrunk(Map<String, Matrix4> w, Vector3 p, double r) {","  (double, Vector3?) inTrunk(Map<String, Matrix4> w, Vector3 p, double r) {")
r("""    var deepest = -1.0;
    for (final (i, t) in trunk.indexed) {""","""    var deepest = -1.0;
    Vector3? out;
    for (final (i, t) in trunk.indexed) {""")
r("""      deepest = math.max(deepest, (1 - math.sqrt(x * x + z * z)) * rz);
    }
    return deepest;""","""      final deep = (1 - math.sqrt(x * x + z * z)) * rz;
      if (deep <= deepest) continue;
      deepest = deep;
      out = _rot(_turn(w[t.joint.name]!), Vector3(x, 0, z).normalized());
    }
    return (deepest, out);""")
r("into = math.max(into, inTrunk(w, p, r));","into = math.max(into, inTrunk(w, p, r).$1);")
r("""      above += math.max(0.0, d.dot(up) + 0.01 * size);
      if ((q - at).length < 0.16 * fig) continue;
""","""      above += math.max(0.0, d.dot(up) + 0.01 * size);
      // (the trunk as it is, right up to the hand: a big wand's body is
      // beside the fist)
      final (t, tOut) = inTrunk(w, q, 0);
      if (tOut != null && t > deepest) (deepest, out) = (t, tOut);
      if ((q - at).length < 0.16 * fig) continue;
""")
r("""    arm.put(i, w, arm.solve(w, hand, pole, turn, alongFore: true));
  }

  for (final i in us.keys) {""","""    var got = arm.solve(w, hand, pole, turn, alongFore: true);
    // (on its way: the wrist no further bent than the wand has room for
    // beside the fore arm)
    if (u < 1 && wandAll.isNotEmpty) {
      for (var n = 0; n < 10; n++) {
        final bent = got.$2.conjugated() * turn;
        if (sleeve.holds(wandAll, bent) <= 0) break;
        final less = Quaternion.axisAngle(
          bent.axis,
          _halfTurn(bent.radians) * 0.8,
        );
        turn = (got.$2 * less)..normalize();
        got = arm.solve(w, hand, pole, turn, alongFore: true);
      }
    }
    arm.put(i, w, got);
  }

  for (final i in us.keys) {""")
r("""/// The fore arm as it is worn (the""","""/// [a] radians as the shorter way round.
double _halfTurn(double a) => a > math.pi ? a - 2 * math.pi : a;

/// The fore arm as it is worn (the""")
open(p,'w').write(s)
