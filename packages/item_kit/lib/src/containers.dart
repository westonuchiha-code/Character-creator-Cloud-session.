/// The containers of the potion and drink family: each a parametric
/// outline (lathed through its [Section]) that the sliders stretch, from
/// a fantasy flask to a gallon jug. Sizes are real ones, in metres.
library;

import 'dart:math' as math;

import 'geometry.dart';

/// How a container is opened: a [bore] (an open neck: corks, stoppers
/// and straws go in it), or a can's [lid] (closed, a tab on top).
enum Mouth { bore, lid }

/// What the sliders make of a container: factors on its height, its width
/// and its neck, and how round its shoulder is.
class Shape {
  const Shape({
    this.hK = 1,
    this.rK = 1,
    this.neckLen = 1,
    this.neckW = 1,
    this.round = 0.5,
  });
  final double hK, rK, neckLen, neckW, round;
}

/// A container's outside as built for one [Shape]: knots from the bottom
/// (y 0) up to the top of the lip ([h]), and where its labels go.
class Profile {
  Profile(
    this.knots, {
    required this.bodyLo,
    required this.bodyHi,
    required this.neckLo,
    this.lobeTop = 0,
    this.chamber,
    this.fillTop,
    this.ribs = const [],
  });
  final List<Knot> knots;

  /// The straight part of the body (a wrap label's band) and where the
  /// neck starts (a neck label sits above it).
  final double bodyLo, bodyHi, neckLo;

  /// Petal feet below this height (PET bottles).
  final double lobeTop;

  /// A ramune's marble chamber: from y0 to y1, its narrowest radius at
  /// the pinch under it and its own radius.
  final ({double y0, double y1, double pinch, double r})? chamber;

  /// The highest the liquid goes (below a ramune's pinch), if lower than
  /// the neck.
  final double? fillTop;

  /// Heights of raised rings (a barrel's hoops): labels keep off them.
  final List<double> ribs;

  double get h => knots.last.$1;
  double get mouthR => knots.last.$2;
  double get maxR => knots.fold(0.0, (m, k) => math.max(m, k.$2));

  /// The petal dip at [y].
  double lobeAt(double y) =>
      lobeTop <= 0 || y >= lobeTop ? 0 : 0.18 * (1 - y / lobeTop);

  /// The narrowest the neck gets (from [neckLo] to the top).
  double get neckR {
    var m = double.infinity;
    for (final (y, r) in knots) {
      if (y >= neckLo - 1e-9) m = math.min(m, r);
    }
    return m.isFinite ? m : mouthR;
  }
}

/// One kind of container.
class ContainerSpec {
  const ContainerSpec(
    this.id,
    this.label,
    this.outline, {
    this.section = const Section(),
    this.mouth = Mouth.bore,
    this.material = 'glass',
    this.cap = 'screw',
    this.caps = bottleCaps,
    this.sliders = allShapeSliders,
    this.lying = false,
    this.hangs = false,
    this.handle = false,
    this.fin = false,
    this.note = '',
  });
  final String id, label, note;
  final Profile Function(Shape s) outline;
  final Section section;
  final Mouth mouth;

  /// Its usual material and cap, and the caps it takes.
  final String material, cap;
  final List<String> caps;

  /// The shape sliders that mean something for it.
  final List<String> sliders;

  /// Built upright, then laid on its side (the fish), or hung upside
  /// down (a blood bag: the spout at the bottom).
  final bool lying, hangs;

  /// A gallon jug's handle; a fish's tail fin.
  final bool handle, fin;
}

const allShapeSliders = [
  'height',
  'width',
  'size',
  'neckLen',
  'neckWidth',
  'shoulder',
];

/// The caps a glass or plastic bottle with a neck takes.
const bottleCaps = [
  'screw',
  'crown',
  'sports',
  'dome',
  'foil',
  'cork',
  'wax',
  'crystal',
  'paper',
  'straw',
  'boba',
  'ramune',
  'none',
];

const _canCaps = ['tab', 'none'];
const _boxCaps = ['straw', 'boba', 'spout', 'screw', 'none'];

// ------------------------------------------------------------ outlines

/// A bottle: a body ([bodyTop] of the height, a [waist] or [bulge] in
/// it), a shoulder up to the neck at [neckStart], the neck ([neckR] of
/// the body's radius; [ribs] rings on it), and a lip ([lipR], [lipH] of
/// the height).
Profile bottle(
  Shape s, {
  required double h0,
  required double r0,
  double base = 0.9,
  double bevel = 0.03,
  double bodyTop = 0.5,
  double neckStart = 0.8,
  double neckR = 0.36,
  double lipR = 0.42,
  double lipH = 0.035,
  double waist = 0,
  double bulge = 0,
  double round = -1,
  int ribs = 0,
  double collar = 0,
  bool petals = false,
}) {
  final h = h0 * s.hK, r = r0 * s.rK;
  final nr = math.min(r * neckR * s.neckW, r * 0.92);
  final lr = math.min(nr * lipR / neckR, r * 0.97);
  final lip = math.max(0.004, lipH * h0 * s.hK);
  final neckLen = ((1 - neckStart) * h0 * s.hK * s.neckLen).clamp(
    lip + 0.004,
    h * 0.62,
  );
  final ns = h - neckLen;
  final shoulderH = (neckStart - bodyTop) * h0 * s.hK;
  final bt = math.max(h * 0.16, ns - shoulderH);
  final rnd = round < 0 ? s.round : (round + (s.round - 0.5)).clamp(0.0, 1.0);
  final k = <Knot>[(0, r * base), (bevel * h, r)];
  // (Where the petal feet end: the wall above is round.)
  if (petals) k.add((h * 0.1, r));
  if (waist > 0) {
    k.add((bt * 0.3, r * (1 - waist * 0.4)));
    k.add((bt * 0.55, r * (1 - waist)));
    k.add((bt * 0.8, r * (1 - waist * 0.4)));
  }
  if (bulge > 0) {
    k.add((bt * 0.35, r * (1 + bulge)));
    k.add((bt * 0.65, r * (1 + bulge)));
  }
  k.add((bt, r));
  k.addAll(curve(bt, r, ns, nr, rnd, steps: 5));
  final neckTop = h - lip;
  if (collar > 0) {
    // (A PET bottle's support ring under the cap.)
    final cy = ns + (neckTop - ns) * 0.35;
    k.add((cy, nr));
    k.add((cy, nr * (1 + collar)));
    k.add((cy + 0.0025, nr * (1 + collar)));
    k.add((cy + 0.0025, nr));
  }
  if (ribs > 0) {
    final span = neckTop - ns;
    for (var i = 0; i < ribs; i++) {
      final y0 = ns + span * (i + 0.2) / ribs,
          y1 = ns + span * (i + 0.8) / ribs;
      k.add((y0, nr));
      k.add(((y0 + y1) / 2, nr * 1.12));
      k.add((y1, nr));
    }
  }
  k.add((neckTop, nr));
  if (lr > nr + 1e-5) k.add((neckTop, lr));
  k.add((h, lr));
  return Profile(
    k,
    bodyLo: bevel * h + 0.004 + (petals ? h * 0.06 : 0),
    bodyHi: bt - 0.002,
    neckLo: ns,
    lobeTop: petals ? h * 0.1 : 0,
  );
}

Profile _flask(Shape s) {
  final r = 0.052 * s.rK, rv = r * (0.85 + 0.15 * s.hK);
  final nr = math.min(r * 0.24 * s.neckW, r * 0.6), lr = nr * 1.3;
  final k = <Knot>[];
  final an = math.acos(nr / r);
  for (var i = 0; i <= 8; i++) {
    final a = -math.pi / 2 + (an + math.pi / 2) * i / 8;
    k.add((
      rv + rv * math.sin(a),
      math.max(r * math.cos(a), i == 0 ? 0.25 * r : 0),
    ));
  }
  final top = k.last.$1;
  final neck = 0.07 * s.hK * s.neckLen;
  k.add((top + neck, nr));
  k.add((top + neck, lr));
  k.add((top + neck + 0.006, lr));
  return Profile(k, bodyLo: rv * 0.55, bodyHi: rv * 1.35, neckLo: top);
}

Profile _vial(Shape s) {
  final r = 0.014 * s.rK, h = 0.1 * s.hK;
  final k = <Knot>[];
  for (var i = 0; i <= 4; i++) {
    final a = -math.pi / 2 + math.pi / 2 * i / 4;
    k.add((
      r + r * math.sin(a),
      math.max(r * math.cos(a), i == 0 ? 0.3 * r : 0),
    ));
  }
  final lr = r * 1.18;
  k.add((h - 0.006, r));
  k.add((h - 0.006, lr));
  k.add((h, lr));
  return Profile(k, bodyLo: r * 1.3, bodyHi: h * 0.78, neckLo: h * 0.82);
}

Profile _barrel(Shape s) {
  final h = 0.1 * s.hK, r = 0.029 * s.rK;
  final mr = math.min(r * 0.82 * s.neckW, r * 0.92);
  final hoop = <double>[h * 0.14, h * 0.72];
  final k = <Knot>[
    (0, r * 0.86),
    (h * 0.04, r * 0.96),
    (hoop[0] - 0.002, r),
    (hoop[0], r * 1.06),
    (hoop[0] + 0.003, r * 1.06),
    (hoop[0] + 0.005, r * 1.02),
    (h * 0.43, r * 1.08),
    (hoop[1] - 0.005, r * 1.02),
    (hoop[1] - 0.003, r * 1.07),
    (hoop[1], r * 1.07),
    (hoop[1] + 0.002, r),
    ...curve(hoop[1] + 0.002, r, h * 0.9, mr, s.round, steps: 3),
    (h, mr),
  ];
  return Profile(
    k,
    bodyLo: hoop[0] + 0.007,
    bodyHi: hoop[1] - 0.007,
    neckLo: h * 0.9,
    ribs: hoop,
  );
}

Profile _can(Shape s, double h0) {
  final h = h0 * s.hK, r = 0.033 * s.rK;
  return Profile(
    [
      (0.0045, 0.0),
      (0.0045, r * 0.55),
      (0, r * 0.78),
      (0, r * 0.88),
      (0.008, r),
      (h - 0.014, r),
      ...curve(h - 0.014, r, h - 0.002, r * 0.86, s.round * 0.6, steps: 2),
      (h, r * 0.86),
      (h, r * 0.8),
      (h - 0.004, r * 0.78),
      (h - 0.004, 0.0),
    ],
    bodyLo: 0.01,
    bodyHi: h - 0.016,
    neckLo: h - 0.014,
  );
}

Profile _ramune(Shape s) {
  final h = 0.2 * s.hK, r = 0.03 * s.rK;
  final pinch = 0.33 * r * s.neckW, cr = 0.58 * r * s.neckW;
  final py = h * 0.58, c1 = py + 0.042 * s.neckLen * s.hK;
  final k = <Knot>[
    (0, r * 0.88),
    (h * 0.03, r),
    (h * 0.42, r),
    ...curve(h * 0.42, r, py, pinch, 0.25, steps: 4),
    (py + 0.004, pinch),
    ...curve(py + 0.004, pinch, py + 0.014, cr, 0.0, steps: 2),
    (c1 - 0.008, cr),
    (c1, cr * 0.78),
    (h - 0.006, cr * 0.75),
    (h - 0.006, cr * 0.82),
    (h, cr * 0.82),
  ];
  return Profile(
    k,
    bodyLo: h * 0.08,
    bodyHi: h * 0.4,
    neckLo: py,
    chamber: (y0: py + 0.004, y1: c1 - 0.008, pinch: pinch, r: cr),
    fillTop: py - 0.003,
  );
}

Profile _bulbs(Shape s) {
  final h = 0.19 * s.hK, r = 0.03 * s.rK, nr = r * 0.34 * s.neckW;
  final k = <Knot>[(0, r * 0.8)];
  void bulb(double y0, double y1, double rb, double rw) {
    for (var i = 1; i <= 4; i++) {
      final t = i / 4;
      k.add((y0 + (y1 - y0) * t, rw + (rb - rw) * math.sin(math.pi * t)));
    }
  }

  k.add((h * 0.03, r * 0.9));
  bulb(h * 0.03, h * 0.42, r, r * 0.62);
  bulb(h * 0.42, h * 0.66, r * 0.86, r * 0.52);
  bulb(h * 0.66, h * 0.82, r * 0.66, nr);
  k.add((h - 0.005, nr));
  k.add((h - 0.005, nr * 1.25));
  k.add((h, nr * 1.25));
  return Profile(k, bodyLo: h * 0.12, bodyHi: h * 0.33, neckLo: h * 0.82);
}

Profile _jug(Shape s) {
  final h = 0.2 * s.hK, r = 0.062 * s.rK;
  final nr = math.min(r * 0.17 * s.neckW, r * 0.5), lr = nr * 1.45;
  final k = <Knot>[(0, r * 0.7), (h * 0.04, r * 0.86)];
  for (var i = 1; i <= 6; i++) {
    final a = -0.6 + 1.9 * i / 6;
    k.add((
      h * 0.42 + h * 0.34 * math.sin(a),
      r * math.cos(a) * (i == 1 ? 1 : 1),
    ));
  }
  final ns = h * 0.88 - (s.neckLen - 1) * h * 0.08;
  k.add((ns, nr));
  k.add((h - 0.006, nr));
  k.add((h - 0.006, lr));
  k.add((h, lr));
  // (The curve rises from the base to the shoulder: keep its knots in
  // order and its top under the neck.)
  final kk = <Knot>[];
  for (final p in k) {
    if (kk.isNotEmpty && p.$1 < kk.last.$1) continue;
    kk.add(p);
  }
  return Profile(kk, bodyLo: h * 0.16, bodyHi: h * 0.56, neckLo: ns);
}

Profile _fish(Shape s) {
  // (Built standing: the tail at the bottom, the mouth on top; laid on
  // its side after.)
  final h = 0.1 * s.hK, r = 0.017 * s.rK;
  final nr = r * 0.32 * s.neckW;
  return Profile(
    [
      (0, r * 0.3),
      (h * 0.12, r * 0.62),
      (h * 0.32, r * 0.92),
      (h * 0.5, r),
      (h * 0.66, r * 0.9),
      ...curve(h * 0.66, r * 0.9, h * 0.86, nr, s.round, steps: 3),
      (h - 0.005, nr),
      (h - 0.005, nr * 1.2),
      (h, nr * 1.2),
    ],
    bodyLo: h * 0.3,
    bodyHi: h * 0.62,
    neckLo: h * 0.86,
  );
}

Profile _juiceBox(Shape s) {
  final h = 0.105 * s.hK, r = 0.033 * s.rK;
  final hole = 0.0045 * s.neckW;
  return Profile(
    [(0, r), (h - 0.003, r), (h - 0.003, r * 0.96), (h, r * 0.96), (h, hole)],
    bodyLo: 0.006,
    bodyHi: h - 0.008,
    neckLo: h,
  );
}

Profile _pouch(Shape s) {
  final h = 0.15 * s.hK, r = 0.055 * s.rK;
  final sr = 0.006 * s.neckW;
  return Profile(
    [
      (0, r * 0.82),
      (h * 0.06, r),
      (h * 0.78, r),
      ...curve(h * 0.78, r, h * 0.93, r * 0.62, s.round, steps: 2),
      (h * 0.93, sr * 1.6),
      (h - 0.008, sr * 1.6),
      (h - 0.008, sr),
      (h, sr),
    ],
    bodyLo: h * 0.1,
    bodyHi: h * 0.74,
    neckLo: h * 0.93,
  );
}

Profile _ivBag(Shape s) {
  // (Built with the port on top; hung upside down after, the port
  // under and the hanging tab on top.)
  final h = 0.19 * s.hK, r = 0.055 * s.rK;
  final pr = 0.0055 * s.neckW;
  return Profile(
    [
      (0, r * 0.7),
      (h * 0.05, r * 0.95),
      (h * 0.12, r),
      (h * 0.78, r),
      ...curve(h * 0.78, r, h * 0.9, r * 0.24, 0.2, steps: 2),
      (h * 0.92, pr),
      (h, pr),
    ],
    bodyLo: h * 0.16,
    bodyHi: h * 0.74,
    neckLo: h * 0.9,
  );
}

Profile _gallon(Shape s) => bottle(
  s,
  h0: 0.29,
  r0: 0.072,
  base: 0.94,
  bevel: 0.025,
  bodyTop: 0.66,
  neckStart: 0.88,
  neckR: 0.3,
  lipR: 0.34,
  lipH: 0.06,
  round: 0.45,
);

// ------------------------------------------------------------ catalogue

final List<ContainerSpec> containerSpecs = [
  ContainerSpec(
    'flask',
    'Round flask',
    _flask,
    cap: 'cork',
    sliders: const ['width', 'size', 'height', 'neckLen', 'neckWidth'],
    note: 'Classic fantasy potion',
  ),
  ContainerSpec(
    'vial',
    'Vial',
    _vial,
    cap: 'cork',
    sliders: const ['height', 'width', 'size'],
    note: 'A thin test tube of potion',
  ),
  ContainerSpec(
    'sports',
    'Squat sports bottle',
    (s) => bottle(
      s,
      h0: 0.17,
      r0: 0.038,
      base: 0.92,
      bodyTop: 0.5,
      neckStart: 0.78,
      neckR: 0.76,
      lipR: 0.8,
      lipH: 0.07,
    ),
    cap: 'sports',
  ),
  ContainerSpec(
    'longneck',
    'Long-neck soda',
    (s) => bottle(
      s,
      h0: 0.23,
      r0: 0.031,
      bodyTop: 0.42,
      neckStart: 0.76,
      neckR: 0.36,
      lipR: 0.42,
      round: 0.15,
    ),
    cap: 'crown',
  ),
  ContainerSpec(
    'elixir',
    'Tall elixir (ribbed neck)',
    (s) => bottle(
      s,
      h0: 0.26,
      r0: 0.033,
      bodyTop: 0.46,
      neckStart: 0.62,
      neckR: 0.42,
      lipR: 0.48,
      ribs: 5,
      round: 0.3,
    ),
    cap: 'screw',
  ),
  ContainerSpec(
    'orbitz',
    'Short wide floatie bottle',
    (s) => bottle(
      s,
      h0: 0.19,
      r0: 0.04,
      base: 0.85,
      bodyTop: 0.38,
      neckStart: 0.84,
      neckR: 0.46,
      lipR: 0.5,
      bulge: 0.06,
      round: 0.1,
    ),
    cap: 'screw',
  ),
  ContainerSpec(
    'embossed',
    'Embossed glass',
    (s) => bottle(
      s,
      h0: 0.2,
      r0: 0.034,
      bodyTop: 0.5,
      neckStart: 0.8,
      neckR: 0.38,
      lipR: 0.44,
    ),
    cap: 'crown',
    note: 'Scales, diamonds, a swirl or a creature on the shoulder',
  ),
  ContainerSpec(
    'sculpted',
    'Sculpted sport bottle',
    (s) => bottle(
      s,
      h0: 0.24,
      r0: 0.036,
      bodyTop: 0.7,
      neckStart: 0.88,
      neckR: 0.46,
      lipR: 0.5,
      waist: 0.16,
      round: 0.6,
    ),
    material: 'plastic',
    cap: 'dome',
  ),
  ContainerSpec(
    'pet',
    'PET soda (petal base)',
    (s) => bottle(
      s,
      h0: 0.25,
      r0: 0.036,
      bodyTop: 0.55,
      neckStart: 0.82,
      neckR: 0.36,
      lipR: 0.4,
      lipH: 0.05,
      collar: 0.22,
      petals: true,
    ),
    section: const Section(sides: 20),
    material: 'plastic',
  ),
  ContainerSpec(
    'faceted',
    'Faceted PET',
    (s) => bottle(
      s,
      h0: 0.22,
      r0: 0.036,
      bodyTop: 0.6,
      neckStart: 0.84,
      neckR: 0.38,
      lipR: 0.42,
      lipH: 0.05,
      collar: 0.2,
      round: 0.2,
    ),
    section: const Section(sides: 6),
    material: 'plastic',
  ),
  ContainerSpec(
    'barrel',
    'Small barrel bottle',
    _barrel,
    material: 'opaque',
    cap: 'foil',
    sliders: const ['height', 'width', 'size', 'neckWidth', 'shoulder'],
  ),
  ContainerSpec(
    'milk',
    'Glass milk bottle',
    (s) => bottle(
      s,
      h0: 0.19,
      r0: 0.036,
      base: 0.9,
      bodyTop: 0.55,
      neckStart: 0.86,
      neckR: 0.62,
      lipR: 0.68,
      lipH: 0.06,
      round: 0.6,
    ),
    cap: 'paper',
  ),
  ContainerSpec(
    'bottlecan',
    'Aluminium bottle-can',
    (s) => bottle(
      s,
      h0: 0.18,
      r0: 0.033,
      bodyTop: 0.55,
      neckStart: 0.86,
      neckR: 0.38,
      lipR: 0.42,
      lipH: 0.1,
      round: 0.3,
    ),
    material: 'metal',
  ),
  ContainerSpec(
    'can16',
    'Tall can (16 oz)',
    (s) => _can(s, 0.168),
    mouth: Mouth.lid,
    material: 'metal',
    cap: 'tab',
    caps: _canCaps,
    sliders: const ['height', 'width', 'size', 'shoulder'],
  ),
  ContainerSpec(
    'can12',
    'Can (12 oz)',
    (s) => _can(s, 0.122),
    mouth: Mouth.lid,
    material: 'metal',
    cap: 'tab',
    caps: _canCaps,
    sliders: const ['height', 'width', 'size', 'shoulder'],
  ),
  ContainerSpec(
    'ramune',
    'Marble soda (pinched neck)',
    _ramune,
    cap: 'ramune',
    // (A straw would hit the marble.)
    caps: const ['ramune', 'screw', 'crown', 'cork', 'foil', 'none'],
    sliders: const ['height', 'width', 'size', 'neckLen', 'neckWidth'],
    note: 'A marble rattles in its neck',
  ),
  ContainerSpec(
    'bulbs',
    'Stacked-bulb bottle',
    _bulbs,
    sliders: const ['height', 'width', 'size', 'neckWidth'],
  ),
  ContainerSpec(
    'sake',
    'Sake bottle',
    (s) => bottle(
      s,
      h0: 0.2,
      r0: 0.036,
      base: 0.9,
      bodyTop: 0.3,
      neckStart: 0.86,
      neckR: 0.3,
      lipR: 0.42,
      lipH: 0.03,
      round: 0.0,
    ),
    cap: 'screw',
  ),
  ContainerSpec(
    'jug',
    'Stoneware jug',
    _jug,
    material: 'ceramic',
    cap: 'cork',
    sliders: const ['height', 'width', 'size', 'neckLen', 'neckWidth'],
  ),
  ContainerSpec(
    'fish',
    'Fish bottle',
    _fish,
    section: const Section(sz: 0.72),
    material: 'plastic',
    cap: 'screw',
    lying: true,
    fin: true,
    sliders: const ['height', 'width', 'size', 'neckWidth', 'shoulder'],
    note: 'A novelty bottle, lying down',
  ),
  ContainerSpec(
    'tube',
    'Squeeze tube',
    (s) => bottle(
      s,
      h0: 0.17,
      r0: 0.02,
      base: 0.7,
      bevel: 0.06,
      bodyTop: 0.66,
      neckStart: 0.86,
      neckR: 0.42,
      lipR: 0.46,
      round: 0.4,
    ),
    material: 'opaque',
    cap: 'screw',
  ),
  ContainerSpec(
    'juicebox',
    'Juice box',
    _juiceBox,
    section: const Section(sz: 0.6, power: 9),
    material: 'paper',
    cap: 'straw',
    caps: _boxCaps,
    sliders: const ['height', 'width', 'size'],
  ),
  ContainerSpec(
    'pouch',
    'Drink pouch',
    _pouch,
    section: const Section(sz: 0.2, power: 3),
    material: 'opaque',
    cap: 'straw',
    caps: _boxCaps,
    sliders: const ['height', 'width', 'size', 'shoulder'],
  ),
  ContainerSpec(
    'ivbag',
    'Blood bag (IV)',
    _ivBag,
    section: const Section(sz: 0.13, power: 5),
    material: 'plastic',
    cap: 'spout',
    caps: _boxCaps,
    hangs: true,
    sliders: const ['height', 'width', 'size'],
    note: 'Hangs with its tube spout under',
  ),
  ContainerSpec(
    'twolitre',
    '2-litre bottle',
    (s) => bottle(
      s,
      h0: 0.31,
      r0: 0.053,
      bodyTop: 0.6,
      neckStart: 0.86,
      neckR: 0.26,
      lipR: 0.29,
      lipH: 0.04,
      collar: 0.25,
      petals: true,
    ),
    section: const Section(sides: 20),
    material: 'plastic',
  ),
  ContainerSpec(
    'gallon',
    'Gallon jug (handle)',
    _gallon,
    section: const Section(power: 4),
    material: 'opaque',
    handle: true,
  ),
];

ContainerSpec containerOf(String id) => containerSpecs.firstWhere(
  (c) => c.id == id,
  orElse: () => containerSpecs.first,
);
