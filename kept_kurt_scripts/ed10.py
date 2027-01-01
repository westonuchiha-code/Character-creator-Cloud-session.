import re
p='lib/src/facet/hand_set.dart'
s=open(p).read()
i=s.index("  void build(HandShape shape) {"); j=s.index("  /// A stiff blade: straight, square edged")
sw=s[i:j]
def case(name):
    m=re.search(r"      case HandShape\.%s:\n(.*?)(?=      case HandShape|    \}\n  \}\n)"%name,sw,re.S); return m[1]
meth=""
for n,doc in [("relaxed","Slightly curled."),("flat","The palm on one plane ([palmPlane]), the thumb out along it."),("grab","A claw: spread, its far joints hooked hard.")]:
    body=re.sub(r"^  ","",case(n),flags=re.M)
    meth+="  /// %s\n  void _%s() {\n%s  }\n\n"%(doc,n,body)
s=s[:i]+meth+s[j:]
names=[("Relaxed","_relaxed()"),("Flat","_flat()"),("Grip","_grip()"),("Pinch","_pinch()"),("Grab","_grab()"),("Clasped","_clasped()"),("Chop","_chop()"),
("Point","_gesture(from: 3)"),("Peace","_gesture(from: 2, fan: 0.8)"),("FingerGun","_gesture(from: 2, thumb: true)"),("ThumbsUp","_gesture(from: 4, thumb: true)")]
f=""
for n,c in names:
    e=n[0].lower()+n[1:]
    f+="/// Builds a [HandShape.%s] hand on [side] (1 the left, -1 the right).\nvoid build%sHand(FacetBuilder b, FacetSpec s, double side) =>\n    _HandSet(b, s, side).%s;\n\n"%(e,n,c)
s=s.replace("/// One ring of a mitt:",f+"/// One ring of a mitt:",1)
open(p,'w').write(s)
p='lib/src/facet/body.dart'; s=open(p).read()
old=s[s.index("  if (shape == HandShape.cup) return buildCup(b, s, side);"):s.index("  final fist = shape == HandShape.fist;\n")]
new="  switch (shape) {\n    case HandShape.open || HandShape.fist:\n      break;\n    case HandShape.cup:\n      return buildCupHand(b, s, side);\n"
for n,_ in names:
    new+="    case HandShape.%s:\n      return build%sHand(b, s, side);\n"%(n[0].lower()+n[1:],n)
new+="  }\n"
s=s.replace(old,new).replace("buildCup]","buildCupHand]").replace("void buildCup(","void buildCupHand(")
open(p,'w').write(s)
p='../../apps/character_creator/tool/hand_set_sheet_test.dart'; s=open(p).read()
s=s.replace("//   FROM=glb ","//   SHAPES=grip,pinch     only these shapes (the file is hands_<base>_<them>)\n//   FROM=glb ",1)
s=s.replace("const _held =","const _shapes = String.fromEnvironment('SHAPES');\nconst _held =",1)
s=s.replace("final shapes = facetHandShapes;","final shapes = [\n        for (final h in facetHandShapes)\n          if (_shapes.isEmpty || _shapes.split(',').contains(h.name)) h,\n      ];")
s=s.replace("hands_$who${_glb ? '_glb' : ''}.png","hands_$who${_shapes.isEmpty ? '' : '_${_shapes.replaceAll(',', '_')}'}'\n          '${_glb ? '_glb' : ''}.png")
s=s.replace("final block = _side","final across = math.min(2, shapes.length);\n      final block = _side").replace("final width = block * 2","final width = block * across").replace("for (var c = 0; c < 2; c++)","for (var c = 0; c < across; c++)")
open(p,'w').write(s)
