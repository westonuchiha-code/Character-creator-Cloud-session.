// The non-anime figures' ear defenders, read back from the exported file:
// a cup over each ear outside the head and any hair, the arch over the top.
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// How far out [m] goes at height [y] and depth [z], to the side [way]
/// (null: it is not there); [up]: how high it goes instead, at [y] across.
double? _side(Mesh m, double way, double y, double z, {bool up = false}) {
  final p = m.positions, t = m.indices;
  double? most;
  for (var i = 0; i < t.length; i += 3) {
    final [a, b, c] = [
      for (var k = 0; k < 3; k++)
        (
          p[t[i + k] * 3 + (up ? 1 : 0)] * way,
          p[t[i + k] * 3 + (up ? 0 : 1)],
          p[t[i + k] * 3 + 2],
        ),
    ];
    final d = (b.$2 - c.$2) * (a.$3 - c.$3) + (c.$3 - b.$3) * (a.$2 - c.$2);
    if (d.abs() < 1e-12) continue;
    final u = ((b.$2 - c.$2) * (z - c.$3) + (c.$3 - b.$3) * (y - c.$2)) / d;
    final v = ((c.$2 - a.$2) * (z - c.$3) + (a.$3 - c.$3) * (y - c.$2)) / d;
    if (u < 0 || v < 0 || u + v > 1) continue;
    final x = a.$1 * u + b.$1 * v + c.$1 * (1 - u - v);
    if (x > 0 && (most == null || x > most)) most = x;
  }
  return most;
}

/// The mesh under the node(s) called [name].
Mesh? _mesh(Node root, String name) {
  Mesh? out;
  root.visit(Matrix4.identity(), (n, _) {
    if (n.name == name) out ??= n.mesh;
  });
  return out;
}

void main() {
  for (final sex in RealisticSex.values) {
    test('${sex.label}: a cup over each ear, with any hair', () async {
      final hairs = [
        for (final p in lowParts)
          if (p.slot == PartSlot.hair) p.id,
      ];
      expect(hairs, isNotEmpty);
      for (final hair in hairs) {
        final d = RealisticDesign(
          sex: sex,
          outfit: ROutfit.of(sex),
          clothes: {'hair': hair, 'head': 'low_hat_ear_defenders'},
        );
        final f = RealisticBody.build(d).ps2!.f;
        final root = (await loadGltfModel(
          exportRealisticBody(d, faces: false, picture: 128).glb,
        )).node;
        final hat = _mesh(root, 'hat')!;
        final y = f.chinY + 0.485 * f.headH, z = f.headZ - 0.075 * f.headH;
        for (final way in [1.0, -1.0]) {
          final cup = _side(hat, way, y, z);
          expect(cup, isNotNull, reason: '$hair $way');
          for (final under in ['body', 'hair']) {
            final m = _mesh(root, under);
            final x = m == null ? null : _side(m, way, y, z);
            if (x == null) continue;
            expect(cup! - x, greaterThan(0.015), reason: '$hair $under $way');
          }
        }
        // (The arch, over the middle of the head: above all under it.)
        final arch = _side(hat, 1, 0.003, z, up: true);
        expect(arch, isNotNull, reason: hair);
        for (final under in ['body', 'hair']) {
          final m = _mesh(root, under);
          final x = m == null ? null : _side(m, 1, 0.003, z, up: true);
          if (x == null) continue;
          expect(arch, greaterThan(x), reason: '$hair $under arch');
        }
      }
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
