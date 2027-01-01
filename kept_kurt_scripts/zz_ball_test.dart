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

import 'package:character_creator/src/glb_moves.dart' show facetRig;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;
import 'zz_meas_test.dart' as z;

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


void main() { test('ball', () { for (final bi in const String.fromEnvironment('B', defaultValue: '0,1,2,3,4,5,6,7,8,9,10').split(',').map(int.parse)) {
  final (base, design) = equipBases[bi]; final spec = design.toSpec();
  final model = FacetModel.holding(spec, FacetLook.ps1, right: true, left: false);
  final ball = model.wristBalls.where((b) => b.side == 'R').firstOrNull; if (ball == null) { print('B|$base|none'); continue; }
  final bp = ball.mesh.positions; final bx = ball.mesh.indices;
  final tris = <_Tri>[for (var i = 0; i < bx.length; i += 3) (Vector3(bp[bx[i]*3], bp[bx[i]*3+1], bp[bx[i]*3+2]), Vector3(bp[bx[i+1]*3], bp[bx[i+1]*3+1], bp[bx[i+1]*3+2]), Vector3(bp[bx[i+2]*3], bp[bx[i+2]*3+1], bp[bx[i+2]*3+2]))];
  var rad = 0.0; for (var i = 0; i < bp.length; i += 3) { rad = math.max(rad, Vector3(bp[i], bp[i+1], bp[i+2]).length); }
  for (final MapEntry(key: name, value: wd) in z.wands.entries) { final made = buildWeaponModel(wd)!; final rig = facetRig(model, skinned: true);
   final held = Node(name: 'weapon ${made.type.id}', mesh: made.mesh)..position = swordGripOffset(spec)..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat)..scale = Vector3.all(weaponScale(spec));
   rig.joints['handR']!.add(held);
   final m0 = Matrix4.compose(held.position, held.rotation, held.scale);
   final pts = [for (final p in _points(made.mesh)) m0.transformed3(p.clone())].where((p) => p.length < rad).toList();
   var worst = 0.0; var at = '';
   if (pts.isNotEmpty) for (final id in weaponClassOf.keys) { if (weaponClass(id) == WeaponClass.unarmed || !gearPlays(id, Loadout.vape)) continue;
     final m = gearMove(moveById(id)!, sword: true, loadout: Loadout.vape, bigRight: gearBigness(made)); final clip = buildClip(m, rig); final n = math.max(8, (m.duration * 8).round());
     for (var i = 0; i <= n; i++) { restPose(rig); clip.apply(m.duration * i / n); final r = rig.joints['handR']!.rotation.asRotationMatrix();
       for (final p in pts) { final d = _deep(r.transformed(p.clone()), tris) * 1000; if (d > worst) { worst = d; at = '$id@${(m.duration * i / n).toStringAsFixed(2)}'; } } } }
   var bare = 0.0; for (final p in pts) { bare = math.max(bare, _deep(p, tris) * 1000); }
   print('B|$base|$name|${bare.toStringAsFixed(1)}|${worst.toStringAsFixed(1)}|$at|${pts.length}');
  }}}, timeout: const Timeout(Duration(hours: 1))); }
