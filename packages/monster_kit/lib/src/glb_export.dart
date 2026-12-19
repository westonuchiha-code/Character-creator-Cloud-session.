/// A monster as a binary glTF 2.0 file (.glb), to the export standard
/// (EXPORTS.md): one skinned mesh (each vertex on one joint where the
/// pieces are rigid, as a spider's shell is; up to four on a bat's wing
/// membranes), the skeleton with its moves as
/// named clips baked at 30 fps, attach points as empty nodes, one texture
/// page, the baked light in COLOR_0, unlit; metres, +Y up, facing +Z,
/// standing on y = 0; `kind: 'monster'` and the design in the extras so
/// the file alone loads back into the Creator.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show ExportBox, argbToPng;
import 'package:engine3d/engine3d.dart' show Vector3, renderLookJson;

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

double _r(double v) => (v * 10000).round() / 10000;
List<double> _v3(Vector3 v) => [_r(v.x), _r(v.y), _r(v.z)];

/// [m] as a .glb (pure: run it with `runInBackground`).
Uint8List exportMonsterGlb(MonsterModel m) {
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

  Uint8List bytes(TypedData d) => Uint8List.fromList(
    d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes),
  );

  // Nodes: 0 the monster, then the joints (1..), then attach points, then
  // the skinned mesh's node.
  final jointIndex = <String, int>{};
  for (final (i, j) in m.joints.indexed) {
    jointIndex[j.name] = i + 1;
  }
  final nodes = <Map<String, Object?>>[
    {'name': m.design.name},
  ];
  for (final j in m.joints) {
    final up = j.parent;
    final at = up == null ? j.bind : j.bind - m.joint(up).bind;
    nodes.add({'name': j.name, 'translation': _v3(at), 'children': <int>[]});
  }
  for (final j in m.joints) {
    final up = j.parent;
    if (up != null) {
      (nodes[jointIndex[up]!]['children'] as List<int>).add(
        jointIndex[j.name]!,
      );
    }
  }
  for (final a in m.attach) {
    nodes.add({
      'name': a.name,
      'translation': _v3(a.offset),
      'extras': {'attach': a.name},
    });
    (nodes[jointIndex[a.joint]!]['children'] as List<int>).add(
      nodes.length - 1,
    );
  }
  for (final n in nodes) {
    if ((n['children'] as List?)?.isEmpty ?? false) n.remove('children');
  }

  // The mesh, at rest, every vertex on its piece's joint.
  final pos = <double>[], nor = <double>[], uv = <double>[];
  final joints = <int>[], weighed = <double>[], cols = <int>[];
  final solid = <int>[], clear = <int>[];
  final box = ExportBox();
  for (final p in m.pieces) {
    final at = m.joint(p.joint).bind;
    final j = jointIndex[p.joint]! - 1;
    final base = pos.length ~/ 3;
    final mp = p.mesh.positions;
    final skin = p.skin;
    for (var i = 0; i + 2 < mp.length; i += 3) {
      pos.addAll([mp[i] + at.x, mp[i + 1] + at.y, mp[i + 2] + at.z]);
      box.add(mp[i] + at.x, mp[i + 1] + at.y, mp[i + 2] + at.z);
      if (skin == null) {
        joints.addAll([j, 0, 0, 0]);
        weighed.addAll(const [1, 0, 0, 0]);
      } else {
        final v = i ~/ 3;
        for (var k = 0; k < 4; k++) {
          final w = skin.weight[v * 4 + k];
          joints.add(
            w == 0 ? 0 : jointIndex[skin.joints[skin.index[v * 4 + k]]]! - 1,
          );
          weighed.add(w);
        }
      }
    }
    nor.addAll(p.mesh.normals);
    uv.addAll(p.mesh.uvs);
    final c = p.mesh.colors;
    for (var i = 0; i < p.mesh.vertexCount; i++) {
      cols.add(c == null ? 0xFFFFFFFF : c[i]);
    }
    (p.clear ? clear : solid).addAll([
      for (final k in p.mesh.indices) k + base,
    ]);
  }
  final n = pos.length ~/ 3;
  final lo = [double.infinity, double.infinity, double.infinity];
  final hi = [-double.infinity, -double.infinity, -double.infinity];
  final pos32 = Float32List.fromList(pos);
  for (var i = 0; i < pos32.length; i += 3) {
    for (var a = 0; a < 3; a++) {
      lo[a] = math.min(lo[a], pos32[i + a]);
      hi[a] = math.max(hi[a], pos32[i + a]);
    }
  }
  final colours = Uint16List(n * 4);
  for (var i = 0; i < n; i++) {
    colours[i * 4] = _linear[(cols[i] >> 16) & 0xFF];
    colours[i * 4 + 1] = _linear[(cols[i] >> 8) & 0xFF];
    colours[i * 4 + 2] = _linear[cols[i] & 0xFF];
    colours[i * 4 + 3] = 0xFFFF;
  }
  final jointData = Uint16List.fromList(joints);
  final weights = Float32List.fromList(weighed);
  final attributes = {
    'POSITION': accessor(
      view(bytes(pos32), target: _arrayBuffer),
      _float,
      n,
      'VEC3',
      min: lo,
      max: hi,
    ),
    'NORMAL': accessor(
      view(bytes(Float32List.fromList(nor)), target: _arrayBuffer),
      _float,
      n,
      'VEC3',
    ),
    'TEXCOORD_0': accessor(
      view(bytes(Float32List.fromList(uv)), target: _arrayBuffer),
      _float,
      n,
      'VEC2',
    ),
    'COLOR_0': accessor(
      view(colours.buffer.asUint8List(), target: _arrayBuffer),
      _ushort,
      n,
      'VEC4',
      normalized: true,
    ),
    'JOINTS_0': accessor(
      view(bytes(jointData), target: _arrayBuffer),
      _ushort,
      n,
      'VEC4',
    ),
    'WEIGHTS_0': accessor(
      view(bytes(weights), target: _arrayBuffer),
      _float,
      n,
      'VEC4',
    ),
  };
  final big = n > 65535;
  int indices(List<int> idx) => accessor(
    view(
      big ? bytes(Uint32List.fromList(idx)) : bytes(Uint16List.fromList(idx)),
      target: _elementBuffer,
    ),
    big ? _uint : _ushort,
    idx.length,
    'SCALAR',
  );
  final primitives = [
    if (solid.isNotEmpty)
      {'attributes': attributes, 'indices': indices(solid), 'material': 0},
    if (clear.isNotEmpty)
      {'attributes': attributes, 'indices': indices(clear), 'material': 1},
  ];
  final meshNode = nodes.length;
  nodes.add({'name': '${m.design.name}_mesh', 'mesh': 0, 'skin': 0});
  nodes[0]['children'] = [1, meshNode];

  // The skin: binds are the joints' rest places (no turns).
  final ibm = Float32List(m.joints.length * 16);
  for (final (i, j) in m.joints.indexed) {
    final o = i * 16;
    ibm[o] = ibm[o + 5] = ibm[o + 10] = ibm[o + 15] = 1;
    ibm[o + 12] = -j.bind.x;
    ibm[o + 13] = -j.bind.y;
    ibm[o + 14] = -j.bind.z;
  }
  final skin = {
    'name': '${m.design.name}_skin',
    'joints': [for (var i = 0; i < m.joints.length; i++) i + 1],
    'skeleton': 1,
    'inverseBindMatrices': accessor(
      view(bytes(ibm)),
      _float,
      m.joints.length,
      'MAT4',
    ),
  };

  // Clips.
  final rootName = m.joints.first.name;
  final clipData = <String, Object?>{};
  final animations = <Map<String, Object?>>[];
  for (final c in m.clips) {
    final input = accessor(
      view(bytes(c.times)),
      _float,
      c.times.length,
      'SCALAR',
      min: [c.times.first.toDouble()],
      max: [c.times.last.toDouble()],
    );
    final samplers = <Map<String, Object?>>[];
    final channels = <Map<String, Object?>>[];
    for (final j in m.joints) {
      final r = c.rotations[j.name];
      if (r == null) continue;
      samplers.add({
        'input': input,
        'output': accessor(view(bytes(r)), _float, c.times.length, 'VEC4'),
        'interpolation': 'LINEAR',
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': jointIndex[j.name], 'path': 'rotation'},
      });
    }
    samplers.add({
      'input': input,
      'output': accessor(
        view(bytes(c.rootPlace)),
        _float,
        c.times.length,
        'VEC3',
      ),
      'interpolation': 'LINEAR',
    });
    channels.add({
      'sampler': samplers.length - 1,
      'target': {'node': jointIndex[rootName], 'path': 'translation'},
    });
    for (final j in m.joints) {
      final at = c.places[j.name];
      if (at == null || j.name == rootName) continue;
      samplers.add({
        'input': input,
        'output': accessor(view(bytes(at)), _float, c.times.length, 'VEC3'),
        'interpolation': 'LINEAR',
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': jointIndex[j.name], 'path': 'translation'},
      });
    }
    final extras = {
      'label': c.label,
      'duration': _r(c.duration),
      'fps': monsterClipFps,
      'loop': c.loop,
      'scene': c.group,
      'group': c.group,
      if (c.rootSpeed != null) 'rootSpeed': _r(c.rootSpeed!),
      if (c.rootOffset != null)
        'rootOffset': [for (final v in c.rootOffset!) _r(v)],
      if (c.events.isNotEmpty)
        'events': [
          for (final (t, what, at) in c.events)
            {'time': t, 'event': what, 'at': at},
        ],
    };
    clipData[c.id] = extras;
    animations.add({
      'name': c.id,
      'samplers': samplers,
      'channels': channels,
      'extras': extras,
    });
  }

  final image = view(argbToPng(m.page, m.pageSize, m.pageSize));
  final nearest = m.look.nearest;
  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps monster_kit (monster glTF export)',
    },
    'extras': {
      'monster': m.design.name,
      'kind': 'monster',
      'type': m.design.type,
      'rig': m.facts['rig'],
      'look': m.look.name,
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'triangles': (solid.length + clear.length) ~/ 3,
      'vertices': n,
      ...box.toJson(),
      'textureSize': m.pageSize,
      'textureSizes': {
        'monster': [m.pageSize, m.pageSize],
      },
      'textureFilter': nearest ? 'nearest' : 'linear',
      'render': renderLookJson(nearest: nearest),
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      'joints': [for (final j in m.joints) j.name],
      'jointParents': {for (final j in m.joints) j.name: j.parent},
      'attachPoints': [for (final a in m.attach) a.name],
      'animationFps': monsterClipFps,
      'clips': clipData,
      'clipSet': {
        'idle': {'battle': 'battleIdle', 'field': 'idle'},
      },
      'game': m.facts,
      'design': m.design.toJson(),
    },
    'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {
        'name': m.design.name,
        'nodes': [0],
      },
    ],
    'nodes': nodes,
    'meshes': [
      {'name': m.design.name, 'primitives': primitives},
    ],
    'skins': [skin],
    'animations': animations,
    'materials': [
      {
        'name': 'monster',
        'pbrMetallicRoughness': {
          'baseColorTexture': {'index': 0},
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      },
      {
        'name': 'monster_clear',
        'pbrMetallicRoughness': {
          'baseColorTexture': {'index': 0},
          'baseColorFactor': [1, 1, 1, 0.45],
          'metallicFactor': 0,
          'roughnessFactor': 0.2,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
        'alphaMode': 'BLEND',
        'doubleSided': true,
      },
    ],
    'textures': [
      {'sampler': 0, 'source': 0, 'name': 'monster'},
    ],
    'images': [
      {'name': 'monster', 'mimeType': 'image/png', 'bufferView': image},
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
  for (var i = 0; i < jsonPad; i++) {
    out[20 + text.length + i] = 0x20;
  }
  final o = 20 + jsonLen;
  bd.setUint32(o, binLen, Endian.little);
  bd.setUint32(o + 4, 0x004E4942, Endian.little);
  out.setRange(o + 8, o + 8 + bin.length, bin);
  return out;
}

/// The design inside a monster .glb (null if it holds none).
Map<String, Object?>? monsterGlbDesign(Uint8List glb) {
  if (glb.length < 20) return null;
  final bd = ByteData.sublistView(glb);
  if (bd.getUint32(0, Endian.little) != 0x46546C67) return null;
  final len = bd.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + len)));
  final extras = j is Map ? j['extras'] : null;
  final d = extras is Map ? extras['design'] : null;
  return d is Map ? d.cast<String, Object?>() : null;
}
