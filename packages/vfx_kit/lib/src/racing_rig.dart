// Racing rigs: racing.dart's effects laid out on a car, as plain data a
// game rebuilds (the fire rigs' way, fire_rig.dart).
//
// One card stuck on a car reads as a sticker. A rig is several cards at
// depth, each hidden by the car where the car is nearer, in views that
// hold up from every side:
//
//   upright  turned about the vertical to face the camera.
//   axis     turned about its aim (`dir`, from the pivot) to face the
//            camera: a jet of flame, the same all round its aim. It
//            shortens as it points at the camera.
//   side     standing still, upright, along `dir` (the effect's aim
//            along `dir`, its top up): what has an up and a down, and is
//            thrown one way (smoke blown back, spray, sparks). Seen
//            from both sides; edge on it is not seen...
//   end      ...where this one takes over: an upright card of the same
//            thing seen along `dir`, turned to the camera and drawn at
//            cos² of the angle (seen from above) between `dir` and the
//            line from the camera to it: all of it from behind or
//            ahead, none from the side.
//   ground   flat on the ground under its point (a shockwave, a glow, a
//            wake), the frame's right along the seat's x, its top along
//            the seat's z.
//
// What lingers along the car's path is not a card on the car: a rig's
// `trails` name one-shot clumps the game drops in the world at a point
// of the seat every so many metres travelled, and leaves there (the long
// smoke trail behind a drift, the dust behind a car on dirt, a wake).
//
// A card may start late (`delay`, seconds from the rig's start: an
// explosion is a sequence) and fade in (`fadeIn`). A rig with a
// `duration` plays once; its light's `flicker` then plays once too.
//
// Seat space, metres, as the fire rigs': the origin is the seat's
// middle, +x along it to the right, +y up, +z forward along a panel, out
// of a pipe, or the way things are thrown (back along the road, against
// the way the wheel goes). The seats:
//
//   panel   the bonnet (the car file's `fire.seats.engine`).
//   pipe    the exhaust's end, z out of it.
//   under   the road under the engine, x across the car (`width`).
//   tyre    a tyre's patch on the road, z back, x out from the car.
//   scrape  the road under the middle of a dragging edge (a low bumper,
//           a skid plate, a sill), z back, x along the edge (`width`).
//   impact  where a part is struck or torn off, z out of the body.
//   wreck   the ground under the car's middle, z to its nose.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'fire_rig.dart';
import 'racing.dart';

/// How a rig's card faces (see the top of this file).
enum RacingFacing { upright, axis, side, end, ground }

/// One flipbook of a rig.
class RacingCard {
  const RacingCard(
    this.effect, {
    this.x = 0,
    this.y = 0,
    this.z = 0,
    this.scale = 1,
    this.frame = 0,
    this.facing = RacingFacing.upright,
    this.dir,
    this.tint,
    this.delay = 0,
    this.fadeIn = 0,
    this.opacity = 1,
  });

  /// The effect's name (vfx_kit's library; its sidecar says the rest).
  final String effect;

  /// Its pivot, seat space.
  final double x, y, z;

  /// Times the effect's own `billboardMetres`.
  final double scale;

  /// Frames a loop starts ahead by, so the cards do not move as one.
  final int frame;
  final RacingFacing facing;

  /// [RacingFacing.axis], [RacingFacing.side] and [RacingFacing.end]: the
  /// way it points, seat space.
  final List<double>? dir;

  /// Colour to multiply in (0xAARRGGBB).
  final int? tint;

  /// Seconds after the rig starts that it starts, and that it then takes
  /// to fade in.
  final double delay, fadeIn;
  final double opacity;

  Map<String, Object?> toJson() => {
    'effect': effect,
    'at': [_r(x), _r(y), _r(z)],
    'scale': _r(scale),
    'frame': frame,
    'facing': facing.name,
    if (dir != null) 'dir': dir,
    if (tint != null) 'tint': _hex(tint!),
    if (delay != 0) 'delay': _r(delay),
    if (fadeIn != 0) 'fadeIn': _r(fadeIn),
    if (opacity != 1) 'opacity': _r(opacity),
  };

  factory RacingCard.fromJson(Map<String, Object?> j) {
    final at = (j['at'] as List).cast<num>();
    return RacingCard(
      j['effect'] as String,
      x: at[0].toDouble(),
      y: at[1].toDouble(),
      z: at[2].toDouble(),
      scale: (j['scale'] as num).toDouble(),
      frame: (j['frame'] as num).toInt(),
      facing: RacingFacing.values.byName(j['facing'] as String),
      dir: (j['dir'] as List?)?.cast<num>().map((n) => n.toDouble()).toList(),
      tint: j['tint'] == null ? null : _unhex(j['tint'] as String),
      delay: (j['delay'] as num? ?? 0).toDouble(),
      fadeIn: (j['fadeIn'] as num? ?? 0).toDouble(),
      opacity: (j['opacity'] as num? ?? 1).toDouble(),
    );
  }
}

/// A clump a rig leaves along the car's path.
class RacingTrail {
  const RacingTrail(
    this.effect, {
    required this.every,
    this.x = 0,
    this.y = 0,
    this.z = 0,
    this.scale = 1,
    this.jitter = 0,
    this.ground = false,
  });

  /// The one-shot effect dropped (it plays once where it was dropped).
  final String effect;

  /// Metres travelled between drops.
  final double every;

  /// Where it is dropped, seat space.
  final double x, y, z;
  final double scale;

  /// Each drop is set up to this many metres off its point, any way
  /// along the ground, and mirrored or not, at random: no two alike.
  final double jitter;

  /// Laid flat on the ground (a wake) instead of upright.
  final bool ground;

  Map<String, Object?> toJson() => {
    'effect': effect,
    'every': _r(every),
    'at': [_r(x), _r(y), _r(z)],
    'scale': _r(scale),
    if (jitter != 0) 'jitter': _r(jitter),
    'facing': ground ? 'ground' : 'upright',
  };

  factory RacingTrail.fromJson(Map<String, Object?> j) {
    final at = (j['at'] as List).cast<num>();
    return RacingTrail(
      j['effect'] as String,
      every: (j['every'] as num).toDouble(),
      x: at[0].toDouble(),
      y: at[1].toDouble(),
      z: at[2].toDouble(),
      scale: (j['scale'] as num).toDouble(),
      jitter: (j['jitter'] as num? ?? 0).toDouble(),
      ground: j['facing'] == 'ground',
    );
  }
}

/// How strong the end-on card of a rig is (0..1) by where the camera
/// is: [angle] is the angle seen from above (radians) between the
/// card's `dir` and the line from the camera to it.
double racingEndOpacity(double angle) {
  final c = math.cos(angle);
  return c * c;
}

/// An effect laid out on a seat.
class RacingRig {
  const RacingRig({
    required this.name,
    required this.seat,
    required this.cards,
    this.trails = const [],
    this.light,
    this.scorch,
    this.duration,
    this.handOver,
    this.day = fireDay,
    this.night = fireNight,
  });

  /// `racing_rig_<what>_<which>`.
  final String name;

  /// What it was laid out for (see the top of this file).
  final String seat;
  final List<RacingCard> cards;

  /// What it leaves along the car's path (dropped in the world).
  final List<RacingTrail> trails;

  /// The light it throws, if any (a fire rig's: [FireLight]).
  final FireLight? light;

  /// The burn it leaves on the car, if any.
  final FireScorch? scorch;

  /// Seconds it plays for, once; null: it loops while its cause lasts.
  final double? duration;

  /// For a rig that ends in something else (an explosion, in the
  /// wreck's fire): when (seconds) and what.
  final Map<String, Object?>? handOver;

  /// Its light and glow strengths by day and at night (defaults; the
  /// game picks, or blends them).
  final FireStrength day, night;

  Map<String, Object?> toJson() => {
    'format': 'vfx-racing-rig/1',
    'name': name,
    'seat': seat,
    'space':
        'metres from the seat\'s middle: +x along it to the right, +y up, '
        '+z forward (a panel), out of the pipe, or the way things are '
        'thrown (back along the road)',
    'draw':
        'each card a billboard tested against depth, far ones first, '
        'blended as its effect says. facing upright: turned about the '
        'vertical to the camera; axis: turned about dir to the camera '
        '(the effect\'s aimDegrees along dir); side: not turned, '
        'standing upright along dir (aimDegrees along dir, its top up), '
        'seen from both sides; end: upright, to the camera, drawn at '
        'cos² of the angle seen from above between dir and the line from '
        'the camera to it; ground: flat on the ground under its point, '
        'the frame\'s right along x, its top along z. delay: seconds '
        'after the rig starts; fadeIn: seconds',
    if (duration != null) 'duration': _r(duration!),
    'loop': duration == null,
    'cards': [for (final c in cards) c.toJson()],
    if (trails.isNotEmpty) ...{
      'trailsHow':
          'each a one-shot effect the game drops in the world at its '
          'point of the seat every `every` metres the car travels (up to '
          '`jitter` metres off it any way, mirrored or not, at random), '
          'and leaves where it was dropped',
      'trails': [for (final t in trails) t.toJson()],
    },
    if (light != null) ...{
      'light': light!.toJson(),
      'lightLoops': duration == null,
    },
    if (scorch != null) 'scorch': scorch!.toJson(),
    if (handOver != null) 'handOver': handOver,
    if (light != null)
      'strength': {
        'how':
            'the light\'s strength (times its flicker) times light, added '
            'to what it lights; a glow pool\'s colour times glow. '
            'Defaults: a game picks day or night, or blends them',
        'day': day.toJson(),
        'night': night.toJson(),
      },
  };

  factory RacingRig.fromJson(Map<String, Object?> j) => RacingRig(
    name: j['name'] as String,
    seat: j['seat'] as String,
    cards: [
      for (final c in j['cards'] as List)
        RacingCard.fromJson((c as Map).cast<String, Object?>()),
    ],
    trails: [
      for (final t in j['trails'] as List? ?? const [])
        RacingTrail.fromJson((t as Map).cast<String, Object?>()),
    ],
    light: j['light'] == null
        ? null
        : FireLight.fromJson((j['light'] as Map).cast<String, Object?>()),
    scorch: j['scorch'] == null
        ? null
        : FireScorch.fromJson((j['scorch'] as Map).cast<String, Object?>()),
    duration: (j['duration'] as num?)?.toDouble(),
    handOver: (j['handOver'] as Map?)?.cast<String, Object?>(),
    day: switch (j['strength']) {
      {'day': final Map d} => FireStrength.fromJson(d.cast()),
      _ => fireDay,
    },
    night: switch (j['strength']) {
      {'night': final Map n} => FireStrength.fromJson(n.cast()),
      _ => fireNight,
    },
  );
}

/// Writes `<name>.racingrig.json` into [dir].
File exportRacingRig(RacingRig rig, String dir) {
  Directory(dir).createSync(recursive: true);
  return File('$dir/${rig.name}.racingrig.json')..writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(rig.toJson()),
  );
}

double _r(double v) => (v * 1000).round() / 1000;
String _hex(int c) => '#${c.toRadixString(16).padLeft(8, '0').toUpperCase()}';
int _unhex(String s) => int.parse(s.substring(1), radix: 16);

int _n(String strength) {
  final n = racingStrengths.indexOf(strength);
  if (n < 0) throw ArgumentError.value(strength, 'strength');
  return n;
}

List<double> _flicker(math.Random rnd, {double lo = 0.8, double hi = 1.15}) => [
  for (var i = 0; i < 16; i++) lo + (hi - lo) * rnd.nextDouble(),
];

const _back = [0.0, 0.0, 1.0];

/// Damage smoke of [kind] (one of [racingSmokeKinds]) and [strength] at
/// [where]:
///  - `panel`: off a bonnet [width] across and [length] along. Steam
///    from its front edge (the radiator), oil smoke from its back and
///    sides, black smoke from all of it, wisps out of its shut lines.
///  - `pipe`: out of the exhaust (white: the head gasket; blue: burning
///    oil; black: running rich).
///  - `under`: leaking out from under a car [width] across, up its sides.
/// [moving]: blown back off a car at speed (a stream and clumps down it)
/// instead of standing up off it.
RacingRig damageSmokeRig(
  String kind,
  String strength, {
  String where = 'panel',
  double width = 1.2,
  double length = 0.7,
  bool moving = false,
}) {
  if (!racingSmokeKinds.contains(kind)) throw ArgumentError.value(kind, 'kind');
  final n = _n(strength);
  final rnd = math.Random(
    701 + racingSmokeKinds.indexOf(kind) * 43 + n * 7 + where.length,
  );
  double j(double a) => (rnd.nextDouble() - 0.5) * a;
  int frame() => rnd.nextInt(16);
  final col = 'car_${kind}_', puff = 'car_${kind}_puff';
  final stream = 'car_${kind}_stream';
  final cards = <RacingCard>[];
  // A stream from ([x], [y], [z]) along [dir], with clumps down it.
  void blown(double x, double y, double z, List<double> dir, double s) {
    cards.add(
      RacingCard(
        stream,
        x: x,
        y: y,
        z: z,
        scale: s,
        frame: frame(),
        facing: RacingFacing.side,
        dir: dir,
      ),
    );
    for (final (d, k) in const [(0.3, 0.55), (0.75, 0.9), (1.4, 1.25)]) {
      cards.add(
        RacingCard(
          puff,
          x: x + dir[0] * d * 2.2 * s + j(0.1),
          y: y + dir[1] * d * 2.2 * s + d * 0.2 * s,
          z: z + dir[2] * d * 2.2 * s,
          scale: s * k,
          frame: frame(),
          facing: RacingFacing.end,
          dir: dir,
        ),
      );
    }
  }

  switch (where) {
    case 'panel':
      final zf = length / 2 - 0.05, xs = width / 2 - 0.06;
      // (Where the worst of it comes out.)
      final z0 = switch (kind) {
        'steam' => zf,
        'oil_smoke' => -length * 0.2,
        _ => 0.0,
      };
      if (moving) {
        blown(0, 0.03, z0, const [0, 0.42, -1], const [0.4, 0.62, 0.9][n]);
      } else {
        cards.add(RacingCard('$col$strength', y: 0.01, z: z0, frame: frame()));
        if (n == 2) {
          for (final side in [-1, 1]) {
            cards.add(
              RacingCard(
                '${col}medium',
                x: side * width * 0.28,
                y: 0.01,
                z: z0 + j(0.1) - 0.08,
                scale: 0.8,
                frame: frame(),
              ),
            );
          }
        }
      }
      // Wisps out of the shut lines: the front corners first, then down
      // the sides.
      final seams = const [2, 4, 6][n] - (moving ? 2 : 0);
      for (var i = 0; i < seams; i++) {
        final side = i.isEven ? 1.0 : -1.0;
        final z = zf - (i ~/ 2) * (length - 0.1) / 2;
        cards.add(
          RacingCard(
            '$col${n == 2 && i < 2 ? 'medium' : 'light'}',
            x: side * xs + j(0.04),
            y: 0.01,
            z: z + j(0.06),
            scale: const [0.6, 0.75, 0.9][n] * (0.8 + rnd.nextDouble() * 0.4),
            frame: frame(),
          ),
        );
      }
    case 'pipe':
      blown(0, 0, 0.02, _back, const [0.3, 0.5, 0.8][n]);
    case 'under':
      final xs = width / 2;
      for (var i = 0; i < const [2, 4, 6][n]; i++) {
        final side = i.isEven ? 1.0 : -1.0;
        final z = const [0.25, -0.2, 0.6][i ~/ 2];
        cards.add(
          RacingCard(
            puff,
            x: side * (xs + 0.05) + j(0.08),
            y: 0.14,
            z: z + j(0.1),
            scale: const [0.45, 0.6, 0.8][n],
            frame: frame(),
          ),
        );
        cards.add(
          RacingCard(
            '$col${const ['light', 'light', 'medium'][n]}',
            x: side * (xs + 0.02),
            y: 0.08,
            z: z + j(0.2),
            scale: const [0.7, 1.0, 0.9][n],
            frame: frame(),
          ),
        );
      }
      if (moving) blown(0, 0.12, -0.5, const [0, 0.1, -1], 0.5 + n * 0.2);
    default:
      throw ArgumentError.value(where, 'where');
  }
  return RacingRig(
    name:
        'racing_rig_${where}_${kind}_$strength'
        '${moving ? '_moving' : ''}',
    seat: where,
    cards: cards,
  );
}

/// Tyre smoke of [strength] at a tyre's patch: the smoke rolled back
/// along the road (two cards across the tread) and clumps down it,
/// which are all of it seen from behind.
RacingRig tyreSmokeRig(String strength, {double tyreWidth = 0.165}) {
  final n = _n(strength);
  final rnd = math.Random(613 + n);
  final k = const [0.5, 0.85, 1.25][n];
  return RacingRig(
    name: 'racing_rig_tyre_smoke_$strength',
    seat: 'tyre',
    cards: [
      for (final side in [-1, 1])
        RacingCard(
          'tyre_smoke_$strength',
          x: side * tyreWidth / 3,
          frame: rnd.nextInt(16),
          facing: RacingFacing.side,
          dir: _back,
        ),
      for (final (d, h, s) in const [
        (0.3, 0.14, 0.5),
        (0.75, 0.26, 0.8),
        (1.25, 0.4, 1.05),
      ])
        RacingCard(
          'tyre_smoke_puff',
          x: (rnd.nextDouble() - 0.5) * 0.2 * k,
          y: h * k,
          z: d * k * 1.3,
          scale: s * k,
          frame: rnd.nextInt(16),
          facing: RacingFacing.end,
          dir: _back,
          opacity: n == 0 ? 0.75 : 1,
        ),
    ],
    // (A hard slide leaves its smoke hanging down the road.)
    trails: [
      if (n > 0)
        RacingTrail(
          'trail_smoke',
          every: const [0.0, 0.55, 0.5][n],
          z: 0.3,
          scale: const [0.0, 0.6, 0.85][n],
          jitter: const [0.0, 0.14, 0.2][n],
        ),
    ],
  );
}

/// A burnout at one driven tyre: the heavy tyre smoke and a cloud
/// boiling up round the arch.
RacingRig burnoutRig({double tyreWidth = 0.165}) {
  final base = tyreSmokeRig('heavy', tyreWidth: tyreWidth);
  final rnd = math.Random(619);
  return RacingRig(
    name: 'racing_rig_tyre_burnout',
    seat: 'tyre',
    trails: base.trails,
    cards: [
      ...base.cards,
      for (final (x, y, z, s) in const [
        (0.3, 0.3, 0.1, 0.9),
        (-0.45, 0.45, 0.3, 1.1),
        (0.4, 0.7, 0.7, 1.3),
        (-0.5, 0.95, 1.1, 1.5),
        (-0.1, 1.3, 1.7, 1.7),
      ])
        RacingCard(
          'tyre_smoke_puff',
          x: x,
          y: y,
          z: z,
          scale: s,
          frame: rnd.nextInt(16),
        ),
    ],
  );
}

/// Scrape sparks of [strength] under an edge [width] long dragging on
/// the road: sheets thrown back from points along it, the curtain seen
/// end on, a glow on the road and a small light.
RacingRig scrapeSparksRig(String strength, {double width = 0.5}) {
  final n = _n(strength);
  final rnd = math.Random(631 + n);
  final rows = const [1, 2, 3][n];
  final (pool, light) = _glow(
    rnd,
    0xFFFF9838,
    z: 0.25,
    scale: const [0.2, 0.35, 0.55][n],
    range: const [0.8, 1.4, 2.2][n],
    intensity: const [0.3, 0.6, 1.0][n],
  );
  return RacingRig(
    name: 'racing_rig_scrape_sparks_$strength',
    seat: 'scrape',
    cards: [
      for (var i = 0; i < rows; i++)
        RacingCard(
          'scrape_sparks_$strength',
          x: rows == 1 ? 0 : (i / (rows - 1) - 0.5) * width * 0.7,
          frame: rnd.nextInt(16),
          facing: RacingFacing.side,
          dir: _back,
        ),
      RacingCard(
        'scrape_sparks_${strength}_end',
        z: 0.04,
        scale: (width / const [0.3, 0.45, 0.6][n]).clamp(0.7, 1.6),
        frame: rnd.nextInt(16),
        facing: RacingFacing.end,
        dir: _back,
      ),
      pool,
    ],
    light: light,
  );
}

/// The glow pool (the fire's, `fire_part_glow`) and the light of
/// something burning at ([x], [y], [z]).
(RacingCard, FireLight) _glow(
  math.Random rnd,
  int colour, {
  double x = 0,
  double y = 0.1,
  double z = 0,
  required double scale,
  required double range,
  required double intensity,
  List<double>? flicker,
  double fps = 16,
}) => (
  RacingCard(
    'fire_part_glow',
    x: x,
    y: y,
    z: z,
    scale: scale,
    facing: RacingFacing.ground,
    tint: colour,
  ),
  FireLight(
    x: x,
    y: y,
    z: z,
    colour: colour,
    range: range,
    intensity: intensity,
    flicker: flicker ?? _flicker(rnd),
    fps: fps,
  ),
);

/// The flame kinds out of the exhaust.
const boostKinds = ['boost', 'nitro'];

/// A [kind] flame (`boost` or `nitro`) of [strength] out of the pipe:
/// the jet turned about its aim, the same seen down the pipe as rings
/// of fire along it, its glow on the road and its light.
RacingRig boostFlameRig(String kind, String strength) {
  if (!boostKinds.contains(kind)) throw ArgumentError.value(kind, 'kind');
  final n = _n(strength);
  final rnd = math.Random(641 + n + kind.length);
  final len = const [0.5, 0.95, 1.6][n];
  final (pool, light) = _glow(
    rnd,
    kind == 'nitro' ? 0xFF70A8FF : 0xFFFFA848,
    z: len * 0.45,
    scale: const [0.4, 0.7, 1.1][n],
    range: const [1.4, 2.4, 3.6][n],
    intensity: const [0.6, 1.0, 1.5][n],
  );
  return RacingRig(
    name: 'racing_rig_pipe_${kind}_$strength',
    seat: 'pipe',
    cards: [
      RacingCard(
        '${kind}_flame_$strength',
        frame: rnd.nextInt(16),
        facing: RacingFacing.axis,
        dir: _back,
      ),
      for (final (f, s) in const [(0.5, 0.55), (0.28, 0.8), (0.06, 1.0)])
        RacingCard(
          '${kind}_end',
          z: len * f,
          scale: const [0.45, 0.62, 0.85][n] * s,
          frame: rnd.nextInt(16),
          facing: RacingFacing.end,
          dir: _back,
        ),
      pool,
    ],
    light: light,
  );
}

/// The backfire sizes.
const backfireSizes = ['small', 'large'];

/// One backfire of [size] out of the pipe (plays once): the bang turned
/// about its aim, the flash ball seen down the pipe, a flash of light.
RacingRig backfireRig(String size) {
  final n = backfireSizes.indexOf(size);
  if (n < 0) throw ArgumentError.value(size, 'size');
  final (pool, light) = _glow(
    math.Random(653),
    0xFFFFB050,
    z: 0.3,
    scale: const [0.5, 0.9][n],
    range: const [1.6, 2.8][n],
    intensity: const [0.9, 1.6][n],
    flicker: const [1.6, 1.2, 0.7, 0.35, 0.15, 0.05, 0, 0],
    fps: 24,
  );
  return RacingRig(
    name: 'racing_rig_pipe_backfire_$size',
    seat: 'pipe',
    duration: 13 / 24,
    cards: [
      RacingCard('backfire_pop_$size', facing: RacingFacing.axis, dir: _back),
      RacingCard(
        'backfire_pop_end',
        z: const [0.1, 0.18][n],
        scale: const [0.7, 1.2][n],
        facing: RacingFacing.end,
        dir: _back,
      ),
      pool,
    ],
    light: light,
  );
}

/// How hard each spray strength throws ([racingStrengths]): its size,
/// and how much closer together its trail's clumps fall.
const sprayStrengths = {'light': 0.7, 'medium': 1.0, 'heavy': 1.3};

/// The spray a wheel throws off [ground] (one of [sprayGrounds]) at its
/// tyre's patch: the tail from the side (two cards across the tread)
/// and the fan seen from behind. [strength] (one of [racingStrengths]):
/// light, medium (as drawn) or heavy, the game's pick by how hard the
/// car is driven; [scale] on top of it for anything in between.
RacingRig sprayRig(
  String ground, {
  String strength = 'medium',
  double scale = 1,
  double tyreWidth = 0.165,
}) {
  if (!sprayGrounds.contains(ground)) {
    throw ArgumentError.value(ground, 'ground');
  }
  final k = sprayStrengths[strength];
  if (k == null) throw ArgumentError.value(strength, 'strength');
  final rnd = math.Random(661 + sprayGrounds.indexOf(ground));
  final s = scale * k;
  return RacingRig(
    name: 'racing_rig_tyre_spray_${ground}_$strength',
    seat: 'tyre',
    cards: [
      for (final side in [-1, 1])
        RacingCard(
          'spray_$ground',
          x: side * tyreWidth / 3,
          scale: s,
          frame: rnd.nextInt(16),
          facing: RacingFacing.side,
          dir: _back,
        ),
      RacingCard(
        'spray_${ground}_end',
        z: 0.12 * s,
        scale: s,
        frame: rnd.nextInt(16),
        facing: RacingFacing.end,
        dir: _back,
      ),
    ],
    trails: [
      if (ground == 'dirt')
        RacingTrail(
          'trail_dust',
          every: 0.55 / k,
          z: 0.4,
          scale: 0.75 * s,
          jitter: 0.18,
        ),
      if (ground == 'snow')
        RacingTrail(
          'trail_powder',
          every: 0.6 / k,
          z: 0.4,
          scale: 0.6 * s,
          jitter: 0.2,
        ),
    ],
  );
}

/// A wheel driving through shallow water (a shoreline, a ford): the big
/// sheet of spray from the side and from behind, and what it leaves on
/// the water: its wake, and mist hanging over it.
RacingRig shallowsRig({double scale = 1, double tyreWidth = 0.165}) {
  final rnd = math.Random(673);
  return RacingRig(
    name: 'racing_rig_tyre_shallows',
    seat: 'tyre',
    cards: [
      for (final side in [-1, 1])
        RacingCard(
          'splash_shallows',
          x: side * tyreWidth / 3,
          scale: scale,
          frame: rnd.nextInt(16),
          facing: RacingFacing.side,
          dir: _back,
        ),
      RacingCard(
        'splash_shallows_end',
        z: 0.15 * scale,
        scale: scale,
        frame: rnd.nextInt(16),
        facing: RacingFacing.end,
        dir: _back,
      ),
    ],
    trails: [
      RacingTrail('water_wake', every: 0.6, z: 0.2, scale: scale, ground: true),
      RacingTrail(
        'trail_mist',
        every: 0.7,
        z: 0.5,
        scale: 0.6 * scale,
        jitter: 0.25,
      ),
    ],
  );
}

/// What flies when a part breaks, by what it is made of.
const debrisKinds = ['glass', 'plastic', 'metal'];

/// The burst of [kind] bits where a part is struck or torn off (plays
/// once): two bursts set apart in depth, and for metal its sparks and
/// their flash of light. Tint the plastic's cards the part's colour.
RacingRig debrisRig(String kind) {
  if (!debrisKinds.contains(kind)) throw ArgumentError.value(kind, 'kind');
  final metal = kind == 'metal';
  return RacingRig(
    name: 'racing_rig_impact_debris_$kind',
    seat: 'impact',
    duration: 1.125,
    cards: [
      RacingCard('debris_$kind', x: -0.12, z: 0.05),
      RacingCard('debris_$kind', x: 0.14, z: 0.22, scale: 0.72, delay: 0.04),
      if (metal) const RacingCard('debris_sparks', z: 0.1, scale: 0.8),
    ],
    light: metal
        ? const FireLight(
            x: 0,
            y: 0,
            z: 0.15,
            colour: 0xFFFFC070,
            range: 1.6,
            intensity: 0.9,
            flicker: [1.5, 1.0, 0.6, 0.3, 0.1, 0, 0, 0],
            fps: 24,
          )
        : null,
  );
}

/// A car [length] long, [width] across and [height] high blowing up
/// (plays once, till its last card is over, then the smoke column stays): the flash; three
/// fireballs one after another (the engine, the cabin, the tank) and
/// more to both sides; the shockwave and the dust on the ground; burning
/// bits flung out; the smoke column coming in over the top; its light,
/// and the shell burnt. Hands over to the wreck's fire.
RacingRig wreckExplosionRig({
  double length = 3.3,
  double width = 1.45,
  double height = 1.5,
}) {
  final l = length, w = width, h = height;
  // (The light: a hard spike, then the fireball's glow dying to the
  // fire's.)
  const seconds = 2.1875;
  final flicker = [
    for (var i = 0; i < seconds * 16; i++)
      i < 2 ? 3.0 : 0.45 + 2.3 * math.exp(-(i - 2) / 5.5),
  ];
  return RacingRig(
    name: 'racing_rig_wreck_explosion',
    seat: 'wreck',
    duration: seconds,
    cards: [
      const RacingCard('wreck_shockwave', facing: RacingFacing.ground),
      RacingCard(
        'wreck_shockwave',
        z: -l * 0.3,
        scale: 0.6,
        delay: 0.2,
        facing: RacingFacing.ground,
      ),
      const RacingCard(
        'fire_part_glow',
        scale: 3.2,
        facing: RacingFacing.ground,
        tint: 0xFFFFA040,
      ),
      const RacingCard('wreck_dust', delay: 0.03),
      RacingCard('wreck_flash', y: h * 0.4, z: l * 0.2),
      RacingCard(
        'wreck_flash',
        y: h * 0.4,
        z: -l * 0.3,
        scale: 0.7,
        delay: 0.2,
      ),
      // The fireballs: engine, cabin, tank; a smaller one each side.
      RacingCard('wreck_fireball', y: 0.1, z: l * 0.3),
      RacingCard(
        'wreck_fireball',
        x: w * 0.55,
        y: 0.1,
        z: l * 0.05,
        scale: 0.6,
        delay: 0.05,
      ),
      RacingCard(
        'wreck_fireball',
        x: -w * 0.55,
        y: 0.1,
        z: -l * 0.1,
        scale: 0.6,
        delay: 0.12,
      ),
      RacingCard(
        'wreck_fireball',
        y: h * 0.3,
        z: -l * 0.05,
        scale: 0.85,
        delay: 0.09,
      ),
      RacingCard(
        'wreck_fireball',
        x: -0.15,
        y: 0.1,
        z: -l * 0.34,
        scale: 0.75,
        delay: 0.2,
      ),
      RacingCard('wreck_debris', y: 0.2),
      RacingCard('wreck_debris', y: 0.2, z: -l * 0.3, scale: 0.7, delay: 0.2),
      RacingCard('wreck_smoke_column', y: h * 0.45, delay: 0.75, fadeIn: 0.8),
    ],
    light: FireLight(
      x: 0,
      y: h * 0.7,
      z: 0,
      colour: 0xFFFFA040,
      range: 9,
      intensity: 1,
      flicker: flicker,
      fps: 16,
    ),
    scorch: FireScorch(
      x: 0,
      y: h * 0.6,
      z: 0,
      radius: l * 0.75,
      strength: 0.85,
    ),
    handOver: const {
      'at': 1.0,
      'fade': 0.6,
      'to':
          'the wreck\'s fire: fire rigs (fire_rig.dart) on the car\'s fire '
          'seats (fireRigPanel engine ablaze; fireRigLine wood medium on '
          'each window; fireRigLine engine small on each arch), faded in '
          'over fade seconds from at. The smoke column card stays over it',
    },
  );
}

/// The rigs at their standard seats (a kei car's): what the export
/// writes. A seat of another size takes its own (the builders above).
List<RacingRig> get racingRigs => [
  for (final kind in racingSmokeKinds)
    for (final s in racingStrengths) ...[
      damageSmokeRig(kind, s),
      damageSmokeRig(kind, s, moving: true),
      damageSmokeRig(kind, s, where: 'pipe'),
      damageSmokeRig(kind, s, where: 'under', width: 1.45),
    ],
  for (final s in racingStrengths) tyreSmokeRig(s),
  burnoutRig(),
  for (final s in racingStrengths) scrapeSparksRig(s),
  for (final kind in boostKinds)
    for (final s in racingStrengths) boostFlameRig(kind, s),
  for (final size in backfireSizes) backfireRig(size),
  for (final g in sprayGrounds)
    for (final st in racingStrengths) sprayRig(g, strength: st),
  shallowsRig(),
  for (final kind in debrisKinds) debrisRig(kind),
  wreckExplosionRig(),
];

/// The standard racing rigs ([racingRigs]) that use the effect called
/// [name], as a card or as a trail: what exporting that effect also
/// writes (`<rig>.racingrig.json`).
List<RacingRig> racingRigsOf(String name) => [
  for (final r in racingRigs)
    if (r.cards.any((c) => c.effect == name) ||
        r.trails.any((t) => t.effect == name))
      r,
];

/// Every effect [rig] draws, cards and trails, each once.
Set<String> racingRigEffects(RacingRig rig) => {
  for (final c in rig.cards) c.effect,
  for (final t in rig.trails) t.effect,
};
