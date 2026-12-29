// The realistic head as a .glb a game loads: the head and neck, ears,
// tied hair, beard and glasses as meshes of their own (a game hides the
// ones it does not want), all skinned to the skeleton's own 'chest',
// 'neck' and 'head' joints, so it sits on a body made for that skeleton
// and turns with its moves.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'head_paint.dart';
import 'head_shape.dart';

/// Where the realistic head stands on the skeleton (metres): a grown
/// man's real proportions.
class RealisticHeadSpec {
  const RealisticHeadSpec({this.height = 1.78});

  /// The figure's height to the crown.
  final double height;

  double get chinY => height - RHead.crown / 1000;

  /// The joints' places (the skeleton's own names).
  Map<String, List<double>> get joints => {
    'chest': [0, chinY - 0.19, -0.02],
    'neck': [0, chinY - 0.085, -0.024],
    'head': [0, chinY + 0.02, -0.012],
  };
}

const _jointNames = ['chest', 'neck', 'head'];

/// Which joints a corner at height [y] (mm above the chin) follows:
/// (chest, neck, head).
(double, double, double) _weights(double y) {
  if (y >= 6) return (0, 0, 1);
  if (y >= -78) {
    final t = (6 - y) / 84;
    return (0, t, 1 - t);
  }
  final t = ((-78 - y) / 54).clamp(0.0, 0.5);
  return (t, 1 - t, 0);
}

class RBin {
  final bytes = BytesBuilder();
  final views = <Map<String, Object?>>[];
  final accessors = <Map<String, Object?>>[];

  int _view(Uint8List data, int? target) {
    while (bytes.length % 4 != 0) {
      bytes.addByte(0);
    }
    views.add({
      'buffer': 0,
      'byteOffset': bytes.length,
      'byteLength': data.length,
      'target': ?target,
    });
    bytes.add(data);
    return views.length - 1;
  }

  int floats(
    List<double> v,
    String type, {
    bool bounds = false,
    int? target = 34962,
  }) {
    final n = const {
      'SCALAR': 1,
      'VEC2': 2,
      'VEC3': 3,
      'VEC4': 4,
      'MAT4': 16,
    }[type]!;
    final data = Float32List.fromList(v);
    final acc = <String, Object?>{
      'bufferView': _view(data.buffer.asUint8List(), target),
      'componentType': 5126,
      'count': v.length ~/ n,
      'type': type,
    };
    if (bounds) {
      final lo = List<double>.filled(n, double.infinity);
      final hi = List<double>.filled(n, -double.infinity);
      for (var i = 0; i < data.length; i++) {
        lo[i % n] = math.min(lo[i % n], data[i]);
        hi[i % n] = math.max(hi[i % n], data[i]);
      }
      acc['min'] = lo;
      acc['max'] = hi;
    }
    accessors.add(acc);
    return accessors.length - 1;
  }

  int shorts(List<int> v, String type, {int? target}) {
    final data = Uint16List.fromList(v);
    accessors.add({
      'bufferView': _view(data.buffer.asUint8List(), target),
      'componentType': 5123,
      'count': v.length ~/ (type == 'VEC4' ? 4 : 1),
      'type': type,
    });
    return accessors.length - 1;
  }

  int image(Uint8List png) => _view(png, null);

  /// A clip's keys (clip_keys.dart), one view for them all.
  int keys(Uint8List data) => _view(data, null);
}

Uint8List rPng(Uint8List rgba, int w, int h) => img.encodePng(
  img.Image.fromBytes(width: w, height: h, bytes: rgba.buffer, numChannels: 4),
  level: 9,
);

/// What the realistic head's export holds.
class RealisticHeadExport {
  RealisticHeadExport(this.glb, this.triangles);

  /// The file.
  final Uint8List glb;

  /// Triangles a mesh ('mesh_head', 'mesh_beard', ...).
  final Map<String, int> triangles;
}

/// The realistic head, exported. [glasses], [beard], [hair], [hood],
/// [collar]: whether the file has those pieces (a game can also hide a
/// piece's node). [paintedLight]: the light is the painted one only (in
/// the pictures and on the corners), as the era did it, and the materials
/// take none of the game's (false: the game's light falls on top of it).
RealisticHeadExport exportRealisticHead({
  RealisticHeadSpec spec = const RealisticHeadSpec(),
  bool glasses = true,
  bool beard = true,
  bool hair = true,
  bool hood = true,
  bool collar = true,
  bool paintedLight = true,
  int headPicture = 256,
}) {
  final bin = RBin();
  final beardMesh = buildBeardMesh();
  final half = headPicture ~/ 2;

  // Pictures and materials.
  final images = <Map<String, Object?>>[];
  int picture(String name, Uint8List rgba, int w, int h) {
    images.add({
      'name': name,
      'mimeType': 'image/png',
      'bufferView': bin.image(rPng(rgba, w, h)),
    });
    return images.length - 1;
  }

  final materials = <Map<String, Object?>>[];
  int material(Map<String, Object?> m) {
    if (paintedLight) {
      m['extensions'] = {'KHR_materials_unlit': <String, Object?>{}};
    }
    materials.add(m);
    return materials.length - 1;
  }

  int painted(String name, int texture, {bool both = false}) => material({
    'name': name,
    'pbrMetallicRoughness': {
      'baseColorFactor': [1, 1, 1, 1],
      'baseColorTexture': {'index': texture},
      'metallicFactor': 0,
      'roughnessFactor': 1,
    },
    if (both) 'doubleSided': true,
  });

  final headPic = picture(
    'head',
    paintHead(size: headPicture),
    headPicture,
    headPicture,
  );
  final skinMat = painted('skin', headPic);
  final earMat = painted('ears', headPic, both: true);

  final meshes = <Map<String, Object?>>[];
  final nodes = <Map<String, Object?>>[];
  final triangles = <String, int>{};
  final j = spec.joints;
  // The joints: chest > neck > head (nodes 0..2).
  List<double> rel(String a, String? parent) => [
    for (var k = 0; k < 3; k++) j[a]![k] - (parent == null ? 0 : j[parent]![k]),
  ];
  nodes.addAll([
    {
      'name': 'chest',
      'translation': rel('chest', null),
      'children': [1],
    },
    {
      'name': 'neck',
      'translation': rel('neck', 'chest'),
      'children': [2],
    },
    {'name': 'head', 'translation': rel('head', 'neck')},
  ]);
  final inverse = bin.floats(
    [
      for (final n in _jointNames) ...[
        1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, //
        -j[n]![0], -j[n]![1], -j[n]![2], 1,
      ],
    ],
    'MAT4',
    target: null,
  );

  final roots = <int>[0];
  // [on]: 2 the head alone, 0 the chest alone, 1 by its height.
  void add(RMesh m, int mat, {int on = 1}) {
    final pos = <double>[], joints = <int>[], weights = <double>[];
    for (var i = 0; i < m.count; i++) {
      final y = m.pos[i * 3 + 1];
      pos.addAll([
        m.pos[i * 3] / 1000,
        spec.chinY + y / 1000,
        m.pos[i * 3 + 2] / 1000,
      ]);
      final (c, n, h) = switch (on) {
        2 => (0.0, 0.0, 1.0),
        0 => (1.0, 0.0, 0.0),
        _ => _weights(y),
      };
      joints.addAll([0, 1, 2, 0]);
      weights.addAll([c, n, h, 0]);
    }
    meshes.add({
      'name': 'mesh_${m.name}',
      'primitives': [
        {
          'attributes': {
            'POSITION': bin.floats(pos, 'VEC3', bounds: true),
            'NORMAL': bin.floats(m.nor, 'VEC3'),
            'TEXCOORD_0': bin.floats(m.uv, 'VEC2'),
            'JOINTS_0': bin.shorts(joints, 'VEC4', target: 34962),
            'WEIGHTS_0': bin.floats(weights, 'VEC4'),
            if (m.col.isNotEmpty) 'COLOR_0': bin.floats(m.col, 'VEC4'),
          },
          'indices': bin.shorts(m.idx, 'SCALAR', target: 34963),
          'material': mat,
        },
      ],
    });
    nodes.add({'name': 'mesh_${m.name}', 'mesh': meshes.length - 1, 'skin': 0});
    roots.add(nodes.length - 1);
    triangles['mesh_${m.name}'] = m.triangles;
  }

  add(buildHeadMesh(), skinMat);
  add(buildEarMesh(), earMat, on: 2);
  if (beard) {
    final pic = picture(
      'beard',
      paintBeard(
        width: beardMesh.width,
        length: beardMesh.length,
        mouthV: beardMesh.mouthV,
        lockU: beardMesh.lockU,
        wide: headPicture,
        tall: half,
      ),
      headPicture,
      half,
    );
    add(beardMesh.mesh, painted('beard', pic, both: true), on: 2);
  }
  if (hair) {
    final pic = picture(
      'hair',
      paintHair(wide: headPicture, tall: half),
      headPicture,
      half,
    );
    final mat = painted('hair', pic, both: true);
    add(buildHairMesh(), mat, on: 2);
    add(buildLongHairMesh(), mat);
  }
  if (hood || collar) {
    final pic = picture('cloth', paintCloth(size: half), half, half);
    final mat = painted('cloth', pic, both: true);
    if (hood) add(buildHoodMesh(), mat);
    if (collar) add(buildCollarMesh(), mat, on: 0);
  }
  if (glasses) {
    add(
      buildGlassesFrame(),
      material({
        'name': 'frame',
        'pbrMetallicRoughness': {
          'baseColorFactor': [0.022, 0.02, 0.022, 1],
          'metallicFactor': 0,
          'roughnessFactor': 0.6,
        },
      }),
      on: 2,
    );
    add(
      buildLensMesh(),
      material({
        'name': 'lens',
        'pbrMetallicRoughness': {
          'baseColorFactor': [0.62, 0.5, 0.42, 0.4],
          'metallicFactor': 0,
          'roughnessFactor': 0.05,
        },
        'alphaMode': 'BLEND',
        'extras': {
          'clear': {'tint': 0.9, 'cover': 0.03, 'edge': 0.3, 'shine': 0.7},
        },
      }),
      on: 2,
    );
  }

  final json = <String, Object?>{
    'asset': {'version': '2.0', 'generator': 'character_kit realistic head'},
    if (paintedLight) 'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {'name': 'realistic head', 'nodes': roots},
    ],
    'nodes': nodes,
    'meshes': meshes,
    'skins': [
      {
        'name': 'head',
        'joints': [0, 1, 2],
        'skeleton': 0,
        'inverseBindMatrices': inverse,
      },
    ],
    'materials': materials,
    'textures': [
      for (var i = 0; i < images.length; i++) {'source': i, 'sampler': 0},
    ],
    // (Texel for texel: the painted texels are the look.)
    'samplers': [
      {'magFilter': 9728, 'minFilter': 9986, 'wrapS': 33071, 'wrapT': 33071},
    ],
    'images': images,
    'accessors': bin.accessors,
    'bufferViews': bin.views,
    'extras': {
      'style': 'realistic',
      'joints': _jointNames,
      'height': spec.height,
      'chinY': spec.chinY,
      'pieces': triangles,
      'paintedLight': paintedLight,
      // The hood is worn up over the hair: a game shows one or the other.
      'hides': {
        'mesh_hood': ['mesh_hair', 'mesh_hair_long'],
      },
    },
  };
  while (bin.bytes.length % 4 != 0) {
    bin.bytes.addByte(0);
  }
  final data = bin.bytes.toBytes();
  json['buffers'] = [
    {'byteLength': data.length},
  ];
  final text = utf8.encode(jsonEncode(json)).toList();
  while (text.length % 4 != 0) {
    text.add(0x20);
  }
  final total = 12 + 8 + text.length + 8 + data.length;
  final out = BytesBuilder();
  void u32(int v) => out.add(
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List(),
  );
  u32(0x46546C67);
  u32(2);
  u32(total);
  u32(text.length);
  u32(0x4E4F534A);
  out.add(text);
  u32(data.length);
  u32(0x004E4942);
  out.add(data);
  return RealisticHeadExport(out.toBytes(), triangles);
}
