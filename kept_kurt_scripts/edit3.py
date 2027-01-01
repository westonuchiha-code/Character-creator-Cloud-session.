f='lib/src/facet/weapons_brush.dart'
s=open(f).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
r("""  final section = _BrRing(
    z,
    mx * fat,
    my * fat,
    square: 1 + (p.def.square - 1) * e,
  ).points(8);
""","""  // A big eye reaches down over the handle's end too.
  final under = [
    _BrRing(
      z,
      mx * fat,
      my * fat,
      square: 1 + (p.def.square - 1) * e,
    ).points(8),
    if (z - r * 1.2 < p.zTop) _BrRing(z, rTop, rTop).points(8),
  ];
""")
r("""    final low = _proudOf(section, c, n, t, r * 1.2) + _faceStep;
""","""    final low =
        _faceStep +
        [
          for (final section in under) _proudOf(section, c, n, t, r * 1.2),
        ].reduce(math.max);
    //PROBE
""")
open(f,'w').write(s)
