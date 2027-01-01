p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp4.dart').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r("""    // How deep the wand is with the arm turned [turn] further and the wrist
    // bent [bend], and the way out.
""","""    // (found by the points that stand out furthest, then looked at with
    // every one)
    final outer = _outermost(wandAll);
    var looked = outer;

    // How deep the wand is with the arm turned [turn] further and the wrist
    // bent [bend], and the way out.
""")
r("return deepestIn(k.w, m, wandAll, -k.room, withHead: !draws, most: most);","return deepestIn(k.w, m, looked, -k.room, withHead: !draws, most: most);")
a=s.index("    bool wristOnly(_WandKey k) {"); b=s.index("    // (looked at 20 times a second")
t=s[a:b].replace("wandAll","looked")
t=t.replace("""      var (into, turned) = turnedOut(k, k.turn, null);""","""      final from = k.turn, near = -k.room + 2e-4;
      if (deepAt(k, from, k.bend, near).$1 < near) return;
      var (into, turned) = turnedOut(k, from, null);""")
s=s[:a]+t+s[b:]
r("""      for (final k in knots) {
        clear(k);
      }
      for (var n = 0; n < n0; n++) {
        final a = at[n]""","""      looked = wandAll;
      for (final k in knots) {
        clear(k);
      }
      for (var n = 0; n < n0; n++) {
        final a = at[n]""")
r("""    } else {
      for (final k in keys) {""","""    } else {
      looked = wandAll;
      for (final k in keys) {""")
r("""/// The fore arm as it is worn (the skin and what is over it), from the
/// wrist up to the elbow.
class _Sleeve {""","""final _outer = Expando<List<Vector3>>();

/// Those of [pts] that stand out furthest, whichever way they are looked at
/// (found once).
List<Vector3> _outermost(List<Vector3> pts) => _outer[pts] ??= () {
  const ways = 240;
  final out = <int>{};
  if (pts.isEmpty) return const <Vector3>[];
  for (var n = 0; n < ways; n++) {
    // (evenly all round: a spiral)
    final y = 1 - 2 * (n + 0.5) / ways, a = n * 2.399963;
    final w = math.sqrt(1 - y * y);
    final x = math.cos(a) * w, z = math.sin(a) * w;
    var far = double.negativeInfinity;
    var at = 0;
    for (var i = 0; i < pts.length; i++) {
      final p = pts[i], d = p.x * x + p.y * y + p.z * z;
      if (d > far) (far, at) = (d, i);
    }
    out.add(at);
  }
  return [for (final i in out) pts[i]];
}();

/// The fore arm as it is worn (the skin and what is over it), from the
/// wrist up to the elbow.
class _Sleeve {""")
open(p,'w').write(s)
