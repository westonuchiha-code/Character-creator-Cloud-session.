// What monsters do when they attack (the 'Monster attacks' group): fire,
// ice and poison breathed out in a cone, a spat blob and its splat, a web
// shot out and the web it leaves, a spore cloud, a roar's ring, a stomp
// that throws stones, a life drain and the dust of a dive. Drawn white
// and grey like the hits and given their colour with
// [VfxEffect.withTint]. (Straight jets from a mouth are in the library
// already: `fire_stream`, the `vape_*_cast` ones; so are a small landing,
// `landing_dust`, and an acid splash, `acid_splash`.)
part of 'shooting.dart';

/// How far the breaths, the web and the drain reach, in metres.
const monsterReach = 2.5;

VfxEffect _monster(
  String name,
  int seed,
  double metres,
  int frames,
  double fps,
  String anchor,
  int tint,
  List<Emitter> emitters, {
  double pivotX = 0.5,
  double pivotY = 0.5,
  double? aim,
  double? reach,
  double? travel,
  bool loop = false,
  bool dither = false,
}) => VfxEffect(
  name: name,
  frames: frames,
  fps: fps,
  loop: loop,
  dither: dither,
  blend: BlendMode.alpha,
  billboardMetres: metres,
  pivotX: pivotX,
  pivotY: pivotY,
  anchor: anchor,
  seed: seed,
  aimDegrees: aim,
  reachMetres: reach,
  travelSeconds: travel,
  emitters: emitters,
).withTint(tint);

/// One layer of a breath: thrown right in a cone [spread] degrees wide,
/// streaming for [secs], the sprites growing as they go.
Emitter _breath(
  SpriteShape sprite,
  double rate,
  double spread,
  (double, double) speed,
  (double, double) life,
  (double, double) size,
  List<Key<int>> colour, {
  double secs = 0.7,
  double drag = 1.2,
  double gravity = 0,
  bool own = false,
  int? home,
  double jitter = 0.3,
}) => Emitter(
  rate: rate,
  emitFor: secs,
  offsetX: 0.05,
  lifeMin: life.$1,
  lifeMax: life.$2,
  speedMin: speed.$1,
  speedMax: speed.$2,
  direction: 0,
  spread: spread,
  drag: drag,
  gravity: gravity,
  sprite: sprite,
  size: [Key(0, size.$1), Key(0.6, size.$2), Key(1, size.$2 * 0.8)],
  sizeJitter: jitter,
  spinMin: 20,
  spinMax: 80,
  colour: colour,
  ownColour: own,
  homeTint: home,
);

/// What is at the lips in the very first frame of a breath.
List<Emitter> _firstPuff(SpriteShape sprite) => [
  for (final (rgb, size) in const [(_rim, 0.24), (_white, 0.17)])
    _put(
      sprite,
      0.12,
      0,
      0,
      0.12,
      [Key(0, size)],
      [Key(0, 0xFF000000 | rgb)],
      dir: 0,
      speed: 1.5,
    ),
];

/// Fire breathed out: flame tongues in a widening cone, a pale-yellow
/// heart near the mouth, dark ends.
final fireBreath = _monster(
  'fire_breath',
  821,
  4.0,
  20,
  16,
  'mouth',
  0xFFFF7A1E,
  pivotX: 0.08,
  aim: 0,
  reach: monsterReach,
  travel: 0.45,
  [
    ..._firstPuff(SpriteShape.flame),
    _breath(
      SpriteShape.flame,
      84,
      52,
      (5.4, 7.2),
      (0.46, 0.56),
      (0.1, 0.46),
      const [
        Key(0, 0xFFFF7A1E),
        Key(0.45, 0xFFFF7A1E),
        Key(0.75, 0xFFA0360D),
        Key(0.95, 0xFF501B07),
        Key(1, 0x00401305),
      ],
      home: 0xFFFF7A1E,
    ),
    _breath(
      SpriteShape.flame,
      54,
      30,
      (5.0, 7.5),
      (0.28, 0.4),
      (0.08, 0.28),
      const [
        Key(0, 0xFFFFFFFF),
        Key(0.4, 0xFFFFF4A0),
        Key(0.9, 0xFFFFD040),
        Key(1, 0x00FFB020),
      ],
      home: 0xFFFF7A1E,
    ),
  ],
);

/// Ice breathed out: long crystals flying in a cone out of a flat pale
/// mist, frost falling from it.
final iceBreath = _monster(
  'ice_breath',
  822,
  4.0,
  20,
  16,
  'mouth',
  0xFF50B4FF,
  pivotX: 0.08,
  aim: 0,
  reach: monsterReach,
  travel: 0.4,
  dither: true,
  [
    ..._firstPuff(SpriteShape.shard),
    _breath(
      SpriteShape.puff,
      34,
      52,
      (4.6, 7.2),
      (0.45, 0.6),
      (0.12, 0.46),
      const [Key(0, 0xE0FFFFFF), Key(0.6, 0xB0FFFFFF), Key(1, 0x00FFFFFF)],
    ),
    for (final (rate, rgb, size) in const [
      (13.0, 0x90B4D8, 0.52),
      (30.0, 0xFFFFFF, 0.5),
    ])
      _breath(
        SpriteShape.shard,
        rate,
        52,
        (5.6, 7.6),
        (0.38, 0.5),
        (size * 0.6, size),
        _solid(rgb, hold: 0.85),
        drag: 1,
      ),
    _breath(
      SpriteShape.dot,
      34,
      50,
      (2.5, 6.0),
      (0.4, 0.7),
      (0.03, 0.035),
      _solid(_white),
      gravity: -3,
      own: true,
    ),
  ],
).withEdge(magicEdge);

/// Poison breathed out: fat lumps of vapour rolling out slowly in a
/// sagging cone, bubbles swelling and popping in it.
final poisonBreath = _monster(
  'poison_breath',
  823,
  4.0,
  24,
  16,
  'mouth',
  0xFF7CD838,
  pivotX: 0.08,
  pivotY: 0.46,
  aim: 0,
  reach: monsterReach,
  travel: 0.6,
  dither: true,
  [
    ..._firstPuff(SpriteShape.billow),
    _breath(
      SpriteShape.billow,
      46,
      48,
      (5.6, 7.4),
      (0.7, 0.9),
      (0.1, 0.44),
      const [
        Key(0, 0xFFFFFFFF),
        Key(0.35, 0xFFFFFFFF),
        Key(0.75, 0xF0807888),
        Key(1, 0x00605868),
      ],
      drag: 2.1,
      gravity: -0.7,
    ),
    for (final (rate, rgb, size) in const [
      (10.0, 0xF4FFB0, 0.13),
      (7.0, 0x2A3A18, 0.1),
    ])
      _breath(
        SpriteShape.ring,
        rate,
        44,
        (5.0, 7.2),
        (0.6, 0.95),
        (0.02, size),
        _solid(rgb, hold: 0.9),
        drag: 2.1,
        gravity: 0.6,
        own: rgb > 0x800000,
      ),
  ],
);

/// A blob of spit in the air (a loop the game moves): a wobbling glossy
/// lump going right with a tail, drips falling from it.
final spitBlob = _monster(
  'spit_blob',
  824,
  1.2,
  8,
  16,
  'mouth',
  shootingTints['violet']!,
  pivotX: 0.62,
  aim: 0,
  loop: true,
  [
    for (final (rgb, more) in const [(_rim, 0.055), (_white, 0.0)]) ...[
      for (final (x, r, w) in const [
        (-0.36, 0.05, 0.02),
        (-0.25, 0.085, -0.025),
        (-0.12, 0.13, 0.025),
        (0.03, 0.18, -0.02),
      ])
        _put(
          SpriteShape.dot,
          x,
          w * 0.6,
          0,
          0.5,
          [
            Key(0, r + more),
            Key(0.25, r + w + more),
            Key(0.5, r + more),
            Key(0.75, r - w + more),
            Key(1, r + more),
          ],
          [Key(0, 0xFF000000 | rgb)],
        ),
      Emitter(
        offsetX: -0.2,
        offsetY: -0.05,
        rate: 6,
        lifeMin: 0.3,
        lifeMax: 0.4,
        speedMin: 1,
        speedMax: 1.4,
        direction: 190,
        spread: 30,
        gravity: -5,
        size: [Key(0, 0.045), Key(1, 0.03)],
        colour: _solid(rgb),
      ),
    ],
    // The shine on it.
    _put(
      SpriteShape.dot,
      0.07,
      0.08,
      0,
      0.5,
      const [Key(0, 0.045), Key(0.5, 0.06), Key(1, 0.045)],
      const [Key(0, 0xFFFFFFFF)],
      own: true,
    ),
  ],
);

const _lobesOut = [
  (8.0, 0.62),
  (50.0, 0.44),
  (88.0, 0.6),
  (128.0, 0.42),
  (170.0, 0.66),
  (214.0, 0.42),
  (246.0, 0.5),
  (292.0, 0.44),
  (330.0, 0.5),
];

/// The blob's splat: it bursts flat into a star of round-ended fingers,
/// sticks, runs down in long drips and lets go.
final spitSplat = _monster(
  'spit_splat',
  825,
  2.0,
  16,
  16,
  'chest',
  shootingTints['violet']!,
  pivotY: 0.41,
  [
    ..._bits(5, 0, area: 0.3, speed: 3.6, size: 0.06, life: 0.35),
    for (final (rgb, more) in const [(_rim, 0.07), (_white, 0.0)]) ...[
      // The drips behind.
      for (final (x, y, v, at) in const [
        (-0.3, -0.12, 1.3, 0.1),
        (-0.06, -0.3, 1.8, 0.13),
        (0.2, -0.16, 1.5, 0.08),
        (0.42, -0.1, 0.9, 0.16),
      ])
        Emitter(
          burst: 1,
          burstAt: at,
          offsetX: x,
          offsetY: y,
          lifeMin: 0.78,
          lifeMax: 0.78,
          speedMin: v,
          speedMax: v,
          direction: 270,
          drag: 1.6,
          trail: 9,
          trailGap: 0.045,
          size: [
            Key(0, 0.05 + more / 2),
            Key(0.75, 0.065 + more / 2),
            Key(1, 0.02),
          ],
          colour: _solid(rgb, hold: 0.9),
        ),
      for (final (dir, len) in _lobesOut) ...[
        _blade(
          len * 0.45 * math.cos(dir * math.pi / 180),
          len * 0.45 * math.sin(dir * math.pi / 180),
          dir,
          len + more,
          0.17 + more,
          0,
          0.62,
          rgb,
          hold: 0.75,
        ),
        _put(
          SpriteShape.dot,
          len * math.cos(dir * math.pi / 180),
          len * math.sin(dir * math.pi / 180),
          0.05,
          0.55,
          [
            Key(0, 0.05 + more / 2),
            Key(0.12, 0.085 + more / 2),
            Key(0.75, 0.075 + more / 2),
            Key(1, 0.01),
          ],
          _solid(rgb, hold: 0.95),
        ),
      ],
      _put(SpriteShape.dot, 0, 0, 0, 0.62, [
        Key(0, 0.2 + more / 2),
        Key(0.1, 0.32 + more / 2),
        Key(0.7, 0.28 + more / 2),
        Key(1, 0.04),
      ], _solid(rgb, hold: 0.95)),
    ],
    // Wet shine.
    for (final (x, y, r) in const [(-0.1, 0.13, 0.07), (0.06, 0.18, 0.035)])
      _put(
        SpriteShape.dot,
        x,
        y,
        0.05,
        0.45,
        [Key(0, r), Key(0.7, r), Key(1, 0)],
        _solid(_white),
        own: true,
      ),
  ],
);

/// Threads: thin lines from point to point, each with a dark edge.
List<Emitter> _threads(
  List<(double, double, double, double)> lines,
  double at,
  double life, {
  double wide = 0.055,
  double hold = 0.85,
}) => [
  for (final (rgb, more) in const [(0x404858, 0.075), (0xF4F8FF, 0.0)])
    for (final (x0, y0, x1, y1) in lines)
      () {
        final dx = x1 - x0, dy = y1 - y0;
        return _blade(
          (x0 + x1) / 2,
          (y0 + y1) / 2,
          math.atan2(dy, dx) * 180 / math.pi,
          math.sqrt(dx * dx + dy * dy) * 1.2 + more,
          wide + more,
          at,
          life,
          rgb,
          hold: hold,
        );
      }(),
];

/// A net side on, opening to the right: from its knot at [x] to its
/// front at [x] + [deep], [half] metres to each side.
List<(double, double, double, double)> _net(
  double x,
  double deep,
  double half,
) {
  const rows = [-1.0, -0.5, 0.0, 0.5, 1.0];
  (double, double) p(double r, double k) =>
      (x + deep * k * (1 - 0.22 * r * r), half * r * k);
  return [
    for (final r in rows) (x, 0, p(r, 1).$1, p(r, 1).$2),
    for (final k in const [0.55, 1.0])
      for (var i = 0; i + 1 < rows.length; i++)
        (
          p(rows[i], k).$1,
          p(rows[i], k).$2,
          p(rows[i + 1], k).$1,
          p(rows[i + 1], k).$2,
        ),
  ];
}

/// A web shot out: a thread from the mouth, the net at its end opening
/// as it flies, spread wide at the target.
final webShot = _monster(
  'web_shot',
  826,
  3.4,
  12,
  20,
  'mouth',
  0xFFFFFFFF,
  pivotX: 0.08,
  aim: 0,
  reach: monsterReach,
  travel: 0.15,
  [
    ..._threads([(0, 0, 0.45, 0), ..._net(0.4, 0.35, 0.16)], 0, 0.049),
    ..._threads([(0, 0, 0.9, 0.05), ..._net(0.9, 0.6, 0.36)], 0.05, 0.049),
    ..._threads(
      [(0.1, 0.02, 0.9, 0.08), (0.9, 0.08, 1.6, 0), ..._net(1.6, 0.75, 0.62)],
      0.1,
      0.049,
    ),
    ..._threads(
      [(0.5, -0.06, 1.2, 0.02), (1.2, 0.02, 1.9, 0), ..._net(1.85, 0.8, 0.95)],
      0.15,
      0.41,
      hold: 0.4,
    ),
  ],
);

/// The web left on what was caught (a loop): eight threads out from the
/// middle and three rounds between them, drops of dew winking on it.
final webLeft = _monster(
  'web_left',
  827,
  2.4,
  12,
  8,
  'chest',
  0xFFFFFFFF,
  loop: true,
  () {
    const outs = [1.0, 0.86, 1.08, 0.9, 1.02, 0.84, 1.08, 0.92];
    (double, double) p(int i, double r) {
      final a = (i * 45 + 14 + (i.isEven ? 6 : -4)) * math.pi / 180;
      return (r * outs[i % 8] * math.cos(a), r * outs[i % 8] * math.sin(a));
    }

    return [
      ..._threads(
        [
          for (final r in const [0.3, 0.58, 0.86])
            for (var i = 0; i < 8; i++)
              (p(i, r).$1, p(i, r).$2, p(i + 1, r).$1, p(i + 1, r).$2),
          for (var i = 0; i < 8; i++) (0, 0, p(i, 0.99).$1, p(i, 0.99).$2),
        ],
        0,
        1.5,
        hold: 1,
      ).map(_everlasting),
      for (final (i, r, at) in const [
        (0, 0.58, 0.0),
        (2, 0.86, 0.5),
        (3, 0.3, 1.0),
        (5, 0.58, 0.25),
        (6, 0.86, 0.75),
        (7, 0.58, 1.2),
      ])
        _put(
          SpriteShape.star,
          p(i, r).$1,
          p(i, r).$2,
          at,
          0.45,
          const [Key(0, 0.05), Key(0.5, 0.17), Key(1, 0.05)],
          _solid(_white),
          own: true,
        ),
    ];
  }(),
);

/// [e] without its fade: it is there for the whole loop.
Emitter _everlasting(Emitter e) {
  final j = e.toJson();
  j['colour'] = [
    [0, argbHex(e.colour.first.value)],
  ];
  j['size'] = [
    [0, e.size.first.value],
  ];
  // A blade drifts a hair along its length to know which way it lies:
  // over a loop that would snap back, so it drifts a thousandth of it.
  j['speed'] = [e.speedMin / 1000, e.speedMax / 1000];
  j['stretch'] = e.stretch * 1000;
  return Emitter.fromJson(j);
}

/// A puff of spores: it bursts out of the ground in a low dome, then
/// round hollow spores float up and hang, swaying, over a thin haze.
final sporeCloud = _monster(
  'spore_cloud',
  828,
  2.6,
  23,
  12,
  'feet',
  0xFFF0A828,
  pivotY: 0.9,
  dither: true,
  [
    const Emitter(
      shape: EmitterShape.box,
      width: 0.9,
      height: 0.1,
      offsetY: 0.12,
      burst: 9,
      lifeMin: 0.9,
      lifeMax: 1.5,
      speedMin: 0.5,
      speedMax: 1.5,
      direction: 90,
      spread: 120,
      drag: 2,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.16), Key(0.3, 0.42), Key(1, 0.5)],
      colour: [Key(0, 0xD0BC791A), Key(0.5, 0x80BC791A), Key(1, 0x00BC791A)],
      homeTint: 0xFFF0A828,
    ),
    // Each spore a round cap: dark edge, body, a lit spot.
    for (final (rgb, more, k, own) in const [
      (_rim, 0.05, 1.0, false),
      (_white, 0.0, 1.0, false),
      (0xFFF8D8, 0.0, 0.4, true),
    ])
      for (final (i, (dir, v, size)) in const [
        (90.0, 2.4, 0.15),
        (112.0, 3.4, 0.11),
        (68.0, 3.6, 0.13),
        (134.0, 2.6, 0.14),
        (46.0, 2.8, 0.1),
        (100.0, 4.6, 0.1),
        (80.0, 4.9, 0.12),
        (152.0, 2.2, 0.1),
        (28.0, 2.1, 0.14),
        (122.0, 4.4, 0.13),
        (58.0, 4.4, 0.09),
        (143.0, 3.5, 0.09),
        (36.0, 3.4, 0.11),
        (92.0, 3.5, 0.08),
      ].indexed)
        Emitter(
          burst: 1,
          offsetX: 0.4 * math.cos(dir * math.pi / 180) - 0.02 * k,
          offsetY: 0.12 + (own ? 0.03 : 0),
          lifeMin: 1.3 + (i * 5 % 14) * 0.05,
          lifeMax: 1.3 + (i * 5 % 14) * 0.05,
          speedMin: v,
          speedMax: v,
          direction: dir,
          drag: 3.6,
          gravity: 0.16,
          size: [
            Key(0, size * 0.5 * k + more),
            Key(0.2, size * k + more),
            Key(0.85, size * k + more),
            Key(1, 0.01),
          ],
          colour: _solid(rgb, hold: 0.95),
          ownColour: own,
        ),
  ],
);

/// A roar: three rings of sound pushed out from the mouth one after
/// another, each with a ragged front of spikes.
final roarRing = _monster('roar_ring', 829, 4.0, 16, 20, 'mouth', 0xFFFF6038, [
  for (final (i, at) in const [0.0, 0.16, 0.32].indexed)
    for (final (rgb, k) in const [(_rim, 1.0), (_white, 0.0)]) ...[
      for (var s = 0; s < 14; s++)
        () {
          final dir = s * 360 / 14 + i * 12.86;
          return _put(
            SpriteShape.shard,
            0.24 * math.cos(dir * math.pi / 180),
            0.24 * math.sin(dir * math.pi / 180),
            at,
            0.45,
            [
              Key(0, 0.16 + 0.06 * k),
              Key(0.5, 0.28 + 0.06 * k),
              Key(1, 0.24 + 0.06 * k),
            ],
            _solid(rgb, hold: 0.7),
            dir: dir,
            speed: 3.1,
          );
        }(),
      _put(SpriteShape.ring, 0, 0, at, 0.45, [
        Key(0, 0.22 + 0.06 * k),
        Key(1, 1.6 + 0.06 * k),
      ], _solid(rgb, hold: 0.7)),
    ],
]);

/// A stomp: slabs of ground tip up round the foot, stones leap out of it
/// further and further to both sides, a flat bank of dust runs under
/// them.
final stompStones = _monster(
  'stomp_stones',
  830,
  3.4,
  14,
  20,
  'feet',
  0xFFD8A468,
  pivotY: 0.82,
  [
    // The dust, flat along the ground.
    for (final dir in const [0.0, 180.0])
      for (final (rgb, n) in const [(0x8A8078, 4), (0xF0E8E0, 5)])
        Emitter(
          shape: EmitterShape.box,
          width: 0.3,
          height: 0.06,
          offsetY: 0.05,
          burst: n,
          lifeMin: 0.45,
          lifeMax: 0.7,
          speedMin: 1,
          speedMax: 5,
          direction: dir + (dir > 0 ? -5 : 5),
          spread: 10,
          drag: 3,
          sprite: SpriteShape.billow,
          size: const [Key(0, 0.09), Key(0.4, 0.2), Key(1, 0.24)],
          sizeJitter: 0.3,
          colour: [
            Key(0, 0xFF000000 | rgb),
            Key(0.6, 0xD0000000 | rgb),
            Key(1, rgb),
          ],
        ),
    // The slabs.
    for (final (rgb, k) in const [(_rim, 1.25), (_white, 1.0)])
      for (final (x, dir, s) in const [
        (-0.62, 128.0, 0.52),
        (-0.28, 106.0, 0.7),
        (0.3, 72.0, 0.7),
        (0.64, 50.0, 0.5),
      ])
        _put(
          SpriteShape.shard,
          x,
          0.1,
          0,
          0.4,
          [
            Key(0, s * k * 0.6),
            Key(0.12, s * k),
            Key(0.7, s * k * 0.95),
            Key(1, s * k * 0.2),
          ],
          _solid(rgb, hold: 0.95),
          dir: dir,
          speed: 0.15,
        ),
    // The stones, the further the later.
    for (final side in const [-1.0, 1.0])
      for (final (i, (x, v, s)) in const [
        (0.15, 4.6, 0.13),
        (0.45, 4.2, 0.17),
        (0.8, 3.6, 0.14),
        (1.1, 3.0, 0.16),
        (1.35, 2.3, 0.11),
      ].indexed)
        for (final (rgb, more) in const [(_rim, 0.05), (_white, 0.0)])
          Emitter(
            burst: 1,
            burstAt: i * 0.035,
            offsetX: side * x,
            offsetY: 0.06,
            lifeMin: 0.62 - i * 0.05,
            lifeMax: 0.62 - i * 0.05,
            speedMin: v,
            speedMax: v,
            direction: 90 - side * (4 + i * 2),
            gravity: -13,
            sprite: SpriteShape.rock,
            size: [Key(0, s + more), Key(0.85, s + more), Key(1, s * 0.5)],
            colour: _solid(rgb, hold: 0.9),
          ),
  ],
);

/// Life drained (a loop while it lasts): drops with long tails torn out
/// of the target [monsterReach] metres to the right, flying in three
/// bowed lines into the mouth at the pivot, which pulses as it swallows.
final drainLife = _monster(
  'drain_life',
  831,
  3.4,
  12,
  16,
  'mouth',
  0xFFFF2C48,
  pivotX: 0.12,
  aim: 0,
  reach: monsterReach,
  loop: true,
  [
    for (final (rgb, more, k, own) in const [
      (_rim, 0.045, 1.0, false),
      (_white, 0.0, 1.0, false),
      (_white, 0.0, 0.4, true),
    ]) ...[
      for (final (high, ats) in const [
        (0.62, [0.0, 0.375]),
        (-0.62, [0.1875, 0.5625]),
        (0.12, [0.09, 0.46]),
      ])
        for (final at in ats)
          () {
            const secs = 0.62;
            const vx = -monsterReach / secs;
            final vy = 4 * high / secs;
            return Emitter(
              burst: 1,
              burstAt: at,
              offsetX: monsterReach,
              lifeMin: secs,
              lifeMax: secs,
              speedMin: math.sqrt(vx * vx + vy * vy),
              speedMax: math.sqrt(vx * vx + vy * vy),
              direction: math.atan2(vy, vx) * 180 / math.pi,
              gravity: -8 * high / (secs * secs),
              trail: own ? 3 : 7,
              trailGap: 0.02,
              size: [
                Key(0, 0.05 * k + more),
                Key(0.4, 0.12 * k + more),
                Key(1, 0.07 * k + more),
              ],
              colour: [Key(0, 0xFF000000 | rgb)],
              ownColour: own,
            );
          }(),
      // The swallow at the mouth.
      for (final at in const [0.0, 0.375])
        _put(
          SpriteShape.dot,
          0,
          0,
          at,
          0.38,
          [
            Key(0, 0.17 * k + more),
            Key(0.5, 0.09 * k + more),
            Key(1, 0.17 * k + more),
          ],
          [Key(0, 0xFF000000 | rgb)],
          own: own,
        ),
    ],
    // Torn off the target.
    const Emitter(
      shape: EmitterShape.circle,
      radius: 0.3,
      offsetX: monsterReach,
      rate: 14,
      lifeMin: 0.2,
      lifeMax: 0.35,
      speedMin: 0.6,
      speedMax: 1.4,
      direction: 180,
      spread: 50,
      size: [Key(0, 0.05), Key(1, 0.02)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0xFF606060)],
    ),
  ],
);

/// The dust of a dive from the upper left: the air torn in slanting
/// lines, then a tall plume thrown on ahead of the landing and a long
/// bank ploughed along the ground after it.
final diveDust = _monster(
  'dive_dust',
  832,
  3.6,
  14,
  16,
  'feet',
  0xFFE0BC84,
  pivotX: 0.41,
  pivotY: 0.86,
  [
    // The dive itself.
    for (final (x, y, len) in const [
      (-0.62, 0.98, 2.0),
      (-0.18, 1.04, 1.5),
      (-0.96, 0.8, 1.3),
    ])
      for (final (rgb, more) in const [(_rim, 0.08), (_white, 0.0)])
        _blade(x, y, 308, len + more, 0.14 + more, 0, 0.1, rgb, hold: 0.8),
    // The bank ploughed ahead, further in later puffs.
    for (final (rgb, size, dy) in const [
      (0x7A6C60, 0.44, 0.0),
      (0xFFFFFF, 0.36, 0.08),
    ])
      for (var i = 0; i < 6; i++)
        Emitter(
          burst: 2,
          burstAt: 0.05 + i * 0.045,
          shape: EmitterShape.box,
          width: 0.14,
          height: 0.06,
          offsetX: -0.2 + i * 0.33,
          offsetY: 0.12 + dy,
          lifeMin: 0.5,
          lifeMax: 0.62,
          speedMin: 0.5,
          speedMax: 1.3,
          direction: 62,
          spread: 40,
          drag: 2,
          sprite: SpriteShape.billow,
          size: [
            Key(0, size * 0.5),
            Key(0.35, size * (1 - i * 0.06)),
            Key(1, size * 0.7),
          ],
          sizeJitter: 0.2,
          spinMin: 20,
          spinMax: 60,
          colour: [
            Key(0, 0xFF000000 | rgb),
            Key(0.75, 0xFF000000 | rgb),
            Key(1, rgb),
          ],
        ),
    // The plume, leaning on ahead.
    for (final (rgb, k) in const [(_rim, 1.3), (_white, 1.0)])
      for (final (dir, s) in const [
        (84.0, 0.8),
        (64.0, 1.1),
        (45.0, 1.2),
        (26.0, 0.95),
      ])
        _put(
          SpriteShape.shard,
          0.1 + 0.45 * math.cos(dir * math.pi / 180),
          0.12 + 0.45 * math.sin(dir * math.pi / 180),
          0.06,
          0.32,
          [Key(0, s * k * 0.5), Key(0.4, s * k), Key(1, s * k * 0.4)],
          _solid(rgb, hold: 0.8),
          dir: dir,
          speed: 1.6,
        ),
    ..._bits(
      4,
      0.06,
      x: 0.2,
      y: 0.1,
      dir: 50,
      spread: 50,
      speed: 5,
      size: 0.09,
      gravity: -9,
      life: 0.5,
      sprite: SpriteShape.rock,
    ),
  ],
);

/// Every monster attack made here, in display order.
final monsterEffects = [
  fireBreath,
  iceBreath,
  poisonBreath,
  spitBlob,
  spitSplat,
  webShot,
  webLeft,
  sporeCloud,
  roarRing,
  stompStones,
  drainLife,
  diveDust,
];
