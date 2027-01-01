import 'dart:io';
import 'package:character_creator/src/catalog.dart';
import 'package:character_creator/src/controller.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../test/character_rows.dart';
void main() => test('x', () {
  TestWidgetsFlutterBinding.ensureInitialized();
  final out = File('/tmp/claude-0/s/106461917821/scratchpad/rows/parts.txt').openSync(mode: FileMode.write);
  final c = CreatorController(); final ctx = TabCtx(c, FacetLook.values.first);
  final pages = {PartSlot.hair: ('hair','Colour'), PartSlot.top: ('clothes','Top'), PartSlot.bottom: ('clothes','Bottoms'), PartSlot.shoes: ('clothes','Shoes')};
  for (final MapEntry(key: slot, value: (cat, sub)) in pages.entries) {
    final page = categories.firstWhere((x) => x.id == cat).subs.firstWhere((x) => x.label == sub);
    for (final p in partsFor(junoDesign, slot)) {
      final j = junoDesign;
      final d = repair(switch (slot) { PartSlot.hair => j.copyWith(hair: p.id), PartSlot.top => j.copyWith(top: p.id), PartSlot.bottom => j.copyWith(bottom: p.id), _ => j.copyWith(shoes: p.id) });
      c.load(d); final was = characterLook(d);
      for (final r in page.rows(ctx)) {
        if (r is! ColourRow) continue;
        var ok = false;
        for (final col in r.cells.where((x) => x != null && x != r.value && x != r.noneShows).take(3)) {
          r.onPick(col); ok = characterLook(c.design) != was; c.load(d); if (ok) break;
        }
        if (!ok) out.writeStringSync('$slot ${p.id}: ${r.label} (${r.id})\n');
      }
    }
    out.writeStringSync('done $slot\n');
  }
}, timeout: const Timeout(Duration(minutes: 9)));
