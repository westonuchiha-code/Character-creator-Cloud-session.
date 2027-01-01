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
];
