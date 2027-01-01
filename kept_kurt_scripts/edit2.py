f='lib/src/facet/weapons_brush.dart'
s=open(f).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
r("""  final du = r / p.ferruleLen;
  var fat = p.ferrule.id == 'clear' ? _quillWire : 0.0;
  for (final (at, f, _) in _ferruleProfile(p)) {
    if ((at - u).abs() <= du + 0.05) fat = math.max(fat, f);
  }
  if (fat == 0) fat = 1.14;
  final wx = mx * (fat + 0.02), wy = my * (fat + 0.02);
""","""  final fat = _ferruleFat(p, u, r / p.ferruleLen);
  final wx = mx * (fat + 0.02), wy = my * (fat + 0.02);
  // (Its corners stand out past that round section, a flat head's most.)
  final section = _BrRing(
    z,
    mx * fat,
    my * fat,
    square: 1 + (p.def.square - 1) * e,
  ).points(8);
""")
r("""    final rim = math.max(r * 0.14, _faceStep);
    final h = id == 'googly'
        ? math.max(r * 0.28, rim + _faceStep)
        : math.max(r * 0.28, _faceStep);
""","""    final low = _proudOf(section, c, n, t, r * 1.2) + _faceStep;
    final rim = math.max(r * 0.14, low);
    final h = id == 'googly'
        ? math.max(r * 0.28, rim + _faceStep)
        : math.max(r * 0.28, low);
""")
r("""/// The part of the convex outline [poly] below""","""/// The fattest the ferrule is within [du] of [u] along it (see
/// [_ferruleProfile]), its wires in; never less than a plain tube.
double _ferruleFat(_BrushPlan p, double u, double du) {
  final prof = _ferruleProfile(p);
  var fat = p.ferrule.id == 'clear' ? _quillWire : 1.14;
  for (var i = 0; i + 1 < prof.length; i++) {
    final (u0, f0, _) = prof[i];
    final (u1, f1, _) = prof[i + 1];
    final lo = math.max(u0, u - du), hi = math.min(u1, u + du);
    if (lo > hi || u1 - u0 < 1e-9) continue;
    for (final v in [lo, hi]) {
      fat = math.max(fat, f0 + (f1 - f0) * (v - u0) / (u1 - u0));
    }
  }
  return fat;
}

/// How far the outline [section] (points in one plane across z) stands
/// out along [n] past [c], within [half] of it along [t] (0: nowhere).
double _proudOf(
  List<Vector3> section,
  Vector3 c,
  Vector3 n,
  Vector3 t,
  double half,
) {
  var out = 0.0;
  for (var i = 0; i < section.length; i++) {
    final a = section[i] - c, b = section[(i + 1) % section.length] - c;
    final ta = a.dot(t), tb = b.dot(t), na = a.dot(n), nb = b.dot(n);
    // (An edge's furthest out is at one of its ends, or where it leaves
    // the strip.)
    if (ta.abs() <= half) out = math.max(out, na);
    if ((tb - ta).abs() < 1e-9) continue;
    for (final at in [-half, half]) {
      final f = (at - ta) / (tb - ta);
      if (f >= 0 && f <= 1) out = math.max(out, na + (nb - na) * f);
    }
  }
  return out;
}

/// The part of the convex outline [poly] below""")
open(f,'w').write(s)
f='test/zz_probe_test.dart'
s=open(f).read()
r("""        for (final k in [0.6, 0.8, 1.0, 1.3, 1.6]) {""","""        for (final k in [0.6, 0.8, 1.0, 1.15, 1.3, 1.45, 1.6]) {""")
r("""            if (a >""","""            if (n.contains('brushFace') && a > 0.05) hits++;
            if (a >""")
r("""      o.writeln('== face""","""      o.writeln('hits $hits');
      o.writeln('== face""")
r("""      final worst =""","""      var hits = 0;
      final worst =""")
r("""          if (hs != null) d =""","""         for (final bb in weaponPartsOf(WeaponSlot.bristles)) {
          d = d.withPart(bb);
          if (hs != null) d =""")
r("""          });
         }""","""          });
         }}""")
r("weaponTypesOf(WeaponKind.brush)) {\n       for","weaponTypesOf(WeaponKind.brush).where((t) => ['flatBrush', 'mopStaff', 'houseBrush'].contains(t.id))) {\n       for")
r("${t.id} ${fe.id} face","${t.id} ${fe.id} ${bb.id} face")
open(f,'w').write(s)
