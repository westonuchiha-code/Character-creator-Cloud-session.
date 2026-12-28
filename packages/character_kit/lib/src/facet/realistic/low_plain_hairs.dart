// Plain haircuts for the low-poly figures (`ps2_plain_hair.dart`): a close
// base and a few flat strips each, every one with a painted picture of its
// own ([LowHairPictures], the haircut's id) on the one shared layout.
import '../parts.dart';
import 'low_hairs.dart' show lowHairColours;
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

LowPart _cut(
  String id,
  List<double> ends,
  int colour,
  LowPlain plain, {
  bool ears = false,
  List<double>? short,
  bool fade = false,
}) => LowPart(
  id: id,
  slot: PartSlot.hair,
  label: plain.label,
  cut: LowHairCut(LowHair(ends: ends, ragged: 0, ears: ears, plain: plain)),
  paint: LowHairPaint(
    LowHairLook(LowStrands.soft, short: short, fade: fade, picture: id),
  ),
  own: {ColorChannel.hair: colour},
  names: const {},
  colorways: [
    for (final (name, a, _) in lowHairColours)
      Colorway(name, {ColorChannel.hair: a}),
  ],
);

// How low hair cut short on the head itself goes.
const _close = [
  0.0, 0.845, 45.0, 0.8, 60.0, 0.72, 70.0, 0.5, 80.0, 0.46, 88.0, 0.58, //
  104.0, 0.52, 125.0, 0.28, 180.0, 0.18,
];

final lowPlainHairs = <LowPart>[
  _cut(
    'low_hair_plain_bob',
    const [
      0,
      0.845,
      46,
      0.8,
      50,
      0.02,
      65,
      -0.03,
      90,
      -0.04,
      120,
      -0.05,
      150,
      -0.07,
      180,
      -0.08, //
    ],
    0xFF5A3A28,
    const LowPlain(
      label: 'Parted bob, chin length',
      part: 13,
      rootFront: 0.845,
      open: 50,
      full: [0, 0.01, 60, 0.011, 90, 0.015, 140, 0.017, 180, 0.018],
      top: 0.013,
      tuck: 0.5,
      cut: 0.05,
      strips: [
        LowStrip(
          0,
          'Fringe, swept across',
          [
            (8, 0.87), (-14, 0.82), (-36, 0.68), (-50, 0.45), (-55, 0.16), //
          ],
          wide: 0.052,
          off: 0.004,
          tip: 0.5,
        ),
        LowStrip(
          1,
          'Lock beside the parting',
          [
            (18, 0.88), (36, 0.79), (50, 0.58), (56, 0.3), (55, 0.04), //
          ],
          wide: 0.044,
          off: 0.004,
          tip: 0.5,
        ),
        LowStrip(
          3,
          'Side locks',
          [
            (74, 0.92), (74, 0.6), (73, 0.3), (71, -0.04), //
          ],
          wide: 0.052,
          off: 0.004,
          tip: 0.85,
          both: true,
        ),
        LowStrip(
          5,
          'Back locks',
          [
            (128, 0.92), (130, 0.55), (132, 0.2), (133, -0.07), //
          ],
          wide: 0.062,
          off: 0.004,
          tip: 0.9,
          both: true,
        ),
      ],
    ),
  ),
  _cut(
    'low_hair_plain_long_fringe',
    const [
      0, 0.845, 46, 0.8, 50, 0.3, 62, 0.1, 76, -0.06, 90, -0.2, 98, -0.7, //
      108, -1, 130, -1.2, 180, -1.25,
    ],
    0xFFB09468,
    const LowPlain(
      label: 'Long and straight, side fringe',
      part: 13,
      rootFront: 0.845,
      open: 50,
      full: [0, 0.01, 60, 0.01, 90, 0.013, 140, 0.016, 180, 0.016],
      top: 0.013,
      tuck: 0.6,
      back: true,
      rows: 11,
      cols: 26,
      cut: 0.05,
      strips: [
        LowStrip(
          0,
          'Fringe over the brow',
          [
            (12, 0.87), (-4, 0.77), (-22, 0.64), (-42, 0.5), (-56, 0.3), //
          ],
          wide: 0.056,
          off: 0.006,
          tip: 0.55,
        ),
        LowStrip(
          1,
          'Fringe, second layer',
          [
            (6, 0.88), (-20, 0.8), (-42, 0.62), (-54, 0.38), (-56, 0.12), //
          ],
          wide: 0.05,
          off: 0.004,
          tip: 0.5,
        ),
        LowStrip(
          2,
          'Lock beside the parting',
          [
            (18, 0.88), (38, 0.77), (52, 0.55), (57, 0.25), (56, 0), //
          ],
          wide: 0.044,
          off: 0.004,
          tip: 0.5,
        ),
        LowStrip(
          3,
          'Long front locks',
          [
            (70, 0.85), (70, 0.4), (67, 0), (57, -0.32), (52, -0.6), //
          ],
          wide: 0.056,
          off: 0.004,
          tip: 0.75,
          both: true,
        ),
        LowStrip(
          4,
          'Behind the ears',
          [
            (100, 0.8), (104, 0.35), (112, -0.25), (120, -0.98), //
          ],
          wide: 0.06,
          off: 0.003,
          tip: 0.8,
          both: true,
        ),
        LowStrip(
          5,
          'Back locks',
          [
            (135, 0.7), (137, 0.2), (142, -0.6), (146, -1.27), //
          ],
          wide: 0.075,
          off: 0.006,
          tip: 0.85,
          both: true,
        ),
      ],
    ),
  ),
  _cut(
    'low_hair_plain_long_middle',
    const [
      0, 0.845, 48, 0.8, 52, 0.3, 64, 0.1, 76, -0.06, 90, -0.2, 98, -0.6, //
      108, -0.8, 130, -0.95, 180, -1,
    ],
    0xFF3A2418,
    const LowPlain(
      label: 'Long, middle parting',
      rootFront: 0.845,
      open: 52,
      full: [0, 0.01, 60, 0.01, 90, 0.013, 140, 0.016, 180, 0.016],
      top: 0.012,
      tuck: 0.6,
      back: true,
      rows: 11,
      cols: 26,
      cut: 0.05,
      strips: [
        LowStrip(
          0,
          'Locks from the parting',
          [
            (6, 0.87), (28, 0.81), (48, 0.62), (58, 0.3), (58, -0.08), //
          ],
          wide: 0.05,
          off: 0.004,
          tip: 0.55,
          both: true,
        ),
        LowStrip(
          3,
          'Long front locks',
          [
            (70, 0.85), (70, 0.4), (67, 0), (57, -0.28), (52, -0.5), //
          ],
          wide: 0.058,
          off: 0.004,
          tip: 0.75,
          both: true,
        ),
        LowStrip(
          4,
          'Behind the ears',
          [
            (100, 0.8), (104, 0.35), (112, -0.2), (120, -0.8), //
          ],
          wide: 0.06,
          off: 0.003,
          tip: 0.8,
          both: true,
        ),
        LowStrip(
          5,
          'Back locks',
          [
            (135, 0.7), (137, 0.2), (142, -0.4), (146, -1.02), //
          ],
          wide: 0.075,
          off: 0.006,
          tip: 0.85,
          both: true,
        ),
      ],
    ),
  ),
  _cut(
    'low_hair_plain_choppy',
    const [
      0, 0.7, 20, 0.68, 38, 0.56, 52, 0.32, 64, 0.24, 80, 0.27, 100, 0.22, //
      130, 0.06, 180, -0.06,
    ],
    0xFF1E1A1C,
    const LowPlain(
      label: 'Short and choppy, loose fringe',
      part: -6,
      rootBack: 108,
      full: [0, 0.011, 60, 0.012, 100, 0.015, 180, 0.016],
      top: 0.017,
      thin: 0.35,
      tuck: 0.9,
      brow: 0.4,
      cut: 0.07,
      strips: [
        LowStrip(
          0,
          'Fringe, long piece',
          [
            (-14, 0.97), (2, 0.85), (20, 0.67), (34, 0.5), //
          ],
          wide: 0.056,
          off: 0.005,
          tip: 0.6,
        ),
        LowStrip(
          1,
          'Fringe, middle piece',
          [
            (-18, 0.97), (-14, 0.84), (-7, 0.69), (0, 0.58), //
          ],
          wide: 0.054,
          off: 0.004,
          tip: 0.6,
        ),
        LowStrip(
          2,
          'Fringe, side piece',
          [
            (-24, 0.97), (-30, 0.84), (-40, 0.64), (-50, 0.42), //
          ],
          wide: 0.056,
          off: 0.005,
          tip: 0.6,
        ),
        LowStrip(
          3,
          'In front of the ears',
          [
            (60, 0.93), (61, 0.62), (63, 0.35), (63, 0.12), //
          ],
          wide: 0.044,
          off: 0.003,
          tip: 0.6,
          both: true,
        ),
        LowStrip(
          4,
          'Over the ears',
          [
            (88, 0.95), (91, 0.7), (95, 0.43), (99, 0.17), //
          ],
          wide: 0.062,
          off: 0.004,
          tip: 0.7,
          out: 0.002,
          both: true,
        ),
        LowStrip(
          5,
          'Nape',
          [
            (140, 0.8), (142, 0.5), (143, 0.2), (144, -0.08), //
          ],
          wide: 0.064,
          off: 0.003,
          tip: 0.7,
          both: true,
        ),
      ],
    ),
  ),
  _cut(
    'low_hair_plain_pixie',
    const [
      0, 0.79, 25, 0.77, 45, 0.7, 60, 0.56, 72, 0.44, 82, 0.5, 92, 0.6, //
      108, 0.5, 130, 0.24, 180, 0.08,
    ],
    0xFFA9502A,
    ears: true,
    short: _close,
    const LowPlain(
      label: 'Pixie',
      part: 18,
      rootBack: 105,
      full: [0, 0.009, 60, 0.008, 90, 0.008, 140, 0.011, 180, 0.01],
      top: 0.018,
      thin: 0.8,
      tuck: 1,
      brow: 0.5,
      cut: 0.05,
      strips: [
        LowStrip(
          0,
          'Fringe, swept to the side',
          [
            (22, 0.95), (4, 0.87), (-18, 0.78), (-40, 0.66), //
          ],
          wide: 0.046,
          off: 0.006,
          tip: 0.35,
          out: 0.003,
        ),
        LowStrip(
          1,
          'Fringe, front piece',
          [
            (30, 0.94), (20, 0.86), (4, 0.78), (-10, 0.71), //
          ],
          wide: 0.036,
          off: 0.005,
          tip: 0.3,
          out: 0.003,
        ),
        LowStrip(
          2,
          'Top, pushed over',
          [
            (0, 0.97), (-32, 0.92), (-52, 0.8), (-64, 0.62), //
          ],
          wide: 0.05,
          off: 0.005,
          tip: 0.35,
        ),
        LowStrip(
          3,
          'In front of the ears',
          [
            (62, 0.8), (65, 0.65), (69, 0.5), (71, 0.38), //
          ],
          wide: 0.026,
          off: 0.002,
          tip: 0.4,
          both: true,
        ),
      ],
    ),
  ),
  _cut(
    'low_hair_plain_short_top',
    const [
      0, 0.825, 35, 0.825, 50, 0.79, 65, 0.7, 90, 0.64, 130, 0.54, //
      180, 0.45,
    ],
    0xFF3A2A20,
    ears: true,
    short: _close,
    fade: true,
    const LowPlain(
      label: 'Short, textured top, faded sides',
      rootBack: 112,
      full: [0, 0.006, 90, 0.004, 180, 0.005],
      top: 0.016,
      thin: 1,
      brow: 0.7,
      rows: 9,
      cut: 0.055,
      strips: [
        LowStrip(
          0,
          'Front, pushed to one side',
          [
            (20, 0.97), (8, 0.93), (-2, 0.88), (-12, 0.835), //
          ],
          wide: 0.064,
          off: 0.0065,
          tip: 0.7,
          out: 0.002,
        ),
        LowStrip(
          1,
          'Front, other piece',
          [
            (56, 0.96), (42, 0.92), (30, 0.88), (20, 0.85), //
          ],
          wide: 0.05,
          off: 0.0065,
          tip: 0.7,
          out: 0.001,
        ),
        LowStrip(
          2,
          'Front corner',
          [
            (-22, 0.97), (-28, 0.92), (-34, 0.87), (-41, 0.815), //
          ],
          wide: 0.05,
          off: 0.0065,
          tip: 0.7,
          out: 0.001,
        ),
      ],
    ),
  ),
  _cut(
    'low_hair_plain_medium',
    const [
      0,
      0.85,
      40,
      0.8,
      44,
      0.5,
      58,
      0.34,
      75,
      0.27,
      95,
      0.24,
      120,
      0.12,
      150,
      0.03,
      180,
      0, //
    ],
    0xFF4A3424,
    const LowPlain(
      label: 'Medium, parted, over the ears',
      part: -10,
      rootFront: 0.85,
      open: 44,
      full: [0, 0.009, 60, 0.008, 90, 0.011, 140, 0.013, 180, 0.012],
      top: 0.014,
      thin: 0.45,
      tuck: 0.9,
      brow: 0.35,
      cut: 0.06,
      strips: [
        LowStrip(
          0,
          'Front, falling to one side',
          [
            (-6, 0.89), (16, 0.84), (36, 0.7), (50, 0.5), (55, 0.3), //
          ],
          wide: 0.05,
          off: 0.005,
          tip: 0.4,
          out: 0.003,
        ),
        LowStrip(
          1,
          'Front, other side',
          [
            (-16, 0.89), (-34, 0.8), (-48, 0.62), (-55, 0.42), //
          ],
          wide: 0.046,
          off: 0.005,
          tip: 0.4,
          out: 0.003,
        ),
        LowStrip(
          3,
          'Over the ears',
          [
            (78, 0.92), (80, 0.7), (82, 0.45), (84, 0.2), //
          ],
          wide: 0.054,
          off: 0.005,
          tip: 0.45,
          both: true,
        ),
        LowStrip(
          5,
          'Nape',
          [
            (135, 0.8), (137, 0.5), (139, 0.2), (141, -0.03), //
          ],
          wide: 0.06,
          off: 0.004,
          tip: 0.45,
          both: true,
        ),
      ],
    ),
  ),
  _cut(
    'low_hair_plain_buzz',
    const [
      0, 0.84, 30, 0.835, 48, 0.8, 60, 0.73, 68, 0.66, 74, 0.5, 82, 0.47, //
      89, 0.6, 104, 0.54, 125, 0.32, 180, 0.22,
    ],
    0xFF2A2020,
    ears: true,
    short: _close,
    const LowPlain(
      label: 'Close crop, on the head',
      rootBack: 105,
      full: [0, 0.0022, 180, 0.0022],
      top: 0.003,
      thin: 1,
      tuck: 1,
      brow: 1,
      cut: 0,
    ),
  ),
];
