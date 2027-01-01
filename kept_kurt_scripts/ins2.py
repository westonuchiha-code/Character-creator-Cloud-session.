s=open('test/wand_clear_test.dart').read()
a="        for (final (what, joints, lo, hi, far) in ["
s=s.replace(a,'''        if (name == 'slim stick') {
          void show(String who, Node root, Node j, Node hl, Map<Node, Matrix4> w2) {
            final inv = Matrix4.inverted(w2[j]!);
            final to = inv * w2[hl]! as Matrix4;
            for (final f in _facesOf(root, {'lowerArmR'})) {
              final ps = f.$1.mesh!.positions; final m = inv * w2[f.$1]! as Matrix4;
              final vs = [for (final i in f.$2) m.transformed3(Vector3(ps[i * 3], ps[i * 3 + 1], ps[i * 3 + 2]))];
              final ys = vs.map((v) => v.y); 
              print('DB $who ${f.$1.name} n ${f.$2.length} y ${ys.reduce(math.min).toStringAsFixed(4)}..${ys.reduce(math.max).toStringAsFixed(4)} x ${vs.map((v) => v.x).reduce(math.min).toStringAsFixed(4)}..${vs.map((v) => v.x).reduce(math.max).toStringAsFixed(4)} z ${vs.map((v) => v.z).reduce(math.min).toStringAsFixed(4)}..${vs.map((v) => v.z).reduce(math.max).toStringAsFixed(4)}');
              final tris = [for (var i = 0; i < vs.length; i += 3) (vs[i], vs[i + 1], vs[i + 2])];
              for (final p in _points(made.mesh)) { final q = to.transformed3(p.clone()); if (q.y < -0.13 || q.y > 0.02) continue; final d = _deep(q, tris); if (d > 0) print('DB   $who in $q ${d * 1000}'); }
            }
          }
          final rg = facetRig(model, skinned: true, rightHand: made);
          glbStand(model, made).forEach((k, v) => rg.joints[k]!.rotation = v);
          updateSkins(rg.root);
          show('rig', rg.root, rg.joints['lowerArmR']!, rg.joints['handR']!.children.firstWhere((n) => n.name.startsWith('weapon')), _worlds(rg.root));
          show('file', file.node, nodes['lowerArmR']!, held, ws);
        }
'''+a,1)
open('test/zz_db_test.dart','w').write(s)
