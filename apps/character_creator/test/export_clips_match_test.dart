// What a game gets is what the stage shows (EXPORTS.md, Animations): every
// move the creator offers, baked into the character's .glb by the app's
// own export job and read back with engine3d, plays on the export's own
// skin as the stage plays it on the same character (its own skins, its
// gear in the hands), on every base: the three frames at three sizes and
// both extreme sliders. Sampled through each move:
//  * the hands, the feet, the hips and the head are where the stage has
//    them (the arms given room from the body, the hands fitted to the
//    figure: a fist at the lips, clapping hands meeting, hands on the
//    thighs kneeling, the hips raised for thick legs);
//  * no hand is inside the torso where the stage keeps it out.
// Armed (a sword and a shield; a large vape wand) on the three frames:
// the moves played with the gear in the hands.
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/fists.dart' show moveHand;
import 'package:character_creator/src/moves/gear_moves.dart'
    show WeaponClass, gearMove, gearSafe, gearStanceId, weaponClass;
import 'package:character_creator/src/moves/moves_crawl.dart' show crawlIds;
import 'package:character_creator/src/moves/moves_vape.dart' show vapeTiming;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;

/// The joints compared.
const _joints = ['handL', 'handR', 'footL', 'footR', 'hips', 'head'];

/// Frames sampled through each move (its first and last among them), and
/// of those, the ones the torso is checked on.
const _frames = 6;

/// Metres (at Juno's size) a joint may be off the stage's.
const _tolerance = 0.004;

/// Metres (at Juno's size) deeper in the torso than on the stage a hand
/// may go, before it counts.
const _deeper = 0.01;

/// A figure's torso points: (skin node, vertices) of the skin that
/// follows the hips (above them), the spine or the chest.
List<(Node, List<int>)> _torso(Node root) {
  final out = <(Node, List<int>)>[];
  root.visit(Matrix4.identity(), (n, _) {
    final skin = n.skin, mesh = n.mesh;
    if (skin == null || mesh == null) return;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    final hipsAt = skin.joints.indexWhere((j) => j.name == 'hips');
    final hipsY = hipsAt < 0
        ? 0.0
        : -skin.inverseBind[hipsAt].getTranslation().y;
    final keep = <int>[];
    for (var v = 0; v < mesh.vertexCount; v++) {
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      final ix = skin.jointIndices[v * per + best];
      if (ix >= skin.joints.length) continue;
      final j = skin.joints[ix].name;
      if (j == 'spine' ||
          j == 'chest' ||
          (j == 'hips' && skin.bindPositions[v * 3 + 1] > hipsY)) {
        keep.add(v);
      }
    }
    if (keep.isNotEmpty) out.add((n, keep));
  });
  return out;
}

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) {
    if (n.name.isNotEmpty) out.putIfAbsent(n.name, () => w.clone());
  });
  return out;
}

/// How deep (metres; below 0: out of it) [hand] is in the torso: in the
/// chest's frame, at the hand's height, how far short of the torso's
/// outside it is, the way it lies from the torso's middle.
double _depth(
  Vector3 hand,
  List<(Node, List<int>)> torso,
  Map<Node, Matrix4> worlds,
  Matrix4 chest,
  double size,
) {
  final back = Matrix4.inverted(chest);
  final h = back.transformed3(hand.clone());
  final band = <Vector3>[];
  for (final (node, keep) in torso) {
    final w = worlds[node]!;
    final p = node.mesh!.positions;
    for (final v in keep) {
      final q = back.transformed3(
        w.transformed3(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2])),
      );
      if ((q.y - h.y).abs() < 0.04 * size) band.add(q);
    }
  }
  if (band.length < 8) return -1;
  var cx = 0.0, cz = 0.0;
  for (final q in band) {
    cx += q.x;
    cz += q.z;
  }
  cx /= band.length;
  cz /= band.length;
  final a = math.atan2(h.z - cz, h.x - cx);
  final rh = math.sqrt((h.x - cx) * (h.x - cx) + (h.z - cz) * (h.z - cz));
  var r = 0.0;
  for (final q in band) {
    var d = math.atan2(q.z - cz, q.x - cx) - a;
    while (d > math.pi) {
      d -= 2 * math.pi;
    }
    while (d < -math.pi) {
      d += 2 * math.pi;
    }
    if (d.abs() > 25 * math.pi / 180) continue;
    r = math.max(
      r,
      math.sqrt((q.x - cx) * (q.x - cx) + (q.z - cz) * (q.z - cz)),
    );
  }
  return r - rh;
}

Map<Node, Matrix4> _nodeWorlds(Node root) {
  final out = <Node, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) => out[n] = w.clone());
  return out;
}

/// Checks [design]'s export against the stage on every move it offers
/// ([only]: just these).
Future<List<String>> _check(
  CharacterDesign design, {
  bool Function(String id)? only,
}) async {
  final job = (design.toJson(), FacetLook.ps1.index);
  final model = buildModelJob(job);
  final size = model.spec.hipsY / FacetCharacter.liftRef;
  // The stage: the character as it builds it, its gear in the hands.
  final c = await instantiateFacet(model);
  final weapons = <Weapon>[];
  for (final w in [design.rightHand, design.leftArm]) {
    final m = w == null ? null : buildWeaponModel(w);
    if (m == null) continue;
    final weapon = await instantiateWeapon(m);
    attachWeapon(c, weapon);
    weapons.add(weapon);
  }
  final stage = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final loadout = designLoadout(design);
  final sword = design.rightHand != null, shield = design.leftArm != null;
  final big = carriedBigness(design);
  // What a game gets: the app's export, read back.
  final glb = facetGlbAllMovesJob(job);
  final loaded = await loadGltfModel(glb, name: 'export');
  final nodes = <String, Node>{};
  loaded.node.visit(
    Matrix4.identity(),
    (n, _) => nodes.putIfAbsent(n.name, () => n),
  );
  final rest = {
    for (final n in nodes.values)
      n: (n.position.clone(), n.rotation.clone(), n.scale.clone()),
  };
  void toRest() {
    for (final e in rest.entries) {
      e.key
        ..position = e.value.$1.clone()
        ..rotation = e.value.$2.clone()
        ..scale = e.value.$3.clone();
    }
  }

  // (standing, the two match: the same figure, the same place; a wand held
  // out as far as it needs to hang clear)
  final standing = standingArms(stage);
  if (loadout != Loadout.vape) expect(standing, isEmpty);
  if (loadout == Loadout.vape) expect(standing, isNotEmpty);
  restPose(stage);
  for (final e in standing.entries) {
    c.joints[e.key]!.rotation = e.value;
  }
  toRest();
  final s0 = _worlds(c.root), e0 = _worlds(loaded.node);
  for (final j in _joints) {
    expect(
      (s0[j]!.getTranslation() - e0[j]!.getTranslation()).length,
      lessThan(1e-3),
      reason: 'rest $j',
    );
  }
  final stageTorso = _torso(c.root), exportTorso = _torso(loaded.node);
  final problems = <String>[];
  for (final id in glbMoveIds(all: true, loadout: loadout)) {
    if (only != null && !only(id)) continue;
    // (A move that does not fit the gear is played with it put away:
    // another matter, left out here.)
    if (weapons.isNotEmpty && id != gearStanceId && !gearSafe(id, loadout)) {
      continue;
    }
    final m = gearMove(
      moveById(id)!,
      sword: sword,
      shield: shield,
      loadout: loadout,
      bigRight: big.right,
      bigLeft: big.left,
    );
    // (A crawl's empty hands in the shapes they lie down in, as the stage
    // puts them before it builds the clip: stage.dart _play.)
    final shaped = <String, HandShape>{};
    for (final side in crawlIds.contains(m.id) ? ['L', 'R'] : <String>[]) {
      final to = moveHand(m.id, side), was = c.handShape(side);
      if (to != null &&
          (was == HandShape.open || was == HandShape.relaxed) &&
          c.setHandShape(side, HandShape.named(to))) {
        shaped[side] = was;
      }
    }
    final played = buildClip(m, stage);
    shaped.forEach(c.setHandShape);
    final exported = loaded.animations[id]!;
    final d = m.duration;
    final keys = (d * glbClipFps).ceil();
    var worst = 0.0, worstJoint = '', worstT = 0.0;
    var deepest = 0.0, deepT = 0.0, deepSide = '';
    for (var i = 0; i < _frames; i++) {
      final t =
          math.min((keys * i / (_frames - 1)).round() / glbClipFps, d) -
          (i == _frames - 1 ? 1e-5 : 0);
      restPose(stage);
      played.apply(t);
      toRest();
      exported.apply(t);
      final sw = _worlds(c.root), ew = _worlds(loaded.node);
      for (final j in _joints) {
        final off =
            (sw[j]!.getTranslation() - ew[j]!.getTranslation()).length / size;
        if (off > worst) {
          worst = off;
          worstJoint = j;
          worstT = t;
        }
      }
      // The torso, on every other frame.
      if (i.isOdd) continue;
      final sn = _nodeWorlds(c.root), en = _nodeWorlds(loaded.node);
      updateSkins(c.root);
      updateSkins(loaded.node);
      for (final side in ['L', 'R']) {
        final a = _depth(
          sw['hand$side']!.getTranslation(),
          stageTorso,
          sn,
          sw['chest']!,
          size,
        );
        final b = _depth(
          ew['hand$side']!.getTranslation(),
          exportTorso,
          en,
          ew['chest']!,
          size,
        );
        final more = (b - math.max(a, 0.0)) / size;
        if (b > 0 && more > deepest) {
          deepest = more;
          deepT = t;
          deepSide = side;
        }
      }
    }
    if (worst > _tolerance) {
      problems.add(
        '$id: $worstJoint ${(worst * 1000).toStringAsFixed(1)} mm off the '
        'stage at ${worstT.toStringAsFixed(2)} s',
      );
    }
    if (deepest > _deeper) {
      problems.add(
        '$id: hand$deepSide ${(deepest * 1000).toStringAsFixed(1)} mm '
        'deeper in the torso than on the stage at '
        '${deepT.toStringAsFixed(2)} s',
      );
    }
  }
  for (final w in weapons) {
    w.dispose();
  }
  c.dispose();
  return problems;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (name, design) in equipBases) {
    bodyTest(
      name,
      '$name: every exported move plays as on the stage',
      () async {
        final problems = await _check(design);
        expect(problems, isEmpty, reason: problems.join('\n'));
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // Armed: a sword and a shield; a large vape wand (its own mouthpiece at
  // the lips), on the three frames.
  final armed = [
    (
      'sword and shield',
      (CharacterDesign d) => d
          .withWeapon(
            WeaponCarry.rightHand,
            const WeaponDesign('shortSword', 'steel'),
          )
          .withWeapon(
            WeaponCarry.leftForearm,
            const WeaponDesign('roundShield'),
          ),
      (String id) => weaponClass(id) != WeaponClass.unarmed,
    ),
    (
      'large vape wand',
      (CharacterDesign d) => d.withWeapon(
        WeaponCarry.rightHand,
        const WeaponDesign('axeWand', '', '', {}, {
          'body.size': 2.2,
          'body.length': 1.4,
        }),
      ),
      (String id) =>
          vapeTiming.containsKey(id) || weaponClass(id) != WeaponClass.unarmed,
    ),
  ];
  for (final (gear, arm, only) in armed) {
    for (final (name, design) in equipBases.where((b) => !b.$1.contains(','))) {
      if (name.startsWith('Extreme')) continue;
      bodyTest(
        name,
        '$name with a $gear: the moves with gear play as on the stage',
        () async {
          final problems = await _check(arm(design), only: only);
          expect(problems, isEmpty, reason: problems.join('\n'));
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );
    }
  }
}
