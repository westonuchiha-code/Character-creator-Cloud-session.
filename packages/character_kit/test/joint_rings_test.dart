import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/body.dart' show buildArm, buildLeg;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// The rings a limb gets on each side of its elbow or knee (`jointRings`):
/// they are there on every body, and change nothing of how it looks
/// standing.
void main() {
  FacetMesh limb(void Function(FacetBuilder b) build) {
    final b = FacetBuilder(Tex.page.toDouble());
    build(b);
    return b.build();
  }

  test('every body has a ring just above, at and just below its elbows '
      'and knees', () {
    for (final s in [
      for (final s in facetBaseSet) FacetModel.build(s).spec,
      for (final d in facetBaseDesigns) d.toSpec(),
    ]) {
      for (final (name, rings) in [('arm', s.arm), ('leg', s.leg)]) {
        for (final at in const [1 - jointBand, 1.0, 1 + jointBand]) {
          expect(
            rings.any((r) => (r.t - at).abs() < 0.035),
            isTrue,
            reason: '${s.name} $name at $at',
          );
        }
      }
      expect(s.jointed(), same(s));
    }
  });

  test('they lie on the limb as it was: its shape and its picture stay', () {
    for (final s in facetBaseSet) {
      for (final (name, build) in [
        ('arm', (FacetSpec s) => limb((b) => buildArm(b, s, 1))),
        ('leg', (FacetSpec s) => limb((b) => buildLeg(b, s, 1))),
      ]) {
        final was = build(s).mesh, now = build(s.jointed()).mesh;
        expect(now.triangleCount, greaterThan(was.triangleCount));
        Vector3 p(Mesh m, int v) => Vector3(
          m.positions[v * 3],
          m.positions[v * 3 + 1],
          m.positions[v * 3 + 2],
        );
        // Every point it had is still there, with its place in the picture.
        for (var v = 0; v < was.vertexCount; v++) {
          var near = double.infinity;
          for (var w = 0; w < now.vertexCount; w++) {
            near = math.min(
              near,
              (p(was, v) - p(now, w)).length +
                  (was.uvs[v * 2] - now.uvs[w * 2]).abs() +
                  (was.uvs[v * 2 + 1] - now.uvs[w * 2 + 1]).abs(),
            );
          }
          expect(near, lessThan(1e-4), reason: '${s.name} $name point $v');
        }
        var worst = 0.0;
        // Every new point is on an edge it had. (A trouser leg's hem is
        // laid out over the shoe after the leg is shaped, and the new
        // rings above it keep the leg's own outline, where it had one
        // straight line from the knee to that hem: up to 3.2 mm, on the
        // widest shoes.)
        for (var w = 0; w < now.vertexCount; w++) {
          final q = p(now, w);
          var near = double.infinity;
          for (var i = 0; i < was.indices.length; i++) {
            final a = p(was, was.indices[i]);
            final b = p(was, was.indices[i % 3 == 2 ? i - 2 : i + 1]);
            final ab = b - a;
            final t = ab.length2 < 1e-12
                ? 0.0
                : ((q - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
            near = math.min(near, (q - (a + ab * t)).length);
          }
          worst = math.max(worst, near);
        }
        expect(
          worst,
          lessThan(name == 'leg' ? 3.5e-3 : 2e-4),
          reason: '${s.name} $name',
        );
      }
    }
  });
}
