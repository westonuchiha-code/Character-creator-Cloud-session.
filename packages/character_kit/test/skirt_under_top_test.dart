// A skirt under a loose top is the very skirt it is under a short one: what
// shows of it has the same outline, standing and in the moves, in the
// exported file, and its edge is in behind the top's hem.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

// The skirt's corners, its triangles and its cloth bones' keys in a file.
({List<double> pos, List<int> idx, List<List<double>> keys}) _skirt(
  Uint8List glb,
  String id,
) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final j =
      jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map<String, Object?>;
  final bin = ByteData.sublistView(glb, 28 + n);
  List<Map> all(String of) => (j[of]! as List).cast<Map>();
  List<double> read(Object? i) {
    final a = all('accessors')[i! as int];
    final v = all('bufferViews')[a['bufferView'] as int];
    final from =
        ((v['byteOffset'] ?? 0) as int) + ((a['byteOffset'] ?? 0) as int);
    final wide = const {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[a['type']]!;
    final size = const {
      5120: 1,
      5122: 2,
      5123: 2,
      5125: 4,
      5126: 4,
    }[a['componentType']]!;
    final step = (v['byteStride'] ?? wide * size) as int;
    return [
      for (var i = 0; i < (a['count'] as int); i++)
        for (var k = 0; k < wide; k++)
          switch (a['componentType']) {
            5126 => bin.getFloat32(from + i * step + k * 4, Endian.little),
            5125 => bin.getUint32(from + i * step + k * 4, Endian.little) + 0.0,
            5123 => bin.getUint16(from + i * step + k * 2, Endian.little) + 0.0,
            // (Turns, in shares of the most there is.)
            5122 =>
              bin.getInt16(from + i * step + k * 2, Endian.little) / 32767,
            _ => bin.getInt8(from + i * step + k) / 127,
          },
    ];
  }

  final nodes = all('nodes');
  final node = nodes.singleWhere((x) => x['name'] == 'wear_$id');
  final prim =
      (all('meshes')[node['mesh'] as int]['primitives'] as List).single as Map;
  final chains =
      ((((j['extras']! as Map)['cloth'] as Map)['panels'] as List).single
              as Map)['chains']
          as List;
  final bones = {for (final c in chains) ...((c as Map)['joints'] as List)};
  return (
    pos: read((prim['attributes'] as Map)['POSITION']),
    idx: [for (final i in read(prim['indices'])) i.round()],
    keys: [
      for (final a in all('animations'))
        for (final c in (a['channels'] as List).cast<Map>())
          if (bones.contains(
            nodes[(c['target'] as Map)['node'] as int]['name'],
          ))
            read(
              ((a['samplers'] as List)[c['sampler'] as int] as Map)['output'],
            ),
    ],
  );
}

// Standing, a step with the left leg, and bent at the hips.
FacetClip _moves(FacetSpec spec) {
  Float32List turn(List<double> by) => Float32List.fromList([
    for (final a in by) ...[math.sin(a / 2), 0, 0, math.cos(a / 2)],
  ]);
  return FacetClip(
    name: 'moves',
    times: Float32List.fromList([0, 0.3, 0.6]),
    rotations: {
      for (final j in facetJoints)
        j: switch (j) {
          'upperLegL' => turn(const [0, -0.6, -1.3]),
          'upperLegR' => turn(const [0, 0.4, -1.3]),
          'lowerLegL' || 'lowerLegR' => turn(const [0, 0.5, 1.3]),
          _ => turn(const [0, 0, 0]),
        },
    },
    hips: Float32List.fromList([
      for (var k = 0; k < 3; k++) ...[0, spec.hipsY, 0],
    ]),
  );
}

void main() {
  final skirts = [
    for (final p in lowParts)
      if (p.slot == PartSlot.bottom)
        if ((p.cut as LowBottomCut).skirt case final s? when !s.long) p.id,
  ];
  for (final sex in RealisticSex.values) {
    RealisticDesign wear(String top, String skirt) => RealisticDesign(
      sex: sex,
      outfit: ROutfit.of(sex),
      clothes: {'top': top, 'bottom': skirt},
    );

    test('${sex.label}: a skirt keeps its outline under a loose top', () {
      // Every skirt under two loose tops, and one skirt under every top.
      final pairs = {
        for (final s in skirts)
          for (final t in const ['low_work_shirt_long', 'low_shirt_kurta'])
            (t, s),
        for (final p in lowParts)
          if (p.slot == PartSlot.top) (p.id, 'low_skirt_mini_tight'),
      };
      final short = <String, LowSkirtBody>{};
      var loose = 0;
      for (final (t, s) in pairs) {
        final body = RealisticBody.build(wear(t, s)), low = body.ps2!;
        if (!low.overHips) continue;
        loose++;
        final a = (short[s] ??= RealisticBody.build(wear('none', s)).skirt!);
        final b = body.skirt!, was = a.mesh, now = b.mesh;
        expect(now.count, was.count, reason: '$s, $t');
        // Nothing of it is anywhere else than it was, but for its edge.
        final used = now.idx.toSet();
        var edge = -9.0, moved = 0;
        for (final v in used) {
          final same = [
            for (var i = v * 3; i < v * 3 + 3; i++)
              (now.pos[i] - was.pos[i]).abs() < 1e-9,
          ].every((x) => x);
          if (same) continue;
          moved++;
          edge = math.max(edge, now.pos[v * 3 + 1]);
          expect(now.pos[v * 3 + 1], lessThan(was.pos[v * 3 + 1] + 1e-9));
          // (In behind the top's hem, all round.)
          final x = now.pos[v * 3], z = now.pos[v * 3 + 2];
          final trunk = low.sheets.firstWhere((s) => s.name == 'trunk');
          // (Or of the shirt's tail under it.)
          final tail = low.top.shape?.tail ?? false;
          final lowest = tail ? 'low' : 'hem';
          final hem = [
            for (var c = 0; c < trunk.cols; c++)
              low.corners[trunk.at(low.marks[lowest]!, c)].at,
          ];
          var inside = false;
          for (var c = 0; c < hem.length; c++) {
            final p = hem[c], q = hem[(c + 1) % hem.length];
            if ((p.$3 > z) == (q.$3 > z)) continue;
            if (x < p.$1 + (q.$1 - p.$1) * (z - p.$3) / (q.$3 - p.$3)) {
              inside = !inside;
            }
          }
          expect(inside, isTrue, reason: '$s, $t: its edge at $x, $z');
        }
        if (moved == 0) continue;
        for (final v in used) {
          expect(now.pos[v * 3 + 1], lessThan(edge + 1e-6), reason: '$s, $t');
        }
      }
      expect(loose, greaterThan(skirts.length));
    }, timeout: const Timeout(Duration(minutes: 10)));

    test('${sex.label}: so it does in the file, in the moves too', () {
      for (final s in const [
        'low_skirt_mini_dots',
        'low_skirt_tartan_zip',
        'low_skirt_pinstripe',
      ]) {
        final [short, loose] = [
          for (final t in const ['none', 'low_work_shirt_long'])
            () {
              final d = wear(t, s);
              return _skirt(
                exportRealisticBody(
                  d,
                  faces: false,
                  picture: 64,
                  clips: [_moves(d.spec)],
                ).glb,
                s,
              );
            }(),
        ];
        expect(loose.idx, isNotEmpty);
        expect(loose.idx.length, lessThan(short.idx.length));
        expect(loose.pos.length, short.pos.length);
        final top = [for (final v in loose.idx) loose.pos[v * 3 + 1]]
            .reduce(math.max);
        for (final v in loose.idx.toSet()) {
          if (loose.pos[v * 3 + 1] > top - 1e-6) continue;
          for (var i = v * 3; i < v * 3 + 3; i++) {
            expect(loose.pos[i], closeTo(short.pos[i], 1e-6), reason: s);
          }
        }
        expect(loose.keys, isNotEmpty);
        expect(loose.keys.length, short.keys.length);
        for (final (i, k) in loose.keys.indexed) {
          for (final (n, x) in k.indexed) {
            expect(x, closeTo(short.keys[i][n], 1e-5), reason: '$s, key $i');
          }
        }
      }
    });
  }
}
