// The small size of the eight elements' magic (the 'Magic sizes' group):
// fire, ice, lightning, wind, earth, water, light and dark each have a
// medium (`vape_<element>`) and a big (`vape_<element>_big`) in the
// library; these are the first, weakest spell of each: the medium's own
// vapour at about half the size ([_vapourOf]) with the element's sign drawn
// as one clear shape in front of it, over in half the time and with the
// same dark outline ([magicEdge]). The sign is white and grey, given the
// element's colour with [VfxEffect.withTint]; the vapour keeps the
// medium's colours and turns with the tint ([Emitter.homeTint]).
part of 'shooting.dart';

/// The small spells' signs are laid out in a square 1.5 m wide and drawn at
/// this scale (and each at its own share of it).
const _smallScale = 1.1 / 1.5;

/// [e] drawn [k] times the size (the times stay as they are).
Emitter _sized(Emitter e, double k) {
  final j = e.toJson();
  for (final f in const ['radius', 'width', 'height', 'gravity']) {
    j[f] = (j[f]! as double) * k;
  }
  j['speed'] = [e.speedMin * k, e.speedMax * k];
  j['offset'] = [e.offsetX * k, e.offsetY * k];
  j['size'] = [
    for (final s in e.size) [s.t, s.value * k],
  ];
  if (e.stretch != 0) j['stretch'] = e.stretch / k;
  return Emitter.fromJson(j);
}

/// The parts [which] of [medium] (by their place in its list), [k] times
/// as big and [secs] times as long, moved by ([x], [y]) metres: a small
/// spell's vapour. [few] of the particles are left, and [start] more are
/// there from the first frame. Its colours belong to
/// the small spell's [tint].
List<Emitter> _vapourOf(
  VfxEffect medium,
  int tint, {
  List<int> which = const [0],
  double k = 0.62,
  double secs = 0.52,
  double few = 0.8,
  int start = 0,
  double x = 0,
  double y = 0,
}) => [
  for (final i in which)
    () {
      final j = _sized(medium.emitters[i], k).toJson();
      double at(String f) => (j[f]! as num).toDouble();
      final life = (j['life']! as List).cast<num>();
      j['life'] = [life[0] * secs, life[1] * secs];
      j['burst'] = (at('burst') * few).ceil() + (i == which.first ? start : 0);
      j['burstAt'] = at('burstAt') * secs;
      j['rate'] = at('rate') * few / secs;
      j['emitFor'] = ((j['emitFor'] as num?) ?? 0) * secs;
      final speed = (j['speed']! as List).cast<num>();
      j['speed'] = [speed[0] / secs, speed[1] / secs];
      j['gravity'] = at('gravity') / (secs * secs);
      j['drag'] = at('drag') / secs;
      final o = (j['offset'] as List?)?.cast<num>() ?? const [0, 0];
      j['offset'] = [o[0] + x, o[1] + y];
      j['homeTint'] = argbHex(tint);
      return Emitter.fromJson(j.cast<String, Object?>());
    }(),
];

/// A sign's coloured heart (a flame's yellow) belongs to the spell's own
/// [tint], and turns with any other; a white one stays white.
Emitter _hearted(Emitter e, int tint) {
  final c = e.colour.first.value;
  final white = (c & 0xFFFFFF) == _white;
  if (!e.ownColour || white) return e;
  return Emitter.fromJson(
    e.toJson()
      ..remove('ownColour')
      ..['homeTint'] = argbHex(tint),
  );
}

VfxEffect _smallSpell(
  String element,
  int seed,
  String anchor,
  int tint,
  int frames,
  List<Emitter> emitters, {
  double pivotY = 0.6,
  double sign = 1,
  List<Emitter> vapour = const [],
}) => VfxEffect(
  name: 'vape_${element}_small',
  frames: frames,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  edge: magicEdge,
  billboardMetres: 1.3,
  pivotY: pivotY,
  anchor: anchor,
  seed: seed,
  emitters: [
    ...vapour,
    // The dark rims the parts bring along are left out: the outline
    // does their work.
    for (final e in emitters)
      if (e.ownColour || (e.colour.first.value & 0xFF) >= 0x60)
        _hearted(_sized(e, _smallScale * sign), tint),
  ],
).withTint(tint);

const _fireTint = 0xFFFF6A20, _iceTint = 0xFF84CCFF, _boltTint = 0xFFFFE040;
const _windTint = 0xFF9CE8C0, _earthTint = 0xFFD8AC78, _waterTint = 0xFF3C8CFF;
const _lightTint = 0xFFFFE070, _darkTint = 0xFFA050FF;

/// Fire: three tongues leap up, the middle one tallest, and tear off.
final vapeFireSmall = _smallSpell(
  'fire',
  841,
  'hips',
  _fireTint,
  10,
  vapour: _vapourOf(vapeFire, _fireTint, k: 0.52, y: 0.05),
  sign: 1.15,
  [
    for (final (rgb, k, own) in const [
      (_rim, 1.28, false),
      (_white, 1.0, false),
      (0xFFF0A0, 0.5, true),
    ])
      for (final (x, dir, s, v, at) in const [
        (-0.15, 100.0, 0.2, 1.0, 0.03),
        (0.15, 80.0, 0.18, 0.9, 0.06),
        (0.0, 90.0, 0.32, 1.3, 0.0),
      ])
        _put(
          SpriteShape.flame,
          x,
          -0.22 + (own ? 0.0 : 0.02),
          at,
          0.48,
          [
            Key(0, s * k * 0.55),
            Key(0.25, s * k),
            Key(0.6, s * k * 0.85),
            Key(1, s * k * 0.2),
          ],
          _solid(rgb, hold: 0.9),
          dir: dir,
          speed: v,
          own: own,
        ),
    ..._bits(3, 0.15, y: 0.1, speed: 1.8, spread: 100, size: 0.03, gravity: 0),
  ],
);

/// Ice: three crystals snap up in a fan out of a low mist, stand, glint
/// and break.
final vapeIceSmall = _smallSpell(
  'ice',
  842,
  'hips',
  _iceTint,
  12,
  pivotY: 0.7,
  vapour: _vapourOf(vapeIce, _iceTint, which: [0, 3], k: 0.6),
  sign: 0.62,
  [
    for (final (rgb, k) in const [(0x304050, 1.24), (_white, 1.0)])
      for (final (x, dir, s, at) in const [
        (-0.2, 122.0, 0.44, 0.05),
        (0.21, 60.0, 0.48, 0.03),
        (0.0, 92.0, 0.64, 0.0),
      ])
        _put(
          SpriteShape.shard,
          x + 0.2 * s * math.cos(dir * math.pi / 180),
          -0.4 + 0.5 * s * math.sin(dir * math.pi / 180),
          at,
          0.45 - at,
          [
            Key(0, s * k * 0.5),
            Key(0.15, s * k * 1.08),
            Key(0.3, s * k),
            Key(1, s * k),
          ],
          _solid(rgb, hold: 0.95),
          dir: dir,
        ),
    _put(
      SpriteShape.star,
      0.05,
      0.2,
      0.18,
      0.2,
      const [Key(0, 0.06), Key(0.5, 0.26), Key(1, 0.04)],
      _solid(_white),
      own: true,
    ),
    ..._bits(
      5,
      0.44,
      y: -0.05,
      area: 0.25,
      speed: 2,
      size: 0.07,
      life: 0.26,
      sprite: SpriteShape.rock,
    ),
  ],
);

/// Lightning: one kinked bolt out of a scrap of dark cloud, a spark
/// where it lands.
final vapeLightningSmall = _smallSpell(
  'lightning',
  843,
  'feet',
  _boltTint,
  12,
  pivotY: 0.83,
  vapour: _vapourOf(vapeLightning, _boltTint, k: 0.5, start: 4),
  sign: 0.95,
  [
    for (final (at, life, m) in const [(0.06, 0.09, 1.0), (0.18, 0.16, -1.0)])
      ..._line(
        [
          (0.08 * m, 1.05, 0.09),
          (-0.14 * m, 0.72, 0.1),
          (0.12 * m, 0.62, 0.1),
          (-0.1 * m, 0.3, 0.09),
          (0.08 * m, 0.24, 0.08),
          (0.0, 0.0, 0.06),
        ],
        at,
        life,
        rim: 0.09,
        hold: 0.95,
      ),
    for (final (rgb, more) in const [(_rim, 0.09), (_white, 0.0)])
      for (final (x, y, dir) in const [
        (-0.34, 0.05, 172.0),
        (0.34, 0.05, 8.0),
        (-0.22, 0.2, 135.0),
        (0.22, 0.2, 45.0),
      ])
        _blade(x, y, dir, 0.2 + more, 0.07 + more, 0.12, 0.24, rgb),

    ..._bits(3, 0.18, y: 0.05, dir: 90, spread: 130, speed: 2, size: 0.035),
  ],
);

/// Wind: a gust draws one curl in the air, tail first, and it unwinds.
final vapeWindSmall = _smallSpell(
  'wind',
  844,
  'hips',
  _windTint,
  11,
  vapour: _vapourOf(
    vapeWind,
    _windTint,
    which: [0, 1],
    k: 0.5,
    few: 1.4,
    x: -0.5,
  ),
  sign: 0.8,
  [
    ...() {
      // From the tail at the left, over, and round into the curl.
      final pts = <(double, double, double)>[
        (-0.58, -0.17, 0.04),
        (-0.4, -0.2, 0.08),
        (-0.12, -0.18, 0.1),
        for (var i = 0; i <= 8; i++)
          () {
            final a = (-80 + i * 52) * math.pi / 180, r = 0.34 - i * 0.03;
            return (
              0.16 + r * math.cos(a),
              0.14 + r * math.sin(a),
              0.115 - i * 0.008,
            );
          }(),
      ];
      return [
        for (final body in const [false, true])
          for (var i = 0; i + 1 < pts.length; i++)
            ..._line(
              [pts[i], pts[i + 1]],
              i * 0.016,
              0.4 + i * 0.016,
            ).skip(body ? 1 : 0).take(1),
      ];
    }(),
    for (final (x, y, at) in const [(-0.3, 0.34, 0.1)])
      ..._line(
        [(x - 0.22, y, 0.03), (x, y + 0.03, 0.06), (x + 0.22, y, 0.03)],
        at,
        0.25,
        core: false,
      ),
  ],
);

/// Earth: the ground splits and heaves out a boulder with two lumps
/// and pebbles round it; they drop back into the dust.
final vapeEarthSmall = _smallSpell(
  'earth',
  845,
  'feet',
  _earthTint,
  11,
  pivotY: 0.85,
  vapour: _vapourOf(vapeEarth, _earthTint, which: [0, 1], k: 0.66),
  sign: 0.55,
  [
    // The ground splits: flat cracks both ways from under the boulder.
    for (final (rgb, more) in const [(_rim, 0.08), (0xC0B8B0, 0.0)])
      for (final (x, y, dir, len) in const [
        (-0.42, 0.02, 176.0, 0.5),
        (0.42, 0.02, 4.0, 0.5),
        (-0.24, 0.1, 150.0, 0.34),
        (0.26, 0.09, 28.0, 0.34),
      ])
        _blade(x, y, dir, len + more, 0.08 + more, 0, 0.5, rgb),
    // The boulder heaved out of it, two lumps with it: each a few
    // knobs in one dark edge, lit from the upper left.
    for (final (x, v, dir, size) in const [
      (-0.36, 2.5, 95.0, 0.5),
      (0.36, 2.7, 86.0, 0.42),
      (0.0, 3.0, 90.0, 1.0),
    ])
      for (final (rgb, more, k, up) in const [
        (_rim, 0.055, 1.0, 0.0),
        (0xB0A498, 0.0, 1.0, 0.0),
        (_white, 0.0, 0.58, 0.055),
      ])
        for (final (dx, dy, r) in const [
          (0.0, 0.0, 0.22),
          (0.15, 0.1, 0.13),
          (-0.17, 0.05, 0.14),
          (-0.04, 0.17, 0.13),
          (0.13, -0.13, 0.13),
          (-0.13, -0.13, 0.12),
        ])
          Emitter(
            burst: 1,
            offsetX: x + (dx - up) * size,
            offsetY: 0.16 + (dy + up) * size,
            lifeMin: 0.56,
            lifeMax: 0.56,
            speedMin: v,
            speedMax: v,
            direction: dir,
            gravity: -10.5,
            size: [
              Key(0, r * size * k + more),
              Key(0.85, r * size * k + more),
              Key(1, r * size * k * 0.5),
            ],
            colour: _solid(rgb, hold: 0.92),
          ),
    for (final (x, dir, v, s) in const [
      (-0.2, 104.0, 3.2, 0.08),
      (0.2, 75.0, 3.4, 0.09),
      (0.1, 80.0, 4.0, 0.06),
      (-0.1, 98.0, 3.8, 0.065),
    ])
      for (final (rgb, more) in const [(_rim, 0.04), (_white, 0.0)])
        Emitter(
          burst: 1,
          burstAt: 0.04,
          offsetX: x,
          offsetY: 0.1,
          lifeMin: 0.55,
          lifeMax: 0.55,
          speedMin: v,
          speedMax: v,
          direction: dir,
          gravity: -13,
          sprite: SpriteShape.rock,
          size: [Key(0, s + more)],
          colour: _solid(rgb, hold: 0.9),
        ),
  ],
);

/// Water: a crown of drops thrown up out of a flat ring of splash, a tall
/// one in the middle, falling back.
final vapeWaterSmall = _smallSpell(
  'water',
  846,
  'hips',
  _waterTint,
  11,
  pivotY: 0.7,
  vapour: _vapourOf(vapeWater, _waterTint, which: [0, 1], k: 0.52, x: -0.06),
  sign: 0.7,
  [
    for (final (rgb, more, k, own) in const [
      (_rim, 0.045, 1.0, false),
      (_white, 0.0, 1.0, false),
      (_white, 0.0, 0.4, true),
    ]) ...[
      if (!own)
        for (final (len, wide, at, life) in const [
          (0.6, 0.12, 0.0, 0.14),
          (1.0, 0.1, 0.12, 0.2),
        ])
          _blade(
            0,
            -0.38,
            0,
            len + more * 2,
            wide + more * 2,
            at,
            life,
            rgb,
            hold: 0.7,
          ),
      for (final (x, dir, v, s) in const [
        (-0.22, 108.0, 2.5, 0.075),
        (-0.1, 103.0, 3.2, 0.085),
        (0.0, 90.0, 3.9, 0.1),
        (0.1, 77.0, 3.2, 0.085),
        (0.22, 72.0, 2.5, 0.075),
      ])
        Emitter(
          burst: 1,
          offsetX: x,
          offsetY: -0.36,
          lifeMin: 2 * v / 12,
          lifeMax: 2 * v / 12,
          speedMin: v,
          speedMax: v,
          direction: dir,
          gravity: -12,
          trail: own ? 0 : 5,
          trailGap: 0.022,
          size: [Key(0, s * k + more), Key(1, s * k * 0.8 + more)],
          colour: _solid(rgb, hold: 0.9),
          ownColour: own,
        ),
    ],
  ],
);

/// Light: a thin shaft stands up from the ground and an eight-pointed
/// gleam opens at its head, two sparks climbing it.
final vapeHolySmall = _smallSpell(
  'holy',
  847,
  'feet',
  _lightTint,
  12,
  pivotY: 0.79,
  vapour: _vapourOf(
    vapeHoly,
    _lightTint,
    which: [0, 1],
    k: 0.6,
    few: 1.6,
    start: 2,
  ),
  sign: 0.86,
  [
    for (final (rgb, more, k, own) in const [
      (0x6A5A40, 0.09, 1.0, false),
      (_white, 0.0, 1.0, false),
      (_white, 0.0, 0.45, true),
    ]) ...[
      for (final (y, len, wide, at, life) in const [
        (0.2, 0.5, 0.12, 0.0, 0.06),
        (0.4, 0.86, 0.13, 0.06, 0.14),
      ])
        _blade(0, y, 90, len + more, wide * k + more, at, life, rgb, own: own),
      for (final (dir, len, wide) in const [
        (0.0, 0.8, 0.13),
        (90.0, 0.8, 0.13),
        (45.0, 0.66, 0.12),
        (135.0, 0.66, 0.12),
      ])
        _blade(
          0,
          0.8,
          dir,
          len * (own ? 0.7 : 1) + more,
          wide * k + more,
          0.12,
          0.4,
          rgb,
          own: own,
          hold: 0.5,
        ),
      for (final (x, at) in const [(-0.26, 0.1), (0.24, 0.2)])
        _put(
          SpriteShape.dot,
          x,
          0.15,
          at,
          0.42,
          [
            Key(0, 0.03 * k + more / 2),
            Key(0.4, 0.055 * k + more / 2),
            Key(1, 0.01),
          ],
          _solid(rgb),
          speed: 1.5,
          own: own,
        ),
    ],
  ],
);

/// Dark: a black cloud swells and five hooked tendrils close in on it; a
/// violet glint, and it sinks into itself.
final vapeDarkSmall = _smallSpell(
  'dark',
  848,
  'hips',
  _darkTint,
  10,
  pivotY: 0.5,
  vapour: _vapourOf(vapeDark, _darkTint, which: [0, 1], k: 0.5),
  sign: 0.75,
  [
    for (var i = 0; i < 5; i++)
      ...() {
        final a = (i * 72 + 20) * math.pi / 180;
        // Each arm: a bowed line from outside in to the ball.
        (double, double, double) p(double r, double bend, double w) =>
            (r * math.cos(a + bend), r * math.sin(a + bend), w);
        return [
          ..._line(
            [p(0.62, 0.75, 0.02), p(0.54, 0.45, 0.07), p(0.4, 0.2, 0.1)],
            0,
            0.124,
            core: false,
            hold: 0.95,
          ),
          ..._line(
            [p(0.54, 0.95, 0.02), p(0.44, 0.55, 0.08), p(0.22, 0.2, 0.11)],
            0.125,
            0.3,
            core: false,
          ),
        ];
      }(),
    _put(
      SpriteShape.star,
      0.0,
      0.0,
      0.36,
      0.24,
      const [Key(0, 0.1), Key(0.5, 0.4), Key(1, 0.05)],
      _solid(0xF0E0FF),
      own: true,
    ),
  ],
);

/// The eight small spells, in display order.
final smallSpells = [
  vapeFireSmall,
  vapeIceSmall,
  vapeLightningSmall,
  vapeWindSmall,
  vapeEarthSmall,
  vapeWaterSmall,
  vapeHolySmall,
  vapeDarkSmall,
];
