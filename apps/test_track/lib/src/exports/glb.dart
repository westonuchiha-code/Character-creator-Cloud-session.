/// Reading a creator's .glb for its data and its shapes: the JSON, the
/// extras, where each node is and its triangles. Pure Dart (the game's
/// physics and world reading must run without Flutter); drawing the
/// same file is engine3d's loader's job.
library;

import 'dart:convert';
import 'dart:typed_data';

typedef Json = Map<String, Object?>;

class GlbFile {
  GlbFile._(this.json, this._bin);

  /// Parses a binary glTF ([bytes] of a .glb).
  factory GlbFile.parse(Uint8List bytes) {
    final d = ByteData.sublistView(bytes);
    if (bytes.length < 20 || d.getUint32(0, Endian.little) != 0x46546C67) {
      throw const FormatException('not a .glb file');
    }
    var at = 12;
    Json? json;
    Uint8List? bin;
    while (at + 8 <= bytes.length) {
      final length = d.getUint32(at, Endian.little);
      final type = d.getUint32(at + 4, Endian.little);
      final chunk = Uint8List.sublistView(bytes, at + 8, at + 8 + length);
      if (type == 0x4E4F534A) {
        json = jsonDecode(utf8.decode(chunk)) as Json;
      } else if (type == 0x004E4942) {
        bin = chunk;
      }
      at += 8 + length + (4 - length % 4) % 4;
    }
    if (json == null) throw const FormatException('.glb without JSON');
    return GlbFile._(json, ByteData.sublistView(bin ?? Uint8List(0)));
  }

  final Json json;
  final ByteData _bin;

  /// The file's own extras (what the creators' EXPORTS.md calls the
  /// file extras).
  Json get extras => (json['extras'] as Json?) ?? const {};

  late final List<Json> nodes = _list('nodes');
  late final List<Json> _meshes = _list('meshes');
  late final List<Json> _accessors = _list('accessors');
  late final List<Json> _views = _list('bufferViews');
  late final List<Json> _materials = _list('materials');

  List<Json> _list(String key) =>
      ((json[key] as List?) ?? const []).cast<Json>();

  /// The nodes the scene starts from.
  List<int> get roots {
    final scenes = _list('scenes');
    if (scenes.isEmpty) return const [];
    final scene = scenes[(json['scene'] as int?) ?? 0];
    return ((scene['nodes'] as List?) ?? const []).cast<int>();
  }

  String nameOf(int node) => (nodes[node]['name'] as String?) ?? '';

  Json extrasOf(int node) => (nodes[node]['extras'] as Json?) ?? const {};

  List<int> childrenOf(int node) =>
      ((nodes[node]['children'] as List?) ?? const []).cast<int>();

  /// The first node called [name] (null: none).
  int? nodeNamed(String name) {
    for (var i = 0; i < nodes.length; i++) {
      if (nodes[i]['name'] == name) return i;
    }
    return null;
  }

  /// A node a game does not show as the file stands (a lit lamp, a
  /// look not chosen): `KHR_node_visibility` or `extras.visible` false.
  bool hidden(int node) {
    if (extrasOf(node)['visible'] == false) return true;
    final ext = nodes[node]['extensions'];
    if (ext is Map) {
      final v = ext['KHR_node_visibility'];
      if (v is Map && v['visible'] == false) return true;
    }
    return false;
  }

  /// Picture [image] of the file, as it is in it (PNG).
  Uint8List imageBytes(int image) {
    final v = _views[_list('images')[image]['bufferView']! as int];
    final at = (v['byteOffset'] as int?) ?? 0;
    return Uint8List.fromList(
      Uint8List.sublistView(_bin, at, at + (v['byteLength']! as int)),
    );
  }

  /// Where each node is in the file's space: its 4x4 matrix (column
  /// major, as glTF), its parents' applied.
  late final List<Float64List> worldMatrices = _worldMatrices();

  List<Float64List> _worldMatrices() {
    final out = List<Float64List?>.filled(nodes.length, null);
    void visit(int i, Float64List parent) {
      final m = _multiply(parent, _local(nodes[i]));
      out[i] = m;
      for (final c in childrenOf(i)) {
        visit(c, m);
      }
    }

    final identity = Float64List(16)
      ..[0] = 1
      ..[5] = 1
      ..[10] = 1
      ..[15] = 1;
    for (final r in roots) {
      visit(r, identity);
    }
    return [for (final m in out) m ?? identity];
  }

  /// A node's own place in the file's space.
  (double, double, double) positionOf(int node) {
    final m = worldMatrices[node];
    return (m[12], m[13], m[14]);
  }

  /// Every triangle of [node]'s own mesh (not its children's), in the
  /// file's space: its material's name and its three corners.
  void forEachTriangle(
    int node,
    void Function(
      String material,
      double ax,
      double ay,
      double az,
      double bx,
      double by,
      double bz,
      double cx,
      double cy,
      double cz,
    )
    visit,
  ) {
    final mesh = nodes[node]['mesh'];
    if (mesh is! int) return;
    final m = worldMatrices[node];
    final prims = ((_meshes[mesh]['primitives'] as List?) ?? const [])
        .cast<Json>();
    for (final p in prims) {
      final mode = (p['mode'] as int?) ?? 4;
      if (mode != 4) continue;
      final attributes = p['attributes'] as Json?;
      final pa = attributes?['POSITION'];
      if (pa is! int) continue;
      final pos = _floats(pa, 3);
      // Into the file's space.
      for (var i = 0; i < pos.length; i += 3) {
        final x = pos[i], y = pos[i + 1], z = pos[i + 2];
        pos[i] = m[0] * x + m[4] * y + m[8] * z + m[12];
        pos[i + 1] = m[1] * x + m[5] * y + m[9] * z + m[13];
        pos[i + 2] = m[2] * x + m[6] * y + m[10] * z + m[14];
      }
      final mi = p['material'];
      final material = mi is int
          ? ((_materials[mi]['name'] as String?) ?? '')
          : '';
      final ia = p['indices'];
      final idx = ia is int ? _indices(ia) : null;
      final count = idx?.length ?? pos.length ~/ 3;
      for (var k = 0; k + 2 < count; k += 3) {
        final a = (idx == null ? k : idx[k]) * 3;
        final b = (idx == null ? k + 1 : idx[k + 1]) * 3;
        final c = (idx == null ? k + 2 : idx[k + 2]) * 3;
        visit(
          material,
          pos[a],
          pos[a + 1],
          pos[a + 2],
          pos[b],
          pos[b + 1],
          pos[b + 2],
          pos[c],
          pos[c + 1],
          pos[c + 2],
        );
      }
    }
  }

  (int offset, int stride, int count) _layout(int accessor, int size) {
    final a = _accessors[accessor];
    final v = _views[a['bufferView']! as int];
    final offset =
        ((v['byteOffset'] as int?) ?? 0) + ((a['byteOffset'] as int?) ?? 0);
    final stride = (v['byteStride'] as int?) ?? size;
    return (offset, stride, a['count']! as int);
  }

  /// The binary chunk, as it is in the file.
  Uint8List get bin => Uint8List.sublistView(_bin);

  /// How many accessors the file has.
  int get accessorCount => _accessors.length;

  /// Accessor [i]'s own entry.
  Json accessorInfo(int i) => _accessors[i];

  /// Where accessor [i]'s data lies in [bin] and how long it is, bytes.
  /// Throws when it is not one plain run (a stride wider than its
  /// elements, a sparse one).
  (int offset, int length) accessorRange(int i) {
    final a = _accessors[i];
    final size = accessorElementBytes(a);
    if (a['sparse'] != null || a['bufferView'] is! int) {
      throw FormatException('accessor $i: not a plain list');
    }
    final (offset, stride, count) = _layout(i, size);
    if (stride != size) {
      throw FormatException('accessor $i: interleaved (stride $stride)');
    }
    if (offset + count * size > _bin.lengthInBytes) {
      throw FormatException('accessor $i: runs past the end of the file');
    }
    return (offset, count * size);
  }

  /// Accessor [i]'s data (a view into [bin]).
  Uint8List accessorBytes(int i) {
    final (offset, length) = accessorRange(i);
    return Uint8List.sublistView(_bin, offset, offset + length);
  }

  /// Picture [image]'s `uri` (null: it is inside the file).
  String? imageUri(int image) => _list('images')[image]['uri'] as String?;

  /// A .glb of [json] and [bin].
  static Uint8List encode(Json json, Uint8List bin) {
    final text = utf8.encode(jsonEncode(json));
    final jsonLength = (text.length + 3) & ~3;
    final binLength = (bin.length + 3) & ~3;
    final total = 12 + 8 + jsonLength + (bin.isEmpty ? 0 : 8 + binLength);
    final out = Uint8List(total)
      ..fillRange(20, 20 + jsonLength, 0x20)
      ..setAll(20, text);
    final d = ByteData.sublistView(out)
      ..setUint32(0, 0x46546C67, Endian.little)
      ..setUint32(4, 2, Endian.little)
      ..setUint32(8, total, Endian.little)
      ..setUint32(12, jsonLength, Endian.little)
      ..setUint32(16, 0x4E4F534A, Endian.little);
    if (bin.isNotEmpty) {
      final at = 20 + jsonLength;
      d
        ..setUint32(at, binLength, Endian.little)
        ..setUint32(at + 4, 0x004E4942, Endian.little);
      out.setAll(at + 8, bin);
    }
    return out;
  }

  Float64List _floats(int accessor, int parts) {
    final a = _accessors[accessor];
    if (a['componentType'] != 5126) {
      throw FormatException('accessor $accessor: positions must be floats');
    }
    final (offset, stride, count) = _layout(accessor, parts * 4);
    final out = Float64List(count * parts);
    for (var i = 0; i < count; i++) {
      for (var k = 0; k < parts; k++) {
        out[i * parts + k] = _bin.getFloat32(
          offset + i * stride + k * 4,
          Endian.little,
        );
      }
    }
    return out;
  }

  Uint32List _indices(int accessor) {
    final type = _accessors[accessor]['componentType'];
    final size = switch (type) {
      5121 => 1,
      5123 => 2,
      5125 => 4,
      _ => throw FormatException('accessor $accessor: index type $type'),
    };
    final (offset, stride, count) = _layout(accessor, size);
    final out = Uint32List(count);
    for (var i = 0; i < count; i++) {
      final at = offset + i * stride;
      out[i] = switch (size) {
        1 => _bin.getUint8(at),
        2 => _bin.getUint16(at, Endian.little),
        _ => _bin.getUint32(at, Endian.little),
      };
    }
    return out;
  }
}

Float64List _local(Json node) {
  final m = node['matrix'];
  if (m is List) {
    return Float64List.fromList([for (final v in m) (v as num).toDouble()]);
  }
  double at(Object? list, int i, double otherwise) =>
      list is List ? (list[i] as num).toDouble() : otherwise;
  final t = node['translation'], r = node['rotation'], s = node['scale'];
  final x = at(r, 0, 0), y = at(r, 1, 0), z = at(r, 2, 0), w = at(r, 3, 1);
  final sx = at(s, 0, 1), sy = at(s, 1, 1), sz = at(s, 2, 1);
  return Float64List(16)
    ..[0] = (1 - 2 * (y * y + z * z)) * sx
    ..[1] = 2 * (x * y + z * w) * sx
    ..[2] = 2 * (x * z - y * w) * sx
    ..[4] = 2 * (x * y - z * w) * sy
    ..[5] = (1 - 2 * (x * x + z * z)) * sy
    ..[6] = 2 * (y * z + x * w) * sy
    ..[8] = 2 * (x * z + y * w) * sz
    ..[9] = 2 * (y * z - x * w) * sz
    ..[10] = (1 - 2 * (x * x + y * y)) * sz
    ..[12] = at(t, 0, 0)
    ..[13] = at(t, 1, 0)
    ..[14] = at(t, 2, 0)
    ..[15] = 1;
}

Float64List _multiply(Float64List a, Float64List b) {
  final out = Float64List(16);
  for (var c = 0; c < 4; c++) {
    for (var r = 0; r < 4; r++) {
      var v = 0.0;
      for (var k = 0; k < 4; k++) {
        v += a[k * 4 + r] * b[c * 4 + k];
      }
      out[c * 4 + r] = v;
    }
  }
  return out;
}

/// [v] as a double (a JSON number), or throws naming [what].
double jsonDouble(Object? v, String what) {
  if (v is num) return v.toDouble();
  throw FormatException('$what: expected a number, found $v');
}

/// `[x, y, z]` JSON as three doubles, or throws naming [what].
(double, double, double) jsonXyz(Object? v, String what) {
  if (v is List && v.length >= 3) {
    return (
      (v[0] as num).toDouble(),
      (v[1] as num).toDouble(),
      (v[2] as num).toDouble(),
    );
  }
  throw FormatException('$what: expected [x, y, z], found $v');
}

/// How many bytes one element of accessor entry [a] takes.
int accessorElementBytes(Json a) {
  final part = switch (a['componentType']) {
    5120 || 5121 => 1,
    5122 || 5123 => 2,
    5125 || 5126 => 4,
    final t => throw FormatException('accessor: component type $t'),
  };
  final parts = switch (a['type']) {
    'SCALAR' => 1,
    'VEC2' => 2,
    'VEC3' => 3,
    'VEC4' => 4,
    'MAT2' => 4,
    'MAT3' => 9,
    'MAT4' => 16,
    final t => throw FormatException('accessor: type $t'),
  };
  return part * parts;
}
