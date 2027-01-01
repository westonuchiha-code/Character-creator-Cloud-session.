// The size data every creator's export writes (EXPORTS.md, "Size"): the
// thing's box in metres, in the file's own axes, as two keys in the
// file's extras (and in its sidecar, where it has one):
//
//   'size':   [x, y, z]                   width, height, depth (max - min)
//   'bounds': {'min': [x, y, z], 'max': [x, y, z]}
//
// One writer ([ExportBox]) so every creator writes it the same way.
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Matrix4, Quaternion, Vector3;

import 'glb_design.dart' show glbJson;

double _round(double v) => (v * 10000).round() / 10000;

/// A box grown point by point, written as the exports' `size` and
/// `bounds` ([toJson]).
class ExportBox {
  final List<double> min = [double.infinity, double.infinity, double.infinity];
  final List<double> max = [
    -double.infinity,
    -double.infinity,
    -double.infinity,
  ];

  bool get isEmpty => min[0] > max[0];

  /// Width (x), height (y) and depth (z); zeros when empty.
  List<double> get size => [
    for (var a = 0; a < 3; a++) isEmpty ? 0.0 : max[a] - min[a],
  ];

  void add(double x, double y, double z) {
    if (x < min[0]) min[0] = x;
    if (y < min[1]) min[1] = y;
    if (z < min[2]) min[2] = z;
    if (x > max[0]) max[0] = x;
    if (y > max[1]) max[1] = y;
    if (z > max[2]) max[2] = z;
  }

  /// Every point of flat [positions] (x, y, z, x, y, z...), moved by
  /// [offset] if given.
  void addPositions(List<double> positions, [Vector3? offset]) {
    final ox = offset?.x ?? 0, oy = offset?.y ?? 0, oz = offset?.z ?? 0;
    for (var i = 0; i + 2 < positions.length; i += 3) {
      add(positions[i] + ox, positions[i + 1] + oy, positions[i + 2] + oz);
    }
  }

  /// A box given as `[minX, minY, minZ, maxX, maxY, maxZ]` (a mesh's
  /// `bounds`), moved by [offset] if given.
  void addBox(List<double> b, [Vector3? offset]) {
    if (b.length < 6 || b[0] > b[3]) return;
    final ox = offset?.x ?? 0, oy = offset?.y ?? 0, oz = offset?.z ?? 0;
    add(b[0] + ox, b[1] + oy, b[2] + oz);
    add(b[3] + ox, b[4] + oy, b[5] + oz);
  }

  /// The `size` and `bounds` keys (metres, to 0.1 mm), to spread into
  /// a file's extras.
  Map<String, Object?> toJson() {
    final lo = isEmpty ? const [0.0, 0.0, 0.0] : min;
    final hi = isEmpty ? const [0.0, 0.0, 0.0] : max;
    return {
      'size': [for (final v in size) _round(v)],
      'bounds': {
        'min': [for (final v in lo) _round(v)],
        'max': [for (final v in hi) _round(v)],
      },
    };
  }
}

/// Every export faces +Z (EXPORTS.md, "Forward"). Rides and vehicles are
/// built nose +X (their right side +Z); their exports turn them a quarter
/// turn about +Y on the way out, so the nose points +Z and the right side
/// -X, as a character's does. This is that turn for one point or
/// direction: +X becomes +Z, +Z becomes -X.
List<double> turnNoseXToZ(double x, double y, double z) => [-z, y, x];

/// [turnNoseXToZ] for flat x, y, z triples (positions or normals).
Float32List turnNoseXToZList(Float32List xyz) {
  final out = Float32List(xyz.length);
  for (var i = 0; i + 2 < xyz.length; i += 3) {
    out[i] = -xyz[i + 2];
    out[i + 1] = xyz[i + 1];
    out[i + 2] = xyz[i];
  }
  return out;
}

/// The `(min, max)` of an export's `bounds` value: the standard
/// `{min: [x, y, z], max: [x, y, z]}`, or the flat
/// `[minX, minY, minZ, maxX, maxY, maxZ]` that weapons and equipment
/// wrote before 2026-12-15. Null when it is neither.
(List<double>, List<double>)? readExportBounds(Object? bounds) {
  List<double>? v3(Object? v) =>
      v is List && v.length == 3 && v.every((e) => e is num)
      ? [for (final e in v) (e as num).toDouble()]
      : null;
  if (bounds is Map) {
    final lo = v3(bounds['min']), hi = v3(bounds['max']);
    return lo == null || hi == null ? null : (lo, hi);
  }
  if (bounds is List && bounds.length == 6 && bounds.every((e) => e is num)) {
    final f = [for (final e in bounds) (e as num).toDouble()];
    return (f.sublist(0, 3), f.sublist(3));
  }
  return null;
}

/// What a .glb's meshes really reach, read from its POSITION data with
/// every node's translation, rotation and scale (skinned meshes in their
/// bind pose, where the exports' vertices already are). Nodes whose
/// extras [skip] answers true for are left out, with what is under them;
/// so is the shadow on the ground (`extras.shadow`), no part of a thing.
/// (For checking the exports' `size` and `bounds`.)
ExportBox glbMeshBox(
  Uint8List glb, {
  bool Function(Map<String, Object?> extras)? skip,
}) {
  final json = glbJson(glb)!;
  final bd = ByteData.sublistView(glb);
  final jsonLen = bd.getUint32(12, Endian.little);
  final binStart = 20 + jsonLen + 8;
  final nodes = (json['nodes'] as List).cast<Map<String, Object?>>();
  final meshes = (json['meshes'] as List? ?? const []).cast<Map>();
  final accessors = (json['accessors'] as List? ?? const []).cast<Map>();
  final views = (json['bufferViews'] as List? ?? const []).cast<Map>();
  final box = ExportBox();

  List<double> floats(List<Object?>? v, List<double> fallback) =>
      v == null ? fallback : [for (final e in v) (e as num).toDouble()];

  void walk(int index, Matrix4 parent) {
    final n = nodes[index];
    final extras = n['extras'];
    if (extras is Map && extras['shadow'] == true) return;
    if (skip != null && extras is Map && skip(extras.cast())) return;
    final t = floats(n['translation'] as List?, const [0, 0, 0]);
    final r = floats(n['rotation'] as List?, const [0, 0, 0, 1]);
    final s = floats(n['scale'] as List?, const [1, 1, 1]);
    final local = Matrix4.compose(
      Vector3(t[0], t[1], t[2]),
      Quaternion(r[0], r[1], r[2], r[3]),
      Vector3(s[0], s[1], s[2]),
    );
    // (A skinned mesh's own node transform is ignored by glTF.)
    final world = n['skin'] != null ? Matrix4.identity() : parent * local;
    if (n['mesh'] case final int mi) {
      for (final p in (meshes[mi]['primitives'] as List).cast<Map>()) {
        final a = accessors[(p['attributes'] as Map)['POSITION'] as int];
        final v = views[a['bufferView'] as int];
        final off =
            binStart +
            ((v['byteOffset'] as int?) ?? 0) +
            ((a['byteOffset'] as int?) ?? 0);
        final count = a['count'] as int;
        final stride = (v['byteStride'] as int?) ?? 12;
        for (var i = 0; i < count; i++) {
          final o = off + i * stride;
          final q = world.transform3(
            Vector3(
              bd.getFloat32(o, Endian.little),
              bd.getFloat32(o + 4, Endian.little),
              bd.getFloat32(o + 8, Endian.little),
            ),
          );
          box.add(q.x, q.y, q.z);
        }
      }
    }
    for (final k in (n['children'] as List? ?? const []).cast<int>()) {
      walk(k, n['skin'] != null ? parent : world);
    }
  }

  final scene = (json['scenes'] as List)[(json['scene'] as int?) ?? 0] as Map;
  for (final r in (scene['nodes'] as List).cast<int>()) {
    walk(r, Matrix4.identity());
  }
  return box;
}

/// [b] as text, for test messages: `0.4120 x 1.6230 x 0.2810 m`.
String exportSizeText(ExportBox b) =>
    '${b.size.map((v) => v.toStringAsFixed(4)).join(' x ')} m';
