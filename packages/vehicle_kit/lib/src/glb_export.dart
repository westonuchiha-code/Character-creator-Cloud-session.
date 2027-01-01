/// A vehicle as a binary glTF 2.0 file (.glb): one node a piece (wheels
/// turn about their own X), empty nodes for seats, lamps and the prop,
/// one texture page (a solid material, and a blended one for the glass
/// only), the baked light in COLOR_0, unlit; the game data in
/// the file's extras and as a sidecar (`<name>.vehicle.json`). Opens in
/// Blender, three.js and Godot; engine3d's loader reads it back.
/// (apps/character_creator/EXPORTS.md, "Vehicles".) The vehicle is built
/// nose +X; the file has it nose +Z, like every export (vehicle_json.dart).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show argbToPng, turnNoseXToZ, turnNoseXToZList, withGroundShadow;
import 'package:engine3d/engine3d.dart'
    show Clear, Mesh, Vector3, renderLookJson;

import 'model.dart';
import 'vehicle_json.dart';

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
List<double> _v3(Vector3 v) => [
  for (final c in turnNoseXToZ(v.x, v.y, v.z)) _round(c),
];

/// [m] as a .glb (pure: run it with `runInBackground`).
Uint8List exportVehicleGlb(VehicleModel m) {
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

  final nodes = <Map<String, Object?>>[];
  final meshes = <Map<String, Object?>>[];
  var triangles = 0, vertices = 0;
  var anyGlass = false;
  final info = m.info;
  for (final p in m.pieces) {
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
    // One set of vertices; the solid triangles and the see-through ones
    // (glass) as two primitives over it, each with its own material.
    final attributes = {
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
        view(bytesOf(colours), target: _arrayBuffer),
        _ushort,
        n,
        'VEC4',
        normalized: true,
      ),
    };
    final solid = <int>[], clear = <int>[];
    for (var t = 0; t < mesh.triangleCount; t++) {
      final tri = mesh.indices.sublist(t * 3, t * 3 + 3);
      (vehicleSeeThroughTriangle(m, mesh, t) ? clear : solid).addAll(tri);
    }
    if (clear.isNotEmpty) anyGlass = true;
    meshes.add({
      'name': p.name,
      'primitives': [
        for (final (ids, material) in [(solid, 0), (clear, 1)])
          if (ids.isNotEmpty)
            {
              'attributes': attributes,
              'indices': accessor(
                view(
                  big
                      ? bytesOf(Uint32List.fromList(ids))
                      : bytesOf(Uint16List.fromList(ids)),
                  target: _elementBuffer,
                ),
                big ? _uint : _ushort,
                ids.length,
                'SCALAR',
              ),
              'material': material,
            },
      ],
    });
    final wheel = [
      for (final w in info.wheels)
        if (w.name == p.name) w,
    ].firstOrNull;
    nodes.add({
      'name': p.name,
      'mesh': meshes.length - 1,
      'translation': _v3(p.position),
      if (wheel != null)
        'extras': {
          'wheel': true,
          // (Its axle: the model's Z, the file's X.)
          'axis': 'X',
          'radius': _round(wheel.radius),
          'steer': wheel.steer,
          'drive': wheel.drive,
          // (Its tread: skid_kit's id, matched to the skid marks.)
          'tread': vehicleTread(m.design),
        },
    });
  }
  // Empty nodes a game parents things to: riders' hips, lamps, the prop.
  for (final (i, s) in info.seats.indexed) {
    nodes.add({
      'name': 'seat_$i',
      'translation': _v3(s.hip),
      'extras': {'attach': 'seat', 'driver': s.driver},
    });
  }
  for (final (i, l) in info.lights.indexed) {
    nodes.add({
      'name': '${l.kind}light_$i',
      'translation': _v3(l.position),
      'extras': {'light': l.kind, 'direction': _v3(l.direction)},
    });
  }
  if (info.prop case final p?) {
    nodes.add({
      'name': 'prop',
      'translation': _v3(p),
      'extras': {'attach': 'prop'},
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

  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps vehicle_kit (vehicle glTF export)',
    },
    'extras': {
      'vehicle': m.design.name,
      'kind': 'vehicle',
      'look': m.look.name,
      'triangles': triangles,
      'vertices': vertices,
      'textureSize': m.pageSize,
      'textureSizes': {
        'vehicle': [m.pageSize, m.pageSize],
      },
      'textureFilter': nearest ? 'nearest' : 'linear',
      'render': renderLookJson(nearest: nearest),
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      ...vehicleGameJson(m),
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
    // The body solid (OPAQUE); the glass, on the same page, blended: only
    // its triangles are see-through (EXPORTS.md, Vehicles).
    'materials': [
      {
        'name': 'vehicle',
        'pbrMetallicRoughness': {
          'baseColorTexture': {'index': 0},
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
        'doubleSided': true,
      },
      if (anyGlass)
        {
          'name': 'glass',
          'pbrMetallicRoughness': {
            'baseColorTexture': {'index': 0},
            'metallicFactor': 0,
            'roughnessFactor': 0.05,
          },
          'extensions': {'KHR_materials_unlit': <String, Object?>{}},
          'alphaMode': 'BLEND',
          'doubleSided': true,
          // (How a renderer that filters through glass draws it: engine3d's
          // Clear.)
          'extras': {
            'clear': {
              'tint': Clear.glass.tint,
              'cover': Clear.glass.cover,
              'edge': Clear.glass.edge,
              'shine': Clear.glass.shine,
            },
          },
        },
    ],
    'textures': [
      {'sampler': 0, 'source': 0, 'name': 'vehicle'},
    ],
    'images': [
      {'name': 'vehicle', 'mimeType': 'image/png', 'bufferView': image},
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
  return withGroundShadow(out, open: vehicleShadowOpen);
}

/// What is narrower than this, seen from above, is left out of a
/// vehicle's shadow (metres): an aerial, a mirror's arm.
const vehicleShadowOpen = 0.2;

/// Whether triangle [t] of [mesh] (a piece of [m]) is see-through: the
/// page's texel at its middle is not fully covered (the glass). The
/// .glb puts these in the blended 'glass' material, the rest in the
/// solid one.
bool vehicleSeeThroughTriangle(VehicleModel m, Mesh mesh, int t) {
  var u = 0.0, v = 0.0;
  for (var k = 0; k < 3; k++) {
    final i = mesh.indices[t * 3 + k];
    u += mesh.uvs[i * 2];
    v += mesh.uvs[i * 2 + 1];
  }
  final s = m.pageSize;
  final x = (u / 3 * s).floor().clamp(0, s - 1);
  final y = (v / 3 * s).floor().clamp(0, s - 1);
  return m.page[y * s + x] >>> 24 < 255;
}
