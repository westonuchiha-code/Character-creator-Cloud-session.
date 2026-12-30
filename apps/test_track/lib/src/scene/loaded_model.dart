/// A [PreparedModel] with its pictures on, as nodes for a scene.
library;

import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'prepared.dart';

class LoadedModel {
  LoadedModel._(this.nodes, this._pictures);

  /// Decodes the pictures (the engine does it off the UI thread) and
  /// makes a node a mesh. The game draws in the clean look, so every
  /// picture is drawn smooth, whatever look its file was saved in.
  static Future<LoadedModel> from(PreparedModel m) async {
    final keys = m.pictures.keys.toList();
    final images = await Future.wait([
      for (final k in keys) imageFromBytes(m.pictures[k]!),
    ]);
    final byKey = Map.fromIterables(keys, images);
    for (final (i, s) in m.surfaces.indexed) {
      s
        ..texture = byKey[m.pictureOf[i]]
        ..crisp = false;
    }
    return LoadedModel._([
      for (final p in m.meshes)
        (
          mesh: p,
          node: Node(
            name: p.group,
            mesh: p.mesh,
            material: m.surfaces[p.surface],
            layer: p.layer,
            depthBias: p.depthBias,
            sortGroup: p.sortGroup,
          ),
        ),
    ], images);
  }

  final List<({PreparedMesh mesh, Node node})> nodes;
  final List<ui.Image> _pictures;

  void dispose() => _pictures.forEach(releaseImage);
}
