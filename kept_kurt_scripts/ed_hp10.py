p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp9.dart').read()
import re
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
a=s.index("      if (sleeve.holds(wandAll, k.bend) > 0) {"); b=s.index("      final from = k.turn, near = -k.room + 2e-4;")
s=s[:a]+"""      // (by the points that stand out furthest, then by every one)
      for (final pts in [outer, wandAll]) {
        if (sleeve.holds(pts, k.bend, 0) <= 0) continue;
        final turn = k.turn;
        k.bend =
            sleeve.nudged(pts, k.bend) ??
            sleeve.eased(
              pts,
              k.bend,
              also: (q, most) => deepAt(k, turn, q, most).$1,
            );
      }
"""+s[b:]
r("        if (holds(pts, q) > 0) continue;","        if (holds(pts, q, 0) > 0) continue;")
a=s.index("    double deepBy(Map<String, Matrix4> w, _VapeHold h) {"); b=s.index("    // (and the key where it is deepest in: a head")
s=s[:a]+"""    // ([most]: no more is asked than whether it is worse than that.)
    double deepBy(
      Map<String, Matrix4> w,
      _VapeHold h, [
      double most = double.infinity,
    ]) {
      final a = aim(w, h);
      final got = arm.solve(w, a.hand, a.pole, a.turn, alongFore: true);
      final by = most * size / 10000;
      var deep = sleeve.holds(few, got.$2.conjugated() * a.turn, by);
      if (deep > by) return 10000 * deep / size;
      final m = handAt(a.hand, a.turn);
      deep = deepestIn(w, m, few, deep, most: by).$1;
      return 10000 * deep / size;
    }

"""+s[b:]
r("var all = own + deepBy(mid, h);","var all = own + deepBy(mid, h, last - own);")
r("all += deepBy(worst, h);","all += deepBy(worst, h, last - all);")
open(p,'w').write(s)
