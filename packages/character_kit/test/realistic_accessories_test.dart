// The realistic style's own accessories, read back from the exported
// file: each is a piece of its own with its picture, says what it is,
// follows the body it was made on (both bodies, and reshaped ones), and
// the design that wears it comes back out of the file.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

void main() {
  test('every accessory has a slot the body has, and a name of its own', () {
    final slots = {
      for (final s in PartSlot.accessories) s.name,
      'shoes',
      'top',
      'bottom',
      'hair',
    };
    final ids = <String>{};
    for (final a in RAccessory.all) {
      expect(slots, contains(a.slot), reason: a.id);
      expect(ids.add(a.id), isTrue, reason: a.id);
      expect(a.id, startsWith(a.build != null ? 'r_' : 'k_'));
      expect(a.label, isNotEmpty);
    }
  });

  test('shoes stand on the ground and hold the whole foot', () {
    for (final sex in RealisticSex.values) {
      for (final a in RAccessory.all.where((a) => a.slot == 'shoes')) {
        final body = RealisticBody.build(
          RealisticDesign(sex: sex, accessories: {'shoes': a.id}),
        );
        final p = body.accessories.single.part;
        var low = double.infinity;
        final box = {
          'L': [9.0, -9.0, 9.0, -9.0],
          'R': [9.0, -9.0, 9.0, -9.0],
        };
        for (var i = 0; i < p.count; i++) {
          final x = p.pos[i * 3], z = p.pos[i * 3 + 2];
          if (p.pos[i * 3 + 1] < low) low = p.pos[i * 3 + 1];
          final b = box[x > 0 ? 'L' : 'R']!;
          if (x < b[0]) b[0] = x;
          if (x > b[1]) b[1] = x;
          if (z < b[2]) b[2] = z;
          if (z > b[3]) b[3] = z;
        }
        expect(low, closeTo(0, 1e-9), reason: '${a.id}: its sole on the floor');
        // Every corner of each foot is inside its shoe's outline.
        for (final side in const ['L', 'R']) {
          final foot = body.parts.firstWhere((s) => s.zone == 'foot$side');
          final b = box[side]!;
          for (var i = 0; i < foot.count; i++) {
            final x = foot.pos[i * 3], z = foot.pos[i * 3 + 2];
            expect(x, inInclusiveRange(b[0], b[1]), reason: '${a.id} $side');
            expect(z, inInclusiveRange(b[2], b[3]), reason: '${a.id} $side');
          }
        }
      }
    }
  });

  test('the design that wears them round-trips', () {
    const worn = {'head': 'r_cap_black', 'neck': 'r_chain_gold'};
    const d = RealisticDesign(accessories: worn);
    expect(RealisticDesign.fromJson(d.toJson()).accessories, worn);
    expect(
      const RealisticDesign().toJson().containsKey('accessories'),
      isFalse,
    );
  });

  // (Bodies: each as it comes, and pushed to the sliders' ends.)
  final bodies = <(String, RealisticDesign)>[
    for (final sex in RealisticSex.values) ...[
      (sex.name, RealisticDesign(sex: sex)),
      (
        '${sex.name}, big',
        RealisticDesign(
          sex: sex,
          tweaks: BodyTweaks.fromJson({
            for (final id in BodyTweaks.ids)
              if (id != 'neckLength') id: 1.0,
          }),
        ),
      ),
      (
        '${sex.name}, slight',
        RealisticDesign(
          sex: sex,
          tweaks: BodyTweaks.fromJson({
            for (final id in BodyTweaks.ids) id: -1.0,
          }),
        ),
      ),
    ],
  ];

  for (final (name, base) in bodies) {
    test('every accessory is built on the body: $name', () {
      for (final a in RAccessory.all) {
        final d = base.copyWith(accessories: {a.slot: a.id});
        final body = RealisticBody.build(d);
        expect(body.accessories, isNotEmpty, reason: a.id);
        final w = body.accessories.first;
        expect(w.id, a.id);
        expect(w.slot, a.slot);
        expect(w.picture.length, w.width * w.height * 4, reason: a.id);
        expect(w.picture.any((b) => b != 0), isTrue, reason: a.id);
        final p = w.part;
        expect(p.name, 'wear_${a.slot}');
        expect(p.triangles, greaterThan(4), reason: a.id);
        // No corner is lost, and it stays on the body: near its skin.
        final skin = [
          for (final s in body.parts)
            if (s.zone != null) s,
        ];
        var top = 0.0;
        for (final s in skin) {
          for (var k = 0; k < s.count; k++) {
            if (s.pos[k * 3 + 1] > top) top = s.pos[k * 3 + 1];
          }
        }
        // (Earrings hang from the ears, not from a thick neck below.)
        if (a.slot == 'ears') {
          var high = 0.0;
          for (var i = 0; i < p.count; i++) {
            if (p.pos[i * 3 + 1] > high) high = p.pos[i * 3 + 1];
          }
          // (Above the chin: the lobe is some 6 cm over it, a neck's
          // widest is under it.)
          var chin = double.infinity;
          for (final s in skin) {
            if (s.zone != 'face') continue;
            for (var k = 0; k < s.count; k++) {
              if (s.pos[k * 3 + 1] < chin) chin = s.pos[k * 3 + 1];
            }
          }
          expect(high, greaterThan(chin + 0.03), reason: a.id);
        }
        for (var i = 0; i < p.count; i++) {
          final x = p.pos[i * 3], y = p.pos[i * 3 + 1], z = p.pos[i * 3 + 2];

          expect(x.isFinite && y.isFinite && z.isFinite, isTrue, reason: a.id);
          var near = double.infinity;
          for (final s in skin) {
            for (var k = 0; k < s.count; k++) {
              final dx = s.pos[k * 3] - x,
                  dy = s.pos[k * 3 + 1] - y,
                  dz = s.pos[k * 3 + 2] - z;
              final q = dx * dx + dy * dy + dz * dz;
              if (q < near) near = q;
            }
          }
          // (A hat's peak or brim stands furthest off: a fedora's brim
          // 17 cm; anything else lies within 6 cm of the skin.)
          // (A shirt hangs off the waist; a hat's brim stands out.)
          final most = switch (a.slot) {
            // (Long hair hangs from the head to the shoulders.)
            'head' || 'hair' => 0.2,
            // (A hood lies on the shoulders; a pleated skirt's hem hangs
            // from the hips between the legs, 17 cm from the nearest skin.)
            'top' => 0.16,
            'bottom' => 0.2,
            _ => 0.06,
          };
          expect(near, lessThan(most * most), reason: '${a.id} corner $i');
          var sum = 0.0;
          for (var k = 0; k < 4; k++) {
            sum += p.weights[i * 4 + k];
          }
          expect(sum, closeTo(1, 1e-6), reason: a.id);
        }
      }
    });
  }

  for (final (name, base) in bodies) {
    test('clothes cover the skin under them: $name', () {
      // Each corner of the skin a garment lies on has cloth outside it
      // close by: none comes through.
      void covered(
        String id,
        String slot,
        bool Function(RPart, double x, double y) on,
      ) {
        final body = RealisticBody.build(
          base.copyWith(accessories: {slot: id}),
        );
        final cloth = body.accessories.single.part;
        var bare = 0, seen = 0;
        final where = <String>[];
        for (final s in body.parts) {
          if (s.zone == null) continue;
          for (var i = 0; i < s.count; i++) {
            final x = s.pos[i * 3], y = s.pos[i * 3 + 1], z = s.pos[i * 3 + 2];
            if (!on(s, x, y)) continue;
            seen++;
            // (Cloth straight out from the corner, along the way the
            // skin faces there: however far it hangs off.)
            final nx = s.nor[i * 3],
                ny = s.nor[i * 3 + 1],
                nz = s.nor[i * 3 + 2];
            var out = false;
            for (var q = 0; q < cloth.count && !out; q++) {
              final dx = cloth.pos[q * 3] - x,
                  dy = cloth.pos[q * 3 + 1] - y,
                  dz = cloth.pos[q * 3 + 2] - z;
              final along = dx * nx + dy * ny + dz * nz;
              if (along < 0.002) continue;
              final sx = dx - nx * along,
                  sy = dy - ny * along,
                  sz = dz - nz * along;
              out = sx * sx + sy * sy + sz * sz < 0.05 * 0.05;
            }
            if (!out) {
              bare++;
              where.add(
                '${s.zone} (${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)}, ${z.toStringAsFixed(2)})',
              );
            }
          }
        }
        // (Shorts and skirts answer for the hips alone: fewer corners.)
        expect(seen, greaterThan(50), reason: id);
        expect(
          bare,
          0,
          reason:
              '$id: $bare of $seen corners come through: ${where.take(40).join(' ')}',
        );
      }

      final sp = base.spec;
      for (final a in RAccessory.all) {
        if (a.slot == 'top') {
          covered(
            a.id,
            'top',
            (s, x, y) =>
                (s.zone == 'chest' || s.zone == 'belly') &&
                y < sp.shoulderY - 0.06,
          );
        } else if (a.slot == 'bottom') {
          // (What it says it covers: the whole legs of trousers, the
          // hips alone of shorts and skirts.)
          final covers = RealisticBody.build(
            base.copyWith(accessories: {'bottom': a.id}),
          ).accessories.single.covers;
          expect(covers, contains('hips'), reason: a.id);
          covered(
            a.id,
            'bottom',
            (s, x, y) =>
                covers.contains(s.zone) &&
                y > 0.12 &&
                y < sp.hipsY &&
                // (Not the seam between the legs, which faces the other leg.)
                x.abs() > 0.01,
          );
        }
      }
    });
  }

  for (final sex in RealisticSex.values) {
    test('they are in the exported file: ${sex.name}', () {
      const worn = {
        'head': 'r_cap_black',
        'face': 'r_shades_black',
        'ears': 'r_studs_gold',
        'neck': 'r_chain_gold',
        'wrists': 'r_watch_steel',
        'shoes': 'r_hightop_black',
        'top': 'r_tee_white',
        'bottom': 'r_jeans_blue',
      };
      final d = RealisticDesign(sex: sex, accessories: worn);
      final glb = exportRealisticBody(d).glb;
      final j = _json(glb);
      final nodes = (j['nodes']! as List).cast<Map>();
      final images = (j['images']! as List).cast<Map>();
      final materials = (j['materials']! as List).cast<Map>();
      final meshes = (j['meshes']! as List).cast<Map>();
      for (final e in worn.entries) {
        final node = nodes.firstWhere((n) => n['name'] == 'wear_${e.key}');
        final extras = node['extras'] as Map;
        expect(extras['accessory'], e.value);
        expect(extras['slot'], e.key);
        expect(extras['label'], RAccessory.of(e.value)!.label);
        // (Shoes and clothes say which skin they hide.)
        final covers = extras['covers'];
        switch (e.key) {
          case 'shoes':
            expect(covers, ['footL', 'footR']);
          case 'top':
            expect(covers, containsAll(['chest', 'belly']));
          case 'bottom':
            expect(covers, containsAll(['hips', 'thighL', 'shinBottomR']));
          default:
            expect(covers, isNull);
        }
        expect(node['skin'], isNotNull, reason: 'it moves with the body');
        // Its own material and picture.
        final prim =
            (meshes[node['mesh'] as int]['primitives'] as List).first as Map;
        final m = materials[prim['material'] as int];
        final tex =
            ((m['pbrMetallicRoughness'] as Map)['baseColorTexture']
                    as Map)['index']
                as int;
        final image =
            images[((j['textures']! as List)[tex] as Map)['source'] as int];
        expect(image['name'], startsWith('accessory_'));
        expect(
          (prim['attributes'] as Map).keys,
          containsAll(['JOINTS_0', 'WEIGHTS_0']),
        );
      }
      // And the design comes back out of it.
      expect(realisticGlbDesign(glb)!.accessories, worn);
      // A bare body has none of them.
      final bare = _json(exportRealisticBody(RealisticDesign(sex: sex)).glb);
      expect(
        (bare['nodes']! as List).cast<Map>().where(
          (n) => (n['extras'] as Map?)?.containsKey('accessory') ?? false,
        ),
        isEmpty,
      );
    });
  }
}
