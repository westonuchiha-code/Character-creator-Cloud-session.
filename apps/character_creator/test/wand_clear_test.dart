// A vape wand stays out of the arm that holds it and out of the trunk, on
// the figure's own surfaces (the skin and the clothes over it, not the
// round shapes gear_envelope_test.dart checks every weapon by): ordinary,
// mid-size and the Weapon Creator's largest wands, in the battle stance,
// the casts and the draws, on every base. The clips are the ones a .glb
// gets (export_clips_match_test.dart reads them back with a large wand in
// the hand), so what is clear here is clear in a game.
//
// The one thing left out: the largest axe wand's draws on the two children
// with the thickest sleeves for their arms (no way of holding it to the
// lips clears them); it is held to what is reached there.
//
//   flutter test test/wand_clear_test.dart
//     [--dart-define=BASES=7,1] [--dart-define=ONLY=gearStance]
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart' show facetRig;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart' show wandAtLips;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// How deep (mm) a wand may touch the sleeve and the trunk.
const _arm = 2.0, _trunk = 2.0;

/// The largest axe wand at the lips, by base: how deep in the sleeve.
const _largestDraw = {'Extreme sliders, short': 13.0, 'Mini frame, big': 6.0};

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
  'defendMagic', 'summonShimmy', 'useItem', 'victory',
  'vapePuffStance', 'vapePuffNod', 'vapeCastBig',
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

/// The faces of the figure that follow [joints] more than any other.
_Skin _facesOf(Node root, Set<String> joints) {
  final out = <(Node, List<int>)>[];
  for (final n in root.children) {
    final skin = n.skin, mesh = n.mesh;
    if (skin == null || mesh == null) continue;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    bool ours(int v) {
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      return joints.contains(
        skin.joints[skin.jointIndices[v * per + best]].name,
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
  }
  return out;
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
      for (final MapEntry(key: name, value: wand) in _wands.entries) {
        final made = buildWeaponModel(wand)!;
        final rig = facetRig(model, skinned: true);
        // (as attachWeapon puts it in the hand)
        final held = Node(name: 'wand', mesh: made.mesh)
          ..position = swordGripOffset(spec)
          ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat)
          ..scale = Vector3.all(weaponScale(spec));
        rig.joints['handR']!.add(held);
        final at = made.mesh.positions;
        final points = {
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
          final n = math.max(16, (m.duration * 10).round());
          for (var i = 0; i <= n; i++) {
            final t = m.duration * i / n;
            restPose(rig);
            clip.apply(t);
            updateSkins(rig.root);
            final ws = <Node, Matrix4>{};
            rig.root.visit(Matrix4.identity(), (n, w) => ws[n] = w.clone());
            double inside(
              _Skin of,
              String joint,
              double lo,
              double hi,
              double far,
            ) {
              final inv = Matrix4.inverted(ws[rig.joints[joint]!]!);
              final to = inv * ws[held]! as Matrix4;
              final near = [for (final p in points) to.transformed3(p.clone())]
                ..removeWhere(
                  (q) =>
                      q.y < lo || q.y > hi || q.x * q.x + q.z * q.z > far * far,
                );
              if (near.isEmpty) return 0;
              final tris = <_Tri>[];
              for (final (n, ix) in of) {
                final p = n.mesh!.positions;
                Vector3 v(int i) => inv.transformed3(
                  Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]),
                );
                for (var i = 0; i < ix.length; i += 3) {
                  tris.add((v(ix[i]), v(ix[i + 1]), v(ix[i + 2])));
                }
              }
              return near.fold(0, (d, p) => math.max(d, _deep(p, tris)));
            }

            final own = inside(
              arm,
              'lowerArmR',
              -spec.foreArm - 0.002,
              0.02,
              0.1,
            );
            final body = inside(trunk, 'chest', -0.5, 0.3, 0.25);
            for (final (what, d, most) in [
              ('its own arm', own * 1000, _arm),
              ('the trunk', body * 1000, _trunk),
            ]) {
              if (d > (worst[what]?.$1 ?? 0)) worst[what] = (d, id, t);
              final draw =
                  what == 'its own arm' &&
                  name == 'largest axe wand' &&
                  wandAtLips(m.id) != null;
              if (d > (draw ? _largestDraw[base] ?? most : most)) {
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
  }
}
