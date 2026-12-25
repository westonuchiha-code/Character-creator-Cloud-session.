// The weapon envelope: every move tagged with a weapon class
// (moves/gear_moves.dart) played for each loadout that plays it (a sword
// and a shield; a sword alone; two swords; a vape wand) with the smallest
// and the largest gear the Weapon Creator makes (its part ranges: a short
// sword with the shortest blade, a long sword with the longest and the
// widest guard; the smallest round shield, the largest kite shield; the
// smallest pen wand, three mid-size wands, the biggest axe wand), on Juno and on the kid (Bo),
// as gearMove plays it for that loadout and that gear's size
// (gearBigness: oversized gear held further out), sampled all through.
// No point of a blade, a wand or the shield may come inside the body (the
// torso, the legs, the other arm) or a ball round the head, and a hilt
// (a knuckle bow) never through its own fore arm. A vape spell's wand
// at the lips (moves_vape.dart) may touch them there, its mouthpiece end
// up to the lips, but not go in past them (through the face): near the
// mouth that is checked instead of the ball. Moves in
// `needsReanimation` are listed, not failed: they need new animation.
// (Puppet Stage's jrpg_blade_test.dart checks the head alone, with one
// short sword.)
//
//   flutter test test/gear_envelope_test.dart
//     [--dart-define=ONLY=attack,guard] [--dart-define=LOADOUT=dualSword]
import 'dart:math' as math;

import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/hand_place.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// How deep (metres) a weapon may graze before it counts.
const _slack = 0.01;

/// The extremes of each kind: (name, design).
final _swords = [
  (
    'small sword',
    const WeaponDesign('shortSword', '', '', {}, {'blade.length': 0.6}),
  ),
  (
    'large sword',
    const WeaponDesign('longSword', '', '', {}, {
      'blade.length': 1.5,
      'guard.width': 1.8,
    }),
  ),
];
final _shields = [
  (
    'small shield',
    const WeaponDesign('roundShield', '', '', {}, {'shape.size': 0.6}),
  ),
  (
    'large shield',
    const WeaponDesign('kiteShield', '', '', {}, {'shape.size': 1.35}),
  ),
];
final _wands = [
  (
    'small wand',
    const WeaponDesign('steelPen', '', '', {}, {
      'body.size': 0.7,
      'body.length': 0.7,
    }),
  ),
  (
    'mid-size skull box',
    const WeaponDesign('skullBox', '', '', {}, {'body.size': 1.6}),
  ),
  (
    'mid-size twin slot',
    const WeaponDesign('twinSlot', '', '', {}, {'body.size': 1.6}),
  ),
  (
    'mid-size axe wand',
    const WeaponDesign('axeWand', '', '', {}, {
      'body.size': 1.6,
      'body.length': 1.2,
    }),
  ),
  (
    'large wand',
    const WeaponDesign('axeWand', '', '', {}, {
      'body.size': 2.2,
      'body.length': 1.4,
    }),
  ),
];

/// The loadouts checked, as their gear is held.
const _loadouts = [
  Loadout.swordShield,
  Loadout.sword,
  Loadout.dualSword,
  Loadout.vape,
];

/// A bone of the body as a capsule: from joint [a] to joint [b], [r] round.
typedef _Bone = (String, String, double);

class _Hit {
  _Hit(this.what, this.depth, this.at);
  final String what;
  final double depth, at;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const only = String.fromEnvironment('ONLY');
  const onlyLoadout = String.fromEnvironment('LOADOUT');
  final loadouts = [
    for (final l in _loadouts)
      if (onlyLoadout.isEmpty || onlyLoadout.split(',').contains(l.name)) l,
  ];
  List<String> idsFor(Loadout l) => [
    for (final id in weaponClassOf.keys)
      if (weaponClass(id) != WeaponClass.unarmed &&
          gearPlays(id, l) &&
          (only.isEmpty || only.split(',').contains(id)))
        id,
  ];
  // By loadout and move: what went in where.
  final results = <Loadout, Map<String, List<String>>>{};
  final failSmall = <Loadout, Set<String>>{};
  // The wand's grip through its own fore arm (the wand's make, any move).
  final wandFit = <String>[];

  for (final who in ['Juno', 'Bo']) {
    for (final l in loadouts) {
      test('$who, ${l.label}: the gear stays out of the body', () async {
        final spec = facetBaseDesigns.firstWhere((d) => d.name == who).toSpec();
        final dual = l == Loadout.dualSword;
        final sizes = l == Loadout.vape ? _wands.length : 2;
        for (var combo = 0; combo < sizes; combo++) {
          final c = await instantiateFacet(
            FacetModel.holding(spec, FacetLook.ps1, right: true, left: dual),
          );
          final rightKit = l == Loadout.vape ? _wands : _swords;
          final right = await instantiateWeapon(
            buildWeaponModel(rightKit[combo].$2)!,
          );
          final left = switch (l) {
            Loadout.swordShield => await instantiateWeapon(
              buildWeaponModel(_shields[combo].$2)!,
            ),
            Loadout.dualSword => await instantiateWeapon(
              buildWeaponModel(_swords[combo].$2)!,
            ),
            _ => null,
          };
          attachWeapon(c, right);
          if (left != null) attachWeapon(c, left, left: dual);
          final rig = Character(
            'human',
            c.root,
            c.joints,
            c.rest,
            c.hipsY,
            liftRef: FacetCharacter.liftRef,
          );
          final k = spec.height / juno.height;
          final legR = [for (final r in spec.leg) r.rx].reduce(math.max) * 0.9;
          final armR = foreArmRadius(spec);
          // Bones a weapon must stay out of (the other arm).
          final legs = <_Bone>[
            for (final s in ['L', 'R']) ...[
              ('upperLeg$s', 'lowerLeg$s', legR),
              ('lowerLeg$s', 'foot$s', legR * 0.8),
            ],
          ];
          final rightBones = <_Bone>[
            ...legs,
            ('upperArmL', 'lowerArmL', armR * 1.1),
          ];
          final leftBones = <_Bone>[
            ...legs,
            ('upperArmR', 'lowerArmR', armR * 1.1),
            if (!dual) ('lowerArmR', 'handR', armR),
          ];
          final h = spec.head.height;
          // The lips, in the head's frame (where a vape is drawn on).
          final lips = lipsInHead(
            c.root,
            c.joints['head']!,
            rig.hipsY / rig.liftRef,
            () => restPose(rig),
          );
          for (final id in idsFor(l)) {
            final m0 = moveById(id);
            expect(m0, isNotNull, reason: id);
            final m = gearMove(
              m0!,
              sword: true,
              shield: l == Loadout.swordShield,
              loadout: l,
              bigRight: gearBigness(right.model),
              bigLeft: left == null ? 0 : gearBigness(left.model),
            );
            final clip = buildClip(m, rig);
            final draws = wandAtLips(m.id) != null;
            final n = math.max(60, (m.duration * 40).round());
            final worst = <String, _Hit>{};
            void note(String what, double depth, double t) {
              if (depth <= _slack) return;
              final w = worst[what];
              if (w == null || depth > w.depth) {
                worst[what] = _Hit(what, depth, t);
              }
            }

            for (var i = 0; i <= n; i++) {
              final t = m.duration * i / n;
              restPose(rig);
              clip.apply(t);
              c.animate(0);
              final ws = <Node, Matrix4>{};
              c.root.visit(Matrix4.identity(), (nd, w) => ws[nd] = w.clone());
              Vector3 at(String j) => ws[c.joints[j]]!.getTranslation();
              final head = ws[c.joints['head']]!;
              final up =
                  (head.transformed3(Vector3(0, 1, 0)) - head.getTranslation())
                      .normalized();
              final headC = head.getTranslation() + up * (h * 0.45);
              final headR = h * 0.40;
              final lipsAt = head.transformed3(lips.clone());
              final face =
                  (head.transformed3(Vector3(0, 0, 1)) - head.getTranslation())
                      .normalized();
              // The torso: the spine's bottom to the neck, front to back
              // and side to side as wide as the figure's middle.
              final torsoA = at('spine'), torsoB = at('neck');
              final chest = ws[c.joints['chest']]!.getRotation();
              final side = chest.transform(Vector3(1, 0, 0));
              final front = chest.transform(Vector3(0, 0, 1));
              const torsoW = 0.12, torsoD = 0.085;
              double inTorso(Vector3 p) {
                final ab = torsoB - torsoA;
                final u = ((p - torsoA).dot(ab) / ab.length2);
                if (u < 0 || u > 1) return -1;
                final d = p - (torsoA + ab * u);
                final x = d.dot(side) / (torsoW * k),
                    z = d.dot(front) / (torsoD * k);
                final e = math.sqrt(x * x + z * z);
                return (1 - e) * torsoD * k;
              }

              double inBone(Vector3 p, _Bone b) {
                final a = at(b.$1), e = at(b.$2);
                final ab = e - a;
                final u = ((p - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
                return b.$3 - (p - (a + ab * u)).length;
              }

              void scan(Weapon w, String name, List<_Bone> bones, String s) {
                final mesh = w.node.mesh!;
                final world = ws[w.node]!;
                final grip = at('hand$s');
                final held = w.model.type.kind != WeaponKind.shield;
                for (var v = 0; v < mesh.vertexCount; v++) {
                  final p = world.transformed3(
                    Vector3(
                      mesh.positions[v * 3],
                      mesh.positions[v * 3 + 1],
                      mesh.positions[v * 3 + 2],
                    ),
                  );
                  final hilt = held && (p - grip).length < 0.16 * k;
                  if (hilt) {
                    // The hilt: never through the fore arm that holds it.
                    final fore = inBone(p, (
                      'lowerArm$s',
                      'hand$s',
                      armR * 0.9,
                    ));
                    if (w.model.type.kind == WeaponKind.vape) {
                      // (A wand's grip in its own fist is how the wand is
                      // made, the same in every pose: noted apart, not as
                      // the move's.)
                      if (fore > _slack &&
                          !wandFit.any((e) => e.startsWith('$who, $name'))) {
                        wandFit.add(
                          '$who, $name: ${(fore * 100).toStringAsFixed(1)} cm',
                        );
                      }
                    } else {
                      note('$name hilt through its arm', fore, t);
                    }
                    continue;
                  }
                  if (draws && (p - lipsAt).length < 0.05 * k) {
                    // At the lips: touching is the point; past them (into
                    // the face, behind the lips) is not.
                    note('$name through the lips', -(p - lipsAt).dot(face), t);
                  } else {
                    note('$name in the head', headR - (p - headC).length, t);
                  }
                  note('$name in the torso', inTorso(p), t);
                  for (final b in bones) {
                    note('$name in ${b.$1}', inBone(p, b), t);
                  }
                }
              }

              scan(right, rightKit[combo].$1, rightBones, 'R');
              if (left != null) {
                scan(
                  left,
                  dual ? 'left ${_swords[combo].$1}' : _shields[combo].$1,
                  leftBones,
                  dual ? 'L' : 'R',
                );
              }
            }
            // (all but the largest gear)
            if (combo < sizes - 1 && worst.isNotEmpty) {
              (failSmall[l] ??= {}).add(id);
            }
            for (final hit in worst.values) {
              ((results[l] ??= {})[id] ??= []).add(
                '$who, ${hit.what}: '
                '${(hit.depth * 100).toStringAsFixed(1)} cm '
                'at ${hit.at.toStringAsFixed(2)} s',
              );
            }
          }
          right.dispose();
          left?.dispose();
          c.dispose();
        }
      }, timeout: const Timeout(Duration(minutes: 30)));
    }
  }

  test('the verdict: every move not listed for new animation is clean', () {
    final failing = <String>[];
    final lines = <String>[];
    for (final l in loadouts) {
      lines.add('== ${l.label} (${l.name})');
      for (final id in idsFor(l)) {
        final r = results[l]?[id];
        final known = needsReanimation[l]?.contains(id) ?? false;
        final large = largeGearClips[l]?.contains(id) ?? false;
        final name = '$id@${l.name}';
        if (r == null) {
          lines.add('$name (${weaponClass(id).label}): clean');
          if (large) failing.add('$name (clean now: off the large-gear list)');
          if (known) {
            failing.add('$name (clean now: off the new-animation list)');
          }
          continue;
        }
        final tag = known
            ? ' [needs new animation]'
            : large
            ? ' [large gear only: wants new animation]'
            : '';
        lines.add('$name (${weaponClass(id).label})$tag:');
        lines.addAll(r.map((e) => '    $e'));
        final small = failSmall[l]?.contains(id) ?? false;
        if (!known && (!large || small)) failing.add(name);
      }
    }
    if (wandFit.isNotEmpty) {
      lines.add('== wand grip through its fore arm (the wand, not a move):');
      lines.addAll(wandFit.map((e) => '    $e'));
    }
    // ignore: avoid_print
    print(lines.join('\n'));
    expect(failing, isEmpty, reason: 'not gear-safe: ${failing.join(', ')}');
  });
}
