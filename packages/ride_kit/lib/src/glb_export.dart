/// A ride as a binary glTF 2.0 file (.glb): one node a piece (wheels can
/// be turned about their own X), one texture page, the baked light in
/// COLOR_0, unlit. Opens in Blender and three.js; engine3d's loader reads
/// it back. The ride is built nose +X; the file has it nose +Z, like
/// every export (`turnNoseXToZ`: EXPORTS.md, "Forward").
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show
        ExportBox,
        argbToPng,
        groundShadowLowLift,
        turnNoseXToZ,
        turnNoseXToZList,
        withGroundShadow;

import 'package:engine3d/engine3d.dart' show Vector3, renderLookJson;

import 'model.dart';

const _float = 5126, _ushort = 5123, _uint = 5125;
const _arrayBuffer = 34962, _elementBuffer = 34963;

/// (As the characters' export: the sRGB shade is written decoded, so a
/// 16 bits a channel (`UNSIGNED_SHORT`, normalized): 8 bits of linear
/// lose dark colours in steps.
/// linear-light renderer ends up with the engine's picture.)
final _linear = Uint16List.fromList([
  for (var v = 0; v < 256; v++)
    (65535 *
            (v / 255 <= 0.04045
                ? v / 255 / 12.92
                : math.pow((v / 255 + 0.055) / 1.055, 2.4)))
        .round(),
]);

double _round(double v) => (v * 10000).round() / 10000;

/// [v] (the model's axes, nose +X) in the file's (nose +Z).
List<double> _turn(Vector3 v) => turnNoseXToZ(v.x, v.y, v.z);

/// [m] as a .glb (pure: run it with `runInBackground`).
Uint8List exportRideGlb(RideModel m) {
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
    int componentType,
    int count,
    String type, {
    List<double>? min,
    List<double>? max,
    bool normalized = false,
  }) {
    accessors.add({
      'bufferView': view,
      'componentType': componentType,
      'count': count,
      'type': type,
      if (normalized) 'normalized': true,
      'min': ?min,
      'max': ?max,
    });
    return accessors.length - 1;
  }

  Uint8List bytesOf(TypedData d) => Uint8List.fromList(
    d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes),
  );

  final nodes = <Map<String, Object?>>[];
  final meshes = <Map<String, Object?>>[];
  var triangles = 0, vertices = 0;
  // (The whole ride's box: EXPORTS.md, Size.)
  final box = ExportBox();
  for (final p in m.pieces) {
    final mesh = p.mesh;
    final n = mesh.vertexCount;
    if (n == 0 || mesh.indices.isEmpty) continue;
    triangles += mesh.triangleCount;
    vertices += n;
    // Turned to the file's axes (nose +Z).
    final positions = turnNoseXToZList(mesh.positions);
    final normals = turnNoseXToZList(mesh.normals);
    final at = _turn(p.position);
    final lo = [double.infinity, double.infinity, double.infinity];
    final hi = [-double.infinity, -double.infinity, -double.infinity];
    for (var i = 0; i + 2 < positions.length; i += 3) {
      for (var a = 0; a < 3; a++) {
        lo[a] = math.min(lo[a], positions[i + a]);
        hi[a] = math.max(hi[a], positions[i + a]);
      }
    }
    box.addPositions(positions, Vector3(at[0], at[1], at[2]));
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
              view(bytesOf(positions), target: _arrayBuffer),
              _float,
              n,
              'VEC3',
              // (Read from the stored 32-bit floats.)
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
          'material': 0,
        },
      ],
    });
    nodes.add({
      'name': p.name,
      'mesh': meshes.length - 1,
      'translation': [for (final v in at) _round(v)],
      // (A wheel's axle: the model's Z, the file's X.)
      if (p.wheel) 'extras': {'wheel': true, 'axis': 'X'},
    });
  }

  // The page is premultiplied; a PNG is not.
  final page = Uint32List(m.page.length);
  for (var i = 0; i < page.length; i++) {
    final c = m.page[i], a = c >>> 24;
    if (a == 0) continue;
    if (a == 255) {
      page[i] = c;
      continue;
    }
    int un(int v) => math.min(255, (v * 255 / a).round());
    page[i] =
        (a << 24) |
        (un((c >> 16) & 0xFF) << 16) |
        (un((c >> 8) & 0xFF) << 8) |
        un(c & 0xFF);
  }
  final image = view(argbToPng(page, m.pageSize, m.pageSize));
  final nearest = m.look.nearest;
  final at = m.attach;
  List<double> v3(Vector3 v) => [for (final c in _turn(v)) _round(c)];
  // A ride with a seat: an empty node there, an attach point a game
  // parents its rider's hips to (named as vehicles' seats are).
  final seat = at.seat;
  if (seat != null) {
    nodes.add({
      'name': 'seat_0',
      'translation': v3(seat),
      'extras': {'attach': 'seat'},
    });
  }

  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps ride_kit (ride glTF export)',
    },
    'extras': {
      'ride': m.design.name,
      'kind': 'ride',
      'type': m.design.type,
      'look': m.look.name,
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'triangles': triangles,
      'vertices': vertices,
      ...box.toJson(),
      'textureSize': m.pageSize,
      'textureSizes': {
        'ride': [m.pageSize, m.pageSize],
      },
      'textureFilter': nearest ? 'nearest' : 'linear',
      'render': renderLookJson(nearest: nearest),
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      // (A snowboard has no wheels.)
      if (m.wheelRadius > 0) 'wheelRadius': _round(m.wheelRadius),
      // Where a rider's soles go (a rider stands across it, facing -X).
      'frontFoot': v3(at.frontFoot),
      'backFoot': v3(at.backFoot),
      'tailFoot': v3(at.tailFoot),
      // Each foot's zone, from its bolts inward ([outer, inner]): a
      // rider stands at their own stance width inside them, centred
      // between the bolts; `stance` names the class of riding moves
      // that fit it (a character's clips `<move>_<stance>`).
      'footZones': {
        'front': [v3(at.frontFoot), v3(at.frontInner)],
        'back': [v3(at.backFoot), v3(at.backInner)],
      },
      if (at.stance != null) 'stance': at.stance,
      // A snowboard: the feet strapped into its bindings (`frontFoot`,
      // `backFoot`; the zones are the bindings themselves), the deck
      // tipping about its tail in an ollie, `pivotBack` behind the back
      // foot (EXPORTS.md, "Snowboards").
      if (at.snow case final sn?)
        'snowboard': {
          'bindings': sn.bindings,
          'bindingYaw': {'front': sn.frontYaw, 'back': sn.backYaw},
          'length': _round(sn.length),
          'width': _round(sn.width),
          'profile': sn.profile,
          'stanceWidth': _round(sn.stanceWidth),
          'setback': _round(sn.setback),
          if (sn.fitTo != null) 'fitTo': sn.fitTo!.toJson(),
          'pivotBack': _round(at.pivotBack),
        },
      if (seat != null) 'seat': v3(seat),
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
        'children': [for (var i = 0; i < nodes.length; i++) i],
      },
    ],
    'meshes': meshes,
    'materials': [
      {
        'name': 'ride',
        'pbrMetallicRoughness': {
          'baseColorTexture': {'index': 0},
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
        if (m.seeThrough) 'alphaMode': 'BLEND',
        'doubleSided': true,
      },
    ],
    'textures': [
      {'sampler': 0, 'source': 0, 'name': 'ride'},
    ],
    'images': [
      {'name': 'ride', 'mimeType': 'image/png', 'bufferView': image},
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
  // (The shadow it stands in, hidden: EXPORTS.md, Shadows under what
  // moves.)
  return withGroundShadow(out, lift: groundShadowLowLift);
}
