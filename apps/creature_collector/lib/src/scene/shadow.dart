/// The soft shadow somebody stands in: the lighting pack's round blot,
/// multiplied into the floor under them.
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

const shadowFile = 'lighting/shadow_blots.png';

/// A shadow [wide] by [deep] metres, to go in the thing's own node (at its
/// feet: it moves and turns with it). [blots] is [shadowFile]: four blots
/// one under the other, the top one round and soft.
Node shadowUnder(ui.Image blots, double wide, double deep) {
  const n = 4, lift = 0.02;
  final edge = 0.5 / blots.width;
  final pos = <double>[], uvs = <double>[], idx = <int>[];
  for (var j = 0; j <= n; j++) {
    for (var i = 0; i <= n; i++) {
      pos.addAll([(i / n - 0.5) * wide, lift, (j / n - 0.5) * deep]);
      uvs.addAll([
        edge + i / n * (1 - 2 * edge),
        (edge + j / n * (1 - 2 * edge)) / 4,
      ]);
      if (i == n || j == n) continue;
      final a = j * (n + 1) + i, c = a + n + 1;
      idx.addAll([a, c, a + 1, a + 1, c, c + 1]);
    }
  }
  return Node(
    name: 'shadow',
    mesh: Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList([
        for (var i = 0; i < pos.length ~/ 3; i++) ...[0, 1, 0],
      ]),
      uvs: Float32List.fromList(uvs),
      indices: Uint32List.fromList(idx),
    ),
    material: Surface(
      texture: blots,
      lit: false,
      clear: const Clear(tint: 0.7, cover: 0, edge: 0, shine: 0),
      name: 'shadow',
    ),
  );
}
