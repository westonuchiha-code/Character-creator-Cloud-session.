// A blast that runs along a row of squares, seen from above and laid flat
// on the ground: a centre, an arm and an end, each one metre square. The
// arm's pattern of flames repeats every metre, the centre is that pattern
// run out of its middle four ways, and the end is it running out: so
// wherever two of them meet, the flames on both sides are the same ones at
// every moment. Started together, any cross of them is one fire.
//
// Everything is drawn in hard discs placed one by one: no chance in it,
// which would differ from piece to piece.
part of 'shooting.dart';

/// How long the fire lasts, in seconds, and how far its flames run
/// outward in that time, in metres.
const _rowLife = 0.47, _rowRun = 0.22;

/// One flame of the pattern: where, how big (metres), whether it is a lick
/// (drawn out long on its way; all of them run outward), and how much of
/// its layer's time it burns.
typedef _RowFlame = (double x, double y, double r, bool lick, double lasts);

const _rowRim = [Key(0, 0xFFA82018), Key(0.5, 0xFF8C1A1C), Key(1, 0xFF5A1420)];
const _rowOuter = [
  Key(0, 0xFFFF7A18),
  Key(0.55, 0xFFF25A14),
  Key(1, 0xFFC83414),
];
const _rowInner = [
  Key(0, 0xFFFFDC68),
  Key(0.55, 0xFFFFB428),
  Key(1, 0xFFFF7C18),
];
const _rowHeart = [
  Key(0, 0xFFFFFFFF),
  Key(0.6, 0xFFFFF8D0),
  Key(1, 0xFFFFD860),
];

/// The stream down the middle of one metre of the arm: x 0 to 1 from the
/// square's left edge. It thins unevenly, so it breaks up as it goes.
const _rowStream = <_RowFlame>[
  (0, 0, 0.32, false, 0.94),
  (0.17, 0.05, 0.27, false, 0.76),
  (0.34, 0.03, 0.33, false, 1),
  (0.5, -0.05, 0.28, false, 0.8),
  (0.67, -0.03, 0.335, false, 0.97),
  (0.84, 0.03, 0.27, false, 0.72),
];

/// The licks swept along its two sides, by turns.
const _rowLicks = <_RowFlame>[
  (0.14, 0.29, 0.15, true, 0.92),
  (0.56, 0.32, 0.125, true, 0.78),
  (0.8, 0.26, 0.115, true, 1),
  (0.02, -0.27, 0.115, true, 0.8),
  (0.35, -0.3, 0.145, true, 1),
  (0.72, -0.31, 0.125, true, 0.86),
];

/// The hot streaks in it.
const _rowStreaks = <_RowFlame>[
  (0.08, 0.05, 0.085, true, 1),
  (0.33, -0.06, 0.095, true, 0.9),
  (0.6, 0.055, 0.09, true, 1),
  (0.84, -0.05, 0.08, true, 0.85),
];

/// The flames of [metre] repeated along x, those from [from] to [to]
/// (metres from the square's middle).
List<_RowFlame> _along(List<_RowFlame> metre, double from, double to) => [
  for (var k = -2; k <= 2; k++)
    for (final (x, y, r, lick, lasts) in metre)
      if (x + k - 0.5 >= from && x + k - 0.5 <= to)
        (x + k - 0.5, y, r, lick, lasts),
];

/// [flames] in one colour, their size [k] times and [by] metres more,
/// drawn in to the middle line [k] times too, out by [life] seconds; the
/// hotter a layer, the sooner it is gone. [ways]: once for each of so many
/// quarter turns.
List<Emitter> _rowLayer(
  List<_RowFlame> flames,
  List<Key<int>> colour,
  int ways, {
  required double life,
  double k = 1,
  double by = 0,
}) => [
  for (var q = 0; q < ways; q++)
    for (final (x, y0, r, lick, lasts) in flames)
      () {
        final y = y0 * k;
        final (px, py) = switch (q) {
          0 => (x, y),
          1 => (-y, x),
          2 => (-x, -y),
          _ => (y, -x),
        };
        final s = r * k + by, own = life * lasts;
        return Emitter(
          burst: 1,
          lifeMin: own,
          lifeMax: own,
          offsetX: px,
          offsetY: py,
          speedMin: _rowRun / _rowLife,
          speedMax: _rowRun / _rowLife,
          direction: q * 90,
          stretch: lick ? 2.6 : 0.9,
          size: [
            Key(0, s * 0.66),
            Key(0.04 / own, s),
            Key(0.45, s * 0.97),
            Key(0.75, s * 0.66),
            Key(1, s * 0.05),
          ],
          colour: colour,
          homeTint: _gunGold,
        );
      }(),
];

/// The few wisps left as it goes out, well inside the square.
List<Emitter> _rowWisps(List<(double, double)> at) => [
  for (final (x, y) in at)
    Emitter(
      burst: 1,
      burstAt: 0.25,
      lifeMin: 0.2,
      lifeMax: 0.2,
      offsetX: x,
      offsetY: y,
      sprite: SpriteShape.puff,
      size: const [Key(0, 0.05), Key(1, 0.09)],
      colour: const [Key(0, 0x90A89890), Key(1, 0x00706868)],
      ownColour: true,
    ),
];

VfxEffect _rowPiece(
  String name,
  int seed, {
  required List<_RowFlame> stream,
  required List<_RowFlame> licks,
  required List<_RowFlame> streaks,
  required List<(double, double)> wisps,
  int ways = 1,
  double? aim,
}) {
  final body = [...stream, ...licks];
  return VfxEffect(
    name: name,
    frames: 12,
    fps: 24,
    blend: BlendMode.alpha,
    dither: true,
    pixelScale: 1,
    billboardMetres: 1,
    seed: seed,
    tint: _gunGold,
    aimDegrees: aim,
    anchor: 'feet',
    flat: true,
    emitters: [
      ..._rowWisps(wisps),
      ..._rowLayer(body, _rowRim, ways, life: _rowLife, by: 0.01),
      ..._rowLayer(body, _rowOuter, ways, life: 0.43, by: -0.03),
      ..._rowLayer(body, _rowInner, ways, life: 0.38, k: 0.74, by: -0.02),
      ..._rowLayer(stream, _rowHeart, ways, life: 0.24, k: 0.36),
      ..._rowLayer(streaks, _rowHeart, ways, life: 0.34),
    ],
  );
}

/// The middle of a cross: the arms' flames run out of it four ways.
final blastRowCentre = _rowPiece(
  'blast_row_centre',
  931,
  ways: 4,
  stream: [(-0.04, 0, 0.42, false, 0.985), ..._along(_rowStream, 0.1, 0.9)],
  licks: _along(_rowLicks, 0, 0.9),
  streaks: [(0, 0, 0.2, false, 1), ..._along(_rowStreaks, 0.05, 0.9)],
  wisps: const [(0.2, 0.12), (-0.16, 0.2), (-0.1, -0.22)],
);

/// One square of an arm, running to the right: laid end to end they are
/// one fire.
final blastRowArm = _rowPiece(
  'blast_row_arm',
  932,
  aim: 0,
  stream: _along(_rowStream, -0.9, 0.9),
  licks: _along(_rowLicks, -1.1, 0.9),
  streaks: _along(_rowStreaks, -1.1, 0.9),
  wisps: const [(-0.18, 0.16), (0.2, -0.14)],
);

/// The last square of an arm: the fire comes in from the left and ends in
/// tongues.
final blastRowEnd = _rowPiece(
  'blast_row_end',
  933,
  aim: 0,
  stream: [
    ..._along(_rowStream, -0.9, -0.3),
    (-0.16, 0.02, 0.34, false, 0.9),
    (-0.06, -0.02, 0.31, false, 1),
    (0.05, 0.02, 0.22, false, 0.8),
  ],
  licks: [
    ..._along(_rowLicks, -1.1, -0.3),
    (-0.14, 0.31, 0.13, true, 0.9),
    (-0.12, -0.3, 0.14, true, 1),
    (0.04, 0.24, 0.1, true, 0.8),
    (0.07, -0.2, 0.1, true, 0.9),
    (0.13, 0.02, 0.1, true, 1),
  ],
  streaks: [..._along(_rowStreaks, -1.1, -0.1), (0.03, 0.03, 0.08, true, 1)],
  wisps: const [(-0.1, -0.14), (0.12, 0.08)],
);

/// The Row blast group, in the order it is shown.
final rowBlasts = [blastRowCentre, blastRowArm, blastRowEnd];

/// The sides of a [rowBlasts] piece (or one of them recoloured) that the
/// fire runs through, as its frame is drawn, and which way: `out` of the
/// piece or `in`to it. Any `out` meets any `in` of the set. Null for every
/// other effect.
Map<String, String>? rowBlastSides(String name) =>
    name.startsWith(blastRowCentre.name)
    ? const {'right': 'out', 'up': 'out', 'left': 'out', 'down': 'out'}
    : name.startsWith(blastRowArm.name)
    ? const {'left': 'in', 'right': 'out'}
    : name.startsWith(blastRowEnd.name)
    ? const {'left': 'in'}
    : null;
