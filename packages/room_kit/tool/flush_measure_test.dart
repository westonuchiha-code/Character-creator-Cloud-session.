// Prints the flush-surface check's numbers for every room subject
// (test/flush_subjects.dart): wrong pixels per 10000 over 48 views, the
// worst view, and coplanar overlapping area. Writes them to
// build/flush_rooms.tsv too (FLUSH_OUT overrides).
//
//   flutter test tool/flush_measure_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../test/flush_subjects.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('measure', () async {
    final out = StringBuffer('name\tper10k\tworst\tcoplanar_cm2\n');
    final all = [...objectSubjects(), ...await roomSubjects()];
    for (final s in all) {
      final r = checkSubject(s);
      out.writeln(
        '${r.name}\t${r.per10k.toStringAsFixed(1)}\t'
        '${r.worst.toStringAsFixed(0)}\t${(r.coplanar * 1e4).toStringAsFixed(1)}',
      );
      // ignore: avoid_print
      print(r);
      s.dispose?.call();
    }
    final path = Platform.environment['FLUSH_OUT'] ?? 'build/flush_rooms.tsv';
    File(path)
      ..createSync(recursive: true)
      ..writeAsStringSync(out.toString());
  }, timeout: const Timeout(Duration(minutes: 20)));
}
