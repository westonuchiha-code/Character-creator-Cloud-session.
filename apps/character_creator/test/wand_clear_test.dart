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
// the leg beside it. Every wand the Weapon Creator makes, and the smallest
// and the largest, stays out of the ball at the wrist too, there and in the
// clips, both read back from the .glb.
//
// In the battle stance the arm goes where the stance has it, whatever wand
// is in the hand: the fore arm and the upper arm of the .glb's clip against
// the shape the stance was made with. And a wand costs little time to make
// room for: its clips against those of a sword, made in the same run.
//
//   flutter test test/wand_clear_test.dart
//     [--dart-define=BASES=7,1] [--dart-define=ONLY=gearStance]
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart'
    show bakeGlbClip, facetRig, glbStand;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/hand_place.dart' show holdsWand;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart' show Character;
import 'package:character_creator/src/moves/moves_vape.dart' show wandAtLips;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;
import 'wand_clear_data.dart';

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

/// Every wand there is as it comes, and the smallest and the largest.
final _every = <String, WeaponDesign>{
  for (final t in weaponTypesOf(WeaponKind.vape)) t.id: WeaponDesign(t.id),
  'smallest slim pen': const WeaponDesign('steelPen', '', '', {}, {
    'body.size': 0.7,
    'body.length': 0.7,
  }),
  for (final MapEntry(:key, :value) in _wands.entries)
    if (value.options.isNotEmpty) key: value,
};

/// The clips the ball at the wrist is looked at in.
const _bent = [
  'gearStance', 'battleIdleHigh', 'castMagic', 'vapePuffNod', //
  'vapeSummonGround', 'victory',
];

/// How far (degrees) the arm may be from where the stance was made to have
/// it.
const _armOff = 5.0;

/// How far (degrees) the wrist turns at the most in a 60th of a second of
/// the stance as it was made, the same on every base, and a hair's breadth
/// for the file's rounding.
const _stanceWrist = 2.04 + 0.06;

/// The same for the fore arm on [base].
double _stanceFore(String base) =>
    (base == 'Extreme sliders, short' ? 13.6 : 10.5) + 0.1;

/// How much of what the clips of a wand's moves took to make before the
/// arm made room for it ([wandClipPace]) they may take: a little over all
/// of it, for a busy machine.
const _slower = 1.25;

/// The time (microseconds) to make every clip [rig]'s figure has with what
/// it holds ([big]: a vape wand that oversized; null: a sword).
int _making(Character rig, double? big) {
  final sw = Stopwatch()..start();
  for (final id in weaponClassOf.keys) {
    if (weaponClass(id) == WeaponClass.unarmed) continue;
    if (big == null ? id.startsWith('vape') : !gearPlays(id, Loadout.vape)) {
      continue;
    }
    buildClip(
      big == null
          ? gearMove(moveById(id)!, sword: true)
          : gearMove(
              moveById(id)!,
              sword: true,
              loadout: Loadout.vape,
              bigRight: big,
            ),
      rig,
    );
  }
  return sw.elapsedMicroseconds;
}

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
    bodyTest(base, '$base: no wand in the arm that holds it, nor in the trunk', () {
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

    bodyTest(base, '$base: a sword in the hand plays as the move is keyed', () {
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

    bodyTest(
      base,
      '$base: a wand hangs clear, standing as its .glb opens',
      () async {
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
            // (the ball that fills the bend of the wrist: by itself, below)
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
            if (d > _most)
              bad.add('$name in $what: ${d.toStringAsFixed(1)} mm');
          }
        }
        expect(bad, isEmpty, reason: bad.join('\n'));
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    bodyTest(
      base,
      '$base: no wand in the ball at the wrist, in the .glb',
      () async {
        final spec = design.toSpec();
        final model = FacetModel.holding(
          spec,
          FacetLook.ps1,
          right: true,
          left: false,
          rightHand: HandShape.cup,
        );
        final bad = <String>[];
        for (final MapEntry(key: name, value: wand) in _every.entries) {
          final made = buildWeaponModel(wand)!;
          final rig = facetRig(model, skinned: true, rightHand: made);
          final glb = exportFacetGlbInfo(
            model,
            faces: false,
            stand: glbStand(model, made),
            clips: [
              for (final id in _bent)
                bakeGlbClip(
                  id,
                  rig,
                  sword: true,
                  loadout: Loadout.vape,
                  bigRight: gearBigness(made),
                ),
            ],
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
          // (the ball turns with the fore arm about the middle of the wrist:
          // only what is that near it can be in it)
          final fore = nodes['lowerArmR']!;
          var ball = nodes['mesh_wrist_R']!;
          while (ball.mesh == null) {
            ball = ball.children.single;
          }
          updateSkins(file.node);
          var ws = _worlds(file.node);
          Vector3 wrist() => ws[nodes['handR']!]!.getTranslation();
          final tris = <_Tri>[];
          var round = 0.0;
          {
            final p = ball.mesh!.positions, ix = ball.mesh!.indices;
            final to = Matrix4.inverted(ws[fore]!) * ws[ball]! as Matrix4;
            Vector3 v(int i) =>
                to.transformed3(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]));
            final at = Matrix4.inverted(ws[fore]!).transformed3(wrist());
            for (var i = 0; i < ix.length; i += 3) {
              final t = (v(ix[i]), v(ix[i + 1]), v(ix[i + 2]));
              tris.add(t);
              for (final c in [t.$1, t.$2, t.$3]) {
                round = math.max(round, c.distanceTo(at));
              }
            }
          }
          expect(tris, hasLength(24));
          final near = _points(made.mesh)
            ..removeWhere(
              (p) =>
                  ws[held]!.transformed3(p.clone()).distanceTo(wrist()) > round,
            );
          var worst = 0.0, where = 'standing';
          void look(String at) {
            ws = _worlds(file.node);
            final to = Matrix4.inverted(ws[fore]!) * ws[held]! as Matrix4;
            for (final p in near) {
              final d = 1000 * _deep(to.transformed3(p.clone()), tris);
              if (d > worst) (worst, where) = (d, at);
            }
          }

          look('standing');
          for (final id in near.isEmpty ? const <String>[] : _bent) {
            final clip = file.animations[id]!;
            final n = math.max(12, (clip.duration * 10).round());
            for (var i = 0; i < n; i++) {
              final t = clip.duration * i / n;
              clip.apply(t);
              look('$id at ${t.toStringAsFixed(2)} s');
            }
          }
          if (worst > _most) {
            bad.add('$name: ${worst.toStringAsFixed(1)} mm ($where)');
          }
        }
        expect(bad, isEmpty, reason: bad.join('\n'));
      },
      timeout: const Timeout(Duration(minutes: 20)),
    );

    bodyTest(
      base,
      '$base: the arm of the battle stance, in the .glb',
      () async {
        final model = FacetModel.holding(
          design.toSpec(),
          FacetLook.ps1,
          right: true,
          left: false,
          rightHand: HandShape.cup,
        );
        final bad = <String>[];
        for (final MapEntry(key: name, value: made0)
            in wandStanceArm[base]!.entries) {
          final made = buildWeaponModel(_wands[name] ?? WeaponDesign(name))!;
          final glb = exportFacetGlbInfo(
            model,
            faces: false,
            clips: [
              bakeGlbClip(
                'gearStance',
                facetRig(model, skinned: true, rightHand: made),
                sword: true,
                loadout: Loadout.vape,
                bigRight: gearBigness(made),
              ),
            ],
          );
          final file = await loadGltfModel(glb.bytes, name: base);
          final nodes = <String, Node>{};
          file.node.visit(
            Matrix4.identity(),
            (n, _) => nodes.putIfAbsent(n.name, () => n),
          );
          final clip = file.animations['gearStance']!;
          // (the wrist and the fore arm, frame by frame)
          final was = <String, Quaternion>{};
          final most = {'handR': _stanceWrist, 'lowerArmR': _stanceFore(base)};
          final worst = <String, (double, double)>{};
          for (var f = 0; f / 60 <= clip.duration; f++) {
            clip.apply(f / 60);
            for (final n in most.keys) {
              final now = nodes[n]!.rotation.normalized();
              final a = was[n];
              was[n] = now;
              if (a == null) continue;
              final dot = a.x * now.x + a.y * now.y + a.z * now.z + a.w * now.w;
              final deg =
                  2 * math.acos(dot.abs().clamp(0.0, 1.0)) * 180 / math.pi;
              if (deg > (worst[n]?.$1 ?? 0)) worst[n] = (deg, f / 60);
            }
          }
          for (final MapEntry(key: n, value: (deg, t)) in worst.entries) {
            // ignore: avoid_print
            print('$base, $name: $n ${deg.toStringAsFixed(2)} a frame');
            if (deg > most[n]!) {
              bad.add(
                '$name at ${t.toStringAsFixed(2)} s: $n turns '
                '${deg.toStringAsFixed(1)} degrees in a frame',
              );
            }
          }
          for (final (i, t) in wandStanceTimes.indexed) {
            clip.apply(t);
            final ws = _worlds(file.node);
            Vector3 at(String n) => ws[nodes[n]!]!.getTranslation();
            for (final (k, from, to) in [
              (0, 'upperArmR', 'lowerArmR'),
              (3, 'lowerArmR', 'handR'),
            ]) {
              final as = Vector3(
                made0[i * 6 + k] / 100,
                made0[i * 6 + k + 1] / 100,
                made0[i * 6 + k + 2] / 100,
              ).normalized();
              final off =
                  math.acos(
                    as.dot((at(to) - at(from)).normalized()).clamp(-1.0, 1.0),
                  ) *
                  180 /
                  math.pi;
              if (off > _armOff) {
                bad.add(
                  '$name at ${t.toStringAsFixed(1)} s: $from '
                  '${off.toStringAsFixed(1)} degrees off',
                );
              }
            }
          }
        }
        expect(bad, isEmpty, reason: bad.join('\n'));
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    // (how long it takes is told in the time a sword's clips take on the
    // same figure in the same run, turn about: the same on a slow machine)
    bodyTest(
      base,
      '$base: a wand\'s clips take no longer to make than they did',
      () {
        final model = FacetModel.holding(
          design.toSpec(),
          FacetLook.ps1,
          right: true,
          left: false,
        );
        Character holding(WeaponDesign d) =>
            facetRig(model, skinned: true, rightHand: buildWeaponModel(d));
        final sword = holding(const WeaponDesign('shortSword', 'steel'));
        final slow = <String>[];
        _making(sword, null);
        for (final name in wandPaced) {
          final wand = holding(_wands[name]!);
          final big = gearBigness(buildWeaponModel(_wands[name]!)!);
          _making(wand, big);
          final swords = <int>[], wands = <int>[];
          for (var i = 0; i < 3; i++) {
            swords.add(_making(sword, null));
            wands.add(_making(wand, big));
          }
          swords.sort();
          wands.sort();
          final pace = wands[1] / swords[1];
          final was = wandClipPace[base]![wandPaced.indexOf(name)];
          // ignore: avoid_print
          print(
            '$base, $name: ${pace.toStringAsFixed(2)} times a sword\'s '
            '($was before)',
          );
          if (pace > was * _slower) {
            slow.add('$name: ${pace.toStringAsFixed(2)}, was $was');
          }
        }
        expect(slow, isEmpty, reason: slow.join('\n'));
      },
      timeout: const Timeout(Duration(minutes: 10)),
    );
  }
}
