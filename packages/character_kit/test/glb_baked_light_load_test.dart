// A character .glb's baked light (COLOR_0) survives loading with
// engine3d's glTF loader: Clip Studio and every engine3d app that reads
// an export draw it shaded as the Creator does, not flat.
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('baked light and pixel filtering read back from a character .glb', () async {
    final model = FacetModel.build(junoDesign.toSpec(), FacetLook.ps1);
    final glb = exportFacetGlb(model, faces: false);
    final loaded = await loadGltfModel(glb, name: 'Juno');
    for (final part in ['body', 'hair']) {
      final want = model.parts[part]!.mesh.colors!;
      Mesh? got;
      loaded.node.visit(Matrix4.identity(), (n, _) {
        if (n.name != 'mesh_$part') return;
        for (final c in n.children) {
          got ??= c.mesh;
        }
      });
      expect(got, isNotNull, reason: part);
      // (A PS1-look page is pixel art: its sampler says nearest.)
      Node? holder;
      loaded.node.visit(Matrix4.identity(), (n, _) {
        if (identical(n.mesh, got)) holder = n;
      });
      expect(holder!.material!.crisp, isTrue, reason: '$part: nearest');
      final cols = got!.colors;
      expect(cols, isNotNull, reason: '$part: COLOR_0 read');
      expect(cols!.length, want.length, reason: part);
      var worst = 0, sum = 0;
      var dark = 0;
      for (var i = 0; i < want.length; i++) {
        for (final s in [16, 8, 0]) {
          final a = (want[i] >> s) & 0xFF, b = (cols[i] >> s) & 0xFF;
          final d = (a - b).abs();
          sum += d;
          if (d > worst) worst = d;
          if (a < 200) dark++;
        }
      }
      // (The file keeps 8-bit linear light: the darkest shades round to
      // a few sRGB steps.)
      expect(worst, lessThan(14), reason: '$part worst $worst');
      expect(sum / (want.length * 3), lessThan(2.5), reason: part);
      // (Shaded: not all white.)
      expect(dark, greaterThan(0), reason: part);
    }
  });
}
