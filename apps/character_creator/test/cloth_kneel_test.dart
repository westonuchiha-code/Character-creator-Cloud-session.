// Kneeling and bowing, the back of a skirt (or a coat, or tassets) lies
// over the seat and falls short of the shoes, never out over them, and a
// coat covers the seat of the trousers under it. Every skirt on every
// regular body, and read back from the .glb a game gets. What is not right
// today is listed ([_known]) and may not get worse.
//
//   flutter test test/cloth_kneel_test.dart
//     --dart-define=REPORT=true: prints today's readings as that list
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases, onExtremeBody;

const _report = bool.fromEnvironment('REPORT');

final _wear = <String, CharacterDesign Function(CharacterDesign)>{
  for (final id in [
    'skirt_pleated_mini',
    'skirt_plaid_mini',
    'skirt_denim_mini',
    'skirt_skater_floral',
    'skirt_long_flowy',
    'armour_tassets',
  ])
    id: (d) => d.copyWith(bottom: id),
  'coat_long': (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  'coat_long, open': (d) => d.copyWith(outer: 'coat_long', outerOpen: true),
};

/// The moves that kneel, and when (a share of the move).
const _moves = [
  ('kneel', 0.6),
  ('kneel', 0.9),
  ('seizaBow', 0.5),
  ('dogeza', 0.5),
  ('sadKneel', 0.7),
  ('emoGrief', 0.5),
  ('emoLoneliness', 0.5),
];

/// What is left as it is (MANUAL.md says so): on these bodies these
/// garments' hems come down on the shoes, or the seat shows by a hand's
/// breadth.
const _left = {
  'Mini frame': ['skirt_skater_floral', 'coat_long'],
};

/// Today's readings (2026-12-28), the worst of each: how far (mm) the hem is
/// out over the shoes, and in how many places the seat shows.
const _known = <String, int>{
  'Large frame, armour_tassets, emoGrief at 0.5, shoe': 1,
  'Large frame, armour_tassets, sadKneel at 0.7, shoe': 21,
  'Large frame, big, armour_tassets, sadKneel at 0.7, shoe': 20,
  'Large frame, big, coat_long, dogeza at 0.5, seat': 5,
  'Large frame, big, coat_long, emoGrief at 0.5, seat': 5,
  'Large frame, big, coat_long, emoLoneliness at 0.5, seat': 5,
  'Large frame, big, coat_long, kneel at 0.6, seat': 5,
  'Large frame, big, coat_long, kneel at 0.9, seat': 5,
  'Large frame, big, coat_long, open, dogeza at 0.5, seat': 5,
  'Large frame, big, coat_long, open, emoGrief at 0.5, seat': 5,
  'Large frame, big, coat_long, open, emoLoneliness at 0.5, seat': 5,
  'Large frame, big, coat_long, open, kneel at 0.6, seat': 5,
  'Large frame, big, coat_long, open, kneel at 0.9, seat': 5,
  'Large frame, big, coat_long, open, sadKneel at 0.7, seat': 5,
  'Large frame, big, coat_long, open, seizaBow at 0.5, seat': 5,
  'Large frame, big, coat_long, sadKneel at 0.7, seat': 5,
  'Large frame, big, coat_long, seizaBow at 0.5, seat': 5,
  'Large frame, big, skirt_denim_mini, sadKneel at 0.7, shoe': 23,
  'Large frame, big, skirt_long_flowy, sadKneel at 0.7, shoe': 14,
  'Large frame, big, skirt_plaid_mini, sadKneel at 0.7, shoe': 20,
  'Large frame, big, skirt_pleated_mini, sadKneel at 0.7, shoe': 20,
  'Large frame, big, skirt_skater_floral, sadKneel at 0.7, shoe': 23,
  'Large frame, coat_long, dogeza at 0.5, seat': 5,
  'Large frame, coat_long, emoGrief at 0.5, seat': 5,
  'Large frame, coat_long, emoLoneliness at 0.5, seat': 5,
  'Large frame, coat_long, kneel at 0.6, seat': 5,
  'Large frame, coat_long, kneel at 0.9, seat': 5,
  'Large frame, coat_long, open, dogeza at 0.5, seat': 5,
  'Large frame, coat_long, open, emoGrief at 0.5, seat': 5,
  'Large frame, coat_long, open, emoLoneliness at 0.5, seat': 5,
  'Large frame, coat_long, open, kneel at 0.6, seat': 5,
  'Large frame, coat_long, open, kneel at 0.9, seat': 5,
  'Large frame, coat_long, open, sadKneel at 0.7, seat': 5,
  'Large frame, coat_long, open, seizaBow at 0.5, seat': 5,
  'Large frame, coat_long, sadKneel at 0.7, seat': 5,
  'Large frame, coat_long, seizaBow at 0.5, seat': 5,
  'Large frame, skirt_denim_mini, sadKneel at 0.7, shoe': 19,
  'Large frame, skirt_long_flowy, sadKneel at 0.7, shoe': 16,
  'Large frame, skirt_plaid_mini, sadKneel at 0.7, shoe': 15,
  'Large frame, skirt_pleated_mini, sadKneel at 0.7, shoe': 15,
  'Large frame, skirt_skater_floral, sadKneel at 0.7, shoe': 19,
  'Large frame, small, armour_tassets, emoGrief at 0.5, shoe': 3,
  'Large frame, small, armour_tassets, sadKneel at 0.7, shoe': 19,
  'Large frame, small, coat_long, dogeza at 0.5, seat': 5,
  'Large frame, small, coat_long, emoGrief at 0.5, seat': 5,
  'Large frame, small, coat_long, emoLoneliness at 0.5, seat': 5,
  'Large frame, small, coat_long, kneel at 0.6, seat': 5,
  'Large frame, small, coat_long, kneel at 0.9, seat': 5,
  'Large frame, small, coat_long, open, dogeza at 0.5, seat': 5,
  'Large frame, small, coat_long, open, emoGrief at 0.5, seat': 5,
  'Large frame, small, coat_long, open, emoLoneliness at 0.5, seat': 5,
  'Large frame, small, coat_long, open, kneel at 0.6, seat': 5,
  'Large frame, small, coat_long, open, kneel at 0.9, seat': 5,
  'Large frame, small, coat_long, open, sadKneel at 0.7, seat': 5,
  'Large frame, small, coat_long, open, seizaBow at 0.5, seat': 5,
  'Large frame, small, coat_long, sadKneel at 0.7, seat': 5,
  'Large frame, small, coat_long, seizaBow at 0.5, seat': 5,
  'Large frame, small, skirt_denim_mini, sadKneel at 0.7, shoe': 16,
  'Large frame, small, skirt_long_flowy, sadKneel at 0.7, shoe': 14,
  'Large frame, small, skirt_plaid_mini, sadKneel at 0.7, shoe': 12,
  'Large frame, small, skirt_pleated_mini, sadKneel at 0.7, shoe': 12,
  'Large frame, small, skirt_skater_floral, sadKneel at 0.7, shoe': 15,
  'Mini frame, armour_tassets, dogeza at 0.5, shoe': 15,
  'Mini frame, armour_tassets, emoGrief at 0.5, shoe': 63,
  'Mini frame, armour_tassets, emoLoneliness at 0.5, shoe': 40,
  'Mini frame, armour_tassets, kneel at 0.9, shoe': 54,
  'Mini frame, armour_tassets, sadKneel at 0.7, shoe': 62,
  'Mini frame, armour_tassets, seizaBow at 0.5, shoe': 58,
  'Mini frame, big, armour_tassets, dogeza at 0.5, shoe': 21,
  'Mini frame, big, armour_tassets, emoGrief at 0.5, shoe': 71,
  'Mini frame, big, armour_tassets, emoLoneliness at 0.5, shoe': 46,
  'Mini frame, big, armour_tassets, kneel at 0.9, shoe': 61,
  'Mini frame, big, armour_tassets, sadKneel at 0.7, shoe': 69,
  'Mini frame, big, armour_tassets, seizaBow at 0.5, shoe': 68,
  'Mini frame, big, coat_long, dogeza at 0.5, seat': 5,
  'Mini frame, big, coat_long, emoGrief at 0.5, seat': 5,
  'Mini frame, big, coat_long, emoLoneliness at 0.5, seat': 5,
  'Mini frame, big, coat_long, kneel at 0.6, seat': 5,
  'Mini frame, big, coat_long, kneel at 0.9, seat': 5,
  'Mini frame, big, coat_long, open, dogeza at 0.5, seat': 5,
  'Mini frame, big, coat_long, open, emoGrief at 0.5, seat': 5,
  'Mini frame, big, coat_long, open, emoLoneliness at 0.5, seat': 5,
  'Mini frame, big, coat_long, open, kneel at 0.6, seat': 5,
  'Mini frame, big, coat_long, open, kneel at 0.9, seat': 5,
  'Mini frame, big, coat_long, open, sadKneel at 0.7, seat': 5,
  'Mini frame, big, coat_long, open, seizaBow at 0.5, seat': 5,
  'Mini frame, big, coat_long, sadKneel at 0.7, seat': 5,
  'Mini frame, big, coat_long, seizaBow at 0.5, seat': 5,
  'Mini frame, big, skirt_denim_mini, dogeza at 0.5, shoe': 36,
  'Mini frame, big, skirt_denim_mini, emoGrief at 0.5, shoe': 77,
  'Mini frame, big, skirt_denim_mini, emoLoneliness at 0.5, shoe': 62,
  'Mini frame, big, skirt_denim_mini, kneel at 0.9, shoe': 74,
  'Mini frame, big, skirt_denim_mini, sadKneel at 0.7, shoe': 80,
  'Mini frame, big, skirt_denim_mini, seizaBow at 0.5, shoe': 75,
  'Mini frame, big, skirt_long_flowy, dogeza at 0.5, shoe': 28,
  'Mini frame, big, skirt_long_flowy, emoGrief at 0.5, shoe': 62,
  'Mini frame, big, skirt_long_flowy, emoLoneliness at 0.5, shoe': 49,
  'Mini frame, big, skirt_long_flowy, kneel at 0.9, shoe': 63,
  'Mini frame, big, skirt_long_flowy, sadKneel at 0.7, shoe': 69,
  'Mini frame, big, skirt_long_flowy, seizaBow at 0.5, shoe': 53,
  'Mini frame, big, skirt_plaid_mini, dogeza at 0.5, shoe': 38,
  'Mini frame, big, skirt_plaid_mini, emoGrief at 0.5, shoe': 78,
  'Mini frame, big, skirt_plaid_mini, emoLoneliness at 0.5, shoe': 64,
  'Mini frame, big, skirt_plaid_mini, kneel at 0.9, shoe': 76,
  'Mini frame, big, skirt_plaid_mini, sadKneel at 0.7, shoe': 80,
  'Mini frame, big, skirt_plaid_mini, seizaBow at 0.5, shoe': 77,
  'Mini frame, big, skirt_pleated_mini, dogeza at 0.5, shoe': 38,
  'Mini frame, big, skirt_pleated_mini, emoGrief at 0.5, shoe': 78,
  'Mini frame, big, skirt_pleated_mini, emoLoneliness at 0.5, shoe': 64,
  'Mini frame, big, skirt_pleated_mini, kneel at 0.9, shoe': 76,
  'Mini frame, big, skirt_pleated_mini, sadKneel at 0.7, shoe': 80,
  'Mini frame, big, skirt_pleated_mini, seizaBow at 0.5, shoe': 77,
  'Mini frame, big, skirt_skater_floral, dogeza at 0.5, shoe': 36,
  'Mini frame, big, skirt_skater_floral, emoGrief at 0.5, shoe': 73,
  'Mini frame, big, skirt_skater_floral, emoLoneliness at 0.5, shoe': 62,
  'Mini frame, big, skirt_skater_floral, kneel at 0.9, shoe': 70,
  'Mini frame, big, skirt_skater_floral, sadKneel at 0.7, shoe': 76,
  'Mini frame, big, skirt_skater_floral, seizaBow at 0.5, shoe': 71,
  'Mini frame, skirt_denim_mini, dogeza at 0.5, shoe': 27,
  'Mini frame, skirt_denim_mini, emoGrief at 0.5, shoe': 75,
  'Mini frame, skirt_denim_mini, emoLoneliness at 0.5, shoe': 53,
  'Mini frame, skirt_denim_mini, kneel at 0.9, shoe': 67,
  'Mini frame, skirt_denim_mini, sadKneel at 0.7, shoe': 73,
  'Mini frame, skirt_denim_mini, seizaBow at 0.5, shoe': 68,
  'Mini frame, skirt_long_flowy, dogeza at 0.5, shoe': 21,
  'Mini frame, skirt_long_flowy, emoGrief at 0.5, shoe': 57,
  'Mini frame, skirt_long_flowy, emoLoneliness at 0.5, shoe': 46,
  'Mini frame, skirt_long_flowy, kneel at 0.9, shoe': 54,
  'Mini frame, skirt_long_flowy, sadKneel at 0.7, shoe': 60,
  'Mini frame, skirt_long_flowy, seizaBow at 0.5, shoe': 48,
  'Mini frame, skirt_plaid_mini, dogeza at 0.5, shoe': 28,
  'Mini frame, skirt_plaid_mini, emoGrief at 0.5, shoe': 76,
  'Mini frame, skirt_plaid_mini, emoLoneliness at 0.5, shoe': 54,
  'Mini frame, skirt_plaid_mini, kneel at 0.9, shoe': 68,
  'Mini frame, skirt_plaid_mini, sadKneel at 0.7, shoe': 74,
  'Mini frame, skirt_plaid_mini, seizaBow at 0.5, shoe': 69,
  'Mini frame, skirt_pleated_mini, dogeza at 0.5, shoe': 28,
  'Mini frame, skirt_pleated_mini, emoGrief at 0.5, shoe': 76,
  'Mini frame, skirt_pleated_mini, emoLoneliness at 0.5, shoe': 54,
  'Mini frame, skirt_pleated_mini, kneel at 0.9, shoe': 68,
  'Mini frame, skirt_pleated_mini, sadKneel at 0.7, shoe': 74,
  'Mini frame, skirt_pleated_mini, seizaBow at 0.5, shoe': 69,
  'Mini frame, small, armour_tassets, dogeza at 0.5, shoe': 11,
  'Mini frame, small, armour_tassets, emoGrief at 0.5, shoe': 54,
  'Mini frame, small, armour_tassets, emoLoneliness at 0.5, shoe': 36,
  'Mini frame, small, armour_tassets, kneel at 0.9, shoe': 46,
  'Mini frame, small, armour_tassets, sadKneel at 0.7, shoe': 54,
  'Mini frame, small, armour_tassets, seizaBow at 0.5, shoe': 49,
  'Mini frame, small, coat_long, dogeza at 0.5, seat': 5,
  'Mini frame, small, coat_long, emoGrief at 0.5, seat': 5,
  'Mini frame, small, coat_long, emoLoneliness at 0.5, seat': 5,
  'Mini frame, small, coat_long, kneel at 0.6, seat': 5,
  'Mini frame, small, coat_long, kneel at 0.9, seat': 5,
  'Mini frame, small, coat_long, open, dogeza at 0.5, seat': 5,
  'Mini frame, small, coat_long, open, emoGrief at 0.5, seat': 5,
  'Mini frame, small, coat_long, open, emoLoneliness at 0.5, seat': 5,
  'Mini frame, small, coat_long, open, kneel at 0.6, seat': 5,
  'Mini frame, small, coat_long, open, kneel at 0.9, seat': 5,
  'Mini frame, small, coat_long, open, sadKneel at 0.7, seat': 5,
  'Mini frame, small, coat_long, open, seizaBow at 0.5, seat': 5,
  'Mini frame, small, coat_long, sadKneel at 0.7, seat': 5,
  'Mini frame, small, coat_long, seizaBow at 0.5, seat': 5,
  'Mini frame, small, skirt_denim_mini, dogeza at 0.5, shoe': 20,
  'Mini frame, small, skirt_denim_mini, emoGrief at 0.5, shoe': 64,
  'Mini frame, small, skirt_denim_mini, emoLoneliness at 0.5, shoe': 44,
  'Mini frame, small, skirt_denim_mini, kneel at 0.9, shoe': 56,
  'Mini frame, small, skirt_denim_mini, sadKneel at 0.7, shoe': 64,
  'Mini frame, small, skirt_denim_mini, seizaBow at 0.5, shoe': 58,
  'Mini frame, small, skirt_long_flowy, dogeza at 0.5, shoe': 15,
  'Mini frame, small, skirt_long_flowy, emoGrief at 0.5, shoe': 56,
  'Mini frame, small, skirt_long_flowy, emoLoneliness at 0.5, shoe': 39,
  'Mini frame, small, skirt_long_flowy, kneel at 0.9, shoe': 42,
  'Mini frame, small, skirt_long_flowy, sadKneel at 0.7, shoe': 52,
  'Mini frame, small, skirt_long_flowy, seizaBow at 0.5, shoe': 41,
  'Mini frame, small, skirt_plaid_mini, dogeza at 0.5, shoe': 21,
  'Mini frame, small, skirt_plaid_mini, emoGrief at 0.5, shoe': 65,
  'Mini frame, small, skirt_plaid_mini, emoLoneliness at 0.5, shoe': 45,
  'Mini frame, small, skirt_plaid_mini, kneel at 0.9, shoe': 57,
  'Mini frame, small, skirt_plaid_mini, sadKneel at 0.7, shoe': 65,
  'Mini frame, small, skirt_plaid_mini, seizaBow at 0.5, shoe': 60,
  'Mini frame, small, skirt_pleated_mini, dogeza at 0.5, shoe': 21,
  'Mini frame, small, skirt_pleated_mini, emoGrief at 0.5, shoe': 65,
  'Mini frame, small, skirt_pleated_mini, emoLoneliness at 0.5, shoe': 45,
  'Mini frame, small, skirt_pleated_mini, kneel at 0.9, shoe': 57,
  'Mini frame, small, skirt_pleated_mini, sadKneel at 0.7, shoe': 65,
  'Mini frame, small, skirt_pleated_mini, seizaBow at 0.5, shoe': 60,
  'Mini frame, small, skirt_skater_floral, dogeza at 0.5, shoe': 20,
  'Mini frame, small, skirt_skater_floral, emoGrief at 0.5, shoe': 64,
  'Mini frame, small, skirt_skater_floral, emoLoneliness at 0.5, shoe': 44,
  'Mini frame, small, skirt_skater_floral, kneel at 0.9, shoe': 56,
  'Mini frame, small, skirt_skater_floral, sadKneel at 0.7, shoe': 59,
  'Mini frame, small, skirt_skater_floral, seizaBow at 0.5, shoe': 56,
  'Small frame, armour_tassets, emoGrief at 0.5, shoe': 21,
  'Small frame, armour_tassets, kneel at 0.9, shoe': 20,
  'Small frame, armour_tassets, sadKneel at 0.7, shoe': 33,
  'Small frame, armour_tassets, seizaBow at 0.5, shoe': 10,
  'Small frame, big, armour_tassets, emoGrief at 0.5, shoe': 26,
  'Small frame, big, armour_tassets, kneel at 0.9, shoe': 20,
  'Small frame, big, armour_tassets, sadKneel at 0.7, shoe': 38,
  'Small frame, big, armour_tassets, seizaBow at 0.5, shoe': 14,
  'Small frame, big, coat_long, dogeza at 0.5, seat': 5,
  'Small frame, big, coat_long, emoGrief at 0.5, seat': 5,
  'Small frame, big, coat_long, emoLoneliness at 0.5, seat': 5,
  'Small frame, big, coat_long, kneel at 0.6, seat': 5,
  'Small frame, big, coat_long, kneel at 0.9, seat': 5,
  'Small frame, big, coat_long, open, dogeza at 0.5, seat': 5,
  'Small frame, big, coat_long, open, emoGrief at 0.5, seat': 5,
  'Small frame, big, coat_long, open, emoLoneliness at 0.5, seat': 5,
  'Small frame, big, coat_long, open, kneel at 0.6, seat': 5,
  'Small frame, big, coat_long, open, kneel at 0.9, seat': 5,
  'Small frame, big, coat_long, open, sadKneel at 0.7, seat': 5,
  'Small frame, big, coat_long, open, seizaBow at 0.5, seat': 5,
  'Small frame, big, coat_long, sadKneel at 0.7, seat': 5,
  'Small frame, big, coat_long, seizaBow at 0.5, seat': 5,
  'Small frame, big, skirt_denim_mini, emoGrief at 0.5, shoe': 41,
  'Small frame, big, skirt_denim_mini, kneel at 0.9, shoe': 25,
  'Small frame, big, skirt_denim_mini, sadKneel at 0.7, shoe': 36,
  'Small frame, big, skirt_denim_mini, seizaBow at 0.5, shoe': 28,
  'Small frame, big, skirt_long_flowy, emoGrief at 0.5, shoe': 39,
  'Small frame, big, skirt_long_flowy, kneel at 0.9, shoe': 22,
  'Small frame, big, skirt_long_flowy, sadKneel at 0.7, shoe': 34,
  'Small frame, big, skirt_long_flowy, seizaBow at 0.5, shoe': 25,
  'Small frame, big, skirt_plaid_mini, emoGrief at 0.5, shoe': 42,
  'Small frame, big, skirt_plaid_mini, emoLoneliness at 0.5, shoe': 1,
  'Small frame, big, skirt_plaid_mini, kneel at 0.9, shoe': 26,
  'Small frame, big, skirt_plaid_mini, sadKneel at 0.7, shoe': 39,
  'Small frame, big, skirt_plaid_mini, seizaBow at 0.5, shoe': 30,
  'Small frame, big, skirt_pleated_mini, emoGrief at 0.5, shoe': 42,
  'Small frame, big, skirt_pleated_mini, emoLoneliness at 0.5, shoe': 1,
  'Small frame, big, skirt_pleated_mini, kneel at 0.9, shoe': 26,
  'Small frame, big, skirt_pleated_mini, sadKneel at 0.7, shoe': 39,
  'Small frame, big, skirt_pleated_mini, seizaBow at 0.5, shoe': 30,
  'Small frame, big, skirt_skater_floral, emoGrief at 0.5, shoe': 41,
  'Small frame, big, skirt_skater_floral, kneel at 0.9, shoe': 25,
  'Small frame, big, skirt_skater_floral, sadKneel at 0.7, shoe': 37,
  'Small frame, big, skirt_skater_floral, seizaBow at 0.5, shoe': 28,
  'Small frame, coat_long, dogeza at 0.5, seat': 5,
  'Small frame, coat_long, emoGrief at 0.5, seat': 5,
  'Small frame, coat_long, emoLoneliness at 0.5, seat': 5,
  'Small frame, coat_long, kneel at 0.6, seat': 5,
  'Small frame, coat_long, kneel at 0.9, seat': 5,
  'Small frame, coat_long, open, dogeza at 0.5, seat': 5,
  'Small frame, coat_long, open, emoGrief at 0.5, seat': 5,
  'Small frame, coat_long, open, emoLoneliness at 0.5, seat': 5,
  'Small frame, coat_long, open, kneel at 0.6, seat': 5,
  'Small frame, coat_long, open, kneel at 0.9, seat': 5,
  'Small frame, coat_long, open, sadKneel at 0.7, seat': 5,
  'Small frame, coat_long, open, seizaBow at 0.5, seat': 5,
  'Small frame, coat_long, sadKneel at 0.7, seat': 5,
  'Small frame, coat_long, seizaBow at 0.5, seat': 5,
  'Small frame, skirt_denim_mini, emoGrief at 0.5, shoe': 33,
  'Small frame, skirt_denim_mini, kneel at 0.9, shoe': 19,
  'Small frame, skirt_denim_mini, sadKneel at 0.7, shoe': 30,
  'Small frame, skirt_denim_mini, seizaBow at 0.5, shoe': 21,
  'Small frame, skirt_long_flowy, emoGrief at 0.5, shoe': 34,
  'Small frame, skirt_long_flowy, kneel at 0.9, shoe': 19,
  'Small frame, skirt_long_flowy, sadKneel at 0.7, shoe': 31,
  'Small frame, skirt_long_flowy, seizaBow at 0.5, shoe': 21,
  'Small frame, skirt_plaid_mini, emoGrief at 0.5, shoe': 34,
  'Small frame, skirt_plaid_mini, kneel at 0.9, shoe': 21,
  'Small frame, skirt_plaid_mini, sadKneel at 0.7, shoe': 32,
  'Small frame, skirt_plaid_mini, seizaBow at 0.5, shoe': 22,
  'Small frame, skirt_pleated_mini, emoGrief at 0.5, shoe': 34,
  'Small frame, skirt_pleated_mini, kneel at 0.9, shoe': 21,
  'Small frame, skirt_pleated_mini, sadKneel at 0.7, shoe': 32,
  'Small frame, skirt_pleated_mini, seizaBow at 0.5, shoe': 22,
  'Small frame, skirt_skater_floral, emoGrief at 0.5, shoe': 33,
  'Small frame, skirt_skater_floral, kneel at 0.9, shoe': 19,
  'Small frame, skirt_skater_floral, sadKneel at 0.7, shoe': 31,
  'Small frame, skirt_skater_floral, seizaBow at 0.5, shoe': 21,
  'Small frame, small, armour_tassets, emoGrief at 0.5, shoe': 18,
  'Small frame, small, armour_tassets, kneel at 0.9, shoe': 19,
  'Small frame, small, armour_tassets, sadKneel at 0.7, shoe': 28,
  'Small frame, small, armour_tassets, seizaBow at 0.5, shoe': 7,
  'Small frame, small, coat_long, dogeza at 0.5, seat': 5,
  'Small frame, small, coat_long, emoGrief at 0.5, seat': 5,
  'Small frame, small, coat_long, emoLoneliness at 0.5, seat': 5,
  'Small frame, small, coat_long, kneel at 0.6, seat': 5,
  'Small frame, small, coat_long, kneel at 0.9, seat': 5,
  'Small frame, small, coat_long, open, dogeza at 0.5, seat': 5,
  'Small frame, small, coat_long, open, emoGrief at 0.5, seat': 5,
  'Small frame, small, coat_long, open, emoLoneliness at 0.5, seat': 5,
  'Small frame, small, coat_long, open, kneel at 0.6, seat': 5,
  'Small frame, small, coat_long, open, kneel at 0.9, seat': 5,
  'Small frame, small, coat_long, open, sadKneel at 0.7, seat': 5,
  'Small frame, small, coat_long, open, seizaBow at 0.5, seat': 5,
  'Small frame, small, coat_long, sadKneel at 0.7, seat': 5,
  'Small frame, small, coat_long, seizaBow at 0.5, seat': 5,
  'Small frame, small, skirt_denim_mini, emoGrief at 0.5, shoe': 27,
  'Small frame, small, skirt_denim_mini, kneel at 0.9, shoe': 15,
  'Small frame, small, skirt_denim_mini, sadKneel at 0.7, shoe': 26,
  'Small frame, small, skirt_denim_mini, seizaBow at 0.5, shoe': 16,
  'Small frame, small, skirt_long_flowy, emoGrief at 0.5, shoe': 30,
  'Small frame, small, skirt_long_flowy, kneel at 0.9, shoe': 17,
  'Small frame, small, skirt_long_flowy, sadKneel at 0.7, shoe': 28,
  'Small frame, small, skirt_long_flowy, seizaBow at 0.5, shoe': 18,
  'Small frame, small, skirt_plaid_mini, emoGrief at 0.5, shoe': 28,
  'Small frame, small, skirt_plaid_mini, kneel at 0.9, shoe': 17,
  'Small frame, small, skirt_plaid_mini, sadKneel at 0.7, shoe': 28,
  'Small frame, small, skirt_plaid_mini, seizaBow at 0.5, shoe': 17,
  'Small frame, small, skirt_pleated_mini, emoGrief at 0.5, shoe': 28,
  'Small frame, small, skirt_pleated_mini, kneel at 0.9, shoe': 17,
  'Small frame, small, skirt_pleated_mini, sadKneel at 0.7, shoe': 28,
  'Small frame, small, skirt_pleated_mini, seizaBow at 0.5, shoe': 17,
  'Small frame, small, skirt_skater_floral, emoGrief at 0.5, shoe': 27,
  'Small frame, small, skirt_skater_floral, kneel at 0.9, shoe': 15,
  'Small frame, small, skirt_skater_floral, sadKneel at 0.7, shoe': 26,
  'Small frame, small, skirt_skater_floral, seizaBow at 0.5, shoe': 16,
  'glb, Large frame, coat_long, dogeza at 0.5, seat': 5,
  'glb, Large frame, coat_long, kneel at 0.9, seat': 5,
  'glb, Mini frame, coat_long, dogeza at 0.5, seat': 5,
  'glb, Mini frame, coat_long, kneel at 0.9, seat': 5,
  'glb, Mini frame, skirt_long_flowy, dogeza at 0.5, shoe': 21,
  'glb, Mini frame, skirt_long_flowy, kneel at 0.9, shoe': 54,
  'glb, Small frame, coat_long, dogeza at 0.5, seat': 5,
  'glb, Small frame, coat_long, kneel at 0.9, seat': 5,
  'glb, Small frame, skirt_long_flowy, kneel at 0.9, shoe': 18,
};

/// Holds [faults] ('body, garment, move at share: fault') to [_known].
void _hold(List<String> faults) {
  final worst = <String, int>{};
  for (final f in faults) {
    final [where, what] = f.split(': ');
    final mm = RegExp(r' is (-?\d+) mm outside').firstMatch(what);
    if (mm == null) {
      worst.update('$where, seat', (n) => n + 1, ifAbsent: () => 1);
    } else {
      final v = int.parse(mm[1]!);
      worst.update('$where, shoe', (o) => math.max(o, v), ifAbsent: () => v);
    }
  }
  if (_report) {
    for (final e in worst.entries) {
      // ignore: avoid_print
      print("  '${e.key}': ${e.value},");
    }
  }
  final worse = [
    for (final e in worst.entries)
      if (e.value > (_known[e.key] ?? 0) + (e.key.endsWith('shoe') ? 1 : 0))
        '${e.key}: ${e.value}, known ${_known[e.key] ?? 0}',
  ];
  expect(worse, isEmpty, reason: worse.join('\n'));
}

/// Where the back of the seat (bind pose) is not under the coat, as the
/// figure under [root] (a loaded .glb) is posed now: straight out from
/// the seat there is no cloth.
List<String> _bareSeat(Node root, FacetSpec s) {
  final worlds = <Node, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
  final body = worlds.keys.firstWhere(
    (n) => n.skin != null && (n.name == 'mesh_body' || n.name == 'skin:body'),
  );
  final skin = body.skin!, mesh = body.mesh!;
  skin.update(mesh, worlds[body]!, worlds);
  final per = skin.jointIndices.length ~/ mesh.vertexCount;
  bool cloth(int v) {
    for (var k = v * per; k < v * per + per; k++) {
      if (skin.weights[k] > 0 &&
          skin.joints[skin.jointIndices[k]].name.startsWith('cloth')) {
        return true;
      }
    }
    return false;
  }

  Vector3 p(int v) => Vector3(
    mesh.positions[v * 3],
    mesh.positions[v * 3 + 1],
    mesh.positions[v * 3 + 2],
  );
  final hips = skin.joints.firstWhere((j) => j.name == 'hips');
  final turn = (Matrix4.inverted(worlds[body]!) * worlds[hips]! as Matrix4)
      .getRotation();
  final ix = mesh.indices;
  // (the coat's cloth: in the body's own mesh, or worn open in its own)
  final toBody = Matrix4.inverted(worlds[body]!);
  final over = <(Vector3, Vector3, Vector3)>[];
  for (final n in worlds.keys) {
    final worn = n.skin, m = n.mesh;
    if (worn == null || m == null) continue;
    if (n != body) worn.update(m, worlds[n]!, worlds);
    final own = toBody * worlds[n]! as Matrix4;
    final each = worn.jointIndices.length ~/ m.vertexCount;
    bool hangs(int v) {
      for (var k = v * each; k < v * each + each; k++) {
        if (worn.weights[k] > 0 &&
            worn.joints[worn.jointIndices[k]].name.startsWith('cloth')) {
          return true;
        }
      }
      return false;
    }

    Vector3 q(int v) => own.transformed3(
      Vector3(
        m.positions[v * 3],
        m.positions[v * 3 + 1],
        m.positions[v * 3 + 2],
      ),
    );
    for (var i = 0; i < m.indices.length; i += 3) {
      final (x, y, z) = (m.indices[i], m.indices[i + 1], m.indices[i + 2]);
      if (hangs(x) || hangs(y) || hangs(z)) over.add((q(x), q(y), q(z)));
    }
  }
  final out = <String>{};
  final b = skin.bindPositions;
  bool ofHips(int v) {
    var w = 0.0;
    for (var k = v * per; k < v * per + per; k++) {
      if (skin.joints[skin.jointIndices[k]].name == 'hips') {
        w += skin.weights[k];
      }
    }
    return w > 0.9;
  }

  // (the seat's back: the faces of the trousers between where the legs
  // part and the coat's hem)
  final low = s.torso.first.y, top = s.torso[1].y;
  for (var i = 0; i < ix.length; i += 3) {
    final vs = [ix[i], ix[i + 1], ix[i + 2]];
    if (vs.any(cloth) || !vs.every(ofHips)) continue;
    if (vs.any((v) => b[v * 3 + 1] < low - 1e-3 || b[v * 3 + 1] > top + 1e-3)) {
      continue;
    }
    double mean(int a) => vs.fold(0.0, (m, v) => m + b[v * 3 + a]) / 3;
    final x = mean(0), y = mean(1), z = mean(2);
    if (z > -0.5 * s.torso[1].back) continue;
    final from = (p(vs[0]) + p(vs[1]) + p(vs[2])) / 3.0;
    final way = turn.transformed(Vector3(x, 0, z))..normalize();
    final covered = over.any((t) {
      final e1 = t.$2 - t.$1, e2 = t.$3 - t.$1;
      final h = way.cross(e2);
      final a = e1.dot(h);
      if (a.abs() < 1e-12) return false;
      final f = from - t.$1;
      final u = f.dot(h) / a;
      if (u < -0.01 || u > 1.01) return false;
      final q = f.cross(e1);
      final w = way.dot(q) / a;
      if (w < -0.01 || u + w > 1.01) return false;
      return e2.dot(q) / a > -0.002;
    });
    if (!covered) {
      out.add('${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)}');
    }
  }
  return out.toList();
}

/// What is wrong with [model]'s cloth as the figure under [root] is posed
/// now, its cloth's bones at [bone] (chain and row of a grid).
List<String> _faults(
  FacetModel model,
  ClothRig rig,
  Node root,
  Vector3 Function(int grid, int chain, int row) bone, {
  required bool coat,
}) {
  final out = <String>[
    if (coat)
      for (final hole in _bareSeat(root, model.spec)) 'the seat shows at $hole',
  ];
  final (heel, toe, round) = rig.footCapsule;
  final middle = model.bindJoints['hips']!.z;
  final world = <String, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) {
    if (n.name.isNotEmpty) world.putIfAbsent(n.name, () => w.clone());
  });
  Vector3 at(String n) => world[n]!.getTranslation();
  final hip = (at('upperLegL') + at('upperLegR')) / 2.0;
  final leg = (at('lowerLegL') + at('lowerLegR')) / 2.0 - hip;
  final side = (at('upperLegL') - at('upperLegR'))..normalize();
  // How far [q] is from the middle line of the two thighs, leaving out how
  // far to a side it is.
  double below(Vector3 q) {
    final t = ((q - hip).dot(leg) / leg.length2).clamp(0.0, 1.0);
    final away = q - hip - leg * t;
    away.sub(side * away.dot(side));
    return away.length;
  }

  for (final (n, g) in rig.grids.indexed) {
    if (g.panel.name == 'tail') continue;
    for (var c = 0; c < g.chains; c++) {
      // (the back of it, round to its corners)
      final b = g.bind[c][g.rows];
      final wide = math.sqrt(b.x * b.x + (b.z - middle) * (b.z - middle));
      if ((middle - b.z) / wide < 0.3) continue;
      for (var k = 0; k < g.rows; k++) {
        final q = bone(n, c, k);
        // (straight behind a shoe, how much further out it is than the
        // shoe's middle; between the two shoes it may be anywhere)
        for (final f in const ['footL', 'footR']) {
          final a = world[f]!.transformed3(Vector3(heel[0], heel[1], heel[2]));
          final b = world[f]!.transformed3(Vector3(toe[0], toe[1], toe[2]));
          final u = ((q - a).dot(b - a) / (b - a).length2).clamp(0.0, 1.0);
          final on = a + (b - a) * u;
          if ((q - on).dot(side).abs() > round) continue;
          final over = below(q) - below(on);
          if (over > 0) {
            out.add(
              '${g.boneName(c, k)} is ${(over * 1000).toStringAsFixed(0)} mm '
              'outside the shoe',
            );
          }
        }
      }
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (name, base) in equipBases) {
    if (onExtremeBody(name)) continue;
    test('$name: skirts and coats lie right, kneeling', () {
      final faults = <String>[];
      final clips = <String, AnimationClip>{};
      for (final MapEntry(key: wear, value: dress) in _wear.entries) {
        if (_left[name]?.any(wear.startsWith) ?? false) continue;
        final model = buildModelJob((
          dress(base).toJson(),
          FacetLook.ps1.index,
        ));
        final stage = facetRig(model, skinned: true);
        final body = stage.root.children.firstWhere(
          (c) => c.name == 'skin:body',
        );
        final rig = (body.skin! as FacetSkin).cloth.rig;
        clips.clear();
        for (final (id, share) in _moves) {
          final clip = clips[id] ??= buildClip(moveById(id)!, stage);
          restPose(stage);
          clip.apply(clip.duration * share);
          final worlds = <Node, Matrix4>{};
          stage.root.visit(Matrix4.identity(), (n, w) {
            worlds[n] = w.clone();
          });
          body.skin!.update(body.mesh!, worlds[body]!, worlds);
          final points = rig.lastPoints;
          faults.addAll([
            for (final f in _faults(
              model,
              rig,
              stage.root,
              (g, c, k) => points[g][c][k + 1],
              coat: wear.startsWith('coat'),
            ))
              '$name, $wear, $id at $share: $f',
          ]);
        }
      }
      _hold(faults);
    }, timeout: const Timeout(Duration(minutes: 6)));
  }

  test('and in the .glb a game gets', () async {
    final faults = <String>[];
    for (final i in const [1, 4, 7]) {
      for (final wear in const ['skirt_long_flowy', 'coat_long']) {
        final model = buildModelJob((
          _wear[wear]!(equipBases[i].$2).toJson(),
          FacetLook.ps1.index,
        ));
        final stage = facetRig(model, skinned: true);
        const moves = [('kneel', 0.9), ('dogeza', 0.5)];
        final file = await loadGltfModel(
          exportFacetGlb(
            model,
            clips: [
              for (final (id, _) in moves)
                bakeGlbClip(id, stage, sword: false, shield: false),
            ],
          ),
          name: 'export',
        );
        final rig = ClothRig.of(model);
        for (final (id, share) in moves) {
          final clip = file.animations[id]!;
          clip.apply(clip.duration * share);
          final at = <String, Vector3>{};
          file.node.visit(Matrix4.identity(), (n, w) {
            at.putIfAbsent(n.name, w.getTranslation);
          });
          faults.addAll([
            for (final f in _faults(
              model,
              rig,
              file.node,
              (g, c, k) => at[rig.grids[g].boneName(c, k)]!,
              coat: wear == 'coat_long',
            ))
              'glb, ${equipBases[i].$1}, $wear, $id at $share: $f',
          ]);
        }
      }
    }
    _hold(faults);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
