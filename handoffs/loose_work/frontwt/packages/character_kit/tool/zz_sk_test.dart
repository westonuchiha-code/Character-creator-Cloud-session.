import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
void main() { test('d', () {
  for (final p in FacetParts.lowIn(PartSlot.bottom)) { if ((p.cut as dynamic) is! LowBottomCut) continue;
    final d = RealisticDesign(sex: RealisticSex.female, outfit: ROutfit.of(RealisticSex.female), clothes: {'top': 'none', 'bottom': p.id});
    final b = RealisticBody.build(d); final sk = b.skirt; if (sk == null) continue; final low = b.ps2!;
    final tr = low.sheets.firstWhere((s) => s.name == 'trunk'); final at = low.place(b.spec).$1; final hp = d.spec.hipsY;
    final m = sk.mesh; var top = -9.0, lo = 9.0; for (var i = 1; i < m.pos.length; i += 3) { if (m.pos[i] > top) top = m.pos[i].toDouble(); if (m.pos[i] < lo) lo = m.pos[i].toDouble(); }
    print('T ${p.id} tris ${b.triangles} skirt ${m.triangles} top ${((top-hp)*1000).round()} hem ${((lo-hp)*1000).round()} rows ${[for (var r = 0; r < tr.rows; r++) ((at[tr.at(r, 0)].$2-hp)*1000).round()].where((y)=>y<90)}');
  } }, timeout: const Timeout(Duration(minutes: 9))); }
