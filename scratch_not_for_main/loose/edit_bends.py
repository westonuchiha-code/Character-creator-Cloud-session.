p='test/realistic_bends_test.dart'; s=open(p).read()
# hip measure
i=s.index("      bool ofLeg("); j=s.index("      // Faces side by side when made")
s=s[:i]+"""      final hip = home['upperLegL']!;
      // How much of the thigh's turn each ring of the skin takes, from the
      // belly down: the most from one ring to the next, in front of the
      // hip and inside the thigh.
      double turned(int v) {
        final per = s.skin.weights.length ~/ s.bind.length;
        var sum = 0.0;
        for (var k = v * per; k < v * per + per; k++) {
          final j = s.skin.joints[s.skin.jointIndices[k]].name;
          final part = j.startsWith('bend_upperLegL_')
              ? int.parse(j.split('_').last) / 100
              : (j.contains('LegL') ? 1.0 : 0.0);
          sum += part * s.skin.weights[k];
        }
        return sum;
      }

      double steepest(bool Function(Vector3) where) {
        final rings = <int, List<double>>{};
        for (var v = 0; v < s.bind.length; v++) {
          final p = s.bind[v];
          if ((p.y - hip.y).abs() > 0.2 || !where(p)) continue;
          (rings[(p.y / 0.012).round()] ??= []).add(turned(v));
        }
        final down = [
          for (final r in rings.keys.toList()..sort())
            rings[r]!.reduce((a, b) => a + b) / rings[r]!.length,
        ];
        var most = 0.0;
        for (var i = 0; i + 1 < down.length; i++) {
          most = math.max(most, (down[i + 1] - down[i]).abs());
        }
        return most;
      }

      final front = steepest((p) => p.x > 0.04 && p.x < 0.13 && p.z > 0.02);
      final inside = steepest((p) => p.x > -0.001 && p.x < 0.045 && p.z > -0.02);
      print('MEASURE $name front $front inside $inside');

"""+s[j:]
s=s.replace("print('  flaps $flaps');","print('MEASURE $name flaps $flaps');")
# unused helpers
def cutfn(a,b):
    global s; i=s.index(a); j=s.index(b,i); s=s[:i]+s[j:]
cutfn("double _on(Skin s","void main() {")
# hands
s=s.replace("""      // The hip, where the run bends it most.
""","""      expect(handIn, lessThan(-0.005), reason: 'a hand in the thigh');

      // The hip, where the run bends it most.
""")
s=s.replace("""      // The hip, where the run bends it most.
      var""","""      if (name == _heavy) return;
      // The hip, where the run bends it most.
      var""")
s=s.replace("""      expect(handIn,""","""      var handIn = double.negativeInfinity;
      for (var t = 0.0; t < idle.duration; t += 0.5) {
        idle.apply(t);
        handIn = math.max(handIn, _handIn(file.node));
      }
      expect(handIn,""")
s=s.replace("final file = await loadGltfModel(glb, name: name);","final file = await loadGltfModel(\n        withHands(glb, handsAt(glb, 'idle', 0)),\n        name: name,\n      );")
s=s.replace("import 'package:flutter_test/flutter_test.dart';\n","import 'package:flutter_test/flutter_test.dart';\n\nimport '../tool/hands_shown.dart';\n",1)
s=s.replace("""  final people = <String, RealisticDesign>{""","""  final people = <String, RealisticDesign>{
    _heavy: RealisticDesign.dressed(sex: RealisticSex.female).copyWith(
      tweaks: BodyTweaks.fromJson(const {
        'hips': 0.6,
        'thighs': 0.7,
        'belly': 1.0,
        'waist': 0.9,
        'armWidth': 0.8,
      }),
    ),""")
s=s.replace("import 'package:character_kit/realistic.dart';","import 'package:character_kit/facet.dart';\nimport 'package:character_kit/realistic.dart';")
s=s.replace("void main() {","""/// How far (metres) a hand's own skin is inside the hips' and thighs', as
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
    final hand = worlds.keys.firstWhere((n) => n.name == name);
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

const _heavy = 'Woman, heavy';

void main() {""",1)
open(p,'w').write(s)