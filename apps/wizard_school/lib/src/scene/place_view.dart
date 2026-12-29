/// A place of the game read from the Room Creator's export: what is
/// drawn, what is solid, where she starts, its sky.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../sim/solids.dart';

/// Something in a place that breaks (a crate): its node, which part of
/// the solids it is, and the middle of it.
class Breakable {
  Breakable(this.node, this.part, this.x, this.y, this.z);
  final String node;
  final int part;
  final double x, y, z;
}

/// The solid part of a place's file (nothing drawn: pure data).
class PlaceData {
  PlaceData(
    this.solids,
    this.startX,
    this.startZ,
    this.startFacing,
    this.extras,
    this.breakables,
  );

  factory PlaceData.read(Uint8List bytes) {
    final glb = GlbFile.parse(bytes);
    final solids = Solids();
    var x = 0.0, z = 0.0, facing = 0.0;
    // Which part each node is of: those that break are their own.
    final parts = <int, int>{};
    final names = <String>[];
    void own(int node, int part) {
      parts[node] = part;
      for (final c in glb.childrenOf(node)) {
        own(c, part);
      }
    }

    for (final b in (glb.extras['breakables'] as List?) ?? const []) {
      final name = (b as Json)['node']! as String;
      names.add(name);
      own(glb.nodeNamed(name)!, names.length);
    }
    final tops = List.filled(names.length, double.negativeInfinity);
    for (var i = 0; i < glb.nodes.length; i++) {
      final e = glb.extrasOf(i);
      if (e['mark'] == 'start') {
        final p = glb.positionOf(i);
        x = p.$1;
        z = p.$3;
        final f = (e['facing']! as List).cast<num>();
        facing = math.atan2(f[0], f[1]);
      }
      // Raised blocks are solid all through, as the file lists them, however
      // their drawn faces meet.
      for (final l in (e['landforms'] as List?) ?? const []) {
        final f = l as Json;
        if (f['kind'] != 'level' || f['edge'] != 'wall') continue;
        final r = (f['rect']! as List).cast<num>();
        final top = (f['height']! as num).toDouble();
        solids.box(
          r[0].toDouble(),
          math.min(0, top) - 1,
          r[1].toDouble(),
          r[2].toDouble(),
          top,
          r[3].toDouble(),
        );
      }
      // (The sky is not solid, nor is what the file hides.)
      if (e['sky'] != null || glb.hidden(i)) continue;
      final part = parts[i] ?? 0;
      // (A shadow painted on the ground is nothing to stand on.)
      if (glb.nameOf(i).endsWith('_shadow')) continue;
      solids.part = part;
      glb.forEachTriangle(i, (_, ax, ay, az, bx, by, bz, cx, cy, cz) {
        solids.add(ax, ay, az, bx, by, bz, cx, cy, cz);
        if (part > 0) {
          tops[part - 1] = [tops[part - 1], ay, by, cy].reduce(math.max);
        }
      });
    }
    solids.part = 0;
    final breakables = [
      for (final (k, name) in names.indexed)
        () {
          final (bx, by, bz) = glb.positionOf(glb.nodeNamed(name)!);
          return Breakable(name, k + 1, bx, (by + tops[k]) / 2, bz);
        }(),
    ];
    return PlaceData(solids, x, z, facing, glb.extras, breakables);
  }

  final Solids solids;
  final double startX, startZ, startFacing;
  final Json extras;
  final List<Breakable> breakables;
}

class PlaceView {
  PlaceView(this.data, this.root) : _skies = [] {
    root.visit(Matrix4.identity(), (n, _) {
      if (n.name == 'area_sky') _skies.add(n);
    });
  }

  static Future<PlaceView> load(Uint8List bytes) async =>
      PlaceView(PlaceData.read(bytes), await loadGltf(bytes, name: 'place'));

  final PlaceData data;
  final Node root;
  final List<Node> _skies;

  /// Broken: no longer drawn, no longer solid.
  void smash(Breakable b) {
    root.find(b.node)?.visible = false;
    data.solids.gone.add(b.part);
  }

  void light(Scene scene) {
    final sky = data.extras['sky'];
    if (sky is String && sky.length == 7) {
      scene.sky = 0xFF000000 | int.parse(sky.substring(1), radix: 16);
    }
  }

  /// The sky goes along with the camera (as its file asks).
  void follow(Camera c) {
    for (final s in _skies) {
      s.position = c.position.clone();
    }
  }
}
