part of 'weapons.dart';

// Swords, in parts: the grip along z through the origin (the middle of
// the fist), its back end (where the pommel goes) at -back; the guard at
// [_guardZ]; the blade to +z from its base, where its guard puts it, its
// edges up (+y) and down (-y). A single edge cuts downwards, on the
// knuckles' side; a knuckle bow runs down there too.

const _guardZ = 0.066;

/// Where a sword's guard sits along it (its z; the grip's middle is 0):
/// where the fit checks look at the guard's junction.
const swordGuardZ = _guardZ;

Vector3 _yz(double y, double z, [double x = 0]) => Vector3(x, y, z);

/// The grip: six sides, from [back] behind the fist to the guard; [r]
/// its radius. [bands]: rings of [bandSlot] along it (a wrapped grip).
/// (Fine-tuned: its sides are shaded round like a rod's, where they were
/// one flat tone, and the bands are thin bevelled rings, where they were
/// square-edged and nearly half the space between them.)
void _grip(
  _Builder b,
  double back, {
  double r = 0.0165,
  int bands = 0,
  int bandSlot = _metal,
  double front = _guardZ,
}) {
  // The grip runs between the bands, never under them: a band and the
  // grip beneath it would fight in the sort (no depth buffer) and the
  // pattern would change as the sword moves. Its two ends are closed
  // (a small pommel or guard leaves no hole).
  final step = (front + back) / (bands + 1);
  final bw = math.min(step * 0.44, 0.013);
  final cuts = <(double, double)>[
    for (var k = 1; k <= bands; k++)
      (-back + step * k - bw / 2, -back + step * k + bw / 2),
  ];
  var from = -back;
  for (final (lo, hi) in [...cuts, (front, front)]) {
    _lathe(
      b,
      [(from, r), (lo, r)],
      _wrap,
      capLo: from == -back,
      capHi: lo == front,
    );
    from = hi;
  }
  for (final (lo, hi) in cuts) {
    b.tagged(
      WeaponSlot.grip,
      role: 'band',
      // (Set out along its faces in the sort: it stands on the grip. Its
      // ends bevel down to the grip's own ring: the surface is one.)
      lift: (null, 0.012),
      () => _lathe(
        b,
        [
          (lo, r),
          (lo + bw * 0.3, r * 1.12),
          (hi - bw * 0.3, r * 1.12),
          (hi, r),
        ],
        bandSlot,
        tone: 0.35,
        capLo: false,
        capHi: false,
      ),
    );
  }
}

/// A blade between its [tops] and [bottoms] (y, z) edge points, station
/// by station; the last may meet in a point. [spine]: a single edge, the
/// top a flat back. [th]: half its thickness. [cores]: each station's
/// bevel instead of [core]. [ends]: whether its ends, where they are cut
/// square, are closed (first, last; open: they stand on something).
/// [root]: moves each corner of the first station (a branch's foot set
/// on the surface it grows out of).
void _bladeEdges(
  _Builder b,
  List<(double, double)> tops,
  List<(double, double)> bottoms, {
  Vector3 Function(Vector3 p)? root,
  double th = 0.0095,
  bool spine = false,
  double core = 0.29,
  List<double>? cores,
  (bool, bool) ends = (true, true),
  int edge = _main,
  int middle = _second,
}) {
  List<Vector3> section(int j) {
    final (ty, tz) = tops[j];
    final (by, bz) = bottoms[j];
    final w = math.sqrt((ty - by) * (ty - by) + (tz - bz) * (tz - bz));
    final t = math.min(th, w * 0.4);
    (double, double) at(double f) => (ty + (by - ty) * f, tz + (bz - tz) * f);
    final k = cores?[j] ?? core;
    final (ay, az) = at(spine ? 0 : k);
    final (cy, cz) = at(1 - k);
    final s = [
      _yz(ty, tz),
      _yz(ay, az, t),
      _yz(cy, cz, t),
      _yz(by, bz),
      _yz(cy, cz, -t),
      _yz(ay, az, -t),
    ];
    return j == 0 && root != null ? [for (final p in s) root(p)] : s;
  }

  final n = tops.length;
  for (var j = 0; j + 1 < n; j++) {
    final a0 = section(j), c0 = section(j + 1);
    // (The root's stretch is cut short where it meets the guard, and in
    // short lengths up past where a guard's langets reach, so each sorts
    // against the guard and the langets on its flats by its own place,
    // not by the middle of a long stretch of blade.)
    final along = (c0[0] + c0[3] - a0[0] - a0[3]).length / 2;
    final cuts = [
      0.0,
      if (j == 0)
        for (final d in const [0.03, 0.08, 0.13, 0.19])
          if (d < along - 0.03) d / along,
      1.0,
    ];
    List<Vector3> at(double f) => f == 0
        ? a0
        : f == 1
        ? c0
        : [for (var k = 0; k < 6; k++) a0[k] + (c0[k] - a0[k]) * f];
    for (final (a, c) in [
      for (var i = 0; i + 1 < cuts.length; i++) (at(cuts[i]), at(cuts[i + 1])),
    ]) {
      final inside = Vector3.zero();
      for (final p in [...a, ...c]) {
        inside.add(p);
      }
      inside
        ..scale(1 / 12)
        ..x = 0;
      b.piece('segment', () {
        for (var k = 0; k < 6; k++) {
          final m = (k + 1) % 6;
          final isCore = k == 1 || k == 4;
          final top = k == 0 || k == 5;
          b.face(
            [a[k], a[m], c[m], c[k]],
            isCore ? middle : (spine && top ? _metal : edge),
            inside: inside,
            tone: isCore ? 0.25 + 0.5 * j / n : (top ? 0.2 : 0.62),
          );
        }
      });
    }
  }
  // The ends, where they are cut square.
  for (final j in [if (ends.$1) 0, if (ends.$2) n - 1]) {
    final s = section(j);
    if ((s[0] - s[3]).length2 < 1e-8) continue;
    final inside = Vector3(
      0,
      (s[0].y + s[3].y) / 2,
      s[0].z + (j == 0 ? 1 : -1),
    );
    b.face(s, edge, inside: inside, tone: 0.5);
  }
}

/// A blade along a centre line of stations (y, z, half width above,
/// half width below): the edges stand off the line square to it.
/// [square]: the first station square to z instead (a base standing on
/// a guard: slanted, one end of it would sink into the guard).
void _bladeLine(
  _Builder b,
  List<(double, double, double, double)> line, {
  bool square = false,
  Vector3 Function(Vector3 p)? root,
  double th = 0.0095,
  bool spine = false,
  double core = 0.29,
  List<double>? cores,
  (bool, bool) ends = (true, true),
  int edge = _main,
  int middle = _second,
}) {
  final tops = <(double, double)>[], bottoms = <(double, double)>[];
  for (var j = 0; j < line.length; j++) {
    final (y0, z0, _, _) = line[math.max(0, j - 1)];
    final (y1, z1, _, _) = line[math.min(line.length - 1, j + 1)];
    var ty = j == 0 && square ? 0.0 : y1 - y0, tz = z1 - z0;
    final l = math.sqrt(ty * ty + tz * tz);
    ty /= l;
    tz /= l;
    // (Up is the line's left: +y for a blade along +z.)
    final ny = tz, nz = -ty;
    final (y, z, up, down) = line[j];
    tops.add((y + ny * up, z + nz * up));
    bottoms.add((y - ny * down, z - nz * down));
  }
  _bladeEdges(
    b,
    tops,
    bottoms,
    root: root,
    th: th,
    spine: spine,
    core: core,
    cores: cores,
    ends: ends,
    edge: edge,
    middle: middle,
  );
}

/// A jewel set on a flat face: a low faceted dome, its base on the face
/// at [c] (none of it inside: a jewel through a guard or a plate fights
/// it in the sort and is half lost or pokes through as the sword turns),
/// rising to [c] + [out], [u] and [v] its half widths across the face
/// (kept well inside the face's outline). Nothing of it overhangs its
/// base, so it reads as set on the face from every side, and it is low:
/// on the far side it barely shows past the face's edge. It sorts out
/// along [out] from the face it is set on: in front of it from that
/// side, behind it (hidden) from the other.
void _seatedGem(
  _Builder b,
  Vector3 c,
  Vector3 out,
  Vector3 u,
  Vector3 v, {
  int slot = _gem,
}) => b.tagged(
  b.slot,
  role: b.role,
  lift: (out.normalized(), 0.03),
  seatedOn: out,
  () => b.piece('jewel', () {
    const n = 8;
    List<Vector3> ring(double up, double k) => [
      for (var i = 0; i < n; i++)
        c +
            out * up +
            u * (k * math.cos(i * 2 * math.pi / n)) +
            v * (k * math.sin(i * 2 * math.pi / n)),
    ];
    final base = ring(0, 1), mid = ring(0.6, 0.66);
    final tip = c + out;
    final inside = c + out * 0.3;
    for (var i = 0; i < n; i++) {
      final m = (i + 1) % n;
      b.face(
        [base[i], base[m], mid[m], mid[i]],
        slot,
        inside: inside,
        tone: i.isEven ? 0.5 : 0.8,
      );
      b.face(
        [mid[i], mid[m], tip],
        slot,
        inside: inside,
        tone: i.isEven ? 0.1 : 0.35,
      );
    }
  }),
);

/// A straight cross guard along y from [lo] to [hi], [w] deep in z,
/// with balls of radius [knob] on its ends (none: 0).
void _crossGuard(
  _Builder b, {
  required double lo,
  required double hi,
  double w = 0.022,
  double t = 0.017,
  double knob = 0.0,
  double z = _guardZ + 0.004,
}) {
  // (The bar stops where a ball's point touches it, the ball not sunk
  // into its end.)
  final bar0 = lo + knob * 0.4, bar1 = hi - knob * 0.4;
  b.prism(
    [
      (bar0, z - w / 2),
      (bar1, z - w / 2),
      (bar1, z + w / 2),
      (bar0, z + w / 2),
    ],
    -t,
    t,
    (y, zz, x) => Vector3(x, y, zz),
    _metal,
    tone: 0.35,
    // (In short lengths along the bar: see [_Builder.faceSlabs].)
    split: Vector3(0, 0.03, 0),
  );
  if (knob > 0) {
    // (Each sorts out along the bar, past its end: not along its own
    // faces, some of which face into the bar.)
    for (final (y, dir) in [(hi + knob * 0.6, 1.0), (lo - knob * 0.6, -1.0)]) {
      b.tagged(
        WeaponSlot.guard,
        lift: (Vector3(0, dir, 0), 0.02),
        ownLift: false,
        () => b.ball(_yz(y, z), knob, _metal),
      );
    }
  }
}

/// A pommel that hooks down (to the knuckles' side) like a bird's head.
void _hookPommel(_Builder b, double back, {double drop = 0.035}) {
  // (The bar stops short of the stone, whose point touches its end: no
  // bar through the stone.)
  final p3 = _yz(-drop * 0.8, -back - 0.035);
  final p4 = _yz(-drop * 1.2, -back - 0.02);
  final stop = p4 - (p4 - p3).normalized() * 0.0155;
  b.bar(
    [_yz(0, -back + 0.01), _yz(-drop * 0.25, -back - 0.025), p3, stop],
    0.016,
    _metal,
    sides: 6,
  );
  b.ball(p4, 0.015, _gem);
}

// ---- the parts' kinds

class _GripDef {
  const _GripDef(this.bandSlot, {this.build});

  /// The bands' colour (null: a grip without bands).
  final int? bandSlot;

  /// Builds it from -back to front with radius r (null: [_grip]).
  final void Function(_Builder b, double back, double r, double front, _Opts o)?
  build;
}

class _PommelDef {
  const _PommelDef(this.build);
  final void Function(_Builder b, double back, _Opts o) build;

  /// The slot its material changes.
  int get slot => _metal;
}

class _GuardDef {
  const _GuardDef(this.build, this.bladeAt, {this.slot = _metal});

  /// Builds it (a knuckle bow reaches the grip's end, [back]).
  final void Function(_Builder b, double back, _Opts o) build;

  /// Where the blade's base sits, past [_guardZ].
  final double bladeAt;
  final int slot;
}

class _BladeDef {
  const _BladeDef(this.build, {required this.length, this.mid = _straight});

  /// Builds it from its base at z0; gives its painter (null: none).
  final _Paint? Function(_Builder b, double z0, _Opts o) build;

  /// How long it is from its base, as made.
  final double length;

  /// Its middle line's height at a distance along it (a curved blade's
  /// curve): its width grows and shrinks round that.
  final double Function(double along) mid;
}

double _straight(double along) => 0;

// ---- options

const _material = WeaponOption.material('material', 'Material');
const _size = WeaponOption('size', 'Size', min: 0.6, max: 1.6, value: 1);
const _guardWidth = WeaponOption(
  'width',
  'Width',
  min: 0.75,
  max: 1.8,
  value: 1,
  steps: 21,
);
const _bladeLength = WeaponOption(
  'length',
  'Length',
  min: 0.6,
  max: 1.5,
  value: 1,
  steps: 18,
);
const _bladeWidth = WeaponOption(
  'width',
  'Width',
  min: 0.6,
  max: 1.6,
  value: 1,
);
const _bladeCurve = WeaponOption('curve', 'Curve', min: -1, max: 1, value: 0);
const _bladeOptions = [_bladeLength, _bladeWidth, _bladeCurve, _material];

/// The tooth shapes (a paddle's).
const _toothShapes = ['Shard', 'Block', 'Triangle', 'Round', 'Saw'];
const _carvingNames = ['Sun', 'Panels', 'Plain'];

/// The teeth's last material choice: jewel and black, turn about (the
/// first paddle's). (Its index: after the 14 materials.)
const _toothAlternate = 14;

List<WeaponOption> _paddleOptions({
  required double teeth,
  required double shape,
  required double material,
  required double carving,
}) => [
  ..._bladeOptions,
  WeaponOption(
    'teeth',
    'Teeth',
    min: 0,
    max: 10,
    value: teeth,
    unit: WeaponUnit.count,
    steps: 10,
  ),
  WeaponOption.choice('toothShape', 'Tooth shape', _toothShapes, value: shape),
  WeaponOption.material(
    'toothMaterial',
    'Tooth material',
    value: material,
    extra: const ['Jewel and black'],
  ),
  const WeaponOption(
    'toothSize',
    'Tooth size',
    min: 0.5,
    max: 1.6,
    value: 1,
    steps: 22,
  ),
  WeaponOption.choice('carving', 'Carving', _carvingNames, value: carving),
];

/// The giant spoon's bowl shapes.
const _bowlShapes = ['Oval', 'Round', 'Leaf'];

final _forkOptions = [
  ..._bladeOptions,
  const WeaponOption(
    'tines',
    'Tines',
    min: 1,
    max: 5,
    value: 4,
    unit: WeaponUnit.count,
    steps: 4,
  ),
];

final _spoonOptions = [
  ..._bladeOptions,
  const WeaponOption(
    'depth',
    'Bowl depth',
    min: 0.3,
    max: 2,
    value: 1,
    steps: 17,
  ),
  const WeaponOption.choice('bowl', 'Bowl', _bowlShapes),
];

/// A flag's options: its pole and cloth (the blade's length and width),
/// how many checks down the pole, and how far the cloth flies: hanging
/// limp down the pole, or flying out flat.
const _flagOptions = [
  // (Its pole is long as made: it grows less than a blade does.)
  WeaponOption('length', 'Length', min: 0.6, max: 1.2, value: 1, steps: 12),
  _bladeWidth,
  _material,
  WeaponOption(
    'checks',
    'Checks',
    min: 3,
    max: 8,
    value: 6,
    unit: WeaponUnit.count,
    steps: 5,
  ),
  WeaponOption('fly', 'Fly', min: 0, max: 1, value: 0.45),
];

// ---- the lists

final _blades = <WeaponPart>[
  WeaponPart(
    'leaf',
    'Leaf blade',
    WeaponSlot.blade,
    _BladeDef(_leafBlade, length: 0.52),
    options: _bladeOptions,
  ),
  WeaponPart(
    'long',
    'Long blade',
    WeaponSlot.blade,
    _BladeDef(_longBlade, length: 0.98),
    options: _bladeOptions,
  ),
  WeaponPart(
    'twinFang',
    'Twin fang',
    WeaponSlot.blade,
    _BladeDef(_twinFangBlade, length: 0.7, mid: _twinFangMid),
    options: _bladeOptions,
  ),
  WeaponPart(
    'cleaver',
    'Cleaver',
    WeaponSlot.blade,
    _BladeDef(_cleaverBlade, length: 0.53, mid: _cleaverMid),
    options: _bladeOptions,
  ),
  WeaponPart(
    'katana',
    'Katana',
    WeaponSlot.blade,
    _BladeDef(_katanaBlade, length: 0.68, mid: _katanaMid),
    options: _bladeOptions,
  ),
  WeaponPart(
    'kopis',
    'Kopis',
    WeaponSlot.blade,
    _BladeDef(_kopisBlade, length: 0.46, mid: _kopisMid),
    options: _bladeOptions,
  ),
  WeaponPart(
    'kampilan',
    'Kampilan',
    WeaponSlot.blade,
    _BladeDef(_kampilanBlade, length: 0.82),
    options: _bladeOptions,
  ),
  WeaponPart(
    'kampilanFirst',
    'Kampilan (first)',
    WeaponSlot.blade,
    _BladeDef(_kampilanFirstBlade, length: 0.82),
    options: _bladeOptions,
  ),
  WeaponPart(
    'backsword',
    'Backsword',
    WeaponSlot.blade,
    _BladeDef(_backswordBlade, length: 0.86, mid: _backswordMid),
    options: _bladeOptions,
  ),
  WeaponPart(
    'hook',
    'Hook blade',
    WeaponSlot.blade,
    _BladeDef(_hookBlade, length: 0.4),
    options: [
      ..._bladeOptions,
      WeaponOption(
        'spikes',
        'Back spikes',
        min: 0,
        max: 4,
        value: 2,
        unit: WeaponUnit.count,
        steps: 4,
      ),
      WeaponOption(
        'spikeSize',
        'Spike size',
        min: 0.5,
        max: 1.8,
        value: 1,
        steps: 26,
      ),
    ],
  ),
  WeaponPart(
    'crescent',
    'Crescent',
    WeaponSlot.blade,
    _BladeDef(_crescentBlade, length: 0.6, mid: _crescentMid),
    options: _bladeOptions,
  ),
  WeaponPart(
    'crescentFirst',
    'Crescent (first)',
    WeaponSlot.blade,
    _BladeDef(_crescentFirstBlade, length: 0.6, mid: _crescentMid),
    options: _bladeOptions,
  ),
  WeaponPart(
    'paddle',
    'Glass paddle',
    WeaponSlot.blade,
    _BladeDef(_paddleBlade, length: 0.58),
    options: _paddleSun,
  ),
  WeaponPart(
    'paddleFirst',
    'Glass paddle (first)',
    WeaponSlot.blade,
    _BladeDef(_paddleFirstBlade, length: 0.58),
    options: _paddlePanels,
  ),
  WeaponPart(
    'sevenBranch',
    'Seven branch',
    WeaponSlot.blade,
    _BladeDef(_sevenBranchBlade, length: 0.65),
    options: [
      ..._bladeOptions,
      WeaponOption(
        'branches',
        'Branches',
        min: 0,
        max: 8,
        value: 6,
        unit: WeaponUnit.count,
        steps: 8,
      ),
    ],
  ),
  WeaponPart(
    'fork',
    'Giant fork',
    WeaponSlot.blade,
    const _BladeDef(_forkBlade, length: 0.66),
    options: _forkOptions,
  ),
  WeaponPart(
    'spoon',
    'Giant spoon',
    WeaponSlot.blade,
    const _BladeDef(_spoonBlade, length: 0.66),
    options: _spoonOptions,
  ),
  WeaponPart(
    'flag',
    'Chequered flag',
    WeaponSlot.blade,
    _BladeDef(_flagBlade, length: _flagPole),
    options: _flagOptions,
  ),
];

final _paddleSun = _paddleOptions(teeth: 5, shape: 0, material: 0, carving: 0);
final _paddlePanels = _paddleOptions(
  teeth: 8,
  shape: 1,
  material: _toothAlternate.toDouble(),
  carving: 1,
);

final _guards = <WeaponPart>[
  WeaponPart(
    'wings',
    'Swept wings',
    WeaponSlot.guard,
    _GuardDef(_wingsGuard, 0.03),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'cross',
    'Knobbed cross',
    WeaponSlot.guard,
    _GuardDef(_crossKnobGuard, 0.02),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'knuckleBow',
    'Knuckle bow',
    WeaponSlot.guard,
    _GuardDef(_knuckleBowGuard, 0.012),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'tsuba',
    'Round guard',
    WeaponSlot.guard,
    _GuardDef(_tsubaGuard, 0.03),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'stub',
    'Stub cross',
    WeaponSlot.guard,
    _GuardDef(_stubGuard, 0.016),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'flared',
    'Flared plates',
    WeaponSlot.guard,
    _GuardDef(_flaredGuard, 0.016),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'basket',
    'Basket',
    WeaponSlot.guard,
    _GuardDef(_basketGuard, 0.008),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'basketFirst',
    'Basket (first)',
    WeaponSlot.guard,
    _GuardDef(_basketFirstGuard, 0.008),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'collar',
    'Collar',
    WeaponSlot.guard,
    _GuardDef(_collarGuard, 0.016),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'flaredGem',
    'Jewelled cross',
    WeaponSlot.guard,
    _GuardDef(_flaredGemGuard, 0.018),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'paddleCollar',
    'Flared collar',
    WeaponSlot.guard,
    _GuardDef(_paddleCollarGuard, 0.03, slot: _wrap),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'ringCollar',
    'Ring collar',
    WeaponSlot.guard,
    _GuardDef(_ringCollarGuard, 0.02),
    options: [_guardWidth, _material],
  ),
  ..._hiltGuards,
];

const _gripLength = WeaponOption(
  'length',
  'Length',
  min: 0.05,
  max: 0.22,
  value: 0.085,
  unit: WeaponUnit.cm,
  steps: 17,
);
const _gripThick = WeaponOption(
  'thick',
  'Thickness',
  min: 0.013,
  max: 0.022,
  value: 0.0165,
  unit: WeaponUnit.cm,
  steps: 18,
);
WeaponOption _bands(double n) => WeaponOption(
  'bands',
  'Bands',
  min: 0,
  max: 8,
  value: n,
  unit: WeaponUnit.count,
  steps: 8,
);

final _grips = <WeaponPart>[
  const WeaponPart(
    'plain',
    'Plain',
    WeaponSlot.grip,
    _GripDef(null),
    options: [_gripLength, _gripThick, _material],
  ),
  WeaponPart(
    'banded',
    'Metal bands',
    WeaponSlot.grip,
    const _GripDef(_metal),
    options: [_gripLength, _gripThick, _bands(2), _material],
  ),
  WeaponPart(
    'wrapped',
    'Jewel bands',
    WeaponSlot.grip,
    const _GripDef(_gem),
    options: [_gripLength, _gripThick, _bands(6), _material],
  ),
  WeaponPart(
    'dark',
    'Dark bands',
    WeaponSlot.grip,
    const _GripDef(_dark),
    options: [_gripLength, _gripThick, _bands(3), _material],
  ),
  ..._hiltGrips,
];

final _pommels = <WeaponPart>[
  WeaponPart(
    'stone',
    'Cut stone',
    WeaponSlot.pommel,
    _PommelDef(_stonePommel),
    options: [_size, _material],
  ),
  WeaponPart(
    'hook',
    "Bird's head",
    WeaponSlot.pommel,
    _PommelDef(_hookPommelPart),
    options: [
      WeaponOption(
        'drop',
        'Hook',
        min: 0.02,
        max: 0.07,
        value: 0.035,
        unit: WeaponUnit.cm,
        steps: 10,
      ),
      _size,
      _material,
    ],
  ),
  WeaponPart(
    'ball',
    'Ball',
    WeaponSlot.pommel,
    _PommelDef(_ballPommel),
    options: [_size, _material],
  ),
  WeaponPart(
    'cap',
    'End cap',
    WeaponSlot.pommel,
    _PommelDef(_capPommel),
    options: [_size, _material],
  ),
  WeaponPart(
    'jaw',
    'Open jaw',
    WeaponSlot.pommel,
    _PommelDef(_jawPommel),
    options: [_size, _material],
  ),
  WeaponPart(
    'spike',
    'Disc and spike',
    WeaponSlot.pommel,
    _PommelDef(_spikePommel),
    options: [_size, _material],
  ),
  WeaponPart(
    'beads',
    'Beaded knobs',
    WeaponSlot.pommel,
    _PommelDef(_beadsPommel),
    options: [_size, _material],
  ),
  WeaponPart(
    'disc',
    'Disc',
    WeaponSlot.pommel,
    _PommelDef(_discPommel),
    options: [_size, _material],
  ),
  WeaponPart(
    'ring',
    'Ring',
    WeaponSlot.pommel,
    _PommelDef(_ringPommel),
    options: [_size, _material],
  ),
  ..._hiltPommels,
];

/// [z] of a hilt drawn for a grip [ref] long, for one [back] long (a
/// knuckle bow stretches with the grip).
double _zFor(double z, double back, double ref) =>
    _guardZ + (z - _guardZ) * (_guardZ + back) / (_guardZ + ref);

/// Builds [part] with every point's y times [k] (a guard's width).
void _wide(_Builder b, double k, void Function() part) =>
    b.with_(part, warp: (p) => Vector3(p.x, p.y * k, p.z));

// ---- grips are [_grip]; pommels

void _stonePommel(_Builder b, double back, _Opts o) {
  Vector3 xy(double x, double y, double z) => Vector3(x, y, z);
  b.prism(
    [
      for (var k = 0; k < 6; k++)
        (0.021 * math.cos(k * math.pi / 3), 0.024 * math.sin(k * math.pi / 3)),
    ],
    -back - 0.012,
    -back + 0.006,
    xy,
    _metal,
    tone: 0.7,
  );
  b.jewel(
    Vector3(0, 0, -back - 0.036),
    Vector3(0, 0, 0.032),
    Vector3(0.024, 0, 0),
    Vector3(0, 0.032, 0),
    _metal,
  );
}

void _hookPommelPart(_Builder b, double back, _Opts o) =>
    _hookPommel(b, back, drop: o['drop']);

void _ballPommel(_Builder b, double back, _Opts o) =>
    b.ball(_yz(0, -back - 0.012), 0.02, _metal);

void _capPommel(_Builder b, double back, _Opts o) =>
    b.rod(_yz(0, -back - 0.012), _yz(0, -back + 0.004), 0.02, _metal, sides: 6);

/// A forked pommel like an open jaw, a tuft between its jaws.
void _jawPommel(_Builder b, double back, _Opts o) {
  b.bar(
    [_yz(0, -back + 0.01), _yz(0.012, -back - 0.03), _yz(0.055, -back - 0.09)],
    0.012,
    _metal,
    sides: 5,
  );
  b.bar(
    [
      _yz(0, -back + 0.01),
      _yz(-0.012, -back - 0.03),
      _yz(-0.04, -back - 0.085),
    ],
    0.012,
    _metal,
    sides: 5,
  );
  b.jewel(
    _yz(0.004, -back - 0.06),
    Vector3(0, 0.004, -0.03),
    Vector3(0.012, 0, 0),
    Vector3(0, 0.015, 0),
    _gem,
  );
}

void _spikePommel(_Builder b, double back, _Opts o) {
  // (A neck first, so the disc stands behind a basket's bow, whose end
  // reaches 19 mm past the grip: the pommel is drawn up to the grip by
  // its first points, the neck's.)
  // (Long enough, 36 mm, not to count as a small piece buried in the
  // grip and the disc.)
  b.rod(_yz(0, -back - 0.004), _yz(0, -back - 0.04), 0.01, _metal, sides: 6);
  back += 0.036;
  b.rod(_yz(0, -back - 0.004), _yz(0, -back - 0.022), 0.034, _metal, sides: 8);
  // (The stone is cut along the spike's axis, on the disc's back, the
  // spike standing on its far point: no spike through the stone.)
  b.jewel(
    _yz(0, -back - 0.034),
    Vector3(0, 0, -0.012),
    Vector3(0.012, 0, 0),
    Vector3(0, 0.012, 0),
    _gem,
  );
  b.rod(
    _yz(0, -back - 0.046),
    _yz(0, -back - 0.085),
    0.006,
    _metal,
    sides: 4,
    r2: 0.0,
  );
}

/// Two beaded knobs and a point (the hook blade's).
void _beadsPommel(_Builder b, double back, _Opts o) {
  for (final (z, r) in const [(-0.002, 0.03), (-0.048, 0.034)]) {
    final zz = -back + z;
    b.rod(_yz(0, zz + 0.018), _yz(0, zz), r * 0.7, _metal, sides: 8, r2: r);
    b.rod(_yz(0, zz), _yz(0, zz - 0.018), r, _metal, sides: 8, r2: r * 0.7);
  }
  b.rod(_yz(0, -back - 0.066), _yz(0, -back - 0.09), 0.008, _metal, r2: 0.0);
}

void _discPommel(_Builder b, double back, _Opts o) =>
    b.rod(_yz(0, -back), _yz(0, -back - 0.03), 0.028, _metal, sides: 8);

/// A ring standing in the blade's plane, a jewel in it.
void _ringPommel(_Builder b, double back, _Opts o) {
  final rc = -back - 0.03;
  const rr = 0.03;
  b.bar(
    [
      for (var k = 0; k <= 8; k++)
        _yz(
          rr * math.sin(k * math.pi / 4),
          rc - rr * math.cos(k * math.pi / 4),
        ),
    ],
    0.008,
    _metal,
    sides: 5,
  );
  b.ball(_yz(0, rc), 0.012, _gem);
}

// ---- guards

/// The first two's: swept wings and a jewel.
void _wingsGuard(_Builder b, double back, _Opts o) {
  final wing = 0.1 * o['width'];
  for (final s in [1.0, -1.0]) {
    b.prism(
      [
        (0, _guardZ - 0.004),
        (s * wing * 0.8, _guardZ + 0.008),
        (s * wing, _guardZ + 0.05),
        (s * wing * 0.55, _guardZ + 0.032),
        (0, _guardZ + 0.036),
      ],
      -0.017,
      0.017,
      (y, z, x) => Vector3(x, y, z),
      _metal,
      tone: s > 0 ? 0.3 : 0.6,
      // (In short lengths: a jewel is set on its flats.)
      split: Vector3(0, 0.02, 0),
    );
  }
  // A jewel on each flat (it was one through the guard, its middle
  // inside it).
  for (final x in [1.0, -1.0]) {
    _seatedGem(
      b,
      Vector3(x * 0.017, 0, _guardZ + 0.016),
      Vector3(x * 0.0075, 0, 0),
      Vector3(0, 0.014, 0),
      Vector3(0, 0, 0.0135),
    );
  }
}

/// A cross guard with knobbed ends, and langets: a short tongue of the
/// guard down the blade.
void _crossKnobGuard(_Builder b, double back, _Opts o) {
  final w = o['width'];
  _crossGuard(b, lo: -0.085 * w, hi: 0.085 * w, knob: 0.017, w: 0.026);
  // (From the bar's top: below it, it would run through the bar. One
  // plate on each flat of the blade, not one through it: the blade
  // would cut it in the sort.)
  for (final x in [1.0, -1.0]) {
    b.tagged(
      WeaponSlot.guard,
      role: 'langet',
      lift: (null, 0.015),
      () => b.prism(
        [
          (-0.0091, _guardZ + 0.017),
          (0.0091, _guardZ + 0.017),
          (0.0, _guardZ + 0.07),
        ],
        x * 0.008,
        x * 0.012,
        (y, z, xx) => Vector3(xx, y, z),
        _metal,
        tone: 0.25,
      ),
    );
  }
}

/// The cleaver's: a plate across the blade's root, a little hook of a
/// quillon curling up at the back and a D-shaped knuckle bow round the
/// fingers to the pommel.
void _knuckleBowGuard(_Builder b, double back, _Opts o) {
  _wide(b, o['width'], () {
    // (The plate reaches past a broad blade's edge on the hook's side,
    // the blade standing on it, not past its end; the hook moved out
    // with it.)
    final k = o['width'], edge = b.bladeEdge;
    final root = edge?.call(_guardZ + 0.012, 1);
    final end = math.max(0.03, root == null ? 0.0 : root / k + 0.004);
    b.prism(
      [
        (-0.08, _guardZ - 0.008),
        (end, _guardZ - 0.008),
        (end, _guardZ + 0.012),
        (-0.08, _guardZ + 0.012),
      ],
      -0.014,
      0.014,
      (y, z, x) => Vector3(x, y, z),
      _metal,
      tone: 0.35,
    );
    // The hook beside the blade: moved out past a wide blade's edge,
    // clear of it (it pressed into a very wide one).
    const hookR = 0.009;
    final hook = [
      _yz(end - 0.002, _guardZ + 0.002),
      _yz(0.05, _guardZ + 0.015),
      _yz(0.058, _guardZ + 0.045),
      _yz(0.045, _guardZ + 0.06),
    ];
    var shift = end - 0.03;
    for (var i = 1; i < hook.length; i++) {
      for (final t in const [0.0, 0.5]) {
        final p = hook[i] + (hook[i - 1] - hook[i]) * t;
        final e = edge?.call(p.z, 1);
        if (e == null) continue;
        shift = math.max(shift, (e + 0.003) / k + hookR - p.y);
      }
    }
    b.bar(
      [hook[0], for (final p in hook.skip(1)) p + Vector3(0, shift, 0)],
      hookR,
      _metal,
      // (It ends on the plate's end, not inside the plate.)
      seatFirst: (Vector3(0, end, 0), Vector3(0, 1, 0)),
    );
  });
  // The bow round the fingers is sized to the fist, not to the guard's
  // width (a wide guard drew it out into a loop round the wrist); from
  // the plate's end on the knuckles' side, in to the fist's depth.
  final from = -0.08 * o['width'];
  double z(double v) => _zFor(v, back, 0.085);
  b.bar(
    [
      // (Its top under the plate, ending on the plate's underside, not
      // inside the plate.)
      _yz(from + 0.0065, _guardZ + 0.002),
      _yz(-0.075, z(0.02)),
      _yz(-0.078, z(-0.03)),
      _yz(-0.05, -back - 0.01),
      // (Ending at the ball pommel's point, not inside the ball.)
      _yz(-0.0205, -back - 0.0119),
    ],
    0.009,
    _metal,
    seatFirst: (_yz(0, _guardZ - 0.008), Vector3(0, 0, -1)),
  );
}

/// A round guard (eight sided) and the collar above it.
void _tsubaGuard(_Builder b, double back, _Opts o) {
  final r = 0.048 * o['width'];
  b.prism(
    [
      for (var k = 0; k < 8; k++)
        (
          r * math.cos((k + 0.5) * math.pi / 4),
          r * math.sin((k + 0.5) * math.pi / 4),
        ),
    ],
    _guardZ - 0.006,
    _guardZ + 0.006,
    (x, y, z) => Vector3(x * 0.8, y, z),
    _metal,
    tone: 0.3,
  );
  b.rod(
    _yz(0, _guardZ + 0.006),
    _yz(0, _guardZ + 0.03),
    0.017,
    _metal,
    sides: 6,
  );
}

/// A stub of a cross guard (the kopis's), deep enough to meet the blade.
void _stubGuard(_Builder b, double back, _Opts o) {
  final w = o['width'];
  _crossGuard(b, lo: -0.038 * w, hi: 0.03 * w, w: 0.024, knob: 0.012);
}

/// Flared guard plates (the kampilan's).
void _flaredGuard(_Builder b, double back, _Opts o) => _wide(b, o['width'], () {
  for (final s in [1.0, -1.0]) {
    b.prism(
      [
        (0, _guardZ - 0.006),
        (s * 0.07, _guardZ - 0.024),
        (s * 0.085, _guardZ + 0.005),
        (s * 0.04, _guardZ + 0.016),
        (0, _guardZ + 0.016),
      ],
      -0.013,
      0.013,
      (y, z, x) => Vector3(x, y, z),
      _metal,
      tone: s > 0 ? 0.3 : 0.55,
    );
  }
});

/// A basket hilt: a broad plate round the blade's root, a knuckle bow
/// ([bowW] wide, [bowT] thick, out to [out]) round the fingers and, with
/// [bars], a bar each side inside it and a hoop round them; langets up
/// both flats of the blade.
void _basket(
  _Builder b,
  double back,
  _Opts o, {
  required double out,
  required double bowW,
  required double bowT,
  required bool bars,
}) => _wide(b, o['width'], () {
  double z(double v) => _zFor(v, back, 0.085);
  b.prism(
    [
      for (var k = 0; k < 8; k++)
        (
          0.06 * math.cos((k + 0.5) * math.pi / 4) - 0.015,
          0.032 * math.sin((k + 0.5) * math.pi / 4),
        ),
    ],
    _guardZ - 0.006,
    _guardZ + 0.008,
    (y, x, z) => Vector3(x, y, z),
    _metal,
    tone: 0.3,
  );
  final bow = [
    _yz(-0.07, _guardZ),
    _yz(-out, z(0.02)),
    _yz(-out + 0.002, z(-0.04)),
    _yz(bars ? -0.062 : -0.055, -back - 0.0),
    _yz(-0.015, -back - 0.01),
  ];
  // (The plate's thickness lies across the bow. Its lengths are
  // mitred where they bend, end on end, not through each other; its top
  // ends on the plate's underside, not inside the plate.)
  Vector3 outOf(int k) {
    final dir = (bow[k + 1] - bow[k])..normalize();
    return Vector3(0, dir.z, -dir.y);
  }

  Vector3 mitre(int j) {
    if (j == 0) return outOf(0);
    if (j == bow.length - 1) return outOf(j - 1);
    final m = (outOf(j - 1) + outOf(j))..normalize();
    return m / m.dot(outOf(j));
  }

  for (var k = 0; k + 1 < bow.length; k++) {
    final a = bow[k], c = bow[k + 1];
    final dir = (c - a)..normalize();
    final oa = mitre(k), oc = mitre(k + 1);
    b.prism(
      [(-bowW, 0), (bowW, 0), (bowW, 1), (-bowW, 1)],
      -bowT,
      bowT,
      (x, t, d) {
        final p = t < 0.5 ? a + oa * d : c + oc * d;
        if (k == 0 && t < 0.5) {
          p.add(dir * ((_guardZ - 0.006 - p.z) / dir.z));
        }
        return p + Vector3(x, 0, 0);
      },
      _metal,
      tone: 0.25 + 0.1 * k,
      // (Its ends where it bends are inside the next length.)
      open: {if (k > 0) 0, if (k + 2 < bow.length) 2},
    );
  }
  if (bars) {
    // (The bars and the hoop end on the plates they meet, the plate
    // round the blade's root and the bow's inside, not sunk into them:
    // no depth buffer, so a bar's end inside a plate sorts through it.)
    (Vector3, Vector3) bowInside(int k) {
      final a = bow[k], c = bow[k + 1];
      final dir = (c - a)..normalize();
      final out = Vector3(0, dir.z, -dir.y);
      return (a - out * bowT, -out);
    }

    final under = (Vector3(0, 0, _guardZ - 0.006), Vector3(0, 0, -1));
    for (final s in [1.0, -1.0]) {
      b.bar(
        [
          _yz(-0.03, _guardZ - 0.006, s * 0.018),
          _yz(-0.066, z(0.016), s * 0.046),
          _yz(-0.066, z(-0.042), s * 0.046),
          _yz(-0.03, -back, s * 0.017),
        ],
        0.01,
        _metal,
        tone: 0.5,
        seatFirst: under,
        seatLast: bowInside(3),
      );
      b.rod(
        _yz(-0.02, z(-0.012), s * 0.05),
        _yz(-0.096, z(-0.012), s * 0.019),
        0.009,
        _metal,
        tone: 0.35,
        seatB: bowInside(1),
      );
    }
  }
  const z0 = _guardZ + 0.008;
  for (final x in [1.0, -1.0]) {
    b.tagged(
      WeaponSlot.guard,
      role: 'langet',
      lift: (null, 0.015),
      () => b.prism(
        [(-0.006, z0), (0.012, z0), (0.012, z0 + 0.13), (0.003, z0 + 0.16)],
        x * 0.008,
        x * 0.0125,
        (y, z, xx) => Vector3(xx, y, z),
        _metal,
        tone: 0.2,
      ),
    );
  }
});

void _basketGuard(_Builder b, double back, _Opts o) =>
    _basket(b, back, o, out: 0.098, bowW: 0.03, bowT: 0.009, bars: true);

/// The basket as it was first drawn: a narrower bow, no bars.
void _basketFirstGuard(_Builder b, double back, _Opts o) =>
    _basket(b, back, o, out: 0.082, bowW: 0.022, bowT: 0.005, bars: false);

/// A plain collar (the hook blade's).
void _collarGuard(_Builder b, double back, _Opts o) => b.rod(
  _yz(0, _guardZ - 0.004),
  _yz(0, _guardZ + 0.018),
  0.024 * o['width'],
  _metal,
  sides: 6,
);

/// A cross guard with flared ends and a jewel (the crescent sabre's).
void _flaredGemGuard(_Builder b, double back, _Opts o) {
  _wide(b, o['width'], () {
    for (final s in [1.0, -1.0]) {
      b.prism(
        [
          (0, _guardZ - 0.01),
          (s * 0.07, _guardZ - 0.01),
          (s * 0.09, _guardZ + 0.004),
          (s * 0.07, _guardZ + 0.018),
          (0, _guardZ + 0.018),
        ],
        -0.014,
        0.014,
        (y, z, x) => Vector3(x, y, z),
        _metal,
        tone: s > 0 ? 0.3 : 0.55,
        split: Vector3(0, 0.02, 0),
      );
    }
  });
  // A jewel on each flat (it was a ball through the guard).
  for (final x in [1.0, -1.0]) {
    _seatedGem(
      b,
      Vector3(x * 0.014, 0, _guardZ + 0.004),
      Vector3(x * 0.0065, 0, 0),
      Vector3(0, 0.013, 0),
      Vector3(0, 0, 0.0105),
    );
  }
}

/// A collar flaring to the blade (the paddle's), in the grip's colour.
void _paddleCollarGuard(_Builder b, double back, _Opts o) {
  final w = o['width'];
  b.rod(
    _yz(0, _guardZ - 0.01),
    _yz(0, _guardZ + 0.03),
    0.02 * w,
    _wrap,
    sides: 6,
    r2: 0.03 * w,
  );
}

/// A broad ring of a collar (the seven-branch sword's).
void _ringCollarGuard(_Builder b, double back, _Opts o) => b.rod(
  _yz(0, _guardZ - 0.004),
  _yz(0, _guardZ + 0.02),
  0.026 * o['width'],
  _metal,
  sides: 8,
);

// ---- blades (each from its base at z0)

/// A blade of (distance from the base, half width) stations (the first
/// two swords').
void _stationBlade(
  _Builder b,
  double z0,
  List<(double, double)> blade, {
  double th = 0.0095,
}) => _bladeLine(b, [for (final (d, w) in blade) (0.0, z0 + d, w, w)], th: th);

_Paint? _leafBlade(_Builder b, double z0, _Opts o) {
  _stationBlade(b, z0, const [
    (0.0, 0.038),
    (0.07, 0.033),
    (0.31, 0.056),
    (0.43, 0.042),
    (0.52, 0.0),
  ]);
  return null;
}

/// (Broader than at first: a long thin blade vanished on a small
/// screen.)
_Paint? _longBlade(_Builder b, double z0, _Opts o) {
  _stationBlade(b, z0, th: 0.011, const [
    (0.0, 0.058),
    (0.1, 0.048),
    (0.7, 0.043),
    (0.86, 0.036),
    (0.98, 0.0),
  ]);
  return null;
}

double _twinFangCy(double t) => 0.13 * t * t;
double _twinFangMid(double along) =>
    _twinFangCy((along / 0.66).clamp(0.0, 1.0));

/// A curved sabre whose point splits in two.
_Paint? _twinFangBlade(_Builder b, double z0, _Opts o) {
  const len = 0.66;
  // The blade rises along a curve; spine on top, edge below.
  _bladeLine(
    b,
    [
      for (final (t, up, down) in const [
        (0.0, 0.019, 0.025),
        (0.25, 0.02, 0.028),
        (0.5, 0.02, 0.03),
        (0.75, 0.019, 0.03),
        (0.86, 0.018, 0.028),
      ])
        (_twinFangCy(t), z0 + len * t, up, down),
    ],
    square: true,
    spine: true,
  );
  // The split: two fangs from the end.
  final (ey, ez) = (_twinFangCy(0.86), z0 + len * 0.86);
  _bladeLine(
    b,
    [
      // (Each stands on the end of the blade, square, not sunk into it.)
      (ey + 0.013, ez, 0.014, 0.012),
      (ey + 0.043, ez + 0.07, 0.012, 0.01),
      (ey + 0.078, ez + 0.13, 0.0, 0.0),
    ],
    spine: true,
    square: true,
    ends: (false, true),
  );
  _bladeLine(
    b,
    [
      (ey - 0.015, ez, 0.012, 0.014),
      (ey - 0.015, ez + 0.06, 0.011, 0.012),
      (ey - 0.003, ez + 0.11, 0.0, 0.0),
    ],
    square: true,
    ends: (false, true),
  );
  return null;
}

double _cleaverMid(double along) {
  const pts = [
    (0.0, -0.008),
    (0.18, -0.014),
    (0.36, -0.02),
    (0.47, -0.029),
    (0.53, -0.035),
  ];
  return _interp(pts, along);
}

/// [pts] (x, y) read at [x], straight between them.
double _interp(List<(double, double)> pts, double x) {
  if (x <= pts.first.$1) return pts.first.$2;
  for (var k = 0; k + 1 < pts.length; k++) {
    final (x0, y0) = pts[k];
    final (x1, y1) = pts[k + 1];
    if (x <= x1) return y0 + (y1 - y0) * (x - x0) / (x1 - x0);
  }
  return pts.last.$2;
}

/// A broad cleaver: the spine on top dipping to a clipped point low
/// down.
_Paint? _cleaverBlade(_Builder b, double z0, _Opts o) {
  _bladeEdges(
    b,
    [
      (0.02, z0),
      (0.022, z0 + 0.18),
      (0.022, z0 + 0.36),
      (0.0, z0 + 0.47),
      (-0.035, z0 + 0.53),
    ],
    [
      (-0.036, z0),
      (-0.05, z0 + 0.18),
      (-0.062, z0 + 0.36),
      (-0.058, z0 + 0.46),
      (-0.035, z0 + 0.53),
    ],
    spine: true,
    core: 0.36,
    th: 0.008,
  );
  return null;
}

double _katanaCy(double t) => 0.05 * t * t;
double _katanaMid(double along) => _katanaCy((along / 0.68).clamp(0.0, 1.0));

/// A slightly curved single-edged blade.
_Paint? _katanaBlade(_Builder b, double z0, _Opts o) {
  const len = 0.68;
  _bladeLine(
    b,
    [
      for (final (t, up, down) in const [
        (0.0, 0.016, 0.021),
        (0.4, 0.015, 0.02),
        (0.8, 0.013, 0.019),
        (0.92, 0.012, 0.018),
      ])
        (_katanaCy(t), z0 + len * t, up, down),
      // The point rises to the back's line.
      (_katanaCy(1) + 0.008, z0 + len, 0.0, 0.0),
    ],
    spine: true,
    core: 0.4,
  );
  return null;
}

double _kopisCy(double t) => -0.07 * t * t + 0.025 * math.sin(t * math.pi);
double _kopisMid(double along) => _kopisCy((along / 0.46).clamp(0.0, 1.0));

/// A blade that bends forward to its edge, heavy at the tip.
_Paint? _kopisBlade(_Builder b, double z0, _Opts o) {
  const len = 0.46;
  _bladeLine(
    b,
    [
      for (final (t, up, down) in const [
        (0.0, 0.015, 0.016),
        (0.25, 0.016, 0.022),
        (0.55, 0.017, 0.04),
        (0.78, 0.017, 0.044),
        (0.92, 0.012, 0.03),
      ])
        (_kopisCy(t), z0 + len * t, up, down),
      (_kopisCy(1) - 0.005, z0 + len, 0.0, 0.0),
    ],
    square: true,
    spine: true,
    core: 0.36,
  );
  return null;
}

/// A long blade that widens to an angled end.
void _kampilanBody(_Builder b, double z0) => _bladeEdges(
  b,
  [(0.016, z0), (0.024, z0 + 0.4), (0.032, z0 + 0.72), (0.036, z0 + 0.82)],
  [(-0.016, z0), (-0.024, z0 + 0.4), (-0.034, z0 + 0.72), (-0.034, z0 + 0.78)],
  spine: true,
  core: 0.34,
);

/// The kampilan, with a big spike off its back near the end.
_Paint? _kampilanBlade(_Builder b, double z0, _Opts o) {
  _kampilanBody(b, z0);
  _bladeLine(b, [
    (0.022, z0 + 0.57, 0.024, 0.024),
    (0.07, z0 + 0.64, 0.015, 0.015),
    (0.125, z0 + 0.745, 0.0, 0.0),
  ], th: 0.009);
  return null;
}

/// The kampilan as first drawn: a small spike.
_Paint? _kampilanFirstBlade(_Builder b, double z0, _Opts o) {
  _kampilanBody(b, z0);
  _bladeLine(b, [
    (0.026, z0 + 0.62, 0.011, 0.011),
    (0.06, z0 + 0.67, 0.008, 0.008),
    (0.085, z0 + 0.72, 0.0, 0.0),
  ], th: 0.007);
  return null;
}

double _backswordMid(double along) => -0.0035;

/// A long straight backsword.
_Paint? _backswordBlade(_Builder b, double z0, _Opts o) {
  _bladeEdges(
    b,
    [(0.017, z0), (0.016, z0 + 0.6), (0.015, z0 + 0.8), (0.0, z0 + 0.86)],
    [(-0.024, z0), (-0.023, z0 + 0.6), (-0.021, z0 + 0.8), (-0.006, z0 + 0.86)],
    spine: true,
    core: 0.34,
    th: 0.009,
  );
  return null;
}

/// A broad blade ending in a great hook, spikes off its back.
_Paint? _hookBlade(_Builder b, double z0, _Opts o) {
  _bladeLine(b, [
    (0.0, z0, 0.02, 0.02),
    (0.0, z0 + 0.12, 0.028, 0.03),
    (0.008, z0 + 0.24, 0.034, 0.036),
    (0.03, z0 + 0.34, 0.034, 0.034),
    (0.075, z0 + 0.4, 0.03, 0.03),
    (0.12, z0 + 0.39, 0.022, 0.022),
    (0.145, z0 + 0.35, 0.0, 0.0),
  ], th: 0.009);
  // Spikes off the back (below).
  final n = o.i('spikes'), k = o['spikeSize'];
  for (var i = 0; i < n; i++) {
    final z = 0.1 + i * 0.2 / math.max(2, n);
    // (Each stands on the blade's back edge, square, not sunk into it.)
    final y =
        _interp(const [
          (0.0, -0.02),
          (0.121, -0.03),
          (0.245, -0.0277),
          (0.353, -0.0013),
        ], z) -
        0.003;
    _bladeLine(
      b,
      [
        (y, z0 + z, 0.01 * k, 0.01 * k),
        (y - 0.026 * k, z0 + z + 0.025 * k, 0.0, 0.0),
      ],
      th: 0.006,
      square: true,
      ends: (false, true),
    );
  }
  return null;
}

double _crescentCy(double t) => 0.22 * t * t;
double _crescentMid(double along) => _crescentCy((along / 0.6).clamp(0.0, 1.0));

void _crescentLine(
  _Builder b,
  double z0,
  List<(double, double, double)> stations,
) {
  const len = 0.6;
  _bladeLine(
    b,
    [
      for (final (t, up, down) in stations)
        (_crescentCy(t), z0 + len * t, up, down),
      (_crescentCy(1.02), z0 + len * 1.02, 0.0, 0.0),
    ],
    square: true,
    spine: true,
    core: 0.36,
  );
}

/// A deeply curved sabre that broadens near the point (a false edge on
/// its back).
_Paint? _crescentBlade(_Builder b, double z0, _Opts o) {
  _crescentLine(b, z0, const [
    (0.0, 0.015, 0.019),
    (0.35, 0.015, 0.02),
    (0.64, 0.016, 0.022),
    (0.73, 0.056, 0.027),
    (0.89, 0.04, 0.025),
  ]);
  return null;
}

/// The crescent as first drawn: a gentler swell at the tip.
_Paint? _crescentFirstBlade(_Builder b, double z0, _Opts o) {
  _crescentLine(b, z0, const [
    (0.0, 0.017, 0.021),
    (0.35, 0.017, 0.022),
    (0.62, 0.017, 0.023),
    (0.75, 0.03, 0.025),
    (0.9, 0.022, 0.02),
  ]);
  return null;
}

/// A wooden paddle edged with glass teeth along both sides (held like a
/// sword); carvings down its flats. Its teeth run from [toothStart] to
/// [toothEnd] past the base; [mirrored]: the carving reads the other way
/// round on the far flat (the first paddle's).
_Paint? _paddleBody(
  _Builder b,
  double z0,
  _Opts o, {
  required double toothStart,
  required double toothEnd,
  required bool mirrored,
}) {
  const hw = 0.05;
  final z1 = z0 + 0.564;
  // The paddle: a slab, wider to its rounded end.
  final outline = <(double, double)>[
    (-0.032, z0),
    (0.032, z0),
    (hw, z0 + 0.1),
    (hw + 0.008, z1 - 0.06),
    (hw - 0.01, z1 - 0.01),
    (0.02, z1 + 0.012),
    (-0.02, z1 + 0.012),
    (-hw + 0.01, z1 - 0.01),
    (-hw - 0.008, z1 - 0.06),
    (-hw, z0 + 0.1),
  ];
  final zm = (z0 + z1) / 2, zh = (z1 - z0) / 2;
  final carving = o.i('carving');
  b.prism(
    outline,
    -0.013,
    0.013,
    (y, z, x) => Vector3(x, y, z),
    _main,
    tone: 0.45,
    // (Its flats in slabs: the teeth along its edges sort against the
    // part of it beside them.)
    split: Vector3(0, 0, 0.05),
    paint: carving == 2
        ? null
        : mirrored
        ? (p) => ((p.z - zm) / zh * (p.x > 0 ? -1 : 1), p.y / 0.062)
        : (p) => ((p.z - zm) / zh, p.y / 0.062),
  );
  // The teeth along both edges.
  final n = o.i('teeth');
  final shape = o.i('toothShape'), size = o['toothSize'];
  final mat = o.i('toothMaterial');
  final alternate = mat == _toothAlternate;
  final slot = o.material('toothMaterial') ?? _gem;
  final (poly, th) = switch (shape) {
    1 => (
      const [(0.0, -0.02), (0.028, -0.016), (0.03, 0.016), (0.0, 0.02)],
      0.005,
    ),
    2 => (const [(0.0, -0.035), (0.045, 0.0), (0.0, 0.035)], 0.006),
    3 => (
      [
        (0.0, -0.035),
        for (var k = 1; k < 6; k++)
          (
            0.035 * math.sin(k * math.pi / 6),
            -0.035 * math.cos(k * math.pi / 6),
          ),
        (0.0, 0.035),
      ],
      0.006,
    ),
    4 => (const [(0.0, -0.035), (0.046, 0.028), (0.0, 0.035)], 0.006),
    _ => (
      const [(0.0, -0.04), (0.036, -0.03), (0.05, 0.012), (0.0, 0.04)],
      0.006,
    ),
  };
  var half = 0.0;
  for (final (_, d) in poly) {
    half = math.max(half, d.abs());
  }
  final step = n > 1 ? (toothEnd - toothStart) / (n - 1) : 0.0;
  // (Many teeth shrink along the edge so they do not overlap.)
  final along = size * (n > 1 ? math.min(1.0, step * 0.55 / (half * size)) : 1);
  // The paddle's edge (+y) at a height: each tooth's foot stands on it,
  // its side there left out (thinner than the paddle, a tooth sunk into
  // its edge cuts through the edge's face).
  double edge(double z) {
    for (var i = 2; i < 6; i++) {
      final (y0, za) = outline[i - 1];
      final (y1, zb) = outline[i];
      if (z <= zb || i == 5) {
        final t = ((z - za) / (zb - za)).clamp(0.0, 1.0);
        return y0 + (y1 - y0) * t;
      }
    }
    return hw;
  }

  for (var k = 0; k < n; k++) {
    final z =
        z0 + (n == 1 ? (toothStart + toothEnd) / 2 : toothStart + k * step);
    for (final s in [1.0, -1.0]) {
      final w0 = hw - 0.004 + (z - z0) * 0.016;
      final pts = [
        for (final (a, d) in poly)
          (s * (a == 0 ? edge(z + d * along) : w0 + a * size), z + d * along),
      ];
      // (A foot across a corner of the edge follows it round: the tooth
      // in two, each convex, split from the corner out to its nearest
      // point; the split's sides left out.)
      final bend = [
        for (final (y, zc) in outline.sublist(2, 5))
          if (zc > pts.first.$2 && zc < pts.last.$2) (s * y, zc),
      ];
      var j = 1;
      if (bend.length == 1) {
        for (var i = 2; i < pts.length - 1; i++) {
          if ((pts[i].$2 - bend.first.$2).abs() <
              (pts[j].$2 - bend.first.$2).abs()) {
            j = i;
          }
        }
      }
      for (final part
          in bend.length == 1
              ? [
                  [bend.first, ...pts.sublist(0, j + 1)],
                  [bend.first, ...pts.sublist(j)],
                ]
              : [pts]) {
        b.prism(
          part,
          -th,
          th,
          (y, zz, x) => Vector3(x, y, zz),
          alternate ? (k.isEven ? _gem : _black) : slot,
          tone: alternate ? 0.3 : (k.isEven ? 0.25 : 0.45),
          open: bend.length == 1 ? {0, part.length - 1} : {pts.length - 1},
        );
      }
    }
  }
  return switch (carving) {
    0 => _carvings,
    1 => _panels,
    _ => null,
  };
}

_Paint? _paddleBlade(_Builder b, double z0, _Opts o) =>
    _paddleBody(b, z0, o, toothStart: 0.12, toothEnd: 0.512, mirrored: false);

/// The paddle as first drawn: eight small teeth of glass and obsidian,
/// three carved panels.
_Paint? _paddleFirstBlade(_Builder b, double z0, _Opts o) =>
    _paddleBody(b, z0, o, toothStart: 0.105, toothEnd: 0.511, mirrored: true);

/// The first paddle's carved flats: three panels (a sun, stacked
/// diamonds and a zigzag) along its length (x).
int _panels(double x, double y, WeaponColors c) {
  final wood = _rgb(c.main), cut = _darker(c.main, 0.45);
  final inset = _rgb(c.second), stone = _rgb(c.gem);
  // Panels: -1..-0.4, -0.3..0.3, 0.4..1 along the paddle.
  for (final (cx, kind) in const [(-0.68, 0), (0.0, 1), (0.68, 2)]) {
    final dx = (x - cx).abs(), dy = y.abs();
    if (dx > 0.3 || dy > 0.72) continue;
    if (dx > 0.25 || dy > 0.62) return cut;
    final px = (x - cx) / 0.25, py = y / 0.62;
    switch (kind) {
      case 0:
        final r = math.sqrt(px * px + py * py);
        if (r < 0.34) return stone;
        if (r < 0.46) return cut;
        final a = math.atan2(py, px);
        if (r < 0.9 && (a * 4 / math.pi).floor().isEven) return inset;
        return wood;
      case 1:
        for (final oy in const [-0.5, 0.0, 0.5]) {
          final d = px.abs() + (py - oy).abs() * 2;
          if (d < 0.5) return d < 0.3 ? stone : inset;
        }
        return wood;
      default:
        final zig = (py * 2.5).abs() % 1.0;
        if ((px - (zig - 0.5) * 1.2).abs() < 0.22) return inset;
        return wood;
    }
  }
  return wood;
}

/// A straight blade with branches, turn about on each side, curving up
/// to the point (six: seven points in all).
_Paint? _sevenBranchBlade(_Builder b, double z0, _Opts o) {
  const len = 0.65, th = 0.008;
  const main = [
    (0.0, 0.0, 0.017, 0.017),
    (0.0, len * 0.5, 0.015, 0.015),
    (0.0, len * 0.88, 0.013, 0.013),
    (0.0, len, 0.0, 0.0),
  ];
  _bladeLine(b, [
    for (final (y, z, up, down) in main) (y, z0 + z, up, down),
  ], th: th);
  // The main blade's edge out from its middle at a height and a depth
  // (x): its bevel, from the edge to its flat (its half width, the flat
  // [_bladeLine]'s default core in from it). A branch's foot stands on
  // it, open there: sunk in, a branch cuts through the bevels.
  double surface(double z, double x) {
    var w = 0.0;
    for (var i = 1; i < main.length; i++) {
      final (_, za, wa, _) = main[i - 1];
      final (_, zb, wb, _) = main[i];
      if (z - z0 <= zb || i == main.length - 1) {
        w = wa + (wb - wa) * ((z - z0 - za) / (zb - za)).clamp(0.0, 1.0);
        break;
      }
    }
    return w - 0.58 * w * math.min(1.0, x.abs() / th);
  }

  // The branches: out from the edge, then up towards the point.
  final n = o.i('branches');
  for (var i = 0; i < n; i++) {
    final z = n == 1 ? 0.2 : 0.2 + i * 0.45 / (n - 1);
    final s = i.isEven ? 1.0 : -1.0;
    final zz = z0 + len * z * 1.2;
    final w = 0.012 - z * 0.004;
    _bladeLine(
      b,
      [
        (s * 0.006, zz, w, w),
        (s * 0.036, zz + 0.016, w * 0.85, w * 0.85),
        (s * 0.052, zz + 0.05, w * 0.7, w * 0.7),
        (s * 0.054, zz + 0.09, 0.0, 0.0),
      ],
      th: 0.007,
      root: (p) => Vector3(p.x, s * surface(p.z, p.x), p.z),
      ends: (false, true),
    );
  }
  return null;
}

/// A metal band round a utensil's shank, from [z0] to [z1].
void _ferrule(_Builder b, double z0, double z1) =>
    b.rod(_yz(0, z0), _yz(0, z1), 0.027, _metal, sides: 6, tone: 0.3);

/// A utensil's shank from [z0], through its ferrule ([_ferrule], from
/// [f0] to [f1]) to [line]'s stations past it: the shank stops at the
/// ferrule's ends and goes on past it, never through it (its faces
/// would cross the ferrule's ends: it would show through them, or they
/// through it, as it turns). [w0], [w1]: its half width at the ferrule's
/// ends.
void _shank(
  _Builder b,
  double z0,
  double f0,
  double f1,
  double w0,
  double w1,
  List<(double, double, double, double)> line, {
  List<double>? cores,
}) {
  _bladeLine(
    b,
    [(0.0, z0, 0.02, 0.02), (0.0, f0, w0, w0)],
    th: 0.011,
    core: 0.3,
    ends: (true, false),
  );
  _ferrule(b, f0, f1);
  _bladeLine(
    b,
    [(0.0, f1, w1, w1), ...line],
    th: 0.011,
    core: 0.3,
    cores: cores,
    ends: (false, true),
  );
}

/// A giant fork: a two-tone shank with a metal ferrule, a broad throat
/// plate (a quick shoulder, then near-straight sides) set with a jewel,
/// and tines fanned out from its top like a trident's, each tapering to
/// a gilt point.
_Paint? _forkBlade(_Builder b, double z0, _Opts o) {
  const throat = 0.33;
  // (The throat's top is flat nearly to its edges and a little wider
  // than the tines: they stand on it, not in it.)
  _shank(
    b,
    z0,
    z0 + 0.15,
    z0 + 0.185,
    0.02,
    0.02,
    [
      (0.0, z0 + 0.205, 0.042, 0.042),
      (0.0, z0 + 0.25, 0.094, 0.094),
      (0.0, z0 + throat, 0.105, 0.105),
    ],
    cores: const [0.3, 0.3, 0.2, 0.07],
  );
  // A jewel on each flat of the throat (it was one through it).
  for (final x in [1.0, -1.0]) {
    _seatedGem(
      b,
      _yz(0, z0 + 0.285, x * 0.011),
      Vector3(x * 0.008, 0, 0),
      Vector3(0, 0.02, 0),
      Vector3(0, 0, 0.024),
    );
  }
  // The tines, evenly across the throat, each from the throat's top: the
  // outer ones lean out through the middle, then run straight to the
  // point; the tine thins over its length, and its last stretch is a
  // gilt point standing on its end (the same section: no seam).
  final n = o.i('tines');
  final step = n > 1 ? 0.152 / (n - 1) : 0.0;
  final hw = n > 1 ? math.min(0.016, step * 0.33) : 0.02;
  for (var i = 0; i < n; i++) {
    final y = n > 1 ? -0.076 + i * step : 0.0;
    final lean = y / 0.076 * 0.012;
    final neck = z0 + 0.585;
    b.tagged(
      WeaponSlot.blade,
      role: 'tine',
      // (Set well out along the throat's top: they stand on it. Each
      // tine with its point is one piece.)
      lift: (Vector3(0, 0, 1), 0.02),
      () => b.piece('segment', () {
        _bladeLine(
          b,
          [
            (y, z0 + throat - 0.0005, hw, hw),
            (y + lean * 0.7, z0 + 0.45, hw * 0.95, hw * 0.95),
            (y + lean, z0 + 0.53, hw * 0.8, hw * 0.8),
            (y + lean, neck, hw * 0.62, hw * 0.62),
          ],
          th: 0.009,
          ends: (false, false),
        );
        _bladeLine(
          b,
          [
            (y + lean, neck, hw * 0.62, hw * 0.62),
            (y + lean, z0 + 0.66, 0.0, 0.0),
          ],
          th: 0.009,
          ends: (false, false),
          edge: _metal,
          middle: _metal,
        );
      }),
    );
  }
  return null;
}

/// A giant spoon: the fork's shank and ferrule, then a dished bowl (its
/// hollow to -x, the flat side a sword shows): a shell with a bevelled
/// lip round its rim, its hollow shaded deeper toward the middle and its
/// back lighter where it bulges, a raised spine of the second colour
/// down the back from a jewel at the heel. The shank meets the bowl's
/// heel edge to edge (the heel is a short flat edge, not a point).
_Paint? _spoonBlade(_Builder b, double z0, _Opts o) {
  const heel = 0.28, th = 0.008, sides = 14, rings = 4;
  final shape = o.i('bowl');
  // Half its length and width.
  final (l, w) = switch (shape) {
    1 => (0.16, 0.15),
    2 => (0.2, 0.1),
    _ => (0.19, 0.105),
  };
  final zc = z0 + heel + l;
  final depth = 0.055 * o['depth'];
  // How wide the outline is at [c] (the cosine of the angle round it)
  // against the half width: fuller toward the heel, or a leaf's point.
  double wide(double c) => switch (shape) {
    2 => 1 - 0.42 * math.max(0.0, c),
    1 => 1.0,
    _ => 1 - 0.12 * c,
  };
  // A point [dx] off the bowl's middle surface, [r] out from its centre
  // at angle [a] round it (0: the tip).
  Vector3 at(double a, double r, double dx) {
    final c = math.cos(a), s = math.sin(a);
    return Vector3(
      depth * (1 - r * r) + dx,
      r * w * s * wide(c),
      zc + r * l * c,
    );
  }

  // The corners round the rim: the tip is a point, the heel a flat edge
  // half a step wide (the corner there split in two).
  const step = 2 * math.pi / sides;
  final angles = [
    for (var k = 0; k < sides; k++)
      if (k == sides ~/ 2) ...[
        math.pi - step / 2,
        math.pi + step / 2,
      ] else
        k * step,
  ];
  // (The shank ends at the bowl's heel edge, as wide as it: past it, it
  // ran through the bowl.)
  final heelAt = at(math.pi - step / 2, 1, 0);
  _shank(b, z0, z0 + 0.15, z0 + 0.185, 0.0184, 0.02, [
    (0.0, z0 + 0.23, 0.022, 0.022),
    (0.0, heelAt.z, heelAt.y, heelAt.y),
  ]);
  // The two faces of the shell: the back (bulging to +x, lightest at the
  // bulge) and the hollow (darkest at its deep middle), [th] apart. The
  // hollow stops short of the rim: the band between its edge and the
  // back's is the lip, a flat bevel facing the hollow's way.
  const lip = 0.92;
  for (final (dx, rk, inside, t0, t1) in [
    (th / 2, 1.0, Vector3(-0.5, 0, zc), 0.2, 0.42),
    (-th / 2, lip, Vector3(0.5, 0, zc), 0.8, 0.52),
  ]) {
    double tone(double r) => t0 + (t1 - t0) * r;
    for (var k = 0; k < angles.length; k++) {
      final a0 = angles[k], a1 = angles[(k + 1) % angles.length];
      b.face(
        [at(0, 0, dx), at(a0, rk / rings, dx), at(a1, rk / rings, dx)],
        _main,
        inside: inside,
        tone: tone(0.5 / rings),
      );
      for (var j = 1; j < rings; j++) {
        final r0 = rk * j / rings, r1 = rk * (j + 1) / rings;
        b.face(
          [at(a0, r0, dx), at(a0, r1, dx), at(a1, r1, dx), at(a1, r0, dx)],
          _main,
          inside: inside,
          tone: tone((j + 0.5) / rings),
        );
      }
    }
  }
  for (var k = 0; k < angles.length; k++) {
    final a0 = angles[k], a1 = angles[(k + 1) % angles.length];
    b.face(
      [
        at(a0, 1, th / 2),
        at(a1, 1, th / 2),
        at(a1, lip, -th / 2),
        at(a0, lip, -th / 2),
      ],
      _main,
      inside: Vector3(0.5, 0, zc),
      tone: 0.3,
    );
  }
  // The back's facets at [s] along the middle line (-1: the heel): the
  // curve as the rings cut it, straight between them; a point [lift]
  // out from them there; and the outward normal of the curve (the back
  // slopes toward the heel).
  double facet(double s) {
    final r = s.abs() * rings;
    final j = math.min(rings - 1, r.floor());
    double x(double k) => depth * (1 - (k / rings) * (k / rings));
    return x(j.toDouble()) + (x(j + 1.0) - x(j.toDouble())) * (r - j);
  }

  Vector3 back(double s, double lift) =>
      Vector3(facet(s) + th / 2 + lift, 0, zc + s * l);
  Vector3 normal(double s) => Vector3(l, 0, 2 * s * depth)..normalize();
  // The spine down the back: a low raised rib, rising from nothing
  // above the heel jewel, past the bowl's middle, tapering to nothing.
  // It lies on the back, not in it: its stations are where the rings cut
  // the back, so its base runs just over the facets, straight as they
  // are; its underside is left out; it sorts out from the back.
  b.tagged(
    WeaponSlot.blade,
    role: 'ridge',
    lift: (Vector3(1, 0, 0), 0.02),
    seatedOn: Vector3(1, 0, 0),
    () {
      const rib = [
        (-0.45, 0.014, 0.0),
        (-0.25, 0.014, 0.0065),
        (0.0, 0.012, 0.007),
        (0.25, 0.01, 0.0055),
        (0.5, 0.0, 0.0),
      ];
      final u = Vector3(0, 1, 0);
      List<Vector3> section((double, double, double) st) {
        final (s, hw, h) = st;
        final o = back(s, 0.0005), n = normal(s);
        return [
          o - u * hw,
          o + u * hw,
          o + n * h + u * (hw * 0.55),
          o + n * h - u * (hw * 0.55),
        ];
      }

      for (var i = 0; i + 1 < rib.length; i++) {
        final a = section(rib[i]), c = section(rib[i + 1]);
        final inside = Vector3.zero();
        for (final p in [...a, ...c]) {
          inside.add(p);
        }
        inside
          ..scale(1 / 8)
          ..x -= 0.003;
        b.face([a[1], c[1], c[2], a[2]], _second, inside: inside, tone: 0.45);
        b.face([a[0], a[3], c[3], c[0]], _second, inside: inside, tone: 0.45);
        b.face([a[3], a[2], c[2], c[3]], _second, inside: inside, tone: 0.2);
      }
    },
  );
  // The heel jewel: on the middle of one facet (the ring between half
  // way out and three quarters), square to it, clear of the heel edge and
  // the spine.
  const s0 = -0.625;
  final along = Vector3(-2 * s0 * depth, 0, l)..normalize();
  _seatedGem(
    b,
    back(s0, 0.0005),
    normal(s0) * 0.009,
    Vector3(0, 0.013, 0),
    along * 0.018,
  );
  return null;
}

/// A flag's pole from its base to its knob, and its cloth down the pole
/// (the hoist) and out from it (the fly), as made.
const _flagPole = 1.42, _flagHoist = 0.62, _flagFly = 0.86;

/// What a flag is, for a game that waves it or swaps its cloth for a
/// simulated one (null: [d] is no flag): its pole's length from the
/// guard, its cloth's size laid flat (metres), its checks (out along
/// the fly, down the hoist) and how far it flies (0 hanging limp down the
/// pole, 1 flying out flat). The pole runs along +Z from the grip; the cloth
/// falls to -Y from the pole's top.
Map<String, Object>? flagInfo(WeaponDesign d) {
  final n = d.normalized;
  final blade = n.partAt(WeaponSlot.blade);
  if (blade?.id != 'flag') return null;
  final o = _Opts(n, WeaponSlot.blade, blade!);
  final rows = o.i('checks').clamp(3, 8);
  return {
    'poleLength': _flagPole * o['length'],
    'clothHoist': _flagHoist * o['length'],
    'clothFly': _flagFly * o['width'],
    'checks': [(rows * _flagFly / _flagHoist).round(), rows],
    'fly': o['fly'],
    'poleAlong': '+Z',
    'clothFalls': '-Y',
  };
}

/// A chequered flag on a thin pole about as long as its bearer is tall
/// (held in one fist by the pole's foot): the cloth is laced to the
/// pole's top and falls away from it to -y, sagging and folding as it
/// hangs ('fly': 0 limp down the pole, 1 flying out flat). Its checks
/// are its own faces, turn about in the two cloth colours, so they stay
/// sharp at any size; both sides are drawn.
_Paint? _flagBlade(_Builder b, double z0, _Opts o) {
  const r = 0.0105, hoist = _flagHoist, fly = _flagFly, th = 0.004;
  final top = z0 + _flagPole;
  final rows = o.i('checks').clamp(3, 8);
  final cols = (rows * fly / hoist).round();
  final hang = 1 - o['fly'];
  final head = top - 0.035, foot = head - hoist;
  // The pole in short lengths, meeting end to end (long faces sort
  // badly next to small ones): a foot at the guard, the bare run, then
  // one beside each row of the cloth's checks.
  final cuts = [
    z0,
    z0 + 0.12,
    foot - 0.02,
    for (var j = rows - 1; j > 0; j--) head - hoist * j / rows,
    head + 0.012,
  ];
  for (var i = 0; i + 1 < cuts.length; i++) {
    b.rod(
      _yz(0, cuts[i]),
      _yz(0, cuts[i + 1]),
      r,
      _metal,
      sides: 6,
      tone: 0.32,
      caps: i == 0,
    );
  }
  // Its knob: a turned collar and a cut point over it.
  b.rod(_yz(0, head + 0.012), _yz(0, top - 0.012), r * 1.7, _gem, sides: 6);
  b.jewel(
    _yz(0, top - 0.012),
    Vector3(0, 0, 0.03),
    Vector3(r * 1.5, 0, 0),
    Vector3(0, r * 1.5, 0),
    _gem,
    back: Vector3(0, 0, -0.004),
  );
  // The cloth's middle surface: [u] out along the fly from the pole, [v]
  // down the hoist. Hanging, the fly end sags toward the fist and is
  // drawn in toward the pole, in folds that deepen away from it.
  Vector3 at(double u, double v) {
    final reach = fly * u * (1 - 0.42 * hang);
    final sag = hang * fly * 0.62 * math.pow(u, 1.5) * (0.75 + 0.25 * v);
    final fold =
        (0.012 + 0.05 * hang) *
        u *
        math.sin(u * math.pi * (1.6 + 1.6 * hang) + v * 1.1 + 0.4);
    return Vector3(fold, -(r + 0.002 + reach), head - hoist * v - sag);
  }

  // Its two sides: the surface's corners moved half its thickness
  // either way along the surface's own normal there, so neighbouring
  // checks share their corners (no cracks down the folds).
  Vector3 normalAt(double u, double v) {
    const e = 0.01;
    final du = at(math.min(1, u + e), v) - at(math.max(0, u - e), v);
    final dv = at(u, math.min(1, v + e)) - at(u, math.max(0, v - e));
    return du.cross(dv)..normalize();
  }

  Vector3 corner(int i, int j, double side) =>
      at(i / cols, j / rows) + normalAt(i / cols, j / rows) * (th / 2 * side);
  b.tagged(
    WeaponSlot.blade,
    role: 'cloth',
    () => b.piece('faces', () {
      for (var i = 0; i < cols; i++) {
        for (var j = 0; j < rows; j++) {
          final slot = (i + j).isEven ? _second : _main;
          final n = normalAt((i + 0.5) / cols, (j + 0.5) / rows);
          // (Lighter down each fold's near side: the cloth's own shading.)
          final tone = (0.5 + n.y * 1.2).clamp(0.25, 0.75);
          for (final side in [1.0, -1.0]) {
            final q = [
              corner(i, j, side),
              corner(i + 1, j, side),
              corner(i + 1, j + 1, side),
              corner(i, j + 1, side),
            ];
            final mid = (q[0] + q[1] + q[2] + q[3]) / 4.0;
            b.face(
              q,
              slot,
              inside: mid - n * (0.02 * side),
              tone: side > 0 ? tone : 1 - tone,
            );
          }
        }
      }
      // Its rim: the cloth's edge all round, closing the two sides.
      void rim(int i0, int j0, int i1, int j1, int slot) {
        final q = [
          corner(i0, j0, 1),
          corner(i1, j1, 1),
          corner(i1, j1, -1),
          corner(i0, j0, -1),
        ];
        final inside =
            at((i0 + i1) / 2 / cols, (j0 + j1) / 2 / rows) +
            (at(0.5, 0.5) - at((i0 + i1) / 2 / cols, (j0 + j1) / 2 / rows)) *
                0.05;
        b.face(q, slot, inside: inside, tone: 0.6);
      }

      for (var i = 0; i < cols; i++) {
        rim(i, 0, i + 1, 0, i.isEven ? _second : _main);
        rim(i, rows, i + 1, rows, (i + rows - 1).isEven ? _second : _main);
      }
      for (var j = 0; j < rows; j++) {
        rim(cols, j, cols, j + 1, (cols - 1 + j).isEven ? _second : _main);
      }
    }),
  );
  return null;
}

/// The paddle's carved flats: a sun near its end and one broad zigzag
/// down the rest of its length (x).
int _carvings(double x, double y, WeaponColors c) {
  final wood = _rgb(c.main), cut = _darker(c.main, 0.45);
  final inset = _rgb(c.second), stone = _rgb(c.gem);
  // In metres, so the sun stays round on the long slab.
  final u = x * 0.3, v = y * 0.062;
  final du = u - 0.2;
  final r = math.sqrt(du * du + v * v);
  if (r < 0.021) return stone;
  if (r < 0.03) return cut;
  if (r < 0.05) {
    final a = math.atan2(v, du);
    return (a * 4 / math.pi).floor().isEven ? inset : wood;
  }
  if (u > -0.27 && u < 0.13) {
    final p = ((u + 0.27) / 0.16) % 1.0;
    final wave = (p < 0.5 ? p * 4 - 1 : 3 - p * 4) * 0.026;
    final d = (v - wave).abs();
    if (d < 0.012) return inset;
    if (d < 0.018) return cut;
  }
  return wood;
}
