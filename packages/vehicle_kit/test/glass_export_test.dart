// The vehicle .glb: the body solid, only the glass see-through. Every
// preset and every chassis with every body is exported, read back from
// the file's own bytes, and checked triangle by triangle.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show groundShadowMaterial;
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

class _Glb {
  _Glb(Uint8List bytes) {
    final b = ByteData.sublistView(bytes);
    expect(b.getUint32(0, Endian.little), 0x46546C67);
    final len = b.getUint32(12, Endian.little);
    json = jsonDecode(
      utf8.decode(bytes.sublist(20, 20 + len)).trim(),
    ) as Map<String, Object?>;
    final o = 20 + len;
    bin = ByteData.sublistView(
      bytes,
      o + 8,
      o + 8 + b.getUint32(o, Endian.little),
    );
  }
  late final Map<String, Object?> json;
  late final ByteData bin;

  /// (Without the shadow it stands in: the last mesh, texture and material,
  /// no part of the vehicle.)
  List<Map> list(String k) => [
    for (final e in (json[k]! as List).cast<Map>())
      if (e['name'] != groundShadowMaterial &&
          !(k == 'meshes' && '${e['name']}'.endsWith('_shadow')))
        e,
  ];

  /// Accessor [i]'s numbers (scalars, or each component in turn).
  List<num> read(int i) {
    final a = list('accessors')[i];
    final v = list('bufferViews')[a['bufferView'] as int];
    final at = v['byteOffset'] as int;
    final count = a['count'] as int;
    final per = switch (a['type']) {
      'SCALAR' => 1,
      'VEC2' => 2,
      'VEC3' => 3,
      _ => 4,
    };
    return [
      for (var k = 0; k < count * per; k++)
        switch (a['componentType']) {
          5126 => bin.getFloat32(at + k * 4, Endian.little),
          5125 => bin.getUint32(at + k * 4, Endian.little),
          _ => bin.getUint16(at + k * 2, Endian.little),
        },
    ];
  }
}

/// Checks [m]'s .glb; returns how many glass triangles it has.
int _check(VehicleModel m, String where) {
  final g = _Glb(exportVehicleGlb(m));
  final materials = g.list('materials');
  final body = materials.first;
  expect(body['name'], 'vehicle', reason: where);
  expect(body['alphaMode'] ?? 'OPAQUE', 'OPAQUE', reason: '$where: solid');
  final blended = {
    for (final (i, mt) in materials.indexed)
      if (mt['alphaMode'] == 'BLEND') i,
  };
  expect(blended.length, lessThanOrEqualTo(1), reason: where);
  for (final i in blended) {
    expect(materials[i]['name'], 'glass', reason: where);
  }

  final pieces = {for (final p in m.pieces) p.name: p};
  var glass = 0, vertices = 0;
  for (final mesh in g.list('meshes')) {
    final piece = pieces[mesh['name']]!;
    final src = piece.mesh;
    final prims = [for (final p in mesh['primitives'] as List) p as Map];
    // One set of vertices under every primitive, as built.
    final attrs = {for (final p in prims) jsonEncode(p['attributes'])};
    expect(attrs, hasLength(1), reason: '$where ${piece.name}');
    final pos = (prims.first['attributes'] as Map)['POSITION'] as int;
    expect(g.list('accessors')[pos]['count'], src.vertexCount);
    vertices += src.vertexCount;
    // Every triangle once, as built (only split between materials).
    final tris = <String>[];
    for (final p in prims) {
      final ids = g.read(p['indices'] as int);
      final see = blended.contains(p['material']);
      for (var t = 0; t + 2 < ids.length; t += 3) {
        tris.add('${ids[t]},${ids[t + 1]},${ids[t + 2]}');
        // Only glass is blended, and all the glass is: the 'glass'
        // piece (windscreens, windows, domes) and nothing else.
        expect(
          see,
          piece.name == 'glass',
          reason: '$where: ${piece.name} triangle in material ${p['material']}',
        );
        // (Its texel is see-through on the page.)
        final uv = g.read((p['attributes'] as Map)['TEXCOORD_0'] as int);
        var u = 0.0, v = 0.0;
        for (final k in [ids[t], ids[t + 1], ids[t + 2]]) {
          u += uv[k.toInt() * 2];
          v += uv[k.toInt() * 2 + 1];
        }
        final s = m.pageSize;
        final x = (u / 3 * s).floor().clamp(0, s - 1);
        final y = (v / 3 * s).floor().clamp(0, s - 1);
        expect(m.page[y * s + x] >>> 24 < 255, see, reason: where);
        if (see) glass++;
      }
    }
    final built = [
      for (var t = 0; t < src.triangleCount; t++)
        '${src.indices[t * 3]},${src.indices[t * 3 + 1]},'
            '${src.indices[t * 3 + 2]}',
    ];
    expect(tris..sort(), built..sort(), reason: '$where ${piece.name}');
  }
  expect((g.json['extras']! as Map)['vertices'], vertices);
  expect((g.json['extras']! as Map)['triangles'], m.triangleCount);
  // A blended material only when there is glass.
  expect(blended.isNotEmpty, glass > 0, reason: where);
  return glass;
}

void main() {
  test('every preset: the body solid, only the glass blended', () {
    var withGlass = 0;
    for (final d in vehiclePresets) {
      if (_check(buildVehicleModel(d), d.name) > 0) withGlass++;
    }
    expect(withGlass, greaterThan(0));
  });

  test('every chassis with every body: the body solid, only glass blended', () {
    for (final c in chassisIds) {
      for (final b in bodyIds) {
        for (final screen in ['none', 'tall']) {
          final d = VehicleKit.repair(
            VehicleDesign(parts: {'chassis': c, 'body': b, 'screen': screen}),
          );
          _check(buildVehicleModel(d), '$c+$b+$screen');
        }
      }
    }
  });

  test('glass and no glass', () {
    final open = VehicleKit.repair(
      VehicleDesign(
        parts: {'chassis': 'kart', 'body': 'kart', 'screen': 'none'},
      ),
    );
    final bare = buildVehicleModel(open);
    expect(bare.pieces.where((p) => p.name == 'glass'), isEmpty);
    expect(_check(bare, 'no glass'), 0);
    final g = _Glb(exportVehicleGlb(bare));
    expect(g.list('materials'), hasLength(1));
    expect(
      g.list('materials').where((m) => m['alphaMode'] == 'BLEND'),
      isEmpty,
    );

    final shut = buildVehicleModel(
      VehicleKit.repair(
        VehicleDesign(parts: {'chassis': 'car', 'body': 'van'}),
      ),
    );
    expect(_check(shut, 'van'), greaterThan(0));
    final screened = buildVehicleModel(
      VehicleKit.repair(
        VehicleDesign(
          parts: {'chassis': 'kart', 'body': 'kart', 'screen': 'tall'},
        ),
      ),
    );
    expect(_check(screened, 'windscreen'), greaterThan(0));
    final j = _Glb(exportVehicleGlb(shut)).list('materials');
    expect(j, hasLength(2));
    expect(j[1]['alphaMode'], 'BLEND');
    expect((j[1]['pbrMetallicRoughness'] as Map)['baseColorTexture'], {
      'index': 0,
    });
  });
}
