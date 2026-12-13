/// Spiky balls: wobbling toy balls, baby sensory balls, cartoon bombs,
/// grenades, sea mines and mace heads. The kinds with their real sizes,
/// the slots they choose from (body, spikes, layout, finish, fitting),
/// colours, sliders, colourways and the ready-made balls; and a ball's
/// plan ([SpikePlan]): where every spike stands, its shape, and what the
/// fitting needs. The geometry is `spikeball_build.dart`'s, the page's
/// paint `spikeball_paint.dart`'s.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import 'design.dart';
import 'registry.dart';

/// What makes a kind of spiky ball: its body's diameter (metres), what a
/// game uses it as, and the parts it starts with.
class SpikeKind {
  const SpikeKind(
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

const spikeKinds = <SpikeKind>[
  SpikeKind('toy', 'Toy ball', 0.10, 'toy', {
    'spikeBody': 'halves',
    'spikeType': 'cup',
    'spikeLayout': '12',
    'spikeFinish': 'gloss',
    'spikeFitting': 'none',
    'spikeMix': 'four',
  }, note: 'Wobbles and buzzes'),
  SpikeKind('sensory', 'Sensory ball', 0.13, 'toy', {
    'spikeBody': 'emboss',
    'spikeType': 'ribbed',
    'spikeLayout': '12',
    'spikeFinish': 'gloss',
    'spikeFitting': 'none',
    'spikeMix': 'four',
  }, note: 'Soft ribbed spikes, moulded shapes'),
  SpikeKind('bomb', 'Cartoon bomb', 0.22, 'bomb', {
    'spikeBody': 'smooth',
    'spikeType': 'horn',
    'spikeLayout': 'none',
    'spikeFinish': 'gloss',
    'spikeFitting': 'fuse',
    'spikeMix': 'one',
  }, note: 'A fuse on top'),
  SpikeKind('grenade', 'Grenade', 0.065, 'grenade', {
    'spikeBody': 'ridges',
    'spikeType': 'horn',
    'spikeLayout': 'none',
    'spikeFinish': 'military',
    'spikeFitting': 'pin',
    'spikeMix': 'one',
  }, note: 'Pin and lever'),
  SpikeKind('mine', 'Sea mine', 0.9, 'mine', {
    'spikeBody': 'halves',
    'spikeType': 'prong',
    'spikeLayout': '14',
    'spikeFinish': 'rusty',
    'spikeFitting': 'chain',
    'spikeMix': 'one',
  }, note: 'Contact horns, a chain'),
  SpikeKind('mace', 'Mace head', 0.11, 'mace', {
    'spikeBody': 'smooth',
    'spikeType': 'horn',
    'spikeLayout': '14',
    'spikeFinish': 'cast',
    'spikeFitting': 'handle',
    'spikeMix': 'one',
  }, note: 'On a haft'),
];

SpikeKind spikeKindOf(String id) =>
    spikeKinds.firstWhere((k) => k.id == id, orElse: () => spikeKinds.first);

SpikeKind spikeKindIn(GameItemDesign d) =>
    spikeKindOf(d.part('spikeKind', 'toy'));

/// The spike layouts: how many, spread evenly.
const spikeLayouts = ['none', '6', '8', '12', '14', '20'];

final List<ItemSlot> spikeSlots = [
  ItemSlot(
    'spikeKind',
    'Kind',
    [for (final k in spikeKinds) ItemOption(k.id, k.label, note: k.note)],
    area: 'type',
    family: 'spikeball',
  ),
  const ItemSlot(
    'spikeBody',
    'Ball',
    [
      ItemOption('smooth', 'Smooth'),
      ItemOption('emboss', 'Moulded shapes', note: 'Stars, swirls, rings'),
      ItemOption('ridges', 'Moulded ridges', note: 'A grid of grooves'),
      ItemOption('halves', 'Two halves', note: 'A seam band round the middle'),
    ],
    area: 'body',
    family: 'spikeball',
  ),
  const ItemSlot(
    'spikeType',
    'Spikes',
    [
      ItemOption('cup', 'Soft cups', note: 'Wider at the end'),
      ItemOption('ribbed', 'Ribbed cones', note: 'Stepped rings'),
      ItemOption('peg', 'Pegs on collars'),
      ItemOption('horn', 'Sharp horns'),
      ItemOption('prong', 'Contact horns', note: 'A short horn with a cap'),
    ],
    area: 'spikes',
    family: 'spikeball',
  ),
  const ItemSlot(
    'spikeLayout',
    'How many',
    [
      ItemOption('none', 'No spikes'),
      ItemOption('6', '6 spikes'),
      ItemOption('8', '8 spikes'),
      ItemOption('12', '12 spikes'),
      ItemOption('14', '14 spikes'),
      ItemOption('20', '20 spikes'),
    ],
    area: 'spikes',
    family: 'spikeball',
  ),
  ItemSlot(
    'spikeMix',
    'Spike colours',
    const [
      ItemOption('one', 'One colour'),
      ItemOption('two', 'Two, in turn'),
      ItemOption('four', 'Four, in turn'),
    ],
    area: 'spikes',
    family: 'spikeball',
    when: (d) => d.part('spikeLayout') != 'none',
  ),
  const ItemSlot(
    'spikeFinish',
    'Finish',
    [
      ItemOption('gloss', 'Glossy toy plastic'),
      ItemOption('soft', 'Soft rubber'),
      ItemOption('rusty', 'Rusty iron'),
      ItemOption('military', 'Painted metal'),
      ItemOption('cast', 'Cast metal'),
    ],
    area: 'finish',
    family: 'spikeball',
  ),
  const ItemSlot(
    'spikeFitting',
    'Fitting',
    [
      ItemOption('none', 'None'),
      ItemOption('fuse', 'Fuse', note: 'A cartoon bomb'),
      ItemOption('pin', 'Pin and lever', note: 'A grenade'),
      ItemOption('chain', 'Chain stub', note: 'A sea mine'),
      ItemOption('handle', 'Haft', note: 'A mace'),
    ],
    area: 'fitting',
    family: 'spikeball',
  ),
];

bool _spiky(GameItemDesign d) => d.part('spikeLayout') != 'none';

final List<ItemChannel> spikeChannels = [
  const ItemChannel(
    'spikeBall',
    'Ball',
    0xFFF4EFE2,
    area: 'body',
    family: 'spikeball',
  ),
  ItemChannel(
    'spikeBand',
    'Band and shapes',
    0xFF19D3F0,
    area: 'body',
    family: 'spikeball',
    when: (d) => d.part('spikeBody') != 'smooth',
  ),
  ItemChannel(
    'spikeA',
    'Spikes',
    0xFFFF3EA5,
    area: 'spikes',
    family: 'spikeball',
    when: _spiky,
  ),
  ItemChannel(
    'spikeB',
    'Spikes 2',
    0xFFFF8A1F,
    area: 'spikes',
    family: 'spikeball',
    when: (d) => _spiky(d) && d.part('spikeMix') != 'one',
  ),
  ItemChannel(
    'spikeC',
    'Spikes 3',
    0xFFA8E61D,
    area: 'spikes',
    family: 'spikeball',
    when: (d) => _spiky(d) && d.part('spikeMix') == 'four',
  ),
  ItemChannel(
    'spikeD',
    'Spikes 4',
    0xFFF2E26B,
    area: 'spikes',
    family: 'spikeball',
    when: (d) => _spiky(d) && d.part('spikeMix') == 'four',
  ),
  ItemChannel(
    'spikeCollar',
    'Collars and caps',
    0xFFF2E26B,
    area: 'spikes',
    family: 'spikeball',
    when: (d) =>
        _spiky(d) && const {'peg', 'prong'}.contains(d.part('spikeType')),
  ),
  ItemChannel(
    'spikeFit',
    'Fitting',
    0xFFD4A21F,
    area: 'fitting',
    family: 'spikeball',
    when: (d) => d.part('spikeFitting') != 'none',
  ),
];

final List<ItemSlider> spikeSliders = [
  const ItemSlider('spikeSize', 'Size', area: 'body', family: 'spikeball'),
  ItemSlider(
    'spikeLength',
    'Spike length',
    area: 'spikes',
    family: 'spikeball',
    when: _spiky,
  ),
  ItemSlider(
    'spikeThick',
    'Spike thickness',
    area: 'spikes',
    family: 'spikeball',
    when: _spiky,
  ),
  const ItemSlider(
    'spikeWear',
    'Wear',
    area: 'finish',
    family: 'spikeball',
    min: 0,
    max: 1,
  ),
];

/// A spiky ball slot's choice when a design has none: its kind's.
String? spikeDefault(String slot, GameItemDesign d) =>
    slot.startsWith('spike') ? spikeKindIn(d).parts[slot] : null;

/// What follows the kind: its body, spikes, finish and fitting.
const spikeFollowMain = <String>[
  'spikeBody',
  'spikeType',
  'spikeLayout',
  'spikeFinish',
  'spikeFitting',
  'spikeMix',
];

/// Colours: bold toy sets first, then a few for weapons; Olive Drab is
/// the one calm set.
const spikeColorways = <ItemColorway>[
  ItemColorway('Neon Party', {
    'spikeBall': 0xFFF4EFE2, 'spikeBand': 0xFF19D3F0, //
    'spikeA': 0xFFFF3EA5, 'spikeB': 0xFFFF8A1F, 'spikeC': 0xFFA8E61D,
    'spikeD': 0xFFFF5C9C, 'spikeCollar': 0xFFF2E26B, 'spikeFit': 0xFF26262B,
  }),
  ItemColorway('Cobalt Fruit Punch', {
    'spikeBall': 0xFF3D7BD9, 'spikeBand': 0xFF2E3A6E, //
    'spikeA': 0xFFD23A2E, 'spikeB': 0xFFF2E26B, 'spikeC': 0xFF5FE07A,
    'spikeD': 0xFFFF8A1F, 'spikeCollar': 0xFFF2E26B, 'spikeFit': 0xFFF4EFE2,
  }),
  ItemColorway('Lime Pegs', {
    'spikeBall': 0xFFA8E61D, 'spikeBand': 0xFF2AA39A, //
    'spikeA': 0xFF2D6BFF, 'spikeB': 0xFF8A4BFF, 'spikeC': 0xFF19D3F0,
    'spikeD': 0xFFFF3EA5, 'spikeCollar': 0xFFF2E26B, 'spikeFit': 0xFF2E3A6E,
  }),
  ItemColorway('Bubblegum Grape', {
    'spikeBall': 0xFFF58BB4, 'spikeBand': 0xFF8A4BFF, //
    'spikeA': 0xFFFF8A1F, 'spikeB': 0xFFA8E61D, 'spikeC': 0xFFFFE36E,
    'spikeD': 0xFF19D3F0, 'spikeCollar': 0xFF8A4BFF, 'spikeFit': 0xFF8A4BFF,
  }),
  ItemColorway('Midnight Glow', {
    'spikeBall': 0xFF2E2A6E, 'spikeBand': 0xFFFF3EA5, //
    'spikeA': 0xFFA8E61D, 'spikeB': 0xFF19D3F0, 'spikeC': 0xFFFF3EA5,
    'spikeD': 0xFFFF8A1F, 'spikeCollar': 0xFFF4EFE2, 'spikeFit': 0xFFF4EFE2,
  }),
  ItemColorway('Tangerine Teal', {
    'spikeBall': 0xFFFF8A1F, 'spikeBand': 0xFF2AA39A, //
    'spikeA': 0xFF2AA39A, 'spikeB': 0xFFC7B3F0, 'spikeC': 0xFF3D7BD9,
    'spikeD': 0xFFF4EFE2, 'spikeCollar': 0xFF26262B, 'spikeFit': 0xFF26262B,
  }),
  ItemColorway('Hazard Black', {
    'spikeBall': 0xFF26262B, 'spikeBand': 0xFFFF8A1F, //
    'spikeA': 0xFFFF8A1F, 'spikeB': 0xFFF2E26B, 'spikeC': 0xFFFF8A1F,
    'spikeD': 0xFFF2E26B, 'spikeCollar': 0xFFF2E26B, 'spikeFit': 0xFFD23A2E,
  }),
  ItemColorway('Oxblood Brass', {
    'spikeBall': 0xFF7A1F33, 'spikeBand': 0xFFD4A21F, //
    'spikeA': 0xFFD4A21F, 'spikeB': 0xFFB8732A, 'spikeC': 0xFFD4A21F,
    'spikeD': 0xFFB8732A, 'spikeCollar': 0xFFE6D9A8, 'spikeFit': 0xFF4A4D57,
  }),
  ItemColorway('Cobalt Steel', {
    'spikeBall': 0xFF2E3A6E, 'spikeBand': 0xFFD23A2E, //
    'spikeA': 0xFFC8CDD6, 'spikeB': 0xFFE9E6DD, 'spikeC': 0xFFC8CDD6,
    'spikeD': 0xFFE9E6DD, 'spikeCollar': 0xFFD23A2E, 'spikeFit': 0xFFD23A2E,
  }),
  ItemColorway('Olive Drab', {
    'spikeBall': 0xFF5B6B3A, 'spikeBand': 0xFFD4A21F, //
    'spikeA': 0xFF4A4D57, 'spikeB': 0xFF5B6B3A, 'spikeC': 0xFF4A4D57,
    'spikeD': 0xFF5B6B3A, 'spikeCollar': 0xFFD4A21F, 'spikeFit': 0xFFB9B2A6,
  }),
];

/// [w] put on [d].
GameItemDesign withSpikeColorway(GameItemDesign d, ItemColorway w) =>
    w.applyTo(d);

/// A ball's own randomness (where its rust and scuffs are).
int spikeSeedOf(GameItemDesign d) {
  var h = 29 + spikeKinds.indexWhere((k) => k.id == spikeKindIn(d).id) * 97;
  for (final c in d.name.codeUnits) {
    h = (h * 31 + c) & 0x3FFFFFFF;
  }
  return h;
}

// ------------------------------------------------------------ plan

/// A point of a spike's outline: radius [r] and height [y] above its
/// foot (metres); [collar]: the segment ending here is in the collar
/// colour (a peg's collar, a horn's cap).
class SpikePt {
  const SpikePt(this.r, this.y, {this.collar = false});
  final double r, y;
  final bool collar;
}

/// One spike: which way it points ([dir], from the ball's middle, in the
/// ball's own frame) and which of the spike colours it takes (0..3).
class SpikeAt {
  const SpikeAt(this.dir, this.colour);
  final Vector3 dir;
  final int colour;
}

/// A cone from the ball's middle that something keeps to: its axis and
/// half angle (radians).
typedef KeepOut = (Vector3 dir, double half);

/// The angle between unit vectors [a] and [b].
double angleOf(Vector3 a, Vector3 b) => math.acos(a.dot(b).clamp(-1.0, 1.0));

/// The layout's directions, evenly spread (one up where there is one).
List<Vector3> spikeDirections(String layout) {
  final out = <Vector3>[];
  void ring(int n, double polar, double turn) {
    for (var k = 0; k < n; k++) {
      final a = turn + 2 * math.pi * k / n;
      out.add(
        Vector3(
          math.sin(polar) * math.cos(a),
          math.cos(polar),
          math.sin(polar) * math.sin(a),
        ),
      );
    }
  }

  const corner = 0.9553166181245093; // acos(1 / sqrt(3))
  switch (layout) {
    case '6':
      out.addAll([Vector3(0, 1, 0), Vector3(0, -1, 0)]);
      ring(4, math.pi / 2, 0);
    case '8':
      ring(4, corner, math.pi / 4);
      ring(4, math.pi - corner, math.pi / 4);
    case '12':
      final p = math.atan(2.0);
      out.addAll([Vector3(0, 1, 0), Vector3(0, -1, 0)]);
      ring(5, p, 0);
      ring(5, math.pi - p, math.pi / 5);
    case '14':
      out.addAll([Vector3(0, 1, 0), Vector3(0, -1, 0)]);
      ring(4, math.pi / 2, 0);
      ring(4, corner, math.pi / 4);
      ring(4, math.pi - corner, math.pi / 4);
    case '20':
      const p1 = 0.6523581397843682, p2 = 1.3820857960113346;
      ring(5, p1, 0);
      ring(5, p2, 0);
      ring(5, math.pi - p2, math.pi / 5);
      ring(5, math.pi - p1, math.pi / 5);
  }
  return out;
}

/// The smallest angle between any two of [dirs] (pi if fewer than two).
double smallestGap(List<Vector3> dirs) {
  var m = math.pi;
  for (var i = 0; i < dirs.length; i++) {
    for (var j = i + 1; j < dirs.length; j++) {
      m = math.min(m, angleOf(dirs[i], dirs[j]));
    }
  }
  return m;
}

/// What a spiky ball is made of, worked out once for the builder and the
/// painter. Everything is in the ball's own frame (its middle at the
/// origin; a fitting's top is +Y); [rest] turns it as it lies.
class SpikePlan {
  SpikePlan(this.design) : kind = spikeKindIn(design) {
    String p(String slot) => ItemKit.slot(slot)!.valueIn(design);
    double s(String id) => ItemKit.slider(id)!.valueIn(design);
    body = p('spikeBody');
    type = p('spikeType');
    layout = p('spikeLayout');
    finish = p('spikeFinish');
    fitting = p('spikeFitting');
    mix = p('spikeMix');
    wear = s('spikeWear');
    seed = spikeSeedOf(design);
    final size = s('spikeSize');
    r = kind.diameter / 2 * (size < 0 ? 1 + 0.55 * size : 1 + 1.3 * size);
    final len = s('spikeLength'), thick = s('spikeThick');
    lengthK = len < 0 ? 1 + 0.5 * len : 1 + 0.8 * len;
    thickK = thick < 0 ? 1 + 0.45 * thick : 1 + 0.6 * thick;
    _fittingParts();
    _spikes();
  }

  final GameItemDesign design;
  final SpikeKind kind;
  late final String body, type, layout, finish, fitting, mix;
  late final double wear, lengthK, thickK;
  late final int seed;

  /// The body's radius (metres).
  late final double r;

  /// The spikes, and the outline every one of them has.
  final List<SpikeAt> spikes = [];
  List<SpikePt> profile = const [];

  /// Spikes the layout had that the fitting took the place of.
  int dropped = 0;

  /// The fitting's foot: which way it stands, its radius on the ball.
  Vector3 fitDir = Vector3(0, 1, 0);
  double fitFoot = 0;

  /// Cones the fitting keeps to.
  final List<KeepOut> fitCones = [];

  // (The fitting's sizes, metres.)
  double neckR = 0, neckH = 0, wickR = 0, ringR = 0, barW = 0, barT = 0;
  double linkL = 0, linkW = 0, linkT = 0, haftR = 0, haftL = 0;

  bool get metal => const {'rusty', 'military', 'cast'}.contains(finish);
  bool get plastic => !metal;

  /// The seam band's half height (two halves), metres.
  double get bandHalf => r * 0.06;

  /// The body's outline (radius, height) from the bottom pole up: a
  /// sphere, or two caps meeting at a band round the middle.
  List<(double, double)> get outline {
    const bands = 12;
    if (body != 'halves') {
      return [
        for (var j = 0; j <= bands; j++)
          () {
            final a = -math.pi / 2 + math.pi * j / bands;
            return (
              j == 0 || j == bands ? 0.0 : r * math.cos(a),
              r * math.sin(a),
            );
          }(),
      ];
    }
    final g = bandHalf, yc = -r * 0.035;
    final rs = math.sqrt(r * r + (g - yc) * (g - yc));
    final a0 = math.asin((g - yc) / rs);
    const caps = 6;
    final up = <(double, double)>[
      for (var j = 0; j <= caps; j++)
        () {
          final a = a0 + (math.pi / 2 - a0) * j / caps;
          return (j == caps ? 0.0 : rs * math.cos(a), yc + rs * math.sin(a));
        }(),
    ];
    return [
      for (final q in up.reversed) (q.$1, -q.$2),
      (r * 1.012, 0.0),
      ...up,
    ];
  }

  /// Sides round the body.
  int get sides => 20;

  /// How the spikes and fitting are coloured: which strip each spike
  /// takes.
  int colourOf(int i) => switch (mix) {
    'two' => i % 2,
    'four' => i % 4,
    _ => 0,
  };

  /// The widest a spike's outline gets, seen from the middle (radians),
  /// its foot at [c] from the middle.
  double envelope(double c) {
    var m = 0.0;
    for (final q in profile) {
      m = math.max(m, math.atan2(q.r, c + q.y));
    }
    return m;
  }

  /// The spike's foot radius.
  double get foot => profile.isEmpty ? 0 : profile.first.r;

  /// The spike's height above its foot.
  double get spikeLength => profile.isEmpty ? 0 : profile.last.y;

  /// The spike outline of [type] for foot radius [f] and length [l].
  static List<SpikePt> outlineOf(String type, double f, double l) {
    SpikePt q(double rr, double yy, {bool collar = false}) =>
        SpikePt(rr * f, yy * l, collar: collar);
    return switch (type) {
      'cup' => [
        q(1, 0),
        q(1.22, 0.84),
        q(1.27, 0.9),
        q(1.24, 0.97),
        q(1.1, 1),
        q(0, 1),
      ],
      'ribbed' => [
        q(1, 0),
        for (var i = 0; i < 4; i++) ...[
          q(1 - 0.16 * i, 0.04 + 0.19 * i + 0.1),
          q((1 - 0.16 * i) * 0.86, 0.04 + 0.19 * i + 0.19),
        ],
        q(0.36, 0.86),
        q(0.22, 0.95),
        q(0, 1),
      ],
      'peg' => [
        q(1, 0, collar: true),
        q(0.96, 0.12, collar: true),
        q(0.82, 0.24, collar: true),
        q(0.6, 0.31, collar: true),
        q(0.34, 0.34, collar: true),
        q(0.34, 0.93),
        q(0.28, 1),
        q(0, 1),
      ],
      'horn' => [q(1, 0), q(0.78, 0.18), q(0.52, 0.45), q(0.26, 0.75), q(0, 1)],
      _ => [
        // A contact horn: a flared root, a neck, a cap over it.
        q(1, 0),
        q(0.8, 0.14),
        q(0.56, 0.32),
        q(0.5, 0.6),
        q(0.76, 0.63, collar: true),
        q(0.8, 0.8, collar: true),
        q(0.62, 0.93, collar: true),
        q(0.3, 1, collar: true),
        q(0, 1, collar: true),
      ],
    };
  }

  /// The fitting's sizes and the cones they keep to.
  void _fittingParts() {
    final up = Vector3(0, 1, 0), down = Vector3(0, -1, 0);
    switch (fitting) {
      case 'fuse':
        neckR = r * 0.2;
        neckH = r * 0.22;
        wickR = r * 0.06;
        fitDir = up;
        fitFoot = neckR * 1.14;
        fitCones.add((up, math.atan2(neckR * 1.4, r) + 0.08));
        for (final p in wickPath(r * 0.95)) {
          fitCones.add((p.normalized(), math.atan2(wickR * 2, p.length)));
        }
      case 'pin':
        neckR = r * 0.27;
        neckH = r * 0.34;
        barW = r * 0.16;
        barT = r * 0.04;
        ringR = r * 0.2;
        wickR = r * 0.03;
        fitDir = up;
        fitFoot = neckR;
        fitCones.add((up, math.atan2(neckR * 1.2, r) + 0.05));
        for (final p in [...leverPath(r * 0.96), ...ringPath(r * 0.96)]) {
          fitCones.add((p.normalized(), math.atan2(barW, p.length)));
        }
      case 'chain':
        neckR = r * 0.16;
        neckH = r * 0.16;
        linkL = r * 0.3;
        linkW = r * 0.17;
        linkT = r * 0.045;
        fitDir = down;
        fitFoot = neckR;
        fitCones.add((down, math.atan2(neckR * 1.3, r) + 0.08));
      case 'handle':
        neckR = r * 0.34;
        neckH = r * 0.24;
        haftR = r * 0.22;
        haftL = r * 2.4;
        fitDir = down;
        fitFoot = neckR;
        fitCones.add((down, math.atan2(neckR * 1.3, r) + 0.08));
    }
  }

  /// A fuse's wick from the top of its neck ([c]: the neck's foot from
  /// the middle), the first two points straight up.
  List<Vector3> wickPath(double c) {
    final y0 = c + neckH, l = r * 0.75;
    return [
      for (var i = 0; i <= 8; i++)
        () {
          final t = i / 8;
          final bend = t * t;
          return Vector3(
            r * 0.22 * bend,
            y0 + l * (t < 0.13 ? t : 0.13 + (t - 0.13) * (1 - 0.35 * t)),
            r * 0.1 * math.sin(t * 2.6) * t,
          );
        }(),
    ];
  }

  /// A grenade's lever: from beside the neck's top, out and down along
  /// the ball (+X side), [c] the neck's foot.
  List<Vector3> leverPath(double c) {
    final yt = c + neckH * 0.85, rl = r * 1.06;
    final x0 = neckR + r * 0.05;
    final a0 = math.asin(math.min(0.95, (neckR + r * 0.3) / rl));
    return [
      Vector3(x0, yt, 0),
      Vector3(neckR + r * 0.2, yt, 0),
      for (var i = 0; i <= 5; i++)
        () {
          final a = a0 + (1.2 - a0) * i / 5;
          return Vector3(rl * math.sin(a), rl * math.cos(a), 0);
        }(),
    ];
  }

  /// A grenade's pull ring (a split ring beside the neck, -X side, its
  /// gap toward the neck).
  List<Vector3> ringPath(double c) {
    final cy = c + neckH * 0.62, cx = -(neckR + r * 0.06 + ringR);
    return [
      for (var i = 0; i <= 10; i++)
        () {
          final a = 0.55 + (2 * math.pi - 1.1) * i / 10;
          return Vector3(cx + ringR * math.cos(a), cy + ringR * math.sin(a), 0);
        }(),
    ];
  }

  /// The spikes: the layout's directions less those the fitting takes,
  /// their outline narrowed until no two (and none and the fitting) can
  /// meet.
  void _spikes() {
    final dirs = spikeDirections(layout);
    if (dirs.isEmpty) return;
    final gap = smallestGap(dirs);
    final (f0, l0) = switch (type) {
      'cup' => (0.2, 0.5),
      'ribbed' => (0.27, 0.44),
      'peg' => (0.3, 0.62),
      'horn' => (0.21, 0.62),
      _ => (0.17, 0.5),
    };
    var f = f0 * r * thickK;
    final l = l0 * r * lengthK;
    // (A foot no wider than a third of the gap; the whole spike inside a
    // cone of a little under half the gap.)
    f = math.min(f, r * math.sin(gap * 0.34));
    double c() => math.sqrt(math.max(0, r * r - f * f)) - r * 0.06;
    for (var k = 0; k < 40; k++) {
      profile = outlineOf(type, f, l);
      if (envelope(c()) <= gap / 2 - 0.035) break;
      f *= 0.94;
    }
    final env = envelope(c());
    var i = 0;
    for (final d in dirs) {
      final hit = fitCones.any((k) => angleOf(d, k.$1) < env + k.$2 + 0.035);
      if (hit) {
        dropped++;
        continue;
      }
      spikes.add(SpikeAt(d, colourOf(i++)));
    }
  }

  /// How it lies: a ball with no fitting is turned a little, so it rests
  /// on its spikes rather than on one.
  Vector3 rest(Vector3 p) {
    if (fitting != 'none' || spikes.isEmpty) return p;
    final ax = Vector3(0.6, 0, 0.8);
    const a = 0.42;
    final c = math.cos(a), s = math.sin(a);
    return p * c + ax.cross(p) * s + ax * (ax.dot(p) * (1 - c));
  }
}

// ------------------------------------------------------------ presets

GameItemDesign _x(
  String name,
  String kind,
  Map<String, String> parts, {
  ItemColorway? way,
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => GameItemDesign(
  name: name,
  family: 'spikeball',
  parts: {'spikeKind': kind, ...parts},
  colors: {...?way?.colors, ...colors},
  sliders: sliders,
);

final List<GameItemDesign> spikePresets = [
  _x('Wobble Buzz Ball', 'toy', const {}, way: spikeColorways[0]),
  _x(
    'Baby Sensory Ball',
    'sensory',
    const {},
    way: spikeColorways[1],
    colors: {'spikeBall': 0xFF19D3F0, 'spikeBand': 0xFF19D3F0},
  ),
  _x(
    'Peg Wobbler',
    'toy',
    const {'spikeBody': 'smooth', 'spikeType': 'peg', 'spikeLayout': '14'},
    way: spikeColorways[2],
    sliders: {'spikeLength': 0.2},
  ),
  _x(
    'Party Wobbler',
    'toy',
    const {'spikeLayout': '8', 'spikeMix': 'two'},
    way: spikeColorways[3],
    sliders: {'spikeThick': 0.4, 'spikeSize': 0.15},
  ),
  _x(
    'Squishy Ball',
    'sensory',
    const {
      'spikeBody': 'smooth', 'spikeType': 'cup', 'spikeLayout': '6', //
      'spikeFinish': 'soft',
    },
    way: spikeColorways[5],
    sliders: {'spikeThick': 0.6, 'spikeLength': -0.3},
  ),
  _x('Cartoon Bomb', 'bomb', const {}, way: spikeColorways[6]),
  _x(
    'Spiky Bomb',
    'bomb',
    const {'spikeLayout': '12'},
    way: spikeColorways[4],
    sliders: {'spikeSize': -0.3},
  ),
  _x('Pineapple Grenade', 'grenade', const {}, way: spikeColorways[9]),
  _x(
    'Sea Mine',
    'mine',
    const {},
    way: spikeColorways[7],
    sliders: {'spikeWear': 0.6},
  ),
  _x(
    'Spiked Mace Head',
    'mace',
    const {},
    colors: {
      'spikeBall': 0xFF4A4D57, 'spikeA': 0xFFC8CDD6, 'spikeFit': 0xFFD23A2E, //
    },
    sliders: {'spikeWear': 0.3},
  ),
  _x(
    'Morning Star',
    'mace',
    const {'spikeLayout': '20', 'spikeFinish': 'rusty', 'spikeBody': 'halves'},
    way: spikeColorways[8],
    sliders: {'spikeLength': 0.4, 'spikeWear': 0.7},
  ),
];

// ------------------------------------------------------------ cube map

/// The ball is painted as six squares, one per side of a cube round it;
/// each face of the ball takes the square its normal points at most.
/// A square spans this much either way on its side (it reaches past the
/// cube's edge: a face near an edge stays inside its square).
const spikeCubeSpan = 1.4;

/// Each square's axis and its across and down directions.
final List<(Vector3, Vector3, Vector3)> spikeCubeAxes = [
  (Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)),
  (Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)),
  (Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)),
  (Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)),
  (Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, -1, 0)),
  (Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, -1, 0)),
];

/// The square a face with normal [n] is painted from.
int spikeCubeFace(Vector3 n) {
  final ax = n.x.abs(), ay = n.y.abs(), az = n.z.abs();
  if (ax >= ay && ax >= az) return n.x >= 0 ? 0 : 1;
  if (ay >= az) return n.y >= 0 ? 2 : 3;
  return n.z >= 0 ? 4 : 5;
}

/// Where [p] (the ball's frame) falls on square [face] (0..1 each way).
(double, double) spikeCubeUv(Vector3 p, int face) {
  final (a, u, v) = spikeCubeAxes[face];
  final k = math.max(1e-6, p.dot(a));
  return (
    (p.dot(u) / k / spikeCubeSpan + 1) / 2,
    (p.dot(v) / k / spikeCubeSpan + 1) / 2,
  );
}

/// The direction square [face] shows at ([u], [v]) (0..1 each way).
Vector3 spikeCubeDir(int face, double u, double v) {
  final (a, uu, vv) = spikeCubeAxes[face];
  return (a +
          uu * ((u * 2 - 1) * spikeCubeSpan) +
          vv * ((v * 2 - 1) * spikeCubeSpan))
      .normalized();
}
