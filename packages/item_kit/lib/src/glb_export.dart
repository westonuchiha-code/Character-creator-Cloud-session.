/// An item as a binary glTF 2.0 file (.glb): one node a piece (floaties
/// each their own, at rest), empty nodes for the hold and spout points,
/// one texture page, the baked light in COLOR_0, unlit; see-through
/// pieces (glass, liquid, smoke) blended with their own alpha; the game
/// data in the file's extras and as a sidecar (`<name>.item.json`).
/// (apps/character_creator/EXPORTS.md, "Items: potions" and "Items: keys,
/// coins, gems".)
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show argbToPng;
import 'package:engine3d/engine3d.dart' show Vector3, renderLookJson;

import 'item_json.dart';
import 'model.dart';

const _float = 5126, _ushort = 5123, _uint = 5125;
const _arrayBuffer = 34962, _elementBuffer = 34963;

/// The sRGB shade written decoded (glTF vertex colours are linear), 16
/// bits a channel (`UNSIGNED_SHORT`, normalized): 8 bits of linear lose
/// dark colours in steps.
final _linear = Uint16List.fromList([
  for (var v = 0; v < 256; v++)
    (65535 *
            (v / 255 <= 0.04045
                ? v / 255 / 12.92
                : math.pow((v / 255 + 0.055) / 1.055, 2.4)))
        .round(),
]);

double _round(double v) => (v * 10000).round() / 10000;
List<double> _v3(Vector3 v) => [_round(v.x), _round(v.y), _round(v.z)];

/// How see-through [m]'s pieces of [surf] are in a file (1: solid): its
/// own .glb's, and a room's that it stands in.
double itemAlpha(ItemModel m, Surf surf) => switch (surf) {
  Surf.solid => 1,
  // (Frosted: by the cold, or the plastic itself.)
  Surf.body =>
    m.clearBody == null
        ? 1
        : (m.frosted || m.design.part('material') == 'frosted' ? 0.7 : 0.35),
  Surf.liquid => switch (m.clarity) {
    'clear' => 0.45,
    'translucent' => 0.62,
    'cloudy' => 0.88,
    _ => 1,
  },
  Surf.smoke => 0.4,
  Surf.gem => 0.35,
};

/// How the stage draws [m]'s see-through pieces of [surf] (engine3d's
/// Clear), as their material's `extras.clear` says it (null: solid in a
/// file).
Map<String, Object?>? itemClearJson(ItemModel m, Surf surf) {
  final look = itemAlpha(m, surf) < 1 ? itemClear(m, surf) : null;
  return look == null
      ? null
      : {
          'tint': look.tint,
          'cover': look.cover,
          'edge': look.edge,
          'shine': look.shine,
          if (look.glow) 'glow': true,
        };
}

/// [m] as a .glb (pure: run it with `runInBackground`).
Uint8List exportItemGlb(ItemModel m) {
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

  // Materials by how a piece is drawn.
  final alphaOf = {for (final s in Surf.values) s: itemAlpha(m, s)};
  final cutout = m.seeThrough;
  final materials = [
    for (final s in Surf.values)
      {
        'name': 'item ${s.name}',
        'pbrMetallicRoughness': {
          'baseColorTexture': {'index': 0},
          'baseColorFactor': [1, 1, 1, alphaOf[s]],
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
        if (alphaOf[s]! < 1)
          'alphaMode': 'BLEND'
        else if (cutout) ...{
          'alphaMode': 'MASK',
          'alphaCutoff': 0.5,
        },
        'doubleSided': s == Surf.smoke,
        if (m.pieces.any((p) => p.surf == s))
          if (itemClearJson(m, s) case final look?) 'extras': {'clear': look},
      },
  ];

  final nodes = <Map<String, Object?>>[];
  final meshes = <Map<String, Object?>>[];
  final meshOf = <Object, int>{};
  var triangles = 0, vertices = 0;
  for (final p in m.pieces) {
    final mesh = p.mesh;
    final n = mesh.vertexCount;
    if (n == 0 || mesh.indices.isEmpty) continue;
    triangles += mesh.triangleCount;
    final key = (mesh, p.surf);
    var mi = meshOf[key];
    if (mi == null) {
      vertices += n;
      final b = mesh.bounds;
      final colours = Uint16List(n * 4);
      final cols = mesh.colors;
      for (var i = 0; i < n; i++) {
        final c = cols == null ? 0xFFFFFFFF : cols[i];
        colours[i * 4] = _linear[(c >> 16) & 0xFF];
        colours[i * 4 + 1] = _linear[(c >> 8) & 0xFF];
        colours[i * 4 + 2] = _linear[c & 0xFF];
        colours[i * 4 + 3] = 0xFFFF;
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
                view(bytesOf(mesh.positions), target: _arrayBuffer),
                _float,
                n,
                'VEC3',
                min: [for (final v in Float32List.fromList(b.sublist(0, 3))) v],
                max: [for (final v in Float32List.fromList(b.sublist(3, 6))) v],
              ),
              'NORMAL': accessor(
                view(bytesOf(mesh.normals), target: _arrayBuffer),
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
                view(bytesOf(colours), target: _arrayBuffer),
                _ushort,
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
            'material': p.surf.index,
          },
        ],
      });
      mi = meshOf[key] = meshes.length - 1;
    }
    final moving = p.motion != Motion.none && p.motion != Motion.smoke;
    final pos = moving
        ? m.placing.apply(p.position)
        : p.motion == Motion.smoke
        ? m.placing.offset
        : p.position;
    final q = m.placing.rotation;
    nodes.add({
      'name': p.name,
      'mesh': mi,
      'translation': _v3(pos),
      if (p.motion == Motion.smoke && m.placing.turn != 0)
        'rotation': [_round(q.x), _round(q.y), _round(q.z), _round(q.w)]
      else if (p.rotation case final r?)
        'rotation': [_round(r.x), _round(r.y), _round(r.z), _round(r.w)],
      'extras': ?itemNodeExtras(p),
    });
  }
  final i = m.info;
  nodes.add({
    'name': 'grip',
    'translation': _v3(i.hold),
    'extras': {'attach': 'hand', 'radius': _round(i.holdRadius)},
  });
  if (i.family == 'potion') {
    nodes.add({
      'name': 'spout',
      'translation': _v3(i.spout),
      'extras': {'attach': 'mouth'},
    });
  }
  if (i.inMouth?.rotation case final q?) {
    // (Turned so that, laid on a character's `mouth` node, the item is as
    // `inMouth` says.)
    nodes.add({
      'name': 'bite',
      'translation': _v3(i.bite!.$1),
      'rotation': [
        for (final v in [-q.x, -q.y, -q.z, q.w]) _round(v),
      ],
      'extras': {'attach': 'mouth'},
    });
  }
  for (final e in i.points.entries) {
    // (A haft's `grip` point is the hand's hold: the node above.)
    if (e.key == 'grip') continue;
    nodes.add({
      'name': e.key,
      'translation': _v3(e.value),
      'extras': {'attach': e.key},
    });
  }

  final image = view(argbToPng(straightPage(m), m.pageSize, m.pageSize));
  final nearest = m.nearest;

  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps item_kit (item glTF export)',
    },
    'extras': {
      'item': m.design.name,
      'kind': 'item',
      if (m.realistic) 'style': 'realistic',
      'look': m.look.name,
      'triangles': triangles,
      'vertices': vertices,
      'textureSize': m.pageSize,
      'textureSizes': {
        'item': [m.pageSize, m.pageSize],
      },
      'textureFilter': nearest ? 'nearest' : 'linear',
      'render': renderLookJson(nearest: nearest),
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      ...itemGameJson(m),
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
      {
        'name': m.design.name,
        'children': [for (var k = 0; k < nodes.length; k++) k],
      },
    ],
    'meshes': meshes,
    'materials': materials,
    'textures': [
      {'sampler': 0, 'source': 0, 'name': 'item'},
    ],
    'images': [
      {'name': 'item', 'mimeType': 'image/png', 'bufferView': image},
    ],
    'samplers': [
      {
        'magFilter': nearest ? 9728 : 9729,
        'minFilter': nearest ? 9728 : 9987,
        'wrapS': 33071,
        'wrapT': 33071,
      },
    ],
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
  bd.setUint32(0, 0x46546C67, Endian.little);
  bd.setUint32(4, 2, Endian.little);
  bd.setUint32(8, total, Endian.little);
  bd.setUint32(12, jsonLen, Endian.little);
  bd.setUint32(16, 0x4E4F534A, Endian.little);
  out.setRange(20, 20 + text.length, text);
  for (var k = 0; k < jsonPad; k++) {
    out[20 + text.length + k] = 0x20;
  }
  final o = 20 + jsonLen;
  bd.setUint32(o, binLen, Endian.little);
  bd.setUint32(o + 4, 0x004E4942, Endian.little);
  out.setRange(o + 8, o + 8 + bin.length, bin);
  return out;
}

/// A piece node's `extras`: the motion block ([floatieMotionJson]) and
/// `carrier`, in ONE map (two `extras` keys in one literal keep only the
/// last).
Map<String, Object?>? itemNodeExtras(ItemPiece p) {
  final x = <String, Object?>{
    if (p.motion != Motion.none) 'motion': p.motion.name,
    if (p.motion != Motion.none) 'motionData': floatieMotionJson(p),
    if (p.motion == Motion.smoke) 'spinAxis': 'Y (local)',
    if (p.carrier) 'carrier': true,
  };
  return x.isEmpty ? null : x;
}

/// [m]'s page as a file wants it: straight (not premultiplied) ARGB.
Uint32List straightPage(ItemModel m) {
  final page = Uint32List(m.page.length);
  for (var k = 0; k < page.length; k++) {
    final c = m.page[k], a = c >>> 24;
    if (a == 0) continue;
    if (a == 255) {
      page[k] = c;
      continue;
    }
    int un(int v) => math.min(255, (v * 255 / a).round());
    page[k] =
        (a << 24) |
        (un((c >> 16) & 0xFF) << 16) |
        (un((c >> 8) & 0xFF) << 8) |
        un(c & 0xFF);
  }
  return page;
}
