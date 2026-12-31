// Writes lib/src/moves/gear_can.g.dart: the moves whose gear the stage puts
// away though it could stay in the hands (test/gear_can_common.dart says
// how it is measured). Again whenever moves change:
//
//   cd apps/character_creator && flutter test tool/gear_can_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../test/gear_can_common.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('which clips can keep the gear', () async {
    final b = StringBuffer(
      '// Written by tool/gear_can_test.dart: do not edit by hand.\n'
      'import \'gear_moves.dart\' show Loadout;\n\n'
      '/// The moves an ordinary weapon of the loadout stays clear in, though\n'
      '/// the stage puts it away for them.\n'
      'const gearClear = <Loadout, Set<String>>{\n',
    );
    final report = StringBuffer();
    for (final l in gearCanLoadouts) {
      final ids = gearCanAsked(l);
      final worst = <String, (String, double, double)>{};
      for (final who in gearCanBodies) {
        (await gearCanMeasure(who, l, ids)).forEach((id, hit) {
          if (hit.$2 > (worst[id]?.$2 ?? 0)) {
            worst[id] = ('$who: ${hit.$1}', hit.$2, hit.$3);
          }
        });
      }
      b.writeln('  Loadout.${l.name}: {');
      for (final id in ids) {
        final w = worst[id];
        final ok = (w?.$2 ?? 0) <= gearCanSlack;
        if (ok) b.writeln("    '$id',");
        report.writeln(
          '${l.name} $id ${ok ? 'can' : 'NO'} ${w?.$1} '
          '${((w?.$2 ?? 0) * 100).toStringAsFixed(1)} cm '
          'at ${w?.$3.toStringAsFixed(2)}',
        );
      }
      b.writeln('  },');
    }
    b.writeln('};');
    File('lib/src/moves/gear_can.g.dart').writeAsStringSync('$b');
    const out = String.fromEnvironment('REPORT');
    if (out.isNotEmpty) File(out).writeAsStringSync('$report');
  }, timeout: const Timeout(Duration(minutes: 40)));
}
