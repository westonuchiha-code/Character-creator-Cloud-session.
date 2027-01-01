p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp8.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r("sleeve.holds(looked, q, 0)","sleeve.holds(wandAll, q, 0)")
r("sleeve.holds(looked, k.bend)","sleeve.holds(wandAll, k.bend)")
r("sleeve.nudged(looked, k.bend)","sleeve.nudged(wandAll, k.bend)")
r("              looked,\n              k.bend,","              wandAll,\n              k.bend,")
r("""    for (var pass = 0; pass < 6; pass++) {
      final more = <int, double>{};
      for (var i = 0; i + 1 < count; i++) {
        final t0""","""    // (after the first time, only by the keys that went elsewhere)
    var went = List.filled(count, true);
    for (var pass = 0; pass < 6; pass++) {
      final more = <int, double>{};
      for (var i = 0; i + 1 < count; i++) {
        if (!went[i] && !went[i + 1]) continue;
        final t0""")
r("""        if (deep <= 0) continue;
        for (final k in [i, (i + 1) % last]) {""","""        if (deep <= 0) continue;
        went[i] = went[i + 1] = true;
        for (final k in [i, (i + 1) % last]) {""")
r("""      if (pass < 4) level();
      put();
    }
""","""      if (pass < 4) level();
      final was = [
        for (final c in [arm.cu, arm.ch]) Float32List.fromList(c.values),
      ];
      put();
      went = [
        for (var i = 0; i < count; i++)
          [arm.cu, arm.ch].indexed.any((c) {
            for (var n = i * 4; n < i * 4 + 4; n++) {
              if (c.$2.values[n] != was[c.$1][n]) return true;
            }
            return false;
          }),
      ];
    }
""")
r("""  final coarse = <(double, _VapeHold)>[];
""","""  // (one that is worse than 36 others is not worked out to the end: what it
  // costs is then at least that, [atLeast])
  final coarse = <(double, _VapeHold)>[];
  final atLeast = <_VapeHold>{};
  final top = <double>[];
""")
r("""          coarse.add((cost(mid, h, full: false), h));
""","""          final most = top.length < 36 ? double.infinity : top.last;
          final c = cost(mid, h, full: false, most: most);
          coarse.add((c, h));
          if (c > most) {
            atLeast.add(h);
            continue;
          }
          var n = top.length;
          while (n > 0 && top[n - 1] > c) {
            n--;
          }
          top.insert(n, c);
          if (top.length > 36) top.removeLast();
""")
r("""      if (c >= last) break;
      var all = c + deepBy(mid, h);
""","""      if (c >= last) break;
      final own = atLeast.contains(h) ? cost(mid, h, full: false) : c;
      if (own >= last) continue;
      var all = own + deepBy(mid, h);
""")
r("""    // The arm out of the trunk and the head: the upper arm from half way
    // down""","""    if (c > most) return c;
    // The arm out of the trunk and the head: the upper arm from half way
    // down""")
r("""    // The wrist nearly straight: bent toward the palm or the back, and""","""    if (c > most) return c;
    // The wrist nearly straight: bent toward the palm or the back, and""")
open(p,'w').write(s)
