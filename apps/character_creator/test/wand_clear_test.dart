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
import 'package:character_creator/src/moves/hand_place.dart' show holdsWand;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart' show Character;
import 'package:character_creator/src/moves/moves_vape.dart' show wandAtLips;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// How deep (mm) a wand may touch the sleeve and the trunk.
const _most = 0.5;

/// How far (degrees) the arm may turn in a frame to give a wand room, in a
/// move that is not that quick itself.
const _jump = 13.0;

/// And in a move that has the wand to the lips and away again, whose pace is
/// the hand's own way there.
const _jumpDraw = 21.0;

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

/// The most the right arm turns at the shoulder or the wrist from one frame
/// (a 60th of a second) of [clip] to the next (degrees), and when.
(double, double) _quickest(AnimationClip clip, Character rig) {
  final joints = [rig.joints['upperArmR']!, rig.joints['handR']!];
  var most = 0.0, at = 0.0;
  List<Quaternion>? was;
  for (var i = 0; i < (clip.duration * 60).round(); i++) {
    restPose(rig);
    clip.apply(i / 60);
    final now = [for (final j in joints) j.rotation.clone()];
    if (was != null) {
      for (final (n, a) in now.indexed) {
        final b = was[n];
        final dot = (a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w).abs();
        final turn = 2 * math.acos(dot.clamp(0, 1)) * 180 / math.pi;
        if (turn > most) (most, at) = (turn, i / 60);
      }
    }
    was = now;
  }
  return (most, at);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const bases = String.fromEnvironment('BASES');
  const only = String.fromEnvironment('ONLY');
  final picked = [
    for (final (i, b) in equipBases.indexed)
      if (bases.isEmpty || bases.split(',').contains('$i')) b,
  ];
  for (final (base, design) in picked) {
    test('$base: no wand in the arm that holds it, nor in the trunk', () {
      final spec = design.toSpec();
      final model = FacetModel.holding(
        spec,
        FacetLook.ps1,
        right: true,
        left: false,
      );
      final bad = <String, (double, String)>{}, lines = <String>[];
      final bare = facetRig(model, skinned: true);
      for (final MapEntry(key: name, value: wand) in _wands.entries) {
        final made = buildWeaponModel(wand)!;
        final rig = facetRig(model, skinned: true);
        // (as attachWeapon puts it in the hand)
        final held = Node(name: 'weapon ${made.type.id}', mesh: made.mesh)
          ..position = swordGripOffset(spec)
          ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat)
          ..scale = Vector3.all(weaponScale(spec));
        rig.joints['handR']!.add(held);
        final points = _points(made.mesh);
        final arm = _facesOf(rig.root, {'lowerArmR'});
        final trunk = _facesOf(rig.root, {'hips', 'spine', 'chest'});
        final worst = <String, (double, String, double)>{};
        for (final id in _moves) {
          if (only.isNotEmpty && !only.split(',').contains(id)) continue;
          final m = gearMove(
            moveById(id)!,
            sword: true,
            loadout: Loadout.vape,
            bigRight: gearBigness(made),
          );
          final clip = buildClip(m, rig);
          final (own, plain) = (
            _quickest(clip, rig),
            _quickest(buildClip(m, bare), bare),
          );
          if (own.$1 >
              math.max(
                wandAtLips(m.id) == null ? _jump : _jumpDraw,
                1.5 * plain.$1,
              )) {
            bad['$name jumps, $id'] = (
              own.$1,
              '$name, $id: the arm turns ${own.$1.toStringAsFixed(0)} degrees '
                  'in a frame at ${own.$2.toStringAsFixed(2)} s '
                  '(${plain.$1.toStringAsFixed(0)} with no wand)',
            );
          }
          final n = math.max(16, (m.duration * 10).round());
          for (var i = 0; i <= n; i++) {
            final t = m.duration * i / n;
            restPose(rig);
            clip.apply(t);
            updateSkins(rig.root);
            final ws = _worlds(rig.root);
            final own = _inside(
              arm,
              rig.joints['lowerArmR']!,
              points,
              held,
              ws,
              lo: -spec.foreArm - 0.002,
              hi: 0.02,
              far: 0.1,
            );
            final body = _inside(
              trunk,
              rig.joints['chest']!,
              points,
              held,
              ws,
              lo: -0.5,
              hi: 0.3,
              far: 0.25,
            );
            for (final (what, d) in [
              ('its own arm', own * 1000),
              ('the trunk', body * 1000),
            ]) {
              if (d > (worst[what]?.$1 ?? 0)) worst[what] = (d, id, t);
              if (d > _most) {
                final key = '$name in $what, $id';
                if (d > (bad[key]?.$1 ?? 0)) {
                  bad[key] = (
                    d,
                    '$key: ${d.toStringAsFixed(1)} mm '
                        'at ${t.toStringAsFixed(2)} s',
                  );
                }
              }
            }
          }
        }
        for (final MapEntry(key: what, value: (d, id, t)) in worst.entries) {
          lines.add(
            '$base, $name in $what: ${d.toStringAsFixed(1)} mm '
            '($id at ${t.toStringAsFixed(2)} s)',
          );
        }
      }
      // ignore: avoid_print
      print(lines.isEmpty ? '$base: clear' : lines.join('\n'));
      expect(bad, isEmpty, reason: bad.values.map((e) => e.$2).join('\n'));
    }, timeout: const Timeout(Duration(minutes: 20)));

    test('$base: a sword in the hand plays as the move is keyed', () {
      final model = FacetModel.holding(
        design.toSpec(),
        FacetLook.ps1,
        right: true,
        left: false,
      );
      final sword = buildWeaponModel(
        const WeaponDesign('shortSword', 'steel'),
      )!;
      final rig = facetRig(model, skinned: true, rightHand: sword);
      final bare = facetRig(model, skinned: true);
      expect(holdsWand(rig.joints), isFalse);
      expect(standingArms(rig), isEmpty);
      for (final id in _moves.where((id) => !id.startsWith('vape'))) {
        final m = gearMove(moveById(id)!, sword: true);
        final a = buildClip(m, rig), b = buildClip(m, bare);
        for (final j in ['upperArmR', 'lowerArmR', 'handR']) {
          for (final f in const [0.1, 0.35, 0.6, 0.85]) {
            restPose(rig);
            restPose(bare);
            a.apply(m.duration * f);
            b.apply(m.duration * f);
            expect(
              rig.joints[j]!.rotation.storage,
              bare.joints[j]!.rotation.storage,
              reason: '$id, $j at $f',
            );
          }
        }
      }
    });

    test('$base: a wand hangs clear, standing as its .glb opens', () async {
      final spec = design.toSpec();
      final model = FacetModel.holding(
        spec,
        FacetLook.ps1,
        right: true,
        left: false,
        rightHand: HandShape.cup,
      );
      final bad = <String>[];
      for (final MapEntry(key: name, value: wand) in _wands.entries) {
        final made = buildWeaponModel(wand)!;
        final glb = exportFacetGlbInfo(
          model,
          faces: false,
          stand: glbStand(model, made),
        );
        final file = await loadGltfModel(glb.bytes, name: base);
        final nodes = <String, Node>{};
        file.node.visit(
          Matrix4.identity(),
          (n, _) => nodes.putIfAbsent(n.name, () => n),
        );
        final grip = (glb.json['nodes']! as List).cast<Map>().firstWhere(
          (n) => n['name'] == 'grip_R',
        );
        final held = Node(name: 'weapon ${made.type.id}', mesh: made.mesh)
          ..scale = Vector3.all(
            ((grip['extras'] as Map)['gearScale'] as num).toDouble(),
          );
        nodes['grip_R']!.add(held);
        updateSkins(file.node);
        final ws = _worlds(file.node), points = _points(made.mesh);
        for (final (what, joints, lo, hi, far) in [
          ('its own arm', ['lowerArmR'], -spec.foreArm - 0.002, 0.02, 0.1),
          ('the trunk', ['chest', 'hips', 'spine'], -0.5, 0.3, 0.25),
          ('the leg', ['upperLegR', 'lowerLegR', 'footR'], -9.0, 9.0, 0.25),
        ]) {
          // (the ball that fills the bend of the wrist is no surface of the
          // arm: it is under the cuff and in the heel of the hand, which
          // the wand lies against)
          final of = _facesOf(file.node, joints.toSet())
            ..removeWhere((f) => f.$1.name.startsWith('mesh_wrist'));
          expect(of, isNotEmpty, reason: what);
          final d =
              1000 *
              _inside(
                of,
                nodes[joints.first]!,
                points,
                held,
                ws,
                lo: lo,
                hi: hi,
                far: far,
              );
          if (d > _most) bad.add('$name in $what: ${d.toStringAsFixed(1)} mm');
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
