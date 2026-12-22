// Hand shapes a character can switch between with no rebuild: the hands
// taken out of the body's mesh, each shape ([facetHandShapes]) a mesh of
// its own on each side, skinned as the body's hand is. The stage shows
// one per side (`FacetCharacter.setHandShape`); a .glb carries them all
// (`hand_export.dart`; EXPORTS.md, Hands). Nothing is animated.
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Mesh;

import 'body.dart' show HandShape, Tex, buildHand;
import 'character.dart' show FacetModel;
import 'mesh.dart';

/// The hand shapes a character's .glb carries, on each side.
const facetHandShapes = [HandShape.open, HandShape.fist, HandShape.claw];

/// One hand shape on one side, its own mesh (the stage's hand nodes and
/// the .glb's `mesh_hand_<side>_<shape>`).
class FacetHandMesh {
  FacetHandMesh(this.side, this.shape, this.mesh, {required this.shown});

  /// 'L' or 'R'.
  final String side;
  final HandShape shape;
  final FacetMesh mesh;

  /// Whether it is the character's own (shown at rest: [FacetModel.handL],
  /// [FacetModel.handR]).
  final bool shown;

  String get meshName => 'mesh_hand_${side}_${shape.name}';
}

/// A triangle's corners as a key (their exact float32 values).
String _triangleKey(Float32List p, Uint32List idx, int t) => [
  for (var c = 0; c < 3; c++)
    for (var a = 0; a < 3; a++) p[idx[t * 3 + c] * 3 + a],
].join(',');

/// Every hand shape of [model] on each side, and its 'body' without its
/// own hands; null if its hands cannot be found in the body as built
/// (then the body is used as it is).
(List<FacetHandMesh>, FacetMesh)? splitFacetHands(
  FacetModel model,
  FacetMesh body,
) {
  final hands = <FacetHandMesh>[];
  final own = <String>{};
  var ownTriangles = 0;
  for (final (side, s) in const [(1.0, 'L'), (-1.0, 'R')]) {
    final mine = s == 'L' ? model.handL : model.handR;
    if (!facetHandShapes.contains(mine)) return null;
    for (final shape in facetHandShapes) {
      final b = FacetBuilder(Tex.page.toDouble());
      buildHand(b, model.spec, side, shape: shape);
      final fm = b.build();
      hands.add(FacetHandMesh(s, shape, fm, shown: shape == mine));
      if (shape != mine) continue;
      for (var t = 0; t < fm.mesh.triangleCount; t++) {
        own.add(_triangleKey(fm.mesh.positions, fm.mesh.indices, t));
      }
      ownTriangles += fm.mesh.triangleCount;
    }
  }
  final m = body.mesh;
  final keep = <int>[];
  var dropped = 0;
  for (var t = 0; t < m.triangleCount; t++) {
    if (own.contains(_triangleKey(m.positions, m.indices, t))) {
      dropped++;
    } else {
      keep.add(t);
    }
  }
  if (dropped != ownTriangles) return null;
  return (hands, keepFacetTriangles(body, keep));
}

/// [fm] with only the triangles [keep], its corners renumbered.
FacetMesh keepFacetTriangles(FacetMesh fm, List<int> keep) {
  final m = fm.mesh;
  final newOf = <int, int>{};
  final order = <int>[];
  final idx = Uint32List(keep.length * 3);
  for (final (k, t) in keep.indexed) {
    for (var c = 0; c < 3; c++) {
      final v = m.indices[t * 3 + c];
      idx[k * 3 + c] = newOf.putIfAbsent(v, () {
        order.add(v);
        return order.length - 1;
      });
    }
  }
  final n = order.length;
  Float32List pick(Float32List from, int w) {
    final out = Float32List(n * w);
    for (final (i, v) in order.indexed) {
      for (var a = 0; a < w; a++) {
        out[i * w + a] = from[v * w + a];
      }
    }
    return out;
  }

  final colors = m.colors == null
      ? null
      : Uint32List.fromList([for (final v in order) m.colors![v]]);
  final joints = Uint16List(n * 4);
  for (final (i, v) in order.indexed) {
    for (var a = 0; a < 4; a++) {
      joints[i * 4 + a] = fm.joints[v * 4 + a];
    }
  }
  final sort = m.sortOffsets;
  final cloth = fm.cloth;
  final hangs = fm.hangs;
  return FacetMesh(
    Mesh(
      positions: pick(m.positions, 3),
      normals: pick(m.normals, 3),
      uvs: pick(m.uvs, 2),
      indices: idx,
      colors: colors,
      sortOffsets: sort == null
          ? null
          : Float32List.fromList([
              for (final t in keep) ...[
                sort[t * 3],
                sort[t * 3 + 1],
                sort[t * 3 + 2],
              ],
            ]),
    ),
    joints,
    pick(fm.weights, 4),
    hangs: hangs == null
        ? null
        : Uint8List.fromList([for (final v in order) hangs[v]]),
    cloth: cloth == null
        ? null
        : Int16List.fromList([
            for (final v in order)
              for (var a = 0; a < 4; a++) cloth[v * 4 + a],
          ]),
  );
}
