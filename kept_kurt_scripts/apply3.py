p='apps/character_creator/lib/src/moves/hand_place.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a,s.count(a)); s=s.replace(a,b)
r("""  final push = <int, Vector3>{};
  // (how far back along""","""  final push = <int, Vector3>{};
  // (how much of its bend the wrist keeps there)
  final bend = <int, double>{};
  // (how far back along""")
r("""      for (var n = 0; n < 10; n++) {
        final bent = got.$2.conjugated() * turn;
        if (sleeve.holds(wandAll, bent) <= 0) break;
        final less = Quaternion.axisAngle(
          bent.axis,
          _halfTurn(bent.radians) * 0.8,
        );
        turn = (got.$2 * less)..normalize();
        got = arm.solve(w, hand, pole, turn, alongFore: true);
      }""","""      var keep = bend[i] ?? 1.0;
      for (var n = 0; n < 10; n++) {
        final bent = got.$2.conjugated() * turn;
        if (keep == 1) {
          if (sleeve.holds(wandAll, bent) <= 0) break;
          keep = 0.8;
        }
        final less = Quaternion.axisAngle(
          bent.axis,
          _halfTurn(bent.radians) * keep,
        );
        turn = (got.$2 * less)..normalize();
        got = arm.solve(w, hand, pole, turn, alongFore: true);
        keep = 1;
      }""")
r("""      if (a <= 0 && b <= 0) continue;
      var deepest = 0.0;
      Vector3? out;
      final t0 = arm.cu.times[i], t1""","""      if (a <= 0 && b <= 0) continue;
      var deepest = 0.0, own = 0.0;
      Vector3? out;
      final t0 = arm.cu.times[i], t1""")
r("""        if (d > deepest) (deepest, out) = (d, o);
      }
      if (out == null || deepest < 0.003 * fig) continue;
      var any = false;""","""        if (d > deepest) (deepest, out) = (d, o);
        final w = _worlds(root);
        final hand = _turn(w[arm.hand.name]!) * arm.rh.conjugated();
        final fore = _turn(w[arm.lower.name]!) * arm.rl.conjugated();
        own = math.max(own, sleeve.holds(wandAll, fore.conjugated() * hand));
      }
      // (into its own fore arm: the wrist straighter on either side)
      if (own > 0.0005 * fig) {
        for (final (k, u) in [(i, a), (i + 1, b)]) {
          if (u <= 0 || u >= 1) continue;
          bend[k] = (bend[k] ?? 1.0) * 0.8;
          place(k);
          moved = true;
        }
      }
      if (out == null || deepest < 0.003 * fig) continue;
      var any = false;""")
open(p,'w').write(s)
