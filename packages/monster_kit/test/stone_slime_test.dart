// A slime made out of stones: every stone whole, and none of them through
// another, into the ground or into an eye, in every move, on every shape, at
// its smallest and its biggest.
import 'package:flutter_test/flutter_test.dart';

import 'stone_slime_checks.dart';

void main() {
  for (final shape in shapes) {
    if (onlyShape.isNotEmpty && onlyShape != shape) continue;
    for (final (end, mouth, eyes) in const [
      (null, 'fanged', 'angry'),
      (0.0, 'none', 'none'),
      (1.0, 'maw', 'many'),
    ]) {
      final name = '$shape, ${end ?? 'as made'}, $mouth';
      test('no stone through another: $name', () {
        final d = stoneSlime(shape, end, {'mouth': mouth, 'eyes': eyes});
        expect(stonesIn(d, name), isEmpty);
      });
    }
  }
}
