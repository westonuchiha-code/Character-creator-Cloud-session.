import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:vector_math/vector_math_64.dart';

import 'animation.dart';
import 'mesh.dart';
import 'scene.dart';
import 'textures.dart';

/// Reads a glTF 2.0 model (.glb, or .gltf with embedded data) into nodes:
/// meshes (triangles), base colours and textures, node transforms.
Future<Node> loadGltf(Uint8List bytes, {String name = 'model'}) async =>
    (await loadGltfModel(bytes, name: name)).node;

/// A glTF model with its animations (by name), skins attached.
class GltfModel {
  GltfModel(this.node, this.animations);
  final Node node;
  final Map<String, AnimationClip> animations;
}

/// Like [loadGltf], also reading skins (skinned characters) and animations.
Future<GltfModel> loadGltfModel(
  Uint8List bytes, {
  String name = 'model',
}) async {
  Map<String, Object?> json;
  Uint8List? bin;
  if (bytes.length >= 12 &&
      ascii.decode(bytes.sublist(0, 4), allowInvalid: true) == 'glTF') {
    final bd = ByteData.sublistView(bytes);
    var o = 12;
    Map<String, Object?>? j;
    while (o + 8 <= bytes.length) {
      final len = bd.getUint32(o, Endian.little),
          type = bd.getUint32(o + 4, Endian.little);
      final chunk = Uint8List.sublistView(bytes, o + 8, o + 8 + len);
      if (type == 0x4E4F534A) {
        j = jsonDecode(utf8.decode(chunk)) as Map<String, Object?>;
      }
      if (type == 0x004E4942) {
        bin = chunk;
      }
      o += 8 + len;
    }
    if (j == null) {
      throw const FormatException('No JSON in this .glb');
    }
    json = j;
  } else {
    json = jsonDecode(utf8.decode(bytes)) as Map<String, Object?>;
  }
  final g = _Gltf(json, bin);
  final node = await g.load(name);
  return GltfModel(node, g.animations());
}

List _list(Object? v) => v is List ? v : const [];

/// An sRGB byte (0..255) as a linear 0..1 channel: glTF's colour factors
/// (`baseColorFactor`) and `COLOR_0` are linear. Every exporter writes
/// them so, and this reader turns them back ([_srgb]).
double linearChannel(int byte) {
  final x = byte.clamp(0, 255) / 255;
  return x <= 0.04045 ? x / 12.92 : math.pow((x + 0.055) / 1.055, 2.4) * 1.0;
}

/// A linear 0..1 channel as an sRGB byte.
int _srgb(double x) {
  final c = x.clamp(0.0, 1.0);
  final s = c <= 0.0031308 ? c * 12.92 : 1.055 * math.pow(c, 1 / 2.4) - 0.055;
  return (s * 255).round().clamp(0, 255);
}

Map _map(Object? v) => v is Map ? v : const {};
int _int(Object? v, [int def = 0]) => v is num ? v.toInt() : def;

/// The numbers of an accessor, read from the file's bytes one by one in
/// full (normalised integers become 0..1, or -1..1).
class _Numbers {
  _Numbers(
    this.data, {
    required this.type,
    required int count,
    required this.comps,
    required this.each,
    required this.base,
    required this.stride,
    required this.normalized,
  }) : length = count * comps {
    // (A list that runs past the file's data: a broken file, refused
    // whether or not the list turns out to be of use.)
    final d = data;
    if (d == null || length <= 0) return;
    final end = base + (count - 1) * stride + comps * each;
    RangeError.checkValueInInterval(end, 0, d.lengthInBytes, 'accessor');
  }

  /// Null: an accessor without data, all zeros.
  final ByteData? data;
  final int type, comps, each, base, stride;
  final bool normalized;
  final int length;

  double operator [](int k) {
    RangeError.checkValidIndex(k, this, null, length);
    final d = data;
    if (d == null) return 0;
    return _at(d, base + k ~/ comps * stride + k % comps * each);
  }

  /// All of them into [out] from [to] on.
  void into(Float32List out, int to) {
    final d = data;
    if (d == null) return;
    for (var k = 0, row = base; k < length; row += stride) {
      for (var c = 0; c < comps; c++, k++) {
        out[to + k] = _at(d, row + c * each);
      }
    }
  }

  double _at(ByteData d, int o) => switch (type) {
    5126 => d.getFloat32(o, Endian.little),
    5125 => d.getUint32(o, Endian.little).toDouble(),
    5123 =>
      normalized
          ? d.getUint16(o, Endian.little) / 65535
          : d.getUint16(o, Endian.little).toDouble(),
    5122 =>
      normalized
          ? math.max(-1.0, d.getInt16(o, Endian.little) / 32767)
          : d.getInt16(o, Endian.little).toDouble(),
    5121 => normalized ? d.getUint8(o) / 255 : d.getUint8(o).toDouble(),
    _ =>
      normalized ? math.max(-1.0, d.getInt8(o) / 127) : d.getInt8(o).toDouble(),
  };
}

class _Gltf {
  _Gltf(this.j, this.bin);
  final Map<String, Object?> j;
  final Uint8List? bin;
  final _buffers = <int, Uint8List>{};
  final _images = <int, ui.Image?>{};
  final _materials = <int, Surface>{};
  final _nodes = <int, Node>{};
  final _skinData = <Node, (Uint16List, Float32List)>{};
  final _pendingSkins = <(Node, int)>[];

  Uint8List _buffer(int i) => _buffers[i] ??= () {
    final b = _map(_list(j['buffers'])[i]);
    final uri = b['uri'];
    if (uri == null) {
      if (bin == null) {
        throw const FormatException('Missing binary data');
      }
      return bin!;
    }
    if (uri is String && uri.startsWith('data:')) {
      return base64Decode(uri.substring(uri.indexOf(',') + 1));
    }
    throw const FormatException(
      'This .gltf uses separate files; use a .glb instead',
    );
  }();

  Uint8List _view(int i) {
    final v = _map(_list(j['bufferViews'])[i]);
    final buf = _buffer(_int(v['buffer']));
    final off = _int(v['byteOffset']);
    return Uint8List.sublistView(buf, off, off + _int(v['byteLength']));
  }

  static const _size = {
    'SCALAR': 1,
    'VEC2': 2,
    'VEC3': 3,
    'VEC4': 4,
    'MAT4': 16,
  };

  /// An accessor's numbers, read from the file as they are asked for.
  _Numbers _numbers(int i) {
    final a = _map(_list(j['accessors'])[i]);
    final comps = _size[a['type']] ?? 1, type = _int(a['componentType']);
    final each = switch (type) {
      5120 || 5121 => 1,
      5122 || 5123 => 2,
      _ => 4,
    };
    final v = a['bufferView'];
    return _Numbers(
      v == null ? null : ByteData.sublistView(_view(_int(v))),
      type: type,
      count: _int(a['count']),
      comps: comps,
      each: each,
      base: _int(a['byteOffset']),
      stride: v == null
          ? 0
          : _int(
              _map(_list(j['bufferViews'])[_int(v)])['byteStride'],
              comps * each,
            ),
      normalized: a['normalized'] == true,
    );
  }

  /// An accessor as 4-byte numbers, as meshes and clips keep them.
  Float32List _read(int i) {
    final n = _numbers(i);
    final out = Float32List(n.length);
    n.into(out, 0);
    return out;
  }

  Future<ui.Image?> _image(int i) async {
    if (_images.containsKey(i)) {
      return _images[i];
    }
    final img = _map(_list(j['images'])[i]);
    Uint8List? bytes;
    if (img['bufferView'] != null) {
      bytes = _view(_int(img['bufferView']));
    } else if (img['uri'] is String &&
        (img['uri'] as String).startsWith('data:')) {
      final uri = img['uri'] as String;
      bytes = base64Decode(uri.substring(uri.indexOf(',') + 1));
    }
    ui.Image? out;
    try {
      if (bytes != null) {
        out = await imageFromBytes(Uint8List.fromList(bytes));
      }
    } catch (_) {
      out = null;
    }
    return _images[i] = out;
  }

  Future<Surface> _material(int? i) async {
    if (i == null) {
      return Surface(color: 0xFFCCCCCC);
    }
    if (_materials.containsKey(i)) {
      return _materials[i]!;
    }
    final m = _map(_list(j['materials'])[i]);
    final pbr = _map(m['pbrMetallicRoughness']);
    final f = _list(pbr['baseColorFactor']);
    // (The colour linear, as glTF has it; alpha as it is.)
    int c(int k) {
      final v = f.length > k ? (f[k] as num).toDouble() : 1.0;
      return k == 3 ? (v * 255).round().clamp(0, 255) : _srgb(v);
    }

    // See-through (alphaMode BLEND): drawn as engine3d's clear surfaces,
    // their colour filtering what is behind. A file can say how
    // (`extras.clear`: tint, cover, edge, shine, glow, ground, as [Clear]); otherwise
    // glass when it is glossy, clear plastic when not.
    Clear? clear;
    if (m['alphaMode'] == 'BLEND') {
      final say = _map(_map(m['extras'])['clear']);
      double v(String k, double or) => (say[k] as num?)?.toDouble() ?? or;
      final glossy = ((pbr['roughnessFactor'] as num?)?.toDouble() ?? 1) <= 0.1;
      final base = glossy ? Clear.glass : Clear.plastic;
      clear = Clear(
        tint: v('tint', base.tint),
        cover: v('cover', base.cover),
        edge: v('edge', base.edge),
        shine: v('shine', base.shine),
        glow: say['glow'] == true,
        ground: say['ground'] == true,
      );
    }
    final mat = Surface(
      name: (m['name'] as String?) ?? '',
      // (A clear surface's colour is its tint: opaque.)
      color:
          (clear != null ? 0xFF000000 : c(3) << 24) |
          (c(0) << 16) |
          (c(1) << 8) |
          c(2),
      doubleSided: m['doubleSided'] == true,
      lit: !_map(m['extensions']).containsKey('KHR_materials_unlit'),
      // (`extras.fogged: false`: no fog on it, as a sky's clouds.)
      fogged: _map(m['extras'])['fogged'] != false,
      clear: clear,
    );
    final tex = _map(pbr['baseColorTexture']);
    if (tex['index'] != null) {
      final t = _map(_list(j['textures'])[_int(tex['index'])]);
      if (t['source'] != null) {
        mat.texture = await _image(_int(t['source']));
      }
      // (A nearest sampler: pixel art, drawn texel for texel.)
      if (t['sampler'] != null) {
        final s = _map(_list(j['samplers'])[_int(t['sampler'])]);
        if (s['magFilter'] == 9728) mat.crisp = true;
      }
    }
    return _materials[i] = mat;
  }

  Future<Node?> _mesh(int i) async {
    final mesh = _map(_list(j['meshes'])[i]);
    // (Triangles only. How much there is in all first: everything is then
    // read straight into the mesh's own lists.)
    final prims = [
      for (final p in _list(mesh['primitives']).map(_map))
        if (_int(p['mode'], 4) == 4 &&
            _map(p['attributes'])['POSITION'] != null)
          p,
    ];
    if (prims.isEmpty) {
      return null;
    }
    final corners = [
      for (final p in prims) _numbers(_int(_map(p['attributes'])['POSITION'])),
    ];
    final ids = [
      for (final p in prims)
        p['indices'] != null ? _numbers(_int(p['indices'])) : null,
    ];
    var numbers = 0, vertices = 0, indices = 0;
    for (var k = 0; k < prims.length; k++) {
      final n = corners[k].length ~/ 3;
      numbers += corners[k].length;
      vertices += n;
      indices += ids[k]?.length ?? n;
    }
    final pos = Float32List(numbers), nor = Float32List(vertices * 3);
    final uv = Float32List(vertices * 2);
    final idx = Uint32List(indices);
    final parts = <(int, int, Surface)>[];
    Uint16List? joints;
    Float32List? weights;
    Uint32List? colors;
    // (Where the next part's positions, vertices and indices go.)
    var atPos = 0, at = 0, atIdx = 0;
    for (final (k, p) in prims.indexed) {
      final attrs = _map(p['attributes']);
      final ps = corners[k], ix = ids[k];
      final n = ps.length ~/ 3, count = ix?.length ?? n;
      if (attrs['JOINTS_0'] != null && attrs['WEIGHTS_0'] != null) {
        final js = _numbers(_int(attrs['JOINTS_0'])),
            ws = _numbers(_int(attrs['WEIGHTS_0']));
        if (js.length == n * 4 && ws.length == n * 4) {
          final to = joints ??= Uint16List(vertices * 4);
          for (var v = 0; v < n * 4; v++) {
            to[at * 4 + v] = js[v].toInt().clamp(0, 65535);
          }
          ws.into(weights ??= Float32List(vertices * 4), at * 4);
        }
      }
      // COLOR_0 (linear, as glTF has it): multiplied with the material,
      // as engine3d's own vertex colours (ARGB, sRGB) are.
      final cs = attrs['COLOR_0'] != null
          ? _numbers(_int(attrs['COLOR_0']))
          : null;
      final cc = cs == null || n == 0 ? 0 : cs.length ~/ n;
      if (cs != null && (cc == 3 || cc == 4)) {
        final to = colors ??= Uint32List(vertices)
          ..fillRange(0, vertices, 0xFFFFFFFF);
        for (var v = 0; v < n; v++) {
          final a = cc == 4
              ? (cs[v * 4 + 3].clamp(0.0, 1.0) * 255).round()
              : 255;
          to[at + v] =
              a << 24 |
              _srgb(cs[v * cc]) << 16 |
              _srgb(cs[v * cc + 1]) << 8 |
              _srgb(cs[v * cc + 2]);
        }
      }
      ps.into(pos, atPos);
      final base = atPos ~/ 3;
      for (var t = 0; t < count; t++) {
        idx[atIdx + t] = (ix == null ? t : ix[t].toInt()) + base;
      }
      final ns = attrs['NORMAL'] != null
          ? _numbers(_int(attrs['NORMAL']))
          : null;
      if (ns != null && ns.length == n * 3) {
        ns.into(nor, at * 3);
      } else {
        // No normals: average the faces around each vertex (with the
        // file's numbers in full).
        final acc = Float64List(n * 3);
        int id(int t) => ix == null ? t : ix[t].toInt();
        for (var t = 0; t + 2 < count; t += 3) {
          final a = id(t), b = id(t + 1), c = id(t + 2);
          final e1 = Vector3(
            ps[b * 3] - ps[a * 3],
            ps[b * 3 + 1] - ps[a * 3 + 1],
            ps[b * 3 + 2] - ps[a * 3 + 2],
          );
          final e2 = Vector3(
            ps[c * 3] - ps[a * 3],
            ps[c * 3 + 1] - ps[a * 3 + 1],
            ps[c * 3 + 2] - ps[a * 3 + 2],
          );
          final fn = e1.cross(e2);
          for (final v in [a, b, c]) {
            acc[v * 3] += fn.x;
            acc[v * 3 + 1] += fn.y;
            acc[v * 3 + 2] += fn.z;
          }
        }
        for (var v = 0; v < n; v++) {
          final l = math.sqrt(
            acc[v * 3] * acc[v * 3] +
                acc[v * 3 + 1] * acc[v * 3 + 1] +
                acc[v * 3 + 2] * acc[v * 3 + 2],
          );
          for (var c = 0; c < 3; c++) {
            nor[(at + v) * 3 + c] = l == 0
                ? (c == 1 ? 1 : 0)
                : acc[v * 3 + c] / l;
          }
        }
      }
      final ts = attrs['TEXCOORD_0'] != null
          ? _numbers(_int(attrs['TEXCOORD_0']))
          : null;
      if (ts != null && ts.length == n * 2) ts.into(uv, at * 2);
      parts.add((
        atIdx ~/ 3,
        count ~/ 3,
        await _material(p['material'] == null ? null : _int(p['material'])),
      ));
      atPos += ps.length;
      at += n;
      atIdx += count;
    }
    final node = Node(
      name: (mesh['name'] as String?) ?? 'mesh',
      mesh: Mesh(
        positions: pos,
        normals: nor,
        uvs: uv,
        indices: idx,
        colors: colors,
      ),
      material: parts.first.$3,
    );
    if (parts.length > 1) {
      node.parts = parts;
    }
    if (joints != null && weights != null) {
      _skinData[node] = (joints, weights);
    }
    return node;
  }

  Future<Node> _node(int i, int depth) async {
    final n = _map(_list(j['nodes'])[i]);
    final node = Node(name: (n['name'] as String?) ?? 'node');
    _nodes[i] = node;
    // (KHR_node_visibility: a node the file has hidden.)
    final shown = _map(_map(n['extensions'])['KHR_node_visibility']);
    if (shown['visible'] == false) node.visible = false;
    // (`extras.layer`: a ground layer under the rest, as a room's floor,
    // terrain, streets and race tracks are drawn: Node.layer.)
    if (_map(n['extras'])['layer'] case final int layer) node.layer = layer;
    // (`extras.depthBias`: Node.depthBias, metres nearer in the depth
    // order; a sky's dome takes its layer's setting back away with it.)
    if (_map(n['extras'])['depthBias'] case final num bias) {
      node.depthBias = bias.toDouble();
    }
    // (`extras.sortGroup`: Node.sortGroup, its triangles drawn truly far
    // to near where they overlap on screen: a far backdrop's rows.)
    if (_map(n['extras'])['sortGroup'] case final int group) {
      node.sortGroup = group;
    }
    final m = _list(n['matrix']);
    if (m.length == 16) {
      final mat = Matrix4.fromList([for (final v in m) (v as num).toDouble()]);
      mat.decompose(node.position, node.rotation, node.scale);
    } else {
      final t = _list(n['translation']),
          r = _list(n['rotation']),
          s = _list(n['scale']);
      double d(Object? v) => (v as num).toDouble();
      if (t.length == 3) {
        node.position = Vector3(d(t[0]), d(t[1]), d(t[2]));
      }
      if (r.length == 4) {
        node.rotation = Quaternion(d(r[0]), d(r[1]), d(r[2]), d(r[3]));
      }
      if (s.length == 3) {
        node.scale = Vector3(d(s[0]), d(s[1]), d(s[2]));
      }
    }
    if (n['mesh'] != null) {
      final mesh = await _mesh(_int(n['mesh']));
      if (mesh != null) {
        // (Drawn as its node's mesh: on its layer, in its sort group, with
        // its depth bias.)
        mesh
          ..layer = node.layer
          ..sortGroup = node.sortGroup
          ..depthBias = node.depthBias;
        node.add(mesh);
        if (n['skin'] != null && _skinData.containsKey(mesh)) {
          _pendingSkins.add((mesh, _int(n['skin'])));
        }
      }
    }
    if (depth < 64) {
      for (final c in _list(n['children'])) {
        node.add(await _node(_int(c), depth + 1));
      }
    }
    return node;
  }

  Future<Node> load(String name) async {
    final root = Node(name: name);
    final scenes = _list(j['scenes']);
    final List roots;
    if (scenes.isNotEmpty) {
      roots = _list(_map(scenes[_int(j['scene'])])['nodes']);
    } else {
      // No scene list: every node that is nobody's child.
      final nodes = _list(j['nodes']);
      final children = {
        for (final n in nodes)
          ..._list(_map(n)['children']).map((e) => _int(e)),
      };
      roots = [
        for (var k = 0; k < nodes.length; k++)
          if (!children.contains(k)) k,
      ];
    }
    for (final r in roots) {
      root.add(await _node(_int(r), 0));
    }
    for (final (meshNode, k) in _pendingSkins) {
      final skin = _map(_list(j['skins'])[k]);
      final jointNodes = [
        for (final ji in _list(skin['joints']))
          _nodes[_int(ji)] ?? Node(name: 'missing'),
      ];
      final ibm = skin['inverseBindMatrices'] != null
          ? _numbers(_int(skin['inverseBindMatrices']))
          : null;
      final inverse = [
        for (var b = 0; b < jointNodes.length; b++)
          ibm != null && ibm.length >= (b + 1) * 16
              ? Matrix4.fromList([for (var k = 0; k < 16; k++) ibm[b * 16 + k]])
              : Matrix4.identity(),
      ];
      final (js, ws) = _skinData[meshNode]!;
      meshNode.skin = Skin(
        joints: jointNodes,
        inverseBind: inverse,
        jointIndices: Uint16List.fromList([
          for (final x in js) x.clamp(0, math.max(0, jointNodes.length - 1)),
        ]),
        weights: ws,
        mesh: meshNode.mesh!,
      );
    }
    return root;
  }

  /// The model's animations (call after [load]).
  Map<String, AnimationClip> animations() {
    final out = <String, AnimationClip>{};
    final anims = _list(j['animations']);
    for (var a = 0; a < anims.length; a++) {
      final anim = _map(anims[a]);
      final samplers = _list(anim['samplers']);
      final channels = <Channel>[];
      for (final ch in _list(anim['channels'])) {
        final c = _map(ch), target = _map(c['target']);
        final node = _nodes[_int(target['node'], -1)];
        final path = switch (target['path']) {
          'translation' => AnimPath.translation,
          'rotation' => AnimPath.rotation,
          'scale' => AnimPath.scale,
          _ => null,
        };
        if (node == null || path == null) {
          continue;
        }
        final smp = _map(samplers[_int(c['sampler'])]);
        final times = _read(_int(smp['input']));
        var values = _read(_int(smp['output']));
        final w = path == AnimPath.rotation ? 4 : 3;
        final interp = smp['interpolation'] as String? ?? 'LINEAR';
        if (interp == 'CUBICSPLINE') {
          // In-tangent, value, out-tangent per key: keep the values.
          final keys = Float32List(times.length * w);
          for (var k = 0; k < times.length; k++) {
            keys.setAll(
              k * w,
              values.sublist((k * 3 + 1) * w, (k * 3 + 2) * w),
            );
          }
          values = keys;
        }
        if (values.length < times.length * w) {
          continue;
        }
        channels.add(
          Channel(node, path, times, values, step: interp == 'STEP'),
        );
      }
      if (channels.isEmpty) {
        continue;
      }
      var name = (anim['name'] as String?) ?? 'animation ${a + 1}';
      while (out.containsKey(name)) {
        name = '$name+';
      }
      out[name] = AnimationClip(name, channels);
    }
    return out;
  }
}
