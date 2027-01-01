// Scarves, belts, bags, bracelets and earrings worn together: each has its
// own place in a picture, so none is painted over another.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

Ps2Model _wearing(Map<PartSlot, LowPart> parts, RealisticSex sex) {
  final d = RealisticDesign(
    sex: sex,
    outfit: ROutfit.of(sex),
    clothes: {
      'wrists': LowWear.bare,
      for (final e in parts.entries) e.key.name: e.value.id,
    },
  );
  return Ps2Model.of(sex, d.outfit!, d.face.outline, d.wear);
}

void main() {
  const slots = [
    PartSlot.neck,
    PartSlot.ears,
    PartSlot.wrists,
    PartSlot.waist,
    PartSlot.back,
  ];
  final all = {
    for (final s in slots)
      s: [
        for (final p in lowParts)
          if (p.slot == s) p,
      ],
  };

  test('whatever is worn together, nothing shares another\'s place', () {
    // (Every kind once, and each pair of slots' pieces against each other by
    // where they are in the picture.)
    final sheets = <LowPart, List<PSheet>>{};
    for (final s in slots) {
      for (final p in all[s]!) {
        final m = _wearing({s: p}, RealisticSex.female);
        sheets[p] = m.allGear;
      }
    }
    String places(LowPart p) =>
        '${p.slot.name} ${[for (final s in sheets[p]!) '${s.name} ${s.rect.x} ${s.rect.y} ${s.rect.w} ${s.rect.h}'].toSet().join('|')}';
    final kinds = <String, LowPart>{for (final p in sheets.keys) places(p): p}
        .values
        .toList();
    var shared = 0, apart = 0;
    for (final (i, a) in kinds.indexed) {
      for (final b in kinds.skip(i + 1)) {
        if (a.slot == b.slot) continue;
        final m = _wearing({a.slot: a, b.slot: b}, RealisticSex.female);
        if (m.gear.length < 2) continue;
        m.gearPages.length == 1 ? shared++ : apart++;
        expect(
          [for (final p in m.gearPages) ...p].toSet(),
          m.gear.keys.toSet(),
          reason: '${a.id} + ${b.id}',
        );
        for (final page in m.gearPages) {
          if (page.length < 2) continue;
          for (final s in m.gear[page[0]]!) {
            for (final o in m.gear[page[1]]!) {
              final p = s.rect, q = o.rect;
              final over =
                  p.x < q.x + q.w &&
                  q.x < p.x + p.w &&
                  p.y < q.y + q.h &&
                  q.y < p.y + p.h;
              expect(over, isFalse, reason: '${a.id} + ${b.id}: ${s.name}');
            }
          }
        }
      }
    }
    // ignore: avoid_print
    print('${kinds.length} kinds; $shared pairs on one picture, $apart on two');
    expect(shared, greaterThan(0));
    expect(apart, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('the file has a second picture, and each piece is on its own', () {
    final d = RealisticDesign(
      sex: RealisticSex.male,
      outfit: ROutfit.of(RealisticSex.male),
      clothes: const {
        'top': 'low_tee_mock',
        'neck': 'low_scarf_stripes',
        'waist': 'low_belt_duty',
        'wrists': 'low_wrist_striped_warmers',
      },
    );
    final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
    final long = ByteData.sublistView(glb).getUint32(12, Endian.little);
    final doc = jsonDecode(
      utf8.decode(glb.sublist(20, 20 + long)),
    ) as Map<String, Object?>;
    List<Map<String, Object?>> of(String k) =>
        (doc[k]! as List).cast<Map<String, Object?>>();
    final pictures = [for (final i in of('images')) i['name']];
    expect(pictures, containsAll(['gear', 'gear2']));
    String on(String node) {
      final mesh = of('nodes').firstWhere((n) => n['name'] == node)['mesh'];
      final prim = (of('meshes')[mesh! as int]['primitives']! as List).single;
      return of('materials')[(prim as Map)['material'] as int]['name']!
          as String;
    }

    expect(on('necklace'), isNot(on('belt')));
    expect(on('belt'), on('bracelets'));
  });
}
