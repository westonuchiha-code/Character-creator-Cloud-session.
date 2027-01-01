// The low-poly figures' hairstyles, from the owner's photos: each a shape
// (`ps2_hair.dart`) and a way its locks are drawn (`ps2_hair_paint.dart`),
// in any colour, for both bodies.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _h = ColorChannel.hair, _s = ColorChannel.hairLight;

LowPart _hair(
  String id,
  String label,
  LowHair shape,
  LowHairLook look,
  int colour, [
  int? streaks,
]) => LowPart(
  id: id,
  slot: PartSlot.hair,
  label: label,
  cut: LowHairCut(shape),
  paint: LowHairPaint(look),
  own: {_h: colour, _s: ?streaks},
  names: {if (streaks != null) _s: 'Streaks'},
  colorways: [
    for (final (name, a, b) in lowHairColours)
      Colorway(name, {_h: a, if (streaks != null) _s: b}),
  ],
);

/// The colours every hairstyle comes in: its own and its streaks'.
const lowHairColours = [
  ('Black', 0xFF1E1A1C, 0xFF7A3FA8),
  ('Dark brown', 0xFF3A2418, 0xFFB27A42),
  ('Copper', 0xFFA9502A, 0xFFF2B35C),
  ('Straw', 0xFFC79A55, 0xFFF3E2B0),
  ('Bleached', 0xFFE8DCB8, 0xFFF49AC1),
  ('Cherry', 0xFFA01E32, 0xFF2A1418),
  ('Teal', 0xFF1B7F86, 0xFFB9F06A),
  ('Cobalt', 0xFF2B49B8, 0xFF7FE0F0),
];

// A middle part: off the brow on both sides, down past the cheeks.
// Cut short on the head: sideburns, round the ears, down to the nape.
const _short = [
  0.0, 0.845, 45.0, 0.8, 62.0, 0.72, 72.0, 0.5, 82.0, 0.46, 90.0, 0.58, //
  104.0, 0.52, 125.0, 0.28, 180.0, 0.2,
];

const _curtain = [0.0, 0.85, 15.0, 0.82, 30.0, 0.72, 45.0, 0.36];

final lowHairs = <LowPart>[
  _hair(
    'low_hair_shaggy_chunks',
    'Shaggy, swept fringe',
    const LowHair(
      ends: [
        0, 0.8, 30, 0.78, 60, 0.6, 80, 0.45, 100, 0.4, 130, 0.12, 180, 0.02, //
      ],
      full: [0, 0.008, 60, 0.01, 180, 0.012],
      ragged: 0.03,
      rows: 5,
      chunks: [
        // The nape, the lowest layer.
        LowChunk(112, 0.5, 112, 0.06, wide: 0.042, out: 0.01),
        LowChunk(130, 0.5, 140, -0.06, wide: 0.05, out: 0.02),
        LowChunk(153, 0.48, 150, -0.2, wide: 0.046, out: 0.012),
        LowChunk(176, 0.46, 168, -0.1, wide: 0.058, out: 0.018),
        LowChunk(-164, 0.48, -172, -0.22, wide: 0.05, out: 0.012),
        LowChunk(-143, 0.48, -140, -0.08, wide: 0.052, out: 0.02),
        LowChunk(-122, 0.5, -130, -0.16, wide: 0.046, out: 0.014),
        LowChunk(-106, 0.52, -106, 0.04, wide: 0.04, out: 0.01),
        // Beside the face and over the ears.
        LowChunk(60, 0.84, 64, 0.36, wide: 0.038, high: 0.01, out: 0.004),
        LowChunk(76, 0.86, 72, 0.2, wide: 0.036, high: 0.01, out: 0.006),
        LowChunk(92, 0.86, 100, 0.32, wide: 0.056, out: 0.01),
        LowChunk(-62, 0.84, -66, 0.24, wide: 0.04, high: 0.01, out: 0.004),
        LowChunk(-80, 0.86, -78, 0.36, wide: 0.05),
        LowChunk(-97, 0.86, -104, 0.26, wide: 0.052, out: 0.01),
        // Round the back, half way up.
        LowChunk(
          112,
          0.9,
          124,
          0.22,
          wide: 0.06,
          high: 0.014,
          out: 0.02,
          off: 0.004,
        ),
        LowChunk(
          132,
          0.86,
          130,
          0.1,
          wide: 0.052,
          high: 0.014,
          out: 0.012,
          off: 0.003,
        ),
        LowChunk(
          152,
          0.88,
          164,
          0.26,
          wide: 0.07,
          high: 0.015,
          out: 0.026,
          off: 0.005,
        ),
        LowChunk(
          178,
          0.84,
          176,
          0.02,
          wide: 0.056,
          high: 0.013,
          out: 0.014,
          off: 0.003,
        ),
        LowChunk(
          -158,
          0.9,
          -150,
          0.2,
          wide: 0.07,
          high: 0.015,
          out: 0.024,
          off: 0.005,
        ),
        LowChunk(
          -134,
          0.86,
          -140,
          0.06,
          wide: 0.052,
          high: 0.013,
          out: 0.014,
          off: 0.003,
        ),
        LowChunk(
          -114,
          0.9,
          -124,
          0.24,
          wide: 0.062,
          high: 0.014,
          out: 0.02,
          off: 0.004,
        ),
        // The top layer, from the crown.
        LowChunk(
          60,
          1.06,
          78,
          0.56,
          wide: 0.066,
          high: 0.014,
          out: 0.014,
          off: 0.006,
        ),
        LowChunk(
          92,
          1.07,
          106,
          0.46,
          wide: 0.074,
          high: 0.015,
          out: 0.022,
          off: 0.008,
        ),
        LowChunk(
          125,
          1.07,
          140,
          0.56,
          wide: 0.066,
          high: 0.015,
          out: 0.03,
          off: 0.009,
        ),
        LowChunk(
          160,
          1.07,
          158,
          0.38,
          wide: 0.082,
          high: 0.016,
          out: 0.024,
          off: 0.008,
        ),
        LowChunk(
          -168,
          1.07,
          -176,
          0.54,
          wide: 0.062,
          high: 0.015,
          out: 0.032,
          off: 0.01,
        ),
        LowChunk(
          -138,
          1.07,
          -152,
          0.42,
          wide: 0.08,
          high: 0.016,
          out: 0.022,
          off: 0.008,
        ),
        LowChunk(
          -110,
          1.07,
          -118,
          0.56,
          wide: 0.068,
          high: 0.015,
          out: 0.026,
          off: 0.008,
        ),
        LowChunk(
          -85,
          1.06,
          -96,
          0.42,
          wide: 0.07,
          high: 0.014,
          out: 0.018,
          off: 0.006,
        ),
        // The fringe, swept over from the parting.
        LowChunk(34, 1.0, 52, 0.44, wide: 0.046, high: 0.01, out: 0.004),
        LowChunk(-52, 1.05, -74, 0.48, wide: 0.064, high: 0.013, off: 0.004),
        LowChunk(-22, 1.04, -60, 0.38, wide: 0.056, out: 0.004, off: 0.003),
        LowChunk(2, 1.02, -44, 0.52, wide: 0.056, out: 0.004, off: 0.003),
        LowChunk(
          18,
          1.0,
          -24,
          0.5,
          wide: 0.044,
          high: 0.011,
          out: 0.004,
          off: 0.002,
        ),
        LowChunk(
          25,
          0.97,
          -6,
          0.62,
          wide: 0.044,
          high: 0.01,
          out: 0.003,
          off: 0.001,
        ),
      ],
    ),
    const LowHairLook(LowStrands.straight, cut: 0.1),
    0xFF44332A,
  ),
  // ------------------------------------------------------------ straight
  _hair(
    'low_hair_long_straight',
    'Long and straight',
    const LowHair(
      ends: [
        ..._curtain, 60, -0.95, 75, -1.05, 90, -0.45, 105, -1.0, //
        120, -1.3, 150, -1.45, 180, -1.45,
      ],
      full: [0, 0.01, 45, 0.016, 90, 0.022, 180, 0.024],
      ragged: 0.05,
      rows: 9,
    ),
    const LowHairLook(LowStrands.straight, part: 0, cut: 0.14),
    0xFF1E1A1C,
  ),
  _hair(
    'low_hair_long_layered',
    'Long, layered, thick fringe',
    const LowHair(
      ends: [
        0, 0.6, 15, 0.59, 30, 0.55, 45, 0.3, 60, -0.35, 75, -0.62, //
        90, -0.4, 105, -0.6, 130, -0.8, 180, -0.85,
      ],
      full: [0, 0.03, 45, 0.034, 80, 0.044, 180, 0.044],
      lift: 0.05,
      ragged: 0.08,
      flick: 0.012,
    ),
    const LowHairLook(LowStrands.straight, layers: [0.45, 0.7], cut: 0.18),
    0xFF241C1E,
  ),
  _hair(
    'low_hair_shoulder_fringe',
    'Shoulder length, parted fringe',
    const LowHair(
      ends: [
        0, 0.7, 15, 0.62, 30, 0.54, 45, 0.3, 60, -0.05, 75, -0.18, //
        90, -0.22, 120, -0.3, 180, -0.34,
      ],
      full: [0, 0.016, 60, 0.022, 180, 0.026],
      ragged: 0.07,
    ),
    const LowHairLook(LowStrands.straight, part: 0, layers: [0.62], cut: 0.16),
    0xFFD8B277,
  ),
  _hair(
    'low_hair_chin_flick',
    'Chin length, ends flicked out',
    const LowHair(
      ends: [..._curtain, 60, 0.12, 90, 0.05, 130, 0.0, 180, -0.02],
      full: [0, 0.012, 60, 0.02, 180, 0.026],
      flick: 0.04,
      thin: 0.1,
      ragged: 0.06,
    ),
    const LowHairLook(LowStrands.straight, part: 0.012, cut: 0.14),
    0xFFC79A55,
  ),
  _hair(
    'low_hair_low_bunches',
    'Low bunches, side fringe',
    const LowHair(
      ends: [
        -180, 0.12, -130, 0.2, -100, 0.28, -80, 0.1, -65, 0.12, -45, 0.42, //
        -25, 0.6, 0, 0.68, 20, 0.8, 40, 0.74, 60, 0.3, 75, 0.12, //
        100, 0.28, 130, 0.2, 180, 0.12,
      ],
      full: [0, 0.014, 60, 0.018, 180, 0.018],
      ragged: 0.03,
      tails: [
        LowTail(deg: 122, from: 0.27, length: 0.85, out: 0.045, thick: 0.034),
      ],
    ),
    const LowHairLook(LowStrands.straight, part: 0.03, cut: 0.1),
    0xFFB98352,
  ),
  // ------------------------------------------------------------ waves
  _hair(
    'low_hair_long_waves',
    'Long waves',
    const LowHair(
      ends: [
        ..._curtain, 60, -0.85, 75, -1.05, 90, -0.42, 105, -0.95, //
        120, -1.25, 180, -1.4,
      ],
      full: [0, 0.014, 45, 0.024, 80, 0.038, 180, 0.036],
      lift: 0.02,
      wave: 0.009,
      waves: 2.2,
      rows: 11,
      ragged: 0.07,
    ),
    const LowHairLook(LowStrands.wavy, part: 0.014, cut: 0.13, waves: 2.2),
    0xFF5A3A24,
  ),
  _hair(
    'low_hair_big_waves',
    'Big swept-over waves, streaked',
    const LowHair(
      ends: [
        -180, -1.0, -120, -0.95, -105, -0.75, -90, -0.4, -75, -0.8, //
        -60, -0.65, -45, 0.3, -30, 0.6, -15, 0.78, 0, 0.85, 15, 0.84, //
        30, 0.74, 45, 0.42, 60, -0.6, 75, -0.85, 90, -0.4, 105, -0.75, //
        120, -0.95, 180, -1.0,
      ],
      full: [0, 0.036, 45, 0.044, 80, 0.055, 180, 0.044],
      lift: 0.09,
      wave: 0.013,
      waves: 1.7,
      rows: 11,
      ragged: 0.07,
    ),
    const LowHairLook(
      LowStrands.wavy,
      part: 0.03,
      streaks: 0.5,
      cut: 0.14,
      waves: 1.7,
    ),
    0xFF4A2E1E,
    0xFFC99A5E,
  ),
  _hair(
    'low_hair_messy_curls',
    'Long messy curls over the eyes',
    const LowHair(
      ends: [
        -180, -0.95, -120, -0.85, -105, -0.65, -90, -0.38, -75, -0.6, //
        -60, -0.45, -45, 0.1, -30, 0.28, -15, 0.4, 0, 0.55, 15, 0.52, //
        30, 0.34, 45, 0.0, 60, -0.5, 75, -0.7, 90, -0.38, 105, -0.65, //
        120, -0.85, 180, -0.95, //
      ],
      full: [0, 0.034, 45, 0.042, 80, 0.054, 180, 0.046],
      lift: 0.09,
      wave: 0.014,
      waves: 2.8,
      rows: 11,
      ragged: 0.05,
    ),
    const LowHairLook(
      LowStrands.wavy,
      streaks: 0.45,
      layers: [0.5],
      cut: 0.14,
      waves: 2.8,
    ),
    0xFFB9834A,
    0xFFEBCB8C,
  ),
  _hair(
    'low_hair_feathered',
    'Feathered, flicked back',
    const LowHair(
      ends: [
        0, 0.74, 15, 0.68, 30, 0.6, 45, 0.44, 60, 0.12, 75, -0.08, //
        90, -0.14, 120, -0.22, 180, -0.28,
      ],
      full: [0, 0.036, 30, 0.042, 60, 0.055, 90, 0.055, 180, 0.04],
      lift: 0.05,
      wave: 0.012,
      waves: 1.6,
      flick: 0.045,
      thin: 0.1,
      ragged: 0.08,
      rows: 10,
    ),
    const LowHairLook(
      LowStrands.wavy,
      part: 0,
      streaks: 0.45,
      layers: [0.4, 0.68],
      cut: 0.18,
      waves: 1.6,
    ),
    0xFFA8763F,
    0xFFEACB90,
  ),
  // ------------------------------------------------------------ curls
  _hair(
    'low_hair_ringlets',
    'Long ringlets',
    const LowHair(
      ends: [
        0, 0.78, 15, 0.7, 30, 0.6, 45, 0.25, 60, -0.45, 75, -0.65, //
        90, -0.38, 105, -0.65, 130, -0.85, 180, -0.9,
      ],
      full: [0, 0.022, 45, 0.036, 80, 0.054, 180, 0.046],
      lift: 0.05,
      wave: 0.011,
      waves: 3.2,
      rows: 11,
      ragged: 0.12,
    ),
    const LowHairLook(LowStrands.ringlets, cut: 0.2, waves: 5, lock: 12),
    0xFFC08A48,
  ),
  _hair(
    'low_hair_curly_fringe',
    'Shoulder curls, curly fringe',
    const LowHair(
      ends: [
        0, 0.64, 15, 0.62, 30, 0.58, 45, 0.36, 60, 0.0, 75, -0.2, //
        90, -0.26, 120, -0.36, 180, -0.4,
      ],
      full: [0, 0.042, 30, 0.042, 60, 0.05, 90, 0.058, 180, 0.05],
      lift: 0.09,
      wave: 0.01,
      waves: 3.4,
      rows: 10,
      ragged: 0.07,
      thin: 0.15,
    ),
    const LowHairLook(LowStrands.ringlets, cut: 0.12, waves: 5.5, lock: 12),
    0xFF4A2A1C,
  ),
  _hair(
    'low_hair_chin_curls',
    'Loose curls to the chin',
    const LowHair(
      ends: [
        0, 0.7, 15, 0.64, 30, 0.58, 45, 0.4, 60, 0.18, 90, 0.08, //
        130, 0.0, 180, -0.04,
      ],
      full: [0, 0.026, 45, 0.034, 80, 0.042, 180, 0.036],
      lift: 0.05,
      wave: 0.012,
      waves: 2.6,
      flick: 0.018,
      ragged: 0.09,
      thin: 0.1,
      rows: 9,
    ),
    const LowHairLook(LowStrands.ringlets, cut: 0.18, waves: 4, lock: 18),
    0xFF8A4A24,
  ),
  _hair(
    'low_hair_crimped',
    'Big crimped hair',
    const LowHair(
      ends: [
        0, 0.85, 15, 0.84, 30, 0.76, 45, 0.45, 60, -0.12, 75, -0.34, //
        90, -0.36, 120, -0.55, 180, -0.62,
      ],
      full: [0, 0.034, 45, 0.056, 80, 0.086, 120, 0.076, 180, 0.062],
      lift: 0.14,
      wave: 0.007,
      waves: 3.5,
      ragged: 0.08,
      thin: 0.05,
      rows: 10,
    ),
    const LowHairLook(LowStrands.crimped, streaks: 0.4, cut: 0.1, waves: 10),
    0xFFBE9658,
    0xFFF0DCA8,
  ),
  _hair(
    'low_hair_big_curls',
    'Very big round curls',
    const LowHair(
      ends: [
        0, 0.85, 15, 0.84, 30, 0.76, 45, 0.45, 60, 0.0, 75, -0.26, //
        90, -0.3, 120, -0.42, 180, -0.46,
      ],
      full: [0, 0.03, 30, 0.05, 55, 0.082, 85, 0.115, 120, 0.1, 180, 0.075],
      lift: 0.2,
      wave: 0.006,
      waves: 3,
      ragged: 0.05,
      thin: 0,
      rows: 10,
    ),
    const LowHairLook(LowStrands.coils, part: 0),
    0xFF9A4E2A,
  ),
  // ------------------------------------------------------------ coils
  _hair(
    'low_hair_afro',
    'Big afro',
    const LowHair(
      ears: false,
      puff: LowPuff(wide: 0.78, high: 0.76, deep: 0.76, y: 0.64, z: -0.09),
    ),
    const LowHairLook(LowStrands.coils),
    0xFF221A18,
  ),
  _hair(
    'low_hair_afro_short',
    'Short afro',
    const LowHair(
      ears: true,
      puff: LowPuff(
        wide: 0.56,
        high: 0.56,
        deep: 0.58,
        y: 0.69,
        z: -0.07,
        under: 6,
      ),
    ),
    const LowHairLook(LowStrands.coils),
    0xFF221A18,
  ),
  _hair(
    'low_hair_curly_updo',
    'Curls piled up, short sides',
    const LowHair(
      ears: true,
      line: [
        0, 0.82, 30, 0.82, 55, 0.8, 75, 0.78, 100, 0.76, 135, 0.7, 180, 0.62, //
      ],
      puff: LowPuff(
        wide: 0.4,
        high: 0.4,
        deep: 0.56,
        y: 0.98,
        z: 0.03,
        lump: 0.08,
        under: 0,
      ),
    ),
    const LowHairLook(LowStrands.coils, fade: true),
    0xFF2A1E1C,
  ),
  _hair(
    'low_hair_high_top',
    'High top, faded sides',
    const LowHair(
      ears: true,
      line: [
        0, 0.845, 30, 0.84, 55, 0.8, 90, 0.78, 135, 0.76, 180, 0.72, //
      ],
      puff: LowPuff(
        wide: 0.335,
        high: 0.56,
        deep: 0.44,
        y: 0.8,
        z: -0.05,
        square: 6,
        lump: 0.015,
        under: 0,
      ),
    ),
    const LowHairLook(LowStrands.coils, fade: true),
    0xFF221A18,
  ),
  // ------------------------------------------------------------ braids
  _hair(
    'low_hair_box_braids',
    'Long box braids',
    const LowHair(
      ends: [
        ..._curtain, 60, -0.95, 75, -1.1, 90, -0.45, 105, -1.0, //
        120, -1.3, 180, -1.45,
      ],
      full: [0, 0.012, 45, 0.018, 90, 0.026, 180, 0.028],
      ragged: 0.02,
      rows: 9,
      thin: 0.1,
    ),
    const LowHairLook(
      LowStrands.braids,
      part: 0,
      cut: 0.45,
      waves: 8,
      lock: 11.25,
      streaks: 0.25,
    ),
    0xFF1E1A1C,
    0xFF7A3FA8,
  ),
  // ------------------------------------------------------------ plain
  // A: a plain shape close to the head; the picture does the work.
  _hair(
    'low_hair_soft_crop',
    'Short crop',
    const LowHair(
      ends: [
        0, 0.85, 30, 0.84, 50, 0.78, 70, 0.7, 90, 0.63, 120, 0.5, //
        150, 0.4, 180, 0.36,
      ],
      full: [0, 0.016, 50, 0.009, 90, 0.006, 180, 0.008],
      ragged: 0,
      thin: 0.9,
      rows: 4,
      ears: true,
    ),
    const LowHairLook(LowStrands.soft, short: _short),
    0xFF3A2A20,
  ),
  _hair(
    'low_hair_soft_bob',
    'Parted, to the shoulders',
    const LowHair(
      ends: [
        ..._curtain,
        60,
        0.02,
        75,
        -0.12,
        90,
        -0.16,
        120,
        -0.22,
        180,
        -0.26,
      ],
      full: [0, 0.012, 60, 0.02, 180, 0.024],
      ragged: 0.012,
      thin: 0.25,
      rows: 6,
    ),
    const LowHairLook(LowStrands.soft, part: 0),
    0xFF6A4630,
  ),
  // C: flat strips with cut ends over a close cap.
  _hair(
    'low_hair_cards_curtains',
    'Curtains',
    const LowHair(
      ends: [
        0, 0.82, 30, 0.8, 50, 0.74, 70, 0.66, 90, 0.6, 120, 0.44, //
        150, 0.32, 180, 0.28,
      ],
      full: [0, 0.01, 60, 0.01, 180, 0.012],
      ragged: 0,
      thin: 0.6,
      rows: 4,
      ears: true,
      chunks: [
        LowChunk(
          8,
          1.04,
          34,
          0.62,
          wide: 0.07,
          high: 0.004,
          out: 0.014,
          off: 0.004,
          tip: 1,
          bow: 10,
        ),
        LowChunk(
          -8,
          1.04,
          -34,
          0.62,
          wide: 0.07,
          high: 0.004,
          out: 0.014,
          off: 0.004,
          tip: 1,
          bow: -10,
        ),
        LowChunk(
          30,
          1.06,
          62,
          0.56,
          wide: 0.075,
          high: 0.004,
          out: 0.01,
          off: 0.005,
          tip: 1,
          bow: 6,
        ),
        LowChunk(
          -30,
          1.06,
          -62,
          0.56,
          wide: 0.075,
          high: 0.004,
          out: 0.01,
          off: 0.005,
          tip: 1,
          bow: -6,
        ),
        LowChunk(
          75,
          1.07,
          92,
          0.52,
          wide: 0.085,
          high: 0.004,
          out: 0.01,
          off: 0.005,
          tip: 1,
        ),
        LowChunk(
          -75,
          1.07,
          -92,
          0.52,
          wide: 0.085,
          high: 0.004,
          out: 0.01,
          off: 0.005,
          tip: 1,
        ),
        LowChunk(
          118,
          1.07,
          126,
          0.4,
          wide: 0.09,
          high: 0.004,
          out: 0.012,
          off: 0.004,
          tip: 1,
        ),
        LowChunk(
          -118,
          1.07,
          -126,
          0.4,
          wide: 0.09,
          high: 0.004,
          out: 0.012,
          off: 0.004,
          tip: 1,
        ),
        LowChunk(
          158,
          1.07,
          160,
          0.3,
          wide: 0.09,
          high: 0.004,
          out: 0.012,
          off: 0.006,
          tip: 1,
        ),
        LowChunk(
          -158,
          1.07,
          -160,
          0.3,
          wide: 0.09,
          high: 0.004,
          out: 0.012,
          off: 0.006,
          tip: 1,
        ),
      ],
    ),
    const LowHairLook(LowStrands.soft, cut: 0.22, short: _short, part: 0),
    0xFF7A5A36,
  ),
  _hair(
    'low_hair_cards_layered',
    'Layered, to the shoulders',
    const LowHair(
      ends: [..._curtain, 60, 0.1, 75, 0.0, 90, -0.05, 120, -0.1, 180, -0.12],
      full: [0, 0.01, 60, 0.014, 180, 0.016],
      ragged: 0,
      thin: 0.3,
      rows: 5,
      chunks: [
        LowChunk(
          52,
          1.05,
          58,
          -0.12,
          wide: 0.07,
          high: 0.004,
          out: 0.004,
          off: 0.003,
          tip: 1,
        ),
        LowChunk(
          -52,
          1.05,
          -58,
          -0.12,
          wide: 0.07,
          high: 0.004,
          out: 0.004,
          off: 0.003,
          tip: 1,
        ),
        LowChunk(
          78,
          1.07,
          80,
          -0.2,
          wide: 0.08,
          high: 0.004,
          out: 0.008,
          off: 0.004,
          tip: 1,
        ),
        LowChunk(
          -78,
          1.07,
          -80,
          -0.2,
          wide: 0.08,
          high: 0.004,
          out: 0.008,
          off: 0.004,
          tip: 1,
        ),
        LowChunk(
          104,
          1.07,
          106,
          -0.26,
          wide: 0.085,
          high: 0.004,
          out: 0.012,
          off: 0.004,
          tip: 1,
        ),
        LowChunk(
          -104,
          1.07,
          -106,
          -0.26,
          wide: 0.085,
          high: 0.004,
          out: 0.012,
          off: 0.004,
          tip: 1,
        ),
        LowChunk(
          132,
          1.07,
          134,
          -0.32,
          wide: 0.09,
          high: 0.004,
          out: 0.014,
          off: 0.005,
          tip: 1,
        ),
        LowChunk(
          -132,
          1.07,
          -134,
          -0.32,
          wide: 0.09,
          high: 0.004,
          out: 0.014,
          off: 0.005,
          tip: 1,
        ),
        LowChunk(
          160,
          1.07,
          160,
          -0.36,
          wide: 0.09,
          high: 0.004,
          out: 0.014,
          off: 0.004,
          tip: 1,
        ),
        LowChunk(
          -160,
          1.07,
          -160,
          -0.36,
          wide: 0.09,
          high: 0.004,
          out: 0.014,
          off: 0.004,
          tip: 1,
        ),
      ],
    ),
    const LowHairLook(LowStrands.soft, cut: 0.18, part: 0),
    0xFFB98A52,
  ),
  // D: few big flat faces and a small picture.
  _hair(
    'low_hair_block_part',
    'Blocky, side parting',
    const LowHair(
      ends: [0, 0.78, 30, 0.76, 60, 0.68, 90, 0.6, 120, 0.46, 180, 0.34],
      full: [0, 0.026, 60, 0.02, 180, 0.022],
      lift: 0.02,
      ragged: 0,
      thin: 0.2,
      rows: 3,
      cols: 12,
      crown: 2,
      ears: true,
    ),
    const LowHairLook(
      LowStrands.soft,
      part: 0.03,
      short: _short,
      texels: 64,
      tones: 0,
    ),
    0xFF2E2420,
  ),
  _hair(
    'low_hair_block_bob',
    'Blocky bob',
    const LowHair(
      ends: [0, 0.68, 30, 0.64, 45, 0.4, 60, 0.1, 90, 0.06, 180, 0.04],
      full: [0, 0.024, 60, 0.03, 180, 0.032],
      lift: 0.02,
      ragged: 0,
      thin: 0.1,
      rows: 4,
      cols: 12,
      crown: 2,
    ),
    const LowHairLook(LowStrands.soft, texels: 64, tones: 0),
    0xFF8A3A22,
  ),
  // ------------------------------------------------------------ parted
  // One smooth shape; strands drawn falling from a parting, ends cut loose.
  _hair(
    'low_hair_fall_bob',
    'Bob, side parting',
    const LowHair(
      ends: [
        -180, -0.2, -120, -0.2, -90, -0.2, -75, -0.2, -62, -0.18, -52, -0.1, //
        -42, 0.12, -30, 0.4, -15, 0.52, 0, 0.62, 14, 0.74, 26, 0.84, //
        34, 0.62, 42, 0.14, 52, -0.1, 62, -0.18, 75, -0.2, 90, -0.2, //
        120, -0.2, 180, -0.2,
      ],
      full: [0, 0.02, 45, 0.026, 80, 0.036, 180, 0.034],
      lift: 0.03,
      ragged: 0.02,
      thin: 0.35,
      rows: 7,
      cols: 32,
    ),
    const LowHairLook(LowStrands.fall, part: 0.03, cut: 0.2, sweep: 90),
    0xFF5A3A28,
  ),
  _hair(
    'low_hair_fall_long',
    'Long and straight, swept fringe',
    const LowHair(
      ends: [
        -180, -1.3, -120, -1.25, -105, -1.0, -90, -0.45, -75, -1.0, //
        -62, -0.9, -52, -0.5, -42, 0.1, -30, 0.4, -15, 0.52, 0, 0.62, //
        14, 0.74, 26, 0.84, 34, 0.62, 42, 0.1, 52, -0.5, 62, -0.9, //
        75, -1.0, 90, -0.45, 105, -1.0, 120, -1.25, 180, -1.3,
      ],
      full: [0, 0.018, 45, 0.022, 80, 0.028, 180, 0.028],
      lift: 0.02,
      ragged: 0.03,
      thin: 0.4,
      rows: 10,
    ),
    const LowHairLook(LowStrands.fall, part: 0.03, cut: 0.3, sweep: 90),
    0xFFB09468,
  ),
  _hair(
    'low_hair_fall_choppy',
    'Short and choppy, loose fringe',
    const LowHair(
      ends: [
        -180, -0.08, -140, 0.0, -110, 0.16, -88, 0.3, -70, 0.1, -56, 0.06, //
        -44, 0.34, -30, 0.5, -14, 0.56, 0, 0.5, 14, 0.58, 30, 0.6, //
        44, 0.4, 56, 0.1, 70, 0.14, 88, 0.3, 110, 0.16, 140, 0.0, 180, -0.08,
      ],
      full: [0, 0.02, 45, 0.022, 80, 0.026, 180, 0.024],
      lift: 0.03,
      ragged: 0.12,
      thin: 0.6,
      rows: 6,
      cols: 32,
    ),
    const LowHairLook(LowStrands.fall, cut: 0.5, sweep: 60, wisp: 0.75),
    0xFF1E1A1C,
  ),
  _hair(
    'low_hair_fall_short',
    'Short, textured top',
    const LowHair(
      ends: [
        -180, 0.42, -130, 0.5, -95, 0.62, -70, 0.66, -55, 0.72, -40, 0.86, //
        0, 0.86, 40, 0.86, 55, 0.72, 70, 0.66, 95, 0.62, 130, 0.5, 180, 0.42,
      ],
      full: [0, 0.016, 50, 0.01, 90, 0.006, 180, 0.007],
      lift: 0.02,
      ragged: 0.03,
      thin: 0.9,
      rows: 5,
      cols: 32,
      ears: true,
    ),
    const LowHairLook(
      LowStrands.fall,
      part: 0.035,
      cut: 0.16,
      sweep: 90,
      short: _short,
    ),
    0xFF3A2A20,
  ),
];
