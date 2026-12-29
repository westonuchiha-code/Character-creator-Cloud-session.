// The shadow in a car's .glb (EXPORTS.md, Shadows under what moves), read
// back from the file on every body, as it starts and with as much fitted
// as it takes: hidden, by itself under the file's top
// node, flat, shaped to that car's own
// outline from above, dark under it and gone round it, in the rooms'
// picture and material. (That nothing else in a file changes:
// character_kit's test/ground_shadow_test.dart.)
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart'
    show argbToPng, glbJson, glbMeshBox, shadowPicture, shadowSize;
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

class _Read {
  _Read(this.glb) : json = glbJson(glb)!;
  final Uint8List glb;
  final Map<String, Object?> json;
  List<Map> list(String k) => (json[k] as List).cast<Map>();
  Uint8List view(int i) {
    final d = ByteData.sublistView(glb);
    final bin = 28 + d.getUint32(12, Endian.little);
    final v = list('bufferViews')[i];
    final at = bin + (v['byteOffset'] as int? ?? 0);
    return Uint8List.sublistView(glb, at, at + (v['byteLength'] as int));
  }

  List<double> floats(int accessor) {
    final a = list('accessors')[accessor];
    final d = ByteData.sublistView(view(a['bufferView'] as int));
    return [
      for (var i = 0; i < d.lengthInBytes; i += 4)
        d.getFloat32(i, Endian.little),
    ];
  }

  List<int> shorts(int accessor) {
    final a = list('accessors')[accessor];
    final d = ByteData.sublistView(view(a['bufferView'] as int));
    return [
      for (
        var i = 0;
        i < (a['count'] as int) * (a['type'] == 'VEC2' ? 4 : 2);
        i += 2
      )
        d.getUint16(i, Endian.little),
    ];
  }

  Map get node =>
      list('nodes')
          .singleWhere((n) => (n['extras'] as Map?)?['shadow'] == true);

  /// How far out in the picture the shadow is at ([x], [z]) (null: none
  /// there): 0 the middle, 0.92 and more nothing left of it.
  double? at(double x, double z) {
    final p =
        (list('meshes')[node['mesh'] as int]['primitives'] as List).single
            as Map;
    final a = p['attributes'] as Map;
    final pos = floats(a['POSITION'] as int);
    final uv = [for (final t in shorts(a['TEXCOORD_0'] as int)) t / 65535];
    final idx = shorts(p['indices'] as int);
    for (var t = 0; t < idx.length; t += 3) {
      final [i, j, k] = idx.sublist(t, t + 3);
      double c(int m, int n, double x, double z) =>
          (pos[n * 3] - pos[m * 3]) * (z - pos[m * 3 + 2]) -
          (pos[n * 3 + 2] - pos[m * 3 + 2]) * (x - pos[m * 3]);
      final area = c(i, j, pos[k * 3], pos[k * 3 + 2]);
      final wk = c(i, j, x, z) / area;
      final wi = c(j, k, x, z) / area;
      final wj = 1 - wk - wi;
      if (wi < -1e-6 || wj < -1e-6 || wk < -1e-6) continue;
      return (uv[i * 2] * wi + uv[j * 2] * wj + uv[k * 2] * wk - 0.5) * 2;
    }
    return null;
  }
}

void main() {
  for (final b in carBodies) {
    for (final d in [plainCar(b.id), kittedCar(b.id)]) {
      test('${d.name}: its own shadow, hidden under it', () {
        final m = buildCarModel(d);
        final r = _Read(exportCarGlb(m));
        final node = r.node, e = node['extras'] as Map;
        expect(node['name'], '${d.name}_shadow');
        expect((node['extensions'] as Map)['KHR_node_visibility'], {
          'visible': false,
        });
        expect(r.json['extensionsUsed'], contains('KHR_node_visibility'));
        expect(e['of'], d.name);
        expect(e['kinds'], ['contact']);
        expect(node['translation'], [0, e['lift'], 0]);
        // Straight under the file's top node: not in the body's.
        final root = (r.list('scenes').single['nodes'] as List).single as int;
        expect(
          [
            for (final i in r.list('nodes')[root]['children'] as List)
              r.list('nodes')[i as int]['name'],
          ].last,
          '${d.name}_shadow',
        );
        expect(r.list('nodes').last['name'], d.name);

        final p =
            (r.list('meshes')[node['mesh'] as int]['primitives'] as List).single
                as Map;
        final a = p['attributes'] as Map;
        final pos = r.floats(a['POSITION'] as int);
        for (var i = 1; i < pos.length; i += 3) {
          expect(pos[i], 0);
        }
        // Every face looks up.
        final idx = r.shorts(p['indices'] as int);
        expect(idx.length ~/ 3, lessThan(1000));
        for (var t = 0; t < idx.length; t += 3) {
          double x(int k) => pos[idx[t + k] * 3];
          double z(int k) => pos[idx[t + k] * 3 + 2];
          expect(
            (z(1) - z(0)) * (x(2) - x(0)) - (x(1) - x(0)) * (z(2) - z(0)),
            greaterThan(0),
          );
        }
        // The rooms' picture and material.
        final mat = r.list('materials')[p['material'] as int];
        expect(mat['name'], 'shade:sh_shadow');
        expect(mat['alphaMode'], 'BLEND');
        expect((mat['extras'] as Map)['blend'], 'multiply');
        final tex =
            ((mat['pbrMetallicRoughness'] as Map)['baseColorTexture']
                    as Map)['index']
                as int;
        final img = r.list('images')[r.list('textures')[tex]['source'] as int];
        expect(
          r.view(img['bufferView'] as int),
          argbToPng(
            shadowPicture(),
            shadowSize,
            shadowSize * 2,
            smallest: true,
          ),
        );

        // Its shape: dark all under the body, gone a metre and a half
        // round it, and as wide and long as that car is.
        final box = glbMeshBox(r.glb, skip: (e) => e['visible'] == false);
        final (hx, hz) = (m.body.width / 2, m.body.length / 2);
        for (final (x, z) in [
          (0.0, 0.0),
          (0.0, hz * 0.8),
          (0.0, -hz * 0.8),
          (hx * 0.8, 0.0),
          (-hx * 0.8, 0.0),
        ]) {
          expect(r.at(x, z), lessThan(0.5), reason: '$x $z');
        }
        final size = (e['size'] as List).cast<num>();
        final reach = 2 * 1.7;
        expect(size[0], greaterThan(m.body.width));
        expect(size[0], lessThan(box.max[0] - box.min[0] + reach));
        expect(size[1], greaterThan(m.body.length));
        expect(size[1], lessThan(box.max[2] - box.min[2] + reach));
        final leaving = e['leaving'] as Map;
        expect(leaving['gone'], greaterThan(2));
        expect(leaving['spread'], greaterThan(1));
      });
    }
  }

  test('in a file with the feelings in it too: no clip moves it', () {
    final m = buildCarModel(plainCar('hotHatch'));
    final r = _Read(withCarActs(exportCarGlb(m), m));
    final nodes = r.list('nodes');
    final at = nodes.indexOf(r.node);
    final root = (r.list('scenes').single['nodes'] as List).single as int;
    expect(nodes[root]['children'], contains(at));
    for (final a in r.list('animations')) {
      for (final c in (a['channels'] as List).cast<Map>()) {
        expect((c['target'] as Map)['node'], isNot(anyOf(at, root)));
      }
    }
  });

  test('what sticks out changes it; the car says nothing of it', () {
    // (The Kei Truck: its bed is empty as it starts.)
    final plain = _Read(exportCarGlb(buildCarModel(plainCar('keiTruck'))));
    final kitted = _Read(exportCarGlb(buildCarModel(kittedCar('keiTruck'))));
    final a = (plain.node['extras'] as Map)['size'] as List;
    final b = (kitted.node['extras'] as Map)['size'] as List;
    expect(
      math.max(
        ((a[0] as num) - (b[0] as num)).abs(),
        ((a[1] as num) - (b[1] as num)).abs(),
      ),
      greaterThan(0.05),
    );
    // Counted in nothing the car says of itself (its picture is only
    // listed with the file's others).
    final e = {...plain.json['extras'] as Map};
    expect((e.remove('textureSizes') as Map)['tex:sh_shadow'], [64, 128]);
    expect(jsonEncode(e), isNot(contains('_shadow')));
  });
}
