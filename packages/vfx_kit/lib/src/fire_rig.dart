// Fire rigs: a fire laid out on a thing with a shape (a car's bonnet, a
// window, a sill), as plain data a game rebuilds.
//
// One card stuck on a car reads as a sticker. A rig is many small cards
// (fire.dart's parts), each on its own point, plus what the fire does to
// what is round it:
//
//   cards    each a flipbook, its pivot on a point of the seat. Drawn as
//            a billboard tested against the scene's depth, so the thing
//            hides the ones behind its panels and pillars: the flames
//            come out of its gaps and have depth from every side.
//   light    the glow on the body and ground near it: a point light's
//            colour, range, strength, and its flicker frame by frame.
//   scorch   the body darkened round the fire: a colour to multiply
//            into its vertex colours (or texture), fading out to radius.
//   strength how strong the light and the glow pool are drawn by day and
//            at night (defaults; the game picks, or blends them).
//
// Seat space, metres: the origin is the middle of the seat (the bonnet's
// middle, the middle of a window's sill), +x along it to the right, +y
// out of it (up off a panel), +z forward along a panel, or outward from
// an opening. The thing's own export says where its seats are.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'fire.dart';

/// How a rig's card faces.
enum FireFacing {
  /// Upright, turned about the vertical to face the camera.
  upright,

  /// Turned about its own aim ([FireCard.dir], from the pivot) to face
  /// the camera: a jet. Shortens as it points at the camera.
  axis,

  /// Flat on the ground under its point, facing up (the glow pool).
  ground,
}

/// One flipbook of a rig.
class FireCard {
  const FireCard(
    this.effect, {
    this.x = 0,
    this.y = 0,
    this.z = 0,
    this.scale = 1,
    this.frame = 0,
    this.facing = FireFacing.upright,
    this.dir,
    this.tint,
  });

  /// The effect's name (vfx_kit's library; its sidecar says the rest).
  final String effect;

  /// Its pivot, seat space.
  final double x, y, z;

  /// Times the effect's own `billboardMetres`.
  final double scale;

  /// Frames to start ahead by, so the cards do not flicker as one.
  final int frame;
  final FireFacing facing;

  /// [FireFacing.axis]: the way it points, seat space.
  final List<double>? dir;

  /// Colour to multiply in (0xAARRGGBB; the glow pool takes the light's).
  final int? tint;

  Map<String, Object?> toJson() => {
    'effect': effect,
    'at': [_r(x), _r(y), _r(z)],
    'scale': _r(scale),
    'frame': frame,
    'facing': facing.name,
    if (dir != null) 'dir': dir,
    if (tint != null) 'tint': _hex(tint!),
  };

  factory FireCard.fromJson(Map<String, Object?> j) {
    final at = (j['at'] as List).cast<num>();
    return FireCard(
      j['effect'] as String,
      x: at[0].toDouble(),
      y: at[1].toDouble(),
      z: at[2].toDouble(),
      scale: (j['scale'] as num).toDouble(),
      frame: (j['frame'] as num).toInt(),
      facing: FireFacing.values.byName(j['facing'] as String),
      dir: (j['dir'] as List?)?.cast<num>().map((n) => n.toDouble()).toList(),
      tint: j['tint'] == null ? null : _unhex(j['tint'] as String),
    );
  }
}

/// The light a fire throws.
class FireLight {
  const FireLight({
    required this.x,
    required this.y,
    required this.z,
    required this.colour,
    required this.range,
    required this.intensity,
    required this.flicker,
    this.fps = 16,
  });
  final double x, y, z;

  /// 0xAARRGGBB.
  final int colour;

  /// Metres it reaches, and its strength (1 = a full light).
  final double range, intensity;

  /// Its strength frame by frame, times [intensity], looping at [fps].
  final List<double> flicker;
  final double fps;

  Map<String, Object?> toJson() => {
    'at': [_r(x), _r(y), _r(z)],
    'colour': _hex(colour),
    'range': _r(range),
    'intensity': _r(intensity),
    'flicker': [for (final f in flicker) _r(f)],
    'fps': fps,
  };

  factory FireLight.fromJson(Map<String, Object?> j) {
    final at = (j['at'] as List).cast<num>();
    return FireLight(
      x: at[0].toDouble(),
      y: at[1].toDouble(),
      z: at[2].toDouble(),
      colour: _unhex(j['colour'] as String),
      range: (j['range'] as num).toDouble(),
      intensity: (j['intensity'] as num).toDouble(),
      flicker: [for (final f in j['flicker'] as List) (f as num).toDouble()],
      fps: (j['fps'] as num).toDouble(),
    );
  }
}

/// The burn a fire leaves on what it sits on.
class FireScorch {
  const FireScorch({
    required this.x,
    required this.y,
    required this.z,
    required this.radius,
    required this.strength,
    this.colour = 0xFF2A2522,
  });
  final double x, y, z;

  /// Metres it reaches: full [strength] at its middle, none at [radius].
  final double radius;

  /// 0..1: how far the surface goes toward itself times [colour].
  final double strength;
  final int colour;

  Map<String, Object?> toJson() => {
    'at': [_r(x), _r(y), _r(z)],
    'radius': _r(radius),
    'strength': _r(strength),
    'colour': _hex(colour),
  };

  factory FireScorch.fromJson(Map<String, Object?> j) {
    final at = (j['at'] as List).cast<num>();
    return FireScorch(
      x: at[0].toDouble(),
      y: at[1].toDouble(),
      z: at[2].toDouble(),
      radius: (j['radius'] as num).toDouble(),
      strength: (j['strength'] as num).toDouble(),
      colour: _unhex(j['colour'] as String),
    );
  }
}

/// How strong a rig's light and its glow pool are drawn at a time of
/// day: times the light's own strength (added to what it lights), and
/// times the glow pool's colour. By day the sun drowns most of it.
class FireStrength {
  const FireStrength({required this.light, required this.glow});
  final double light, glow;

  Map<String, Object?> toJson() => {'light': _r(light), 'glow': _r(glow)};

  factory FireStrength.fromJson(Map<String, Object?> j) => FireStrength(
    light: (j['light'] as num).toDouble(),
    glow: (j['glow'] as num).toDouble(),
  );
}

/// The default strengths by day and at night (a game picks one, or
/// blends between them by its own clock).
const fireDay = FireStrength(light: 0.16, glow: 0.4);
const fireNight = FireStrength(light: 0.7, glow: 1.0);

/// A fire laid out on a seat.
class FireRig {
  const FireRig({
    required this.name,
    required this.seat,
    required this.cards,
    required this.light,
    this.scorch,
    this.day = fireDay,
    this.night = fireNight,
  });

  /// `fire_rig_<seat>_<kind>_<size>`.
  final String name;

  /// What it was laid out for: `panel`, `line`, `point` or `jet`.
  final String seat;
  final List<FireCard> cards;
  final FireLight light;
  final FireScorch? scorch;

  /// Its light and glow strengths by day and at night (defaults; the
  /// game decides which, or blends them).
  final FireStrength day, night;

  Map<String, Object?> toJson() => {
    'format': 'vfx-fire-rig/1',
    'name': name,
    'seat': seat,
    'space':
        'metres from the seat\'s middle: +x along it to the right, +y out '
        'of it (up), +z forward (a panel) or outward (an opening)',
    'draw':
        'each card a billboard tested against depth, far ones first; '
        'facing upright: turned about the vertical to the camera; axis: '
        'turned about dir to the camera; ground: flat on the ground under '
        'its point',
    'cards': [for (final c in cards) c.toJson()],
    'light': light.toJson(),
    if (scorch != null) 'scorch': scorch!.toJson(),
    'strength': {
      'how':
          'the light\'s strength (times its flicker) times light, added '
          'to what it lights; the glow pool\'s colour times glow. Defaults: '
          'a game picks day or night, or blends them by its own clock',
      'day': day.toJson(),
      'night': night.toJson(),
    },
  };

  factory FireRig.fromJson(Map<String, Object?> j) => FireRig(
    name: j['name'] as String,
    seat: j['seat'] as String,
    cards: [
      for (final c in j['cards'] as List)
        FireCard.fromJson((c as Map).cast<String, Object?>()),
    ],
    light: FireLight.fromJson((j['light'] as Map).cast<String, Object?>()),
    scorch: j['scorch'] == null
        ? null
        : FireScorch.fromJson((j['scorch'] as Map).cast<String, Object?>()),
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

/// Writes `<name>.firerig.json` into [dir].
File exportFireRig(FireRig rig, String dir) {
  Directory(dir).createSync(recursive: true);
  return File('$dir/${rig.name}.firerig.json')..writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(rig.toJson()),
  );
}

double _r(double v) => (v * 1000).round() / 1000;
String _hex(int c) => '#${c.toRadixString(16).padLeft(8, '0').toUpperCase()}';
int _unhex(String s) => int.parse(s.substring(1), radix: 16);

/// What each kind burns as: its flame colours, its smoke, its light.
const _looks = {
  'wood': ('wood', 'grey', 0xFFFF9838),
  'engine': ('oil', 'black', 0xFFFF7A28),
  'electrical': ('wire', 'acrid', 0xFFFFC070),
  'gas': ('wood', 'grey', 0xFFFFB050),
};

int _n(String size) {
  final n = fireSizes.indexOf(size);
  if (n < 0) throw ArgumentError.value(size, 'size');
  return n;
}

List<double> _flicker(math.Random rnd, {bool arcs = false}) => [
  for (var i = 0; i < 16; i++)
    arcs && rnd.nextInt(4) == 0
        ? 1.5 + 0.4 * rnd.nextDouble()
        : 0.78 + 0.36 * rnd.nextDouble(),
];

/// The glow pool and the light for a fire of size [n] at ([x], [y], [z]).
(FireCard, FireLight) _glow(
  int n,
  int colour,
  math.Random rnd, {
  double x = 0,
  double y = 0.3,
  double z = 0,
  bool arcs = false,
}) => (
  FireCard(
    'fire_part_glow',
    x: x,
    y: y,
    z: z,
    scale: const [0.45, 0.75, 1.15, 1.7][n],
    facing: FireFacing.ground,
    tint: colour,
  ),
  FireLight(
    x: x,
    y: y,
    z: z,
    colour: colour,
    range: const [1.2, 2.0, 3.0, 4.5][n],
    intensity: const [0.5, 0.9, 1.3, 1.8][n],
    flicker: _flicker(rnd, arcs: arcs),
  ),
);

/// A fire of [kind] and [size] under a shut panel [width] across and
/// [length] along (a bonnet, a rear deck): low flame along its shut
/// lines (the front and the sides first), clumps coming through its
/// middle as it grows, smoke rolling up off it.
FireRig fireRigPanel(
  String kind,
  String size, {
  double width = 1.2,
  double length = 0.7,
}) {
  final n = _n(size);
  final (pal, smoke, colour) = _looks[kind]!;
  final rnd = math.Random(kind.hashCode * 31 + n);
  double j(double a) => (rnd.nextDouble() - 0.5) * a;
  final cards = <FireCard>[];
  int frame() => rnd.nextInt(16);
  // The shut lines: round the edge from the front's middle, sides next,
  // the back (the cabin's end) last.
  (double, double) edge(double t) {
    // (Inside the edge, so no flame hangs off the panel.)
    final w = width / 2 - 0.1, l = length / 2 - 0.06;
    final per = [width / 2, length, width, length, width / 2];
    var d = t * (2 * width + 2 * length);
    final pts = [(0.0, l), (w, l), (w, -l), (-w, -l), (-w, l), (0.0, l)];
    for (var i = 0; i < 5; i++) {
      if (d <= per[i] || i == 4) {
        final f = (d / per[i]).clamp(0.0, 1.0);
        return (
          pts[i].$1 + (pts[i + 1].$1 - pts[i].$1) * f,
          pts[i].$2 + (pts[i + 1].$2 - pts[i].$2) * f,
        );
      }
      d -= per[i];
    }
    return (0, l);
  }

  // (Front and sides are 0..0.33 and 0.67..1 of the way round.)
  final seams = const [2, 4, 7, 11][n];
  for (var i = 0; i < seams; i++) {
    final side = i.isEven ? 1 : -1;
    final t =
        (i ~/ 2 + 0.5 + j(0.5)) / ((seams + 1) ~/ 2) * (n == 3 ? 0.5 : 0.36);
    final (x, z) = edge(side > 0 ? t : 1 - t);
    cards.add(
      FireCard(
        'fire_part_seam_$pal',
        x: x,
        y: 0.01,
        z: z,
        scale:
            const [0.32, 0.42, 0.55, 0.7][n] * (0.85 + rnd.nextDouble() * 0.3),
        frame: frame(),
      ),
    );
  }
  final clumps = const [1, 2, 4, 6][n];
  for (var i = 0; i < clumps; i++) {
    cards.add(
      FireCard(
        'fire_part_flames_$pal',
        x: (i + 0.5) / clumps * width * 0.7 - width * 0.35 + j(0.1),
        y: 0.01,
        z: j(length * 0.6),
        scale:
            const [0.35, 0.75, 1.3, 2.1][n] * (0.75 + rnd.nextDouble() * 0.5),
        frame: frame(),
      ),
    );
  }
  final smokes = const [1, 1, 2, 3][n];
  for (var i = 0; i < smokes; i++) {
    cards.add(
      FireCard(
        'fire_part_smoke_$smoke',
        x: j(width * 0.4),
        y: const [0.02, 0.1, 0.25, 0.5][n] + i * const [0, 0, 0.35, 0.55][n],
        z: j(length * 0.5) - length * 0.1,
        scale: const [0.45, 0.7, 0.95, 1.3][n] * (1 + i * 0.12),
        frame: frame(),
      ),
    );
  }
  final (pool, light) = _glow(n, colour, rnd);
  return FireRig(
    name: 'fire_rig_panel_${kind}_$size',
    seat: 'panel',
    cards: [...cards, pool],
    light: light,
    scorch: FireScorch(
      x: 0,
      y: 0,
      z: 0,
      radius: const [0.5, 0.8, 1.2, 1.7][n] * math.max(width, length) / 1.2,
      strength: const [0.45, 0.6, 0.8, 0.92][n],
    ),
  );
}

/// A fire of [kind] and [size] coming out along a line [width] long: a
/// broken window's sill, a sill of the body, the top of a wheel arch, a
/// grille. Low flame along it just outside (+z), clumps behind it up to
/// [depth] inside (seen through the opening, hidden by its frame).
FireRig fireRigLine(
  String kind,
  String size, {
  double width = 0.8,
  double depth = 0.3,
}) {
  final n = _n(size);
  final (pal, smoke, colour) = _looks[kind]!;
  final rnd = math.Random(kind.hashCode * 37 + n + (width * 100).round());
  double j(double a) => (rnd.nextDouble() - 0.5) * a;
  final cards = <FireCard>[];
  final s = const [0.4, 0.6, 0.8, 1.0][n];
  final seams = math.max(
    1,
    (width / (0.5 * s) * const [0.4, 0.7, 1, 1.2][n]).round(),
  );
  for (var i = 0; i < seams; i++) {
    cards.add(
      FireCard(
        'fire_part_seam_$pal',
        x: ((i + 0.5) / seams - 0.5) * width * 0.85 + j(0.06),
        y: 0,
        z: 0.05,
        scale: s * (0.85 + rnd.nextDouble() * 0.3),
        frame: rnd.nextInt(16),
      ),
    );
  }
  final clumps = math.max(
    n == 0 ? 0 : 1,
    (width / 0.5 * const [0, 0.6, 1, 1.5][n]).round(),
  );
  for (var i = 0; i < clumps; i++) {
    cards.add(
      FireCard(
        'fire_part_flames_$pal',
        x: ((i + 0.5) / clumps - 0.5) * width * 0.8 + j(0.08),
        y: -0.08,
        z: -depth * (0.3 + 0.7 * rnd.nextDouble()),
        scale: const [0.3, 0.55, 0.85, 1.2][n] * (0.8 + rnd.nextDouble() * 0.4),
        frame: rnd.nextInt(16),
      ),
    );
  }
  cards.add(
    FireCard(
      'fire_part_smoke_$smoke',
      x: j(width * 0.3),
      y: const [0.05, 0.15, 0.3, 0.45][n],
      z: 0.04,
      scale: const [0.4, 0.6, 0.85, 1.15][n],
      frame: rnd.nextInt(16),
    ),
  );
  final (pool, light) = _glow(n, colour, rnd, y: 0.2, z: 0.15);
  return FireRig(
    name: 'fire_rig_line_${kind}_$size',
    seat: 'line',
    cards: [...cards, pool],
    light: light,
    scorch: FireScorch(
      x: 0,
      y: 0.15,
      z: 0,
      radius: const [0.4, 0.6, 0.9, 1.2][n] + width * 0.3,
      strength: const [0.45, 0.6, 0.8, 0.92][n],
    ),
  );
}

/// A fire of [kind] and [size] at a point inside something (wiring
/// under a dash): a few clumps set apart in depth, smoke, and for an
/// electrical fire its arcs.
FireRig fireRigPoint(String kind, String size) {
  final n = _n(size);
  final (pal, smoke, colour) = _looks[kind]!;
  final rnd = math.Random(kind.hashCode * 41 + n);
  double j(double a) => (rnd.nextDouble() - 0.5) * a;
  final arcs = kind == 'electrical';
  final cards = <FireCard>[
    for (var i = 0; i < const [0, 2, 3, 4][n]; i++)
      FireCard(
        'fire_part_flames_$pal',
        x: j(const [0.0, 0.2, 0.35, 0.5][n]),
        z: j(const [0.0, 0.2, 0.3, 0.4][n]),
        scale: const [0.3, 0.45, 0.7, 1.0][n] * (0.8 + rnd.nextDouble() * 0.4),
        frame: rnd.nextInt(16),
      ),
    FireCard(
      'fire_part_smoke_$smoke',
      y: const [0.03, 0.1, 0.2, 0.35][n],
      scale: const [0.25, 0.4, 0.7, 1.0][n],
      frame: rnd.nextInt(16),
    ),
    if (arcs)
      for (var i = 0; i < const [2, 3, 3, 4][n]; i++)
        FireCard(
          'fire_part_arcs',
          x: j(const [0.05, 0.15, 0.3, 0.45][n]),
          y: const [0.06, 0.12, 0.2, 0.3][n],
          z: j(const [0.05, 0.15, 0.3, 0.4][n]),
          scale: const [0.8, 1.1, 1.4, 1.8][n],
          frame: rnd.nextInt(16),
        ),
  ];
  final (pool, light) = _glow(
    n,
    arcs ? 0xFFC8DCFF : colour,
    rnd,
    y: 0.15,
    arcs: arcs,
  );
  return FireRig(
    name: 'fire_rig_point_${kind}_$size',
    seat: 'point',
    cards: [...cards, pool],
    light: light,
    scorch: FireScorch(
      x: 0,
      y: 0.1,
      z: 0,
      radius: const [0.3, 0.5, 0.8, 1.1][n],
      strength: const [0.4, 0.55, 0.75, 0.9][n],
    ),
  );
}

/// A gas jet of [size] out of a leak, pointing along +z: the jet card
/// turned about its aim, and balls of flame along it, so it has body
/// seen from the side and still reads pointing at the camera.
FireRig fireRigJet(String size) {
  final n = _n(size);
  final rnd = math.Random(977 + n);
  final len = const [0.22, 0.75, 1.55, 2.5][n];
  final cards = <FireCard>[
    FireCard(
      'fire_gas_$size',
      facing: FireFacing.axis,
      dir: const [0, 0, 1],
      frame: rnd.nextInt(16),
    ),
    FireCard(
      'fire_part_ball_blue',
      z: len * 0.14,
      scale: len * const [0.5, 0.26, 0.24, 0.24][n],
      frame: rnd.nextInt(16),
    ),
    if (n > 0)
      for (final (f, s) in const [(0.42, 0.3), (0.62, 0.42), (0.82, 0.5)])
        FireCard(
          'fire_part_ball_orange',
          z: len * f,
          scale: len * s * const [0, 0.9, 0.85, 1.0][n],
          frame: rnd.nextInt(16),
        ),
  ];
  final (pool, light) = _glow(n, 0xFFFFB050, rnd, y: 0, z: len * 0.55);
  return FireRig(
    name: 'fire_rig_jet_gas_$size',
    seat: 'jet',
    cards: [...cards, pool],
    light: light,
  );
}

/// The rigs at their standard seats (a kei car's bonnet, a window's
/// sill, a point, a leak), every kind and size: what the export writes.
/// A seat of another size takes its own ([fireRigPanel], [fireRigLine]).
List<FireRig> get fireRigs => [
  for (final kind in const ['wood', 'electrical', 'engine'])
    for (final size in fireSizes) ...[
      fireRigPanel(kind, size),
      fireRigLine(kind, size),
      fireRigPoint(kind, size),
    ],
  for (final size in fireSizes) fireRigJet(size),
];

/// The rigs at their standard seats laid out from fire [fireName]'s kind
/// and size (`fire_<kind>_<size>`): its panel, line and point rigs (the
/// gas fire: its jet). Empty for anything else.
List<FireRig> fireRigsOf(String fireName) {
  final p = fireName.split('_');
  if (p.length != 3 || p[0] != 'fire' || !fireSizes.contains(p[2])) {
    return const [];
  }
  final (kind, size) = (p[1], p[2]);
  if (kind == 'gas') return [fireRigJet(size)];
  if (!_looks.containsKey(kind)) return const [];
  return [
    fireRigPanel(kind, size),
    fireRigLine(kind, size),
    fireRigPoint(kind, size),
  ];
}
