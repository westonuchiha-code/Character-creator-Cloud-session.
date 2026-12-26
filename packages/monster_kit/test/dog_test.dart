import 'package:monster_kit/monster_kit.dart';

import 'pet_checks.dart';

void main() => petChecks(
  dogType,
  const {
    'standard': 0.55,
    'slender': 0.7,
    'heavy': 0.75,
    'longLow': 0.5,
    'small': 0.3,
  },
  dogMoves,
  dogGait,
);
