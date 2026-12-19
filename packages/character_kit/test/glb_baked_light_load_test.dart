// A character .glb's baked light (COLOR_0) survives loading with
// engine3d's glTF loader: Clip Studio and every engine3d app that reads
// an export draw it shaded as the Creator does, not flat.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'baked light and pixel filtering read back from a character .glb',
    () async {
      final model = FacetModel.build(junoDesign.toSpec(), FacetLook.ps1);
      final glb = exportFacetGlb(model, faces: false);
      final loaded = await loadGltfModel(glb, name: 'Juno');
      // (The file's body is the Creator's body without its hands: each
      // hand shape is its own mesh, hand_export.dart.)
      final handless = splitFacetHands(model, model.parts['body']!)?.$2;
      for (final part in ['body', 'hair']) {
        final want =
            (part == 'body'
                    ? handless ?? model.parts[part]!
                    : model.parts[part]!)
                .mesh
                .colors!;
        Mesh? got;
        loaded.node.visit(Matrix4.identity(), (n, _) {
          if (n.name != 'mesh_$part') return;
          for (final c in n.children) {
            got ??= c.mesh;
          }
        });
        expect(got, isNotNull, reason: part);
        // (A PS1-look page is pixel art: its sampler says nearest.)
        Node? holder;
        loaded.node.visit(Matrix4.identity(), (n, _) {
          if (identical(n.mesh, got)) holder = n;
        });
        expect(holder!.material!.crisp, isTrue, reason: '$part: nearest');
        final cols = got!.colors;
        expect(cols, isNotNull, reason: '$part: COLOR_0 read');
        expect(cols!.length, want.length, reason: part);
        var worst = 0, sum = 0;
        var dark = 0;
        for (var i = 0; i < want.length; i++) {
          for (final s in [16, 8, 0]) {
            final a = (want[i] >> s) & 0xFF, b = (cols[i] >> s) & 0xFF;
            final d = (a - b).abs();
            sum += d;
            if (d > worst) worst = d;
            if (a < 200) dark++;
          }
        }
        // (The file keeps 16-bit linear light: it reads back within a
        // step.)
        expect(worst, lessThan(2), reason: '$part worst $worst');
        expect(sum / (want.length * 3), lessThan(0.5), reason: part);
        // (Shaded: not all white.)
        expect(dark, greaterThan(0), reason: part);
      }
    },
  );

  test('every character file keeps its baked light in 16 bits', () {
    // (Linear light in 8 bits rounds the dark shades to a few sRGB steps;
    // 16 bits read back as the Creator drew them.)
    void check(String why, Uint8List glb) {
      final bd = ByteData.sublistView(glb);
      final len = bd.getUint32(12, Endian.little);
      final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
      final accessors = (json['accessors'] as List).cast<Map>();
      var seen = 0;
      for (final m in (json['meshes'] as List).cast<Map>()) {
        for (final p in (m['primitives'] as List).cast<Map>()) {
          final i = (p['attributes'] as Map)['COLOR_0'] as int?;
          if (i == null) continue;
          seen++;
          expect(accessors[i]['componentType'], 5123, reason: why);
          expect(accessors[i]['normalized'], isTrue, reason: why);
        }
      }
      expect(seen, greaterThan(0), reason: why);
    }

    final model = FacetModel.build(junoDesign.toSpec(), FacetLook.ps1);
    check('character', exportFacetGlb(model, faces: false));
    final set = exportEquipSet(junoDesign);
    for (final e in set.files.entries) {
      if (e.key.endsWith('.glb')) check('equip set ${e.key}', e.value);
    }
    var worn = 0;
    final dressed = FacetModel.build(
      junoDesign
          .copyWith(
            accessories: {
              ...junoDesign.accessories,
              PartSlot.head: 'hat_propeller_beanie',
              PartSlot.face: 'face_round_wood',
            },
          )
          .toSpec(),
      FacetLook.ps1,
    );
    for (final slot in PartSlot.values) {
      final glb = exportEquipmentGlb(dressed, slot);
      if (glb == null) continue;
      worn++;
      check('equipment ${slot.name}', glb);
    }
    expect(worn, greaterThan(0));
    for (final kind in WeaponKind.values) {
      final t = weaponTypesOf(kind).first;
      check('gear ${t.id}', exportGearGlb(WeaponDesign(t.id))!);
    }
  });
}
