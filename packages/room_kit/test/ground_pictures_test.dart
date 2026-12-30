// The ground's own pictures: no room wasted in them, and a lamp's pool
// on one costs the file the pool's part of the picture, not all of it.
// Checked in the file, against the ground's plain picture.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbUshorts;

/// A field with a wood's edge the whole way down one side of it, a patch
/// of leaves about its lamp.
RoomDesign _field() {
  var d = RoomDesign(
    name: 'field',
    width: 120,
    depth: 120,
    floor: 'phGrass',
    outdoor: true,
    style: RoomStyle.realistic,
  );
  var t = RoomTerrain.flat(d);
  RoomTerrain paint(double x, double z, double r, String g) =>
      t.brush(TerrainTool.paint, x, z, r, 9, ground: g, base: d.floor) ?? t;
  for (var z = 0.0; z <= 60; z += 1.5) {
    t = paint(6, z, 3, 'phLitter');
  }
  for (var k = 0; k < 5; k++) {
    t = paint(38.0 + k, 30.5, 1.2, 'phDirt');
  }
  d = d.copyWith(terrain: () => t);
  return withTimeOfDay(
    placeObject(d, 'inYardLight', 80, 60, 0).$1!,
    DayTime.night,
  );
}

void main() {
  final d = _field();

  test('a long border does not leave its picture empty', () {
    final m = buildRoomModel(d);
    final [size] = [
      for (final e in m.textures.entries)
        if (e.key.startsWith('terrain:')) e.value.$1.size,
    ];
    // (60 m of wood's edge in one strip: 1984 texels a side.)
    expect(size, lessThan(1300));
  });

  test('a lamp\'s pool: its own part of the picture, texel for texel', () {
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    final bin = glbBin(glb);
    final nodes = (j['nodes']! as List).cast<Map>();
    final views = (j['bufferViews']! as List).cast<Map>();
    final lists = (j['accessors']! as List).cast<Map>();
    final materials = (j['materials']! as List).cast<Map>();
    int at(Map view) => (view['byteOffset'] ?? 0) as int;
    img.Image picture(int material) {
      final t =
          ((materials[material]['pbrMetallicRoughness']
                      as Map)['baseColorTexture']
                  as Map)['index']
              as int;
      final source = ((j['textures']! as List)[t] as Map)['source'] as int;
      final v =
          views[((j['images']! as List)[source] as Map)['bufferView'] as int];
      return img.decodePng(
        Uint8List.sublistView(bin, at(v), at(v) + (v['byteLength'] as int)),
      )!;
    }

    (List<int>, List<double>, int) mesh(Map node) {
      final p =
          (((j['meshes']! as List)[node['mesh'] as int] as Map)['primitives']
                      as List)
                  .single
              as Map;
      final uv = lists[(p['attributes'] as Map)['TEXCOORD_0'] as int];
      final o = at(views[uv['bufferView'] as int]);
      return (
        glbUshorts(j, bin, p['indices'] as int),
        [
          for (var i = 0; i < (uv['count'] as int) * 2; i++)
            bin.getFloat32(o + i * 4, Endian.little),
        ],
        p['material'] as int,
      );
    }

    final lit = nodes.where(
      (n) => '${(n['extras'] as Map?)?['material']}'.startsWith('terrain:'),
    );
    expect(lit, isNotEmpty);
    for (final n in lit) {
      final x = n['extras'] as Map;
      final whole = nodes.firstWhere((o) => o['name'] == x['litOf']);
      final gain = x['gain'] as num;
      final (ix, uv, material) = mesh(n);
      final (_, uvWhole, plain) = mesh(whole);
      expect(materials[material]['name'], x['material']);
      final a = picture(plain), b = picture(material);
      expect(b.width, lessThan(a.width));
      expect(b.width % 64, 0);
      for (var t = 0; t < ix.length; t += 3) {
        for (final (p, q, r) in const [
          (0.34, 0.33, 0.33),
          (0.7, 0.2, 0.1),
          (0.1, 0.15, 0.75),
        ]) {
          img.Pixel of(img.Image im, List<double> l) {
            double c(int k) =>
                l[ix[t] * 2 + k] * p +
                l[ix[t + 1] * 2 + k] * q +
                l[ix[t + 2] * 2 + k] * r;
            return im.getPixel(
              (c(0) * im.width + 0.01).floor(),
              (c(1) * im.height + 0.01).floor(),
            );
          }

          final one = of(a, uvWhole), two = of(b, uv);
          expect(two.r, closeTo((one.r * gain).clamp(0, 255), 1));
          expect(two.g, closeTo((one.g * gain).clamp(0, 255), 1));
          expect(two.b, closeTo((one.b * gain).clamp(0, 255), 1));
        }
      }
    }
  });
}
