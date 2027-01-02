import 'stone_slime_checks.dart';
import 'stone_slime_parts.dart';

void main() => partTests([
  for (final (i, s) in shapes.indexed)
    if (i % 4 == 1) s,
]);
