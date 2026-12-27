// Kneeling and bowing, the back of a skirt (or a coat, or tassets) lies
// over the seat and falls short of the shoes, never out over them, and a
// coat covers the seat of the trousers under it. Every skirt on every
// body, read back from the .glb a game gets.
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

final _wear = <String, CharacterDesign Function(CharacterDesign)>{
  for (final id in [
    'skirt_pleated_mini',
    'skirt_plaid_mini',
    'skirt_denim_mini',
    'skirt_skater_floral',
    'skirt_long_flowy',
    'armour_tassets',
  ])
    id: (d) => d.copyWith(bottom: id),
  'coat_long': (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  'coat_long, open': (d) => d.copyWith(outer: 'coat_long', outerOpen: true),
};

/// The moves that kneel, and when (a share of the move).
const _moves = [
  ('kneel', 0.6),
  ('kneel', 0.9),
  ('seizaBow', 0.5),
  ('dogeza', 0.5),
  ('sadKneel', 0.7),
  ('emoGrief', 0.5),
  ('emoLoneliness', 0.5),
];

/// What is left as it is (MANUAL.md says so): on these bodies these
/// garments' hems come down on the shoes, or the seat shows by a hand's
/// breadth.
const _left = {
  'Mini frame': ['skirt_skater_floral', 'coat_long'],
  'Extreme sliders, tall': ['coat_long'],
  'Extreme sliders, short': ['coat_long'],
};

/// Where the back of the seat (bind pose) is not under the coat, as the
/// figure under [root] (a loaded .glb) is posed now: straight out from
/// the seat there is no cloth.
List<String> _bareSeat(Node root, FacetSpec s) {
  final worlds = <Node, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
  final body = worlds.keys.firstWhere(
    (n) => n.skin != null && (n.name == 'mesh_body' || n.name == 'skin:body'),
  );
  final skin = body.skin!, mesh = body.mesh!;
  skin.update(mesh, worlds[body]!, worlds);
  final per = skin.jointIndices.length ~/ mesh.vertexCount;
  bool cloth(int v) {
    for (var k = v * per; k < v * per + per; k++) {
      if (skin.weights[k] > 0 &&
          skin.joints[skin.jointIndices[k]].name.startsWith('cloth')) {
        return true;
      }
    }
    return false;
  }

  Vector3 p(int v) => Vector3(
    mesh.positions[v * 3],
    mesh.positions[v * 3 + 1],
    mesh.positions[v * 3 + 2],
  );
  final hips = skin.joints.firstWhere((j) => j.name == 'hips');
  final turn = (Matrix4.inverted(worlds[body]!) * worlds[hips]! as Matrix4)
      .getRotation();
  final ix = mesh.indices;
  // (the coat's cloth: in the body's own mesh, or worn open in its own)
  final toBody = Matrix4.inverted(worlds[body]!);
  final over = <(Vector3, Vector3, Vector3)>[];
  for (final n in worlds.keys) {
    final worn = n.skin, m = n.mesh;
    if (worn == null || m == null) continue;
    if (n != body) worn.update(m, worlds[n]!, worlds);
    final own = toBody * worlds[n]! as Matrix4;
    final each = worn.jointIndices.length ~/ m.vertexCount;
    bool hangs(int v) {
      for (var k = v * each; k < v * each + each; k++) {
        if (worn.weights[k] > 0 &&
            worn.joints[worn.jointIndices[k]].name.startsWith('cloth')) {
          return true;
        }
      }
      return false;
    }

    Vector3 q(int v) => own.transformed3(
      Vector3(
        m.positions[v * 3],
        m.positions[v * 3 + 1],
        m.positions[v * 3 + 2],
      ),
    );
    for (var i = 0; i < m.indices.length; i += 3) {
      final (x, y, z) = (m.indices[i], m.indices[i + 1], m.indices[i + 2]);
      if (hangs(x) || hangs(y) || hangs(z)) over.add((q(x), q(y), q(z)));
    }
  }
  final out = <String>{};
  final b = skin.bindPositions;
  bool ofHips(int v) {
    var w = 0.0;
    for (var k = v * per; k < v * per + per; k++) {
      if (skin.joints[skin.jointIndices[k]].name == 'hips') {
        w += skin.weights[k];
      }
    }
    return w > 0.9;
  }

  // (the seat's back: the faces of the trousers between where the legs
  // part and the coat's hem)
  final low = s.torso.first.y, top = s.torso[1].y;
  for (var i = 0; i < ix.length; i += 3) {
    final vs = [ix[i], ix[i + 1], ix[i + 2]];
    if (vs.any(cloth) || !vs.every(ofHips)) continue;
    if (vs.any((v) => b[v * 3 + 1] < low - 1e-3 || b[v * 3 + 1] > top + 1e-3)) {
      continue;
    }
    double mean(int a) => vs.fold(0.0, (m, v) => m + b[v * 3 + a]) / 3;
    final x = mean(0), y = mean(1), z = mean(2);
    if (z > -0.5 * s.torso[1].back) continue;
    final from = (p(vs[0]) + p(vs[1]) + p(vs[2])) / 3.0;
    final way = turn.transformed(Vector3(x, 0, z))..normalize();
    final covered = over.any((t) {
      final e1 = t.$2 - t.$1, e2 = t.$3 - t.$1;
      final h = way.cross(e2);
      final a = e1.dot(h);
      if (a.abs() < 1e-12) return false;
      final f = from - t.$1;
      final u = f.dot(h) / a;
      if (u < -0.01 || u > 1.01) return false;
      final q = f.cross(e1);
      final w = way.dot(q) / a;
      if (w < -0.01 || u + w > 1.01) return false;
      return e2.dot(q) / a > -0.002;
    });
    if (!covered) {
      out.add('${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)}');
    }
  }
  return out.toList();
}

/// What is wrong with [model]'s cloth as the figure under [root] is posed
/// now, its cloth's bones at [bone] (chain and row of a grid).
List<String> _faults(
  FacetModel model,
  ClothRig rig,
  Node root,
  Vector3 Function(int grid, int chain, int row) bone, {
  required bool coat,
}) {
  final out = <String>[
    if (coat)
      for (final hole in _bareSeat(root, model.spec)) 'the seat shows at $hole',
  ];
  final (heel, toe, round) = rig.footCapsule;
  final middle = model.bindJoints['hips']!.z;
  final world = <String, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) {
    if (n.name.isNotEmpty) world.putIfAbsent(n.name, () => w.clone());
  });
  Vector3 at(String n) => world[n]!.getTranslation();
  final hip = (at('upperLegL') + at('upperLegR')) / 2.0;
  final leg = (at('lowerLegL') + at('lowerLegR')) / 2.0 - hip;
  final side = (at('upperLegL') - at('upperLegR'))..normalize();
  // How far [q] is from the middle line of the two thighs, leaving out how
  // far to a side it is.
  double below(Vector3 q) {
    final t = ((q - hip).dot(leg) / leg.length2).clamp(0.0, 1.0);
    final away = q - hip - leg * t;
    away.sub(side * away.dot(side));
    return away.length;
  }

  for (final (n, g) in rig.grids.indexed) {
    if (g.panel.name == 'tail') continue;
    for (var c = 0; c < g.chains; c++) {
      // (the back of it, round to its corners)
      final b = g.bind[c][g.rows];
      final wide = math.sqrt(b.x * b.x + (b.z - middle) * (b.z - middle));
      if ((middle - b.z) / wide < 0.3) continue;
      for (var k = 0; k < g.rows; k++) {
        final q = bone(n, c, k);
        // (straight behind a shoe, how much further out it is than the
        // shoe's middle; between the two shoes it may be anywhere)
        for (final f in const ['footL', 'footR']) {
          final a = world[f]!.transformed3(Vector3(heel[0], heel[1], heel[2]));
          final b = world[f]!.transformed3(Vector3(toe[0], toe[1], toe[2]));
          final u = ((q - a).dot(b - a) / (b - a).length2).clamp(0.0, 1.0);
          final on = a + (b - a) * u;
          if ((q - on).dot(side).abs() > round) continue;
          final over = below(q) - below(on);
          if (over > 0) {
            out.add(
              '${g.boneName(c, k)} is ${(over * 1000).toStringAsFixed(0)} mm '
              'outside the shoe',
            );
          }
        }
      }
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (name, base) in equipBases) {
    test('$name: skirts and coats lie right, kneeling', () {
      final faults = <String>[];
      final clips = <String, AnimationClip>{};
      for (final MapEntry(key: wear, value: dress) in _wear.entries) {
        if (_left[name]?.any(wear.startsWith) ?? false) continue;
        final model = buildModelJob((
          dress(base).toJson(),
          FacetLook.ps1.index,
        ));
        final stage = facetRig(model, skinned: true);
        final body = stage.root.children.firstWhere(
          (c) => c.name == 'skin:body',
        );
        final rig = (body.skin! as FacetSkin).cloth.rig;
        clips.clear();
        for (final (id, share) in _moves) {
          final clip = clips[id] ??= buildClip(moveById(id)!, stage);
          restPose(stage);
          clip.apply(clip.duration * share);
          final worlds = <Node, Matrix4>{};
          stage.root.visit(Matrix4.identity(), (n, w) {
            worlds[n] = w.clone();
          });
          body.skin!.update(body.mesh!, worlds[body]!, worlds);
          final points = rig.lastPoints;
          faults.addAll([
            for (final f in _faults(
              model,
              rig,
              stage.root,
              (g, c, k) => points[g][c][k + 1],
              coat: wear.startsWith('coat'),
            ))
              '$wear, $id at $share: $f',
          ]);
        }
      }
      expect(faults, isEmpty, reason: faults.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 6)));
  }

  test('and in the .glb a game gets', () async {
    final faults = <String>[];
    for (final i in const [1, 4, 7]) {
      for (final wear in const ['skirt_long_flowy', 'coat_long']) {
        final model = buildModelJob((
          _wear[wear]!(equipBases[i].$2).toJson(),
          FacetLook.ps1.index,
        ));
        final stage = facetRig(model, skinned: true);
        const moves = [('kneel', 0.9), ('dogeza', 0.5)];
        final file = await loadGltfModel(
          exportFacetGlb(
            model,
            clips: [
              for (final (id, _) in moves)
                bakeGlbClip(id, stage, sword: false, shield: false),
            ],
          ),
          name: 'export',
        );
        final rig = ClothRig.of(model);
        for (final (id, share) in moves) {
          final clip = file.animations[id]!;
          clip.apply(clip.duration * share);
          final at = <String, Vector3>{};
          file.node.visit(Matrix4.identity(), (n, w) {
            at.putIfAbsent(n.name, w.getTranslation);
          });
          faults.addAll([
            for (final f in _faults(
              model,
              rig,
              file.node,
              (g, c, k) => at[rig.grids[g].boneName(c, k)]!,
              coat: wear == 'coat_long',
            ))
              '${equipBases[i].$1}, $wear, $id at $share: $f',
          ]);
        }
      }
    }
    expect(faults, isEmpty, reason: faults.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 6)));
}
