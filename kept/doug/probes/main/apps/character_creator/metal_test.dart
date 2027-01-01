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
  final out = File('/tmp/claude-0/s/106461917821/scratchpad/rows/metal.txt').openSync(mode: FileMode.write);

  for (final b in ['jeans_flared','jeans_skinny','pants_leather_slim','pants_capri','overalls_denim_baggy','overalls_denim_strap_down','skirt_denim_mini','under_briefs']) {
    final ch = b == 'under_briefs' ? ColorChannel.bottomTrim : ColorChannel.bottomMetal;
    final yes = <String>[], no = <String>[];
    for (final t in partsFor(junoDesign, PartSlot.top)) {
      final d = repair(junoDesign.copyWith(bottom: b, top: t.id));
      if (d.bottom != b || d.top != t.id) continue;
      (characterLook(withScopedColors(d, ColorScope.bottom, {ch: 0xFF00FF40})) != characterLook(d) ? yes : no).add(t.id);
    }
    out.writeStringSync('$b yes ${yes.length} ${yes.take(8)} no ${no.length} ${no.take(6)}\n');
  }
}, timeout: const Timeout(Duration(minutes: 9)));
