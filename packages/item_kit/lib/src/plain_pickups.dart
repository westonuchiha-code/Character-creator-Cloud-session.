/// Pickups for a first person game (plain items, family `pickup`): health,
/// armor, ammunition and power-ups to walk over and grab. Big plain shapes
/// that read from across a room; what is lit is a piece of its own
/// (`glow`). The power-ups are things to wear: a ring for four fingers, a
/// winged high-top, wraparound shades, a medallion, a flame badge. [pickupFacts] tells a
/// game which other items (first-aid kits, magazines, ammunition boxes)
/// are pickups too. Parts stand on each other or a little apart
/// (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';
import 'model.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_items.dart';
import 'plain_shapes.dart';

const _ink = 0xFF26262B, _steel = 0xFFB9BEC6, _dark = 0xFF1B1A1F;
const _cream = 0xFFEDE8DA, _gold = 0xFFE2B23A;

// c: caps, stripe, heart.
const _hearts = [
  PlainWay('mint', 'Mint, pink heart', [
    0xFF2FA88C,
    _cream,
    0xFFFF4F8B,
  ], clear: true),
  PlainWay('grape', 'Grape, lime heart', [
    0xFF5A2F8C,
    0xFFFF8A1F,
    0xFFB6F03C,
  ], clear: true),
  PlainWay('cream', 'Cream, red heart', [
    _cream,
    0xFF2AA39A,
    0xFFFF3A46,
  ], clear: true),
  PlainWay('navy', 'Navy, cyan heart', [
    0xFF26305E,
    0xFFF2C81E,
    0xFF4DF2F0,
  ], clear: true),
];

// c: case, ribs, bumpers, heart.
const _cases = [
  PlainWay('cream', 'Cream and teal', [
    _cream,
    0xFF2AA39A,
    0xFF33343C,
    0xFFFF4F8B,
  ]),
  PlainWay('orange', 'Orange and navy', [
    0xFFF07A24,
    0xFF26305E,
    0xFF26262B,
    0xFF4DF2F0,
  ]),
  PlainWay('plum', 'Plum and pink', [
    0xFF5B2E78,
    0xFFFF7CC0,
    0xFF26262B,
    0xFFB6F03C,
  ]),
  PlainWay('teal', 'Teal and yellow', [
    0xFF1F7F86,
    0xFFF2C81E,
    0xFF33343C,
    0xFFFF5A3C,
  ]),
];

// c: shell, trim, padding, light.
const _armors = [
  PlainWay('cobalt', 'Cobalt and orange', [
    0xFF2F55B8,
    0xFFFF8A1F,
    0xFF26262B,
    0xFF4DF2F0,
  ]),
  PlainWay('olive', 'Olive and pink', [
    0xFF66743E,
    0xFFFF6FA8,
    0xFF33343C,
    0xFFB6F03C,
  ]),
  PlainWay('white', 'White and violet', [
    0xFFE4E2DC,
    0xFF7A3FD9,
    0xFF3A3D55,
    0xFFFF5FC8,
  ]),
  PlainWay('rust', 'Rust and teal', [
    0xFFB5532E,
    0xFF2AA39A,
    0xFF2E2A2E,
    0xFFFFC23D,
  ]),
];

// c: bag, flap, webbing, light.
const _bags = [
  PlainWay('olive', 'Olive and orange', [
    0xFF5E6B3A,
    0xFFE8782A,
    _ink,
    0xFFB6F03C,
  ]),
  PlainWay('denim', 'Denim and yellow', [
    0xFF3E5FA0,
    0xFFF2C81E,
    0xFF26305E,
    0xFFFF5FC8,
  ]),
  PlainWay('sand', 'Sand and teal', [
    0xFFC9A46C,
    0xFF1F8C8A,
    0xFF5A4630,
    0xFFFFC23D,
  ]),
  PlainWay('plum', 'Plum and lime', [0xFF6A3A8C, 0xFFA8D82E, _ink, 0xFF4DF2F0]),
];

// c: metal, stones, light.
const _golds = [
  PlainWay('gold', 'Gold, red light', [_gold, 0xFF19B7D9, 0xFFFF4A3A]),
  PlainWay('silver', 'Silver, orange light', [
    0xFFD5DAE2,
    0xFF7A3FD9,
    0xFFFFA21F,
  ]),
  PlainWay('rose', 'Rose gold, pink light', [
    0xFFE39A84,
    0xFF2AA39A,
    0xFFFF5FC8,
  ]),
];

// c: upper, panels, sole, light.
const _kicks = [
  PlainWay('sky', 'White, blue and lime', [
    0xFFEFEDE6,
    0xFF2F7BE0,
    0xFF33343C,
    0xFFB6F03C,
  ]),
  PlainWay('sunset', 'Orange and grape', [
    0xFFFF8A1F,
    0xFF5A2F8C,
    _cream,
    0xFFFF5FC8,
  ]),
  PlainWay('mint', 'Mint and red', [
    0xFF8CE0C4,
    0xFFE8304E,
    0xFF26305E,
    0xFFFFE14D,
  ]),
];

// c: frame, tips, light, light's other end.
const _shades = [
  PlainWay('violet', 'Black, violet to cyan', [
    _ink,
    0xFFC8CDD6,
    0xFF9A5CFF,
    0xFF4DF2F0,
  ]),
  PlainWay('sunset', 'White, pink to amber', [
    _cream,
    0xFFFF6FA8,
    0xFFFF5FC8,
    0xFFFFC23D,
  ]),
  PlainWay('toxic', 'Navy, lime to teal', [
    0xFF26305E,
    0xFFF2C81E,
    0xFFB6F03C,
    0xFF1FC8B4,
  ]),
];

// c: rim, flame, tips, heart.
const _flames = [
  PlainWay('ember', 'Plum rim, orange fire', [
    0xFF43214F,
    0xFFFF7A1A,
    0xFFF0321E,
    0xFFFFE96B,
  ]),
  PlainWay('ice', 'Cream rim, blue fire', [
    _cream,
    0xFF2E8CFF,
    0xFF4B3BE0,
    0xFFA8FBFF,
  ]),
  PlainWay('toxic', 'Grape rim, lime fire', [
    0xFF3C2470,
    0xFF8FE82A,
    0xFF1FAE5A,
    0xFFFBFFB0,
  ]),
  PlainWay('candy', 'Teal rim, pink fire', [
    0xFF0F5560,
    0xFFFF5FB4,
    0xFFB52BD0,
    0xFFFFD84D,
  ]),
];

const pickupKinds = <PlainKind>[
  PlainKind(
    'healthCanister',
    'Health canister',
    'pickup',
    'heal',
    'plastic',
    _hearts,
    note: 'A lit heart in a clear tube: a little health',
  ),
  PlainKind(
    'healthCase',
    'Big health case',
    'pickup',
    'heal',
    'plastic',
    _cases,
    note: 'A ribbed hard case, lit along its seam: a lot of health',
    rarity: 3,
  ),
  PlainKind(
    'armorHelmet',
    'Armor helmet',
    'pickup',
    'armor',
    'plastic',
    _armors,
    note: 'A round helmet with a lit visor: a little armor',
  ),
  PlainKind(
    'armorPlate',
    'Armor plate',
    'pickup',
    'armor',
    'metal',
    _armors,
    note: 'One bowed chest plate with lit chevrons',
  ),
  PlainKind(
    'armorVest',
    'Armor vest',
    'pickup',
    'armor',
    'cloth',
    _armors,
    note: 'A padded vest with pouches, standing: a lot of armor',
    rarity: 3,
  ),
  PlainKind(
    'ammoBag',
    'Ammo bag',
    'pickup',
    'ammo',
    'cloth',
    _bags,
    note: 'A shoulder bag of mixed rounds: something for every gun',
  ),
  PlainKind(
    'powerRing',
    'Power ring',
    'pickup',
    'power',
    'metal',
    _golds,
    note: 'A ring for four fingers with a burst on it: hits harder',
    rarity: 4,
  ),
  PlainKind(
    'powerSneaker',
    'Power sneaker',
    'pickup',
    'power',
    'leather',
    _kicks,
    note: 'A winged high-top with a lit sole: faster',
    rarity: 4,
  ),
  PlainKind(
    'powerShades',
    'Power shades',
    'pickup',
    'power',
    'plastic',
    _shades,
    note: 'Wraparound shades, the lens lit: unseen',
    rarity: 4,
  ),
  PlainKind(
    'powerMedal',
    'Power medallion',
    'pickup',
    'power',
    'metal',
    _golds,
    note: 'A shield on a heavy chain, lying: nothing hurts',
    rarity: 4,
    rests: 'side',
  ),
  PlainKind(
    'powerFlame',
    'Power flame',
    'pickup',
    'power',
    'metal',
    _flames,
    note: 'A fat flame badge, lying: blasts reach further',
    rarity: 4,
    rests: 'side',
  ),
];

final Map<String, PlainBuilder> pickupBuilders = {
  'healthCanister': _canister,
  'healthCase': _case,
  'armorHelmet': _helmet,
  'armorPlate': _plate,
  'armorVest': _vest,
  'ammoBag': _bag,
  'powerRing': _ring,
  'powerSneaker': _sneaker,
  'powerShades': _glasses,
  'powerMedal': _medal,
  'powerFlame': _flame,
};

/// What a game is told of a thing that can be picked up. How much it
/// gives, whether it comes back, floats or turns is the game's own.
class PickupFacts {
  const PickupFacts(
    this.kind,
    this.size, {
    this.gives,
    this.lying = false,
    this.realistic = 'green',
    this.anime = 'green',
  });

  /// `health`, `armor`, `ammo` or `power`.
  final String kind;

  /// How much of it this looks like: `small`, `medium`, `large`.
  final String size;

  /// A power-up's power, as it looks: `damage`, `speed`, `unseen`,
  /// `shield`, `reach` (blasts go further). A suggestion.
  final String? gives;

  /// It lies on its back on the ground: floating, it shows its face
  /// turned up about X by a quarter.
  final bool lying;

  /// How well its look goes with each sort of character: `green` made for
  /// them (or for both), `yellow` made for the other. A marker, never a
  /// lock.
  final String realistic, anime;

  /// The exported effect that suits it while it waits, by name.
  static const idle = 'interact_sparkle';

  /// The exported effects that suit it when it is taken, by name.
  List<String> get effects => [
    'item_pickup',
    ...switch (kind) {
      'health' => const ['vape_heal'],
      'power' => const ['buff_up'],
      _ => const <String>[],
    },
  ];

  Map<String, Object?> toJson({
    required Vector3 lo,
    required Vector3 hi,
    required List<String> lit,
  }) {
    double r(double v) => (v * 10000).round() / 10000;
    final mid = (lo + hi) / 2, size = hi - lo;
    final big = math.max(size.x, math.max(size.y, size.z));
    return {
      'kind': kind,
      'size': this.size,
      'gives': ?gives,
      'bodies': {'realistic': realistic, 'anime': anime},
      'middle': [r(mid.x), r(mid.y), r(mid.z)],
      'footprint': [r(size.x), r(size.z)],
      'height': r(size.y),
      'glowNodes': lit,
      'faceUpDegrees': lying ? 90 : 0,
      // (Small things are lost on a floor seen from standing height.)
      'scaleToSee': math.max(1.0, (0.38 / big * 4).ceil() / 4),
      'effects': {'idle': idle, 'taken': effects},
    };
  }
}

const Map<String, PickupFacts> pickupFacts = {
  'healthCanister': PickupFacts('health', 'small', realistic: 'yellow'),
  'healthCase': PickupFacts('health', 'large', realistic: 'yellow'),
  'armorHelmet': PickupFacts('armor', 'small', realistic: 'yellow'),
  'armorPlate': PickupFacts('armor', 'medium', realistic: 'yellow'),
  'armorVest': PickupFacts('armor', 'large', realistic: 'yellow'),
  'ammoBag': PickupFacts('ammo', 'medium', realistic: 'yellow'),
  'powerRing': PickupFacts(
    'power',
    'medium',
    gives: 'damage',
    realistic: 'yellow',
  ),
  'powerSneaker': PickupFacts(
    'power',
    'medium',
    gives: 'speed',
    realistic: 'yellow',
  ),
  'powerShades': PickupFacts(
    'power',
    'medium',
    gives: 'unseen',
    realistic: 'yellow',
  ),
  'powerMedal': PickupFacts(
    'power',
    'medium',
    gives: 'shield',
    lying: true,
    realistic: 'yellow',
  ),
  'powerFlame': PickupFacts(
    'power',
    'medium',
    gives: 'reach',
    lying: true,
    realistic: 'yellow',
  ),
  // Made for the realistic characters.
  'medicBag': PickupFacts('health', 'large', anime: 'yellow'),
  'plateCarrier': PickupFacts('armor', 'large', anime: 'yellow'),
  'beltCan': PickupFacts('ammo', 'large', anime: 'yellow'),
  'adrenalineKit': PickupFacts(
    'power',
    'medium',
    gives: 'speed',
    anime: 'yellow',
  ),
  'traumaPouch': PickupFacts('health', 'small', anime: 'yellow'),
  'combatHelmet': PickupFacts('armor', 'small', anime: 'yellow'),
  'ceramicPlate': PickupFacts('armor', 'medium', anime: 'yellow'),
  'ammoCarton': PickupFacts('ammo', 'medium', anime: 'yellow'),
  'apRounds': PickupFacts('power', 'medium', gives: 'damage', anime: 'yellow'),
  'camoRoll': PickupFacts('power', 'medium', gives: 'unseen', anime: 'yellow'),
  'ballisticShield': PickupFacts(
    'power',
    'medium',
    gives: 'shield',
    anime: 'yellow',
  ),
  // Those of the other families.
  'pillBottle': PickupFacts('health', 'small'),
  'bandage': PickupFacts('health', 'small'),
  'injector': PickupFacts('health', 'small'),
  'aidPouch': PickupFacts('health', 'medium'),
  'aidKit': PickupFacts('health', 'medium'),
  'pistolMagazine': PickupFacts('ammo', 'small'),
  'smgMagazine': PickupFacts('ammo', 'small'),
  'speedLoader': PickupFacts('ammo', 'small'),
  'shellHolder': PickupFacts('ammo', 'small'),
  'energyCell': PickupFacts('ammo', 'small'),
  'ammoBelt': PickupFacts('ammo', 'small'),
  'rocket': PickupFacts('ammo', 'small'),
  'bulletBox': PickupFacts('ammo', 'medium'),
  'roundBox': PickupFacts('ammo', 'medium'),
  'shellBox': PickupFacts('ammo', 'medium'),
  'ammoTin': PickupFacts('ammo', 'large'),
  'ammoCase': PickupFacts('ammo', 'large'),
  'ammoCrate': PickupFacts('ammo', 'large'),
};

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

Facets _glow(PlainBuild b, int colour) {
  b.game['glowColour'] = _hex(colour);
  return b.parts.of('glow', Surf.solid);
}

/// A lit face: brighter in its middle.
Tex _lit(PlainBuild b, int c, {int w = 32, int h = 32}) => b.art(
  'flat',
  c,
  w,
  h,
  (a) => a.picture(0, 0, w, h, (u, v) {
    final x = u - 0.5, y = v - 0.45;
    final d = math.sqrt(x * x + y * y) * 2;
    return mix(c, 0xFFFFFFFF, ((0.85 - d) * 5).floor().clamp(0, 4) * 0.17);
  }),
  edge: 'none',
);

/// A heart [w] wide round the origin.
List<P2> _heart(double w) => [
  for (var i = 0; i < 16; i++)
    () {
      final t = (i + 0.0) * math.pi / 8;
      final s = math.sin(t);
      return (
        w / 32 * 16 * s * s * s,
        w /
            32 *
            (13 * math.cos(t) -
                5 * math.cos(2 * t) -
                2 * math.cos(3 * t) -
                math.cos(4 * t) +
                2.5),
      );
    }(),
];

/// A sheet bent as [to] bends it: at each of [xs] from [lo] up to [hi],
/// its front at z = 0 and its back [thick] behind.
void _sheet(
  Facets f,
  List<double> xs,
  List<double> lo,
  List<double> hi,
  double thick,
  Xf to, {
  required Tex front,
  required Tex back,
  required Tex edge,
}) {
  final x0 = xs.first, x1 = xs.last;
  final y0 = lo.reduce(math.min), y1 = hi.reduce(math.max);
  placed(f, to, () {
    UvMap on(Tex t) =>
        (p) => t.at((p.x - x0) / (x1 - x0), (y1 - p.y) / (y1 - y0));
    final n = xs.length;
    for (var i = 0; i + 1 < n; i++) {
      final j = i + 1;
      Vector3 at(int k, bool top, bool out) =>
          v3(xs[k], top ? hi[k] : lo[k], out ? 0 : -thick);
      final inside = v3(
        (xs[i] + xs[j]) / 2,
        (lo[i] + lo[j] + hi[i] + hi[j]) / 4,
        -thick / 2,
      );
      void quad(List<Vector3> q, Tex t) => f.face(q, on(t), inside: inside);
      for (final out in const [true, false]) {
        quad([
          at(i, false, out),
          at(j, false, out),
          at(j, true, out),
          at(i, true, out),
        ], out ? front : back);
      }
      for (final top in const [true, false]) {
        quad([
          at(i, top, true),
          at(j, top, true),
          at(j, top, false),
          at(i, top, false),
        ], edge);
      }
      for (final k in [if (i == 0) i, if (j == n - 1) j]) {
        quad([
          at(k, false, true),
          at(k, true, true),
          at(k, true, false),
          at(k, false, false),
        ], edge);
      }
    }
  });
}

/// Bent round an upright axis [r] behind it, then moved by [then].
Xf _bend(double r, Xf then) =>
    (p) => then(
      v3((r + p.z) * math.sin(p.x / r), p.y, (r + p.z) * math.cos(p.x / r) - r),
    );

/// A clear tube between two bumpers, the heart lit inside.
void _canister(PlainBuild b) {
  final c = b.c;
  b.shellLook = Clear.glass;
  final dark = b.mat('rubber', shade(c[0], 0.5), w: 24, h: 24, edge: 'none');
  Tex cap(bool low) => b.art('plastic', c[0], 96, 24, (a) {
    a
      ..rect(0, low ? 18 : 4, 96, 3, c[1])
      ..rect(0, low ? 17 : 7, 96, 1, shade(c[0], 0.6));
    for (var i = 4; i < 96; i += 12) {
      a.rect(i, low ? 5 : 12, 7, 8, shade(c[0], 0.8));
    }
    if (low) {
      a
        ..rect(39, 3, 18, 14, c[1])
        ..cross(48, 10, 10, 4, c[2]);
    }
  }, edge: 'none');
  turned(
    b.s,
    Vector3.zero(),
    const [(0.054, 0), (0.062, 0.006), (0.062, 0.036), (0.055, 0.042)],
    cap(true),
    sides: 12,
    cap0: dark,
    cap1: dark,
  );
  turned(
    b.s,
    Vector3.zero(),
    const [(0.055, 0.153), (0.062, 0.159), (0.062, 0.18), (0.045, 0.193)],
    cap(false),
    sides: 12,
    cap0: dark,
    cap1: b.art('plastic', shade(c[0], 0.9), 32, 32, (a) {
      a.ring(16, 16, 14, 2, c[1]);
    }, edge: 'none'),
  );
  // Three posts, clear of the front.
  final post = b.mat('metal', _steel, w: 8, h: 32);
  for (final t in const [math.pi / 3, math.pi, -math.pi / 3]) {
    placed(b.s, xf(ry: t), () {
      pbox(b.s, v3(-0.006, 0.0423, 0.0502), v3(0.006, 0.1527, 0.0545), post);
    });
  }
  turned(
    b.shell,
    Vector3.zero(),
    const [(0.048, 0.0423), (0.048, 0.1527)],
    b.art('glass', 0xFFDDF4F4, 48, 32, (a) {
      a
        ..rect(8, 0, 3, 32, 0xFFFFFFFF, a: 0.5)
        ..rect(33, 0, 2, 32, 0xFFFFFFFF, a: 0.4);
    }, edge: 'none'),
    sides: 12,
    end0: false,
    end1: false,
  );
  // What lights it, below and above.
  for (final (y, up) in const [(0.0425, true), (0.1525, false)]) {
    final s = up ? 1.0 : -1.0;
    turned(
      b.inside,
      v3(0, y, 0),
      [
        for (final (r, h) in const [(0.03, 0.0), (0.03, 0.005), (0.016, 0.011)])
          (r, h),
      ],
      b.mat('metal', shade(c[1], 0.8), w: 32, h: 8, edge: 'none'),
      axis: v3(0, s, 0),
      cap0: dark,
      cap1: _lit(b, c[2], w: 12, h: 12),
    );
  }
  final heart = _lit(b, c[2]);
  extrude(
    _glow(b, c[2]),
    _heart(0.066),
    const [(-0.013, 0.7), (-0.007, 1), (0.007, 1), (0.013, 0.7)],
    frameFwd(v3(0, 0.097, 0)),
    side: b.mat('flat', shade(c[2], 0.85), w: 8, h: 8, edge: 'none'),
    cap0: heart,
    cap1: heart,
  );
  pipe(
    b.s,
    [
      v3(-0.03, 0.1885, 0),
      v3(-0.03, 0.212, 0),
      v3(-0.02, 0.222, 0),
      v3(0.02, 0.222, 0),
      v3(0.03, 0.212, 0),
      v3(0.03, 0.1885, 0),
    ],
    0.006,
    b.mat('rubber', _ink, w: 16, h: 16, edge: 'none'),
  );
  b.hold = v3(0, 0.222, 0);
  b.holdRadius = 0.006;
  b.points['light'] = v3(0, 0.097, 0);
}

/// Two ribbed halves, the light in the groove between them, a lit heart
/// on the front.
void _case(PlainBuild b) {
  final c = b.c;
  const w = 0.44, h = 0.29, d = 0.095, y = h / 2;
  final shape = roundRect(w, h, 0.045);
  final wall = b.mat('plastic', shade(c[0], 0.92), w: 48, h: 24, edge: 'none');
  Tex face(bool front) => b.art('plastic', c[0], 96, 64, (a) {
    a.frame(5, 5, 86, 54, shade(c[0], 0.72));
    for (final x in const [12, 78]) {
      a.rect(x, 9, 6, 46, c[1]);
    }
    if (front) {
      a
        ..disc(48, 32, 23, shade(c[0], 0.72))
        ..disc(48, 32, 21.5, c[1]);
    } else {
      a.print(30, 20, 36, 6, shade(c[0], 0.6), gap: 4);
    }
  }, edge: 'none');
  final dark = b.mat('rubber', shade(c[2], 0.8), w: 16, h: 16, edge: 'none');
  extrude(
    b.s,
    shape,
    const [(0.0095, 1), (d - 0.014, 1), (d, 0.93)],
    frameFwd(v3(0, y, 0)),
    side: wall,
    cap0: dark,
    cap1: face(true),
  );
  extrude(
    b.s,
    shape,
    const [(-d, 0.93), (-d + 0.014, 1), (-0.0095, 1)],
    frameFwd(v3(0, y, 0)),
    side: wall,
    cap0: face(false),
    cap1: dark,
  );
  final glow = _glow(b, c[3]);
  extrude(
    glow,
    shape,
    const [(-0.0092, 0.992), (0.0092, 0.992)],
    frameFwd(v3(0, y, 0)),
    side: b.mat('flat', mix(c[3], 0xFFFFFFFF, 0.25), w: 8, h: 8, edge: 'none'),
    cap0: dark,
    cap1: dark,
  );
  extrude(
    glow,
    _heart(0.115),
    const [(0, 1), (0.008, 1), (0.014, 0.82)],
    frameFwd(v3(0, y, d + 0.0005)),
    side: b.mat('flat', shade(c[3], 0.8), w: 8, h: 8, edge: 'none'),
    cap1: b.art('flat', c[3], 48, 48, (a) {
      a
        ..disc(24, 20, 17, mix(c[3], 0xFFFFFFFF, 0.25))
        ..cross(24, 21, 20, 7, 0xFFFFFFFF);
    }, edge: 'none'),
  );
  // Rubber on the four corners of the front.
  final pad = b.mat('rubber', c[2], w: 16, h: 16);
  for (final sx in const [-1.0, 1.0]) {
    for (final sy in const [-1.0, 1.0]) {
      final o = v3(sx * 0.168, y + sy * 0.098, d + 0.0005);
      extrude(
        b.s,
        [(-0.024, -0.022), (0.024, -0.022), (0.024, 0.022), (-0.024, 0.022)],
        const [(0, 1), (0.007, 0.86)],
        frameFwd(o),
        side: pad,
        cap1: pad,
      );
    }
  }
  // The handle on two posts, a latch each side of it.
  final metal = b.mat('metal', _steel, w: 16, h: 16);
  for (final s in const [-1.0, 1.0]) {
    pbox(
      b.s,
      v3(s * 0.075 - 0.012, h + 0.0003, 0.012),
      v3(s * 0.075 + 0.012, h + 0.03, 0.036),
      pad,
    );
    pbox(
      b.s,
      v3(s * 0.14 - 0.016, h + 0.0003, 0.01),
      v3(s * 0.14 + 0.016, h + 0.008, 0.04),
      metal,
    );
  }
  pbox(
    b.s,
    v3(-0.1, h + 0.0303, 0.01),
    v3(0.1, h + 0.05, 0.038),
    b.mat('rubber', c[1], w: 48, h: 16),
  );
  b.hold = v3(0, h + 0.04, 0.024);
  b.holdRadius = 0.014;
  b.points['light'] = v3(0, y, d + 0.0145);
}

/// A dome with a crest and a neck guard, the visor lit.
void _helmet(PlainBuild b) {
  final c = b.c;
  const rx = 0.118, rz = 0.14, base = 0.075;
  final shell = b.art('paint', c[0], 96, 48, (a) {
    a
      ..rect(0, 40, 96, 8, shade(c[0], 0.7))
      ..rect(0, 38, 96, 2, c[1]);
    for (final x in const [10, 78]) {
      a
        ..rect(x, 18, 8, 3, _dark)
        ..rect(x, 24, 8, 3, _dark);
    }
  }, edge: 'none');
  final dark = b.mat('nylon', c[2], w: 32, h: 32, edge: 'none');
  turned(
    b.s,
    v3(0, base, 0),
    const [
      (1.0, 0.0),
      (1.02, 0.03),
      (0.96, 0.075),
      (0.8, 0.113),
      (0.5, 0.139),
      (0.16, 0.148),
    ].map((p) => (p.$1 * rx, p.$2)).toList(),
    shell,
    sides: 14,
    sz: rz / rx,
    cap0: dark,
    cap1: b.mat('paint', c[0], w: 8, h: 8, edge: 'none'),
  );
  // Round the head [out] off the dome, at an angle of x.
  Xf round(double out) =>
      (p) => v3(
        (rx * 1.02 + out + p.z) * math.sin(p.x),
        p.y,
        (rz * 1.02 + out + p.z) * math.cos(p.x),
      );
  List<double> steps(double a, double z, int n) => [
    for (var i = 0; i <= n; i++) a + (z - a) * i / n,
  ];
  // The visor, wider in its middle.
  final v = steps(-1.15, 1.15, 8);
  double k(double x) => 1 - (x / 1.15).abs();
  _sheet(
    _glow(b, c[3]),
    v,
    [for (final x in v) 0.048 - 0.026 * k(x)],
    [for (final x in v) 0.112 + 0.004 * k(x)],
    0.006,
    round(0.009),
    front: b.art('flat', c[3], 64, 32, (a) {
      a.picture(0, 0, 64, 32, (u, w) {
        if ((u * 1.1 + w * 0.4 - 0.6).abs() < 0.04) return 0xFFFFFFFF;
        return mix(shade(c[3], 0.62), c[3], 1 - w);
      });
    }, edge: 'none'),
    back: dark,
    edge: b.mat('flat', shade(c[3], 0.6), w: 8, h: 8, edge: 'none'),
  );
  // Its hinges, and the guard round the ears and the neck.
  for (final s in const [-1.0, 1.0]) {
    turned(
      b.s,
      v3(s * 0.119, 0.09, 0.018),
      const [(0.021, 0), (0.021, 0.013), (0.015, 0.018)],
      b.mat('metal', c[1], w: 24, h: 8, edge: 'none'),
      axis: v3(s, 0, 0),
      cap0: dark,
      cap1: b.art('metal', c[1], 16, 16, (a) {
        a.cross(8, 8, 10, 3, shade(c[1], 0.5));
      }, edge: 'none'),
    );
  }
  // (An arm from the visor to each hinge.)
  final arm = b.mat('metal', c[1], w: 16, h: 8, edge: 'none');
  for (final s in const [-1.0, 1.0]) {
    _sheet(
      b.s,
      s < 0 ? const [-1.32, -1.152] : const [1.152, 1.32],
      const [0.083, 0.083],
      const [0.097, 0.097],
      0.006,
      round(0.009),
      front: arm,
      back: dark,
      edge: arm,
    );
  }
  final g = steps(1.3, 2 * math.pi - 1.3, 10);
  _sheet(
    b.s,
    g,
    [for (final _ in g) 0.0],
    [for (final _ in g) base - 0.0005],
    0.018,
    round(-0.004),
    front: b.art('plastic', c[2], 64, 24, (a) {
      for (var i = 2; i < 64; i += 10) {
        a.rect(i, 5, 6, 14, shade(c[2], 1.35));
      }
      a.rect(0, 0, 64, 2, c[1]);
    }, edge: 'none'),
    back: dark,
    edge: dark,
  );
  // The crest, from the brow over to the back.
  final arc = [
    for (final (z, y) in const [
      (0.139, 0.125),
      (0.128, 0.166),
      (0.102, 0.2),
      (0.064, 0.2215),
      (0.021, 0.231),
      (-0.021, 0.231),
      (-0.064, 0.2215),
      (-0.102, 0.2),
      (-0.128, 0.166),
    ])
      (z, y),
  ];
  final crest = b.mat('rubber', c[1], w: 32, h: 16, edge: 'none');
  extrude(
    b.s,
    [
      ...arc,
      for (final (z, y) in arc.reversed)
        (z * 1.075, y + 0.004 + 0.006 * (y - 0.12) / 0.11),
    ],
    const [(-0.014, 1), (0.014, 1)],
    (z, y, x) => v3(x, y, z),
    side: crest,
    cap0: crest,
    cap1: crest,
  );
  b.hold = v3(0, 0.15, 0);
  b.points['light'] = v3(0, 0.08, rz + 0.012);
}

/// One plate bowed round a chest, its corners cut, a second layer on it.
void _plate(PlainBuild b) {
  final c = b.c;
  const r = 0.26, h = 0.31, thick = 0.018;
  const xs = [-0.125, -0.08, -0.04, 0.0, 0.04, 0.08, 0.125];
  Xf out(double z) => _bend(r, xf(at: v3(0, 0, z + 0.02)));
  final edge = b.mat('metal', shade(c[0], 0.6), w: 16, h: 16, edge: 'none');
  _sheet(
    b.s,
    xs,
    const [0.03, 0, 0, 0, 0, 0, 0.03],
    const [0.215, h, h, h, h, h, 0.215],
    thick,
    out(0),
    front: b.art('paint', shade(c[0], 0.72), 80, 96, (a) {
      a.frame(2, 2, 76, 92, shade(c[0], 0.5));
    }, edge: 'none'),
    back: b.art('nylon', c[2], 64, 80, (a) {
      a
        ..rect(0, 24, 64, 7, c[1])
        ..rect(0, 54, 64, 7, c[1]);
    }, edge: 'none'),
    edge: edge,
  );
  _sheet(
    b.s,
    const [-0.108, -0.074, -0.037, 0.0, 0.037, 0.074, 0.108],
    const [0.045, 0.016, 0.016, 0.016, 0.016, 0.016, 0.045],
    const [0.208, 0.292, 0.292, 0.292, 0.292, 0.292, 0.208],
    0.007,
    out(0.0095),
    front: b.art('paint', c[0], 80, 88, (a) {
      a
        ..frame(3, 3, 74, 82, shade(c[0], 1.25))
        ..rect(8, 74, 64, 4, c[1])
        ..rect(8, 80, 64, 1, c[1]);
      for (final (x, y) in const [(14, 34), (66, 34), (14, 68), (66, 68)]) {
        a
          ..disc(x, y, 3.2, shade(_steel, 0.55))
          ..disc(x, y, 2.2, _steel);
      }
    }, edge: 'none'),
    back: edge,
    edge: b.mat('paint', shade(c[0], 1.15), w: 8, h: 8, edge: 'none'),
  );
  // Three lit chevrons, each a layer standing on it.
  final glow = _glow(b, c[3]);
  const cx = [-0.07, -0.035, 0.0, 0.035, 0.07];
  final lit = _lit(b, c[3], w: 48, h: 16);
  final side = b.mat('flat', shade(c[3], 0.75), w: 8, h: 8, edge: 'none');
  for (final (y, k) in const [(0.225, 1.0), (0.18, 1.0), (0.135, 1.0)]) {
    _sheet(
      glow,
      [for (final x in cx) x * k],
      [for (final x in cx) y - x.abs() * -0.55 - 0.04],
      [for (final x in cx) y - x.abs() * -0.55 - 0.018],
      0.005,
      out(0.0147),
      front: lit,
      back: side,
      edge: side,
    );
  }
  b.hold = v3(0, h * 0.8, 0.02);
  b.holdRadius = 0.012;
  b.points['light'] = v3(0, 0.16, 0.035);
}

/// A front and a back held apart by their bands, standing as if worn.
void _vest(PlainBuild b) {
  final c = b.c;
  const r = 0.2;
  const xs = [-0.15, -0.122, -0.1, -0.05, -0.034, 0.0, 0.034, 0.05, 0.1, 0.122];
  const top = [0.27, 0.3, 0.4, 0.4, 0.35, 0.338, 0.35, 0.4, 0.4, 0.3];
  final x = [...xs, 0.15], hi = [...top, 0.27];
  final lo = [for (final _ in x) 0.0];
  Tex quilt(bool front) => b.art('nylon', c[0], 80, 96, (a) {
    // (Puffed in rows, webbing across, a bound edge.)
    for (var y = 0; y < 96; y += 12) {
      a
        ..rect(0, y, 80, 1, shade(c[0], 0.55))
        ..rect(0, y + 1, 80, 2, shade(c[0], 0.82))
        ..rect(0, y + 5, 80, 2, mix(c[0], 0xFFFFFFFF, 0.14));
    }
    for (final y in front ? const [64, 88] : const [40, 58, 76]) {
      a.rect(0, y, 80, 5, c[2]);
      for (var i = 4; i < 80; i += 9) {
        a.rect(i, y, 1, 5, c[1]);
      }
    }
    a
      ..rect(0, 0, 2, 96, c[1])
      ..rect(78, 0, 2, 96, c[1]);
  }, edge: 'none');
  final lining = b.mat('nylon', c[2], w: 32, h: 32, edge: 'none');
  final bound = b.mat('nylon', c[1], w: 16, h: 16, edge: 'none');
  for (final front in const [true, false]) {
    final ry = front ? 0.0 : math.pi;
    _sheet(
      b.s,
      x,
      lo,
      hi,
      0.026,
      _bend(r, xf(ry: ry, at: v3(0, 0, front ? 0.09 : -0.09))),
      front: quilt(front),
      back: lining,
      edge: bound,
    );
  }
  // Bands round the sides and over the shoulders.
  final band = b.art('nylon', c[2], 32, 48, (a) {
    for (var y = 6; y < 48; y += 14) {
      a.rect(0, y, 32, 3, c[1]);
    }
  });
  for (final s in const [-1.0, 1.0]) {
    extrude(
      b.s,
      [
        (s * 0.1375, -0.05),
        (s * 0.156, -0.036),
        (s * 0.156, 0.036),
        (s * 0.1375, 0.05),
      ],
      const [(0.05, 1), (0.2, 1)],
      frameUp(),
      side: band,
      cap0: lining,
      cap1: lining,
    );
    const outer = [
      (0.086, 0.4005),
      (0.066, 0.43),
      (0.03, 0.446),
      (-0.03, 0.446),
      (-0.066, 0.43),
      (-0.086, 0.4005),
    ];
    const inner = [
      (-0.056, 0.4005),
      (-0.045, 0.415),
      (-0.022, 0.424),
      (0.022, 0.424),
      (0.045, 0.415),
      (0.056, 0.4005),
    ];
    extrude(
      b.s,
      const [...outer, ...inner],
      [(s * 0.052, 1), (s * 0.097, 1)],
      (z, y, x) => v3(x, y, z),
      side: b.art('nylon', c[1], 48, 24, (a) {
        a.rect(0, 9, 48, 5, c[2]);
      }, edge: 'none'),
      cap0: bound,
      cap1: bound,
    );
  }
  // Three pouches with flaps across the front.
  for (final a in const [-0.42, 0.0, 0.42]) {
    final out = r + 0.09 - r + 0.0008;
    Vector3 to(Vector3 p) => v3(
      (r + p.z) * math.sin(a) + p.x * math.cos(a),
      p.y,
      (r + p.z) * math.cos(a) - p.x * math.sin(a) - r + out,
    );
    placed(b.s, to, () {
      extrude(
        b.s,
        const [(-0.034, 0.05), (0.034, 0.05), (0.034, 0.128), (-0.034, 0.128)],
        const [(0, 1), (0.018, 1), (0.026, 0.86)],
        frameFwd(),
        about: (0, 0.09),
        side: b.mat('nylon', shade(c[0], 0.72), w: 16, h: 24),
        cap1: b.mat('nylon', shade(c[0], 0.85), w: 24, h: 32),
      );
      extrude(
        b.s,
        const [
          (-0.037, 0.1285),
          (0.037, 0.1285),
          (0.037, 0.16),
          (-0.037, 0.16),
        ],
        const [(0, 1), (0.026, 1), (0.031, 0.92)],
        frameFwd(),
        about: (0, 0.144),
        side: bound,
        cap1: b.art('nylon', c[1], 24, 12, (a) {
          a.rect(8, 3, 8, 6, c[2]);
        }),
      );
    });
  }
  // A lit shield on the chest.
  final lit = _lit(b, c[3], w: 24, h: 24);
  final dim = b.mat('flat', shade(c[3], 0.7), w: 8, h: 8, edge: 'none');
  extrude(
    _glow(b, c[3]),
    _shield(0.075, 0.09),
    const [(0, 1), (0.007, 1), (0.012, 0.84)],
    frameFwd(v3(0, 0.255, 0.0915)),
    side: dim,
    cap0: dim,
    cap1: lit,
  );
  b.hold = v3(0.0745, 0.435, 0);
  b.holdRadius = 0.011;
  b.points['light'] = v3(0, 0.255, 0.104);
}

/// A shield's outline [w] by [h] round the origin.
List<P2> _shield(double w, double h) => [
  (0, -h * 0.5),
  (w * 0.3, -h * 0.28),
  (w * 0.46, h * 0.02),
  (w * 0.5, h * 0.38),
  (w * 0.24, h * 0.4),
  (0, h * 0.5),
  (-w * 0.24, h * 0.4),
  (-w * 0.5, h * 0.38),
  (-w * 0.46, h * 0.02),
  (-w * 0.3, -h * 0.28),
];

/// A soft bag standing open: shells, a magazine, a rocket's nose and a lit
/// cell stick out of it, its strap stands behind them.
void _bag(PlainBuild b) {
  final c = b.c;
  const w = 0.34, h = 0.2, d = 0.066;
  final cloth = b.mat('canvas', c[0], w: 64, h: 24, edge: 'none');
  Tex face(bool front) => b.art('canvas', c[0], 80, 48, (a) {
    a.frame(3, 3, 74, 42, shade(c[0], 1.5));
    for (final x in const [14, 60]) {
      a
        ..rect(x, 0, 6, 48, c[2])
        ..rect(x, 0, 1, 48, shade(c[2], 1.6));
    }
  }, edge: 'none');
  extrude(
    b.s,
    roundRect(w, h, 0.032),
    const [(-d, 0.88), (-d + 0.018, 1), (d - 0.018, 1), (d, 0.88)],
    frameFwd(v3(0, h / 2, 0)),
    side: cloth,
    cap0: face(false),
    cap1: face(true),
  );
  // The flap, three rounds printed on it, a buckle.
  extrude(
    b.s,
    const [
      (0, -0.062),
      (0.1, -0.05),
      (0.128, -0.026),
      (0.128, 0.045),
      (-0.128, 0.045),
      (-0.128, -0.026),
      (-0.1, -0.05),
    ],
    const [(0, 1), (0.007, 1), (0.012, 0.95)],
    frameFwd(v3(0, 0.133, d + 0.0005)),
    side: b.mat('canvas', shade(c[1], 0.75), w: 16, h: 8, edge: 'none'),
    cap1: b.art('canvas', c[1], 80, 40, (a) {
      for (final x in const [27, 37, 47]) {
        a
          ..rect(x, 12, 7, 14, c[2])
          ..rect(x + 1, 8, 5, 4, c[2])
          ..rect(x + 2, 6, 3, 2, c[2])
          ..rect(x, 23, 7, 1, c[1]);
      }
    }),
  );
  pbox(
    b.s,
    v3(-0.02, 0.062, d + 0.0128),
    v3(0.02, 0.09, d + 0.019),
    b.mat('metal', _steel, w: 16, h: 12),
  );
  // What sticks out, each standing on the bag's top.
  extrude(
    b.s,
    roundRect(0.27, 0.094, 0.012),
    const [(0.0003, 1), (0.02, 1.02)],
    frameUp(v3(0, h, 0)),
    hole: roundRect(0.256, 0.084, 0.01),
    side: b.mat('canvas', c[2], w: 48, h: 8, edge: 'none'),
    holeSide: b.mat('canvas', shade(c[0], 0.5), w: 48, h: 8, edge: 'none'),
    cap1: b.mat('canvas', shade(c[2], 1.5), w: 32, h: 16, edge: 'none'),
  );
  final floor = b.mat('canvas', shade(c[0], 0.35), w: 32, h: 16, edge: 'none');
  extrude(
    b.s,
    roundRect(0.2555, 0.0835, 0.0098),
    const [(0.0004, 1), (0.0025, 1)],
    frameUp(v3(0, h, 0)),
    side: floor,
    cap1: floor,
  );
  const y = h + 0.0029;
  final brass = b.mat('brass', 0xFFD9A93D, w: 16, h: 16, edge: 'none');
  for (final (x, z, col) in [
    (-0.105, 0.02, 0xFFD8342E),
    (-0.072, 0.026, 0xFF2AA39A),
    (-0.088, -0.018, 0xFFF2C81E),
  ]) {
    turned(
      b.s,
      v3(x, y, z),
      const [(0.0135, 0), (0.0135, 0.04)],
      b.art('plastic', col, 16, 16, (a) {
        a.rect(0, 0, 16, 2, shade(col, 0.6));
      }, edge: 'none'),
      sides: 8,
      cap1: b.mat('plastic', shade(col, 0.8), w: 8, h: 8, edge: 'none'),
    );
  }
  pbox(
    b.s,
    v3(-0.034, y, 0.004),
    v3(0.012, y + 0.052, 0.03),
    b.mat('metal', 0xFF4A4E58, w: 24, h: 24),
  );
  turned(
    b.s,
    v3(-0.011, y + 0.0525, 0.017),
    const [(0.0105, 0), (0.0105, 0.012), (0.006, 0.026), (0.002, 0.031)],
    brass,
    sides: 8,
    cap1: brass,
  );
  turned(
    b.s,
    v3(0.048, y, 0.012),
    const [(0.022, 0), (0.024, 0.028), (0.018, 0.056), (0.006, 0.08)],
    b.art('paint', c[1], 32, 32, (a) {
      a.rect(0, 20, 32, 5, _cream);
    }, edge: 'none'),
    sides: 10,
    cap1: b.mat('metal', _steel, w: 8, h: 8, edge: 'none'),
  );
  final cell = b.mat('metal', shade(c[2], 1.4), w: 16, h: 16);
  pbox(b.s, v3(0.082, y, -0.012), v3(0.122, y + 0.012, 0.028), cell);
  final lit = _lit(b, c[3], w: 16, h: 16);
  pbox(
    _glow(b, c[3]),
    v3(0.085, y + 0.0123, -0.009),
    v3(0.119, y + 0.047, 0.025),
    lit,
  );
  pbox(b.s, v3(0.082, y + 0.0473, -0.012), v3(0.122, y + 0.057, 0.028), cell);
  // The strap, stiff webbing up behind it.
  List<P2> arch(double k) => [
    for (var i = 0; i <= 10; i++)
      () {
        final t = math.pi * i / 10;
        return (-(0.146 - k) * math.cos(t), 0.17 + (0.155 - k) * math.sin(t));
      }(),
  ];
  extrude(
    b.s,
    [...arch(0), ...arch(0.007).reversed],
    const [(-0.012, 1), (0.012, 1)],
    frameFwd(v3(0, 0, -d - 0.0125)),
    side: b.mat('canvas', c[2], w: 48, h: 16, edge: 'v'),
    cap0: b.mat('canvas', c[2], w: 8, h: 8, edge: 'none'),
    cap1: b.mat('canvas', c[2], w: 8, h: 8, edge: 'none'),
  );
  b.hold = v3(0, 0.3215, -d - 0.0125);
  b.holdRadius = 0.01;
  b.points['light'] = v3(0.102, y + 0.03, 0.008);
  b.game['ammo'] = 'any';
  b.game['fits'] = const [
    'pistol',
    'revolver',
    'smallMachineGun',
    'pumpShotgun',
    'sciFiRifle',
  ];
}

/// A bar across four finger rings, a lit burst on it, stones beside it.
void _ring(PlainBuild b) {
  final c = b.c;
  final metal = b.mat('brass', c[0], w: 32, h: 16, edge: 'none');
  final deep = b.mat('brass', shade(c[0], 0.75), w: 16, h: 16, edge: 'none');
  for (final x in const [-0.0735, -0.0245, 0.0245, 0.0735]) {
    extrude(
      b.s,
      circle(0.024, 12),
      const [(0.02, 0.96), (0.024, 1), (0.046, 1), (0.05, 0.96)],
      frameUp(v3(x, 0, -0.0245)),
      hole: circle(0.0165, 12),
      side: metal,
      holeSide: deep,
      cap0: deep,
      cap1: deep,
    );
  }
  extrude(
    b.s,
    const [
      (0, 0),
      (0.085, 0),
      (0.102, 0.014),
      (0.102, 0.062),
      (0.085, 0.076),
      (0.06, 0.07),
      (0.034, 0.084),
      (0, 0.092),
      (-0.034, 0.084),
      (-0.06, 0.07),
      (-0.085, 0.076),
      (-0.102, 0.062),
      (-0.102, 0.014),
      (-0.085, 0),
    ],
    const [(0, 1), (0.01, 1), (0.015, 0.94)],
    frameFwd(),
    about: (0, 0.04),
    side: metal,
    cap0: deep,
    cap1: b.art('brass', c[0], 96, 48, (a) {
      a
        ..frame(4, 6, 88, 38, shade(c[0], 0.6))
        ..frame(5, 7, 86, 36, mix(c[0], 0xFFFFFFFF, 0.4));
    }, edge: 'none'),
  );
  final stone = b.art('flat', c[1], 16, 16, (a) {
    a
      ..disc(8, 8, 7, mix(c[1], 0xFFFFFFFF, 0.25))
      ..disc(6, 6, 3, 0xFFFFFFFF);
  }, edge: 'none');
  for (final s in const [-1.0, 1.0]) {
    for (final (x, y) in const [
      (0.056, 0.038),
      (0.076, 0.024),
      (0.076, 0.052),
      (0.092, 0.038),
    ]) {
      turned(
        b.s,
        v3(s * x, y, 0.0153),
        const [(0.0085, 0), (0.0085, 0.003), (0.005, 0.007)],
        stone,
        axis: v3(0, 0, 1),
        sides: 6,
        cap1: stone,
      );
    }
  }
  final lit = _lit(b, c[2], w: 40, h: 40);
  extrude(
    _glow(b, c[2]),
    [
      for (var i = 0; i < 20; i++)
        () {
          final t = i * math.pi / 10, q = i.isEven ? 0.036 : 0.021;
          return (q * math.sin(t), q * math.cos(t));
        }(),
    ],
    const [(0, 1), (0.007, 1), (0.015, 0.5)],
    frameFwd(v3(0, 0.043, 0.0153)),
    side: b.mat('flat', c[2], w: 8, h: 8, edge: 'none'),
    cap0: deep,
    cap1: lit,
  );
  b.hold = v3(0, 0.035, 0);
  b.holdRadius = 0.02;
  b.points['light'] = v3(0, 0.043, 0.031);
}

/// A high-top, its toe to +X: sole, lit band, upper, strap, laces, a wing
/// on each side of the ankle.
void _sneaker(PlainBuild b) {
  final c = b.c;
  // Along (0 heel .. 1 toe) and out from the middle, round the foot.
  const half = [
    (0.04, 0.62),
    (0.2, 0.92),
    (0.42, 0.82),
    (0.66, 1.0),
    (0.86, 0.8),
    (0.96, 0.45),
  ];
  final print = <P2>[
    (0, 0),
    ...half,
    (1, 0),
    for (final (s, w) in half.reversed) (s, -w),
  ];
  // Rings (height, heel, toe, half as wide) made a solid; where two meet,
  // only the wider one is closed.
  void solid(
    Facets f,
    List<(double, double, double, double)> rings,
    Tex side, {
    Tex? low,
    Tex? high,
  }) {
    final rs = [
      for (final (y, x0, x1, w) in rings)
        [for (final (s, o) in print) v3(x0 + (x1 - x0) * s, y, o * w)],
    ];
    final y0 = rings.first.$1, y1 = rings.last.$1;
    UvMap on(Tex t) =>
        (p) => t.at((p.x + 0.136) / 0.296, (y1 - p.y) / (y1 - y0));
    UvMap flat(Tex t) =>
        (p) => t.at((p.x + 0.136) / 0.296, p.z / 0.1 + 0.5);
    Vector3 mid(int i) => v3((rings[i].$2 + rings[i].$3) / 2, rings[i].$1, 0);
    for (var i = 0; i + 1 < rs.length; i++) {
      final a = rs[i], z = rs[i + 1], m = (mid(i) + mid(i + 1)) / 2;
      for (var k = 0; k < a.length; k++) {
        final n = (k + 1) % a.length;
        // (Two triangles: the four corners need not lie flat.)
        f.face([a[k], a[n], z[n]], on(side), inside: m);
        f.face([a[k], z[n], z[k]], on(side), inside: m);
      }
    }
    // (In strips across the foot: its waist goes in, a fan would fold.)
    void fill(List<Vector3> r, Tex t, Vector3 inside) {
      final n = r.length;
      for (var k = 0; k < n ~/ 2; k++) {
        f.face(
          [
            r[k],
            r[k + 1],
            if (k + 1 < n ~/ 2) r[n - k - 1],
            if (k > 0) r[n - k],
          ],
          flat(t),
          inside: inside,
        );
      }
    }

    final up = v3(0, 0.01, 0);
    if (low != null) fill(rs.first, low, mid(0) + up);
    if (high != null) fill(rs.last, high, mid(rs.length - 1) - up);
  }

  final tread = b.mat('rubber', c[2], w: 48, h: 16, edge: 'none');
  solid(
    b.s,
    const [(0, -0.128, 0.15, 0.046), (0.013, -0.134, 0.158, 0.05)],
    tread,
    low: tread,
    high: tread,
  );
  final lit = b.art('flat', c[3], 64, 8, (a) {
    for (var i = 0; i < 64; i += 6) {
      a.rect(i, 1, 3, 6, mix(c[3], 0xFFFFFFFF, 0.6));
    }
  }, edge: 'none');
  solid(_glow(b, c[3]), const [
    (0.013, -0.131, 0.154, 0.047),
    (0.025, -0.131, 0.153, 0.047),
  ], lit);
  final white = b.art('rubber', 0xFFEDEAE2, 64, 12, (a) {
    a.rect(0, 8, 64, 2, c[1]);
  }, edge: 'none');
  solid(
    b.s,
    const [(0.025, -0.135, 0.158, 0.05), (0.042, -0.134, 0.152, 0.049)],
    white,
    low: tread,
    high: white,
  );
  const top = 0.186;
  int row(double y) => ((top - y) / (top - 0.0423) * 64).round();
  int col(double x) => ((x + 0.136) / 0.296 * 128).round();
  final upper = b.art('leather', c[0], 128, 64, (a) {
    // (Toe cap, eyestay, heel counter, a zigzag down the side, strap.)
    a
      ..rect(col(0.095), row(0.075), 40, 30, c[1])
      ..rect(0, row(0.1), col(-0.085), 40, c[1])
      ..rect(0, 0, 128, 4, shade(c[1], 0.8));
    for (var i = 0; i < 30; i++) {
      final x = col(-0.06) + i, z = row(0.062) - (i % 12 - 6).abs() - i ~/ 3;
      a.rect(x, z, 1, 6, c[1]);
    }
    a
      ..rect(0, row(0.158), 128, row(0.139) - row(0.158), c[2])
      ..rect(col(-0.03), row(0.158), 5, row(0.139) - row(0.158), c[3])
      ..rect(col(0.095) - 1, row(0.075), 1, 30, shade(c[0], 0.6));
  }, edge: 'none');
  final sock = b.mat('nylon', shade(c[1], 0.45), w: 32, h: 16, edge: 'none');
  solid(
    b.s,
    const [
      (0.042, -0.128, 0.146, 0.046),
      (0.058, -0.13, 0.14, 0.0465),
      (0.072, -0.13, 0.112, 0.045),
      (0.092, -0.128, 0.068, 0.041),
      (0.115, -0.125, 0.036, 0.038),
      (0.139, -0.124, 0.022, 0.037),
      (0.1392, -0.129, 0.028, 0.042),
      (0.158, -0.13, 0.027, 0.042),
      (0.1582, -0.126, 0.021, 0.038),
      (0.172, -0.13, 0.024, 0.041),
      (top, -0.126, 0.02, 0.038),
    ],
    upper,
    high: sock,
  );
  // The tongue out of the top, laces down the front.
  placed(b.s, xf(rz: -0.18, at: v3(-0.002, top + 0.0005, 0)), () {
    pbox(
      b.s,
      v3(0.004, 0.002, -0.022),
      v3(0.015, 0.034, 0.022),
      b.mat('nylon', c[1], w: 24, h: 24),
    );
  });
  final lace = b.mat('canvas', 0xFFF4F1E8, w: 8, h: 32, edge: 'none');
  for (final (x, y, a) in const [
    (0.112, 0.0725, 0.43),
    (0.09, 0.0825, 0.43),
    (0.0685, 0.0925, 0.6),
    (0.052, 0.1045, 0.62),
    (0.0375, 0.1165, 1.0),
  ]) {
    placed(b.s, xf(rz: -a, at: v3(x, y, 0)), () {
      pbox(b.s, v3(-0.0045, 0.001, -0.026), v3(0.0045, 0.006, 0.026), lace);
    });
  }
  // The wings: three feathers each, swept up and back.
  final feather = b.art('plastic', 0xFFF4F1E8, 64, 48, (a) {
    a
      ..line(60, 40, 8, 6, c[1])
      ..line(60, 42, 14, 22, c[1])
      ..line(60, 44, 22, 36, c[1]);
  });
  for (final s in const [-1.0, 1.0]) {
    placed(b.s, xf(ry: s * 0.2, at: v3(-0.035, 0.1, s * 0.0395)), () {
      extrude(
        b.s,
        const [
          (0.012, 0.0),
          (0.01, 0.026),
          (-0.05, 0.075),
          (-0.128, 0.118),
          (-0.098, 0.074),
          (-0.122, 0.07),
          (-0.084, 0.036),
          (-0.104, 0.028),
          (-0.056, 0.002),
        ],
        [(0, 1), (s * 0.007, 0.97)],
        frameFwd(),
        about: (-0.04, 0.03),
        side: b.mat('plastic', c[3], w: 16, h: 8, edge: 'none'),
        cap0: feather,
        cap1: feather,
      );
    });
  }
  b.hold = v3(-0.05, 0.1, 0);
  b.holdRadius = 0.037;
  b.points['light'] = v3(0.01, 0.019, 0);
}

/// One lit lens round the face under a heavy brow, two arms behind.
void _glasses(PlainBuild b) {
  final c = b.c;
  const r = 0.088, z = 0.062;
  final to = _bend(r, xf(at: v3(0, 0, z)));
  const xs = [
    -0.112,
    -0.09,
    -0.06,
    -0.03,
    -0.011,
    0.0,
    0.011,
    0.03,
    0.06,
    0.09,
    0.112,
  ];
  const lo = [0.028, 0.012, 0.002, 0.0, 0.007, 0.02];
  const hi = [0.05, 0.053, 0.056, 0.0575, 0.058, 0.058];
  List<double> both(List<double> h) => [...h, ...h.reversed.skip(1)];
  final dark = b.mat('plastic', shade(c[0], 0.7), w: 16, h: 16, edge: 'none');
  _sheet(
    _glow(b, c[2]),
    xs,
    both(lo),
    both(hi),
    0.004,
    to,
    front: b.art('flat', c[2], 96, 32, (a) {
      a.picture(0, 0, 96, 32, (u, v) {
        final glint = u * 2.2 + v * 0.5;
        if ((glint - 0.62).abs() < 0.06 || (glint - 0.8).abs() < 0.02) {
          return 0xFFFFFFFF;
        }
        return mix(c[2], c[3], (v * 6).floor() / 5);
      });
    }, edge: 'none'),
    back: b.mat('flat', shade(c[2], 0.55), w: 16, h: 16, edge: 'none'),
    edge: b.mat('flat', shade(c[2], 0.7), w: 8, h: 8, edge: 'none'),
  );
  _sheet(
    b.s,
    xs,
    [for (final y in both(hi)) y + 0.0004],
    [for (final y in both(hi)) y + 0.012],
    0.011,
    (p) => to(v3(p.x, p.y, p.z + 0.0035)),
    front: b.art('plastic', c[0], 96, 8, (a) {
      a
        ..rect(0, 1, 96, 1, mix(c[0], 0xFFFFFFFF, 0.35))
        ..rect(4, 3, 8, 3, c[1])
        ..rect(84, 3, 8, 3, c[1]);
    }, edge: 'none'),
    back: dark,
    edge: b.mat('plastic', c[0], w: 16, h: 8, edge: 'none'),
  );
  // The arms: straight back, their tips bent down to the ground.
  final arm = b.mat('plastic', c[0], w: 48, h: 16);
  final tip = b.mat('rubber', c[1], w: 16, h: 16);
  for (final s in const [-1.0, 1.0]) {
    void rod(List<P2> side, Tex t) => extrude(
      b.s,
      side,
      [(s * 0.0815, 1), (s * 0.0875, 1)],
      (z, y, x) => v3(x, y, z),
      side: t,
      cap0: t,
      cap1: t,
    );
    rod(const [
      (-0.0022, 0.034),
      (-0.0022, 0.0625),
      (-0.06, 0.054),
      (-0.06, 0.042),
    ], arm);
    rod(const [
      (-0.0603, 0.042),
      (-0.0603, 0.054),
      (-0.082, 0.05),
      (-0.106, 0.008),
      (-0.106, 0.0),
      (-0.098, 0.0),
      (-0.078, 0.036),
    ], tip);
  }
  b.hold = v3(0, 0.035, z);
  b.holdRadius = 0.015;
  b.points['light'] = v3(0, 0.035, z + 0.001);
}

/// A shield lying on its back, a lit one on it, its chain laid out
/// behind it.
void _medal(PlainBuild b) {
  final c = b.c;
  final metal = b.mat('brass', c[0], w: 48, h: 16, edge: 'none');
  final deep = b.mat('brass', shade(c[0], 0.7), w: 16, h: 16, edge: 'none');
  // (Seen from above, its point toward the front.)
  final o = v3(0, 0, 0.066);
  extrude(
    b.s,
    _shield(0.15, 0.16),
    const [(0, 0.96), (0.004, 1), (0.014, 1), (0.02, 0.92)],
    frameUp(o),
    side: metal,
    cap0: deep,
    cap1: b.art('brass', c[0], 80, 80, (a) {
      a.disc(40, 38, 30, shade(c[0], 0.7));
      for (var i = 0; i < 24; i++) {
        final t = i * math.pi / 12;
        a.line(
          40,
          38,
          40 + 44 * math.sin(t),
          38 + 44 * math.cos(t),
          i.isEven ? shade(c[0], 0.55) : mix(c[0], 0xFFFFFFFF, 0.35),
        );
      }
    }, edge: 'none'),
  );
  extrude(
    _glow(b, c[2]),
    _shield(0.078, 0.085),
    const [(0, 1), (0.007, 1), (0.014, 0.72)],
    frameUp(o + v3(0, 0.0204, 0)),
    side: b.mat('flat', shade(c[2], 0.85), w: 8, h: 8, edge: 'none'),
    cap1: _lit(b, c[2]),
  );
  final stone = b.art('flat', c[1], 16, 16, (a) {
    a
      ..disc(8, 8, 7, mix(c[1], 0xFFFFFFFF, 0.25))
      ..disc(6, 6, 3, 0xFFFFFFFF);
  }, edge: 'none');
  for (final (x, z) in const [
    (-0.052, -0.05),
    (0.052, -0.05),
    (-0.054, 0.0),
    (0.054, 0.0),
    (0.0, 0.056),
  ]) {
    turned(
      b.s,
      o + v3(x, 0.0203, z),
      const [(0.008, 0), (0.008, 0.003), (0.0045, 0.0065)],
      stone,
      sides: 6,
      cap1: stone,
    );
  }
  // The chain: heavy links end to end from the bail round and back.
  final link = b.mat('brass', c[0], w: 16, h: 8, edge: 'none');
  const n = 11, thick = 0.0056;
  final mid = v3(0, 0, -0.082);
  const ax = 0.1, az = 0.062;
  Vector3 at(double u) {
    final t = u * 2 * math.pi;
    return mid + v3(ax * math.sin(t), 0, az * math.cos(t));
  }

  // (Even steps along the oval.)
  final fine = [for (var i = 0; i <= 720; i++) at(i / 720)];
  final far = <double>[0];
  for (var i = 1; i < fine.length; i++) {
    far.add(far.last + (fine[i] - fine[i - 1]).length);
  }
  Vector3 along(double d) {
    var i = 1;
    while (i < fine.length - 1 && far[i] < d) {
      i++;
    }
    final k = (d - far[i - 1]) / (far[i] - far[i - 1]);
    return fine[i - 1] + (fine[i] - fine[i - 1]) * k.clamp(0.0, 1.0);
  }

  final step = far.last / n;
  for (var i = 0; i < n; i++) {
    final p = along(step * i), q = along(step * (i + 1));
    final d = (q - p).normalized(), side = v3(d.z, 0, -d.x);
    final m = (p + q) / 2, half = (q - p).length / 2 - thick - 0.0006;
    pipe(
      b.s,
      [
        for (final (a, w) in const [
          (1.0, 0.45),
          (0.65, 1.0),
          (-0.65, 1.0),
          (-1.0, 0.45),
          (-1.0, -0.45),
          (-0.65, -1.0),
          (0.65, -1.0),
          (1.0, -0.45),
        ])
          m + d * (a * half) + side * (w * 0.0125) + v3(0, thick, 0),
      ],
      thick,
      link,
      sides: 5,
      loop: true,
      normal: v3(0, 1, 0),
    );
  }
  b.hold = o + v3(0, 0.01, 0);
  b.holdRadius = 0.02;
  b.points['light'] = o + v3(0, 0.035, 0);
}

/// A flame's outline, its tip up: a round foot, a tall tongue leaning to
/// the right, a lick on each side of it.
const _fire = <P2>[
  (0.0, -0.142),
  (0.042, -0.136),
  (0.08, -0.114),
  (0.106, -0.078),
  (0.116, -0.034),
  (0.117, 0.014),
  (0.11, 0.056),
  (0.094, 0.096),
  (0.082, 0.052),
  (0.064, 0.02),
  (0.061, 0.062),
  (0.053, 0.104),
  (0.038, 0.14),
  (0.01, 0.174),
  (0.008, 0.138),
  (-0.006, 0.104),
  (-0.028, 0.074),
  (-0.052, 0.034),
  (-0.06, 0.064),
  (-0.076, 0.098),
  (-0.102, 0.124),
  (-0.108, 0.08),
  (-0.115, 0.04),
  (-0.119, 0.0),
  (-0.117, -0.04),
  (-0.106, -0.08),
  (-0.08, -0.115),
  (-0.042, -0.136),
];

/// The hot heart low in it: one drop leaning the same way.
const _fireHeart = <P2>[
  (0.0, -0.105),
  (0.03, -0.098),
  (0.05, -0.077),
  (0.055, -0.048),
  (0.046, -0.018),
  (0.03, 0.01),
  (0.016, 0.046),
  (0.004, 0.012),
  (-0.018, -0.012),
  (-0.036, -0.034),
  (-0.042, -0.06),
  (-0.032, -0.088),
];

/// [p] (going anticlockwise) drawn in by [d] all round.
List<P2> _drawnIn(List<P2> p, double d) => [
  for (var i = 0; i < p.length; i++)
    () {
      final a = p[(i - 1) % p.length], o = p[i], b = p[(i + 1) % p.length];
      P2 inward(P2 from, P2 to) {
        final x = to.$1 - from.$1, y = to.$2 - from.$2;
        final l = math.sqrt(x * x + y * y);
        return (-y / l, x / l);
      }

      final m = inward(a, o), n = inward(o, b);
      final k = d / (1 + m.$1 * n.$1 + m.$2 * n.$2);
      return (o.$1 + (m.$1 + n.$1) * k, o.$2 + (m.$2 + n.$2) * k);
    }(),
];

/// A fat flame badge lying on its back, its tip away from the front: a
/// heavy rim, the lit flame on it, its hot heart on that.
void _flame(PlainBuild b) {
  final c = b.c;
  const foot = (0.0, -0.045);
  extrude(
    b.s,
    _fire,
    const [(0, 0.95), (0.005, 1), (0.02, 1), (0.025, 0.96)],
    frameUp(),
    about: foot,
    side: b.mat('brass', c[0], w: 64, h: 12, edge: 'none'),
    cap0: b.mat('brass', shade(c[0], 0.75), w: 16, h: 16, edge: 'none'),
    cap1: b.mat('brass', mix(c[0], 0xFFFFFFFF, 0.12), w: 48, h: 48),
  );
  final light = _glow(b, c[1]);
  extrude(
    light,
    _drawnIn(_fire, 0.013),
    const [(0.0271, 1), (0.039, 1), (0.047, 0.95)],
    frameUp(),
    about: foot,
    side: b.mat('flat', shade(c[2], 0.9), w: 8, h: 8, edge: 'none'),
    // (Its tongues go over to the tips' colour in hard steps.)
    cap1: b.art('flat', c[1], 64, 80, (a) {
      a.picture(0, 0, 64, 80, (u, v) {
        final x = u - 0.5, y = (v - 0.72) * 1.3;
        final d = math.sqrt(x * x + y * y);
        return mix(c[1], c[2], ((d - 0.36) * 8).floor().clamp(0, 3) / 3);
      });
    }, edge: 'none'),
  );
  extrude(
    light,
    _fireHeart,
    const [(0.0491, 1), (0.055, 1), (0.06, 0.8)],
    frameUp(),
    about: foot,
    side: b.mat('flat', c[3], w: 8, h: 8, edge: 'none'),
    cap1: _lit(b, c[3], w: 24, h: 32),
  );
  b.hold = v3(0, 0.0125, 0.03);
  b.holdRadius = 0.02;
  b.points['light'] = v3(0, 0.0604, 0.045);
  b.points['tip'] = v3(0.01, 0.0125, -0.174);
}
