exec(open('/tmp/claude-0/s/954265419635/scratchpad/ed4.py').read().split("K='pack")[0])
K='packages/character_kit/lib/src/facet/'
sub(K+'hand_export.dart',("""  // Names shapes had in older files, and what they are here.
  'oldNames': {
    for (final e in HandShape.oldNames.entries) e.key: e.value.name,
  },
""","""  // Names shapes had in older files, and what they are here.
  'oldNames': {for (final e in _oldHandNames.entries) e.key: e.value.name},
"""),
("""      // (a shape's old name finds it too)
      for (final e in HandShape.oldNames.entries)
        e.key: h
            .firstWhere((o) => o.side == side && o.shape == e.value)
            .meshName,
""","""      for (final old in _oldHandNames.keys) old: 'mesh_hand_${side}_$old',
"""),
("/// The file's extras about the hands.","""/// The names older files gave a shape: each still has its node on each side
/// (`mesh_hand_<side>_<old name>`, hidden, the same mesh as the shape's
/// own), so a game that asks for one by its old name still gets it.
const _oldHandNames = {'claw': HandShape.cup};

/// The file's extras about the hands."""))
sub(K+'gltf_export.dart',("""        'depthBias': _round(biasOf[i]!),
      },
    });
    rootKids.add(nodes.length - 1);
  }
""","""        'depthBias': _round(biasOf[i]!),
      },
    });
    rootKids.add(nodes.length - 1);
  }
  // (a hand shape's old name: a hidden node of its own on the same mesh)
  for (final hand in handOuts) {
    for (final old in _oldHandNames.entries) {
      if (hand.shape != old.value) continue;
      final i = meshes.indexWhere((m) => m['name'] == hand.meshName);
      nodes.add({
        'name': 'mesh_hand_${hand.side}_${old.key}',
        'mesh': i,
        'skin': 1,
        'extensions': {
          'KHR_node_visibility': {'visible': false},
        },
        'extras': {
          'part': 'hand',
          'hand': hand.side,
          'handShape': old.key,
          'oldNameOf': old.value.name,
          'visible': false,
          'depthBias': _round(biasOf[i]!),
        },
      });
      rootKids.add(nodes.length - 1);
    }
  }
"""))
sub('apps/character_creator/tool/claw_sheet_test.dart',("(HandShape.claw, the action","(HandShape.cup, the action"),("Claw sheet: close-ups of the claw hand","Cup sheet: close-ups of the cup hand"),("    String name(HandShape h) => h == HandShape.claw ? 'cup' : h.name;\n",""),("${name(shape)}","${shape.name}"),("HandShape.claw","HandShape.cup"),("wands in the claw","wands in the cup"),("'claw sheet'","'cup sheet'"),("claw_sheet_test","cup_sheet_test"),("claw.png","cup.png"))
