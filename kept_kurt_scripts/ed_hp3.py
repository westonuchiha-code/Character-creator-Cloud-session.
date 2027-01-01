p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp2.dart').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:90]); s=s.replace(a,b)
r("""  coarse.sort((a, b) => a.$1.compareTo(b.$1));
  var best = coarse.first.$2;
""","""  final first = _best(coarse, 36);
  var best = first.first.$2;
""")
r("in coarse.take(36)) {","in first) {")
r("""    // (the 150 best of them: [coarse] runs from the best on, and the wand
    // only makes a way worse)
""","""    // (the 150 best of them: looked at from the best on, and the wand only
    // makes a way worse)
""")
r("    for (final (c, h) in coarse) {\n","    for (final (c, h) in _best(coarse, coarse.length)) {\n")
r("""/// How far [p] is from [from] along [way].""","""/// The [n] of [of] that cost least, from the best on.
List<(double, _VapeHold)> _best(List<(double, _VapeHold)> of, int n) {
  // (by the numbers alone: a sort of the records takes longer than working
  // them out)
  final cost = Float64List.fromList([for (final (c, _) in of) c]);
  final by = Float64List.fromList(cost)..sort();
  final most = by[math.min(n, by.length) - 1];
  final at = [
    for (var i = 0; i < cost.length; i++)
      if (cost[i] <= most) i,
  ]..sort((a, b) => cost[a] < cost[b] ? -1 : (cost[a] > cost[b] ? 1 : a - b));
  return [for (final i in at.take(n)) of[i]];
}

/// How far [p] is from [from] along [way].""")
open(p,'w').write(s)
