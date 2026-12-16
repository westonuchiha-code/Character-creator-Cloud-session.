/// A car as a binary glTF 2.0 file (.glb), as the Car Creator shows it
/// with everything shut and the lights off: one node a piece; each part
/// that opens (doors, bonnet, hatch) its own node at its hinge with its
/// pieces under it; wheels at their hubs. Two texture pages (the body's,
/// the interior's), see-through glass, lenses and clear plastic tinted
/// and blended, the baked light in COLOR_0, unlit. The engine bay (drawn
/// only while it is open) and an underglow's light on the ground (drawn
/// only while it is on) are left out. Opens in Blender, three.js and
/// Godot; engine3d's loader reads it back.
/// (apps/character_creator/EXPORTS.md, "Cars".) The car is built nose
/// +X; the file has it nose +Z, like every export (EXPORTS.md, "Forward").
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show ExportBox, FacetLook, argbToPng, turnNoseXToZ, turnNoseXToZList;
import 'package:engine3d/engine3d.dart' show Vector3;

import 'model.dart';

const _float = 5126, _ubyte = 5121, _ushort = 5123, _uint = 5125;
const _arrayBuffer = 34962, _elementBuffer = 34963;

/// (As the characters' export: the sRGB shade is written decoded, so a
/// linear-light renderer ends up with the engine's picture.)
final _linear = Uint8List.fromList([
  for (var v = 0; v < 256; v++)
    (255 *
            (v / 255 <= 0.04045
                ? v / 255 / 12.92
                : math.pow((v / 255 + 0.055) / 1.055, 2.4)))
        .round(),
]);

double _round(double v) => (v * 10000).round() / 10000;
List<double> _v3(Vector3 v) => [
  for (final c in turnNoseXToZ(v.x, v.y, v.z)) _round(c),
];

/// Whether [p] is in the file: what is drawn with everything shut and
/// the lights off.
bool carExports(CarPiece p) => !p.bay && !p.ground;

/// The triangles [m]'s .glb holds: what the creator draws with
/// everything shut and the lights off.
int carExportTriangles(CarModel m) =>
    m.pieces.fold(0, (n, p) => n + (carExports(p) ? p.mesh.triangleCount : 0));

/// [page] (premultiplied) as a straight-alpha PNG.
Uint8List _png(Uint32List page, int size) {
  final out = Uint32List(page.length);
  for (var i = 0; i < page.length; i++) {
    final c = page[i], a = c >>> 24;
    if (a == 0) continue;
    if (a == 255) {
      out[i] = c;
      continue;
    }
    int un(int v) => math.min(255, (v * 255 / a).round());
    out[i] =
        (a << 24) |
        (un((c >> 16) & 0xFF) << 16) |
        (un((c >> 8) & 0xFF) << 8) |
        un(c & 0xFF);
  }
  return argbToPng(out, size, size);
}

/// [m] as a .glb, its pages filtered as [look] draws them (pure: run it
/// with `runInBackground`).
Uint8List exportCarGlb(CarModel m, {FacetLook look = FacetLook.ps1}) {
  final data = BytesBuilder(copy: false);
  final views = <Map<String, Object?>>[];
  final accessors = <Map<String, Object?>>[];
  var length = 0;

  int view(Uint8List bytes, {int? target}) {
    final pad = (4 - length % 4) % 4;
    if (pad > 0) {
      data.add(Uint8List(pad));
      length += pad;
    }
    views.add({
      'buffer': 0,
      'byteOffset': length,
      'byteLength': bytes.length,
      'target': ?target,
    });
    data.add(bytes);
    length += bytes.length;
    return views.length - 1;
  }

  int accessor(
    int view,
    int type,
    int count,
    String shape, {
    List<double>? min,
    List<double>? max,
    bool normalized = false,
  }) {
    accessors.add({
      'bufferView': view,
      'componentType': type,
      'count': count,
      'type': shape,
      if (normalized) 'normalized': true,
      'min': ?min,
      'max': ?max,
    });
    return accessors.length - 1;
  }

  Uint8List bytesOf(TypedData d) => Uint8List.fromList(
    d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes),
  );

  // ---- textures and materials: the pages as the creator draws them.
  final nearest = look.nearest;
  final images = <Map<String, Object?>>[];
  final textures = <Map<String, Object?>>[];
  final materials = <Map<String, Object?>>[];
  final unlit = {'KHR_materials_unlit': <String, Object?>{}};

  // (Each page's size, by its name: the extras' `textureSizes`.)
  final sizes = <String, List<int>>{};
  int textured(String name, Uint32List page, int size) {
    sizes[name] = [size, size];
    images.add({
      'name': name,
      'mimeType': 'image/png',
      'bufferView': view(_png(page, size)),
    });
    textures.add({'sampler': 0, 'source': images.length - 1, 'name': name});
    // (Clear texels are holes, as on screen.)
    final cutout = page.any((c) => c >>> 24 < 255);
    materials.add({
      'name': name,
      'pbrMetallicRoughness': {
        'baseColorTexture': {'index': textures.length - 1},
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      if (cutout) ...{'alphaMode': 'MASK', 'alphaCutoff': 0.5},
      'extensions': unlit,
    });
    return materials.length - 1;
  }

  // (Glass, lenses and clear plastic: their tint, blended, untextured.)
  final clear = <String, int>{};
  int see(String kind, int tint) => clear['$kind:$tint'] ??= () {
    double ch(int s) => ((tint >> s) & 255) / 255;
    materials.add({
      'name': kind,
      'pbrMetallicRoughness': {
        'baseColorFactor': [
          _round(ch(16)),
          _round(ch(8)),
          _round(ch(0)),
          kind == 'plastic' ? 0.45 : 0.3,
        ],
        'metallicFactor': 0,
        'roughnessFactor': kind == 'plastic' ? 0.2 : 0.05,
      },
      'doubleSided': true,
      'alphaMode': 'BLEND',
      'extensions': unlit,
    });
    return materials.length - 1;
  }();

  final shown = [
    for (final p in m.pieces)
      if (carExports(p)) p,
  ];
  int? bodyMat, cabinMat, pictureMat;
  int materialOf(CarPiece p) {
    if (p.plastic) return see('plastic', p.tint ?? carLensTint);
    if (p.glass) {
      return p.tint == null
          ? see('glass', m.glassTint)
          : see(p.tint == carLensTint ? 'lens' : 'film', p.tint!);
    }
    if (p.picture && m.bayPicture != null) {
      return pictureMat ??= textured('bay', m.bayPicture!, m.bayPictureSize);
    }
    if ((p.cabin || p.engine) && m.cabinPage != null) {
      return cabinMat ??= textured('cabin', m.cabinPage!, m.cabinPageSize);
    }
    if (m.page != null) {
      return bodyMat ??= textured('car', m.page!, m.pageSize);
    }
    // (A grey box without a page: its colours alone.)
    return bodyMat ??= () {
      materials.add({
        'name': 'car',
        'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': 1},
        'extensions': unlit,
      });
      return materials.length - 1;
    }();
  }

  // ---- nodes: the parts that open, then a node a piece.
  final nodes = <Map<String, Object?>>[];
  final rootChildren = <int>[];
  final moverNode = <String, (int, CarMover)>{};
  for (final mv in m.movers) {
    nodes.add({
      'name': mv.id,
      'translation': _v3(mv.pivot),
      'children': <int>[],
      // How it opens: about 'axis' through the node by 'openAngle'
      // (radians), or slid by 'slide' (metres) when fully open.
      'extras': {
        'opens': true,
        if (mv.slide case final s?)
          'slide': _v3(s)
        else ...{
          'axis': _v3(mv.axis),
          'openAngle': _round(mv.angle),
        },
      },
    });
    moverNode[mv.id] = (nodes.length - 1, mv);
    rootChildren.add(nodes.length - 1);
  }

  final meshes = <Map<String, Object?>>[];
  final box = ExportBox();
  var triangles = 0, vertices = 0;
  for (final p in shown) {
    final mesh = p.mesh;
    final n = mesh.vertexCount;
    if (n == 0 || mesh.indices.isEmpty) continue;
    triangles += mesh.triangleCount;
    vertices += n;
    // Turned to the file's axes (nose +Z).
    final positions = turnNoseXToZList(mesh.positions);
    final normals = turnNoseXToZList(mesh.normals);
    final lo = [double.infinity, double.infinity, double.infinity];
    final hi = [-double.infinity, -double.infinity, -double.infinity];
    for (var i = 0; i + 2 < positions.length; i += 3) {
      for (var a = 0; a < 3; a++) {
        lo[a] = math.min(lo[a], positions[i + a]);
        hi[a] = math.max(hi[a], positions[i + a]);
      }
    }
    final at = turnNoseXToZ(p.position.x, p.position.y, p.position.z);
    box.addPositions(positions, Vector3(at[0], at[1], at[2]));
    final colours = Uint8List(n * 4);
    final cols = mesh.colors;
    for (var i = 0; i < n; i++) {
      final c = cols == null ? 0xFFFFFFFF : cols[i];
      colours[i * 4] = _linear[(c >> 16) & 0xFF];
      colours[i * 4 + 1] = _linear[(c >> 8) & 0xFF];
      colours[i * 4 + 2] = _linear[c & 0xFF];
      colours[i * 4 + 3] = 0xFF;
    }
    final big = n > 65535;
    final indices = big
        ? bytesOf(mesh.indices)
        : bytesOf(Uint16List.fromList(mesh.indices));
    meshes.add({
      'name': p.name,
      'primitives': [
        {
          'attributes': {
            'POSITION': accessor(
              view(bytesOf(positions), target: _arrayBuffer),
              _float,
              n,
              'VEC3',
              min: lo,
              max: hi,
            ),
            'NORMAL': accessor(
              view(bytesOf(normals), target: _arrayBuffer),
              _float,
              n,
              'VEC3',
            ),
            'TEXCOORD_0': accessor(
              view(bytesOf(mesh.uvs), target: _arrayBuffer),
              _float,
              n,
              'VEC2',
            ),
            'COLOR_0': accessor(
              view(colours, target: _arrayBuffer),
              _ubyte,
              n,
              'VEC4',
              normalized: true,
            ),
          },
          'indices': accessor(
            view(indices, target: _elementBuffer),
            big ? _uint : _ushort,
            mesh.indices.length,
            'SCALAR',
          ),
          'material': materialOf(p),
        },
      ],
    });
    final parent = moverNode[p.mover];
    nodes.add({
      'name': p.name,
      'mesh': meshes.length - 1,
      'translation': _v3(
        parent == null ? p.position : p.position - parent.$2.pivot,
      ),
      if (p.wheel)
        // (It rolls about its axle: the model's Z, the file's X.)
        'extras': {'wheel': true, 'axis': 'X', 'steer': p.kingpin != null}
      else if (p.kingpin != null)
        'extras': {'steer': true},
    });
    if (parent == null) {
      rootChildren.add(nodes.length - 1);
    } else {
      (nodes[parent.$1]['children'] as List<int>).add(nodes.length - 1);
    }
  }
  // (A part that opens with nothing of it shown: no children key.)
  for (final (i, _) in moverNode.values) {
    if ((nodes[i]['children'] as List).isEmpty) nodes[i].remove('children');
  }

  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps car_kit (car glTF export)',
    },
    'extras': {
      'car': m.design.name,
      'kind': 'car',
      'body': m.body.id,
      'look': look.name,
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'triangles': triangles,
      'vertices': vertices,
      // What the file's triangles really reach (EXPORTS.md, Size).
      ...box.toJson(),
      'textureSize': m.pageSize,
      'textureSizes': sizes,
      'textureFilter': nearest ? 'nearest' : 'linear',
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      'design': m.design.toJson(),
    },
    'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {
        'name': m.design.name,
        'nodes': [nodes.length],
      },
    ],
    'nodes': [
      ...nodes,
      {'name': m.design.name, 'children': rootChildren},
    ],
    'meshes': meshes,
    'materials': materials,
    if (textures.isNotEmpty) ...{
      'textures': textures,
      'images': images,
      'samplers': [
        {
          'magFilter': nearest ? 9728 : 9729,
          'minFilter': nearest ? 9728 : 9987,
          'wrapS': 33071,
          'wrapT': 33071,
        },
      ],
    },
    'accessors': accessors,
    'bufferViews': views,
    'buffers': [
      {'byteLength': length},
    ],
  };

  final text = utf8.encode(jsonEncode(json));
  final bin = data.toBytes();
  final jsonPad = (4 - text.length % 4) % 4;
  final binPad = (4 - bin.length % 4) % 4;
  final jsonLen = text.length + jsonPad, binLen = bin.length + binPad;
  final total = 12 + 8 + jsonLen + 8 + binLen;
  final out = Uint8List(total);
  final bd = ByteData.sublistView(out);
  bd.setUint32(0, 0x46546C67, Endian.little); // 'glTF'
  bd.setUint32(4, 2, Endian.little);
  bd.setUint32(8, total, Endian.little);
  bd.setUint32(12, jsonLen, Endian.little);
  bd.setUint32(16, 0x4E4F534A, Endian.little); // 'JSON'
  out.setRange(20, 20 + text.length, text);
  for (var i = 0; i < jsonPad; i++) {
    out[20 + text.length + i] = 0x20;
  }
  final o = 20 + jsonLen;
  bd.setUint32(o, binLen, Endian.little);
  bd.setUint32(o + 4, 0x004E4942, Endian.little); // 'BIN\0'
  out.setRange(o + 8, o + 8 + bin.length, bin);
  return out;
}
