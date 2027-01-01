p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp15.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r("""    var before = Vector3.zero();
    bool wristOnly(_WandKey k) {
      bool clear(Quaternion q) =>
          sleeve.holds(wandAll, q, 0) <= 0 &&
          deepAt(k, k.turn, q, -0.5 * k.room).$1 <= -0.5 * k.room;
      double swing(Quaternion q) => _rot(q, arm.d0.clone()).dot(arm.d0);
      if (clear(k.bend)) return true;
      final most = math.min(math.cos(_wristMost), swing(k.bent) - 1e-6);
""","""    var before = Vector3.zero();
    bool roomAt(_WandKey k, Quaternion q) =>
        sleeve.holds(wandAll, q, 0) <= 0 &&
        deepAt(k, k.turn, q, -0.5 * k.room).$1 <= -0.5 * k.room;
    double swing(Quaternion q) => _rot(q, arm.d0.clone()).dot(arm.d0);
    double furthest(_WandKey k) =>
        math.min(math.cos(_wristMost), swing(k.bent) - 1e-6);
    bool wristOnly(_WandKey k) {
      bool clear(Quaternion q) => roomAt(k, q);
      if (clear(k.bend)) return true;
      final most = furthest(k);
""")
r("""    // The key's wand taken out of the arm and the figure, from where the
    // arm and the wrist are.
""","""    // Every way the wrist can give key [k]'s wand room, about each axis the
    // least that does it.
    List<Vector3> wristWays(_WandKey k) {
      final most = furthest(k);
      final ways = [k.eased];
      for (final axis in _round) {
        for (final deg in const [4.0, 9, 15, 22, 30, 39, 50, 62]) {
          final way = axis * (deg * math.pi / 180);
          final q = (_about(way) * k.bent)..normalize();
          if (swing(q) < most || !roomAt(k, q)) continue;
          ways.add(way);
          break;
        }
      }
      return ways;
    }

    // The key's wand taken out of the arm and the figure, from where the
    // arm and the wrist are.
""")
r('''      set((v) => eased(spread(v, _wandLead), _wandLead / 2));
''','''      if (keepArm) {
        // (and the wrist: where it goes one way in a key and another in the
        // next, the same way for all the keys near, the least in all)
        final near = <int>{};
        for (var i = 0; i < n0; i++) {
          final j = i + 1 < n0 ? i + 1 : 0;
          if (j == 0 && !loops) break;
          if ((knots[i].eased - knots[j].eased).length < 0.3) continue;
          for (var d = -8; d <= 9; d++) {
            final n = loops ? (i + d) % n0 : i + d;
            if (n >= 0 && n < n0 && !knots[n].free) near.add(n);
          }
        }
        final sides = [
          for (final (i, k) in knots.indexed)
            near.contains(i) && k.eased.length > 1e-4 ? wristWays(k) : [k.eased],
        ];
        final costs = <List<double>>[], from = <List<int>>[];
        for (var i = 0; i < n0; i++) {
          final c = <double>[], f = <int>[];
          for (final v in sides[i]) {
            var least = i == 0 ? 0.0 : double.infinity;
            var at = 0;
            if (i > 0) {
              for (final (n, u) in sides[i - 1].indexed) {
                final x = costs[i - 1][n] + 6 * (v - u).length;
                if (x < least) (least, at) = (x, n);
              }
            }
            c.add(least + v.length);
            f.add(at);
          }
          costs.add(c);
          from.add(f);
        }
        var n = 0;
        for (var m = 1; m < costs.last.length; m++) {
          if (costs.last[m] < costs.last[n]) n = m;
        }
        for (var i = n0 - 1; i >= 0; i--) {
          knots[i].eased = sides[i][n];
          n = from[i][n];
        }
      }
      set((v) => eased(spread(v, _wandLead), _wandLead / 2));
''')
open(p,'w').write(s)
