/// Whether a rare look keeps its monster's shape.
library;

import 'model.dart';

/// Whether [rare] is [ordinary] in other paint only: the same pieces,
/// corners, texture places, baked light and triangles, on pictures of the
/// same sizes, so a game swaps the pictures and nothing else. (It may have
/// a glow map where the ordinary one has none, or none where it has one.)
bool monsterRareFits(MonsterModel ordinary, MonsterModel rare) {
  final a = ordinary, b = rare;
  if (a.pageSize != b.pageSize ||
      a.glowPageSize != b.glowPageSize ||
      (a.glowPage == null) != (b.glowPage == null) ||
      a.pieces.length != b.pieces.length) {
    return false;
  }
  bool same<T>(List<T>? x, List<T>? y) {
    if (x == null || y == null) return x == y;
    if (x.length != y.length) return false;
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  for (var i = 0; i < a.pieces.length; i++) {
    final p = a.pieces[i], q = b.pieces[i];
    if (p.name != q.name ||
        p.clear != q.clear ||
        p.glow != q.glow ||
        p.joint != q.joint ||
        !same(p.mesh.positions, q.mesh.positions) ||
        !same(p.mesh.uvs, q.mesh.uvs) ||
        !same(p.mesh.indices, q.mesh.indices) ||
        !same(p.mesh.colors, q.mesh.colors)) {
      return false;
    }
  }
  return true;
}
