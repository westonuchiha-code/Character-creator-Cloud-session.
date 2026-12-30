// Writes only the screens' pieces (see export_ui.dart) into
// assets/exports/ui: run it after changing lib/src/exports/ui_look.dart.
// (tool/export_assets_test.dart writes them too, with everything else.)
//
//   flutter test tool/export_ui_test.dart [--dart-define=OUT=<folder>]
import 'package:flutter_test/flutter_test.dart';

import 'export_ui.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'assets/exports');
  test('export the interface pieces', () {
    // ignore: avoid_print
    expect(exportUi(out, log: print), greaterThan(0));
    expect(uiExported(out), isTrue);
  });
}
