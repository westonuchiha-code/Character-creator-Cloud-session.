// The non-anime figures' hair and hats that are pieces of their own: in the
// exported file on both bodies, and every hair flat under every hat.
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

final _hairs = [
  for (final p in lowParts)
    if (p.slot == PartSlot.hair) p,
];
final _hats = [
  for (final p in lowParts)
    if (p.slot == PartSlot.head) p,
];

RealisticDesign _on(RealisticSex sex, {String? hair, String? hat}) =>
    RealisticDesign(
      sex: sex,
      outfit: ROutfit.of(sex),
      clothes: {'hair': ?hair, 'head': ?hat},
    );

/// How far out [part] is from the head's middle ([z]) at [y] and [turn], or
/// null.
double? _out(RPart part, double y, double turn, double z) {
  double? best;
  final sx = math.sin(turn), cz = math.cos(turn);
  (double, double, double) at(int i) {
    final x = part.pos[i * 3], d = part.pos[i * 3 + 2] - z;
    // (Along the way out, across it, up.)
    return (x * sx + d * cz, x * cz - d * sx, part.pos[i * 3 + 1] - y);
  }

  for (var i = 0; i < part.idx.length; i += 3) {
    final a = at(part.idx[i]), b = at(part.idx[i + 1]), c = at(part.idx[i + 2]);
    final d = (b.$3 - c.$3) * (a.$2 - c.$2) + (c.$2 - b.$2) * (a.$3 - c.$3);
    if (d.abs() < 1e-12) continue;
    final u = ((b.$3 - c.$3) * -c.$2 + (c.$2 - b.$2) * -c.$3) / d;
    final v = ((c.$3 - a.$3) * -c.$2 + (a.$2 - c.$2) * -c.$3) / d;
    if (u < 0 || v < 0 || u + v > 1) continue;
    final out = a.$1 * u + b.$1 * v + c.$1 * (1 - u - v);
    if (out > 0 && (best == null || out > best)) best = out;
  }
  return best;
}

void main() {
  for (final sex in RealisticSex.values) {
    test('${sex.label}: hair and hats are in the exported file', () {
      for (final p in [..._hairs, ..._hats]) {
        final hair = p.slot == PartSlot.hair;
        final d = _on(
          sex,
          hair: hair ? p.id : 'low_hair_long_straight',
          hat: hair ? null : p.id,
        );
        final body = RealisticBody.build(d);
        final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
        final back = realisticGlbDesign(glb)!;
        expect(back.clothes[p.slot.name], p.id);
        expect(back.wear!.paintKey, d.wear!.paintKey);

        final j = _json(glb);
        final nodes = (j['nodes']! as List).cast<Map>();
        final node = nodes.where((n) => (n['extras'] as Map?)?['wear'] == p.id);
        if (hair && (p.cut as LowHairCut).shape == null) {
          // (The first three are the head's own skin.)
          expect(node, isEmpty, reason: p.id);
          continue;
        }
        expect(node, hasLength(1), reason: p.id);
        expect((node.first['extras'] as Map)['slot'], p.slot.name);
        expect(node.first['skin'], isNotNull);
        final mesh = (j['meshes']! as List)[node.first['mesh'] as int] as Map;
        final prim = (mesh['primitives'] as List).first as Map;
        final mat = (j['materials']! as List)[prim['material'] as int] as Map;
        final name = hair ? 'hair' : 'hat';
        expect(mat['name'], name);
        expect(
          (j['images']! as List).cast<Map>().map((i) => i['name']),
          contains(name),
        );
        if (hair && (p.paint as LowHairPaint).look!.cut > 0) {
          expect(mat['alphaMode'], 'MASK', reason: p.id);
        }
        // A budget of its own, beside the figure's.
        for (final part in body.headgear) {
          expect(
            part.triangles,
            lessThanOrEqualTo(part.page == RPage.hat ? 500 : 1600),
            reason: p.id,
          );
        }
      }
    });

    test('${sex.label}: hair is flat under every hat', () {
      final bad = <String>[];
      for (final hat in _hats) {
        if ((hat.cut as LowHatCut).shape.band > 0) continue;
        for (final hair in _hairs) {
          final d = _on(sex, hair: hair.id, hat: hat.id);
          final body = RealisticBody.build(d), low = body.ps2!;
          final f = low.f;
          final parts = {for (final p in body.headgear) p.page: p};
          final on = parts[RPage.hat]!, under = parts[RPage.hair];
          if (under == null) continue;
          var worst = 0.0;
          for (var a = 0; a < 16; a++) {
            final turn = a * math.pi / 8;
            final line = low.hatLine(a * 22.5);
            for (var h = line + 0.05; h < 1.0; h += 0.12) {
              final y = f.chinY + h * f.headH;
              final out = _out(on, y, turn, f.headZ);
              final hairOut = _out(under, y, turn, f.headZ);
              if (out == null || hairOut == null) continue;
              worst = math.max(worst, hairOut - out);
            }
          }
          if (worst > 0.002) {
            bad.add('${hat.id} ${hair.id} ${(worst * 1000).round()} mm');
          }
        }
      }
      expect(bad, isEmpty);
    });

    test('${sex.label}: no way through the hair beside the face', () {
      // From in front and a little to the side, past the temples: behind the
      // hair's edge there is hair or head, never the background.
      for (final hair in _hairs) {
        final shape = (hair.cut as LowHairCut).shape;
        if (shape == null || shape.puff != null) continue;
        final low = RealisticBody.build(_on(sex, hair: hair.id)).ps2!;
        final lining = low.hairSheets.firstWhere((s) => s.name == 'lining');
        final top = [
          for (var j = 0; j < lining.cols; j++)
            low.corners[lining.at(0, j)].at.$2,
        ].reduce(math.min);
        expect(
          top,
          greaterThan(low.f.chinY + 0.75 * low.f.headH),
          reason: hair.id,
        );
      }
    });
  }
}
