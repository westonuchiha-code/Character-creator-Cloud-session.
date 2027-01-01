// Long clothes in every move, on every base, on the stage and in the
// exported file (EXPORTS.md, Cloth):
// the long skirt and the tassets hang on cloth bones the solver
// (character_kit cloth.dart) places. Sampled through every move the
// creator offers:
//  * the exported file's cloth bones are where the stage has them (the
//    export is solved by the same code, keyed every frame);
//  * no cloth corner is inside a leg or a foot beyond a little;
//  * none is under the floor;
//  * no edge of the cloth is stretched far past its own length (cloth,
//    not rubber).
// The leg bends (hips and knees) are in every file, so baggy trousers
// bend at a raised knee instead of stretching: checked here as their
// edges' stretch too.
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/fists.dart' show moveHand;
import 'package:character_creator/src/moves/gear_moves.dart' show gearMove;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_crawl.dart' show crawlIds;
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// Frames sampled through each move.
const _frames = 6;

/// Metres (at Juno's size) a cloth bone may be off the stage's.
const _boneOff = 0.004;

// The next three are guards set just over what the cloth does today on
// every base (docs/cloth_design.md, Weak spots), not where it should end
// up: a chain every other column cuts through a knee or shin narrower
// than the gap between two chains, and a lifted bone stretches its
// neighbours' edges. They catch a change for the worse.

/// Metres (at Juno's size) a cloth corner may be in a leg or a foot.
const _inLeg = 0.28;

/// Metres a cloth corner may be under the floor.
const _underFloor = 0.002;

/// How much longer than its own length a cloth edge may get.
const _stretch = 4.5;

/// The same for trousers' edges at the bent hips and knees.
const _trouserStretch = 3.5;

const _onlyBases = String.fromEnvironment('BASES');
const _onlyWear = String.fromEnvironment('WEAR');
const _report = bool.fromEnvironment('REPORT');
const _onlyMoves = String.fromEnvironment('MOVES');

final _wear = <String, CharacterDesign Function(CharacterDesign)>{
  'long skirt': (d) => d.copyWith(bottom: 'skirt_long_flowy'),
  'tassets': (d) => d.copyWith(bottom: 'armour_tassets'),
  'baggy jeans': (d) => d.copyWith(bottom: 'jeans_baggy_wide'),
};

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) {
    if (n.name.isNotEmpty) out.putIfAbsent(n.name, () => w.clone());
  });
  return out;
}

class _Worst {
  double value = 0;
  String where = '';
  final byMove = <String, double>{};
  void note(double v, String w) {
    final id = w.split(' ')[1];
    if (v > (byMove[id] ?? 0)) byMove[id] = v;
    if (v > value) {
      value = v;
      where = w;
    }
  }
}

Future<List<String>> _check(String wear, CharacterDesign design) async {
  final job = (design.toJson(), FacetLook.ps1.index);
  final model = buildModelJob(job);
  final rig = ClothRig.of(model);
  final size = model.spec.hipsY / FacetCharacter.liftRef;
  final c = await instantiateFacet(model);
  final stage = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final trousers = rig.grids.isEmpty;
  final glb = trousers ? null : facetGlbAllMovesJob(job);
  final loaded = glb == null ? null : await loadGltfModel(glb, name: 'export');
  final rest = loaded == null
      ? const <Node, (Vector3, Quaternion, Vector3)>{}
      : {
          for (final n in _worlds(
            loaded.node,
          ).keys.map((name) => _find(loaded.node, name)!))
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

  // The skins, and the edges checked on each: the cloth's (or, in
  // trousers, the legs' from the hips down).
  final skins = <(FacetSkin, Mesh, List<(int, int, double)>)>[];
  c.root.visit(Matrix4.identity(), (n, _) {
    final skin = n.skin, mesh = n.mesh;
    if (skin is! FacetSkin || mesh == null) return;
    final b = skin.bindPositions, ix = mesh.indices;
    final hipsY = model.spec.hipsY;
    // (the legs: what follows the thighs, shins and their bends)
    bool leg(int v) {
      for (var k = 0; k < 4; k++) {
        final j = skin.jointIndices[v * 4 + k];
        final bends = 17 + legBends.length;
        if (skin.weights[v * 4 + k] > 0 && j >= 11 && j < bends) return true;
      }
      return false;
    }

    bool use(int v) => trousers
        ? (skin.part == 'body' && b[v * 3 + 1] < hipsY && leg(v))
        : skin.onCloth(v);
    final edges = <(int, int, double)>[];
    final seen = <int>{};
    for (var t = 0; t + 2 < ix.length; t += 3) {
      for (var e = 0; e < 3; e++) {
        final a = ix[t + e], bb = ix[t + (e + 1) % 3];
        if (!use(a) || !use(bb)) continue;
        final key = math.min<int>(a, bb) * 1000003 + math.max<int>(a, bb);
        if (!seen.add(key)) continue;
        final l = Vector3(
          b[a * 3] - b[bb * 3],
          b[a * 3 + 1] - b[bb * 3 + 1],
          b[a * 3 + 2] - b[bb * 3 + 2],
        ).length;
        if (l > 0.004) edges.add((a, bb, l));
      }
    }
    skins.add((skin, mesh, edges));
  });

  // How deep each cloth corner is in the legs standing (the bind pose):
  // only deeper than that counts.
  final bindJoints = [
    for (final n in facetJoints) Matrix4.translation(model.bindJoints[n]!),
  ];
  final restDepth = <FacetSkin, List<double>>{
    for (final (skin, mesh, _) in skins)
      skin: [
        for (var v = 0; v < mesh.vertexCount; v++)
          math.max(
            0.0,
            rig.legDepth(
              bindJoints,
              Vector3(
                skin.bindPositions[v * 3],
                skin.bindPositions[v * 3 + 1],
                skin.bindPositions[v * 3 + 2],
              ),
            ),
          ),
      ],
  };
  final off = _Worst(), inLeg = _Worst(), under = _Worst(), stretch = _Worst();
  final bad = _Worst();
  final names = rig.extraNames;
  final loadout = designLoadout(design);
  for (final id in glbMoveIds(all: true, loadout: loadout)) {
    if (_onlyMoves.isNotEmpty && !_onlyMoves.split(',').contains(id)) continue;
    final m = gearMove(moveById(id)!, loadout: loadout);
    // (A crawl's empty hands in the shapes they lie down in, as the stage
    // and the file put them before they build the clip: stage.dart _play.)
    final shaped = <String, HandShape>{};
    for (final side in crawlIds.contains(id) ? ['L', 'R'] : <String>[]) {
      final to = moveHand(id, side), was = c.handShape(side);
      if (to != null &&
          (was == HandShape.open || was == HandShape.relaxed) &&
          c.setHandShape(side, HandShape.named(to))) {
        shaped[side] = was;
      }
    }
    final played = buildClip(m, stage);
    shaped.forEach(c.setHandShape);
    final exported = loaded?.animations[id];
    final d = m.duration;
    final keys = (d * glbClipFps).ceil();
    for (var i = 0; i < _frames; i++) {
      // (on the file's own keys, the last one before the end: between
      // keys the file's cloth is the keys' blend, not a solve)
      final t =
          math.min((keys * i / (_frames - 1)).round(), keys - 1) / glbClipFps;
      final at = '$id at ${t.toStringAsFixed(2)} s';
      restPose(stage);
      played.apply(t);
      updateSkins(c.root);
      final state = skins.first.$1.cloth;
      final joints = state.lastJoints;
      final rootM = Matrix4.compose(
        c.root.position,
        c.root.rotation,
        c.root.scale,
      );
      // (where the body itself is under the floor, its hips ring is, and
      // the cloth there follows it: only deeper than that counts)
      var sunk = 0.0;
      for (final g in rig.lastPoints) {
        for (final chain in g) {
          sunk = math.max(sunk, state.floorY - chain[0].y);
        }
      }
      for (final (skin, mesh, edges) in skins) {
        final p = mesh.positions;
        if (!trousers) {
          for (var v = 0; v < mesh.vertexCount; v++) {
            if (!skin.onCloth(v)) continue;
            final q = Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
            // (cloth caught under a leg lying on the floor, or in a
            // folded knee, is held there: not counted)
            inLeg.note(
              (rig.legDepth(joints, q, floorY: state.floorY) -
                      restDepth[skin]![v]) /
                  size,
              '${skin.part} $at',
            );
            under.note(state.floorY - q.y - sunk, '${skin.part} $at');
          }
        }
        for (final v in p) {
          if (!v.isFinite) bad.note(1, '${skin.part} $at');
        }
        for (final (a, b, l) in edges) {
          final now = Vector3(
            p[a * 3] - p[b * 3],
            p[a * 3 + 1] - p[b * 3 + 1],
            p[a * 3 + 2] - p[b * 3 + 2],
          ).length;
          stretch.note(now / l, '${skin.part} $at');
        }
      }
      if (exported != null) {
        toRest();
        exported.apply(t);
        final ew = _worlds(loaded!.node);
        for (var k = 0; k < names.length; k++) {
          final e = ew[names[k]];
          if (e == null) {
            off.note(1, '${names[k]} missing from the file');
            continue;
          }
          final s = (rootM * state.placed[k] as Matrix4).getTranslation();
          if (!e.getTranslation().x.isFinite) bad.note(1, '${names[k]} $at');
          off.note((s - e.getTranslation()).length / size, '${names[k]} $at');
        }
      }
    }
  }
  c.dispose();
  final most = trousers ? _trouserStretch : _stretch;
  if (_report) {
    // ignore: avoid_print
    print(
      '$wear: bones off ${(off.value * 1000).toStringAsFixed(1)} mm '
      '(${off.where}); in a leg ${(inLeg.value * 1000).toStringAsFixed(1)} mm '
      '(${inLeg.where}); under the floor '
      '${(under.value * 1000).toStringAsFixed(1)} mm (${under.where}); '
      'stretch x${stretch.value.toStringAsFixed(2)} (${stretch.where})',
    );
    String list(_Worst w, double over, double scale) => [
      for (final e in w.byMove.entries)
        if (e.value > over) '${e.key} ${(e.value * scale).toStringAsFixed(2)}',
    ].join(', ');
    // ignore: avoid_print
    print('  stretched: ${list(stretch, most, 1)}');
    // ignore: avoid_print
    print('  in a leg (mm): ${list(inLeg, _inLeg, 1000)}');
  }
  return [
    if (bad.value > 0) 'not a number in the cloth: ${bad.where}',
    if (off.value > _boneOff)
      'cloth bone ${(off.value * 1000).toStringAsFixed(1)} mm off the stage: '
          '${off.where}',
    if (inLeg.value > _inLeg)
      'cloth ${(inLeg.value * 1000).toStringAsFixed(1)} mm in a leg: '
          '${inLeg.where}',
    if (under.value > _underFloor)
      'cloth ${(under.value * 1000).toStringAsFixed(1)} mm under the floor: '
          '${under.where}',
    if (stretch.value > most)
      'an edge stretched x${stretch.value.toStringAsFixed(2)}: '
          '${stretch.where}',
  ];
}

Node? _find(Node root, String name) {
  Node? out;
  root.visit(Matrix4.identity(), (n, _) {
    if (out == null && n.name == name) out = n;
  });
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (bi, (name, base)) in equipBases.indexed) {
    if (_onlyBases.isNotEmpty && !_onlyBases.split(',').contains('$bi')) {
      continue;
    }
    for (final MapEntry(key: wear, value: dress) in _wear.entries) {
      if (_onlyWear.isNotEmpty && !_onlyWear.split(',').contains(wear)) {
        continue;
      }
      test('$name, $wear: cloth in every move, stage and file', () async {
        final problems = await _check('$name, $wear', dress(base));
        expect(problems, isEmpty, reason: problems.join('\n'));
        // (every move baked and solved: 6 to 8 minutes alone)
      }, timeout: const Timeout(Duration(minutes: 20)));
    }
  }
}
