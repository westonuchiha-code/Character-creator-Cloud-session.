p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp3.dart').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:90]); s=s.replace(a,b)
a=s.index("    for (final k in keys) {\n      clear(k);\n    }\n    bool moved(")
b=s.index("    // A key that stands out from the keys on either side of it, or a step")
blk=s[a:b]
blk=blk.replace("""    for (final k in keys) {
      clear(k);
    }
    bool moved(""","""    // (looked at 20 times a second: the arm goes evenly from one of those to
    // the next, and the keys between are looked at after)
    final times = arm.cu.times;
    final step = last < 2
        ? 1
        : math.max(1, (0.05 * (last - 1) / (times[last - 1] - times[0])).round());
    final at = [
      for (var i = 0; i < last; i++)
        if (i % step == 0 ||
            i == last - 1 ||
            keys[i].free != keys[i - 1].free ||
            keys[i].free != keys[i + 1].free)
          i,
    ];
    final knots = [for (final i in at) keys[i]];
    for (final k in knots) {
      clear(k);
    }
    bool moved(""",1)
h,t=blk.split("    bool moved(",1+0) if False else (blk[:blk.index("    bool moved(")],blk[blk.index("    bool moved("):])
t=t.replace("if (keys.any(moved)) {","if (knots.any(moved)) {\n      final n0 = knots.length;")
t=t.replace("(arm.cu.times[a] - arm.cu.times[b]).abs()","(times[at[a]] - times[at[b]]).abs()")
t=t.replace("keys[i]","knots[i]").replace("keys[j]","knots[j]").replace("in keys)","in knots)")
import re
t=re.sub(r"\blast\b","n0",t).replace("costs.n0","costs.last")
i=t.rindex("      for (final k in knots) {\n        clear(k);\n      }\n    }\n")
t=t[:i]+"""      for (final k in knots) {
        clear(k);
      }
      for (var n = 0; n < n0; n++) {
        final a = at[n], b = n + 1 < n0 ? at[n + 1] : last;
        final next = knots[(n + 1) % n0];
        for (var i = a + 1; i < b; i++) {
          final f = (i - a) / (b - a), k = keys[i];
          if (k.free) continue;
          k
            ..out = knots[n].out * (1 - f) + next.out * f
            ..eased = knots[n].eased * (1 - f) + next.eased * f;
          clear(k);
        }
      }
    } else {
      for (final k in keys) {
        clear(k);
      }
    }
"""+t[i+len("      for (final k in knots) {\n        clear(k);\n      }\n    }\n"):]
s=s[:a]+h+t+s[b:]
open(p,'w').write(s)
