// A top's tail over the thighs: the renderer sorts triangles and has no
// depth buffer, so a thigh lifted in a dance came through a long shirt's
// hem as shards of trousers. The tail is a piece of its own, sorted a
// little ahead of the legs as a skirt is.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a long top hangs its tail as its own piece; a short one none', () {
    final long = keiDesign.copyWith(top: 'shirt_chambray_button');
    expect(long.validate(), isEmpty);
    final m = FacetModel.build(long.toSpec());
    expect(m.parts['tail'], isNotNull);
    expect(m.parts['tail']!.mesh.triangleCount, greaterThan(8));
    expect(FacetModel.build(junoDesign.toSpec()).parts['tail'], isNull);
  });

  test('the tail sorts ahead of the legs, under hair and hats', () async {
    final c = await buildFacet(
      keiDesign.copyWith(top: 'shirt_chambray_button').toSpec(),
    );
    double bias(String part) =>
        c.root.children.firstWhere((n) => n.name == 'skin:$part').depthBias;
    expect(bias('tail'), greaterThan(bias('body')));
    expect(bias('tail'), lessThan(bias('hair')));
    c.dispose();
  });

  test(
    'a lifted thigh swings the tail\'s front flap up, as one piece',
    () async {
      final spec = keiDesign.copyWith(top: 'shirt_chambray_button').toSpec();
      final m = FacetModel.build(spec);
      final hinge = m.tailHinge!;
      expect(hinge.points, isNotEmpty);
      expect(hinge.thighR, greaterThan(0.03));
      final c = await buildFacet(spec);
      final tail = c.root.children.firstWhere((n) => n.name == 'skin:tail');
      final bind = m.parts['tail']!.mesh.positions;
      // The flap's corners: every point following the hinge.
      final flap = [
        for (var i = 0; i * 4 < m.parts['tail']!.joints.length; i++)
          if (m.parts['tail']!.joints[i * 4] == FJ.tailHinge) i,
      ];
      expect(flap, isNotEmpty);
      double lowest(Float32List p) =>
          flap.map((i) => p[i * 3 + 1]).reduce((a, b) => a < b ? a : b);
      List<double> span(Float32List p) {
        var lo = double.infinity, hi = -double.infinity;
        for (final i in flap) {
          for (final j in flap) {
            final d = Vector3(
              p[i * 3] - p[j * 3],
              p[i * 3 + 1] - p[j * 3 + 1],
              p[i * 3 + 2] - p[j * 3 + 2],
            ).length;
            lo = d < lo && i != j ? d : lo;
            hi = d > hi ? d : hi;
          }
        }
        return [lo, hi];
      }

      // Standing: as built.
      c.restPose();
      updateSkins(c.root);
      final at0 = tail.mesh!.positions;
      expect(lowest(at0), closeTo(lowest(bind), 1e-6));
      // The left knee up: the flap's hem rises well clear of where it hung,
      // and the flap keeps its shape (no corner nearer or farther from
      // another than built).
      c.joints['upperLegL']!.rotation = Quaternion.axisAngle(
        Vector3(1, 0, 0),
        -1.3,
      );
      updateSkins(c.root);
      final up = tail.mesh!.positions;
      expect(lowest(up), greaterThan(lowest(bind) + 0.03));
      final s0 = span(bind), s1 = span(up);
      expect(s1[0], closeTo(s0[0], 1e-5));
      expect(s1[1], closeTo(s0[1], 1e-5));
      c.dispose();
    },
  );
}
