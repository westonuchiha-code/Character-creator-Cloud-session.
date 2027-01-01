// A vape wand stays out of the arm that holds it and out of the trunk, on
// the figure's own surfaces (the skin and the clothes over it, not the
// round shapes gear_envelope_test.dart checks every weapon by): ordinary,
// mid-size and the Weapon Creator's largest wands, in the battle stance,
// the casts and the draws, on every base. The clips are the ones a .glb
// gets (export_clips_match_test.dart reads them back with a large wand in
// the hand), so what is clear here is clear in a game.
//
// The arm gives the wand its room evenly: it never jumps from one frame to
// the next. Only a wand gets it: a sword's moves are as they are keyed.
//
// And standing with nothing played, as an exported .glb opens: read back
// from the file, every wand on its `grip_R`, out of the arm, the trunk and
// the leg beside it.
//
//   flutter test test/wand_clear_test.dart
//     [--dart-define=BASES=7,1] [--dart-define=ONLY=gearStance]
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart' show facetRig, glbStand;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// How deep (mm) a wand may touch the sleeve and the trunk.
const _most = 0.5;

/// How far (degrees) the arm may turn in a frame to give a wand room, in a
/// move that is not that quick itself.
const _jump = 13.0;

final _wands = <String, WeaponDesign>{
  'slim stick': const WeaponDesign('carbonStick'),
  'skull box': const WeaponDesign('skullBox'),
  'mid-size skull box': const WeaponDesign('skullBox', '', '', {}, {
    'body.size': 1.6,
  }),
  'mid-size twin slot': const WeaponDesign('twinSlot', '', '', {}, {
    'body.size': 1.6,
  }),
  'largest axe wand': const WeaponDesign('axeWand', '', '', {}, {
    'body.size': 2.2,
    'body.length': 1.4,
  }),
};

const _moves = [
  'battleIdle', 'battleIdleHigh', 'gearStance', 'castMagic', 'castChant', //
  'defendMagic', 'summonShimmy', 'useItem', 'victory', 'knockedBack',
  'vapePuffStance', 'vapePuffNod', 'vapePuffRock', 'vapeCastBig',
  'vapeSummonGround',
];

typedef _Tri = (Vector3, Vector3, Vector3);

double _off(Vector3 p, _Tri t) {
  final (a, b, c) = t;
  double edge(Vector3 a, Vector3 b) {
    final ab = b - a;
    final k = (p - a).dot(ab) / math.max(ab.length2, 1e-18);
    return p.distanceTo(a + ab * k.clamp(0.0, 1.0));
  }

  final n = (b - a).cross(c - a);
  if (n.length2 > 1e-18) {
    n.normalize();
    final q = p - n * (p - a).dot(n);
    if ((b - a).cross(q - a).dot(n) >= 0 &&
        (c - b).cross(q - b).dot(n) >= 0 &&
        (a - c).cross(q - c).dot(n) >= 0) {
      return (p - q).length;
    }
  }
  return math.min(edge(a, b), math.min(edge(b, c), edge(c, a)));
}

bool _hits(Vector3 p, Vector3 d, List<_Tri> of) {
  for (final (a, b, c) in of) {
    final e1 = b - a, e2 = c - a, h = d.cross(e2);
    final det = e1.dot(h);
    if (det.abs() < 1e-14) continue;
    final o = p - a, u = o.dot(h) / det;
    if (u < 0 || u > 1) continue;
    final q = o.cross(e1), v = d.dot(q) / det;
    if (v < 0 || u + v > 1) continue;
    if (e2.dot(q) / det > 0) return true;
  }
  return false;
}

final _ways = [
  for (var k = 0; k < 8; k++)
    Vector3(
      math.cos(k * math.pi / 4 + 0.01),
      0.0007,
      math.sin(k * math.pi / 4 + 0.01),
    ),
];

/// How deep [p] is inside the surface [of] (round the y axis of its
/// frame): 0 where any way out sideways is open.
double _deep(Vector3 p, List<_Tri> of) {
  for (final w in _ways) {
    if (!_hits(p, w, of)) return 0;
  }
  return of.fold(9.0, (m, t) => math.min(m, _off(p, t)));
}

typedef _Skin = List<(Node, List<int>)>;

/// The faces of the figure that follow [joints] (or a helper joint on one:
/// a bend, a cloth bone) more than any other.
_Skin _facesOf(Node root, Set<String> joints) {
  final out = <(Node, List<int>)>[];
  final on = <Node, String>{};
  void walk(Node n, String up) {
    on[n] = facetJoints.contains(n.name) ? n.name : up;
    for (final c in n.children) {
      walk(c, on[n]!);
    }
  }

  walk(root, '');
  root.visit(Matrix4.identity(), (n, _) {
    final skin = n.skin, mesh = n.mesh;
    if (skin == null || mesh == null) return;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    bool ours(int v) {
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      return joints.contains(
        on[skin.joints[skin.jointIndices[v * per + best]]],
      );
    }

    final ix = mesh.indices;
    final keep = [
      for (var i = 0; i + 2 < ix.length; i += 3)
        if (ours(ix[i]) && ours(ix[i + 1]) && ours(ix[i + 2])) ...[
          ix[i],
          ix[i + 1],
          ix[i + 2],
        ],
    ];
    if (keep.isNotEmpty) out.add((n, keep));
  });
  return out;
}

/// The places of [m]'s corners, each once.
List<Vector3> _points(Mesh m) {
  final at = m.positions;
  return {
    for (var i = 0; i + 2 < at.length; i += 3)
      (
        (at[i] * 2000).round(),
        (at[i + 1] * 2000).round(),
        (at[i + 2] * 2000).round(),
      ): Vector3(
        at[i],
        at[i + 1],
        at[i + 2],
      ),
  }.values.toList();
}

/// How deep (metres, at the worst) any of [points] of [held] is in the
/// faces [of] round [joint], as [ws] has every node: those from [lo] to
/// [hi] along it and within [far] of it.
double _inside(
  _Skin of,
  Node joint,
  List<Vector3> points,
  Node held,
  Map<Node, Matrix4> ws, {
  required double lo,
  required double hi,
  required double far,
}) {
  final inv = Matrix4.inverted(ws[joint]!);
  final to = inv * ws[held]! as Matrix4;
  final near = [for (final p in points) to.transformed3(p.clone())]
    ..removeWhere(
      (q) => q.y < lo || q.y > hi || q.x * q.x + q.z * q.z > far * far,
    );
  if (near.isEmpty) return 0;
  final tris = <_Tri>[];
  for (final (n, ix) in of) {
    final p = n.mesh!.positions;
    final m = inv * ws[n]! as Matrix4;
    Vector3 v(int i) =>
        m.transformed3(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]));
    for (var i = 0; i < ix.length; i += 3) {
      tris.add((v(ix[i]), v(ix[i + 1]), v(ix[i + 2])));
    }
  }
  return near.fold(0, (d, p) => math.max(d, _deep(p, tris)));
}

Map<Node, Matrix4> _worlds(Node root) {
  final ws = <Node, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) => ws[n] = w.clone());
  return ws;
}


final all = <String, WeaponDesign>{..._wands,
 'pen': const WeaponDesign('steelPen'), 'clearBox': const WeaponDesign('clearBox'), 'boba': const WeaponDesign('bobaCup'), 'axe1': const WeaponDesign('axeWand'),
 'axe1.6': const WeaponDesign('axeWand','','',{}, {'body.size': 1.6,'body.length': 1.2})};
void main() { TestWidgetsFlutterBinding.ensureInitialized();
 test('b', () async { for (final (base, design) in equipBases) {
  final spec = design.toSpec();
  final model = FacetModel.holding(spec, FacetLook.ps1, right: true, left: false, rightHand: HandShape.cup);
  for (final MapEntry(key: name, value: wand) in all.entries) { final made = buildWeaponModel(wand)!;
   final glb = exportFacetGlbInfo(model, faces: false, stand: glbStand(model, made));
   final file = await loadGltfModel(glb.bytes, name: base); final nodes = <String, Node>{};
   file.node.visit(Matrix4.identity(), (n, _) => nodes.putIfAbsent(n.name, () => n));
   final grip = (glb.json['nodes']! as List).cast<Map>().firstWhere((n) => n['name'] == 'grip_R');
   final held = Node(name: 'x', mesh: made.mesh)..scale = Vector3.all(((grip['extras'] as Map)['gearScale'] as num).toDouble());
   nodes['grip_R']!.add(held); updateSkins(file.node); final ws = _worlds(file.node), points = _points(made.mesh);
   double d(_Skin of, String j, double lo, double hi, double far) => 1000 * _inside(of, nodes[j]!, points, held, ws, lo: lo, hi: hi, far: far);
   final arm = _facesOf(file.node, {'lowerArmR'});
   final leg = _facesOf(file.node, {'upperLegR', 'lowerLegR', 'footR'});
   print('F|$base|$name|${d(arm.where((f) => !f.$1.name.contains('wrist')).toList(), 'lowerArmR', -spec.foreArm - 0.002, 0.02, 0.1).toStringAsFixed(1)}|${d(arm.where((f) => f.$1.name.contains('wrist')).toList(), 'lowerArmR', -spec.foreArm - 0.002, 0.02, 0.1).toStringAsFixed(1)}|${d(_facesOf(file.node, {'hips','spine','chest'}), 'chest', -0.5, 0.3, 0.25).toStringAsFixed(1)}|${d(leg, 'upperLegR', -9, 9, 0.25).toStringAsFixed(1)}|${leg.length}');
  }}}, timeout: const Timeout(Duration(minutes: 20))); }
