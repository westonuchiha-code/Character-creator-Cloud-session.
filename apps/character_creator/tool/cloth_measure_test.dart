// Every cloth measure, moment by moment (docs/cloth_design.md): how far
// hanging cloth stands off what is under it kneeling, how far a leg is out
// through it, how deep it is in a leg, how far its edges stretch, how far
// it is under the floor, how far a hair's nudge of the pose moves it, and
// in any pose how far it is from the nearest leg, body or arm (a flap
// standing out over a raised knee).
// Written as one line per base, garment, move and moment, so two runs
// (before and after a change to the solver) can be set side by side:
//
//   cd apps/character_creator && flutter test tool/cloth_measure_test.dart
//     --dart-define=OUT=/some/file.tsv [--dart-define=BASES=0,10]
//     [--dart-define=WEAR=coat,skirt] [--dart-define=MOVES=kneel,squatLow]
//     [--dart-define=MOMENTS=6] [--dart-define=NUDGES=6]
//     [--dart-define=LEGS=0] (leaves out the slow leg measure)
import 'dart:io';
import 'dart:math' as math;

import 'package:character_creator/src/cloth_markers.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart' show gearMove;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/cloth.tsv');
const _bases = String.fromEnvironment('BASES');
const _wears = String.fromEnvironment('WEAR');
const _moves = String.fromEnvironment('MOVES');
const _moments = int.fromEnvironment('MOMENTS', defaultValue: 6);
const _nudges = int.fromEnvironment('NUDGES', defaultValue: 6);
const _legs = int.fromEnvironment('LEGS', defaultValue: 1) == 1;

final _looks = <String, CharacterDesign Function(CharacterDesign)>{
  'coat': (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  'coatOpen': (d) => d.copyWith(outer: 'coat_long', outerOpen: true),
  'skirt': (d) => d.copyWith(bottom: 'skirt_long_flowy'),
  'tassets': (d) => d.copyWith(bottom: 'armour_tassets'),
  'mini': (d) => d.copyWith(bottom: 'skirt_pleated_mini'),
  'coatSkirt': (d) => d.copyWith(
    bottom: 'skirt_long_flowy',
    outer: 'coat_long',
    outerOpen: true,
  ),
};

/// The most a cloth point moves for a pose nudged [n] times by a
/// thousandth of a millimetre.
double _nudged(ClothRig rig, List<Matrix4> joints, double floorY, int n) {
  List<Vector3> points(List<Matrix4> j) {
    rig.solve(j, floorY: floorY);
    return [
      for (final g in rig.lastPoints)
        for (final chain in g)
          for (final v in chain) v.clone(),
    ];
  }

  final r = math.Random(1);
  double off() => (r.nextDouble() - .5) * 2e-6;
  final base = points(joints);
  var worst = 0.0;
  for (var trial = 0; trial < n; trial++) {
    final p = points([
      for (final m in joints)
        m.clone()
          ..setTranslation(m.getTranslation() + Vector3(off(), off(), off())),
    ]);
    for (var i = 0; i < p.length; i++) {
      worst = math.max(worst, (p[i] - base[i]).length);
    }
  }
  points(joints);
  return worst;
}

/// How far [q] is from the figure at [joints]: its legs, its body from the
/// hips to the chest, its arms ([size]: the figure's, for their widths).
double _offBody(ClothRig rig, List<Matrix4> joints, Vector3 q, double size) {
  var d = rig.legClearance(joints, q);
  void bone(int a, int b, double r) {
    final from = joints[a].getTranslation();
    final way = joints[b].getTranslation() - from;
    final t = ((q - from).dot(way) / math.max(way.length2, 1e-12)).clamp(
      0.0,
      1.0,
    );
    d = math.min(d, (q - from - way * t).length - r);
  }

  bone(0, 2, rig.thighProfile.first.$2 * 1.1);
  for (final arm in const [5, 8]) {
    bone(arm, arm + 1, 0.05 * size);
    bone(arm + 1, arm + 2, 0.045 * size);
  }
  return math.max(0, d);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('cloth measures', () async {
    final sink = File(_out).openWrite();
    final watch = Stopwatch()..start();
    for (final (bi, (_, base)) in equipBases.indexed) {
      if (_bases.isNotEmpty && !_bases.split(',').contains('$bi')) continue;
      for (final MapEntry(key: wear, value: dress) in _looks.entries) {
        if (_wears.isNotEmpty && !_wears.split(',').contains(wear)) continue;
        final design = dress(base);
        final model = buildModelJob((design.toJson(), FacetLook.ps1.index));
        final rig = ClothRig.of(model);
        final size = model.spec.hipsY / FacetCharacter.liftRef;
        final stand = model.bindJoints['hips']!.y;
        final c = await instantiateFacet(model);
        final stage = Character(
          'human',
          c.root,
          c.joints,
          c.rest,
          c.hipsY,
          liftRef: FacetCharacter.liftRef,
        );
        final check = ClothCheck(c.root, model);
        final skins =
            <(FacetSkin, Mesh, List<(int, int, double)>, List<double>)>[];
        final bind = [
          for (final n in facetJoints)
            Matrix4.translation(model.bindJoints[n]!),
        ];
        for (final n in c.root.children) {
          final skin = n.skin, mesh = n.mesh;
          if (skin is! FacetSkin || mesh == null) continue;
          final b = skin.bindPositions, ix = mesh.indices;
          Vector3 at(int v) => Vector3(b[v * 3], b[v * 3 + 1], b[v * 3 + 2]);
          final edges = <(int, int, double)>[];
          final seen = <int>{};
          for (var t = 0; t + 2 < ix.length; t += 3) {
            for (var e = 0; e < 3; e++) {
              final a = ix[t + e], bb = ix[t + (e + 1) % 3];
              if (!skin.onCloth(a) || !skin.onCloth(bb)) continue;
              if (!seen.add(math.min(a, bb) * 1000003 + math.max(a, bb))) {
                continue;
              }
              final l = (at(a) - at(bb)).length;
              if (l > 0.004) edges.add((a, bb, l));
            }
          }
          skins.add((
            skin,
            mesh,
            edges,
            [
              for (var v = 0; v < mesh.vertexCount; v++)
                math.max(0.0, rig.legDepth(bind, at(v))),
            ],
          ));
        }
        final loadout = designLoadout(design);
        for (final id in glbMoveIds(all: true, loadout: loadout)) {
          if (_moves.isNotEmpty && !_moves.split(',').contains(id)) continue;
          final m = gearMove(moveById(id)!, loadout: loadout);
          final clip = buildClip(m, stage);
          for (var i = 0; i < _moments; i++) {
            final t = m.duration * (i + 0.5) / _moments;
            restPose(stage);
            clip.apply(t);
            updateSkins(c.root);
            final state = skins.first.$1.cloth;
            final joints = state.lastJoints;
            var inLeg = 0.0, under = 0.0, stretch = 0.0, sunk = 0.0;
            var away = 0.0;
            for (final g in rig.lastPoints) {
              for (final chain in g) {
                sunk = math.max(sunk, state.floorY - chain[0].y);
              }
            }
            for (final (skin, mesh, edges, rest) in skins) {
              final p = mesh.positions;
              for (var v = 0; v < mesh.vertexCount; v++) {
                if (!skin.onCloth(v)) continue;
                final q = Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
                final d =
                    rig.legDepth(joints, q, floorY: state.floorY) - rest[v];
                inLeg = math.max(inLeg, d / size);
                under = math.max(under, state.floorY - q.y - sunk);
                away = math.max(away, _offBody(rig, joints, q, size) / size);
              }
              for (final (a, b, l) in edges) {
                final now = Vector3(
                  p[a * 3] - p[b * 3],
                  p[a * 3 + 1] - p[b * 3 + 1],
                  p[a * 3 + 2] - p[b * 3 + 2],
                ).length;
                stretch = math.max(stretch, now / l);
              }
            }
            // (on its knees: as the markers tell it)
            double y(int j) => joints[j].getTranslation().y;
            final h = y(0);
            final kneels =
                h > 0.25 * stand &&
                h < 0.55 * stand &&
                math.min(y(12), y(15)) < 0.2 * stand &&
                math.max(y(13), y(16)) < 0.25 * stand;
            final off = kneels ? check.standsOff() / size : 0.0;
            final legs = _legs && check.any ? check.legsOut().$1 / size : 0.0;
            final nudge = _nudges > 0
                ? _nudged(rig, joints, state.floorY, _nudges)
                : 0.0;
            String mm(double v) => (v * 1000).toStringAsFixed(2);
            sink.writeln(
              '$bi\t$wear\t$id\t${t.toStringAsFixed(3)}\t${mm(off)}\t'
              '${mm(legs)}\t${mm(inLeg)}\t${stretch.toStringAsFixed(3)}\t'
              '${mm(under)}\t${mm(nudge)}\t${mm(away)}',
            );
          }
        }
        c.dispose();
        // ignore: avoid_print
        print('$bi $wear ${watch.elapsed.inSeconds} s');
      }
    }
    await sink.close();
  }, timeout: const Timeout(Duration(hours: 8)));
}
