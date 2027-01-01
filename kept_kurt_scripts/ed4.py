import re
def sub(p,*prs):
    s=open(p).read()
    for a,b in prs:
        assert a in s,(p,a); s=s.replace(a,b)
    open(p,'w').write(s)
K='packages/character_kit/lib/src/facet/'
sub(K+'hand_set.dart',("  Vector3 _mirror(Vector3 p) => Vector3(p.x * side, p.y, p.z);\n\n",""))
sub(K+'hand_shapes.dart',("""/// The hand shapes a character's .glb carries, on each side.
const facetHandShapes = [HandShape.open, HandShape.fist, HandShape.claw];""",
"""/// The hand shapes a character's .glb carries, on each side: the standard
/// set, then the optional gesture hands ([HandShape.optional]).
const facetHandShapes = HandShape.values;"""),
("  for (final (side, s) in const [(1.0, 'L'), (-1.0, 'R')]) {\n    final mine = s == 'L' ? model.handL : model.handR;\n    if (!facetHandShapes.contains(mine)) return null;\n","  for (final (side, s) in const [(1.0, 'L'), (-1.0, 'R')]) {\n    final mine = s == 'L' ? model.handL : model.handR;\n"))
sub(K+'hand_export.dart',("""// ([facetHandShapes]: open, a fist, the claw that shows off a vape wand)
// is a mesh of its own on each side, `mesh_hand_<L|R>_<shape>`. Nothing
// is animated: a game shows one shape per side and hides the rest.
""","""// ([facetHandShapes]: the standard set, then the optional gesture hands)
// is a mesh of its own on each side, `mesh_hand_<L|R>_<shape>`. Nothing
// is animated: a game shows one shape per side and hides the rest. The
// gesture hands are marked (`optional`), so a game can leave them out.
"""),
("  'shapes': [for (final s in facetHandShapes) s.name],\n","""  'shapes': [
    for (final s in facetHandShapes)
      if (!s.optional) s.name,
  ],
  'optional': [
    for (final s in facetHandShapes)
      if (s.optional) s.name,
  ],
  // Names shapes had in older files, and what they are here.
  'oldNames': {
    for (final e in HandShape.oldNames.entries) e.key: e.value.name,
  },
"""),
("        if (o.side == side) o.shape.name: o.meshName,\n","""        if (o.side == side) o.shape.name: o.meshName,
      // (a shape's old name finds it too)
      for (final e in HandShape.oldNames.entries)
        e.key: h
            .firstWhere((o) => o.side == side && o.shape == e.value)
            .meshName,
"""),
("      'read). As written, the default shapes show. Each '\n","      'read). As written, the default shapes show. The shapes in optional '\n      'are gesture hands no clip uses: a game can leave them out. Each '\n"))
sub(K+'gltf_export.dart',("              'handShape': hand.shape.name,\n","              'handShape': hand.shape.name,\n              if (hand.shape.optional) 'optional': true,\n"))
sub(K+'character.dart',("fist round a grip, or the claw that shows off a vape wand.","fist round a grip, or the cup that shows off a vape wand."),("(`HandShape.claw`: the C-grip that shows","(`HandShape.cup`: the C-grip that shows"))
sub('apps/character_creator/lib/src/render.dart',("HandShape.claw","HandShape.cup"))
sub('apps/battle_test/lib/src/field.dart',("HandShape.claw","HandShape.cup"))
sub('apps/clip_studio/tool/summon_movie_test.dart',("HandShape.claw","HandShape.cup"))
sub('apps/clip_studio/tool/summon_kinds_test.dart',("HandShape.claw","HandShape.cup"))
sub('apps/character_creator/lib/src/glb_moves.dart',("Loadout.vape => HandShape.claw","Loadout.vape => HandShape.cup"),("a vape wand in the claw, the rest open","a vape wand in the cup hand, the rest open"),
("""/// [hands] for move [id]: a hand that holds one of its props a fist.
Map<String, String> clipHands(String id, Map<String, String> hands) => {
  ...hands,
""","""/// [hands] for move [id]: a hand that holds one of its props a fist. (A
/// shape's old name comes out as what it is now: [HandShape.named].)
Map<String, String> clipHands(String id, Map<String, String> hands) => {
  for (final e in hands.entries) e.key: HandShape.named(e.value).name,
"""),
("        (p['handShape'] as String?) ?? HandShape.fist.name,","        HandShape.named((p['handShape'] as String?) ?? 'fist').name,"))
p='apps/character_creator/lib/src/moves/hand_place.dart'
sub(p,("import 'package:engine3d/engine3d.dart';\n","import 'package:character_kit/facet.dart' show cupRest;\nimport 'package:engine3d/engine3d.dart';\n"),
("""  final (cupX, cupY) = cupRest(const [
    (-_slimPen, 0), (_slimPen, 0), (0, -_slimPen), (0, _slimPen), //
    (-_slimPen * 0.707, -_slimPen * 0.707),
  ]);""","""  final (cupX, cupY) = cupRest([
    for (var a = 0.0; a < 6.28; a += math.pi / 8)
      (_slimPen * math.cos(a), _slimPen * math.sin(a)),
  ]);"""))
