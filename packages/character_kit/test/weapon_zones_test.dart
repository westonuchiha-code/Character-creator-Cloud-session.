import 'dart:convert';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

/// The page's colours the mesh's triangles of [slot] are drawn in.
Set<int> _colours(WeaponModel m, WeaponSlot slot) {
  final out = <int>{};
  final uv = m.mesh.uvs, idx = m.mesh.indices;
  for (var t = 0; t < m.triangleCount; t++) {
    if (m.pieces[m.trianglePieces[t]].slot != slot) continue;
    final i = idx[t * 3];
    final x = (uv[i * 2] * WeaponModel.pageW).floor().clamp(0, 511);
    final y = (uv[i * 2 + 1] * WeaponModel.pageH).floor().clamp(0, 511);
    out.add(m.page[y * WeaponModel.pageW + x]);
  }
  return out;
}

void main() {
  test('every part of every design has its zones', () {
    for (final t in weaponTypes) {
      final d = WeaponDesign(t.id);
      final zones = weaponZones(d);
      for (final slot in weaponSlotsOf(t.kind)) {
        if (slot == WeaponSlot.extras || slot == WeaponSlot.boss) continue;
        // A part a design leaves off ('none', e.g. a vape without a
        // screen) has nothing to draw.
        if (d.partAt(slot)?.id == 'none') continue;
        expect(
          zones.any((z) => z.slot == slot),
          isTrue,
          reason: '${t.id} ${slot.name}: $zones',
        );
      }
    }
    // A blade is drawn in an edge and a core.
    final blade = weaponZones(const WeaponDesign('shortSword'))
        .where((z) => z.slot == WeaponSlot.blade)
        .map((z) => z.channel);
    expect(blade, containsAll([WeaponChannel.main, WeaponChannel.second]));
  });

  test('a zone takes its own colour and material; others stay', () {
    const d = WeaponDesign('shortSword', 'steel', 'Blade');
    const core = WeaponZone(WeaponSlot.blade, WeaponChannel.second);
    final red = d.withZoneColour(core, 0xFFE02020);
    expect(red.zoneColour(core), 0xFFE02020);
    expect(red.custom, isTrue);
    // Saved and read back the same.
    expect(
      WeaponDesign.fromJson(jsonDecode(jsonEncode(red.toJson()))),
      red,
    );
    final a = buildWeaponModel(d)!, b = buildWeaponModel(red)!;
    expect(_colours(b, WeaponSlot.blade), isNot(_colours(a, WeaponSlot.blade)));
    expect(_colours(b, WeaponSlot.guard), _colours(a, WeaponSlot.guard));
    expect(_colours(b, WeaponSlot.grip), _colours(a, WeaponSlot.grip));
    // A material drops the colour; as made drops both.
    final gold = red.withZoneMaterial(core, 2);
    expect(gold.zoneColour(core), isNull);
    expect(gold.zoneMaterial(core), 2);
    expect(gold.withZoneMaterial(core, 0), d);
    expect(red.withZoneColour(core, null), d);
  });

  test('a design without zones draws as before', () {
    for (final t in weaponTypes) {
      final m = buildWeaponModel(WeaponDesign(t.id))!;
      expect(m.colors.custom, isEmpty);
      expect(m.page.length, WeaponModel.pageW * WeaponModel.pageH);
    }
  });

  test('zones of an extra that is off are dropped', () {
    const zone = WeaponZone(
      WeaponSlot.extras,
      WeaponChannel.gem,
      extra: 'eyes',
    );
    final d = const WeaponDesign('roundShield').withZoneColour(zone, 0xFF00FF00);
    expect(d.options, isEmpty);
  });
}
