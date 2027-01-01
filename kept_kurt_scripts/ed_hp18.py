p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp17.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r("""      if (keepArm) {
        // (and the wrist: where it goes""","""      void oneSide() {
        // (and the wrist: where it goes""")
r("""        final near = <int>{};
        for (var i = 0; i < n0; i++) {
          final j""","""        final near = <int>{};
        if (!keepArm) return;
        for (var i = 0; i < n0; i++) {
          final j""")
r("""        final sides = [
""","""        if (near.isEmpty) return;
        final sides = [
""")
r("""      set((v) => eased(spread(v, _wandLead), _wandLead / 2));
""","""      oneSide();
      set((v) => eased(spread(v, _wandLead), _wandLead / 2));
""")
r("""        if (n >= 5 && !hurried()) break;
""","""        if (n % 5 == 0 || n == 15) oneSide();
        if (n >= 5 && !hurried()) break;
""")
open(p,'w').write(s)
