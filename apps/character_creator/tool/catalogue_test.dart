// Writes CATALOGUE.md and catalogue/: everything the creators can make.
//
//   cd apps/character_creator && flutter test tool/catalogue_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'catalogue/catalogue.dart';
import 'catalogue/sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('write the catalogue', () {
    final sheets = <Sheet>[];
    Directory('catalogue').createSync();
    for (final make in catalogueSheets.values) {
      final watch = Stopwatch()..start();
      final s = make();
      sheets.add(s);
      File('catalogue/${s.file}').writeAsStringSync(s.text);
      // ignore: avoid_print
      print(
        '${s.file}: ${s.things} things, ${s.text.length ~/ 1024} KB, '
        '${watch.elapsedMilliseconds} ms',
      );
    }
    File('CATALOGUE.md').writeAsStringSync(catalogueIndex(sheets));
  }, timeout: const Timeout(Duration(minutes: 9)));
}
