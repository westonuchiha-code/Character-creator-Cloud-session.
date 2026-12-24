/// Ready-made looks for the parts from the owner's Japan photos: the
/// mobile shop (the retro front and, on a body with a bed, the shop
/// box), each a colourway with the parts that make it. Our own
/// pairings; one is the photo's. Applied like any colourway
/// ([CarColorway.applyTo]) and then repaired for the body (a body with
/// no bed keeps the front alone).
library;

import '../registry.dart';

CarColorway _shop(
  String label, {
  required int paint,
  required int box,
  required int hatch,
  required int accent,
  required int rim,
  bool faithful = false,
}) => CarColorway(
  label,
  {'paint': paint, 'back2': box, 'back': hatch, 'accent': accent, 'rim': rim},
  parts: {
    'grille': 'ribbed',
    'headlights': 'roundPod',
    'bumperF': 'chunky',
    'backFit': 'shopBox',
    // (The box reaches over the roof.)
    'roofRack': 'none',
    'roofSign': 'none',
    'twoTone': 'mono',
    'paintFinish': 'solid',
  },
  faithful: faithful,
);

/// Mobile shop looks.
final List<CarColorway> shopLooks = [
  _shop(
    'Corner Shop',
    paint: 0xFF2038B0,
    box: 0xFF2038B0,
    hatch: 0xFF1C2452,
    accent: 0xFFF2C81E,
    rim: 0xFFC4C8CC,
    faithful: true,
  ),
  _shop(
    'Melon Soda',
    paint: 0xFF7EDC9A,
    box: 0xFFF4EBD2,
    hatch: 0xFF1E6E64,
    accent: 0xFFE0408C,
    rim: 0xFFF4EBD2,
  ),
  _shop(
    'Tangerine Stand',
    paint: 0xFFF0802A,
    box: 0xFFF7F0DC,
    hatch: 0xFF1E8C8A,
    accent: 0xFF1D2B5C,
    rim: 0xFF1D2B5C,
  ),
  _shop(
    'Grape Arcade',
    paint: 0xFF6A3FB8,
    box: 0xFF6A3FB8,
    hatch: 0xFF2A1848,
    accent: 0xFFB6E04A,
    rim: 0xFFB6E04A,
  ),
  _shop(
    'Bubblegum',
    paint: 0xFFF29AC0,
    box: 0xFF9EDFC0,
    hatch: 0xFF7848B8,
    accent: 0xFFF4F1E6,
    rim: 0xFFF4F1E6,
  ),
  _shop(
    'Night Market',
    paint: 0xFF24262C,
    box: 0xFFC8302C,
    hatch: 0xFF24262C,
    accent: 0xFFF2D640,
    rim: 0xFFF2D640,
  ),
];
