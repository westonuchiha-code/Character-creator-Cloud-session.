// Measures, for `gearCan` (lib/src/moves/gear_state.dart), which moves the
// loadouts do not play keep an ordinary weapon out of the body all the
// same: each such move as the export poses it for the loadout, on Juno, the
// kid (Bo) and the largest base, with the ordinary short and long sword,
// round and kite shield, and small and mid-size vape wand. Clear: no point
// more than 3 cm (at Juno's size) in the head, the trunk, the legs, the
// other arm or the floor.
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart' show glbMoveIds;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/gear_state.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

import 'equip_fit_common.dart' show equipBases;

const gearCanSlack = 0.03;
const gearCanBodies = ['Juno', 'Bo', 'Large'];
const gearCanLoadouts = [
  Loadout.sword,
  Loadout.dualSword,
  Loadout.swordShield,
  Loadout.vape,
];
WeaponDesign _w(String id) => WeaponDesign(id, '', '', const {}, const {});
final _swords = [_w('shortSword'), _w('longSword')];
final _shields = [_w('roundShield'), _w('kiteShield')];
final _wands = [_w('steelPen'), _w('skullBox')];

/// The moves asked about for [l]: what it does not play armed, its hands
/// free.
List<String> gearCanAsked(Loadout l) => [
  for (final id in glbMoveIds(all: true, loadout: l))
    if (gearStowed(id, l) && !gearPlays(id, l) && handsFree(id, l)) id,
];

typedef _Bone = (String, String, double);

/// The deepest the gear of [l] goes into anything in each of [ids] on
/// [who]: (what, metres at Juno's size, when).
Future<Map<String, (String, double, double)>> gearCanMeasure(
  String who,
  Loadout l,
  List<String> ids,
) async {
  final spec =
      (who == 'Large'
              ? equipBases.firstWhere((b) => b.$1 == 'Large frame').$2
              : facetBaseDesigns.firstWhere((d) => d.name == who))
          .toSpec();
  final dual = l == Loadout.dualSword;
  final out = <String, (String, double, double)>{};
  for (var combo = 0; combo < 2; combo++) {
    final c = await instantiateFacet(
      FacetModel.holding(spec, FacetLook.ps1, right: true, left: dual),
    );
    final right = await instantiateWeapon(
      buildWeaponModel((l == Loadout.vape ? _wands : _swords)[combo])!,
    );
    final left = switch (l) {
      Loadout.swordShield => await instantiateWeapon(
        buildWeaponModel(_shields[combo])!,
      ),
      Loadout.dualSword => await instantiateWeapon(
        buildWeaponModel(_swords[combo])!,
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
    final legs = <_Bone>[
      for (final s in ['L', 'R']) ...[
        ('upperLeg$s', 'lowerLeg$s', legR),
        ('lowerLeg$s', 'foot$s', legR * 0.8),
      ],
    ];
    List<_Bone> bones(String other) => [
      ...legs,
      ('upperArm$other', 'lowerArm$other', armR * 1.1),
      if (other == 'L') ('lowerArmL', 'handL', armR),
      if (other == 'R' && !dual) ('lowerArmR', 'handR', armR),
    ];
    final h = spec.head.height;
    for (final id in ids) {
      final m = gearMove(
        moveById(id)!,
        sword: true,
        shield: l == Loadout.swordShield,
        loadout: l,
      );
      final clip = buildClip(m, rig);
      final n = math.max(16, (m.duration * 20).round());
      void note(String what, double depth, double t) {
        final d = depth / k;
        if (d > (out[id]?.$2 ?? 0)) out[id] = (what, d, t);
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
        final up = (head.transformed3(Vector3(0, 1, 0)) - head.getTranslation())
            .normalized();
        final headC = head.getTranslation() + up * (h * 0.45);
        final headR = h * 0.40;
        final torsoA = at('spine'), torsoB = at('neck');
        final chest = ws[c.joints['chest']]!.getRotation();
        final side = chest.transform(Vector3(1, 0, 0));
        final front = chest.transform(Vector3(0, 0, 1));
        double inTorso(Vector3 p) {
          final ab = torsoB - torsoA;
          final u = (p - torsoA).dot(ab) / ab.length2;
          if (u < 0 || u > 1) return -1;
          final d = p - (torsoA + ab * u);
          final x = d.dot(side) / (0.12 * k), z = d.dot(front) / (0.085 * k);
          return (1 - math.sqrt(x * x + z * z)) * 0.085 * k;
        }

        void scan(Weapon w, String name, List<_Bone> others, String s) {
          final ends = [for (final b in others) (b, at(b.$1), at(b.$2))];
          final p0 = w.node.mesh!.positions;
          final world = ws[w.node]!, grip = at('hand$s');
          final held = w.model.type.kind != WeaponKind.shield;
          for (var v = 0; v < p0.length; v += 3) {
            final p = world.transformed3(Vector3(p0[v], p0[v + 1], p0[v + 2]));
            note('$name in the floor', -p.y, t);
            if (held && (p - grip).length < 0.16 * k) continue;
            note('$name in the head', headR - (p - headC).length, t);
            note('$name in the trunk', inTorso(p), t);
            for (final (b, a, e) in ends) {
              final ab = e - a;
              final u = ((p - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
              note('$name in ${b.$1}', b.$3 - (p - (a + ab * u)).length, t);
            }
          }
        }

        scan(right, l == Loadout.vape ? 'wand' : 'sword', bones('L'), 'R');
        if (left != null) {
          scan(left, dual ? 'left sword' : 'shield', bones('R'), 'L');
        }
      }
    }
    right.dispose();
    left?.dispose();
    c.dispose();
  }
  return out;
}
