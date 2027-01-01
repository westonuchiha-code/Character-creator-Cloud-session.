p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp1.dart').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:90]); s=s.replace(a,b)
a=s.index("    final q = Vector3.zero(), axis = tab.normalized();")
b=s.index("    if (within != null) out = wayOut(within, inX, inZ);")
s=s[:a]+"""    final q = Vector3.zero(), mid = Vector3.zero();
    // (what is further off than this does not count)
    const off = 0.02;
    final near = <_In>[];
    final x16 = 0.16 * fig, x05 = 0.05 * fig;
    for (final b in _bunches(pts)) {
      // What of the figure this bunch is near.
      mid.setFrom(b.at);
      hand.transform3(mid);
      final least = math.max(deepest, -off);
      near.clear();
      for (final of in [trunkAt, thighsAt]) {
        for (final f in of) {
          q.setFrom(mid);
          f.inv.transform3(q);
          if (f.shell.near(q, b.r, least)) near.add(f);
        }
      }
      final high = _over(mid, lipsAt, up) + b.r + 0.01 * size > 0;
      final atLips = mid.distanceTo(lipsAt) - b.r < x05;
      final atHead = headH * 0.4 - mid.distanceTo(headC) + b.r > least;
      final a = _over(mid, ta, up);
      final from2 = mid.distanceToSquared(ta) - a * a, wide = x16 + b.r;
      final atTrunk =
          from2 < wide * wide && a > -b.r && a < tab.length + b.r;
      if (near.isEmpty && !high && !atLips && !atHead && !atTrunk) continue;
      for (final p in b.pts) {
        q.setFrom(p);
        hand.transform3(q);
        if (high) above += math.max(0.0, _over(q, lipsAt, up) + 0.01 * size);
        // (the trunk as it is, right up to the hand: a big wand's body is
        // beside the fist)
        if (near.isNotEmpty) {
          final (x, y, z) = (q.x, q.y, q.z);
          final t = shellAt(near, q0..setFrom(q));
          if (hit != null && t > deepest) {
            deepest = t;
            (within, inX, inZ) = (hit, hitX, hitZ);
          }
          q.setValues(x, y, z);
        }
        if (!atLips && !atHead && !atTrunk) continue;
        if (q.distanceToSquared(at) < x16 * x16) continue;
        if (atLips && q.distanceToSquared(lipsAt) < x05 * x05) {
          // (at the lips the mouthpiece touches them: no room asked there)
          final e = -_over(q, lipsAt, faceWay) - lipRoom;
          if (e > deepest) (deepest, out, within) = (e, faceWay, null);
        } else if (atHead) {
          final e = headH * 0.4 - q.distanceTo(headC);
          if (e > deepest) {
            (deepest, out, within) = (e, (q - headC).normalized(), null);
          }
        }
        if (!atTrunk) continue;
        final u = _over(q, ta, tab) / tab.length2;
        if (u < 0 || u > 1) continue;
        final r = q - (ta + tab * u);
        final x = r.dot(side) / (0.12 * fig), z = r.dot(front) / (0.085 * fig);
        final e = (1 - math.sqrt(x * x + z * z)) * 0.085 * fig;
        if (e > deepest) {
          deepest = e;
          within = null;
          out = (side * x + front * z).normalized();
        }
      }
    }
"""+s[b:]
r("  final q = Vector3.zero(), c = Vector3.zero();","  final q = Vector3.zero(), c = Vector3.zero(), q0 = Vector3.zero();")
r("""/// How far the wrist bends (radians)""","""/// How far [p] is from [from] along [way].
double _over(Vector3 p, Vector3 from, Vector3 way) =>
    (p.x - from.x) * way.x + (p.y - from.y) * way.y + (p.z - from.z) * way.z;

/// How far the wrist bends (radians)""")
# aim memo
r("""  // One hold in pose [w]: the hand's place and turn, and where the elbow
  // is sent.
""","""  // The hand's place and turn in a hold, the way the wand points and how far
  // it is pushed out: the same however the elbow is swung, so kept while
  // one pose is looked at.
  final held =
      <
        (double, double, double),
        ({Vector3 hand, Quaternion turn, Vector3 way, double push})
      >{};
  Map<String, Matrix4>? heldIn;

  // One hold in pose [w]: the hand's place and turn, and where the elbow
  // is sent.
""")
a=s.index("    final by = _turn(w[hips.name]!);\n    final st = math.sin(h.tilt);")
b=s.index("    // (the elbow: hanging under the line from the shoulder to the wrist,")
body=s[a:b]
body=body.replace("    final by = _turn(w[hips.name]!);\n","",1)
s=s[:a]+"""    final by = _turn(w[hips.name]!);
    if (!identical(heldIn, w)) {
      heldIn = w;
      held.clear();
    }
    final (:hand, :turn, :way, :push) = held[(h.tilt, h.side, h.roll)] ??= () {
"""+body.replace("\n    ","\n      ").rstrip()+"""
      return (hand: hand, turn: turn, way: way, push: push);
    }();
"""+s[b:]
# cost limit
r("""  // points and the face's looked at too.
  double cost(Map<String, Matrix4> w, _VapeHold h, {bool full = true}) {""","""  // points and the face's looked at too. [most]: no more is asked than
  // whether it is worse than that.
  double cost(
    Map<String, Matrix4> w,
    _VapeHold h, {
    bool full = true,
    double most = double.infinity,
  }) {""")
r("    if (!full) return c;\n","    if (!full || c > most) return c;\n")
r("""      if (f > 0) c += 1500 * f / size;
    }
    // The wand out""","""      if (f > 0) c += 1500 * f / size;
    }
    if (c > most) return c;
    // The wand out""")
r("""  double total(_VapeHold h) {
    var c = 0.0, worst = 0.0;
    for (final s in samples) {
      final one = cost(s, h);
      c += one;
      worst = math.max(worst, one);
    }
    return c / samples.length + worst;
  }
""","""  // ([most]: no more is asked than whether it is worse than that.)
  double total(_VapeHold h, [double most = double.infinity]) {
    var c = 0.0, worst = 0.0;
    for (final s in samples) {
      final one = cost(s, h, most: most);
      c += one;
      worst = math.max(worst, one);
      if (c / samples.length + worst > most) break;
    }
    return c / samples.length + worst;
  }
""")
r("""  for (final (_, h) in coarse.take(36)) {
    final c = total(h);""","""  for (final (_, h) in coarse.take(36)) {
    final c = total(h, least);""")
a=s.index("    final again = [\n"); b=s.index("    if (looked.first.$1 < least) (least, best) = looked.first;")
s=s[:a]+"""    // (the 150 best of them: [coarse] runs from the best on, and the wand
    // only makes a way worse)
    const most = 150;
    final again = <(double, _VapeHold)>[];
    for (final (c, h) in coarse) {
      final last = again.length < most ? double.infinity : again.last.$1;
      if (c >= last) break;
      var all = c + held(mid, h);
      if (all >= last) continue;
      all += held(worst, h);
      if (all >= last) continue;
      var lo = 0, hi = again.length;
      while (lo < hi) {
        final m = (lo + hi) ~/ 2;
        if (again[m].$1 <= all) {
          lo = m + 1;
        } else {
          hi = m;
        }
      }
      again.insert(lo, (all, h));
      if (again.length > most) again.removeLast();
    }
    var so = least;
    final looked = [
      for (final (_, h) in again)
        () {
          final c = total(h, so + 100);
          so = math.min(so, c);
          return (c, h);
        }(),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
"""+s[b:]
s=s.replace("    double held(Map<String, Matrix4> w, _VapeHold h) {","    double heldIn(Map<String, Matrix4> w, _VapeHold h) {")
s=s.replace("held(mid, h)","deepBy(mid, h)").replace("held(worst, h)","deepBy(worst, h)").replace("double heldIn(Map<String, Matrix4> w, _VapeHold h)","double deepBy(Map<String, Matrix4> w, _VapeHold h)").replace("held(b, best) > held(a, best)","deepBy(b, best) > deepBy(a, best)")
r("            final c = total(h);\n            if (c >= least","            final c = total(h, least);\n            if (c >= least")
open(p,'w').write(s)
