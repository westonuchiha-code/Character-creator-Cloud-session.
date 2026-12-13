/// Orbs: marbles, beads, bouncy balls, gems, pearls, crystal balls,
/// glowing XP orbs, statue eyes and cannonballs. The kinds with their
/// real sizes, the slots they choose from (shape, pattern, sparkle,
/// material, stand, jar or bowl), colours, sliders, colourways and the
/// ready-made orbs; and an orb's plan ([OrbPlan]): its shape, the layers
/// it is made of and where its pattern goes. The geometry is
/// `orb_build.dart`'s, the page's paint `orb_paint.dart`'s.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Clear, Vector3;

import 'design.dart';
import 'geometry.dart' show Tex;
import 'registry.dart';

/// What makes a kind of orb: its diameter (metres), what a game uses it
/// as, and the parts it starts with.
class OrbKind {
  const OrbKind(
    this.id,
    this.label,
    this.diameter,
    this.use,
    this.parts, {
    this.note = '',
  });
  final String id, label, use, note;
  final double diameter;
  final Map<String, String> parts;
}

Map<String, String> _kindParts(
  String pattern,
  String material, {
  String shape = 'sphere',
  String mix = 'one',
  String sparkle = 'none',
  String stand = 'none',
}) => {
  'orbShape': shape,
  'orbPattern': pattern,
  'orbMix': mix,
  'orbSparkle': sparkle,
  'orbMaterial': material,
  'orbStand': stand,
  'orbGroup': 'one',
};

final List<OrbKind> orbKinds = [
  OrbKind(
    'marble',
    'Marble',
    0.016,
    'marble',
    _kindParts('catseye', 'core'),
    note: '16 mm of glass',
  ),
  OrbKind(
    'shooter',
    'Shooter marble',
    0.025,
    'marble',
    _kindParts('swirl', 'gloss', mix: 'three'),
    note: 'The big one you shoot with',
  ),
  OrbKind(
    'bead',
    'Bead',
    0.008,
    'bead',
    _kindParts('twist', 'tinted', mix: 'two'),
    note: 'A hole through it',
  ),
  OrbKind(
    'bouncy',
    'Bouncy ball',
    0.035,
    'toy',
    _kindParts('patch', 'rubber', mix: 'three'),
    note: 'Rubber, with a mould seam',
  ),
  OrbKind(
    'gem',
    'Gem orb',
    0.022,
    'gem',
    _kindParts('solid', 'tinted', shape: 'facet'),
    note: 'Cut in facets',
  ),
  OrbKind(
    'pearl',
    'Pearl',
    0.012,
    'treasure',
    _kindParts('solid', 'opal'),
    note: 'Milky treasure',
  ),
  OrbKind(
    'crystal',
    'Crystal ball',
    0.15,
    'decor',
    _kindParts('solid', 'core', stand: 'ring'),
    note: '15 cm, on a stand',
  ),
  OrbKind(
    'xp',
    'Glowing orb',
    0.07,
    'xp',
    _kindParts('solid', 'glow'),
    note: 'Experience, mana, a pickup',
  ),
  OrbKind(
    'eye',
    'Statue eye',
    0.06,
    'eye',
    _kindParts('iris', 'gloss', mix: 'two'),
    note: 'An iris looking forward',
  ),
  OrbKind(
    'shot',
    'Cannonball',
    0.11,
    'projectile',
    _kindParts('solid', 'metal'),
    note: 'Something to fire',
  ),
];

OrbKind orbKindOf(String id) =>
    orbKinds.firstWhere((k) => k.id == id, orElse: () => orbKinds.first);

OrbKind orbKindIn(GameItemDesign d) => orbKindOf(d.part('orbKind', 'marble'));

/// Patterns with ribbons that turn round the orb (the Twist slider).
const orbTwisted = {'catseye', 'twist', 'swirl', 'wave', 'onion'};

final List<ItemSlot> orbSlots = [
  ItemSlot(
    'orbKind',
    'Kind',
    [for (final k in orbKinds) ItemOption(k.id, k.label, note: k.note)],
    area: 'type',
    family: 'orb',
  ),
  const ItemSlot(
    'orbShape',
    'Shape',
    [
      ItemOption('sphere', 'Sphere'),
      ItemOption('egg', 'Egg'),
      ItemOption('oval', 'Oval', note: 'Longer one way'),
      ItemOption('disc', 'Lozenge', note: 'A flattened disc'),
      ItemOption('drop', 'Teardrop'),
      ItemOption('facet', 'Cut in facets', note: 'A table top and bottom'),
    ],
    area: 'shape',
    family: 'orb',
  ),
  const ItemSlot(
    'orbPattern',
    'Pattern',
    [
      ItemOption('solid', 'Plain'),
      ItemOption('catseye', "Cat's eye", note: 'A twisted vane inside'),
      ItemOption('twist', 'Twisted stripes', note: 'Candy-cane ribbons'),
      ItemOption('swirl', 'Swirl'),
      ItemOption('wave', 'Waves', note: 'Combed zigzag lines'),
      ItemOption('lava', 'Lava', note: 'Blobs of colour'),
      ItemOption('agate', 'Marbled', note: 'Bands and veins'),
      ItemOption('patch', 'Patchwork', note: 'A quilt of squares'),
      ItemOption('onion', 'Onionskin', note: 'Stretched flecks'),
      ItemOption('iris', 'Eye', note: 'A pupil and an iris'),
    ],
    area: 'pattern',
    family: 'orb',
  ),
  ItemSlot(
    'orbMix',
    'Pattern colours',
    const [
      ItemOption('one', 'One colour'),
      ItemOption('two', 'Two'),
      ItemOption('three', 'Three'),
    ],
    area: 'pattern',
    family: 'orb',
    when: (d) => d.part('orbPattern') != 'solid',
  ),
  const ItemSlot(
    'orbSparkle',
    'Sparkle',
    [
      ItemOption('none', 'None'),
      ItemOption('glitter', 'Glitter', note: 'Fine bright specks'),
      ItemOption('aventurine', 'Aventurine', note: 'Thick coppery flakes'),
    ],
    area: 'pattern',
    family: 'orb',
  ),
  const ItemSlot(
    'orbMaterial',
    'Material',
    [
      ItemOption('core', 'Clear glass', note: 'The colour is inside'),
      ItemOption('tinted', 'Tinted glass'),
      ItemOption('opal', 'Milky glass', note: 'Opal, pearl'),
      ItemOption('gloss', 'Solid glossy'),
      ItemOption('rubber', 'Rubber'),
      ItemOption('stone', 'Polished stone'),
      ItemOption('metal', 'Metal'),
      ItemOption('glow', 'Glowing', note: 'A bright core in a halo'),
    ],
    area: 'material',
    family: 'orb',
  ),
  ItemSlot(
    'orbStand',
    'Stand',
    const [
      ItemOption('none', 'None'),
      ItemOption('ring', 'Clear ring', note: 'Acrylic'),
      ItemOption('cup', 'Wood cup'),
      ItemOption('claw', 'Metal claw'),
    ],
    area: 'extras',
    family: 'orb',
    when: (d) => d.part('orbGroup') == 'one',
  ),
  const ItemSlot(
    'orbGroup',
    'How many',
    [
      ItemOption('one', 'One'),
      ItemOption('jar', 'A jar of them', note: 'A glass jar with a lid'),
      ItemOption('bowl', 'A bowl of them', note: 'Heaped up'),
    ],
    area: 'extras',
    family: 'orb',
  ),
];

bool _patterned(GameItemDesign d) => d.part('orbPattern') != 'solid';

final List<ItemChannel> orbChannels = [
  const ItemChannel(
    'orbBase',
    'Glass or body',
    0xFFA9E6C9,
    area: 'material',
    family: 'orb',
  ),
  const ItemChannel(
    'orbA',
    'Pattern',
    0xFFFF3EA5,
    area: 'pattern',
    family: 'orb',
  ),
  ItemChannel(
    'orbB',
    'Pattern 2',
    0xFFF2E26B,
    area: 'pattern',
    family: 'orb',
    when: (d) => _patterned(d) && d.part('orbMix') != 'one',
  ),
  ItemChannel(
    'orbC',
    'Pattern 3',
    0xFF2D6BFF,
    area: 'pattern',
    family: 'orb',
    when: (d) => _patterned(d) && d.part('orbMix') == 'three',
  ),
  ItemChannel(
    'orbStand',
    'Stand, lid or bowl',
    0xFFD4A21F,
    area: 'extras',
    family: 'orb',
    when: (d) =>
        d.part('orbGroup') != 'one' ||
        const {'cup', 'claw'}.contains(d.part('orbStand')),
  ),
];

final List<ItemSlider> orbSliders = [
  const ItemSlider('orbSize', 'Size', area: 'shape', family: 'orb'),
  const ItemSlider(
    'orbSquash',
    'Squash and stretch',
    area: 'shape',
    family: 'orb',
  ),
  ItemSlider(
    'orbTwist',
    'Twist',
    area: 'pattern',
    family: 'orb',
    when: (d) => orbTwisted.contains(d.part('orbPattern')),
  ),
  ItemSlider(
    'orbDetail',
    'Pattern size',
    area: 'pattern',
    family: 'orb',
    when: _patterned,
  ),
];

/// An orb slot's choice when a design has none: its kind's.
String? orbDefault(String slot, GameItemDesign d) =>
    slot.startsWith('orb') ? orbKindIn(d).parts[slot] : null;

/// What follows the kind.
const orbFollowMain = <String>[
  'orbShape',
  'orbPattern',
  'orbMix',
  'orbSparkle',
  'orbMaterial',
  'orbStand',
  'orbGroup',
];

/// Colours: bold sets; River Stone is the one calm set.
const orbColorways = <ItemColorway>[
  ItemColorway('Carnival Glass', {
    'orbBase': 0xFFA9E6C9, 'orbA': 0xFFFF3EA5, 'orbB': 0xFFF2E26B, //
    'orbC': 0xFF2D6BFF, 'orbStand': 0xFFD4A21F,
  }),
  ItemColorway('Tiger Lily', {
    'orbBase': 0xFFFF8A1F, 'orbA': 0xFF26262B, 'orbB': 0xFFF4EFE2, //
    'orbC': 0xFFD23A2E, 'orbStand': 0xFF26262B,
  }),
  ItemColorway('Deep Sea', {
    'orbBase': 0xFF2E3A6E, 'orbA': 0xFF19D3F0, 'orbB': 0xFF5FE07A, //
    'orbC': 0xFFF4EFE2, 'orbStand': 0xFFC8CDD6,
  }),
  ItemColorway('Grape Soda', {
    'orbBase': 0xFF8A4BFF, 'orbA': 0xFFA8E61D, 'orbB': 0xFFFF3EA5, //
    'orbC': 0xFFFFE36E, 'orbStand': 0xFFF58BB4,
  }),
  ItemColorway('Watermelon', {
    'orbBase': 0xFF5FE07A, 'orbA': 0xFFD23A2E, 'orbB': 0xFFF58BB4, //
    'orbC': 0xFF26262B, 'orbStand': 0xFF2AA39A,
  }),
  ItemColorway('Lava Lamp', {
    'orbBase': 0xFF7A1F33, 'orbA': 0xFFFF8A1F, 'orbB': 0xFFFFE36E, //
    'orbC': 0xFF2D6BFF, 'orbStand': 0xFFB8732A,
  }),
  ItemColorway('Ice Pop', {
    'orbBase': 0xFFF4EFE2, 'orbA': 0xFF19D3F0, 'orbB': 0xFFFF3EA5, //
    'orbC': 0xFF8A4BFF, 'orbStand': 0xFF19D3F0,
  }),
  ItemColorway('Toxic Lime', {
    'orbBase': 0xFF26262B, 'orbA': 0xFFA8E61D, 'orbB': 0xFF19D3F0, //
    'orbC': 0xFFFF3EA5, 'orbStand': 0xFFA8E61D,
  }),
  ItemColorway('Sunset Sherbet', {
    'orbBase': 0xFFF58BB4, 'orbA': 0xFFFF8A1F, 'orbB': 0xFF8A4BFF, //
    'orbC': 0xFFF2E26B, 'orbStand': 0xFF8A4BFF,
  }),
  ItemColorway('River Stone', {
    'orbBase': 0xFFB9B2A6, 'orbA': 0xFF7A4E2D, 'orbB': 0xFFE9E6DD, //
    'orbC': 0xFF4A4D57, 'orbStand': 0xFF7A4E2D,
  }),
];

/// [w] put on [d].
GameItemDesign withOrbColorway(GameItemDesign d, ItemColorway w) =>
    w.applyTo(d);

// ------------------------------------------------------------ shape

/// A face of an orb's skin: its corners, as points of the round shape
/// it is cut from (a unit ball before [OrbPlan.shaped]).
typedef OrbFace = List<Vector3>;

/// A ball of [bands] rings of [sides] faces (flat quads; triangles at
/// the poles).
List<OrbFace> orbBallFaces(int sides, int bands) {
  Vector3 at(int j, int k) {
    final lat = -math.pi / 2 + math.pi * j / bands;
    final lon = 2 * math.pi * (k % sides) / sides;
    final c = j == 0 || j == bands ? 0.0 : math.cos(lat);
    return Vector3(
      c * math.cos(lon),
      j == 0 ? -1 : (j == bands ? 1 : math.sin(lat)),
      c * math.sin(lon),
    );
  }

  return [
    for (var j = 0; j < bands; j++)
      for (var k = 0; k < sides; k++)
        if (j == 0)
          [at(0, k), at(1, k), at(1, k + 1)]
        else if (j == bands - 1)
          [at(j, k), at(j, k + 1), at(bands, k)]
        else
          [at(j, k), at(j, k + 1), at(j + 1, k + 1), at(j + 1, k)],
  ];
}

/// A cut ball: rings of eight points, each half a step round from the
/// last, joined by triangles; a flat table top and bottom.
List<OrbFace> orbFacetFaces() {
  const n = 8;
  const rings = [
    (0.46, -0.78),
    (0.86, -0.42),
    (1.0, 0.0),
    (0.86, 0.42),
    (0.46, 0.78),
  ];
  Vector3 at(int j, int k) {
    final a = 2 * math.pi * (k + (j.isOdd ? 0.5 : 0)) / n;
    return Vector3(
      rings[j].$1 * math.cos(a),
      rings[j].$2,
      rings[j].$1 * math.sin(a),
    );
  }

  final out = <OrbFace>[];
  for (var k = 0; k < n; k++) {
    out.add([Vector3(0, rings.first.$2, 0), at(0, k), at(0, k + 1)]);
    out.add([Vector3(0, rings.last.$2, 0), at(4, k), at(4, k + 1)]);
  }
  for (var j = 0; j + 1 < rings.length; j++) {
    for (var k = 0; k < n; k++) {
      // (Ring j's point k lies between the next ring's k - 1 and k when
      // j is even, between its k and k + 1 when odd.)
      final up = j.isEven ? k - 1 : k;
      out.add([at(j, k), at(j, k + 1), at(j + 1, up + 1)]);
      out.add([at(j + 1, up), at(j + 1, up + 1), at(j, k)]);
    }
  }
  return out;
}

/// A region of the page an orb's skin is painted on: across is the way
/// round (with a little of the far side again at each end, so a face on
/// the seam stays inside), down is pole to pole.
class OrbMap {
  const OrbMap(this.tex, this.margin);
  final Tex tex;
  final double margin;

  /// The texel of a point [lon] round (it may run a little past either
  /// end) and [lat] up.
  (double, double) at(double lon, double lat) => tex.at(
    margin + (1 - 2 * margin) * (lon / (2 * math.pi) + 0.5),
    0.5 - lat / math.pi,
  );

  /// The direction painted at ([u], [v]) of the region (0..1 each way).
  Vector3 dir(double u, double v) {
    final lon = ((u - margin) / (1 - 2 * margin) - 0.5) * 2 * math.pi;
    final lat = (0.5 - v) * math.pi;
    return Vector3(
      math.cos(lat) * math.cos(lon),
      math.sin(lat),
      math.cos(lat) * math.sin(lon),
    );
  }

  /// The texels of [face]'s corners, kept together across the seam.
  List<(double, double)> uvs(OrbFace face) {
    final mid = face.fold(Vector3.zero(), (a, b) => a + b);
    final lon0 = math.atan2(mid.z, mid.x);
    return [
      for (final p in face)
        () {
          final rho = math.sqrt(p.x * p.x + p.z * p.z);
          var lon = rho < 1e-9 ? lon0 : math.atan2(p.z, p.x);
          if (lon - lon0 > math.pi) lon -= 2 * math.pi;
          if (lon0 - lon > math.pi) lon += 2 * math.pi;
          return at(lon, math.atan2(p.y, rho));
        }(),
    ];
  }
}

const _clearGlass = Clear(tint: 0.6, cover: 0.02, edge: 0.22, shine: 0.6);
const _tintedGlass = Clear(tint: 0.9, cover: 0.3, edge: 0.3, shine: 0.8);

/// What an orb is made of, worked out once for the builder and the
/// painter. An orb is layers round one middle, each the same shape at
/// its own size: a clear shell, and inside it a painted ball, ribbons
/// (a layer with gaps, its far side seen through them) or a cat's eye
/// vane; nothing touches, so the engine can sort it from any side.
class OrbPlan {
  OrbPlan(this.design) : kind = orbKindIn(design) {
    String p(String slot) => ItemKit.slot(slot)!.valueIn(design);
    double s(String id) => ItemKit.slider(id)!.valueIn(design);
    shape = p('orbShape');
    pattern = p('orbPattern');
    material = p('orbMaterial');
    sparkle = p('orbSparkle');
    group = p('orbGroup');
    stand = group == 'one' ? p('orbStand') : 'none';
    colours = pattern == 'solid'
        ? 1
        : const {'one': 1, 'two': 2, 'three': 3}[p('orbMix')]!;
    final size = s('orbSize');
    r = kind.diameter / 2 * (size < 0 ? 1 + 0.5 * size : 1 + 2 * size);
    squash = 1 + 0.5 * s('orbSquash');
    twist = 1 + 0.9 * s('orbTwist');
    detail = math.pow(2, 0.8 * s('orbDetail')).toDouble();
    seed = 17 + orbKinds.indexOf(kind) * 131 + pattern.length * 7;
    faces = shape == 'facet' ? orbFacetFaces() : orbBallFaces(16, 10);
    var lo = double.infinity, hi = 0.0;
    for (final f in faces) {
      final q = [for (final v in f) shaped(v)];
      final n = (q[1] - q[0]).cross(q[2] - q[0]);
      if (n.length > 1e-12) lo = math.min(lo, n.normalized().dot(q[0]).abs());
      for (final v in q) {
        hi = math.max(hi, v.length);
      }
    }
    thin = lo;
    reach = hi;
    _layers();
  }

  final GameItemDesign design;
  final OrbKind kind;
  late final String shape, pattern, material, sparkle, group, stand;

  /// How many pattern colours are in use (1..3).
  late final int colours;

  /// The orb's radius before its shape (metres).
  late final double r;
  late final double squash, twist, detail;
  late final int seed;

  /// The skin's faces, round.
  late final List<OrbFace> faces;

  /// The nearest a face comes to the middle and the furthest a corner
  /// goes from it (by [r]).
  late final double thin, reach;

  bool get glass => material == 'core' || material == 'tinted';
  bool get glows => material == 'glow';
  bool get seeThrough => glass || material == 'opal' || glows;
  bool get pile => group != 'one';

  /// What is inside a glass orb: 'none', 'ball' (a plain coloured core),
  /// 'vane' (a cat's eye), 'ribbons' (a patterned layer with gaps and
  /// its far side) or 'wall' (tinted glass's lit far side alone).
  String inner = 'none';

  /// Sizes of the layers by the skin's (0: there is none): the ribbons'
  /// near and far sides, the core ball, the vane, the painted body under
  /// a clear coat, a glowing orb's bright core and its inner halo.
  double ribbons = 0, ribbonsBack = 0, ball = 0, vane = 0, wall = 0;
  double body = 1, glowCore = 0, glowMid = 0;

  /// A clear coat over a painted body (glossy and polished orbs).
  bool coat = false;

  /// The see-through look of the skin when it is neither plain glass
  /// nor solid.
  Clear? clear;

  /// A round point [u] in the orb's shape (by [r]).
  Vector3 shaped(Vector3 u) {
    final l = u.length;
    if (l < 1e-12) return Vector3.zero();
    final d = u / l;
    Vector3 q;
    switch (shape) {
      case 'egg':
        final w = 0.95 * (1 - 0.17 * d.y);
        q = Vector3(d.x * w, d.y * 1.22, d.z * w);
      case 'oval':
        q = Vector3(d.x * 1.32, d.y * 0.84, d.z * 0.84);
      case 'disc':
        q = Vector3(d.x * 1.12, d.y * 0.5, d.z * 1.12);
      case 'drop':
        final t = math.acos(d.y.clamp(-1.0, 1.0));
        final st = math.sin(t);
        final rho = st < 1e-9 ? 0.0 : 1.3 * math.sin(t / 2);
        q = Vector3(d.x * rho, 1.3 * d.y, d.z * rho);
      default:
        q = d;
    }
    final k = 1 / math.sqrt(squash);
    return Vector3(q.x * k, q.y * squash, q.z * k) * l;
  }

  /// The layers that fit: each needs room from the next (more than the
  /// sort's slack, and than the flat-layer check where faces are big).
  void _layers() {
    final t = thin * r;
    final g = r * reach < 0.0034 ? 0.00055 : 0.001;
    switch (material) {
      case 'core' || 'tinted':
        final front = math.min(0.78, 1 - g / t);
        if (front < 0.55) break;
        if (pattern == 'solid' && material == 'tinted') {
          inner = 'wall';
          wall = front + 0.04;
        } else if (pattern == 'solid') {
          inner = 'ball';
          ball = 0.5;
        } else if (pattern == 'catseye') {
          inner = 'vane';
          vane = (shape == 'facet' ? thin : 1) * front / 0.78;
        } else {
          inner = 'ribbons';
          ribbons = front;
          ribbonsBack = front - 0.13;
        }
        clear = material == 'tinted' ? _tintedGlass : _clearGlass;
      case 'opal':
        clear = const Clear(tint: 0.25, cover: 0.8, edge: 0.2, shine: 0.55);
      case 'gloss' || 'stone':
        final s = math.min(0.9, 1 - g / t);
        if (s >= 0.7) {
          coat = true;
          body = s;
        }
      case 'glow':
        clear = const Clear(tint: 0, cover: 0.2, edge: 0, shine: 0);
        if (0.2 * t >= g) {
          glowCore = 0.6;
          glowMid = 0.8;
        } else if (0.4 * t >= g) {
          glowCore = 0.6;
        }
    }
    if (glass) clear ??= material == 'tinted' ? _tintedGlass : _clearGlass;
  }

  /// The pattern is painted on the skin itself (not on a layer inside).
  bool get onSkin => inner == 'none';

  /// How the pattern lies on the orb: its poles are tipped toward the
  /// front, so a ribbon's turn shows (an eye looks straight ahead).
  Vector3 tilt(Vector3 p) {
    if (pattern == 'iris') return p;
    final a = _turnX(p, 0.6);
    return _turnY(a, 0.45);
  }

  /// [tilt] undone: where a point of the orb is on the pattern.
  Vector3 untilt(Vector3 p) {
    if (pattern == 'iris') return p;
    return _turnX(_turnY(p, -0.45), -0.6);
  }

  static Vector3 _turnX(Vector3 p, double a) {
    final c = math.cos(a), s = math.sin(a);
    return Vector3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
  }

  static Vector3 _turnY(Vector3 p, double a) {
    final c = math.cos(a), s = math.sin(a);
    return Vector3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
  }
}

/// Where the orbs of a pile lie: middles (by an orb's radius, the
/// lowest layer at height 0) packed as oranges are stacked, [layers]
/// high, none further than [room] from the axis. [heap]: an orb needs
/// the three under it (a heap in a bowl); else the walls hold them (a
/// jar), and [seed] leaves a few out of the top layer.
List<Vector3> orbPile(
  double room,
  int layers,
  double step, {
  bool heap = false,
  int seed = 0,
}) {
  final rise = step * 0.81;
  final out = <Vector3>[];
  var under = <(double, double)>[];
  final e1 = (step, 0.0), e2 = (step / 2, step * math.sqrt(3) / 2);
  for (var l = 0; l < layers; l++) {
    // (Odd layers sit in the pockets of even ones.)
    final ox = l.isOdd ? step / 2 : 0.0;
    final oz = l.isOdd ? step / (2 * math.sqrt(3)) : 0.0;
    final here = <(double, double)>[];
    for (var i = -6; i <= 6; i++) {
      for (var j = -6; j <= 6; j++) {
        final x = i * e1.$1 + j * e2.$1 + ox, z = i * e1.$2 + j * e2.$2 + oz;
        if (math.sqrt(x * x + z * z) > room) continue;
        if (heap && l > 0) {
          var held = 0;
          for (final (ux, uz) in under) {
            final d = math.sqrt((ux - x) * (ux - x) + (uz - z) * (uz - z));
            if (d < step * 0.6) held++;
          }
          if (held < 3) continue;
        }
        if (!heap && l == layers - 1 && l > 0) {
          final h = ((i * 7919 + j * 104729 + seed * 31) & 0xFFFF) % 10;
          if (h < 4) continue;
        }
        here.add((x, z));
      }
    }
    if (here.isEmpty) break;
    for (final (x, z) in here) {
      out.add(Vector3(x, l * rise, z));
    }
    under = here;
  }
  return out;
}

// ------------------------------------------------------------ presets

GameItemDesign _o(
  String name,
  String kind,
  Map<String, String> parts, {
  ItemColorway? way,
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => GameItemDesign(
  name: name,
  family: 'orb',
  parts: {'orbKind': kind, ...parts},
  colors: {...?way?.colors, ...colors},
  sliders: sliders,
);

final List<GameItemDesign> orbPresets = [
  _o(
    "Classic Cat's Eye",
    'marble',
    const {},
    colors: {'orbBase': 0xFFA9E6C9, 'orbA': 0xFFF2E26B},
  ),
  _o(
    'Three-Colour Cat',
    'marble',
    const {'orbMix': 'three'},
    way: orbColorways[0],
    sliders: {'orbTwist': 0.5},
  ),
  _o('Shooter Marble', 'shooter', const {}, way: orbColorways[2]),
  _o(
    'Swirl Art Marble',
    'shooter',
    const {'orbMaterial': 'core', 'orbMix': 'three'},
    colors: {
      'orbBase': 0xFFF4EFE2, 'orbA': 0xFF19D3F0, 'orbB': 0xFF2D6BFF, //
      'orbC': 0xFF5FE07A,
    },
    sliders: {'orbSize': 0.3, 'orbTwist': 0.4},
  ),
  _o(
    'Candy Cane Marble',
    'marble',
    const {'orbPattern': 'twist', 'orbMix': 'two'},
    colors: {'orbBase': 0xFFF4EFE2, 'orbA': 0xFFD23A2E, 'orbB': 0xFF5FE07A},
  ),
  _o(
    'Lava Marble',
    'shooter',
    const {'orbPattern': 'lava', 'orbMaterial': 'core', 'orbMix': 'three'},
    colors: {
      'orbBase': 0xFFFFE36E, 'orbA': 0xFF2D6BFF, 'orbB': 0xFFFF8A1F, //
      'orbC': 0xFFD23A2E,
    },
    sliders: {'orbSize': 0.5},
  ),
  _o(
    'Glitter Wave Marble',
    'shooter',
    const {
      'orbPattern': 'wave', 'orbMaterial': 'core', 'orbMix': 'three', //
      'orbSparkle': 'glitter', 'orbStand': 'ring',
    },
    colors: {
      'orbBase': 0xFFF4EFE2, 'orbA': 0xFFFF3EA5, 'orbB': 0xFFFF8A1F, //
      'orbC': 0xFFA8E61D,
    },
    sliders: {'orbSize': 0.4},
  ),
  _o(
    'Onionskin Marble',
    'marble',
    const {'orbPattern': 'onion', 'orbMaterial': 'gloss', 'orbMix': 'three'},
    way: orbColorways[5],
    colors: {'orbBase': 0xFFF4EFE2},
  ),
  _o('Bouncy Ball', 'bouncy', const {}, way: orbColorways[3]),
  _o(
    'Swirly Bouncer',
    'bouncy',
    const {'orbPattern': 'agate', 'orbMix': 'two'},
    way: orbColorways[4],
    sliders: {'orbSize': -0.3},
  ),
  _o(
    'XP Orb',
    'xp',
    const {},
    colors: {'orbBase': 0xFFA8E61D, 'orbA': 0xFFFFE36E},
  ),
  _o(
    'Fire Orb',
    'xp',
    const {'orbPattern': 'lava', 'orbMix': 'two'},
    colors: {'orbBase': 0xFFFF8A1F, 'orbA': 0xFFD23A2E, 'orbB': 0xFFFFE36E},
    sliders: {'orbSize': 0.4},
  ),
  _o(
    'Ruby Gem',
    'gem',
    const {},
    colors: {'orbBase': 0xFFE8304E, 'orbA': 0xFFFF8A9C},
  ),
  _o(
    'Sapphire Teardrop',
    'gem',
    const {'orbShape': 'drop', 'orbSparkle': 'glitter'},
    colors: {'orbBase': 0xFF2D6BFF, 'orbA': 0xFF19D3F0},
  ),
  _o(
    'Crystal Ball on a Stand',
    'crystal',
    const {'orbPattern': 'swirl', 'orbMix': 'two', 'orbSparkle': 'glitter'},
    colors: {
      'orbBase': 0xFFE8F4FF, 'orbA': 0xFFC7B3F0, 'orbB': 0xFF19D3F0, //
      'orbStand': 0xFF7A4E2D,
    },
    sliders: {'orbTwist': -0.4, 'orbDetail': -0.4},
  ),
  _o("Seer's Orb", 'crystal', const {
    'orbStand': 'claw',
    'orbMaterial': 'tinted',
    'orbPattern': 'lava',
  }, way: orbColorways[3]),
  _o(
    'Statue Eye',
    'eye',
    const {},
    colors: {'orbBase': 0xFFF4EFE2, 'orbA': 0xFF2AA39A, 'orbB': 0xFFF2E26B},
  ),
  _o(
    'Pearl',
    'pearl',
    const {},
    colors: {'orbBase': 0xFFF4EFE2, 'orbA': 0xFFF58BB4},
  ),
  _o(
    'Opal Egg',
    'pearl',
    const {'orbShape': 'egg', 'orbSparkle': 'aventurine', 'orbStand': 'cup'},
    colors: {
      'orbBase': 0xFFA9E6C9, 'orbA': 0xFFFF3EA5, 'orbStand': 0xFF7A4E2D, //
    },
    sliders: {'orbSize': 1},
  ),
  _o(
    'Agate Worry Stone',
    'shooter',
    const {
      'orbShape': 'disc', 'orbPattern': 'agate', 'orbMaterial': 'stone', //
      'orbMix': 'three',
    },
    way: orbColorways[9],
    sliders: {'orbSize': 0.3},
  ),
  _o(
    'Cannonball',
    'shot',
    const {},
    colors: {'orbBase': 0xFF4A4D57, 'orbA': 0xFFC8CDD6},
  ),
  _o(
    'Twist Bead',
    'bead',
    const {},
    colors: {'orbBase': 0xFF19D3F0, 'orbA': 0xFFF4EFE2, 'orbB': 0xFFFF3EA5},
  ),
  _o(
    'Jar of Marbles',
    'marble',
    const {'orbGroup': 'jar', 'orbMix': 'three'},
    way: orbColorways[0],
    colors: {'orbStand': 0xFFC8CDD6},
  ),
  _o(
    'Bowl of Bouncy Balls',
    'bouncy',
    const {'orbGroup': 'bowl'},
    way: orbColorways[8],
    colors: {'orbStand': 0xFF2AA39A},
    sliders: {'orbSize': -0.4},
  ),
];
