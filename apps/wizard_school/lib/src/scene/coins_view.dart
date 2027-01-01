/// The coins as they are drawn: the Item Creator's, turning.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../sim/pickups.dart';

/// A coin is 3 cm wide; lying about in the game, this wide.
const _shownWide = {'coin': 0.42, 'coinRare': 0.5};

class CoinsView {
  CoinsView._(this._nodes);

  static Future<CoinsView> load(
    Map<String, Uint8List> files,
    List<Pickup> coins,
  ) async {
    final models = <String, (Node, double, double)>{};
    for (final MapEntry(key: kind, value: bytes) in files.entries) {
      final size = (GlbFile.parse(bytes).extras['size']! as List).cast<num>();
      models[kind] = (
        await loadGltf(bytes, name: kind),
        size[0].toDouble(),
        size[1].toDouble(),
      );
    }
    // (Bright whichever way they are turned: they are to be seen.)
    for (final (model, _, _) in models.values) {
      model.visit(Matrix4.identity(), (n, _) => n.material?.lit = false);
    }
    return CoinsView._([
      for (final c in coins)
        () {
          final (model, wide, high) = models[c.kind]!;
          final k = _shownWide[c.kind]! / wide;
          // (It turns round its own middle.)
          final at = copyNode(model)..position = Vector3(0, -high / 2 * k, 0);
          at.scale = Vector3.all(k);
          return (c, Node(name: c.kind, children: [at]));
        }(),
    ]);
  }

  final List<(Pickup, Node)> _nodes;
  late final Node root = Node(
    name: 'coins',
    children: [for (final (_, n) in _nodes) n],
  );
  double _time = 0;

  /// [yaw]: which way the camera looks. They swing to and fro before it and
  /// so never show it only their edge.
  void advance(double dt, [double yaw = 0]) {
    _time += dt;
    for (final (i, (c, n)) in _nodes.indexed) {
      n
        ..visible = !c.taken && c.inside == null
        ..position = Vector3(c.x, c.y + math.sin(_time * 2.4 + i) * 0.05, c.z)
        ..rotation = Quaternion.axisAngle(
          Vector3(0, 1, 0),
          yaw + math.sin(_time * 2.6 + i * 0.5) * 0.85,
        );
    }
  }
}

/// The same model again: its own nodes, the meshes shared.
Node copyNode(Node n) => Node(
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
  children: [for (final c in n.children) copyNode(c)],
)..parts = n.parts;
