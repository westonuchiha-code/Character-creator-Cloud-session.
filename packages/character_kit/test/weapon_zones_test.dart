import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:flutter/painting.dart' show HSVColor;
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

/// What [d]'s .glb draws: its geometry and its picture.
Uint8List _drawn(WeaponDesign d) {
  final glb = exportGearGlb(d)!;
  final at = 20 + ByteData.sublistView(glb).getUint32(12, Endian.little);
  return Uint8List.sublistView(glb, at + 8);
}

bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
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
    expect(WeaponDesign.fromJson(jsonDecode(jsonEncode(red.toJson()))), red);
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
    final d = const WeaponDesign('roundShield')
        .withZoneColour(zone, 0xFF00FF00);
    expect(d.options, isEmpty);
  });

  // Every zone in a colour of its own at once: each is in the exported
  // file (its colour changed alone changes the file), however many there
  // are.
  void everyColourOut(WeaponDesign bare, List<WeaponZone> zones) {
    int colour(int i) =>
        0xFF000000 |
        HSVColor.fromAHSV(
          1,
          i * 137.5 % 360,
          i.isEven ? 0.9 : 0.6,
          0.85,
        ).toColor().toARGB32();
    var all = bare;
    for (final (i, z) in zones.indexed) {
      all = all.withZoneColour(z, colour(i));
    }
    all = WeaponDesign.fromJson(jsonDecode(jsonEncode(all.toJson())))!;
    final (bareFile, allFile) = (_drawn(bare), _drawn(all));
    for (final (i, z) in zones.indexed) {
      expect(all.zoneColour(z), colour(i), reason: '${bare.type} $z');
      // (Drawn at all: some are a zone only once a material is chosen.)
      if (_same(_drawn(bare.withZoneColour(z, colour(i))), bareFile)) continue;
      expect(
        _same(_drawn(all.withZoneColour(z, 0xFF123456)), allFile),
        isFalse,
        reason: '${bare.type}: the colour of $z is lost (${i + 1})',
      );
    }
  }

  test('no colour is lost, on any design', () {
    for (final t in weaponTypes) {
      final d = WeaponDesign(t.id);
      everyColourOut(d, weaponZones(d));
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test("nor on a gun's small plain pieces (a vape's cartridge), its picture "
      'with room for them all', () {
    WeaponPart part(WeaponSlot slot, String id) =>
        weaponPartsOf(slot).firstWhere((p) => p.id == id);
    for (final t in weaponTypesOf(WeaponKind.gun)) {
      var d = WeaponDesign(t.id)
          .withPart(part(WeaponSlot.barrel, 'popgun'))
          .withPart(part(WeaponSlot.gunGrip, 'moulded'))
          .withPart(part(WeaponSlot.magazine, 'cartridge'))
          .withPart(part(WeaponSlot.stock, 'block'))
          .withPart(part(WeaponSlot.sights, 'scope'))
          .withPart(part(WeaponSlot.gunExtra, 'legs'));
      everyColourOut(d, weaponZones(d));
      for (final (i, z) in weaponZones(d).indexed) {
        d = d.withZoneColour(z, 0xFF102030 + i * 0x070503);
      }
      expect(gunPictureFits(d), isTrue, reason: t.id);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('nor on the parts with the most zones, with more colours kept for '
      'parts not worn', () {
    for (final kind in WeaponKind.values) {
      var d = WeaponDesign(weaponTypes.firstWhere((t) => t.kind == kind).id);
      for (final slot in weaponSlotsOf(kind)) {
        int zones(WeaponDesign d) =>
            weaponZones(d).where((z) => z.slot == slot).length;
        for (final p in weaponPartsOf(slot)) {
          final next = d.withPart(p);
          if (zones(next) > zones(d)) d = next;
        }
      }
      final zones = weaponZones(d);
      // (All five colours of every part, whether it is drawn in them.)
      for (final slot in weaponSlotsOf(kind)) {
        for (final c in WeaponChannel.values) {
          for (final extra
              in slot == WeaponSlot.extras
                  ? [for (final e in d.extras) e.id]
                  : const <String?>[null]) {
            final z = WeaponZone(slot, c, extra: extra);
            if (zones.contains(z)) continue;
            d = d.withZoneColour(z, 0xFF000000 | d.options.length * 977);
          }
        }
      }
      everyColourOut(d, zones);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
