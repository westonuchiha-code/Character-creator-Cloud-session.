/// Room Creator objects set in a car's back (the cans, snacks, bottles,
/// computers and home things room_kit makes), as they are: each object
/// built by room_kit ([objectPart]; the round small things in its low
/// detail), turned and set in car space, its
/// light baked into its colours as the car's own is, and drawn with its
/// own material (`CarPiece.room`: its colours alone, or room_kit's
/// texture by id). Pieces with the same name and material are one mesh.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart'
    show RoomPart, dimColour, objectPart, roomObjectType;

import '../geometry.dart' show carShade;
import '../model.dart';

/// Room object [id]'s box (object space: standing on y = 0, facing +z)
/// as (min, max), in [state]; kept once worked out.
(Vector3, Vector3) propBox(String id, {Map<String, Object?>? state}) =>
    _boxes['$id$state'] ??= () {
      final lo = Vector3.all(double.infinity);
      final hi = Vector3.all(-double.infinity);
      for (final (_, m, at, _) in _flat(id, state, null)) {
        final p = m.positions;
        for (var i = 0; i + 2 < p.length; i += 3) {
          final v = at.transform3(Vector3(p[i], p[i + 1], p[i + 2]));
          lo.setValues(
            math.min(lo.x, v.x),
            math.min(lo.y, v.y),
            math.min(lo.z, v.z),
          );
          hi.setValues(
            math.max(hi.x, v.x),
            math.max(hi.y, v.y),
            math.max(hi.z, v.z),
          );
        }
      }
      return (lo, hi);
    }();
final _boxes = <String, (Vector3, Vector3)>{};

/// The meshes of room object [id] (what it shows now), each with its
/// material, where it is in the object and how it is turned.
List<(String, Mesh, Matrix4, Quaternion)> _flat(
  String id,
  Map<String, Object?>? state,
  String? colourway, {
  bool low = true,
}) {
  final t = roomObjectType(id);
  if (t == null) throw ArgumentError('No room object $id');
  final out = <(String, Mesh, Matrix4, Quaternion)>[];
  void walk(RoomPart p, Matrix4 parent, Quaternion turn) {
    if (!p.visible || p.stub || p.extras['visible'] == false) return;
    final at = parent.multiplied(
      Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
    );
    final q = turn * p.rotation;
    final m = p.mesh;
    if (m != null && m.indices.isNotEmpty) out.add((p.material, m, at, q));
    for (final c in p.children) {
      walk(c, at, q);
    }
  }

  walk(
    objectPart(t, state: state, colourway: colourway, low: low),
    Matrix4.identity(),
    Quaternion.identity(),
  );
  return out;
}

/// Room materials of the caps on bottles' clear glass.
const _caps = {'tex:sd_crown', 'tex:sd_cap', 'tex:sd_capTop'};

/// Gathers room objects set in a car into pieces: the round small
/// things (cans, bottles, a glass) in room_kit's low detail, about as
/// fine as the car ([low] false: as the Room Creator builds them, for a
/// sheet comparing the two).
class BackProps {
  BackProps({this.low = true});
  final bool low;

  /// The room objects' ids set so far.
  final ids = <String>{};
  final _parts = <(String, String), _Mesh>{};

  /// Room object [id] set with its feet at [at] (car space), turned
  /// [yaw] about up (0: its front, +z, to the car's right), [tip] about
  /// the car's length after (a can on its side), in [state] and
  /// [colourway]; its pieces named [name].
  void put(
    String name,
    String id,
    Vector3 at, {
    double yaw = 0,
    Quaternion? turn,
    Map<String, Object?>? state,
    String? colourway,
    double? clipBelow,
  }) {
    ids.add(id);
    final q = turn ?? Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
    final place = Matrix4.compose(at, q, Vector3.all(1));
    for (final (material, mesh, local, spin) in _flat(
      id,
      state,
      colourway,
      low: low,
    )) {
      final m = place.multiplied(local);
      final r = q * spin;
      // (A light that is off: its dim look, the room's.)
      var key = material, shade = 0xFFFFFFFF;
      if (material == 'dim' || material.startsWith('dim:')) {
        key = material == 'dim' ? 'objects' : 'tex:${material.substring(4)}';
        shade = dimColour;
      } else if (material == 'clear' || material == 'glass') {
        key = 'clear';
      } else if (!material.startsWith('tex:') && !material.startsWith('glow')) {
        key = 'objects';
      }
      (_parts[(name, key)] ??= _Mesh()).add(
        mesh,
        m,
        r,
        shade,
        clipBelow: clipBelow,
        // (A bottle's cap sits on its glass: sorted over it.)
        sortBy: _caps.contains(material)
            ? q.rotated(Vector3(0, 0.02, 0))
            : null,
        lit: !key.startsWith('glow') && key != 'clear',
      );
    }
  }

  /// The pieces: one per name and material (`<name>` for the first,
  /// `<name>.<n>` for each after).
  /// The triangles set so far.
  int get triangles => _parts.values.fold(0, (a, m) => a + m._i.length ~/ 3);

  List<CarPiece> pieces() {
    final out = <CarPiece>[];
    final count = <String, int>{};
    for (final e in _parts.entries) {
      if (e.value.isEmpty) continue;
      final (name, material) = e.key;
      final n = count[name] = (count[name] ?? -1) + 1;
      // (Clear plastic: the car's, its colours the tint.)
      out.add(
        material == 'clear'
            ? CarPiece(
                n == 0 ? name : '$name.$n',
                e.value.build(),
                cabin: true,
                plastic: true,
                tint: 0xFFFFFFFF,
              )
            : CarPiece(
                n == 0 ? name : '$name.$n',
                e.value.build(),
                cabin: true,
                room: material,
              ),
      );
    }
    return out;
  }
}

class _Mesh {
  final _p = <double>[], _n = <double>[], _uv = <double>[];
  final _c = <int>[], _i = <int>[], _s = <double>[];
  var _sorts = false;

  /// [clipBelow]: triangles wholly under it (car space y) are left out
  /// (hidden in what they stand in: bottles in a crate).
  void add(
    Mesh m,
    Matrix4 at,
    Quaternion turn,
    int shade, {
    bool lit = true,
    double? clipBelow,
    Vector3? sortBy,
  }) {
    final base = _p.length ~/ 3;
    final n = m.vertexCount;
    double ch(int c, int s) => (c >> s & 0xFF) / 255;
    for (var i = 0; i < n; i++) {
      final v = at.transform3(
        Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        ),
      );
      final nn = turn.rotated(
        Vector3(m.normals[i * 3], m.normals[i * 3 + 1], m.normals[i * 3 + 2]),
      );
      _p.addAll([v.x, v.y, v.z]);
      _n.addAll([nn.x, nn.y, nn.z]);
      _uv.addAll([m.uvs[i * 2], m.uvs[i * 2 + 1]]);
      final c = m.colors?[i] ?? 0xFFFFFFFF;
      // (The car's light baked in, as the car's own pieces have it.)
      final k = lit ? carShade(nn) : 1.0;
      int one(int s) =>
          (((c >> s) & 0xFF) * k * ch(shade, s)).round().clamp(0, 255);
      _c.add((c & 0xFF000000) | one(16) << 16 | one(8) << 8 | one(0));
    }
    final so = m.sortOffsets;
    if ((so != null || sortBy != null) && !_sorts) {
      _sorts = true;
      // (The triangles before: no offset.)
      _s.addAll(List.filled(_i.length, 0.0));
    }
    for (var t = 0; t < m.triangleCount; t++) {
      final a = m.indices[t * 3], b = m.indices[t * 3 + 1];
      final c = m.indices[t * 3 + 2];
      if (clipBelow != null &&
          [a, b, c].every((v) => _p[(base + v) * 3 + 1] < clipBelow)) {
        continue;
      }
      _i.addAll([base + a, base + b, base + c]);
      if (_sorts) {
        final o = so == null
            ? Vector3.zero()
            : turn.rotated(Vector3(so[t * 3], so[t * 3 + 1], so[t * 3 + 2]));
        if (sortBy != null) o.add(sortBy);
        _s.addAll([o.x, o.y, o.z]);
      }
    }
  }

  bool get isEmpty => _i.isEmpty;

  /// The mesh, its points only those its triangles use (the rest were
  /// left out under a clip).
  Mesh build() {
    final keep = <int, int>{};
    final p = <double>[], n = <double>[], uv = <double>[];
    final c = <int>[], idx = <int>[];
    for (final i in _i) {
      idx.add(
        keep[i] ??= () {
          p.addAll(_p.sublist(i * 3, i * 3 + 3));
          n.addAll(_n.sublist(i * 3, i * 3 + 3));
          uv.addAll(_uv.sublist(i * 2, i * 2 + 2));
          c.add(_c[i]);
          return keep.length;
        }(),
      );
    }
    return Mesh(
      positions: Float32List.fromList(p),
      normals: Float32List.fromList(n),
      uvs: Float32List.fromList(uv),
      indices: Uint32List.fromList(idx),
      colors: Uint32List.fromList(c),
      sortOffsets: _sorts ? Float32List.fromList(_s) : null,
    );
  }
}
