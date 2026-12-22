// Desk toys (the ray gun vape, for show only): every colourway builds as
// character_kit's own ray gun, lying on a desk, and exports like every
// other item (.glb with its game data, and the sidecar).
import 'dart:convert';

import 'package:character_kit/facet.dart'
    show buildDeskRayGun, deskRayGunColourways, glbJson, glbMeshBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

void main() {
  test('the ray gun vape is a desk toy in every colourway', () {
    final presets = ItemKit.presetsOf('desk');
    expect(familyOf('desk').ready, isTrue);
    expect(
      {for (final d in presets) d.part('deskColourway')},
      {for (final c in deskRayGunColourways) c.id},
    );
    final pages = <String>{};
    for (final d in presets) {
      expect(ItemKit.validate(d), isEmpty, reason: d.name);
      final m = buildItemModel(d);
      final gun = buildDeskRayGun(d.part('deskColourway'));
      // (The ray gun as it was made: every triangle of it.)
      expect(m.triangleCount, gun.triangleCount, reason: d.name);
      expect(m.pieces.map((p) => p.name), contains('glass'), reason: d.name);
      // (Resting on the desk, lying on its side: longer than it is high.)
      final (lo, hi) = m.info.bounds;
      expect(lo.y, closeTo(0, 1e-6), reason: d.name);
      expect(hi.x - lo.x, greaterThan(2 * (hi.y - lo.y)), reason: d.name);
      expect(hi.x - lo.x, inInclusiveRange(0.12, 0.3), reason: d.name);
      pages.add(base64Encode(m.page.buffer.asUint8List()));
    }
    expect(pages, hasLength(presets.length), reason: 'colourways differ');
  });

  test('a desk toy exports its game data: for show, not usable', () {
    final d = ItemKit.presetsOf('desk').first;
    final m = buildItemModel(d);
    final glb = exportItemGlb(m);
    final json = glbJson(glb)!;
    final extras = json['extras'] as Map;
    for (final j in [extras, itemGameJson(m)]) {
      expect(j['family'], 'desk');
      expect(j['kind'], 'rayGun');
      expect(j['use'], 'decor');
      expect(j['usable'], isFalse);
      expect(j['colourway'], d.part('deskColourway'));
    }
    // (Its texture and both pieces are in the file.)
    expect(json['images'], hasLength(1));
    final meshes = [for (final n in json['meshes'] as List) (n as Map)['name']];
    expect(meshes, containsAll(['rayGun', 'glass']));
    final box = glbMeshBox(glb);
    expect(box.min[1], closeTo(0, 1e-3));
    final side = jsonDecode(itemSidecar(m)) as Map;
    // (As every family's sidecar: its game data's own kind.)
    expect(side['kind'], 'rayGun');
    expect((side['design'] as Map)['family'], 'desk');
    final back = GameItemDesign.fromJson(side['design']);
    expect(back.part('deskColourway'), d.part('deskColourway'));
  });
}
