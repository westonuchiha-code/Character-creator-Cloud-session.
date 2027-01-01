f='lib/src/facet/weapons_brush.dart'
s=open(f).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
# 1. the ferrule's profile, shared
a=s.index("  final id = p.ferrule.id;\n  final bands = p.fo.i('bands');\n  final sq")
r("""  final id = p.ferrule.id;
  final bands = p.fo.i('bands');
  final sq = p.def.square, boxed = p.def.sides == 4;
  // (u 0 the handle, 1 the root; how much fatter; the band's colour)
  final prof = <(double, double, int)>[(0, 1, _metal)];
""","""@@A@@""")
i=s.index("@@A@@"); j=s.index("  _BrRing at(double u, double k) {",i)
body=s[i+5:j]
s=s[:i]+"""  final id = p.ferrule.id;
  final bands = p.fo.i('bands');
  final sq = p.def.square, boxed = p.def.sides == 4;
  final prof = _ferruleProfile(p);
"""+s[j:]
body=body.rstrip()+"\n  return prof;\n}\n\n"
fn="""/// The ferrule's profile: (u 0 the handle, 1 the root; how much fatter
/// than the plain run between them; the band's colour).
List<(double, double, int)> _ferruleProfile(_BrushPlan p) {
  final id = p.ferrule.id;
  final bands = p.fo.i('bands');
  final prof = <(double, double, int)>[(0, 1, _metal)];
"""+body
r("/// The ferrule: from the handle's last ring to the bristles' root, round\n", fn+"/// The ferrule: from the handle's last ring to the bristles' root, round\n")
# 2. wire's fatness named
r("            at(u - 0.02, 1.22),\n            at(u + 0.02, 1.22),","            at(u - 0.02, _quillWire),\n            at(u + 0.02, _quillWire),")
r("/// The ferrule's profile: (u 0","""/// How much fatter than the ferrule's plain run a clear quill's wires are.
const _quillWire = 1.22;

/// The ferrule's profile: (u 0""")
# 3. the face
r("""  final wx = (rTop + (p.rootX - rTop) * e) * 1.16;
  final wy = (rTop + (p.rootY - rTop) * e) * 1.16;
  final z = p.zTop + p.ferruleLen * u;
  final r = math.min(wy * 0.44, p.ferruleLen * 0.4) * k;
""","""  final mx = rTop + (p.rootX - rTop) * e, my = rTop + (p.rootY - rTop) * e;
  final z = p.zTop + p.ferruleLen * u;
  final r = math.min(my * 1.16 * 0.44, p.ferruleLen * 0.4) * k;
  // (Seated on the ferrule where it is fattest under the eyes: a wound or
  // banded one stands further out than a crimped tube.)
  final du = r / p.ferruleLen;
  var fat = p.ferrule.id == 'clear' ? _quillWire : 0.0;
  for (final (at, f, _) in _ferruleProfile(p)) {
    if ((at - u).abs() <= du + 0.05) fat = math.max(fat, f);
  }
  if (fat == 0) fat = 1.14;
  final wx = mx * (fat + 0.02), wy = my * (fat + 0.02);
""")
r("""    final h = r * 0.28;
    // The white, then""","""    // (Each layer stands at least [_faceStep] off the one under it,
    // however small the eye.)
    final rim = math.max(r * 0.14, _faceStep);
    final h = id == 'googly'
        ? math.max(r * 0.28, rim + _faceStep)
        : math.max(r * 0.28, _faceStep);
    // The white, then""")
r("b.prism(disc(r * 1.2), 0, h * 0.5, at,","b.prism(disc(r * 1.2), 0, rim, at,")
r("b.prism(disc(r), h * 0.5, h, at,","b.prism(disc(r), rim, h, at,")
r("""    b.tagged(
      WeaponSlot.brushFace,
      role: 'pupil',
      lift: (Vector3(1, 0, 0), 0.026),
      () => b.prism(
        [for (final (a, c2) in disc(pr, 6)) (a + pa, c2 + pb)],
        h,
        h + r * 0.1,
        at,
        _black,
        tone: 0.5,
        capLo: false,
      ),
    );
""","""    final pupil = [for (final (a, c2) in disc(pr, 6)) (a + pa, c2 + pb)];
    // (Under a lid the pupil ends at the lid's edge, its side there left
    // out: whole, its top would lie in the lid's own.)
    final (seen, cut) = id == 'sleepy' ? _below(pupil, 0) : (pupil, <int>{});
    final proud = math.max(r * 0.1, _faceStep);
    b.tagged(
      WeaponSlot.brushFace,
      role: 'pupil',
      lift: (Vector3(1, 0, 0), 0.026),
      () => b.prism(
        seen,
        h,
        h + proud,
        at,
        _black,
        tone: 0.5,
        capLo: false,
        open: cut,
      ),
    );
""")
r("""          h + r * 0.14,
""","""          h + proud * 1.4,
""")
r("""/// Eyes on the ferrule's flat (its +x side).
""","""/// How far a face's layer stands off the one under it, at least (m):
/// nearer than a millimetre two layers are one to the eye and to the
/// draw order (and the smallest hands carry a brush at 0.7 of its size).
const _faceStep = 0.0012;

/// The part of the convex outline [poly] below [top] (its second
/// coordinate), and which of its edges is the cut.
(List<(double, double)>, Set<int>) _below(
  List<(double, double)> poly,
  double top,
) {
  final out = <(double, double)>[], cut = <int>{};
  for (final (i, (a0, b0)) in poly.indexed) {
    final (a1, b1) = poly[(i + 1) % poly.length];
    if (b0 <= top) out.add((a0, b0));
    if ((b0 <= top) == (b1 <= top)) continue;
    // (Going up through it: the cut runs from here to where the outline
    // comes down again.)
    if (b0 <= top) cut.add(out.length);
    out.add((a0 + (a1 - a0) * (top - b0) / (b1 - b0), top));
  }
  return (out, cut);
}

/// Eyes on the ferrule's flat (its +x side).
""")
open(f,'w').write(s)
