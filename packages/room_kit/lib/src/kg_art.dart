part of 'skater_art.dart';

/// The kitchen's and the garage's textures: pictures drawn in code
/// (kg_graphics.dart) and a few painted repeats (counter tiles, a table
/// edge's checks, a pot's checks, plywood, pegboard).
final Map<String, RoomTexture> _kgTextures = {
  // Kitchen.
  'kt_fridge_top': _drawn('kt_fridge_top', 46, 28, fridgeTopArt),
  'kt_fridge_main': _drawn('kt_fridge_main', 46, 68, fridgeMainArt),
  'kt_range_splash': _drawn('kt_range_splash', 48, 8, rangeSplashArt),
  'kt_range_side': _drawn('kt_range_side', 40, 46, rangeSideArt),
  'kt_oven_glass': _drawn('kt_oven_glass', 30, 14, ovenGlassArt),
  for (final k in ['star', 'bolt'])
    'kt_door_$k': _drawn('kt_door_$k', 28, 38, () => cabinetDoorArt(k)),
  'kt_towel': _drawn('kt_towel', 12, 20, towelArt),
  for (final k in kgJarKinds)
    'kt_jar_$k': _drawn('kt_jar_$k', 12, 18, () => jarArt(k)),
  'kt_chair_seat': _drawn('kt_chair_seat', 26, 26, chairSeatArt),
  'kt_chair_back': _drawn('kt_chair_back', 26, 11, chairBackArt),
  // Cream glazed counter tiles, 8 texels (12.5 cm) each: grout, a lit
  // top-left bevel, a glint, the odd chipped corner (0.5 m a repeat).
  'kt_counter_tile': _painted('kt_counter_tile', 32, 32, (p) {
    const tile = 0xFFEDE2C4, grout = 0xFFA89880, lit = 0xFFF8F0DC;
    const shadeC = 0xFFD8CCAE;
    p.fill(tile);
    for (var ty = 0; ty < 4; ty++) {
      for (var tx = 0; tx < 4; tx++) {
        final x = tx * 8, y = ty * 8;
        p.rect(x, y, 8, 1, grout);
        p.rect(x, y, 1, 8, grout);
        p.rect(x + 1, y + 1, 7, 1, lit);
        p.rect(x + 1, y + 7, 7, 1, shadeC);
        p.set(x + 2, y + 2, 0xFFFFFAEC);
        if (p.next(5) == 0) p.set(x + 7, y + 7, grout);
      }
    }
  }),
  // The table's edge band: yellow and cream checks, two rows.
  'kt_table_edge': _painted('kt_table_edge', 8, 4, (p) {
    for (var y = 0; y < 4; y++) {
      for (var x = 0; x < 8; x++) {
        p.set(x, y, ((x ~/ 2) + (y ~/ 2)).isEven ? 0xFFF2CC40 : 0xFFF4EEDC);
      }
    }
  }),
  // The planter's pot: pink and cream checks.
  'kt_pot': _painted('kt_pot', 8, 8, (p) {
    for (var y = 0; y < 8; y++) {
      for (var x = 0; x < 8; x++) {
        p.set(x, y, ((x ~/ 4) + (y ~/ 4)).isEven ? 0xFFE0408A : 0xFFF4EEDC);
      }
    }
  }),
  // Garage.
  for (final k in ['pink', 'teal', 'lime'])
    'gr_locker_$k': _drawn('gr_locker_$k', 22, 104, () => lockerArt(k)),
  'gr_sofa_tape': _drawn('gr_sofa_tape', 40, 40, sofaTapeArt),
  'gr_pillow_check': _drawn('gr_pillow_check', 16, 16, pillowCheckArt),
  'gr_vend_window': _drawn('gr_vend_window', 34, 70, vendWindowArt),
  'gr_vend_side': _drawn('gr_vend_side', 34, 77, vendSideArt),
  'gr_vend_panel': _drawn('gr_vend_panel', 13, 26, vendPanelArt),
  for (final k in ['star', 'flame'])
    'gr_arcade_side_$k': _drawn(
      'gr_arcade_side_$k',
      36,
      81,
      () => arcadeSideArt(k),
    ),
  for (final k in ['sun', 'flame'])
    'gr_marquee_$k': _drawn('gr_marquee_$k', 48, 7, () => marqueeArt(k)),
  for (final k in ['a', 'b'])
    'gr_screen_$k': _drawn('gr_screen_$k', 32, 24, () => arcadeScreenArt(k)),
  'gr_mural': _drawn('gr_mural', 108, 60, muralArt),
  for (final k in ['bolt', 'star', 'drip'])
    'gr_can_$k': _drawn('gr_can_$k', 8, 14, () => canLabelArt(k)),
  // Plywood with paint splats (0.8 m a repeat): grain rows, ply edge
  // specks, a pink and a lime splat.
  'gr_bench_top': _painted('gr_bench_top', 32, 32, (p) {
    const ply = 0xFFD8B482, grain = 0xFFC49E6C, lit = 0xFFE8C894;
    p.fill(ply);
    for (var y = 0; y < 32; y += 5) {
      p.rect(p.next(10), y, 10 + p.next(14), 1, grain);
    }
    for (var k = 0; k < 4; k++) {
      p.cluster(p.next(30), p.next(30), lit);
    }
    for (final (x, y, c) in const [
      (6, 8, 0xFFE0408A),
      (21, 20, 0xFF9CE04A),
      (26, 5, 0xFF38B8D0),
    ]) {
      p.rect(x, y, 3, 2, c);
      p.set(x + 1, y + 2, c);
      p.set(x + 3, y + 1, c);
      p.set(x - 1, y + 3, c);
    }
  }),
  // Pegboard: tan hardboard, a hole every 4 texels (6 cm), each with a
  // lit lower lip (0.25 m a repeat).
  'gr_pegboard': _painted('gr_pegboard', 16, 16, (p) {
    p.fill(0xFFC8A070);
    for (var y = 1; y < 16; y += 4) {
      for (var x = 1; x < 16; x += 4) {
        p.set(x, y, 0xFF5A3E28);
        p.set(x, y + 1, 0xFFDCB888);
      }
    }
  }),
  // The garage tools' pegboard (garage_tools.dart): grey hardboard, the
  // part's colour tints it (navy, teal...), a dark hole every 4 texels
  // with a lit lower lip (0.25 m a repeat: a hole every 6 cm).
  'gt_pegboard': _painted('gt_pegboard', 16, 16, (p) {
    p.fill(0xFFD8D8D8);
    for (var k = 0; k < 6; k++) {
      p.set(p.next(16), p.next(16), 0xFFCACACA);
    }
    for (var y = 1; y < 16; y += 4) {
      for (var x = 1; x < 16; x += 4) {
        p.set(x, y, 0xFF3A3A3A);
        p.set(x, y + 1, 0xFFF0F0F0);
      }
    }
  }),
};

/// The jars' sweets, in shelf order (bottom shelf first).
const kgJarKinds = [
  'yellow',
  'cyan',
  'pink',
  'green',
  'berry',
  'lime',
  'orange',
  'purple',
];
