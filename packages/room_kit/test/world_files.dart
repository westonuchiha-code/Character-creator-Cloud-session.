// What the world file tests share (WORLD_FORMAT.md): a world written
// into memory, and its files read back.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:room_kit/room_kit.dart';

/// A world's files in memory, by their paths. [merge] false (the tests
/// of how an area is cut look at each of its nodes): every mesh on its
/// own node.
class WorldFiles {
  WorldFiles(
    RoomDesign d, {
    int tileSize = worldTileSize,
    List<String>? times,
    bool weatherApart = true,
    bool merge = false,
    FacetLook look = FacetLook.ps1,
  }) {
    map = exportRoomWorld(
      d,
      tileSize: tileSize,
      times: times,
      weatherApart: weatherApart,
      merge: merge,
      look: look,
      write: (path, bytes) {
        if (files.containsKey(path)) throw StateError('$path written twice');
        files[path] = bytes;
      },
      read: (path) => files[path]!,
    );
  }

  final files = <String, Uint8List>{};
  late final Map<String, Object?> map;

  List<Map<String, Object?>> get tiles =>
      (map['tiles']! as List).cast<Map<String, Object?>>();

  Map<String, Object?> tile(String id) =>
      tiles.firstWhere((t) => t['id'] == id);

  Uint8List glb(String id) => files['tiles/$id.glb']!;

  /// Tile [id]'s wet weather file, if it has one.
  Uint8List? wet(String id) => files['tiles/$id.wet.glb'];

  /// Every mesh of tile [id]: its own file's and its wet weather file's.
  List<ReadMesh> meshes(String id) => [
    ...readMeshes(glb(id)),
    if (wet(id) case final w?) ...readMeshes(w),
  ];

  /// Every node's name of tile [id], in its own file and its wet
  /// weather file (a node over wet parts is in both).
  Set<String> nodeNames(String id) => {
    for (final f in [glb(id), ?wet(id)])
      for (final n in jsonOf(f)['nodes']! as List)
        (n as Map)['name']! as String,
  };

  int get tileSize => map['tileSize']! as int;
}

/// One mesh of a .glb as its node has it: the node's name, its place
/// under the file's root, and its lists.
class ReadMesh {
  ReadMesh(
    this.node,
    this.top,
    this.material,
    this.positions,
    this.normals,
    this.uvs,
    this.colours,
    this.indices,
    this.colourAccessor,
    this.hidden,
  );
  final String node, top, material;
  final Float32List positions, normals, uvs;
  final Uint16List colours;
  final List<int> indices;
  final int colourAccessor;
  final bool hidden;

  int get triangles => indices.length ~/ 3;

  /// The area of its triangles, square metres.
  double get area {
    var sum = 0.0;
    for (var t = 0; t + 2 < indices.length; t += 3) {
      final a = indices[t] * 3, b = indices[t + 1] * 3, c = indices[t + 2] * 3;
      final ux = positions[b] - positions[a],
          uy = positions[b + 1] - positions[a + 1],
          uz = positions[b + 2] - positions[a + 2];
      final vx = positions[c] - positions[a],
          vy = positions[c + 1] - positions[a + 1],
          vz = positions[c + 2] - positions[a + 2];
      final x = uy * vz - uz * vy, y = uz * vx - ux * vz, z = ux * vy - uy * vx;
      sum += 0.5 * math.sqrt(x * x + y * y + z * z);
    }
    return sum;
  }
}

Uint8List _bytes(Map<String, Object?> json, Uint8List bin, int accessor) {
  final a = (json['accessors']! as List)[accessor] as Map;
  final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
  final from = v['byteOffset'] as int? ?? 0;
  // (A copy, so the lists start on their own bytes' boundary.)
  return Uint8List.fromList(
    Uint8List.sublistView(bin, from, from + (v['byteLength'] as int)),
  );
}

/// Every mesh of [glb], each under the name of the root's child it is
/// in ([ReadMesh.top]), its points moved by the unturned nodes over it
/// (a turned node's are left as they are: only counted).
List<ReadMesh> readMeshes(Uint8List glb) {
  final (json, bin) = worldGlbParts(glb);
  final nodes = (json['nodes'] as List? ?? const []).cast<Map>();
  final meshes = (json['meshes'] as List? ?? const []).cast<Map>();
  final materials = (json['materials'] as List? ?? const []).cast<Map>();
  final out = <ReadMesh>[];
  if (nodes.isEmpty) return out;
  final root =
      (((json['scenes']! as List)[json['scene'] as int] as Map)['nodes']
                  as List)
              .first
          as int;
  void walk(int i, String? top, double x, double y, double z, bool hidden) {
    final n = nodes[i];
    final t = (n['translation'] as List?)?.cast<num>();
    if (i != root && t != null) {
      x += t[0];
      y += t[1];
      z += t[2];
    }
    final off = hidden || (n['extras'] as Map?)?['visible'] == false;
    final name = n['name'] as String;
    if (n['mesh'] case final int m) {
      final p = (meshes[m]['primitives'] as List).first as Map;
      final at = p['attributes'] as Map;
      final pos = Float32List.sublistView(
        _bytes(json, bin, at['POSITION'] as int),
      );
      for (var k = 0; k < pos.length; k += 3) {
        pos[k] += x;
        pos[k + 1] += y;
        pos[k + 2] += z;
      }
      final ia = (json['accessors']! as List)[p['indices'] as int] as Map;
      final ib = _bytes(json, bin, p['indices'] as int);
      out.add(
        ReadMesh(
          name,
          top ?? name,
          materials[p['material'] as int]['name'] as String,
          pos,
          Float32List.sublistView(_bytes(json, bin, at['NORMAL'] as int)),
          Float32List.sublistView(_bytes(json, bin, at['TEXCOORD_0'] as int)),
          Uint16List.sublistView(_bytes(json, bin, at['COLOR_0'] as int)),
          ia['componentType'] == 5125
              ? Uint32List.sublistView(ib)
              : Uint16List.sublistView(ib),
          at['COLOR_0'] as int,
          off,
        ),
      );
    }
    for (final c in (n['children'] as List? ?? const []).cast<int>()) {
      walk(c, i == root ? nodes[c]['name'] as String : top, x, y, z, off);
    }
  }

  walk(root, null, 0, 0, 0, false);
  return out;
}

/// Whether a root's child of this name is a thing (whole in one tile),
/// not something cut on the tiles' edges.
bool isThing(String top) =>
    top.startsWith('obj_') ||
    top.startsWith('building_') ||
    top.startsWith('puddle_') ||
    top.startsWith('mark_') ||
    top.startsWith('lining_') ||
    top.endsWith('_shadow');

/// The JSON of [glb].
Map<String, Object?> jsonOf(Uint8List glb) => worldGlbParts(glb).$1;

/// The JSON of a UTF-8 file.
Object? jsonFile(Uint8List bytes) => jsonDecode(utf8.decode(bytes));
