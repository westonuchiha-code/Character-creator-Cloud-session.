// Hits by the kind of attack, each light and heavy (the 'Hits' group):
// a heavy stab and a heavy blow, and claws, a bite and a whip in both
// weights. Drawn white and grey (a dark rim, a white heart) and given
// their colour with [VfxEffect.withTint], so any of [shootingTints]
// recolours them. (The light and heavy cut, the light stab and the light
// blow are in the library already: `sword_slash`, `heavy_slash`,
// `pierce`, `blunt_hit`, with `punch_impact` and `kick_impact`.)
part of 'shooting.dart';

const _rim = 0x3C3C3C, _white = 0xFFFFFF;

/// One still sprite at ([x], [y]) from [at] for [life] seconds.
Emitter _put(
  SpriteShape sprite,
  double x,
  double y,
  double at,
  double life,
  List<Key<double>> size,
  List<Key<int>> colour, {
  double dir = 90,
  double speed = 0.001,
  double stretch = 0,
  bool own = false,
}) => Emitter(
  burst: 1,
  burstAt: at,
  offsetX: x,
  offsetY: y,
  lifeMin: life,
  lifeMax: life,
  speedMin: speed,
  speedMax: speed,
  direction: dir,
  stretch: stretch,
  sprite: sprite,
  size: size,
  colour: colour,
  ownColour: own,
);

/// A still blade of colour: an ellipse [len] metres long and [wide]
/// metres across lying along [dir], pointed where it is thin. It thins
/// away over the last part of its life.
Emitter _blade(
  double x,
  double y,
  double dir,
  double len,
  double wide,
  double at,
  double life,
  int rgb, {
  bool own = false,
  double hold = 0.6,
}) => _put(
  SpriteShape.dot,
  x,
  y,
  at,
  life,
  [Key(0, wide / 2), Key(hold, wide / 2), Key(1, wide * 0.15)],
  [Key(0, 0xFF000000 | rgb), Key(0.95, 0xFF000000 | rgb), Key(1, rgb)],
  dir: dir,
  speed: 0.01,
  stretch: (len / wide - 1) / 0.01,
  own: own,
);

/// A line through [pts] (x, y, thickness), as blades end to end, dark
/// rims first: from [at] for [life] seconds.
List<Emitter> _line(
  List<(double, double, double)> pts,
  double at,
  double life, {
  double rim = 0.08,
  bool core = true,
  double hold = 0.7,
}) => [
  for (final (rgb, more, own, k) in [
    (_rim, rim, false, 1.0),
    (_white, 0.0, false, 1.0),
    if (core) (_white, 0.0, true, 0.45),
  ])
    for (var i = 0; i + 1 < pts.length; i++)
      () {
        final (x0, y0, w0) = pts[i];
        final (x1, y1, w1) = pts[i + 1];
        final dx = x1 - x0, dy = y1 - y0;
        return _blade(
          (x0 + x1) / 2,
          (y0 + y1) / 2,
          math.atan2(dy, dx) * 180 / math.pi,
          math.sqrt(dx * dx + dy * dy) * 1.5 + more,
          (w0 + w1) / 2 * k + more,
          at,
          life,
          rgb,
          own: own,
          hold: hold,
        );
      }(),
];

/// Bits thrown out of a hit: [n] in the tint's colour and [n] dark.
List<Emitter> _bits(
  int n,
  double at, {
  double x = 0,
  double y = 0,
  double dir = 90,
  double spread = 360,
  double speed = 3,
  double size = 0.05,
  double life = 0.35,
  double gravity = -7,
  double area = 0.1,
  SpriteShape sprite = SpriteShape.dot,
}) => [
  for (final (rgb, k) in const [(_rim, 1.1), (_white, 1.0)])
    Emitter(
      shape: EmitterShape.circle,
      radius: area,
      offsetX: x,
      offsetY: y,
      burst: n,
      burstAt: at,
      lifeMin: life * 0.7,
      lifeMax: life,
      speedMin: speed * 0.45,
      speedMax: speed,
      direction: dir,
      spread: spread,
      gravity: gravity,
      drag: 1.5,
      sprite: sprite,
      size: [Key(0, size * k), Key(0.6, size * k), Key(1, size * 0.4)],
      sizeJitter: 0.3,
      spinMin: 100,
      spinMax: 300,
      colour: _solid(rgb, hold: 0.85),
    ),
];

VfxEffect _hit(
  String name,
  int seed,
  double metres,
  int frames,
  int tint,
  List<Emitter> emitters, {
  double? aim,
  double pivotX = 0.5,
}) => VfxEffect(
  name: name,
  frames: frames,
  fps: 24,
  blend: BlendMode.alpha,
  billboardMetres: metres,
  pivotX: pivotX,
  anchor: 'chest',
  seed: seed,
  aimDegrees: aim,
  emitters: emitters,
).withTint(tint);

/// A heavy stab, going right: a lance of light drives in from the left
/// and out behind, the hole it makes opens as a tall slit, and a cone of
/// splinters is blown out at the back. `pierce` is the light one.
final stabHeavy = _hit(
  'stab_heavy',
  801,
  2.4,
  9,
  shootingTints['teal']!,
  aim: 0,
  [
    for (final (x, len, wide, at, life) in const [
      (-0.7, 0.8, 0.2, 0.0, 0.04),
      (-0.25, 1.75, 0.34, 0.04, 0.043),
      (0.2, 1.9, 0.2, 0.083, 0.17),
    ])
      for (final (rgb, more, k, own) in const [
        (_rim, 0.1, 1.0, false),
        (_white, 0.0, 1.0, false),
        (_white, 0.0, 0.5, true),
      ])
        _blade(
          x,
          0,
          0,
          len * (own ? 0.8 : 1) + more,
          wide * k + more,
          at,
          life,
          rgb,
          own: own,
        ),
    // The cone out of the back.
    for (final (rgb, k) in const [(_rim, 1.35), (_white, 1.0)])
      for (final (dir, v, s) in const [
        (40.0, 1.7, 0.4),
        (17.0, 2.0, 0.46),
        (-17.0, 2.1, 0.46),
        (-40.0, 1.6, 0.4),
      ])
        _put(
          SpriteShape.shard,
          0.34 * math.cos(dir * math.pi / 180),
          0.34 * math.sin(dir * math.pi / 180),
          0.083,
          0.26,
          [Key(0, s * k), Key(0.5, s * k), Key(1, s * k * 0.45)],
          _solid(rgb, hold: 0.85),
          dir: dir,
          speed: v,
        ),
    // The slit the point went in by.
    for (final (rgb, w, l, own) in const [
      (_rim, 0.28, 1.3, false),
      (_white, 0.17, 1.14, false),
      (_white, 0.08, 0.8, true),
    ])
      _put(
        SpriteShape.dot,
        0,
        0,
        0.083,
        0.26,
        [Key(0, w * 0.4), Key(0.3, w * 0.5), Key(1, w * 0.1)],
        _solid(rgb, hold: 0.9),
        speed: 0.01,
        stretch: (l / w - 1) / 0.01,
        own: own,
      ),
    ..._bits(4, 0.1, x: 0.3, dir: 0, spread: 70, speed: 3.4),
  ],
);

/// A heavy blow: a fat eight-pointed star squashed wide by the force,
/// cracks jumping out past it and lumps knocked loose. `blunt_hit` (a
/// ring and dust) is the light one.
final bluntHeavy = _hit('blunt_heavy', 802, 2.4, 11, 0xFFFF8A1C, [
  ..._bluntStar,
  // The cracks left when the star is gone.
  for (final (rgb, k) in const [(_rim, 1.0), (_white, 0.8)])
    for (final dir in const [12.0, 75.0, 140.0, 200.0, 262.0, 318.0])
      _put(
        SpriteShape.zap,
        0.62 * math.cos(dir * math.pi / 180) + (k < 1 ? 0.03 : 0),
        0.55 * math.sin(dir * math.pi / 180) + (k < 1 ? 0.04 : 0),
        0.083,
        0.27,
        [Key(0, 0.36 * k), Key(1, 0.46 * k)],
        _solid(rgb),
        dir: dir,
      ),
  for (final (x, dir) in const [(-0.62, 120.0), (0.62, 60.0)])
    ..._bits(
      3,
      0.083,
      x: x,
      y: 0.1,
      area: 0.12,
      speed: 2.2,
      dir: dir,
      spread: 90,
      size: 0.12,
      life: 0.45,
      sprite: SpriteShape.rock,
    ),
]);

/// The way each point of [bluntHeavy]'s star goes, and its size.
const _bluntPoints = [
  (0.0, 0.7),
  (180.0, 0.7),
  (34.0, 0.6),
  (146.0, 0.6),
  (214.0, 0.6),
  (326.0, 0.6),
  (90.0, 0.5),
  (270.0, 0.5),
];

/// [bluntHeavy]'s star: its dark rim, its colour and its white heart.
final _bluntStar = [
  for (final (rgb, k, own) in const [
    (_rim, 1.22, false),
    (_white, 1.0, false),
    (_white, 0.55, true),
  ])
    for (final (dir, s) in _bluntPoints)
      _put(
        SpriteShape.shard,
        s * k * 0.5 * math.cos(dir * math.pi / 180),
        s * k * 0.5 * math.sin(dir * math.pi / 180),
        0,
        0.2,
        [
          Key(0, s * k * 0.7),
          Key(0.2, s * k * 1.05),
          Key(0.65, s * k),
          Key(1, s * k * 0.3),
        ],
        _solid(rgb, hold: 0.95),
        dir: dir,
        own: own,
      ),
];

/// [bluntHeavy] in the clean look: the same star at the same times, with
/// smooth edges, a light line down each point and room for its tips.
/// Where the other leaves cracks and lumps, long slivers shoot out from
/// behind it and small shards are knocked loose at both sides, all
/// thinning away to nothing.
final bluntHeavyClean = VfxEffect(
  name: 'blunt_heavy$cleanSuffix',
  frames: bluntHeavy.ownFrames,
  endingFrames: bluntHeavy.ending,
  fps: bluntHeavy.fps,
  blend: bluntHeavy.blend,
  billboardMetres: 2.8,
  anchor: bluntHeavy.anchorName,
  seed: bluntHeavy.seed,
  pixelScale: 1,
  smooth: true,
  tint: bluntHeavy.tint,
  emitters: [
    // (The slivers and the shards first: they come out from behind the star.)
    for (final (dir, len) in const [
      (17.0, 0.62),
      (62.0, 0.5),
      (118.0, 0.5),
      (163.0, 0.62),
      (197.0, 0.62),
      (242.0, 0.5),
      (298.0, 0.5),
      (343.0, 0.62),
    ])
      for (final (rgb, wide, more, own) in const [
        (_rim, 0.085, 0.09, false),
        (_white, 0.05, 0.0, false),
        (_white, 0.02, -0.1, true),
      ])
        _put(
          SpriteShape.dot,
          0.42 * math.cos(dir * math.pi / 180),
          0.36 * math.sin(dir * math.pi / 180),
          0,
          0.4,
          [
            Key(0, wide / 2),
            Key(0.45, wide / 2),
            Key(0.75, wide * 0.3),
            const Key(1, 0),
          ],
          _solid(rgb, hold: 1),
          dir: dir,
          speed: 1.6,
          stretch: ((len + more) / wide - 1) / 1.6,
          own: own,
        ),
    // The shards: a dark rim and its colour, flying as one.
    for (final (x, y, dir, v, r) in const [
      (-0.6, 0.3, 138.0, 1.9, 0.2),
      (-0.3, 0.42, 108.0, 2.2, 0.15),
      (-0.72, 0.0, 176.0, 1.7, 0.16),
      (0.6, 0.32, 44.0, 2.0, 0.18),
      (0.26, 0.44, 76.0, 2.3, 0.16),
      (0.72, 0.02, 6.0, 1.6, 0.17),
    ])
      for (final (rgb, k) in const [(_rim, 1.35), (_white, 1.0)])
        Emitter(
          burst: 1,
          burstAt: 0.083,
          offsetX: x,
          offsetY: y,
          lifeMin: 0.38,
          lifeMax: 0.38,
          speedMin: v,
          speedMax: v,
          direction: dir,
          gravity: -6,
          drag: 1.5,
          sprite: SpriteShape.shard,
          size: [Key(0, r * k), Key(0.5, r * k), const Key(1, 0)],
          colour: _solid(rgb, hold: 1),
        ),
    // Under its middle, so no gap shows between its points.
    for (final (rgb, r, own) in const [
      (_rim, 0.2, false),
      (_white, 0.16, false),
      (_white, 0.1, true),
    ])
      _put(
        SpriteShape.dot,
        0,
        0,
        0,
        0.2,
        [Key(0, r), Key(0.65, r), Key(1, r * 0.6)],
        _solid(rgb, hold: 0.95),
        own: own,
      ),
    ..._bluntStar,
    // The light line down each point.
    for (final (dir, s) in _bluntPoints)
      _put(
        SpriteShape.dot,
        s * 0.6 * math.cos(dir * math.pi / 180),
        s * 0.6 * math.sin(dir * math.pi / 180),
        0,
        0.2,
        [
          const Key(0, 0.011),
          const Key(0.2, 0.017),
          const Key(0.65, 0.016),
          const Key(1, 0.006),
        ],
        _solid(_white, hold: 0.95),
        dir: dir,
        speed: 0.01,
        stretch: (s * 1.5 / 0.034 - 1) / 0.01,
        own: true,
      ),
  ],
);

/// One claw's rake: down and to the left from ([x], [y]), curving.
List<Emitter> _rake(double x, double y, double big) => [
  // The point going in.
  for (final (rgb, more) in const [(_rim, 0.08), (_white, 0.0)])
    _blade(
      x,
      y - 0.08 * big,
      265,
      0.3 * big + more,
      0.1 * big + more,
      0,
      0.05,
      rgb,
      hold: 0.9,
    ),
  for (final (rgb, w, own) in [
    (_rim, 0.105, false),
    (_white, 0.075, false),
    (_white, 0.035, true),
  ])
    Emitter(
      rate: 300,
      emitFor: 0.08,
      orbit: -1.25 * big,
      orbitHz: 1.65,
      offsetX: x,
      offsetY: y,
      lifeMin: 0.2,
      lifeMax: 0.24,
      size: [
        Key(0, w * 0.5 * big),
        Key(0.2, w * big),
        Key(0.6, w * 0.9 * big),
        Key(own ? 0.8 : 1, w * (own ? 0 : 0.15)),
      ],
      colour: _solid(rgb, hold: 0.95),
      ownColour: own,
    ),
];

/// A claw's scratch: three lines raked down side by side, the middle one
/// longest, a few drops off their ends.
final clawLight = _hit('claw_light', 803, 1.6, 9, shootingTints['red']!, [
  for (final (x, y) in const [(-0.12, 0.42), (0.2, 0.5), (0.52, 0.42)])
    ..._rake(x, y, 0.8),
  ..._bits(3, 0.08, x: -0.25, y: -0.35, dir: 235, spread: 60, speed: 1.6),
]);

/// A heavy claw: three gashes half as big again, torn open wide, then
/// strips of what was hit flying off along the rake.
final clawHeavy = _hit('claw_heavy', 804, 3.2, 10, shootingTints['red']!, [
  for (final (x, y) in const [(-0.22, 0.72), (0.28, 0.85), (0.78, 0.72)])
    ..._rake(x, y, 1.35),
  ..._bits(
    4,
    0.1,
    x: -0.35,
    y: -0.5,
    dir: 215,
    spread: 90,
    speed: 2.4,
    size: 0.12,
    area: 0.3,
    life: 0.33,
    gravity: -4,
    sprite: SpriteShape.rock,
  ),
]);

/// Two rows of teeth that come together over ([0, 0]) in [shut] seconds
/// and stay shut for [hold]: [teeth] is each tooth's place along the jaw
/// and its length.
List<Emitter> _jaws(
  List<(double, double)> teeth, {
  required double open,
  required double shut,
  required double hold,
  required double gum,
}) => [
  for (final up in const [true, false])
    for (final (moving, at, life) in [(true, 0.0, shut), (false, shut, hold)])
      ...() {
        final s = up ? 1.0 : -1.0, dir = up ? 270.0 : 90.0;
        final off = up ? 0.0 : 0.5;
        final from = moving ? open : 0.0;
        final v = moving ? open / shut : 0.001;
        final w = teeth.last.$1 - teeth.first.$1;
        List<Key<int>> c(int rgb) =>
            moving ? [Key(0, 0xFF000000 | rgb)] : _solid(rgb, hold: 0.85);
        // Each row is a bow: the ends hang nearer the other jaw.
        double back(double x) => 0.1 * math.cos(x / w * math.pi) * w;
        return [
          for (final (rgb, k, own) in const [
            (_rim, 1.35, false),
            (0xFFF6E0, 1.0, true),
          ])
            for (final (i, (x, len)) in teeth.indexed)
              _put(
                SpriteShape.shard,
                x + off * (i < teeth.length - 1 ? teeth[i + 1].$1 - x : 0.12),
                s * (from + len * 0.35 + back(x)),
                at,
                life,
                [Key(0, len * k)],
                c(rgb),
                dir: dir,
                speed: v,
                own: own,
              ),
          // The gum the teeth stand in.
          for (final (rgb, more) in const [(_rim, 0.07), (_white, 0.0)])
            for (var i = -3; i <= 3; i++)
              _put(
                SpriteShape.dot,
                i * w * 0.15 + off * 0.24,
                s * (from + teeth.first.$2 * 1.0 + back(i * w * 0.15)),
                at,
                life,
                [Key(0, (gum + more) / 2)],
                c(rgb),
                dir: dir,
                speed: v,
              ),
        ];
      }(),
];

/// A nip: a small mouth of pointed teeth snaps shut and lets go.
final biteLight = _hit('bite_light', 805, 2.0, 9, shootingTints['red']!, [
  // The bits fly out from behind the teeth.
  ..._bits(4, 0.09, area: 0.3, speed: 2.4, spread: 360),
  ..._jaws(
    const [(-0.46, 0.32), (-0.23, 0.42), (0, 0.28), (0.23, 0.42), (0.46, 0.32)],
    open: 0.42,
    shut: 0.083,
    hold: 0.17,
    gum: 0.14,
  ),
]);

/// A heavy bite.
final biteHeavy = _hit('bite_heavy', 806, 3.2, 13, shootingTints['red']!, [
  // The bits fly out from behind the teeth.
  ..._bits(
    8,
    0.13,
    area: 0.6,
    speed: 4.4,
    spread: 360,
    size: 0.13,
    life: 0.42,
    sprite: SpriteShape.rock,
  ),
  ..._jaws(
    const [
      (-0.72, 0.5),
      (-0.43, 0.7),
      (-0.14, 0.42),
      (0.14, 0.42),
      (0.43, 0.7),
      (0.72, 0.5),
    ],
    open: 0.7,
    shut: 0.125,
    hold: 0.28,
    gum: 0.2,
  ),
]);

/// Where the lash is at [k] (0 the hand's side, 1 the tip) with a wave
/// [high] metres tall, [turns] long and [phase] along, over [reach]
/// metres ending at the pivot.
List<(double, double, double)> _lash(
  double reach,
  double high,
  double turns,
  double phase,
  double thick, {
  double to = 1,
  int n = 9,
}) => [
  for (var i = 0; i <= n; i++)
    () {
      final k = i / n * to;
      return (
        -reach * (1 - k),
        high * (1 - k) * math.sin(2 * math.pi * (turns * k + phase)),
        thick * (1 - 0.6 * k),
      );
    }(),
];

/// The crack at a whip's tip: a thin four-pointed star, long upright.
List<Emitter> _crack(double at, double s, double life) => [
  for (final (rgb, more, own) in const [
    (_rim, 0.1, false),
    (_white, 0.0, false),
  ])
    for (final (dir, len, w) in const [
      (45.0, 0.72, 0.09),
      (135.0, 0.72, 0.09),
      (90.0, 1.15, 0.2),
      (0.0, 0.85, 0.16),
    ])
      _blade(
        0,
        0,
        dir,
        len * s + more,
        w * s + more,
        at,
        life,
        rgb,
        own: own,
        hold: 0.3,
      ),
  _put(
    SpriteShape.dot,
    0,
    0,
    at,
    life * 0.6,
    [Key(0, 0.15 * s), Key(1, 0.05 * s)],
    _solid(_white),
    own: true,
  ),
];

/// A whip's lash from the left: the wave runs down it, it snaps straight
/// and cracks at the tip.
final whipLight = _hit(
  'whip_light',
  807,
  2.8,
  9,
  shootingTints['gold']!,
  aim: 0,
  pivotX: 0.72,
  [
    ..._line(
      _lash(1.35, 0.55, 1.1, 0.05, 0.12, to: 0.75),
      0,
      0.04,
      core: false,
    ),
    ..._line(_lash(1.35, 0.4, 1.1, 0.4, 0.12), 0.04, 0.04, core: false),
    ..._line(_lash(1.35, 0.06, 0.6, 0.2, 0.12), 0.08, 0.15, core: false),
    ..._bits(3, 0.09, dir: 0, spread: 150, speed: 2.6, size: 0.04),
    ..._crack(0.0833, 0.8, 0.2),
  ],
);

/// A coil of whip round the target, [w] metres wide: three turns seen in
/// front, joined by thin ones behind.
List<Emitter> _coil(double w, double at, double life) => [
  // Behind: from the right end of a turn back up to the left of the next.
  for (final y in const [0.2, -0.12])
    for (final (rgb, more) in const [(_rim, 0.07), (0x909090, 0.0)])
      _blade(
        0,
        y,
        198,
        w * 1.05 + more,
        0.09 + more,
        at,
        life,
        rgb,
        hold: 0.95,
      ),
  for (final y in const [0.38, 0.06, -0.26])
    ..._line(
      [
        for (var i = 0; i <= 5; i++)
          (
            -w / 2 + w * i / 5,
            y - 0.12 * i / 5 - 0.12 * math.sin(i / 5 * math.pi),
            0.14,
          ),
      ],
      at,
      life,
      core: false,
      hold: 0.95,
    ),
];

/// A heavy lash: it winds round the target in three coils, pulls tight
/// and bursts off it with a big crack.
final whipHeavy = _hit(
  'whip_heavy',
  808,
  3.8,
  14,
  shootingTints['gold']!,
  aim: 0,
  pivotX: 0.66,
  [
    ..._line(_lash(1.8, 0.95, 1.1, 0.05, 0.2, to: 0.75), 0, 0.04, core: false),
    ..._line(_lash(1.8, 0.7, 1.1, 0.4, 0.2), 0.04, 0.043, core: false),
    for (final (w, at, life) in const [
      (1.05, 0.083, 0.125),
      (0.62, 0.208, 0.083),
    ]) ...[
      ..._line(
        [
          (-1.8, 0.0, 0.2),
          (-1.35, 0.1, 0.18),
          (-0.95, 0.24, 0.16),
          (-w / 2, 0.38, 0.14),
        ],
        at,
        life,
        core: false,
        hold: 0.95,
      ),
      ..._coil(w, at, life),
    ],
    ..._bits(7, 0.3, area: 0.35, speed: 4, size: 0.07, life: 0.36, spread: 360),
    ..._crack(0.291, 1.6, 0.22),
  ],
);

/// Every hit made here, in display order.
final hitEffects = [
  stabHeavy,
  bluntHeavy,
  clawLight,
  clawHeavy,
  biteLight,
  biteHeavy,
  whipLight,
  whipHeavy,
];
