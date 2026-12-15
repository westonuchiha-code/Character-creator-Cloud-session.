// Size data in a held prop's .glb (EXPORTS.md, "Size"): `size` and
// `bounds` as every creator writes them, the prop's real reach in the
// file, for every prop on every body.
import 'package:character_creator/src/held_props.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every prop on every body states its real size', () {
    final rows = <String>[];
    for (final d in [junoDesign, keiDesign, boDesign]) {
      for (final p in heldProps) {
        final info = exportPropGlbInfo(p, d.toSpec(), character: d.body);
        final extras = info.json['extras'] as Map;
        final real = glbMeshBox(info.bytes);
        final why = '${p.id} on ${d.body}';
        final (lo, hi) = readExportBounds(extras['bounds'])!;
        final size = (extras['size'] as List).cast<num>();
        for (var a = 0; a < 3; a++) {
          expect(lo[a], closeTo(real.min[a], 1e-3), reason: '$why min $a');
          expect(hi[a], closeTo(real.max[a], 1e-3), reason: '$why max $a');
          expect(size[a], closeTo(hi[a] - lo[a], 2e-4), reason: why);
        }
        final g = extras['gearScale'] as num;
        rows.add(
          '$why: ${exportSizeText(real)} in the file, '
          'gearScale ${g.toStringAsFixed(3)}',
        );
      }
    }
    // ignore: avoid_print
    print(rows.join('\n'));
  });
}
