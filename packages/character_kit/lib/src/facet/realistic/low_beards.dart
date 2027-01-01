// The beards with a shape of their own, for every face (`ps2_beard.dart`).
// The short ones painted on the face are `RBeard`'s.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _ways = [
  Colorway('Jet', {ColorChannel.beard: 0xFF1B1716}),
  Colorway('Chestnut', {ColorChannel.beard: 0xFF5A3420}),
  Colorway('Copper', {ColorChannel.beard: 0xFFB0562A}),
  Colorway('Straw', {ColorChannel.beard: 0xFFC9A15E}),
  Colorway('Steel grey', {ColorChannel.beard: 0xFF8B8C8E}),
  Colorway('White', {ColorChannel.beard: 0xFFE4E1DA}),
  Colorway('Electric blue', {ColorChannel.beard: 0xFF2F6BE0}),
];

LowPart _beard(
  String id,
  String label,
  LowBeard shape,
  LowBeardLook look, {
  int? tie,
}) => LowPart(
  id: id,
  slot: PartSlot.beard,
  label: label,
  cut: LowBeardCut(shape),
  paint: LowBeardPaint(look),
  // (Until one is chosen it is the hair's own colour.)
  own: {ColorChannel.beard: 0xFF33201A, ColorChannel.beardTie: ?tie},
  names: const {ColorChannel.beardTie: 'Ties'},
  colorways: _ways,
);

final lowBeards = <LowPart>[
  _beard(
    'low_beard_short',
    'Short full beard',
    const LowBeard(
      end: [0, -0.07, 25, -0.05, 45, -0.015, 70, 0.03, 90, 0.12],
      full: [0, 0.012, 30, 0.012, 60, 0.011, 80, 0.007, 90, 0.002],
      wide: [-0.3, 0.05, 0, 0.066],
      down: 2,
      cut: 0.1,
    ),
    const LowBeardLook(strands: 0.9),
  ),
  _beard(
    'low_beard_big',
    'Big full beard',
    const LowBeard(
      end: [0, -0.46, 20, -0.44, 40, -0.35, 60, -0.2, 78, -0.04, 90, 0.08],
      full: [0, 0.024, 30, 0.024, 55, 0.022, 75, 0.014, 90, 0.003],
      wide: [-0.46, 0.078, -0.3, 0.1, -0.12, 0.106, 0, 0.1],
      deep: 0.8,
      out: 0.01,
      cut: 0.09,
    ),
    const LowBeardLook(strands: 1, waves: 1.5, sway: 0.01),
  ),
  _beard(
    'low_beard_long',
    'Long beard',
    const LowBeard(
      end: [
        0, -1.55, 12, -1.5, 25, -1.28, 38, -0.95, 52, -0.55, 66, -0.22, //
        79, -0.04, 90, 0.08,
      ],
      full: [0, 0.02, 30, 0.019, 55, 0.016, 75, 0.01, 90, 0.002],
      wide: [-1.55, 0.06, -1.1, 0.088, -0.5, 0.104, -0.12, 0.104, 0, 0.098],
      deep: 0.6,
      out: 0.006,
      down: 8,
      wave: 0.003,
      waves: 2.2,
      cut: 0.1,
    ),
    const LowBeardLook(strands: 1, waves: 5, sway: 0.014),
  ),
  _beard(
    'low_beard_braided',
    'Long beard, one braid',
    const LowBeard(
      end: [0, -0.5, 20, -0.46, 40, -0.34, 60, -0.2, 78, -0.04, 90, 0.08],
      full: [0, 0.02, 30, 0.019, 55, 0.016, 75, 0.01, 90, 0.002],
      wide: [-0.5, 0.018, -0.4, 0.05, -0.26, 0.086, -0.12, 0.102, 0, 0.098],
      deep: 0.7,
      out: 0.006,
      cut: 0.03,
      tails: [
        LowBeardTail(
          from: -0.42,
          to: -1.45,
          thick: 0.02,
          tip: 0.62,
          lumps: 6,
          ties: [0.03, 1],
          brush: 0.16,
        ),
      ],
    ),
    const LowBeardLook(strands: 1, waves: 1.2, sway: 0.008, braid: 6),
    tie: 0xFFB9862F,
  ),
  _beard(
    'low_beard_pointed',
    'Sharp pointed beard',
    const LowBeard(
      end: [
        0, -0.5, 12, -0.45, 25, -0.34, 40, -0.2, 58, -0.08, 75, 0.0, //
        90, 0.1,
      ],
      full: [0, 0.018, 30, 0.017, 55, 0.014, 75, 0.008, 90, 0.002],
      wide: [-0.5, 0.03, -0.3, 0.058, -0.12, 0.078, 0, 0.084],
      deep: 0.9,
      out: 0.016,
      cut: 0.03,
    ),
    const LowBeardLook(strands: 0.9, waves: 0.5, sway: 0.006),
  ),
  _beard(
    'low_beard_square',
    'Square-cut beard',
    const LowBeard(
      end: [0, -0.52, 30, -0.52, 52, -0.5, 66, -0.34, 78, -0.06, 90, 0.08],
      full: [0, 0.02, 30, 0.021, 55, 0.02, 75, 0.012, 90, 0.002],
      wide: [-0.52, 0.096, -0.3, 0.1, -0.12, 0.1, 0, 0.096],
      deep: 0.6,
      out: 0.006,
      cut: 0.015,
    ),
    const LowBeardLook(strands: 1),
  ),
  _beard(
    'low_beard_curly',
    'Round curly beard',
    const LowBeard(
      end: [0, -0.3, 25, -0.28, 45, -0.21, 62, -0.1, 78, 0.0, 90, 0.1],
      full: [0, 0.026, 30, 0.027, 55, 0.026, 75, 0.018, 90, 0.004],
      wide: [-0.3, 0.07, -0.18, 0.096, -0.05, 0.106, 0, 0.104],
      deep: 0.85,
      out: 0.008,
      down: 4,
      cut: 0.05,
    ),
    const LowBeardLook(curls: 1),
  ),
  _beard(
    'low_beard_wavy',
    'Very long wavy beard',
    const LowBeard(
      end: [
        0, -2.05, 12, -1.95, 25, -1.6, 38, -1.15, 52, -0.68, 66, -0.28, //
        79, -0.05, 90, 0.08,
      ],
      full: [0, 0.022, 30, 0.022, 55, 0.019, 75, 0.012, 90, 0.002],
      wide: [
        -2.05, 0.055, -1.5, 0.09, -0.9, 0.112, -0.4, 0.114, -0.12, 0.11, //
        0, 0.102,
      ],
      deep: 0.6,
      out: 0.006,
      down: 10,
      wave: 0.004,
      waves: 2.4,
      cut: 0.14,
    ),
    const LowBeardLook(strands: 1, waves: 6, sway: 0.016),
  ),
  _beard(
    'low_beard_forked',
    'Forked beard',
    const LowBeard(
      end: [
        0, -0.36, 11, -0.52, 22, -0.84, 34, -0.95, 46, -0.68, 60, -0.3, //
        78, -0.04, 90, 0.08,
      ],
      full: [0, 0.019, 30, 0.021, 55, 0.017, 75, 0.01, 90, 0.002],
      wide: [-0.95, 0.1, -0.5, 0.104, -0.12, 0.104, 0, 0.098],
      deep: 0.6,
      out: 0.006,
      down: 7,
      cut: 0.05,
    ),
    const LowBeardLook(strands: 1, waves: 1.6, sway: 0.01),
  ),
  _beard(
    'low_beard_two_braids',
    'Long beard, two braids',
    const LowBeard(
      end: [
        0, -0.2, 11, -0.3, 22, -0.47, 34, -0.56, 46, -0.44, 60, -0.24, //
        78, -0.04, 90, 0.08,
      ],
      full: [0, 0.02, 30, 0.02, 55, 0.016, 75, 0.01, 90, 0.002],
      wide: [-0.56, 0.072, -0.3, 0.092, -0.12, 0.102, 0, 0.098],
      deep: 0.65,
      out: 0.006,
      down: 3,
      cut: 0.02,
      tails: [
        LowBeardTail(
          x: 0.038,
          from: -0.44,
          to: -1.3,
          thick: 0.016,
          tip: 0.66,
          lumps: 5,
          ties: [0.03, 1],
          brush: 0.16,
        ),
      ],
    ),
    const LowBeardLook(strands: 1, waves: 1.2, sway: 0.008, braid: 5),
    tie: 0xFF9AA3AD,
  ),
  _beard(
    'low_beard_tied',
    'Long beard, three ties',
    const LowBeard(
      end: [0, -0.46, 20, -0.43, 40, -0.33, 60, -0.2, 78, -0.04, 90, 0.08],
      full: [0, 0.02, 30, 0.019, 55, 0.016, 75, 0.01, 90, 0.002],
      wide: [-0.46, 0.024, -0.36, 0.056, -0.24, 0.088, -0.12, 0.102, 0, 0.098],
      deep: 0.7,
      out: 0.006,
      cut: 0.03,
      tails: [
        LowBeardTail(
          from: -0.38,
          to: -1.3,
          thick: 0.027,
          tip: 0.7,
          ties: [0.03, 0.5, 1],
          brush: 0.2,
        ),
      ],
    ),
    const LowBeardLook(strands: 1, waves: 1, sway: 0.008),
    tie: 0xFF9C2B2B,
  ),
  _beard(
    'low_beard_goatee',
    'Long goatee',
    const LowBeard(
      sides: 36,
      line: _chin,
      end: [0, -0.62, 8, -0.54, 16, -0.36, 25, -0.16, 32, -0.03, 36, 0.03],
      full: [0, 0.014, 18, 0.013, 30, 0.006, 36, 0.001],
      wide: [-0.62, 0.014, -0.35, 0.032, -0.12, 0.044, 0, 0.05],
      deep: 0.8,
      out: 0.006,
      cut: 0.06,
    ),
    const LowBeardLook(strands: 0.9, waves: 0.8, sway: 0.01),
  ),
  _beard(
    'low_beard_chin_braid',
    'Chin braid',
    const LowBeard(
      sides: 36,
      line: _chin,
      end: [0, -0.24, 8, -0.22, 16, -0.14, 25, -0.06, 32, 0.0, 36, 0.03],
      full: [0, 0.013, 18, 0.012, 30, 0.006, 36, 0.001],
      wide: [-0.24, 0.016, -0.14, 0.032, 0, 0.048],
      deep: 0.8,
      out: 0.004,
      down: 3,
      cut: 0.02,
      tails: [
        LowBeardTail(
          from: -0.18,
          to: -1.05,
          thick: 0.014,
          tip: 0.66,
          lumps: 6,
          ties: [0.03, 1],
          brush: 0.16,
        ),
      ],
    ),
    const LowBeardLook(strands: 0.9, braid: 6),
    tie: 0xFF2FA39A,
  ),
];

/// Where a beard on the chin alone begins: under the lip, then down to the
/// jaw below the corners of the mouth.
const _chin = <double>[0, 0.083, 11, 0.084, 18, 0.088, 26, 0.085, 36, 0.06];
