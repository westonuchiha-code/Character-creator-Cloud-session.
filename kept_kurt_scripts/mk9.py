exec(open('/tmp/claude-0/s/954265419635/scratchpad/ed4.py').read().split("K='pack")[0])
p='test/hand_export_test.dart'
s=open(p).read()
a=s.index("List<(String, CharacterDesign)> _bases()"); b=s.index("/// The hands a character is built with")
bases=s[a:b]
s=(s[:a]+s[b:]).replace("_bases()","handBases()")
s=s.replace("import 'package:flutter_test/flutter_test.dart';\n","import 'package:flutter_test/flutter_test.dart';\n\nimport 'hand_bases.dart';\n",1)
def r(x,y):
    global s
    assert x in s,x
    s=s.replace(x,y)
r("// .glb carries every hand shape (open, fist, claw) on each side as a","// .glb carries every hand shape (HandShape: the standard set, then the\n// optional gesture hands, marked so) on each side as a")
r("(HandShape.open, HandShape.claw)","(HandShape.open, HandShape.cup)")
r("        expect(hands['shapes'], ['open', 'fist', 'claw']);\n","""        expect(hands['shapes'], [
          'open', 'fist', 'cup', 'relaxed', 'flat', 'grip', 'pinch', //
          'grab', 'clasped', 'chop',
        ]);
        expect(hands['optional'], ['point', 'peace', 'fingerGun', 'thumbsUp']);
        expect(hands['oldNames'], {'claw': 'cup'});
""")
r("""          final mine = side == 'L' ? l : r;
""","""          final mine = side == 'L' ? l : r;
          // The cup by its old name: a hidden node of its own, the same
          // mesh, so what asks for the claw still finds it.
          expect((hands[side]! as Map)['claw'], 'mesh_hand_${side}_claw');
          Map called(String name) => nodes.firstWhere((x) => x['name'] == name);
          final old = called('mesh_hand_${side}_claw');
          expect(old['mesh'], called('mesh_hand_${side}_cup')['mesh']);
          expect(old['skin'], 1);
          expect((old['extras'] as Map)['oldNameOf'], 'cup');
          expect(
            ((old['extensions'] as Map)['KHR_node_visibility']
                as Map)['visible'],
            isFalse,
          );
""")
r("""            final shown = shape == mine;
""","""            final shown = shape == mine;
            // A gesture hand says it is optional; no other does.
            final said = meshes[n['mesh'] as int]['extras']! as Map;
            expect(said['handShape'], shape.name);
            expect(said['hand'], side);
            expect(said['optional'], shape.optional ? isTrue : isNull);
            if (!shown) {
              expect(
                (n['extras']! as Map)['optional'],
                shape.optional ? isTrue : isNull,
              );
            }
""")
r("HandShape.claw","HandShape.cup"); r("final claw = hand(","final cup = hand("); r("claw.skin!","cup.skin!"); r("claw.mesh!","cup.mesh!")
r("        expect(c.setHandShape('L', HandShape.wave), isFalse);\n","""        // Every shape of the set, one after another, one hand a side.
        for (final s in facetHandShapes) {
          expect(c.setHandShape('L', s), isTrue, reason: s.name);
          expect(hand('L', s), isNotNull, reason: s.name);
          expect(handsOn(), 2);
        }
""")
i=s.rindex("    test('$base: the stage switches hands")
s=s[:i]+"""    test('$base: every shape plays from the file as on the stage', () async {
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final c = await instantiateFacet(model);
      final loaded = await loadGltfModel(exportFacetGlb(model), name: 'x');
      try {
        // The arms raised and the wrists bent, on both.
        for (final (joint, axis, angle) in [
          ('upperArmL', Vector3(0, 0, 1), 1.1),
          ('upperArmR', Vector3(1, 0, 0), -1.3),
          ('lowerArmL', Vector3(1, 0, 0), -0.7),
          ('lowerArmR', Vector3(0, 1, 0), 0.6),
          ('handL', Vector3(0, 0, 1), 0.5),
          ('handR', Vector3(1, 0, 0), 0.6),
        ]) {
          c.joints[joint]!.rotation = Quaternion.axisAngle(axis, angle);
          _find(loaded.node, joint)!.rotation = Quaternion.axisAngle(
            axis,
            angle,
          );
        }
        Node inFile(String name) => _find(
          loaded.node,
          name,
        )!.children.firstWhere((n) => n.mesh != null);
        final skin0 = inFile('mesh_body').skin!;
        for (final side in const ['L', 'R']) {
          for (final shape in facetHandShapes) {
            // As a game shows it: on skin 0.
            final skin = inFile('mesh_hand_${side}_${shape.name}').skin!;
            skin.joints.setAll(0, skin0.joints);
            skin.inverseBind.setAll(0, skin0.inverseBind);
          }
        }
        updateSkins(loaded.node);
        for (final side in const ['L', 'R']) {
          for (final shape in facetHandShapes) {
            c.setHandShape(side, shape);
            updateSkins(c.root);
            final staged = c.root.children
                .firstWhere((n) => n.name == 'skin:hand${side}_${shape.name}')
                .mesh!;
            final played = inFile('mesh_hand_${side}_${shape.name}').mesh!;
            expect(played.triangleCount, staged.triangleCount);
            var off = 0.0, uvOff = 0.0;
            for (var t = 0; t < staged.indices.length; t++) {
              final i = staged.indices[t], j = played.indices[t];
              for (var a = 0; a < 3; a++) {
                off = math.max(
                  off,
                  (staged.positions[i * 3 + a] - played.positions[j * 3 + a])
                      .abs(),
                );
              }
              for (var a = 0; a < 2; a++) {
                uvOff = math.max(
                  uvOff,
                  (staged.uvs[i * 2 + a] - played.uvs[j * 2 + a]).abs(),
                );
              }
            }
            expect(off, lessThan(2e-4), reason: '$base $side ${shape.name}');
            expect(uvOff, lessThan(1e-3), reason: '$base $side ${shape.name}');
          }
        }
      } finally {
        c.dispose();
      }
    });

"""+s[i:]
open(p,'w').write(s)
tall="""      tweaks: const BodyTweaks(
        torsoWidth: 1, torsoLength: 1, hips: -1, armWidth: -1, //
        armLength: 1, hands: 1, legWidth: -1, feet: 1,
        neckLength: 1, neckWidth: -1,
      ),
"""
short=tall.replace("-1","@").replace("1","-1").replace("@","1")
bases=bases.replace("_bases()","handBases()")
parts=bases.split("      ),\n    ),\n  ),\n")
assert len(parts)==3
bases=parts[0]+"      ),\n"+tall+"    ),\n  ),\n"+parts[1]+"      ),\n"+short+"    ),\n  ),\n"+parts[2]
open('test/hand_bases.dart','w').write("// The bases every hand is checked on: the three frames at three sizes and\n// both extreme sliders (the same as the app's test/equip_fit_common.dart).\nimport 'package:character_kit/facet.dart';\n\n"+bases)
