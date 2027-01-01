import re
f='lib/src/facet/weapons_mesh.dart'
s=open(f).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
r("""  int _newPiece(String kind) {""","""  /// While a stack of layers is built (a face's eye: its rim, white, pupil
  /// and lid): the one point all its faces sort at, before [lift] (null:
  /// each at its own middle). A layer set off its stack's middle then
  /// still sorts over the one it stands on, from every side.
  Vector3? sortAt;

  int _newPiece(String kind) {""")
r("""    if (_ownLift != 0) {
      ox += n.x""","""    final at = sortAt ?? mid;
    if (_ownLift != 0) {
      ox += n.x""")
r("""        ox + mid.x - (a.x""","""        ox + at.x - (a.x""")
r("""        oy + mid.y - (a.y""","""        oy + at.y - (a.y""")
r("""        oz + mid.z - (a.z""","""        oz + at.z - (a.z""")
open(f,'w').write(s)
f='lib/src/facet/weapons.dart'
s=open(f).read()
r("import 'dart:ui' as ui;\n","import 'dart:ui' as ui;\nimport 'dart:io' show Platform;\n")
open(f,'w').write(s)

f='lib/src/facet/weapons_brush.dart'
s=open(f).read()
# rings refactor
i=s.index("  _BrRing at(double u, double k) {\n    final e = u"); j=s.index("  _brLoft(\n    b,\n    rings,\n    _metal,",i)
s=s[:i]+"""  _BrRing at(double u, double k) => _ferruleRing(p, rTop, u, k);
  final rings = _ferruleRings(p, rTop);
"""+s[j:]
r("  final sq = p.def.square, boxed = p.def.sides == 4;\n  final prof = _ferruleProfile(p);\n  _BrRing at","  final prof = _ferruleProfile(p);\n  _BrRing at")
r("/// The ferrule: from the handle's last ring to the bristles' root, round\n","""/// The ferrule's ring at [u] along it, [k] times as fat as its plain run.
_BrRing _ferruleRing(_BrushPlan p, double rTop, double u, double k) {
  final sq = p.def.square, boxed = p.def.sides == 4;
  final e = u * u * (3 - 2 * u);
  return _BrRing(
    p.zTop + p.ferruleLen * u,
    (rTop + (p.rootX - rTop) * e) * k,
    (rTop + (p.rootY - rTop) * e) * k,
    // (Round at the handle, the root's own section at the root.)
    square: boxed ? (u >= 0.999 ? 0 : 1 + (sq - 1) * e) : 1 + (sq - 1) * e,
  );
}

/// The ferrule's rings, one to a step of its profile.
List<_BrRing> _ferruleRings(_BrushPlan p, double rTop) {
  final rings = [
    for (final (u, k, _) in _ferruleProfile(p)) _ferruleRing(p, rTop, u, k),
  ];
  // (A comb's root is a box of four corners: the ferrule ends in eight
  // on its outline, its last ring the box's own, each side's middle a
  // corner too.)
  if (p.def.sides == 4) {
    rings[rings.length - 1] = _BrRing(p.zRoot, p.rootX, p.rootY, square: 0);
  }
  return rings;
}

/// The ferrule: from the handle's last ring to the bristles' root, round
""")
r("/// Eyes on the ferrule's flat (its +x side).\n","""/// How far along [n] from [q] the skin over [rings] is furthest out (null:
/// the line through [q] misses it).
double? _skinAt(List<List<Vector3>> rings, Vector3 q, Vector3 n) {
  double? best;
  void tri(Vector3 a, Vector3 b, Vector3 c) {
    final e1 = b - a, e2 = c - a;
    final h = n.cross(e2), det = e1.dot(h);
    if (det.abs() < 1e-14) return;
    final o = q - a;
    final v = o.dot(h) / det;
    if (v < -1e-6 || v > 1 + 1e-6) return;
    final g = o.cross(e1), w = n.dot(g) / det;
    if (w < -1e-6 || v + w > 1 + 1e-6) return;
    final d = e2.dot(g) / det;
    if (best == null || d > best!) best = d;
  }

  for (var j = 0; j + 1 < rings.length; j++) {
    final a = rings[j], c = rings[j + 1];
    for (var k = 0; k < a.length; k++) {
      final m = (k + 1) % a.length;
      tri(a[k], a[m], c[m]);
      tri(a[k], c[m], c[k]);
    }
  }
  return best;
}

double _kp(String k, double d) => double.parse(Platform.environment[k] ?? '$d');

/// Eyes on the ferrule's flat (its +x side).
""")
r("""  for (final s in const [-1.0, 1.0]) {
    final (x, n) = on(s * ey);""","""  final skin = [
    for (final ring in _ferruleRings(p, rTop)) ring.points(8),
  ];
  for (final s in const [-1.0, 1.0]) {
    final (x, n) = on(s * ey);""")
r("""    // The white, then the pupil on it (a googly""","""    // An eye's foot: its sides down to the ferrule's own skin, no deeper
    // (what ran on inside it would sort through it).
    void seated(List<(double, double)> poly, double top, int slot, double tone) {
      const steps = 6;
      final deep = [
        for (final (a, bb) in poly)
          _skinAt(skin, at(a, bb, 0), n) ?? foot - _faceStep,
      ];
      if (_kp('K_SEAT', 1) == 0) for (var i=0;i<deep.length;i++) deep[i]=foot;
      final low = [...deep];
      if (_kp('K_SEAT', 1) != 0)
      for (var i = 0; i < poly.length; i++) {
        final j = (i + 1) % poly.length;
        final (a0, b0) = poly[i];
        final (a1, b1) = poly[j];
        var gap = 0.0;
        for (var q = 1; q < steps; q++) {
          final f = q / steps;
          final d = _skinAt(
            skin,
            at(a0 + (a1 - a0) * f, b0 + (b1 - b0) * f, 0),
            n,
          );
          if (d == null) continue;
          gap = math.max(gap, deep[i] + (deep[j] - deep[i]) * f - d);
        }
        low[i] = math.min(low[i], deep[i] - gap);
        low[j] = math.min(low[j], deep[j] - gap);
      }
      b.piece('prism', () {
        final inside = at(0, 0, top / 2);
        for (var i = 0; i < poly.length; i++) {
          final j = (i + 1) % poly.length;
          final (a0, b0) = poly[i];
          final (a1, b1) = poly[j];
          b.face(
            [
              at(a0, b0, top),
              at(a1, b1, top),
              at(a1, b1, math.min(top, low[j])),
              at(a0, b0, math.min(top, low[i])),
            ],
            slot,
            inside: inside,
            tone: tone,
          );
        }
        b.face(
          [for (final (a, bb) in poly) at(a, bb, top)],
          slot,
          inside: inside,
          tone: tone,
        );
      });
    }

    final d0 = _kp('K_D0', 0.014), dn = _kp('K_DN', 0.0), st = _kp('K_ST', 0.004), eb = _kp('K_EB', 0.0005), zz = _kp('K_Z', 0);
    final key = _kp('K_KEY', 1) == 1;
    (Vector3?, double) lay(int i, double old) => key ? (n, 1e-9) : (Vector3(1, 0, 0), old);
    void stand(int i, double old, void Function() f, {double side = 0}) {
      if (key) b.sortAt = c + Vector3(d0, 0, zz) + n * (dn + st * i) + Vector3(0, 0, eb * side);
      b.tagged(b.slot, role: b.role, lift: lay(i, old), f);
      b.sortAt = null;
    }

    // The white, then the pupil on it (a googly""")
r("      b.prism(disc(r * 1.2), foot, rim, at, _second, tone: 0.4, capLo: false);","      stand(0, 0.014, () => seated(disc(r * 1.2), rim, _second, 0.4));")
r("""        lift: (Vector3(1, 0, 0), 0.019),
        () => b.prism(disc(r), rim, h, at, 6, tone: 0.2, capLo: false),
""","""        () => stand(1, 0.019, () => b.prism(disc(r), rim, h, at, 6, tone: 0.2, capLo: false)),
""")
r("      b.prism(disc(r), foot, h, at, 6, tone: 0.2, capLo: false);","      stand(1, 0.014, () => seated(disc(r), h, 6, 0.2));")
r("""      lift: (Vector3(1, 0, 0), 0.026),
      () => b.prism(
        seen,
        h,
        h + proud,
        at,
        _black,
        tone: 0.5,
        capLo: false,
        open: cut,
      ),""","""      () => stand(2, 0.026, () => b.prism(
        seen,
        h,
        h + proud,
        at,
        _black,
        tone: 0.5,
        capLo: false,
        open: cut,
      ), side: id == 'sleepy' ? -1 : 0),""")
r("""        lift: (Vector3(1, 0, 0), 0.03),
        () => b.prism(
          [(-r, 0), (r, 0), (r * 0.7, r * 0.72), (-r * 0.7, r * 0.72)],
          h,
          h + proud * 1.4,
          at,
          _metal,
          tone: 0.45,
          capLo: false,
        ),""","""        () => stand(2, 0.03, () => b.prism(
          [(-r, 0), (r, 0), (r * 0.7, r * 0.72), (-r * 0.7, r * 0.72)],
          h,
          h + proud * 1.4,
          at,
          _metal,
          tone: 0.45,
          capLo: false,
        ), side: 1),""")
open(f,'w').write(s)
