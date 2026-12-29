/// Which piece of a mesh each of its triangles is (a guardrail's
/// sections, rails.dart), kept beside the mesh while it is made lighter
/// (street_merge.dart) and cut into tiles (world_export.dart), so an
/// export can say which triangles are whose.
library;

import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

/// Each triangle's piece ([of], -1: none), and each piece's group's place
/// on the ground ([at], by [groupOf]): a group goes to one tile whole.
class MeshTags {
  MeshTags(this.of, this.at);
  final Int32List of;
  final Map<int, (double, double)> at;

  /// A group's pieces: its own number times [parts], and up. (A rail's
  /// posts are set along its track's middle: inside a tight bend there are
  /// a dozen and more to one section.)
  static const parts = 64;
  static int groupOf(int tag) => tag ~/ parts;

  static final _all = Expando<MeshTags>('mesh tags');
  static MeshTags? on(Mesh? m) => m == null ? null : _all[m];
  static void put(Mesh m, MeshTags tags) {
    assert(tags.of.length == m.triangleCount);
    _all[m] = tags;
  }

  /// Where each piece's triangles are in the list: (first, count); a
  /// piece's triangles always follow one another.
  Map<int, (int, int)> get ranges {
    final out = <int, (int, int)>{};
    for (var t = 0; t < of.length; t++) {
      final k = of[t];
      if (k < 0) continue;
      final r = out[k];
      assert(r == null || r.$1 + r.$2 == t, 'piece $k is in two places');
      out[k] = r == null ? (t, 1) : (r.$1, r.$2 + 1);
    }
    return out;
  }
}
