/// A level drawn from the creators' files: the yard round it and a copy
/// of a piece for every square that holds one.
library;

import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../sim/level.dart';

/// Another one of [n], sharing its shapes and textures.
Node copyOf(Node n) => Node(
  name: n.name,
  mesh: n.mesh,
  material: n.material,
  position: n.position.clone(),
  rotation: n.rotation.clone(),
  scale: n.scale.clone(),
  visible: n.visible,
  layer: n.layer,
  depthBias: n.depthBias,
  sortGroup: n.sortGroup,
  sortSlack: n.sortSlack,
  children: [for (final c in n.children) copyOf(c)],
);

Node? nodeNamed(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (nodeNamed(c, name) case final found?) return found;
  }
  return null;
}

class Board {
  Board._(this._yard, this._pieces, this.sky);

  static Future<Board> load(Uint8List yard, Uint8List pieces) async {
    final sky = GlbFile.parse(yard).extras['sky'];
    return Board._(
      (await loadGltfModel(yard, name: 'yard')).node,
      (await loadGltfModel(pieces, name: 'pieces')).node,
      sky is String && sky.length == 7
          ? 0xFF000000 | int.parse(sky.substring(1), radix: 16)
          : null,
    );
  }

  final Node _yard, _pieces;
  final int? sky;

  /// The middle of [s] in the yard (metres; the level's middle is 0, 0).
  static Vector3 placeOf(LevelRules r, Spot s) =>
      Vector3(s.x - (r.width - 1) / 2, 0, s.z - (r.depth - 1) / 2);

  Node piece(String type, Vector3 at) {
    final n = copyOf(nodeNamed(_pieces, 'obj_${type}1')!);
    n.position = at;
    return n;
  }

  Node build(Level l) {
    final r = l.rules;
    final out = <Node>[_yard];
    for (var z = -1; z <= l.depth; z++) {
      for (var x = -1; x <= l.width; x++) {
        final s = (x: x, z: z);
        final what = switch (l.at(s)) {
          Cell.hard => 'dwPushBlock',
          Cell.soft =>
            (x * 7 + z * 13 + l.seed) % 4 == 0 ? 'vgBarrel' : 'tkCrate',
          Cell.floor => l.cores.contains(s) ? 'dwCrystalSwitch' : null,
        };
        if (what != null) out.add(piece(what, placeOf(r, s)));
      }
    }
    return Node(name: 'level', children: out);
  }

  /// The sky goes along with the camera (as its file asks).
  void follow(Camera c) =>
      nodeNamed(_yard, 'area_sky')?.position = c.position.clone();
}
