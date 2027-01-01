// The non-anime figures' necklaces, earrings, wrist pieces, belts,
// chains, tied shirts and bum bags:
// in the exported file on both bodies, on one picture (or a second, for what
// would be painted over another piece), and lying on whatever top is worn.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

final _gear = [
  for (final p in lowParts)
    if (p.cut is LowGearCut) p,
];
const _tee = 'low_tee_star';

/// A top each place is seen with.
String _top(PartSlot s) => s == PartSlot.waist ? 'low_tank_crop' : _tee;
const _nodes = {
  PartSlot.neck: 'necklace',
  PartSlot.ears: 'earrings',
  PartSlot.wrists: 'bracelets',
  PartSlot.waist: 'belt',
  PartSlot.back: 'bag',
};

RealisticDesign _on(
  RealisticSex sex,
  Map<String, String> clothes, [
  Map<String, int> colors = const {},
]) => RealisticDesign(
  sex: sex,
  outfit: ROutfit.of(sex),
  clothes: clothes,
  colors: colors,
);

void main() {
  test('there is something for the neck, ears, wrists, waist and back', () {
    int of(PartSlot s) => _gear.where((p) => p.slot == s).length;
    expect(of(PartSlot.neck), 37);
    expect(of(PartSlot.ears), 2);
    expect(of(PartSlot.wrists), 13);
    expect(of(PartSlot.waist), 22);
    expect(of(PartSlot.back), 11);
    for (final p in _gear) {
      expect(p.colorways.length, greaterThanOrEqualTo(3), reason: p.id);
    }
  });

  for (final sex in RealisticSex.values) {
    test('${sex.label}: each is in the exported file', () {
      for (final p in _gear) {
        final d = _on(sex, {'top': _top(p.slot), p.slot.name: p.id});
        final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
        final back = realisticGlbDesign(glb)!;
        expect(back.clothes[p.slot.name], p.id);
        expect(back.wear!.paintKey, d.wear!.paintKey);
        final j = _json(glb);
        final node = (j['nodes']! as List).cast<Map>().singleWhere(
          (n) => n['name'] == _nodes[p.slot],
        );
        expect(node['skin'], isNotNull);
        expect((node['extras'] as Map)['wear'], p.id);
        expect((node['extras'] as Map)['slot'], p.slot.name);
        final mesh = (j['meshes']! as List)[node['mesh'] as int] as Map;
        final prim = (mesh['primitives'] as List).single as Map;
        final mat = (j['materials']! as List)[prim['material'] as int] as Map;
        expect(mat['name'], 'gear');
        expect(mat['alphaMode'], 'MASK');
        final count =
            ((j['accessors']! as List)[prim['indices'] as int] as Map)['count']
                as int;
        // (A tied shirt is a garment: it may have more.)
        final most = p.cut is LowTiedCut ? 600 : 420;
        expect(count ~/ 3, inInclusiveRange(4, most), reason: p.id);
      }
    });

    test('${sex.label}: worn together they share a picture, '
        'a second only for what would lie over another piece', () {
      // (Which picture each is on: none painted over another.)
      for (final (clothes, pictures) in const [
        (
          {
            'neck': 'low_neck_cross_drop',
            'ears': 'low_ear_chunky_hoops',
            'wrists': 'low_wrist_bandana',
          },
          {'necklace': 'gear', 'earrings': 'gear', 'bracelets': 'gear'},
        ),
        (
          {
            'neck': 'low_neck_cross_drop',
            'ears': 'low_ear_chunky_hoops',
            'wrists': 'low_wrist_bandana',
            'waist': 'low_belt_hip_chains',
            'back': 'low_bag_hiking',
          },
          {
            'necklace': 'gear',
            'earrings': 'gear',
            'bracelets': 'gear',
            'belt': 'gear',
            'bag': 'gear2',
          },
        ),
      ]) {
        final d = _on(sex, {'top': 'low_tank_crop', ...clothes});
        final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
        final j = _json(glb);
        List<Map> all(String of) => (j[of]! as List).cast<Map>();
        final on = <String, String>{};
        final materials = <String, Set<Object?>>{};
        for (final name in _nodes.values) {
          final node = all('nodes').where((n) => n['name'] == name);
          if (node.isEmpty) continue;
          final mesh = all('meshes')[node.single['mesh'] as int];
          final prim = (mesh['primitives'] as List).single as Map;
          final mat = all('materials')[prim['material'] as int];
          final map =
              (mat['pbrMetallicRoughness'] as Map)['baseColorTexture'] as Map;
          final texture = all('textures')[map['index'] as int];
          final image = all('images')[texture['source'] as int];
          on[name] = image['name'] as String;
          (materials[on[name]!] ??= {}).add(prim['material']);
        }
        expect(on, pictures);
        // One material to a picture, and no picture twice or unused.
        for (final m in materials.values) {
          expect(m, hasLength(1));
        }
        expect([
          for (final i in all('images'))
            if ((i['name'] as String).startsWith('gear')) i['name'],
        ], unorderedEquals(pictures.values.toSet()));
        // What shares one has a place of its own there; what is on the
        // second would not have had on the first.
        final m = RealisticBody.build(d).ps2!;
        bool over(PartSlot a, PartSlot b) => m.gear[a]!.any(
          (s) => m.gear[b]!.any(
            (o) =>
                s.rect.x < o.rect.x + o.rect.w &&
                o.rect.x < s.rect.x + s.rect.w &&
                s.rect.y < o.rect.y + o.rect.h &&
                o.rect.y < s.rect.y + s.rect.h,
          ),
        );
        for (final page in m.gearPages) {
          for (final a in page) {
            for (final b in page) {
              if (a != b) expect(over(a, b), isFalse, reason: '$a $b');
            }
          }
        }
        for (final page in m.gearPages.skip(1)) {
          for (final a in page) {
            expect(m.gearPages.first.any((b) => over(a, b)), isTrue);
          }
        }
      }
    });

    test('${sex.label}: loose sleeves cover what is on the wrists', () {
      for (final p in lowParts.where((p) => p.slot == PartSlot.wrists)) {
        // (Gloves show on the hands under any sleeve: realistic_wear_test.)
        if (p.cut is LowGloveCut) continue;
        for (final (top, covered) in const [
          ('low_hoodie_raglan', true),
          ('low_jacket_leather', true),
          ('low_flannel_open', true),
          ('low_long_roll', false),
          ('low_tee_layered', false),
          (_tee, false),
        ]) {
          final d = _on(sex, {'top': top, 'wrists': p.id});
          final out = exportRealisticBody(d, faces: false, picture: 128);
          // (Still worn: another top shows it again.)
          expect(realisticGlbDesign(out.glb)!.clothes['wrists'], p.id);
          final worn = ((out.json['extras']! as Map)['clothes'] as List)
              .cast<Map>()
              .singleWhere((e) => e['slot'] == 'wrists');
          expect(worn['covered'], covered ? true : null);
          final low = RealisticBody.build(d).ps2!;
          final shown =
              low.gear.containsKey(PartSlot.wrists) ||
              low.sheets.any(
                (s) => s.name.contains('band') || s.name == 'watch',
              );
          expect(shown, !covered, reason: '${p.id} under $top');
        }
      }
    });

    test('${sex.label}: long tops cover belts, not long chains', () {
      Set<String> shown(String top, String waist, [String? bottom]) => {
        for (final s
            in RealisticBody.build(
                  _on(sex, {'top': top, 'waist': waist, 'bottom': ?bottom}),
                ).ps2!.gear[PartSlot.waist] ??
                const <PSheet>[])
          s.name,
      };
      const both = 'low_belt_web_wallet_chain';
      expect(shown('low_tank_crop', both), containsAll(['belt', 'swag0']));
      expect(shown(_tee, both), {'swag0'});
      // (Chains hang on trousers; a belt goes round a skirt too.)
      expect(shown('low_tank_crop', both, 'low_skirt_tennis'), {
        'belt',
        'buckle',
      });
      final out = exportRealisticBody(
        _on(sex, {'top': _tee, 'waist': 'low_belt_concho'}),
        faces: false,
        picture: 128,
      );
      expect(realisticGlbDesign(out.glb)!.clothes['waist'], 'low_belt_concho');
      final worn = ((out.json['extras']! as Map)['clothes'] as List)
          .cast<Map>()
          .singleWhere((e) => e['slot'] == 'waist');
      expect(worn['covered'], true);
    });

    test('${sex.label}: a tied shirt and a bum bag go over anything', () {
      for (final (id, piece) in const [
        ('low_waist_flannel', 'tail'),
        ('low_waist_bum_bag', 'pouch'),
      ]) {
        for (final (top, bottom) in const [
          ('low_tank_crop', 'low_jeans_puddle'),
          (_tee, 'low_leggings_print'),
          ('low_hoodie_raglan', 'low_cargos_tied'),
          ('low_tank_crop', 'low_skirt_ruffle_dip'),
          ('low_tank_crop', 'low_shorts_cutoff'),
        ]) {
          final d = _on(sex, {'top': top, 'bottom': bottom, 'waist': id});
          final m = RealisticBody.build(d).ps2!;
          final sheet = m.gear[PartSlot.waist]!.singleWhere(
            (s) => s.name == piece,
          );
          // Each place on it is further out than all that is under it at
          // that height, that way.
          final at = [for (final c in m.corners) c.at];
          final waist = [
            for (final s in m.sheets)
              if (s.name == 'trunk')
                for (final i in s.ids)
                  if ((at[i].$2 - m.f.hipsY).abs() < 0.06) at[i].$3,
          ];
          final zm = (waist.reduce(math.min) + waist.reduce(math.max)) / 2;
          for (final i in sheet.ids.toSet()) {
            final (x, y, z) = at[i];
            final far = math.sqrt(x * x + (z - zm) * (z - zm));
            for (final s in m.sheets) {
              if (s.name != 'trunk' && s.name != 'leg') continue;
              for (var r = 0; r + 1 < s.rows; r++) {
                for (var q = 0; q < s.cols; q++) {
                  // (Where the cloth's own lines cross that height.)
                  final (a0, b0, c0) = at[s.at(r, q)];
                  final (a1, b1, c1) = at[s.at(r + 1, q)];
                  if ((b0 - y) * (b1 - y) > 0 || b0 == b1) continue;
                  final k = (y - b0) / (b1 - b0);
                  final a = a0 + (a1 - a0) * k, c = c0 + (c1 - c0) * k;
                  final along = (a * x + (c - zm) * (z - zm)) / far;
                  final off = (a * (z - zm) - (c - zm) * x).abs() / far;
                  if (off > 0.005) continue;
                  expect(along, lessThan(far), reason: '$id $top $bottom');
                }
              }
            }
          }
          final out = exportRealisticBody(d, faces: false, picture: 128);
          final worn = ((out.json['extras']! as Map)['clothes'] as List)
              .cast<Map>()
              .singleWhere((e) => e['slot'] == 'waist');
          expect(worn['covered'], isNull);
        }
      }
    });

    test('${sex.label}: hip chains lie on every pair of trousers', () {
      final bad = <String>[];
      for (final legs in lowParts.where((p) => p.slot == PartSlot.bottom)) {
        final cut = legs.cut as LowBottomCut;
        if (cut.skirt != null || cut.bare) continue;
        final m = RealisticBody.build(
          _on(sex, {
            'top': 'low_tank_crop',
            'bottom': legs.id,
            'waist': 'low_belt_hip_chains',
          }),
        ).ps2!;
        final at = [for (final c in m.corners) c.at];
        final on = <int>[
          for (final s in m.sheets)
            if (s.name == 'trunk' || s.name == 'leg')
              for (final t in m.triangles(s, at)) s.ids[t],
        ];
        final sheets = m.gear[PartSlot.waist]!;
        final swags = sheets.where((s) => s.name.startsWith('swag'));
        expect(swags, hasLength(4), reason: legs.id);
        // How far out, straight to her left, the cloth is at (y, z).
        double side(double y, double z) {
          var best = -9.0;
          for (var i = 0; i < on.length; i += 3) {
            final (ax, ay, az) = at[on[i]];
            final (bx, by, bz) = at[on[i + 1]];
            final (cx, cy, cz) = at[on[i + 2]];
            final d = (by - cy) * (az - cz) + (cz - bz) * (ay - cy);
            if (d.abs() < 1e-12) continue;
            final u = ((by - cy) * (z - cz) + (cz - bz) * (y - cy)) / d;
            final v = ((cy - ay) * (z - cz) + (az - cz) * (y - cy)) / d;
            if (u < 0 || v < 0 || u + v > 1) continue;
            best = math.max(best, ax * u + bx * v + cx * (1 - u - v));
          }
          return best;
        }

        for (final s in swags) {
          var deep = 0.0;
          for (var j = 0; j + 1 < s.cols; j++) {
            for (final k in const [0.0, 0.5]) {
              double mid(double Function((double, double, double) p) of) =>
                  (of(at[s.at(0, j)]) + of(at[s.at(1, j)])) / 2 * (1 - k) +
                  (of(at[s.at(0, j + 1)]) + of(at[s.at(1, j + 1)])) / 2 * k;
              final x = mid((p) => p.$1);
              final gap = side(mid((p) => p.$2), mid((p) => p.$3)) - x;
              // (Only where the cloth faces the side.)
              if (x > m.f.legX * 1.5) deep = math.max(deep, gap);
            }
          }
          if (deep > 0.003) {
            bad.add(
              '${legs.id} ${s.name}: ${(deep * 1000).toStringAsFixed(1)} mm in',
            );
          }
        }
      }
      expect(bad, isEmpty);
    });

    test('${sex.label}: every colour of them can be changed', () {
      Uint8List px(RealisticDesign d) => LowHeadPicture.of(
        RealisticBody.build(d).ps2!,
        RPage.gear,
        d.face,
      ).at(256);
      for (final p in _gear) {
        final plain = px(_on(sex, {'top': _top(p.slot), p.slot.name: p.id}));
        for (final ch in p.own.keys) {
          final other = px(
            _on(
              sex,
              {'top': _top(p.slot), p.slot.name: p.id},
              {ch: 0xFF13F0C8},
            ),
          );
          expect(other, isNot(plain), reason: '${p.id} $ch');
        }
      }
    });

    test('${sex.label}: chains lie on every top, never through it', () {
      final bad = <String>[];
      for (final top in lowParts.where((p) => p.slot == PartSlot.top)) {
        for (final neck in _gear.where((p) => p.slot == PartSlot.neck)) {
          final m = RealisticBody.build(
            _on(sex, {'top': top.id, 'neck': neck.id}),
          ).ps2!;
          final at = [for (final c in m.corners) c.at];
          final on = <int>[
            for (final s in m.sheets)
              if (s.name == 'trunk' || s.name == 'neck')
                for (final t in m.triangles(s, at)) s.ids[t],
          ];
          // The surface's furthest forward at a place seen from in front.
          double front(double x, double y) {
            var best = -9.0;
            for (var i = 0; i < on.length; i += 3) {
              final (ax, ay, az) = at[on[i]];
              final (bx, by, bz) = at[on[i + 1]];
              final (cx, cy, cz) = at[on[i + 2]];
              final d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
              if (d.abs() < 1e-12) continue;
              final u = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / d;
              final v = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / d;
              if (u < 0 || v < 0 || u + v > 1) continue;
              best = math.max(best, az * u + bz * v + cz * (1 - u - v));
            }
            return best;
          }

          for (final s in m.gear[PartSlot.neck]!) {
            if (s.name.startsWith('scarf')) {
              // (A scarf's ends, and its point in front, hang over it.)
              if (s.name == 'scarfRing' || s.name == 'scarfKnot') continue;
              var deep = 0.0;
              for (var i = 1; i + 1 < s.rows; i++) {
                for (var j = 0; j + 1 < s.cols; j++) {
                  final q = [
                    at[s.at(i, j)], at[s.at(i, j + 1)], //
                    at[s.at(i + 1, j)], at[s.at(i + 1, j + 1)],
                  ];
                  double mid(double Function((double, double, double) p) of) =>
                      q.fold(0.0, (sum, p) => sum + of(p) / 4);
                  final x = mid((p) => p.$1), y = mid((p) => p.$2);
                  deep = math.max(deep, front(x, y) - mid((p) => p.$3));
                }
              }
              if (deep > 0.002) {
                bad.add(
                  '${top.id} ${neck.id} ${s.name}: '
                  '${(deep * 1000).toStringAsFixed(1)} mm in',
                );
              }
              continue;
            }
            if (!s.name.startsWith('chain')) continue;
            var deep = 0.0;
            for (var j = 0; j + 1 < s.cols; j++) {
              // (Its corners and the straight runs between them.)
              for (final k in const [0.0, 0.25, 0.5, 0.75]) {
                double mid(double Function((double, double, double) p) of) =>
                    (of(at[s.at(0, j)]) + of(at[s.at(1, j)])) / 2 * (1 - k) +
                    (of(at[s.at(0, j + 1)]) + of(at[s.at(1, j + 1)])) / 2 * k;
                final x = mid((p) => p.$1), y = mid((p) => p.$2);
                final z = mid((p) => p.$3);
                if (y < m.f.neckY - 0.04 && z > 0.03) {
                  deep = math.max(deep, front(x, y) - z);
                }
              }
            }
            if (deep > 0.002) {
              bad.add(
                '${top.id} ${neck.id} ${s.name}: '
                '${(deep * 1000).toStringAsFixed(1)} mm in',
              );
            }
          }
        }
      }
      expect(bad, isEmpty);
    });
  }
}
