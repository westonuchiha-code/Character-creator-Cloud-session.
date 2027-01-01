// Clear clothes on the non-anime figures (`LowBeneath`, clear skirts): the
// see-through layer read back from the exported file, on both bodies: a
// piece of its own, blended, with its numbers for a game, and never bare
// skin under it.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

RealisticDesign _on(RealisticSex sex, Map<String, String> clothes) =>
    RealisticDesign(sex: sex, outfit: ROutfit.of(sex), clothes: clothes);

void main() {
  final films = <String>{};
  for (final sex in RealisticSex.values) {
    test('${sex.label}: the clear layer is in the file, blended', () {
      for (final p in lowParts) {
        if (p.slot != PartSlot.top && p.slot != PartSlot.bottom) continue;
        final (skirt, through) = switch (p.paint) {
          LowSkirtPaint(clear: true) => (true, true),
          LowTopPaint(:final look) => (false, look?.beneath != null),
          LowBottomPaint(:final clear) => (false, clear),
          _ => (false, false),
        };
        if (!through) continue;
        final d = _on(sex, {p.slot.name: p.id});
        if (!skirt) expect(RealisticBody.build(d).film, isNotNull);
        films.add(p.id);
        final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
        final j = _json(glb);
        final node = (j['nodes']! as List).cast<Map>().singleWhere(
          (n) =>
              (n['extras'] as Map?)?['wear'] == p.id &&
              (skirt || (n['extras'] as Map)['clear'] == true),
          orElse: () => fail('${p.id}: no layer'),
        );
        expect(node['skin'], isNotNull, reason: p.id);
        expect((node['extras'] as Map)['slot'], p.slot.name, reason: p.id);
        final mesh = (j['meshes']! as List)[node['mesh'] as int] as Map;
        final prim = (mesh['primitives'] as List).first as Map;
        final mat = (j['materials']! as List)[prim['material'] as int] as Map;
        expect(mat['alphaMode'], 'BLEND', reason: p.id);
        expect(
          (mat['extras'] as Map)['clear'],
          containsPair('kind', 'plastic'),
        );
        final tris =
            ((j['accessors']! as List)[prim['indices'] as int] as Map)['count']
                as int;
        expect(tris ~/ 3, inInclusiveRange(20, 900), reason: p.id);
        // The design comes back as it was.
        expect(realisticGlbDesign(glb)!.clothes[p.slot.name], p.id);
      }
      expect(films, containsAll(['low_clear_tee', 'low_clear_mac']));
      expect(films, contains('low_clear_skirt'));
    });

    test('${sex.label}: a clear top covers what is under it from its collar '
        'down, in the file', () {
      // (Her or his own corners in the file, a piece's triangles.)
      List<List<(double, double, double)>> read(Uint8List glb, bool film) {
        final j = _json(glb);
        final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
        final bin = ByteData.sublistView(glb, 28 + n);
        List<Map> all(String of) => (j[of]! as List).cast<Map>();
        final node = all('nodes').singleWhere((n) {
          final extras = n['extras'] as Map?;
          final clear = extras?['clear'] == true;
          return film ? clear : n['name'] == 'body';
        });
        final mesh = all('meshes')[node['mesh'] as int];
        final prim = (mesh['primitives'] as List).first as Map;
        (int, int, Map) at(Object? i) {
          final a = all('accessors')[i! as int];
          final v = all('bufferViews')[a['bufferView'] as int];
          return (
            ((v['byteOffset'] ?? 0) as int) + ((a['byteOffset'] ?? 0) as int),
            (v['byteStride'] ?? 0) as int,
            a,
          );
        }

        final (from, stride, _) = at((prim['attributes'] as Map)['POSITION']);
        final (first, _, idx) = at(prim['indices']);
        final wide = idx['componentType'] == 5125;
        (double, double, double) corner(int i) {
          final v = wide
              ? bin.getUint32(first + i * 4, Endian.little)
              : bin.getUint16(first + i * 2, Endian.little);
          final o = from + v * (stride == 0 ? 12 : stride);
          return (
            bin.getFloat32(o, Endian.little),
            bin.getFloat32(o + 4, Endian.little),
            bin.getFloat32(o + 8, Endian.little),
          );
        }

        return [
          for (var i = 0; i < (idx['count'] as int); i += 3)
            [corner(i), corner(i + 1), corner(i + 2)],
        ];
      }

      // How far forward (or back) it goes at [x], [y].
      double? far(
        List<List<(double, double, double)>> tris,
        double x,
        double y,
        double way,
      ) {
        double? best;
        for (final [a, b, c] in tris) {
          final d =
              (b.$2 - c.$2) * (a.$1 - c.$1) + (c.$1 - b.$1) * (a.$2 - c.$2);
          if (d.abs() < 1e-10) continue;
          final u =
              ((b.$2 - c.$2) * (x - c.$1) + (c.$1 - b.$1) * (y - c.$2)) / d;
          final v =
              ((c.$2 - a.$2) * (x - c.$1) + (a.$1 - c.$1) * (y - c.$2)) / d;
          if (u < 0 || v < 0 || u + v > 1) continue;
          final z = (a.$3 * u + b.$3 * v + c.$3 * (1 - u - v)) * way;
          if (best == null || z > best) best = z;
        }
        return best;
      }

      final bad = <String>[];
      var seen = 0;
      for (final p in lowParts) {
        if (p.paint case LowTopPaint(:final look) when look?.beneath != null) {
          for (final bust in [0.0, if (sex == RealisticSex.female) 1.0]) {
            final d = RealisticDesign(
              sex: sex,
              outfit: ROutfit.of(sex),
              tweaks: BodyTweaks(bust: bust),
              clothes: {'top': p.id},
            );
            final glb = exportRealisticBody(d, faces: false, picture: 64).glb;
            final low = RealisticBody.build(d).ps2!;
            // (Over the shoulders and the chest, beside the neck.)
            final y1 = low.f.neckY, y0 = low.f.shoulderY - 0.1;
            bool near(List<(double, double, double)> t) =>
                t.any((q) => q.$2 > y0 - 0.02) && t.any((q) => q.$2 < y1 + 0.1);
            final film = read(glb, true).where(near).toList();
            final under = read(glb, false).where(near).toList();
            for (final way in const [1.0, -1.0]) {
              for (var y = y0; y <= y1; y += 0.01) {
                for (final x in const [0.06, 0.08, 0.1, 0.12, 0.14]) {
                  final a = far(under, x, y, way), b = far(film, x, y, way);
                  if (a == null || b == null) continue;
                  seen++;
                  if (a > b) {
                    bad.add(
                      '${p.id} $bust $way at $x, ${(y - y1).toStringAsFixed(2)}: '
                      '${((a - b) * 1000).toStringAsFixed(1)} mm in',
                    );
                  }
                }
              }
            }
          }
        }
      }
      expect(seen, greaterThan(1000));
      expect(bad, isEmpty);
    });
  }
}
