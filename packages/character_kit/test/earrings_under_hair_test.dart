// Earrings with every haircut: where hair hangs over the ear they hang under
// it, never in pieces through it; where the ear shows they are worn outside.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

typedef _P = (double, double, double);

const _ears = ['low_ear_chunky_hoops', 'low_ear_lightning'];

RealisticDesign _on(
  RealisticSex sex,
  String hair,
  String ear, [
  Proportions size = const Proportions(),
]) => RealisticDesign(
  sex: sex,
  outfit: ROutfit.of(sex),
  proportions: size,
  clothes: {'hair': hair, 'ears': ear},
);

/// Of the points all over the earring on [side]: how many are under hair,
/// how many stand out through it (1 mm or more), and how many there are.
(int, int, int) _count(RealisticBody b, int side) {
  final low = b.ps2!;
  final at = low
      .place(b.spec, shape: b.design.shape, tweaks: b.design.tweaks)
      .$1;
  List<(_P, _P, _P)> faces(Iterable<PSheet> over) => [
    for (final s in over)
      for (final t in [low.triangles(s, at)])
        for (var i = 0; i < t.length; i += 3)
          if ((at[s.ids[t[i]]], at[s.ids[t[i + 1]]], at[s.ids[t[i + 2]]])
              case final w when (w.$1.$1 + w.$2.$1 + w.$3.$1) * side > 0)
            w,
  ];
  final hair = faces(low.hairSheets);
  var under = 0, through = 0, all = 0;
  for (final (a, b, c) in faces(low.gear[PartSlot.ears]!)) {
    for (final (u, v) in const [
      (1.0, 0.0),
      (0.0, 1.0),
      (0.0, 0.0),
      (0.3, 0.3),
      (0.5, 0.25),
      (0.25, 0.5),
    ]) {
      final w = 1 - u - v;
      final y = a.$2 * u + b.$2 * v + c.$2 * w;
      final z = a.$3 * u + b.$3 * v + c.$3 * w;
      final x = (a.$1 * u + b.$1 * v + c.$1 * w) * side;
      double? out;
      for (final (p, q, r) in hair) {
        final area =
            (q.$2 - p.$2) * (r.$3 - p.$3) - (r.$2 - p.$2) * (q.$3 - p.$3);
        if (area.abs() < 1e-12) continue;
        final i = ((q.$2 - y) * (r.$3 - z) - (r.$2 - y) * (q.$3 - z)) / area;
        final j = ((r.$2 - y) * (p.$3 - z) - (p.$2 - y) * (r.$3 - z)) / area;
        if (i < 0 || j < 0 || i + j > 1) continue;
        final o = (p.$1 * i + q.$1 * j + r.$1 * (1 - i - j)) * side;
        out = out == null ? o : math.max(out, o);
      }
      all++;
      if (out == null) continue;
      if (x < out) under++;
      if (x > out + 0.001) through++;
    }
  }
  return (under, through, all);
}

/// Every corner of the exported file's `earrings` mesh.
List<_P> _inFile(Uint8List glb) {
  final data = ByteData.sublistView(glb);
  final n = data.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map;
  List<Map> of(String k) => (j[k] as List).cast<Map>();
  final node = of('nodes').singleWhere((n) => n['name'] == 'earrings');
  final prims = (of('meshes')[node['mesh'] as int]['primitives'] as List);
  return [
    for (final p in prims.cast<Map>())
      ...() {
        final a = of('accessors')[(p['attributes'] as Map)['POSITION'] as int];
        final v = of('bufferViews')[a['bufferView'] as int];
        final from =
            28 +
            n +
            (v['byteOffset'] as int? ?? 0) +
            (a['byteOffset'] as int? ?? 0);
        final step = v['byteStride'] as int? ?? 12;
        double at(int i, int k) =>
            data.getFloat32(from + i * step + k * 4, Endian.little);
        return [
          for (var i = 0; i < (a['count'] as int); i++)
            (at(i, 0), at(i, 1), at(i, 2)),
        ];
      }(),
  ];
}

void main() {
  for (final sex in RealisticSex.values) {
    test('${sex.label}: in the exported file they hang there too', () {
      for (final ear in _ears) {
        final d = _on(sex, 'low_hair_plain_long_middle', ear);
        final body = RealisticBody.build(d), low = body.ps2!;
        final at = low.place(d.spec, shape: d.shape, tweaks: d.tweaks).$1;
        final file = _inFile(
          exportRealisticBody(d, faces: false, picture: 128).glb,
        );
        for (final s in low.gear[PartSlot.ears]!) {
          for (final id in s.ids) {
            final p = at[id];
            final off = file
                .map((q) {
                  final (x, y, z) = (q.$1 - p.$1, q.$2 - p.$2, q.$3 - p.$3);
                  return x * x + y * y + z * z;
                })
                .reduce(math.min);
            expect(math.sqrt(off), lessThan(0.001), reason: '$ear $p');
          }
        }
        // (Nearer the neck than with the ears bare.)
        double wide(String hair) =>
            RealisticBody.build(_on(sex, hair, ear)).ps2!
                .let(
                  (l) => [
                    for (final s in l.gear[PartSlot.ears]!)
                      for (final id in s.ids) l.corners[id].at.$1.abs(),
                  ],
                )
                .reduce(math.max);
        expect(
          wide('low_hair_plain_long_middle'),
          lessThan(wide('low_hair_plain_pixie') - 0.003),
        );
      }
    });

    test('${sex.label}: no earring stands out through hair over the ear', () {
      final bad = <String>[];
      for (final p in lowParts) {
        if (p.slot != PartSlot.hair || !p.listed) continue;
        for (final ear in _ears) {
          for (final size in const [
            Proportions(),
            Proportions(height: 0.6, head: 1.3),
            Proportions(height: 1.15, head: 0.95),
          ]) {
            final body = RealisticBody.build(_on(sex, p.id, ear, size));
            for (final side in const [1, -1]) {
              final (under, through, all) = _count(body, side);
              if (under > 0.3 * all && through > 0.05 * all) {
                bad.add(
                  '${p.id} $ear ${size.height} $side: '
                  '$through out, $under under, of $all',
                );
              }
            }
          }
        }
      }
      expect(bad, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
