s=open('test/wand_clear_test.dart').read()
a="        for (final (what, joints, lo, hi, far) in ["
s=s.replace(a,'''        if (name == 'slim stick') {
          print('DB stand ${glbStand(model, made)}');
          for (final cup in [true, false]) {
            final md = cup ? model : FacetModel.holding(spec, FacetLook.ps1, right: true, left: false);
            final rg = facetRig(md, skinned: true, rightHand: made);
            final st = standingArms(rg);
            for (final how in ['own', 'glb', 'bare']) {
              restPose(rg);
              if (how != 'bare') (how == 'own' ? st : glbStand(model, made)).forEach((k, v) => rg.joints[k]!.rotation = v);
              updateSkins(rg.root);
              final w2 = _worlds(rg.root);
              final hl = rg.joints['handR']!.children.firstWhere((n) => n.name.startsWith('weapon'));
              final d = _inside(_facesOf(rg.root, {'lowerArmR'}), rg.joints['lowerArmR']!, _points(made.mesh), hl, w2, lo: -spec.foreArm - 0.002, hi: 0.02, far: 0.1);
              print('DB cup $cup $how ${d * 1000} hand ${w2[hl]!.getTranslation()} lower ${w2[rg.joints['lowerArmR']!]!.getTranslation()}');
            }
          }
          print('DB file hand ${ws[held]!.getTranslation()} lower ${ws[nodes['lowerArmR']!]!.getTranslation()} foreArm ${spec.foreArm}');
        }
'''+a,1)
open('test/zz_db_test.dart','w').write(s)
