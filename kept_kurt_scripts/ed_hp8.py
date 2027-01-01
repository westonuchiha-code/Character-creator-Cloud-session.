p='lib/src/moves/hand_place.dart'; s=open('/tmp/claude-0/s/954265419635/scratchpad/w3/hp7.dart').read()
a=s.index("/// Those of [pts] that stand out furthest, whichever way"); b=s.index("/// The fore arm as it is worn (the skin and what is over it), from the\n/// wrist up")
s=s[:a]+"""/// Those of [pts] that stand out furthest all round, bunch by bunch along
/// the wand (found once): a wand's side lies against the body as much as its
/// ends.
List<Vector3> _outermost(List<Vector3> pts) => _outer[pts] ??= () {
  if (pts.length < 60) return pts;
  final some = _bunches(pts);
  final along = (some.last.at - some.first.at).normalized();
  final across = along.cross(
    along.x.abs() < 0.8 ? Vector3(1, 0, 0) : Vector3(0, 1, 0),
  )..normalize();
  final up = along.cross(across);
  final by = [for (final b in some) ...b.pts];
  const slices = 12, ways = 12;
  final lo = by.first.dot(along);
  final span = math.max(1e-6, by.last.dot(along) - lo);
  final far = List.filled(slices * ways, double.negativeInfinity);
  final at = List<Vector3?>.filled(slices * ways, null);
  for (final p in by) {
    final i = ((p.dot(along) - lo) / span * slices).floor().clamp(
      0,
      slices - 1,
    );
    final x = p.dot(across), y = p.dot(up);
    for (var k = 0; k < ways; k++) {
      final a = k * 2 * math.pi / ways;
      final d = x * math.cos(a) + y * math.sin(a);
      if (d <= far[i * ways + k]) continue;
      far[i * ways + k] = d;
      at[i * ways + k] = p;
    }
  }
  return {for (final p in at) ?p}.toList();
}();

"""+s[b:]
open(p,'w').write(s)
