p='tool/hand_set_sheet_test.dart'; s=open(p).read()
a=s.index("          Node hand;\n"); b=s.index("          final s = side == 'L' ? 1.0 : -1.0;")
s=s[:a]+"""          final Node hand;
          if (loaded != null) {
            final node = _find(
              loaded.node,
              'mesh_hand_${side}_${shape.name}',
            )!..visible = true;
            hand = node.children.firstWhere((n) => n.mesh != null);
            hand.skin!.joints.setAll(0, skin0!.joints);
            hand.skin!.inverseBind.setAll(0, skin0.inverseBind);
            updateSkins(loaded.node);
          } else {
            figure.setHandShape(side, shape);
            updateSkins(figure.root);
            hand = figure.root.children.firstWhere(
              (n) => n.name == 'skin:hand${side}_${shape.name}',
            );
          }
"""+s[b:]
s=s.replace("""          )..add(hand);
          if (_held) {""","""          );
          for (final (mesh, material) in [
            (hand.mesh!, hand.material),
            ...fore[side]!,
          ]) {
            holder.add(
              Node(
                mesh: mesh,
                material: material,
                sortGroup: facetSortGroup,
              ),
            );
          }
          if (_held) {""")
s=s.replace("""      final figure = await instantiateFacet(model);
""","""      final figure = await instantiateFacet(model);
      // The fore arm (its sleeve too), for the hand to be on.
      final fore = {
        for (final (side, joint) in const [('L', 6), ('R', 9)])
          side: [
            for (final e in model.parts.entries)
              if (_only(e.value, joint) case final m?)
                (
                  m,
                  figure.root.children
                      .firstWhere((n) => n.name == 'skin:${e.key}')
                      .material,
                ),
          ],
      };
""")
s=s.replace("""void main() {
""","""/// What of [fm] goes all with [joint].
Mesh? _only(FacetMesh fm, int joint) {
  final m = fm.mesh;
  bool on(int v) {
    var w = 0.0;
    for (var k = 0; k < 4; k++) {
      if (fm.joints[v * 4 + k] == joint) w += fm.weights[v * 4 + k];
    }
    return w > 0.45;
  }

  final keep = [
    for (var t = 0; t < m.triangleCount; t++)
      if ([0, 1, 2].every((c) => on(m.indices[t * 3 + c]))) t,
  ];
  return keep.isEmpty ? null : keepFacetTriangles(fm, keep).mesh;
}

void main() {
""",1)
s=s.replace("import 'package:character_kit/facet.dart';\n","import 'package:character_kit/facet.dart';\nimport 'package:character_kit/src/facet/hand_shapes.dart' show keepFacetTriangles;\n")
s=s.replace("(single ? 2.5 : 3.6)","(single ? 2.3 : 3.5)").replace("-spec.handLen * 0.5,\n            0.01","-spec.handLen * 0.42,\n            0.01")
open(p,'w').write(s)
