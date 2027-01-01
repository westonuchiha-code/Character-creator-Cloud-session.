p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp16.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r("""  Vector3 out = Vector3.zero(), eased = Vector3.zero();

""","""  Vector3 out = Vector3.zero(), eased = Vector3.zero();

  /// The way the wrist goes in the keys round it, where there is a choice.
  Vector3? side;

""")
r("""          // (of those that do, the nearest to how it is keyed)
          final far = _along(q * k.bent.conjugated()).length;
""","""          // (of those that do, the nearest to the way the keys round it go,
          // or to how it is keyed)
          final way = _along(q * k.bent.conjugated());
          final far = k.side == null ? way.length : way.distanceTo(k.side!);
""")
r("          knots[i].eased = sides[i][n];\n","""          knots[i].eased = sides[i][n];
          if (near.contains(i)) knots[i].side = sides[i][n];
""")
r("""          k
            ..out = knots[n].out * (1 - f) + next.out * f
""","""          k
            ..side = f < 0.5 ? knots[n].side : next.side
            ..out = knots[n].out * (1 - f) + next.out * f
""")
open(p,'w').write(s)
