/// A creator's .glb made ready to draw, off the UI thread: engine3d's
/// own loader reads it, then the meshes that stand still are joined, one
/// per material (and per square of ground for an area), so a frame takes
/// tens of draw calls instead of hundreds and what is out of view can be
/// left out. Nothing of the look changes: the same triangles, colours,
/// pictures and layers, less the triangles with no area.
///
/// Pictures cannot be decoded in the background: they come along as the
/// file's PNG bytes and `loaded_model.dart` puts them on.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';

/// One mesh to draw: which [group] of the model it is in, its surface,
/// and the box round it.
class PreparedMesh {
  PreparedMesh({
    required this.group,
    required this.surface,
    required this.layer,
    required this.mesh,
    required this.box,
    this.depthBias = 0,
    this.sortGroup = 0,
    this.node,
  });

  final String group;

  /// Its place in [PreparedModel.surfaces].
  final int surface;
  final int layer;
  final Mesh mesh;

  /// (minX, minY, minZ, maxX, maxY, maxZ).
  final List<double> box;

  /// Its node's place in the depth order, as the file has it (kept
  /// only when asked: [prepareModel]'s `keepOrder`).
  final double depthBias;
  final int sortGroup;

  /// The one node it was, triangle for triangle as its file has it
  /// ([prepareModel]'s `entire`); null: joined.
  final String? node;
}

class PreparedModel {
  PreparedModel(
    this.surfaces,
    this.pictureOf,
    this.pictures,
    this.meshes, {
    this.pictureFiles = const {},
  });

  final List<Surface> surfaces;

  /// Each surface's picture, as a place in [pictures] (null: none).
  final List<int?> pictureOf;

  /// The pictures used, as the file has them (PNG).
  final Map<int, Uint8List> pictures;

  /// The pictures kept beside the file instead (a world's tiles: a
  /// picture's `uri`), by their place in the file.
  final Map<int, String> pictureFiles;
  final List<PreparedMesh> meshes;

  int get triangles => meshes.fold(0, (n, m) => n + m.mesh.triangleCount);
}

/// Where a node's mesh goes: the group it is joined into, and the node
/// whose own space that group is in (null: the file's).
typedef Placing = ({String group, int? origin});

/// Reads [bytes] (parsed already as [glb]). [place] says where each
/// node's mesh goes, or null to leave it out; it is told whether the
/// file hides the node. [cell]: meshes are split into squares this wide
/// (metres), each with its own box. [keepOrder]: meshes whose nodes differ
/// in `depthBias` or `sortGroup` stay apart and keep them (a sky, a far
/// backdrop). [whole]: the nodes that are never split into squares, and
/// keep their order (an area's own sky and backdrop, all round it). [maxVertices]: a joined mesh that has reached this many is
/// closed and another begun (so no single mesh is too big to hand to the
/// graphics card in one frame). [entire]: the nodes that stay a mesh of
/// their own with every triangle in its place, so that a list of triangles
/// in the file finds them (guardrails that break).
Future<PreparedModel> prepareModel(
  GlbFile glb,
  Uint8List bytes, {
  required Placing? Function(int node, bool hidden) place,
  double? cell,
  bool keepOrder = false,
  bool Function(int node)? whole,
  bool Function(int node)? entire,
  int? maxVertices,
}) async {
  final model = await loadGltf(_numbered(glb, bytes));
  final surfaces = <Surface>[];
  final surfaceAt = Map<Surface, int>.identity();
  final buckets = <(String, int, int, int, int, double, int, int), _Bucket>{};
  final alone = <(String, int, int, int), _Bucket>{};
  final serials = <(String, int, int, int, int, double, int), int>{};

  void emit(Node n, int layer, int index, Placing to) {
    final mesh = n.mesh!;
    final one = whole?.call(index) ?? false;
    final ordered = keepOrder || one;
    final m = to.origin == null
        ? glb.worldMatrices[index]
        : _under(glb.worldMatrices[index], glb.worldMatrices[to.origin!]);
    final parts = n.parts ?? [(0, mesh.triangleCount, n.material!)];
    for (final (start, count, surface) in parts) {
      final s = surfaceAt[surface] ??= () {
        surfaces.add(surface);
        return surfaces.length - 1;
      }();
      if (entire?.call(index) ?? false) {
        final b = alone[(to.group, s, layer, index)] ??= _Bucket();
        _join(mesh, start, count, m, null, (_, _) => b, null, true);
        continue;
      }
      _Bucket bucket(int cx, int cz) {
        final key = (
          to.group,
          s,
          layer,
          cx,
          cz,
          ordered ? n.depthBias : 0.0,
          ordered ? n.sortGroup : 0,
        );
        var serial = serials[key] ?? 0;
        var b =
            buckets[(
                  key.$1,
                  key.$2,
                  key.$3,
                  key.$4,
                  key.$5,
                  key.$6,
                  key.$7,
                  serial,
                )] ??=
                _Bucket();
        if (maxVertices != null && b._vertices >= maxVertices) {
          serials[key] = ++serial;
          b =
              buckets[(
                    key.$1,
                    key.$2,
                    key.$3,
                    key.$4,
                    key.$5,
                    key.$6,
                    key.$7,
                    serial,
                  )] =
                  _Bucket();
        }
        return b;
      }

      _join(mesh, start, count, m, one ? null : cell, bucket, maxVertices);
    }
  }

  void walk(Node n, int index, bool hidden) {
    // (The loader hangs a node's mesh under it as a child of its own.)
    final own = int.tryParse(n.name);
    final at = own ?? index;
    final hides = hidden || (own != null && glb.hidden(own));
    if (n.mesh != null && at >= 0) {
      final to = place(at, hides);
      if (to != null) emit(n, n.layer, at, to);
    }
    for (final c in n.children) {
      walk(c, at, hides);
    }
  }

  walk(model, -1, false);

  // The surfaces' own names back, and the picture each is drawn with.
  final materials = ((glb.json['materials'] as List?) ?? const []).cast<Json>();
  final textures = ((glb.json['textures'] as List?) ?? const []).cast<Json>();
  final pictureOf = <int?>[];
  final pictures = <int, Uint8List>{};
  final pictureFiles = <int, String>{};
  for (final s in surfaces) {
    final i = int.tryParse(s.name);
    int? picture;
    if (i != null) {
      final m = materials[i];
      s.name = (m['name'] as String?) ?? '';
      final pbr = m['pbrMetallicRoughness'] as Json?;
      final texture = (pbr?['baseColorTexture'] as Json?)?['index'];
      if (texture is int) picture = textures[texture]['source'] as int?;
      if (picture != null) {
        final uri = glb.imageUri(picture);
        if (uri != null) {
          pictureFiles[picture] = uri;
        } else {
          pictures[picture] ??= glb.imageBytes(picture);
        }
      }
    }
    pictureOf.add(picture);
  }

  final meshes = [
    for (final e in buckets.entries)
      if (e.value.count > 0)
        PreparedMesh(
          group: e.key.$1,
          surface: e.key.$2,
          layer: e.key.$3,
          mesh: e.value.build(),
          box: e.value.box,
          depthBias: e.key.$6,
          sortGroup: e.key.$7,
        ),
    for (final e in alone.entries)
      PreparedMesh(
        group: e.key.$1,
        surface: e.key.$2,
        layer: e.key.$3,
        mesh: e.value.build(),
        box: e.value.box,
        node: glb.nameOf(e.key.$4),
      ),
  ];
  return PreparedModel(
    surfaces,
    pictureOf,
    pictures,
    meshes,
    pictureFiles: pictureFiles,
  );
}

/// The file again with its nodes and materials named by their place in
/// it (so what the loader makes can be found again) and its pictures
/// left out.
Uint8List _numbered(GlbFile glb, Uint8List bytes) {
  final j = Map<String, Object?>.of(glb.json)..remove('extras');
  List<Json> named(String key) => [
    for (final (i, v) in ((j[key] as List?) ?? const []).indexed)
      {...(v as Json), 'name': '$i'},
  ];
  j['nodes'] = named('nodes');
  j['materials'] = named('materials');
  j['meshes'] = [
    for (final m in ((j['meshes'] as List?) ?? const []))
      {...(m as Json), 'name': ''},
  ];
  j['images'] = [
    for (final _ in ((j['images'] as List?) ?? const [])) <String, Object?>{},
  ];
  final text = utf8.encode(jsonEncode(j));
  final jsonLength = (text.length + 3) & ~3;
  final binAt = 20 + ByteData.sublistView(bytes).getUint32(12, Endian.little);
  final out = Uint8List(20 + jsonLength + bytes.length - binAt)
    ..fillRange(20, 20 + jsonLength, 0x20)
    ..setAll(20, text)
    ..setRange(
      20 + jsonLength,
      20 + jsonLength + bytes.length - binAt,
      bytes,
      binAt,
    );
  ByteData.sublistView(out)
    ..setUint32(0, 0x46546C67, Endian.little)
    ..setUint32(4, 2, Endian.little)
    ..setUint32(8, out.length, Endian.little)
    ..setUint32(12, jsonLength, Endian.little)
    ..setUint32(16, 0x4E4F534A, Endian.little);
  return out;
}

/// The matrix [m] seen from the space of [origin].
Float64List _under(Float64List m, Float64List origin) {
  final inverse = Matrix4.fromList(origin)..invert();
  return Float64List.fromList(
    (inverse * Matrix4.fromList(m) as Matrix4).storage,
  );
}

/// Adds triangles [start]..[start]+[count] of [mesh], moved by [m], to
/// the bucket of the square each is in.
void _join(
  Mesh mesh,
  int start,
  int count,
  Float64List m,
  double? cell,
  _Bucket Function(int cx, int cz) bucket, [
  int? maxVertices,
  bool every = false,
]) {
  final p = mesh.positions, nm = mesh.normals, uv = mesh.uvs;
  final idx = mesh.indices, colors = mesh.colors;
  final n = mesh.vertexCount;
  final at = Float64List(n * 3);
  final moved = Uint8List(n);
  final remap = <_Bucket, Int32List>{};
  _Bucket? last;
  var lastX = 0, lastZ = 0;
  late Int32List map;

  void move(int v) {
    if (moved[v] != 0) return;
    moved[v] = 1;
    final x = p[v * 3], y = p[v * 3 + 1], z = p[v * 3 + 2];
    at[v * 3] = m[0] * x + m[4] * y + m[8] * z + m[12];
    at[v * 3 + 1] = m[1] * x + m[5] * y + m[9] * z + m[13];
    at[v * 3 + 2] = m[2] * x + m[6] * y + m[10] * z + m[14];
  }

  for (var t = start; t < start + count; t++) {
    final a = idx[t * 3], b = idx[t * 3 + 1], c = idx[t * 3 + 2];
    move(a);
    move(b);
    move(c);
    final ux = at[b * 3] - at[a * 3],
        uy = at[b * 3 + 1] - at[a * 3 + 1],
        uz = at[b * 3 + 2] - at[a * 3 + 2];
    final wx = at[c * 3] - at[a * 3],
        wy = at[c * 3 + 1] - at[a * 3 + 1],
        wz = at[c * 3 + 2] - at[a * 3 + 2];
    final kx = uy * wz - uz * wy,
        ky = uz * wx - ux * wz,
        kz = ux * wy - uy * wx;
    // (No area: never drawn.)
    if (!every && kx * kx + ky * ky + kz * kz < 1e-16) continue;
    var cx = 0, cz = 0;
    if (cell != null) {
      cx = ((at[a * 3] + at[b * 3] + at[c * 3]) / 3 / cell).floor();
      cz = ((at[a * 3 + 2] + at[b * 3 + 2] + at[c * 3 + 2]) / 3 / cell).floor();
    }
    if (last == null ||
        cx != lastX ||
        cz != lastZ ||
        (maxVertices != null && last._vertices >= maxVertices)) {
      last = bucket(cx, cz);
      lastX = cx;
      lastZ = cz;
      map = remap[last] ??= Int32List(n)..fillRange(0, n, -1);
    }
    final to = last;
    int corner(int v) {
      final have = map[v];
      if (have >= 0) return have;
      final x = nm[v * 3], y = nm[v * 3 + 1], z = nm[v * 3 + 2];
      final nx = m[0] * x + m[4] * y + m[8] * z;
      final ny = m[1] * x + m[5] * y + m[9] * z;
      final nz = m[2] * x + m[6] * y + m[10] * z;
      final l = math.max(1e-12, math.sqrt(nx * nx + ny * ny + nz * nz));
      return map[v] = to.vertex(
        at[v * 3],
        at[v * 3 + 1],
        at[v * 3 + 2],
        nx / l,
        ny / l,
        nz / l,
        uv[v * 2],
        uv[v * 2 + 1],
        colors == null ? 0xFFFFFFFF : colors[v],
      );
    }

    to.triangle(corner(a), corner(b), corner(c));
  }
}

/// A joined mesh growing.
class _Bucket {
  Float32List _v = Float32List(8 * 64);
  Uint32List _c = Uint32List(64), _i = Uint32List(3 * 64);
  int _vertices = 0, count = 0;
  final box = [
    double.infinity,
    double.infinity,
    double.infinity,
    double.negativeInfinity,
    double.negativeInfinity,
    double.negativeInfinity,
  ];

  int vertex(
    double x,
    double y,
    double z,
    double nx,
    double ny,
    double nz,
    double u,
    double v,
    int color,
  ) {
    if (_vertices == _c.length) {
      _v = Float32List(_v.length * 2)..setAll(0, _v);
      _c = Uint32List(_c.length * 2)..setAll(0, _c);
    }
    final o = _vertices * 8;
    _v[o] = x;
    _v[o + 1] = y;
    _v[o + 2] = z;
    _v[o + 3] = nx;
    _v[o + 4] = ny;
    _v[o + 5] = nz;
    _v[o + 6] = u;
    _v[o + 7] = v;
    _c[_vertices] = color;
    if (x < box[0]) box[0] = x;
    if (y < box[1]) box[1] = y;
    if (z < box[2]) box[2] = z;
    if (x > box[3]) box[3] = x;
    if (y > box[4]) box[4] = y;
    if (z > box[5]) box[5] = z;
    return _vertices++;
  }

  void triangle(int a, int b, int c) {
    if (count * 3 == _i.length) {
      _i = Uint32List(_i.length * 2)..setAll(0, _i);
    }
    _i[count * 3] = a;
    _i[count * 3 + 1] = b;
    _i[count * 3 + 2] = c;
    count++;
  }

  Mesh build() {
    final n = _vertices;
    final p = Float32List(n * 3), nm = Float32List(n * 3);
    final uv = Float32List(n * 2);
    for (var i = 0; i < n; i++) {
      final o = i * 8;
      p[i * 3] = _v[o];
      p[i * 3 + 1] = _v[o + 1];
      p[i * 3 + 2] = _v[o + 2];
      nm[i * 3] = _v[o + 3];
      nm[i * 3 + 1] = _v[o + 4];
      nm[i * 3 + 2] = _v[o + 5];
      uv[i * 2] = _v[o + 6];
      uv[i * 2 + 1] = _v[o + 7];
    }
    return Mesh(
      positions: p,
      normals: nm,
      uvs: uv,
      indices: _i.sublist(0, count * 3),
      colors: _c.sublist(0, n),
    );
  }
}
