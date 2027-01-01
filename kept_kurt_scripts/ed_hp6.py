p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp5.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r("    void clear(_WandKey k) {\n      if (k.free) return;","    void clearOf(_WandKey k) {")
r("""    // (looked at 20 times a second""","""    var every = false;
    void clear(_WandKey k) {
      if (k.free) return;
      if (every) {
        // (clear already, mostly; and if not, mostly by the outermost)
        final near = -k.room + (keepArm ? 0.5 * k.room : 2e-4);
        bool isClear() =>
            sleeve.holds(wandAll, k.bend, 0) <= 0 &&
            deepAt(k, k.turn, k.bend, near).$1 <= near;
        looked = wandAll;
        if (isClear()) return;
        looked = outer;
        clearOf(k);
        looked = wandAll;
        if (isClear()) return;
      }
      clearOf(k);
    }

    // (looked at 20 times a second""")
r("looked = wandAll;\n      for (final k in k","every = true;\n      for (final k in k",2)
open(p,'w').write(s)
