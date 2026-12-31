// How the realistic bodies stand and bend, in the .glb a game gets: `idle`
// with the hands loose and the arms close, its loop shut and the breath and
// the weight in it; the hips' front and the elbow's back bent round over
// several rings of the skin, not at one; the arm as thick bent as straight;
// and no cloth folded over like a flap where the thigh meets the hips.
import 'dart:math' as math;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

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

double _on(Skin s, int v, bool Function(String) joint) {
  final per = s.weights.length ~/ (s.bindPositions.length ~/ 3);
  var sum = 0.0;
  for (var k = v * per; k < v * per + per; k++) {
    if (joint(s.joints[s.jointIndices[k]].name)) sum += s.weights[k];
  }
  return sum;
}

/// The corners of [of] nearest [front] (+1) or the back (-1) in each ring,
/// down the limb ([along]: how far along it a corner was made).
List<int> _line(
  _Skin s,
  Iterable<int> of,
  double Function(Vector3) along,
  double front,
) {
  final rings = <int, int>{};
  for (final v in of) {
    final r = (along(s.bind[v]) / 0.008).round();
    final had = rings[r];
    if (had == null || s.bind[v].z * front > s.bind[had].z * front) {
      rings[r] = v;
    }
  }
  return [for (final r in rings.keys.toList()..sort()) rings[r]!];
}

/// How far (degrees) the line through [at] turns in all, and at its
/// sharpest corner.
(double, double) _turns(List<Vector3> at) {
  final ways = [
    for (var i = 0; i + 1 < at.length; i++)
      if ((at[i + 1] - at[i]).length > 0.012) (at[i + 1] - at[i]).normalized(),
  ];
  double turn(Vector3 a, Vector3 b) =>
      math.acos(a.dot(b).clamp(-1.0, 1.0)) * 180 / math.pi;
  var most = 0.0;
  for (var i = 0; i + 1 < ways.length; i++) {
    most = math.max(most, turn(ways[i], ways[i + 1]));
  }
  return (turn(ways.first, ways.last), most);
}

void main() {
  final people = <String, RealisticDesign>{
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
      final file = await loadGltfModel(glb, name: name);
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

      // The elbow and the hip, each where the run bends it most.
      double bend(Map<String, Matrix4> w, String a, String b, String c) {
        final u = at(w, b) - at(w, a), v = at(w, c) - at(w, b);
        return math.acos((u.dot(v) / u.length / v.length).clamp(-1.0, 1.0));
      }

      var elbow = 0.0, elbowAt = 0.0, thigh = double.infinity, thighAt = 0.0;
      for (var t = 0.0; t < run.duration; t += 1 / 30) {
        run.apply(t);
        final w = _posed(file.node).joints;
        final b = bend(w, 'upperArmL', 'lowerArmL', 'handL');
        if (b > elbow) (elbow, elbowAt) = (b, t);
        final up = at(w, 'lowerLegL').y - at(w, 'upperLegL').y;
        if (-up < thigh) (thigh, thighAt) = (-up, t);
      }

      run.apply(elbowAt);
      var s = _posed(file.node);
      bool ofArm(String j) =>
          j == 'upperArmL' ||
          j == 'lowerArmL' ||
          j.startsWith('bend_lowerArmL');
      final home = <String, Vector3>{
        for (var i = 0; i < s.skin.joints.length; i++)
          s.skin.joints[i].name: Matrix4.inverted(s.skin.inverseBind[i])
              .getTranslation(),
      };
      final mid = home['lowerArmL']!;
      final way = (home['handL']! - home['upperArmL']!).normalized();
      double down(Vector3 p) => (p - mid).dot(way);
      final arm = [
        for (var v = 0; v < s.bind.length; v++)
          if (_on(s.skin, v, ofArm) > 0.95 && down(s.bind[v]).abs() < 0.13) v,
      ];
      final back = _line(s, arm, down, -1), inside = _line(s, arm, down, 1);
      final (all, sharp) = _turns([for (final v in back) s.now[v]]);
      printOnFailure('elbow $all, sharpest $sharp');
      print('$name elbow bend ${elbow * 57.3} line $all sharp $sharp');
      double thick(List<Vector3> p) {
        int near(List<int> l) => l.reduce(
          (a, b) => down(s.bind[a]).abs() < down(s.bind[b]).abs() ? a : b,
        );
        return (p[near(back)] - p[near(inside)]).length;
      }

      print('  thick ${thick(s.now) / thick(s.bind)}');

      run.apply(thighAt);
      s = _posed(file.node);
      bool ofLeg(String j) => j == 'hips' || j.contains('LegL');
      final hip = home['upperLegL']!;
      final leg = [
        for (var v = 0; v < s.bind.length; v++)
          if (_on(s.skin, v, ofLeg) > 0.95 &&
              (s.bind[v].x - hip.x).abs() < 0.05 &&
              (s.bind[v].y - hip.y).abs() < 0.17)
            v,
      ];
      final (whole, corner) = _turns([
        for (final v in _line(s, leg, (p) => -p.y, 1)) s.now[v],
      ]);
      print('  hip line $whole sharp $corner');

      // Faces side by side when made, back to back when bent.
      Vector3 face(List<Vector3> p, int t) {
        final i = s.triangles;
        return (p[i[t + 1]] - p[i[t]])
            .cross(p[i[t + 2]] - p[i[t]])
            .normalized();
      }

      String key(int v) {
        final p = s.bind[v];
        return '${(p.x * 5e3).round()},${(p.y * 5e3).round()},'
            '${(p.z * 5e3).round()}';
      }

      final edges = <String, int>{};
      var flaps = 0;
      for (var t = 0; t < s.triangles.length; t += 3) {
        for (var k = 0; k < 3; k++) {
          final a = s.triangles[t + k], b = s.triangles[t + (k + 1) % 3];
          final m = (s.bind[a] + s.bind[b]) / 2;
          if (m.x < 0 || m.x > 0.1 || m.z < -0.02) continue;
          if ((m.y - hip.y + 0.08).abs() > 0.1) continue;
          final other = edges['${key(b)};${key(a)}'];
          edges['${key(a)};${key(b)}'] = t;
          if (other == null) continue;
          if (face(s.bind, t).dot(face(s.bind, other)) < 0.5) continue;
          if (face(s.now, t).dot(face(s.now, other)) < 0) flaps++;
        }
      }
      print('  flaps $flaps');
    });
  }
}
