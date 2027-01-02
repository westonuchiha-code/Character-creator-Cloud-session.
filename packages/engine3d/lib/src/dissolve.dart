import 'dart:math' as math;
import 'dart:typed_data';

import 'package:vector_math/vector_math_64.dart';

import 'mesh.dart';
import 'scene.dart';

/// A model appearing (or going) piece by piece: every triangle under a
/// node gets a key from 0 to 1, and [apply] shows the triangles whose key
/// is behind a front, draws a band just behind the front in a glowing
/// colour and leaves the rest out (a summoned monster materialising out of
/// its cloud: vfx_kit's `Reveal` gives the keys and the front).
///
/// Works on plain and skinned meshes (the band follows the skin: it shares
/// the mesh's corners) and with either renderer. Meshes with several
/// materials ([Node.parts]) are left whole. Call [apply] every frame while
/// it runs, and [restore] (or apply a front past every key) when done.
class Dissolve {
  /// Keys every triangle under [root] by [key], from where the triangle's
  /// middle sits in [root]'s own space at the moment: `height` 0 at the
  /// lowest middle to 1 at the highest, `out` 0 at the middle of the
  /// model's ground plan to 1 at the farthest, `random` 0..1, fixed for
  /// the triangle, and `depth` 0 at the back (the lowest z) to 1 at the
  /// front (the highest: the way a model faces). Meshes of nodes [skip]
  /// picks are left whole and out of the measuring (a blob shadow under
  /// the model). With [parts], meshes with several materials are worked
  /// on too, each triangle staying in its own material.
  Dissolve(
    this.root, {
    required double Function(
      double height,
      double out,
      double random,
      double depth,
    )
    key,
    bool Function(Node node)? skip,
    bool parts = false,
  }) {
    final worlds = <Node, Matrix4>{};
    // Middles first (root space), to find the model's extent.
    final middles = <Float32List>[];
    final found = <Node>[];
    void walk(Node n, Matrix4 parent) {
      final world = n == root ? Matrix4.identity() : parent * n.local;
      worlds[n] = world;
      final mesh = n.mesh;
      if (mesh != null &&
          (parts || n.parts == null) &&
          mesh.triangleCount > 0 &&
          !(skip?.call(n) ?? false)) {
        final p = n.skin?.bindPositions ?? mesh.positions;
        final idx = mesh.indices;
        final m = Float32List(mesh.triangleCount * 3);
        final v = Vector3.zero();
        for (var t = 0; t < mesh.triangleCount; t++) {
          v.setZero();
          for (var k = 0; k < 3; k++) {
            final i = idx[t * 3 + k] * 3;
            v.x += p[i];
            v.y += p[i + 1];
            v.z += p[i + 2];
          }
          v.scale(1 / 3);
          // (A skinned mesh's corners are in its node's space too.)
          world.transform3(v);
          m[t * 3] = v.x;
          m[t * 3 + 1] = v.y;
          m[t * 3 + 2] = v.z;
        }
        middles.add(m);
        found.add(n);
      }
      for (final c in List.of(n.children)) {
        walk(c, world);
      }
    }

    walk(root, Matrix4.identity());
    var lo = double.infinity, hi = -double.infinity;
    var minX = double.infinity, maxX = -double.infinity;
    var minZ = double.infinity, maxZ = -double.infinity;
    for (final m in middles) {
      for (var i = 0; i < m.length; i += 3) {
        lo = math.min(lo, m[i + 1]);
        hi = math.max(hi, m[i + 1]);
        minX = math.min(minX, m[i]);
        maxX = math.max(maxX, m[i]);
        minZ = math.min(minZ, m[i + 2]);
        maxZ = math.max(maxZ, m[i + 2]);
      }
    }
    final cx = (minX + maxX) / 2, cz = (minZ + maxZ) / 2;
    var far = 0.0;
    for (final m in middles) {
      for (var i = 0; i < m.length; i += 3) {
        far = math.max(far, _len(m[i] - cx, m[i + 2] - cz));
      }
    }
    final tall = math.max(hi - lo, 1e-6);
    final long = math.max(maxZ - minZ, 1e-6);
    far = math.max(far, 1e-6);
    for (final (j, n) in found.indexed) {
      final m = middles[j];
      final keys = Float32List(m.length ~/ 3);
      for (var t = 0; t < keys.length; t++) {
        keys[t] = key(
          (m[t * 3 + 1] - lo) / tall,
          _len(m[t * 3] - cx, m[t * 3 + 2] - cz) / far,
          _random(j, t),
          (m[t * 3 + 2] - minZ) / long,
        );
      }
      _pieces.add(_Piece(n, n.mesh!, keys));
    }
  }

  final Node root;
  final _pieces = <_Piece>[];
  static final _none = Surface();

  /// How many meshes it works on.
  int get meshCount => _pieces.length;

  /// Shows the triangles with a key below `front - band`, draws those from
  /// there up to [front] in [edge] (unlit, its colour) and leaves the rest
  /// out. [edgeOf] gives the band's material for a mesh from the mesh's
  /// own (so a band can keep the model's texture under a colour) in place
  /// of [edge]. The parts of the band within [rim] of its two ends (the
  /// front, and where it meets what is still shown) are drawn in [rimEdge]
  /// instead: the bright lines of it.
  void apply({
    required double front,
    required double band,
    required Surface edge,
    Surface Function(Surface? own)? edgeOf,
    double rim = 0,
    Surface? rimEdge,
  }) {
    if (rimEdge == null) rim = 0;
    for (final p in _pieces) {
      final shown = <int>[], glow = <int>[], lead = <int>[];
      final so = p.mesh.sortOffsets;
      final shownSort = <double>[],
          glowSort = <double>[],
          leadSort = <double>[];
      // (By material: what is shown of each stays in it.)
      final left = <(int, int, Surface)>[];
      for (final (start, count, material)
          in p.parts ?? [(0, p.keys.length, p.node.material ?? _none)]) {
        final before = shown.length ~/ 3;
        for (var t = start; t < start + count && t < p.keys.length; t++) {
          final k = p.keys[t];
          if (k >= front) continue;
          final into = k < front - band
              ? shown
              : k >= front - rim || (band < 1 && k < front - band + rim)
              ? lead
              : glow;
          into.addAll(p.mesh.indices.sublist(t * 3, t * 3 + 3));
          if (so != null) {
            (into == glow
                    ? glowSort
                    : into == lead
                    ? leadSort
                    : shownSort)
                .addAll(so.sublist(t * 3, t * 3 + 3));
          }
        }
        final n = shown.length ~/ 3 - before;
        if (n > 0) left.add((before, n, material));
      }
      if (glow.isEmpty &&
          lead.isEmpty &&
          shown.length == p.mesh.indices.length) {
        p.node.mesh = p.mesh;
        if (p.parts != null) p.node.parts = p.parts;
      } else {
        p.node.mesh = _withIndices(
          p.mesh,
          shown,
          so == null ? null : shownSort,
        );
        if (p.parts != null) {
          // (One part or none: drawn in its own material, as a mesh
          // with one.)
          p.node
            ..parts = left.length > 1 ? left : null
            ..material = left.isEmpty ? p.material : left.first.$3;
        }
      }
      for (final (g, idx, sort, material) in [
        (p.edgeNode, glow, glowSort, edgeOf?.call(p.material) ?? edge),
        if (rimEdge != null) (p.rimNode, lead, leadSort, rimEdge),
      ]) {
        if (idx.isEmpty) {
          g.visible = false;
        } else {
          g
            ..visible = true
            ..mesh = _withIndices(p.mesh, idx, so == null ? null : sort)
            ..material = material
            ..skin = p.node.skin
            ..sortGroup = p.node.sortGroup
            ..depthBias = p.node.depthBias
            ..layer = p.node.layer;
          if (!p.node.children.contains(g)) p.node.add(g);
        }
      }
      if (rimEdge == null) p.rimNode.visible = false;
    }
  }

  /// Puts every mesh back whole and takes the band away.
  void restore() {
    for (final p in _pieces) {
      p.node.mesh = p.mesh;
      if (p.parts != null) {
        p.node
          ..parts = p.parts
          ..material = p.material;
      }
      p.node.children.remove(p.edgeNode);
      p.node.children.remove(p.rimNode);
    }
  }

  static Mesh _withIndices(Mesh m, List<int> idx, List<double>? sort) => Mesh(
    positions: m.positions,
    normals: m.normals,
    uvs: m.uvs,
    colors: m.colors,
    indices: Uint32List.fromList(idx),
    sortOffsets: sort == null ? null : Float32List.fromList(sort),
  );

  static double _len(double x, double z) => math.sqrt(x * x + z * z);

  /// A fixed random number 0..1 for triangle [t] of mesh [j].
  static double _random(int j, int t) {
    var h = (j * 73856093) ^ (t * 19349663) ^ 0x5bd1e995;
    h = (h ^ (h >> 13)) * 0x5bd1e995 & 0x7fffffff;
    h ^= h >> 15;
    return (h & 0xffff) / 0xffff;
  }
}

class _Piece {
  _Piece(this.node, this.mesh, this.keys)
    : parts = node.parts,
      material = node.material;
  final Node node;
  final Mesh mesh;
  final Float32List keys;

  /// Its materials by triangle range (null: one), and its own.
  final List<(int, int, Surface)>? parts;
  final Surface? material;

  /// The glowing band: a child of [node] (its space), sharing its corners.
  final edgeNode = Node(name: 'dissolveEdge');

  /// The leading line of it.
  final rimNode = Node(name: 'dissolveRim');
}
