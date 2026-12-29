// CATALOGUE.md and catalogue/ say what the creators really have: the list
// is built again and compared. Out of date? Write it again:
//
//   cd apps/character_creator && flutter test tool/catalogue_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../tool/catalogue/catalogue.dart';
import '../tool/catalogue/sheet.dart';

String _read(String path) => File(path).existsSync()
    ? File(path).readAsStringSync().replaceAll('\r\n', '\n')
    : '';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('known things are in it', () {
    final items = _read('catalogue/items.md');
    expect(items, contains('Gold Coin'));
    expect(items, contains('`parts.coinShape`'));
    expect(_read('catalogue/characters.md'), contains('`hat_wizard`'));
    final rooms = _read('catalogue/rooms.md');
    for (final o in {for (final o in roomObjects) o.group: o}.values) {
      expect(rooms, contains('`${o.id}`'), reason: '${o.group}: $rewrite');
    }
  });

  test('its table names parts of EXPORTS.md and functions that are there', () {
    final heads = {
      for (final l in _read('EXPORTS.md').split('\n'))
        if (l.startsWith('#')) l.replaceFirst(RegExp('^#+ '), ''),
    };
    for (final m in makerTable) {
      for (final s in m.sections) {
        expect(heads, contains(s), reason: 'no such part of EXPORTS.md');
      }
      for (final (name, file) in m.writers) {
        expect(_read(file), contains('$name('), reason: file);
      }
      if (m.list.isNotEmpty) expect(catalogueSheets, contains(m.list));
    }
  });

  test('it is up to date', () {
    final old = <String>[];
    final sheets = <Sheet>[];
    for (final make in catalogueSheets.values) {
      final s = make();
      sheets.add(s);
      final now = s.text.split('\n').toSet();
      final was = _read('catalogue/${s.file}');
      if (was == s.text) continue;
      final lines = was.split('\n').toSet();
      old.add(
        'catalogue/${s.file}\n'
        '${now.difference(lines).take(3).map((l) => '  new: $l\n').join()}'
        '${lines.difference(now).take(3).map((l) => '  gone: $l\n').join()}',
      );
    }
    if (_read('CATALOGUE.md') != catalogueIndex(sheets)) {
      old.add('CATALOGUE.md');
    }
    expect(
      old,
      isEmpty,
      reason: 'The catalogue is out of date. Write it again: $rewrite',
    );
  }, timeout: const Timeout(Duration(minutes: 9)));
}
