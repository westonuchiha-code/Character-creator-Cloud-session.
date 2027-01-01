p='lib/src/facet/body.dart'; s=open(p).read()
# drop wave
a=s.index("/// The waving hand ([HandShape.wave])"); b=s.index("/// A chunky shoe: a thick sole")
s=s[:a]+s[b:]
a=s.index("/// How a hand is built. [open]"); b=s.index("  final fist = shape == HandShape.fist;\n")
s=s[:a]+'''/// A hand: palm and fingers in one tapered block, a mitt, with no thumb
/// of its own (one that turned the wrong way in a move made the arm look
/// broken). [HandShape.open] and [HandShape.fist] are built here: a fist
/// is the same block closed round [fistGrip], shorter and deeper, the
/// fingers curled to the palm side. [HandShape.cup] is [buildCup]; the
/// others are in hand_set.dart.
void buildHand(
  FacetBuilder b,
  FacetSpec s,
  double side, {
  HandShape shape = HandShape.open,
}) {
  if (shape == HandShape.cup) return buildCup(b, s, side);
  if (shape != HandShape.open && shape != HandShape.fist) {
    return _HandSet(b, s, side).build(shape);
  }
'''+s[b:]
s=s.replace("/// The cupped hand ([HandShape.claw])","/// The cupped hand ([HandShape.cup])").replace("void buildClaw(","void buildCup(")
# part directive
i=s.rindex("\nimport '"); j=s.index("\n",i+1)
import re
m=list(re.finditer(r"^(import|export)[^;]*;\n",s,re.M))[-1]
s=s[:m.end()]+"\npart 'hand_set.dart';\n"+s[m.end():]
open(p,'w').write(s)
