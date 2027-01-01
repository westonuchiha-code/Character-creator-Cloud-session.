import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main() {
  test('list', () {
    final by = <String, List<String>>{};
    for (final t in roomObjectTypes) {
      final (w, d) = t.footprint(0);
      (by[t.category.toString().split('.').last] ??= []).add('${t.id}(${t.label};${w}x$d)');
    }
    for (final e in by.entries) {
      // ignore: avoid_print
      print('CAT ${e.key}: ${e.value.join(', ')}');
    }
  });
}
