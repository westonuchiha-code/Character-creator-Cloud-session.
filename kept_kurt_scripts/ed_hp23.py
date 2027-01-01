p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp21.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r("""      for (var n = 0; n < 16; n++) {
        for (final k in knots) {
          clear(k);
        }
""","""      for (var n = 0; n < 40; n++) {
        for (final k in knots) {
          clear(k);
        }
""")
r("""        if (n >= 5 && !hurried()) break;
""","""        if (n >= 5 && !hurried()) break;
        if (n == 15 || n == 27) {
          // (hurried still: two ways out next to each other; the keys round
          // the furthest out go with it)
          set((v) => eased(spread(v, _wandLead), _wandLead / 2));
          continue;
        }
""")
open(p,'w').write(s)
