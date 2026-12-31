// How the realistic bodies stand and bend, in the .glb a game gets: `idle`
// with the hands loose, beside the body and not in it, the arms close, its
// loop shut and the breath and the weight in it; and in a run the front of
// the hip goes with the thigh and stays under the belt or the hem over it.
import 'dart:math' as math;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/hands_shown.dart';

typedef _Skin = ({
  Skin skin,
  List<Vector3> bind,
  List<Vector3> now,
  List<int> triangles,
  Map<String, Matrix4> joints,
});

/// The figure's body as [root] is posed: every corner where it was made and
/// where it is now, in the world.
_Skin _posed(Node root) {
  final worlds = <Node, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
  final body = worlds.keys.firstWhere(
    (n) => n.skin != null && (n.name == 'mesh_body' || n.name == 'body'),
  );
  final skin = body.skin!, mesh = body.mesh!, to = worlds[body]!;
  skin.update(mesh, to, worlds);
  Vector3 p(List<double> a, int v) =>
      Vector3(a[v * 3], a[v * 3 + 1], a[v * 3 + 2]);
  return (
    skin: skin,
    bind: [for (var v = 0; v < mesh.vertexCount; v++) p(skin.bindPositions, v)],
    now: [
      for (var v = 0; v < mesh.vertexCount; v++)
        to.transformed3(p(mesh.positions, v)),
    ],
    triangles: mesh.indices,
    joints: {for (final e in worlds.entries) e.key.name: e.value},
  );
}

/// How far (metres) a hand's own skin is inside the hips' and thighs', as
/// [root] is posed (less than nothing: that far beside them).
double _handIn(Node root) {
  final worlds = <Node, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
  final body = _posed(root);
  final skin = body.skin, per = skin.weights.length ~/ body.now.length;
  bool ofArm(int v) {
    for (var k = v * per; k < v * per + per; k++) {
      final j = skin.joints[skin.jointIndices[k]].name;
      if (skin.weights[k] > 0.05 && (j.contains('Arm') || j.contains('hand'))) {
        return true;
      }
    }
    return false;
  }

  final faces = [
    for (var i = 0; i < body.triangles.length; i += 3)
      if (!ofArm(body.triangles[i]))
        [for (var k = 0; k < 3; k++) body.now[body.triangles[i + k]]],
  ];
  var most = double.negativeInfinity;
  for (final (name, side) in const [
    ('mesh_hand_L_relaxed', 1.0),
    ('mesh_hand_R_relaxed', -1.0),
  ]) {
    final hand = worlds.keys.firstWhere(
      (n) => n.name == name && n.mesh != null,
    );
    final mesh = hand.mesh!;
    hand.skin?.update(mesh, worlds[hand]!, worlds);
    for (var v = 0; v < mesh.vertexCount; v++) {
      final p = worlds[hand]!.transformed3(
        Vector3(
          mesh.positions[v * 3],
          mesh.positions[v * 3 + 1],
          mesh.positions[v * 3 + 2],
        ),
      );
      for (final [a, b, c] in faces) {
        // Straight across from the hand, where the body's side is.
        final d = (b.y - c.y) * (a.z - c.z) + (c.z - b.z) * (a.y - c.y);
        if (d.abs() < 1e-9) continue;
        final u = ((b.y - c.y) * (p.z - c.z) + (c.z - b.z) * (p.y - c.y)) / d;
        final w = ((c.y - a.y) * (p.z - c.z) + (a.z - c.z) * (p.y - c.y)) / d;
        if (u < 0 || w < 0 || u + w > 1) continue;
        final x = (u * a.x + w * b.x + (1 - u - w) * c.x) * side;
        if (x > 0) most = math.max(most, x - p.x * side);
      }
    }
  }
  return most;
}

const _heavy = 'Woman, heavy', _jacket = 'Man, denim jacket';

void main() {
  final people = <String, RealisticDesign>{
    _heavy: RealisticDesign.dressed(sex: RealisticSex.female).copyWith(
      tweaks: BodyTweaks.fromJson(const {
        'hips': 0.6,
        'thighs': 0.7,
        'belly': 1.0,
        'waist': 0.9,
        'armWidth': 0.8,
      }),
    ),
    _jacket: RealisticDesign.fromJson(const {
      'kind': 'character',
      'model': 'realistic',
      'name': _jacket,
      'body': 'male',
      'outfit': 'hoodie',
      'top': 'low_jacket_denim',
      'bottom': 'low_jeans_straight',
    }),
    for (final sex in RealisticSex.values) ...{
      sex.label: RealisticDesign.dressed(sex: sex),
      '${sex.label}, striped tee': RealisticDesign(
        sex: sex,
        outfit: ROutfit.stripedTee,
      ),
    },
  };
  for (final MapEntry(key: name, value: design) in people.entries) {
    test('$name: stands at ease and bends round', () async {
      final glb = realisticGlbJob((
        design.toJson(),
        ['idle', 'run'],
        false,
        64,
      ));
      final file = await loadGltfModel(
        withHands(glb, handsAt(glb, 'idle', 0)),
        name: name,
      );
      final idle = file.animations['idle']!, run = file.animations['run']!;

      idle.apply(0);
      final first = _posed(file.node).joints;
      Vector3 at(Map<String, Matrix4> w, String j) => w[j]!.getTranslation();
      idle.apply(idle.duration - 1e-6);
      final last = _posed(file.node).joints;
      for (final j in ['hips', 'head', 'handL', 'handR', 'footL', 'footR']) {
        expect((at(first, j) - at(last, j)).length, lessThan(0.002), reason: j);
      }
      var side = 0.0, before = first, most = 0.0;
      for (var t = 1 / 30; t < idle.duration; t += 1 / 30) {
        idle.apply(t);
        final w = <String, Matrix4>{};
        file.node.visit(Matrix4.identity(), (n, m) => w[n.name] = m.clone());
        side = math.max(side, (at(w, 'hips').x - at(first, 'hips').x).abs());
        for (final s in ['L', 'R']) {
          final hop = (at(w, 'hand$s') - at(before, 'hand$s')).length;
          most = math.max(most, hop);
          final arm = at(w, 'lowerArm$s') - at(w, 'upperArm$s');
          expect(-arm.y / arm.length, greaterThan(0.9), reason: 'arm $s hangs');
        }
        before = w;
      }
      expect(side, greaterThan(0.015), reason: 'the weight goes over');
      expect(most, lessThan(0.006), reason: 'a hand hops');

      var handIn = double.negativeInfinity;
      for (var t = 0.0; t < idle.duration; t += 0.5) {
        idle.apply(t);
        handIn = math.max(handIn, _handIn(file.node));
      }
      expect(handIn, lessThan(-0.005), reason: 'a hand in the thigh');

      if (name == _heavy) return;
      // The hip through the run, in the hips' own space: how high the
      // trousers in front come over what is round the hips (his hoodie's
      // band, her belt), and how much of the thigh's turn they take a
      // hand's breadth under it.
      final s = _posed(file.node);
      final home = <String, Vector3>{
        for (var i = 0; i < s.skin.joints.length; i++)
          s.skin.joints[i].name: Matrix4.inverted(s.skin.inverseBind[i])
              .getTranslation(),
      };
      final hips = home['hips']!, leg = home['upperLegL']!;
      double turned(int v) {
        final per = s.skin.weights.length ~/ s.bind.length;
        var sum = 0.0;
        for (var k = v * per; k < v * per + per; k++) {
          final j = s.skin.joints[s.skin.jointIndices[k]].name;
          final part = j.startsWith('bend_upperLeg')
              ? int.parse(j.split('_').last) / 100
              : (j.contains('Leg') ? 1.0 : 0.0);
          sum += part * s.skin.weights[k];
        }
        return sum;
      }

      List<int> front(double from, double to) => [
        for (var v = 0; v < s.bind.length; v++)
          if (s.bind[v].z > 0.02 &&
              s.bind[v].x.abs() > 0.03 &&
              s.bind[v].x.abs() < 0.14 &&
              s.bind[v].y > leg.y + from &&
              s.bind[v].y < leg.y + to)
            v,
      ];
      final band = design.outfit == ROutfit.hoodie
          ? hips.y - 0.075
          : hips.y - 0.045;
      final under = [
        for (final v in front(-0.105, 0.1))
          if (s.bind[v].y < band - 0.005) v,
      ];
      var over = double.negativeInfinity;
      for (var t = 0.0; t < run.duration; t += 1 / 30) {
        run.apply(t);
        final p = _posed(file.node);
        final back = Matrix4.inverted(p.joints['hips']!);
        for (final v in under) {
          over = math.max(over, back.transformed3(p.now[v]).y + hips.y - band);
        }
      }
      final fold = front(-0.1, -0.02).map(turned).toList();
      final share = fold.reduce((a, b) => a + b) / fold.length;
      if (name != _jacket) {
        expect(over, lessThan(0.008), reason: 'a thigh through the waist');
      }
      // (Folded by the crotch the bare-waisted woman's took 0.45, and the
      // jacketed man's jeans stood out as a block; under a long tee the
      // cloth bends with the tee over it, which a thigh lifts.)
      expect(
        share,
        greaterThan(switch (name) {
          _jacket => 0.85,
          'Woman' => 0.55,
          _ => 0.3,
        }),
        reason: 'the front of the hip goes with the thigh',
      );
    });
  }
}
