// Trousers that lie on the body (`LowBottomCut.close`), read back from the
// .glb a game loads: whatever the hips are, the cloth follows them at one
// small even distance, from the waistband to the knee, on small, average
// and heavy bodies of both kinds.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shown_bodies.dart';

class _Glb {
  _Glb(Uint8List glb) {
    final d = ByteData.sublistView(glb);
    if (d.getUint32(0, Endian.little) != 0x46546C67 ||
        d.getUint32(8, Endian.little) != glb.length) {
      throw StateError('not a .glb');
    }
    final len = d.getUint32(12, Endian.little);
    json = jsonDecode(
      utf8.decode(glb.sublist(20, 20 + len)),
    ) as Map<String, Object?>;
    bin = Uint8List.sublistView(glb, 20 + len + 8);
  }
  late final Map<String, Object?> json;
  late final Uint8List bin;

  List<Map> get nodes => (json['nodes']! as List).cast<Map>();
  List<Map> get meshes => (json['meshes']! as List).cast<Map>();
  Map get extras => json['extras']! as Map;

  List<num> read(int accessor) {
    final a = (json['accessors']! as List)[accessor] as Map;
    final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
    final n =
        (a['count'] as int) *
        const {
          'SCALAR': 1,
          'VEC2': 2,
          'VEC3': 3,
          'VEC4': 4,
          'MAT4': 16,
        }[a['type']]!;
    final at = (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
    final d = ByteData.sublistView(bin);
    return switch (a['componentType']) {
      5126 => [
        for (var i = 0; i < n; i++) d.getFloat32(at + i * 4, Endian.little),
      ],
      5123 => [
        for (var i = 0; i < n; i++) d.getUint16(at + i * 2, Endian.little),
      ],
      _ => throw StateError('component ${a['componentType']}'),
    };
  }
}

typedef _V = (double, double, double);
_V _sub(_V a, _V b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
double _dot(_V a, _V b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
_V _on(_V a, _V d, double t) =>
    (a.$1 + d.$1 * t, a.$2 + d.$2 * t, a.$3 + d.$3 * t);

// The place on the triangle [a] [b] [c] nearest to [p].
_V _nearest(_V p, _V a, _V b, _V c) {
  final ab = _sub(b, a), ac = _sub(c, a), ap = _sub(p, a);
  final d1 = _dot(ab, ap), d2 = _dot(ac, ap);
  if (d1 <= 0 && d2 <= 0) return a;
  final bp = _sub(p, b), d3 = _dot(ab, bp), d4 = _dot(ac, bp);
  if (d3 >= 0 && d4 <= d3) return b;
  final vc = d1 * d4 - d3 * d2;
  if (vc <= 0 && d1 >= 0 && d3 <= 0) return _on(a, ab, d1 / (d1 - d3));
  final cp = _sub(p, c), d5 = _dot(ab, cp), d6 = _dot(ac, cp);
  if (d6 >= 0 && d5 <= d6) return c;
  final vb = d5 * d2 - d1 * d6;
  if (vb <= 0 && d2 >= 0 && d6 <= 0) return _on(a, ac, d2 / (d2 - d6));
  final va = d3 * d6 - d5 * d4;
  if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) {
    return _on(b, _sub(c, b), (d4 - d3) / ((d4 - d3) + (d5 - d6)));
  }
  final k = 1 / (va + vb + vc);
  return _on(_on(a, ab, vb * k), ac, vc * k);
}

// The body piece's corners and triangles in the file.
(List<_V>, List<int>) _body(RealisticDesign d) {
  final g = _Glb(exportRealisticBody(d, picture: 64, faces: false).glb);
  final prim =
      (g.meshes.firstWhere((m) => m['name'] == 'body')['primitives'] as List)
              .first
          as Map;
  final p = g.read((prim['attributes'] as Map)['POSITION'] as int);
  return (
    [
      for (var i = 0; i < p.length; i += 3)
        (p[i].toDouble(), p[i + 1].toDouble(), p[i + 2].toDouble()),
    ],
    g.read(prim['indices'] as int).cast<int>(),
  );
}

void main() {
  // Every way trousers are cut, one pair of each.
  final cuts = <(LowLegs?, bool, double), String>{};
  final skirts = <String>[];
  for (final p in FacetParts.lowIn(PartSlot.bottom).cast<LowPart>()) {
    final c = p.cut as LowBottomCut;
    if (c.skirt != null) {
      skirts.add(p.id);
      continue;
    }
    test('${p.id} lies on the body', () => expect(c.close, isTrue));
    cuts.putIfAbsent((c.shape, c.loose, c.rise), () => p.id);
  }
  final close = cuts.values.toList();

  for (final sex in RealisticSex.values) {
    for (final (size, v) in const [
      ('small', -0.5),
      ('average', 0.0),
      ('heavy', 0.5),
      ('as shown', null),
    ]) {
      test('${sex.label}, $size: the cloth follows the body', () {
        RealisticDesign made(String bottom) => RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          tweaks: v == null || v == 0
              ? const BodyTweaks()
              : BodyTweaks.fromJson({
                  for (final k in const ['belly', 'muscle', 'legWidth']) k: v,
                }),
          shape: RBodyShape(
            waist: v ?? 0,
            seat: v ?? 0,
            thighs: v ?? 0,
            calves: v ?? 0,
          ),
          clothes: {'top': LowWear.bare, 'bottom': bottom},
          // (On the figure's one mesh; the same corners in a cloth.)
          pictures: const {'bottom': LowCloths.plain},
        );
        RealisticDesign on(String bottom) =>
            v == null ? onShown(made(bottom)) : made(bottom);
        final (skin, tris) = _body(on(LowWear.bare));
        var most = 0.0;
        for (final id in close) {
          final (cloth, _) = _body(on(id));
          final body = RealisticBody.build(on(id));
          final f = body.ps2!.f;
          final cut = body.ps2!.wear.bottom.cut as LowBottomCut;
          // (A loose leg is on the body to the crotch, shorts stand open.)
          final low = cut.loose || cut.shape?.hem == LowHem.cropped
              ? f.crotchY
              : f.kneeY + 0.07;
          var least = 1.0, n = 0, sum = 0.0;
          most = 0.0;
          for (final p in cloth) {
            // (Its top edge is on the skin; under the knee it hangs free.)
            if (p.$2 > f.hipsY - 0.01 + cut.rise || p.$2 < low) continue;
            // (An arm held out.)
            if (p.$1.abs() > 0.35) continue;
            // (Between the legs, where heavy ones touch.)
            if (p.$1.abs() < 0.008 && p.$2 < f.crotchY + 0.01) continue;
            var best = double.infinity, out = 0.0;
            for (var i = 0; i < tris.length; i += 3) {
              final a = skin[tris[i]];
              if ((a.$2 - p.$2).abs() > 0.2) continue;
              final b = skin[tris[i + 1]], c = skin[tris[i + 2]];
              final q = _nearest(p, a, b, c);
              final to = _sub(p, q), d = _dot(to, to);
              if (d < best - 1e-12) {
                best = d;
                final u = _sub(b, a), w = _sub(c, a);
                out = _dot(to, (
                  u.$2 * w.$3 - u.$3 * w.$2,
                  u.$3 * w.$1 - u.$1 * w.$3,
                  u.$1 * w.$2 - u.$2 * w.$1,
                ));
              }
            }
            final off = math.sqrt(best) * (out < 0 ? -1 : 1);
            most = math.max(most, off);
            least = math.min(least, off);
            sum += off;
            n++;
          }
          // ignore: avoid_print
          print(
            '$id ${sex.name} $size: ${(least * 1000).toStringAsFixed(1)} to '
            '${(most * 1000).toStringAsFixed(1)} mm, '
            'mean ${(sum / n * 1000).toStringAsFixed(1)}, $n places',
          );
          expect(n, greaterThan(50));
          expect(least, greaterThan(0.001), reason: 'in the skin: $id');
          // (3 mm of cloth, stretched with a heavy body.)
          expect(most, lessThan(0.007), reason: 'stands off: $id');
        }
        most = 0.0;
        for (final id in skirts) {
          var sum = 0.0;
          final waist = RealisticBody.build(on(id)).skirt!.strips.first.first;
          for (final v in waist.at) {
            final p = (v.x, v.y, v.z);
            var best = double.infinity;
            for (var i = 0; i < tris.length; i += 3) {
              final a = skin[tris[i]];
              if ((a.$2 - p.$2).abs() > 0.2) continue;
              final q = _nearest(p, a, skin[tris[i + 1]], skin[tris[i + 2]]);
              final to = _sub(p, q);
              best = math.min(best, _dot(to, to));
            }
            most = math.max(most, math.sqrt(best));
            sum += math.sqrt(best);
          }
          expect(sum / waist.at.length, lessThan(0.006), reason: id);
          expect(most, lessThan(0.009), reason: 'the waist of $id');
        }
      });
    }
  }

  test('nothing dark is painted between the legs in front', () {
    // How light the cloth is at the fork against the rest of the front.
    double fork(RealisticSex sex, String id) {
      final d = RealisticDesign(
        sex: sex,
        outfit: ROutfit.of(sex),
        clothes: {'top': LowWear.bare, 'bottom': id},
        pictures: const {'bottom': LowCloths.plain},
      );
      final m = RealisticBody.build(d).ps2!;
      final pic = Ps2Picture.of(m, d.face);
      final s = m.sheets.firstWhere((s) => s.name == 'trunk'), r = s.rect;
      final last = (r.y + s.vs.last * (r.h - 2 * r.pad) + r.pad).floor() - 1;
      double at(double deg, int up) {
        final u = (deg - s.colP.first) / 360;
        final x = (r.x + r.pad + u * (r.w - 2 * r.pad)).floor();
        final o = ((last - up) * 512 + x) * 4;
        return 0.0 + pic.rgba[o] + pic.rgba[o + 1] + pic.rgba[o + 2];
      }

      final all = [
        for (var deg = -60.0; deg <= 60; deg += 3)
          for (var up = 0; up < 14; up++) at(deg, up),
      ]..sort();
      final here = [
        for (var deg = -9.0; deg <= 9; deg += 3)
          for (var up = 0; up < 8; up++) at(deg, up),
      ];
      return here.reduce(math.min) / all[all.length ~/ 2];
    }

    for (final sex in RealisticSex.values) {
      for (final id in ['low_jeans_bootcut']) {
        // ignore: avoid_print
        print('$id ${sex.name}: ${fork(sex, id).toStringAsFixed(2)}');
        expect(fork(sex, id), greaterThan(0.9), reason: '$id ${sex.name}');
      }
    }
  });
}
