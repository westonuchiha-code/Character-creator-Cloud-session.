f='lib/src/facet/weapons_brush.dart'
s=open(f).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
r("""  // (Its corners stand out past that round section, a flat head's most.)
  // A big eye reaches down over the handle's end too.
""","""  // What an eye stands over: the ferrule, whose corners reach out past
  // that round section (a flat head's most), and the handle's end under a
  // big eye.
""")
open(f,'w').write(s)
f='test/brush_test.dart'
s=open(f).read()
r("import 'package:engine3d/engine3d.dart';\n","import 'package:engine3d/engine3d.dart';\nimport 'package:engine3d/flush_check.dart';\n")
r("""  test('a brush .glb carries its design,""","""  test('a face\\'s layers never lie in one plane, whatever its options', () {
    // (Each piece a node of its own, so the pairs say what they are.)
    Map<String, double> flat(WeaponModel m) {
      final of = <int, List<int>>{};
      for (var t = 0; t < m.triangleCount; t++) {
        (of[m.trianglePieces[t]] ??= []).addAll(
          m.mesh.indices.sublist(t * 3, t * 3 + 3),
        );
      }
      final root = Node();
      for (final e in of.entries) {
        root.add(
          Node(
            name: '${m.pieces[e.key]}',
            mesh: Mesh(
              positions: m.mesh.positions,
              normals: m.mesh.normals,
              uvs: m.mesh.uvs,
              indices: Uint32List.fromList(e.value),
            ),
          ),
        );
      }
      return coplanarLayers(root);
    }

    const slot = WeaponSlot.brushFace;
    final bad = <String>[];
    var cases = 0;
    for (final type in const ['flatBrush', 'houseBrush', 'mopStaff']) {
      for (final face in weaponPartsOf(slot)) {
        if (face.id == 'none') continue;
        for (final ferrule in weaponPartsOf(WeaponSlot.ferrule)) {
          for (final head in weaponPartsOf(WeaponSlot.bristles)) {
            for (final size in const [0.6, 1.0, 1.6]) {
              // (null: as that brush's own head is.)
              for (final grown in const [null, 0.5, 2.0, 4.0]) {
                var d = WeaponDesign(type)
                    .withPart(face)
                    .withPart(ferrule)
                    .withPart(head)
                    .withOption(slot, face.option('size')!, size);
                if (grown != null) {
                  d = d.withOption(
                    WeaponSlot.bristles,
                    head.option('size')!,
                    grown,
                  );
                }
                cases++;
                for (final e in flat(buildWeaponModel(d)!).entries) {
                  if (!e.key.contains(slot.name)) continue;
                  final cm2 = e.value * 1e4;
                  if (cm2 > 0.05) {
                    bad.add(
                      '$type ${face.id} $size on ${ferrule.id}, ${head.id} '
                      '$grown: ${e.key} ${cm2.toStringAsFixed(2)} cm2',
                    );
                  }
                }
              }
            }
          }
        }
      }
    }
    expect(cases, greaterThan(4000));
    expect(bad, isEmpty, reason: '${bad.length}: ${bad.take(20).join('\\n')}');
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('a brush .glb, read back, has no two faces in one plane', () async {
    final bad = <String>[];
    for (final t in types) {
      for (final c in t.colourways) {
        final d = WeaponDesign(t.id, c.id);
        final model = await loadGltfModel(exportGearGlb(d)!, name: t.id);
        final cm2 =
            coplanarLayers(model.node).values.fold(0.0, (a, b) => a + b) * 1e4;
        // (weapon_flush_test.dart's limit for a new design.)
        if (cm2 > 0.5) bad.add('${t.id} ${c.id}: ${cm2.toStringAsFixed(2)}');
      }
    }
    expect(bad, isEmpty);
  });

  test('a brush .glb carries its design,""")
open(f,'w').write(s)
