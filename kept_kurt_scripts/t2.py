import re
p='test/design_clear_test.dart'
s=open(p).read()
a=s.index("        // (Zipped, it is built as the top itself.)"); b=s.index("        expect(worn.parts.keys, containsAll(parts)",a)
s=s[:a]+"        expect(_garments(worn.spec), contains(id), reason: what);\n"+s[b:]
x="          expect(m.spec.outerPart, isNull, reason: what);\n"
assert s.count(x)==1
s=s.replace(x,"          expect(_garments(m.spec), ['tee_boxy_oversized'], reason: what);\n")
s=s.replace("CharacterDesign _reload(","""/// What [s] wears on its torso, by id: the top (a zipped jacket is built
/// as the top itself), an open jacket's shell, a see-through layer.
List<String> _garments(FacetSpec s) => [
  ?s.topPart,
  ?s.outerPart,
  ?s.clearLayer?.part,
];

CharacterDesign _reload(""",1)
open(p,'w').write(s)
