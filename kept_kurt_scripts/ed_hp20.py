p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp19.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r("""        final k = keys[i];
        final a = keys[(i - 1) % last].out,""","""        final k = keys[i];
        if (keepArm) levelWrist(k, keys[(i - 1) % last], keys[(i + 1) % last]);
        final a = keys[(i - 1) % last].out,""")
r("""    // A key that stands out from the keys on either side of it, or a step
""","""    // (the wrist of a key between two others: see [level])
    void levelWrist(_WandKey k, _WandKey a, _WandKey b) {
      final mid = (a.eased + b.eased) / 2;
      final off = k.eased.distanceTo(mid);
      if (k.free || off < 0.05) return;
      for (final deg in const [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 7.0, 10.0]) {
        if (deg * math.pi / 180 >= off) return;
        for (final axis in deg == 0 ? _round.take(1) : _round) {
          final way = mid + axis * (deg * math.pi / 180);
          final q = (_about(way) * k.bent)..normalize();
          if (swing(q) < furthest(k) || !roomAt(k, q)) continue;
          k.eased = way;
          return;
        }
      }
    }

    // A key that stands out from the keys on either side of it, or a step
""")
r("for (var n = 0; n < 4 * last; n++) {","for (var n = 0; n < (keepArm ? 8 : 4) * last; n++) {")
open(p,'w').write(s)
