p='lib/src/facet/hand_set.dart'
s=open(p).read()
s=s.replace("""        for (final (drop, thick) in const [
          (knuckle, 0.8),""","""        for (final (drop, thick) in const [
          (knuckle - 0.03, 0.78),""")
s=s.replace("final t = (drop - knuckle) / (1.12 - knuckle);","final t = math.max(0.0, (drop - knuckle) / (1.12 - knuckle));")
a=s.index("    const deg = math.pi / 180;\n    // (out of the tip's palm face)"); b=s.index("    _nub(Vector3(-th * 0.7, -0.2 * len, hw * 0.44)")
s=s[:a]+"""    // (out of the tip's palm face)
    final (:at, :up) = _pinchHold(rings.last);
    final r = th * 0.6, end = 0.78;
    final face = at + up * (pinchGap / 2 + r * end);
"""+s[b:]
s=s.replace("""  /// Half of two hands together:""","""  /// The middle of what the pinch holds (from the wrist), and the way from
  /// its [tip] to its thumb.
  ({Vector3 at, Vector3 up}) _pinchHold(_HandRing tip) {
    final a = tip.turn * math.pi / 180;
    final up = Vector3(-math.cos(a), math.sin(a), 0);
    final back = Vector3(math.sin(a), math.cos(a), 0);
    return (
      at:
          Vector3(tip.x, tip.y, tip.z) +
          up * (tip.thick + pinchGap / 2) +
          back * (th * 0.3),
      up: up,
    );
  }

  /// Half of two hands together:""",1)
s=s.replace("""    final rings = _bent(const [
      (0.44, -6, 1.06, 1.02, 0),
      (0.3, 42, 0.86, 0.86, 0.16),
      (0.24, 84, 0.42, 0.5, 0.42),
    ]);
    _mitt(rings);
    final tip = rings.last;
""","""    final rings = _pinchRings;
    _mitt(rings);
""")
s=s.replace("""  /// The block bent over to a narrow tip""","""  List<_HandRing> get _pinchRings => _bent(const [
    (0.44, -6, 1.06, 1.02, 0),
    (0.3, 42, 0.86, 0.86, 0.16),
    (0.24, 84, 0.42, 0.5, 0.42),
  ]);

  /// The block bent over to a narrow tip""")
s=s.replace("""/// One ring of a mitt:""","""/// The middle of what a [HandShape.pinch] on [side] holds (bind pose, as
/// [fistGrip] says for a fist), and the way from its finger tip to its
/// thumb: a thin thing lies across that way in the [pinchGap].
({Vector3 at, Vector3 up}) pinchHold(FacetSpec s, double side) {
  final set = _HandSet(FacetBuilder(Tex.page.toDouble()), s, side);
  final h = set._pinchHold(set._pinchRings.last);
  final at = set.wrist + h.at;
  return (
    at: Vector3(at.x * side, at.y, at.z),
    up: Vector3(h.up.x * side, h.up.y, h.up.z),
  );
}

/// One ring of a mitt:""",1)
open(p,'w').write(s)
p='lib/facet.dart'; s=open(p).read(); s=s.replace("        pinchGap,\n","        pinchGap,\n        pinchHold,\n"); open(p,'w').write(s)
p='../../apps/character_creator/tool/hand_set_sheet_test.dart'; s=open(p).read()
s=s.replace("import 'package:character_kit/src/facet/hand_shapes.dart' show keepFacetTriangles;\n","").replace("import 'package:character_kit/src/facet/hand_shapes.dart'\n    show keepFacetTriangles;\n","")
i=s.index("          if (_held) {"); j=s.index("          scene.root.add(holder);")
s=s[:i]+"""          if (_held && shape == HandShape.grip) {
            holder.add(
              _bar(
                fistGrip(spec, s),
                Vector3(0, -math.sin(swordSeat), math.cos(swordSeat)),
                gripBar(spec.handW),
                spec.handW * 2,
                0xFF2E8BC0,
              ),
            );
          }
          if (_held && shape == HandShape.pinch) {
            final h = pinchHold(spec, s);
            final way = h.up.cross(Vector3(0, 0, 1)).normalized();
            final out = (way * -s + Vector3(0, 0, 1.4)).normalized();
            holder.add(
              _bar(h.at + out * 0.02, out, pinchGap / 2, 0.085, 0xFFF2F0E6),
            );
          }
"""+s[j:]
open(p,'w').write(s)
