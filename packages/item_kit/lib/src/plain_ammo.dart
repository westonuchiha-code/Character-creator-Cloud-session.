/// Ammunition (plain items) for the Weapon Creator's guns: each one's live
/// round, what it leaves behind when fired, the bare bullets and the
/// buckshot, its magazine or cell full and empty, a speed loader and a
/// shell holder, the boxes, tins and crates it comes in (shut and open)
/// and heaps of what is swept up after. Real sizes for our chunky guns;
/// parts stand on each other or a little apart (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_shapes.dart';

const _ink = 0xFF26262B, _white = 0xFFF4EFE2, _steel = 0xFFB9BEC6;
const _dark = 0xFF1B1A1F, _soot = 0xFF2A2420;

final Map<String, PlainBuilder> ammoBuilders = {
  'pistolRound': (b) => _standing(b, pistolForm),
  'revolverRound': (b) => _standing(b, revolverForm),
  'smgRound': (b) => _standing(b, smgForm),
  'pistolCasing': (b) => _lying(b, pistolForm),
  'revolverCasing': (b) => _lying(b, revolverForm),
  'smgCasing': (b) => _lying(b, smgForm),
  'rifleCasing': (b) => _lying(b, rifleForm),
  'shotgunHull': _shotgunHull,
  'leadBullet': _leadBullet,
  'buckshot': _buckshot,
  'pistolMagazine': (b) => _pistolMagazine(b, true),
  'pistolMagazineEmpty': (b) => _pistolMagazine(b, false),
  'smgMagazine': (b) => _smgMagazine(b, true),
  'smgMagazineEmpty': (b) => _smgMagazine(b, false),
  'energyCell': (b) => _energyCell(b, true),
  'energyCellSpent': (b) => _energyCell(b, false),
  'speedLoader': (b) => _speedLoader(b, true),
  'speedLoaderEmpty': (b) => _speedLoader(b, false),
  'shellHolder': _shellHolder,
  'roundBox': (b) => _cardBox(b, roundBoxSize, false),
  'roundBoxOpen': (b) => _cardBox(b, roundBoxSize, true),
  'shellBox': (b) => _cardBox(b, shellBoxSize, false),
  'shellBoxOpen': (b) => _cardBox(b, shellBoxSize, true),
  'ammoTin': (b) => _tin(b, false),
  'ammoTinOpen': (b) => _tin(b, true),
  'ammoCase': (b) => _case(b, false),
  'ammoCaseOpen': (b) => _case(b, true),
  'ammoCrate': (b) => _crate(b, false),
  'ammoCrateOpen': (b) => _crate(b, true),
  'brassPile': _brassPile,
  'hullPile': _hullPile,
  'bulletPile': _bulletPile,
  'roundPile': _roundPile,
};

/// What a game is told of a piece of ammunition: `ammo` (what kind of
/// round it is or takes, our own plain names), the Weapon Creator's guns
/// it goes in, how many rounds it holds as modelled, its state, the model
/// it swaps with (full and empty, shut and open) and what it leaves when
/// fired. Suggestions: how much a pickup gives is the game's own.
class AmmoFacts {
  const AmmoFacts(
    this.ammo, {
    this.fits = const [],
    this.rounds,
    this.state,
    this.swap,
    this.leaves,
    this.bullet,
  });
  final String ammo;
  final List<String> fits;
  final int? rounds;
  final String? state, swap, leaves, bullet;

  Map<String, Object?> toJson() => {
    'ammo': ammo,
    'fits': fits,
    'rounds': ?rounds,
    'state': ?state,
    'swap': ?swap,
    'leaves': ?leaves,
    'bullet': ?bullet,
  };
}

const _gPistol = ['pistol'], _gRevolver = ['revolver'];
const _gSmg = ['smallMachineGun'], _gShotgun = ['pumpShotgun'];
const _gCell = ['sciFiRifle'];

const Map<String, AmmoFacts> ammoFacts = {
  // (The older kinds, in Repairs & supplies.)
  'shell': AmmoFacts(
    'shell',
    fits: _gShotgun,
    rounds: 1,
    state: 'live',
    swap: 'shotgunHull',
    leaves: 'shotgunHull',
    bullet: 'buckshot',
  ),
  'cartridge': AmmoFacts(
    'rifle',
    rounds: 1,
    state: 'live',
    swap: 'rifleCasing',
    leaves: 'rifleCasing',
    bullet: 'leadBullet',
  ),
  // (For any gun with a rocket tube.)
  'rocket': AmmoFacts('rocket', rounds: 1, state: 'live'),
  'bulletBox': AmmoFacts('rifle', rounds: 20),
  'ammoBelt': AmmoFacts('rifle', rounds: 11, leaves: 'rifleCasing'),
  'pistolRound': AmmoFacts(
    'pistol',
    fits: _gPistol,
    rounds: 1,
    state: 'live',
    swap: 'pistolCasing',
    leaves: 'pistolCasing',
    bullet: 'leadBullet',
  ),
  'revolverRound': AmmoFacts(
    'revolver',
    fits: _gRevolver,
    rounds: 1,
    state: 'live',
    swap: 'revolverCasing',
    leaves: 'revolverCasing',
    bullet: 'leadBullet',
  ),
  'smgRound': AmmoFacts(
    'smg',
    fits: _gSmg,
    rounds: 1,
    state: 'live',
    swap: 'smgCasing',
    leaves: 'smgCasing',
    bullet: 'leadBullet',
  ),
  'pistolCasing': AmmoFacts('pistol', state: 'spent', swap: 'pistolRound'),
  'revolverCasing': AmmoFacts(
    'revolver',
    state: 'spent',
    swap: 'revolverRound',
  ),
  'smgCasing': AmmoFacts('smg', state: 'spent', swap: 'smgRound'),
  'rifleCasing': AmmoFacts('rifle', state: 'spent', swap: 'cartridge'),
  'shotgunHull': AmmoFacts('shell', state: 'spent', swap: 'shell'),
  'leadBullet': AmmoFacts('bullet'),
  'buckshot': AmmoFacts('buckshot'),
  'pistolMagazine': AmmoFacts(
    'pistol',
    fits: _gPistol,
    rounds: 12,
    state: 'full',
    swap: 'pistolMagazineEmpty',
    leaves: 'pistolCasing',
  ),
  'pistolMagazineEmpty': AmmoFacts(
    'pistol',
    fits: _gPistol,
    rounds: 0,
    state: 'empty',
    swap: 'pistolMagazine',
  ),
  'smgMagazine': AmmoFacts(
    'smg',
    fits: _gSmg,
    rounds: 30,
    state: 'full',
    swap: 'smgMagazineEmpty',
    leaves: 'smgCasing',
  ),
  'smgMagazineEmpty': AmmoFacts(
    'smg',
    fits: _gSmg,
    rounds: 0,
    state: 'empty',
    swap: 'smgMagazine',
  ),
  'energyCell': AmmoFacts(
    'cell',
    fits: _gCell,
    rounds: 24,
    state: 'full',
    swap: 'energyCellSpent',
  ),
  'energyCellSpent': AmmoFacts(
    'cell',
    fits: _gCell,
    rounds: 0,
    state: 'empty',
    swap: 'energyCell',
  ),
  'speedLoader': AmmoFacts(
    'revolver',
    fits: _gRevolver,
    rounds: 6,
    state: 'full',
    swap: 'speedLoaderEmpty',
    leaves: 'revolverCasing',
  ),
  'speedLoaderEmpty': AmmoFacts(
    'revolver',
    fits: _gRevolver,
    rounds: 0,
    state: 'empty',
    swap: 'speedLoader',
  ),
  'shellHolder': AmmoFacts(
    'shell',
    fits: _gShotgun,
    rounds: 6,
    state: 'full',
    leaves: 'shotgunHull',
  ),
  'roundBox': AmmoFacts(
    'pistol',
    fits: _gPistol,
    rounds: 40,
    state: 'shut',
    swap: 'roundBoxOpen',
  ),
  'roundBoxOpen': AmmoFacts(
    'pistol',
    fits: _gPistol,
    rounds: 40,
    state: 'open',
    swap: 'roundBox',
  ),
  'shellBox': AmmoFacts(
    'shell',
    fits: _gShotgun,
    rounds: 25,
    state: 'shut',
    swap: 'shellBoxOpen',
  ),
  'shellBoxOpen': AmmoFacts(
    'shell',
    fits: _gShotgun,
    rounds: 25,
    state: 'open',
    swap: 'shellBox',
  ),
  'ammoTin': AmmoFacts('rifle', state: 'shut', swap: 'ammoTinOpen'),
  'ammoTinOpen': AmmoFacts('rifle', state: 'open', swap: 'ammoTin'),
  'ammoCase': AmmoFacts(
    'pistol',
    fits: _gPistol,
    state: 'shut',
    swap: 'ammoCaseOpen',
  ),
  'ammoCaseOpen': AmmoFacts(
    'pistol',
    fits: _gPistol,
    state: 'open',
    swap: 'ammoCase',
  ),
  'ammoCrate': AmmoFacts('mixed', state: 'shut', swap: 'ammoCrateOpen'),
  'ammoCrateOpen': AmmoFacts('mixed', state: 'open', swap: 'ammoCrate'),
  'brassPile': AmmoFacts('mixed', state: 'spent'),
  'hullPile': AmmoFacts('shell', state: 'spent'),
  'bulletPile': AmmoFacts('bullet'),
  'roundPile': AmmoFacts('pistol', fits: _gPistol, rounds: 18, state: 'live'),
};

// ------------------------------------------------------------ rounds

/// A round's form: its case (radius, height from its base) and its bullet
/// from the case's mouth up.
class RoundForm {
  const RoundForm(this.casing, this.bullet, {this.flatNose = false});
  final List<P2> casing, bullet;
  final bool flatNose;
  double get radius => casing.map((p) => p.$1).reduce(math.max);
  double get mouth => casing.last.$2;
  double get length => bullet.last.$2;

  /// Whether the case's [i]th band is the groove above its rim.
  bool groove(int i) => i > 0 && casing[i + 1].$2 < 0.0045;

  /// The case as it is made in a heap: its groove left out.
  List<P2> get plainCasing => [
    for (final (i, p) in casing.indexed)
      if (i == 0 || p.$2 >= 0.0045 || casing[1].$1 > casing.last.$1 * 1.15) p,
  ];
}

const pistolForm = RoundForm(
  [
    (0.0062, 0),
    (0.0062, 0.0011),
    (0.0053, 0.0016),
    (0.0053, 0.0026),
    (0.0062, 0.0032),
    (0.0061, 0.0205),
  ],
  [(0.0055, 0.0207), (0.0053, 0.025), (0.0038, 0.0292), (0.0014, 0.0312)],
);

const revolverForm = RoundForm(
  [
    (0.0079, 0),
    (0.0079, 0.0015),
    (0.0066, 0.0019),
    (0.0066, 0.0125),
    (0.0066, 0.0285),
  ],
  // (A shoulder, then a cone cut off flat.)
  [(0.0061, 0.0287), (0.006, 0.0315), (0.0049, 0.0317), (0.0036, 0.039)],
  flatNose: true,
);

const smgForm = RoundForm(
  [
    (0.0062, 0),
    (0.0062, 0.0011),
    (0.0053, 0.0016),
    (0.0053, 0.0026),
    (0.0062, 0.0032),
    (0.006, 0.0215),
    (0.0044, 0.0252),
    (0.0044, 0.0285),
  ],
  [(0.0039, 0.0287), (0.0038, 0.033), (0.0022, 0.0385), (0, 0.0415)],
);

/// The rifle round's case (the `cartridge` in Repairs & supplies).
const rifleForm = RoundForm(
  [
    (0.00648, 0),
    (0.00648, 0.0018),
    (0.0054, 0.0028),
    (0.006, 0.0043),
    (0.006, 0.0398),
    (0.0041, 0.0454),
    (0.0041, 0.0511),
  ],
  [(0.0037, 0.0582), (0.0022, 0.0667), (0, 0.071)],
);

Tex _baseArt(PlainBuild b, int brass, {bool struck = false}) => b.art(
  'brass',
  brass,
  16,
  16,
  (a) {
    a.ring(8, 8, 7.5, 1, shade(brass, 0.6));
    a.disc(8, 8, 2.8, mix(brass, _steel, 0.6));
    a.ring(8, 8, 2.8, 1, shade(brass, 0.5));
    // (Where the pin hit it.)
    if (struck) a.disc(8, 8, 1.4, _soot);
  },
  edge: 'none',
  wearK: 0.4,
);

/// A live round standing on [o] along [axis].
void _round(
  PlainBuild b,
  Vector3 o,
  RoundForm f,
  int brass,
  int bullet, {
  Vector3? axis,
  int sides = 8,
  int? tip,
  bool end = true,
}) {
  final cs = b.mat('brass', brass, w: 16, h: 16, edge: 'none');
  final dk = b.mat('brass', shade(brass, 0.62), w: 8, h: 8, edge: 'none');
  final bl = b.mat('brass', bullet, w: 16, h: 8, edge: 'none');
  final tp = tip == null || tip == bullet
      ? bl
      : b.mat('print', tip, w: 8, h: 8, edge: 'none');
  turned(
    b.s,
    o,
    f.casing,
    cs,
    axis: axis,
    sides: sides,
    bands: [
      for (var i = 0; i + 1 < f.casing.length; i++) f.groove(i) ? dk : cs,
    ],
    cap0: end ? _baseArt(b, brass) : null,
    end0: end,
    // (The case's own rim round the bullet.)
    end1: true,
    cap1: dk,
  );
  turned(
    b.s,
    o,
    f.bullet,
    bl,
    axis: axis,
    sides: sides,
    bands: [for (var i = 0; i + 2 < f.bullet.length; i++) bl, tp],
    cap1: tp,
    end0: false,
  );
}

/// An empty case on [o] along [axis]: hollow, its mouth sooty.
void _casing(
  PlainBuild b,
  Vector3 o,
  RoundForm f,
  int brass, {
  Vector3? axis,
  int sides = 8,
  bool fine = true,
}) {
  final cs = b.art('brass', brass, 16, 24, (a) {
    // (Soot at its mouth.)
    a.rect(0, 0, 16, 2, _soot, a: 0.55);
    a.rect(0, 2, 16, 2, _soot, a: 0.25);
  }, edge: 'none');
  final plain = b.mat('brass', brass, w: 16, h: 16, edge: 'none');
  final dk = b.mat('brass', shade(brass, 0.62), w: 8, h: 8, edge: 'none');
  final inside = b.mat('flat', _dark, w: 8, h: 8, edge: 'none');
  final shape = fine ? f.casing : f.plainCasing;
  turned(
    b.s,
    o,
    shape,
    cs,
    axis: axis,
    sides: sides,
    bands: [
      for (var i = 0; i + 2 < shape.length; i++)
        fine && f.groove(i) ? dk : plain,
      cs,
    ],
    cap0: _baseArt(b, brass, struck: true),
    end1: false,
  );
  final (r, h) = f.casing.last;
  turned(
    b.s,
    o,
    [(r, h), (r * 0.8, h), (r * 0.8, h * (fine ? 0.45 : 0.72))],
    inside,
    axis: axis,
    sides: sides,
    bands: [dk, inside],
    cap1: inside,
    end0: false,
  );
}

void _standing(PlainBuild b, RoundForm f) {
  final c = b.c;
  _round(b, Vector3.zero(), f, c[0], c[1], tip: c[2]);
  b.hold = v3(0, f.length * 0.35, 0);
  b.holdRadius = f.radius;
  b.points['tip'] = v3(0, f.length, 0);
  b.points['primer'] = Vector3.zero();
}

/// A case on its side, its mouth to +X.
void _lying(PlainBuild b, RoundForm f) {
  final r = f.radius;
  final at = v3(-f.mouth / 2, r, 0);
  _casing(b, at, f, b.c[0], axis: v3(1, 0, 0));
  b.hold = v3(0, r, 0);
  b.holdRadius = f.radius;
  b.points['mouth'] = v3(f.mouth / 2, r, 0);
  b.points['primer'] = at;
}

// ------------------------------------------------------------ shells

const _shellR = 0.0102, _shellRim = 0.0112;

/// A live shell on [o] along [axis] (its crimp up).
void _shellOn(
  PlainBuild b,
  Vector3 o,
  int hull,
  int brass, {
  Vector3? axis,
  int sides = 8,
}) {
  final metal = b.mat('brass', brass, w: 16, h: 8, edge: 'none');
  final body = b.art('plastic', hull, 32, 24, (a) {
    a.rect(0, 9, 32, 1, shade(hull, 0.75));
    a.print(5, 12, 18, 3, shade(hull, 0.4), gap: 3);
  }, edge: 'none');
  turned(
    b.s,
    o,
    const [
      (_shellRim, 0),
      (_shellRim, 0.0018),
      (_shellR, 0.0026),
      (_shellR, 0.016),
    ],
    metal,
    axis: axis,
    sides: sides,
    cap0: _baseArt(b, brass),
    end1: false,
  );
  turned(
    b.s,
    o,
    const [(_shellR, 0.016), (_shellR, 0.058), (_shellR - 0.0022, 0.0605)],
    body,
    axis: axis,
    sides: sides,
    end0: false,
    cap1: b.art(
      'plastic',
      hull,
      16,
      16,
      (a) {
        // (The star its end is folded into.)
        for (var i = 0; i < 8; i++) {
          final t = i * math.pi / 4;
          a.line(
            8,
            8,
            8 + 7 * math.cos(t),
            8 + 7 * math.sin(t),
            i.isEven ? shade(hull, 0.5) : mix(hull, 0xFFFFFFFF, 0.3),
          );
        }
        a.disc(8, 8, 1.5, shade(hull, 0.4));
      },
      edge: 'none',
      wearK: 0.3,
    ),
  );
}

/// A fired shell on [o] along [axis]: longer (its crimp has opened out),
/// hollow, a ragged sooty mouth.
void _hullOn(
  PlainBuild b,
  Vector3 o,
  int hull,
  int brass, {
  Vector3? axis,
  int sides = 8,
  bool fine = true,
}) {
  final metal = b.mat('brass', brass, w: 16, h: 8, edge: 'none');
  final body = b.art('plastic', hull, 48, 32, (a) {
    a.rect(0, 0, 48, 2, _soot, a: 0.6);
    a.rect(0, 2, 48, 3, _soot, a: 0.25);
    // (The crimp's old creases.)
    for (var x = 3; x < 48; x += 8) {
      a.rect(x, 0, 1, 7, shade(hull, 0.6));
    }
    a.rect(0, 18, 48, 1, shade(hull, 0.75));
    a.print(8, 22, 20, 2, _white, gap: 3);
  }, edge: 'none');
  final inside = b.mat('flat', _dark, w: 8, h: 8, edge: 'none');
  final lip = b.mat('plastic', shade(hull, 0.7), w: 8, h: 8, edge: 'none');
  turned(
    b.s,
    o,
    fine
        ? const [
            (_shellRim, 0),
            (_shellRim, 0.0018),
            (_shellR, 0.0026),
            (_shellR, 0.016),
          ]
        : const [(_shellRim, 0), (_shellR, 0.0026), (_shellR, 0.016)],
    metal,
    axis: axis,
    sides: sides,
    cap0: _baseArt(b, brass, struck: true),
    end1: false,
  );
  turned(
    b.s,
    o,
    const [(_shellR, 0.016), (_shellR, 0.06), (_shellR + 0.0006, 0.066)],
    body,
    axis: axis,
    sides: sides,
    end0: false,
    end1: false,
  );
  turned(
    b.s,
    o,
    const [
      (_shellR + 0.0006, 0.066),
      (_shellR - 0.0014, 0.066),
      (_shellR - 0.0014, 0.034),
    ],
    inside,
    axis: axis,
    sides: sides,
    bands: [lip, inside],
    end0: false,
    cap1: inside,
  );
}

void _shotgunHull(PlainBuild b) {
  const r = _shellRim;
  final at = v3(-0.033, r, 0);
  _hullOn(b, at, b.c[0], b.c[1], axis: v3(1, 0, 0), sides: 10);
  b.hold = v3(0, r, 0);
  b.holdRadius = _shellR;
  b.points['mouth'] = v3(0.033, r, 0);
  b.points['primer'] = at;
}

// ------------------------------------------------------------ bullets

const _bulletForm = <P2>[
  (0.0052, 0),
  (0.0056, 0.0012),
  (0.0056, 0.0078),
  (0.0046, 0.0122),
  (0.0026, 0.0153),
  (0, 0.0168),
];

void _bulletOn(
  PlainBuild b,
  Vector3 o,
  int color, {
  Vector3? axis,
  int sides = 8,
}) {
  final body = b.art(
    'metal',
    color,
    24,
    24,
    (a) {
      // (Two greased grooves round its foot.)
      a.rect(0, 17, 24, 1, shade(color, 0.6));
      a.rect(0, 20, 24, 1, shade(color, 0.6));
    },
    edge: 'none',
    wearK: 0.3,
  );
  turned(b.s, o, _bulletForm, body, axis: axis, sides: sides);
}

void _leadBullet(PlainBuild b) {
  const r = 0.0056;
  _bulletOn(b, v3(-0.0084, r, 0), b.c[0], axis: v3(1, 0, 0));
  b.hold = v3(0, r, 0);
  b.holdRadius = r;
  b.points['tip'] = v3(0.0084, r, 0);
}

// ------------------------------------------------------------ heaps

/// A thing in a heap: where its middle is, the way it lies.
typedef _Fallen = ({Vector3 mid, Vector3 along});

/// The nearest two stretches (from [p], [p] + [d]; [q], [q] + [e]) come.
double _apart(Vector3 p, Vector3 d, Vector3 q, Vector3 e) {
  final r = p - q;
  final a = d.dot(d), c = e.dot(e), f = e.dot(r);
  double s, t;
  if (a < 1e-12 && c < 1e-12) return r.length;
  if (a < 1e-12) {
    s = 0;
    t = (f / c).clamp(0.0, 1.0);
  } else {
    final k = d.dot(r);
    if (c < 1e-12) {
      t = 0;
      s = (-k / a).clamp(0.0, 1.0);
    } else {
      final g = d.dot(e), den = a * c - g * g;
      s = den > 1e-14 ? ((g * f - k * c) / den).clamp(0.0, 1.0) : 0.0;
      t = (g * s + f) / c;
      if (t < 0) {
        t = 0;
        s = (-k / a).clamp(0.0, 1.0);
      } else if (t > 1) {
        t = 1;
        s = ((g - k) / a).clamp(0.0, 1.0);
      }
    }
  }
  return ((p + d * s) - (q + e * t)).length;
}

/// [count] things [length] long and [r] thick let fall one after the
/// other inside [spread] of the middle: each lies on the ground or on
/// those under it, never in them.
List<({Vector3 mid, Vector3 along})> heap(
  int count,
  double length,
  double r,
  double spread, {
  int seed = 1,
}) {
  final rnd = math.Random(seed);
  // (Round things are balls; long ones have flat ends.)
  final half = length < r * 2.01 ? 0.0 : length / 2;
  final out = <_Fallen>[];
  double floorOf(Vector3 a) =>
      half == 0 ? r : r * math.sqrt(1 - a.y * a.y) + (a.y * half).abs();
  bool clear(Vector3 mid, Vector3 a) => out.every(
    (o) =>
        _apart(
          mid - a * half,
          a * (half * 2),
          o.mid - o.along * half,
          o.along * (half * 2),
        ) >=
        r * 2.02,
  );
  for (var i = 0; i < count; i++) {
    _Fallen? best;
    var score = double.infinity;
    for (var tries = 0; tries < 60; tries++) {
      final turn = rnd.nextDouble() * 2 * math.pi;
      final out_ = math.sqrt(rnd.nextDouble()) * spread;
      final yaw = rnd.nextDouble() * 2 * math.pi;
      final tip = half == 0 || i < count ~/ 3
          ? 0.0
          : (rnd.nextDouble() - 0.5) * 1.1;
      final a = Vector3(
        math.cos(yaw) * math.cos(tip),
        math.sin(tip),
        math.sin(yaw) * math.cos(tip),
      );
      Vector3 at(double y) =>
          Vector3(math.cos(turn) * out_, y, math.sin(turn) * out_);
      // (Down from above, till it lies on something.)
      final floor = floorOf(a);
      var y = floor;
      if (!clear(at(y), a)) {
        var hi = floor + r * 24;
        while (hi - r * 0.5 > floor && clear(at(hi - r * 0.5), a)) {
          hi -= r * 0.5;
        }
        var lo = math.max(floor, hi - r * 0.5);
        for (var k = 0; k < 8; k++) {
          final m = (lo + hi) / 2;
          if (clear(at(m), a)) {
            hi = m;
          } else {
            lo = m;
          }
        }
        y = hi;
      }
      final s = y + out_ * 0.18;
      if (s < score) {
        score = s;
        best = (mid: at(y), along: a);
      }
    }
    out.add(best!);
  }
  return out;
}

void _pileBase(PlainBuild b, List<_Fallen> all) {
  // (Over its own middle.)
  final top = all.reduce((a, c) => a.mid.y > c.mid.y ? a : c);
  b.hold = top.mid;
  b.holdRadius = 0.02;
  b.game['pieces'] = all.length;
}

void _buckshot(PlainBuild b) {
  const r = 0.0042;
  final all = heap(9, r * 2, r, 0.013, seed: 5);
  final lead = b.art(
    'metal',
    b.c[0],
    16,
    16,
    (a) {
      a.disc(5, 5, 2, mix(b.c[0], 0xFFFFFFFF, 0.35));
    },
    edge: 'none',
    wearK: 1,
  );
  for (final f in all) {
    orb(b.s, f.mid, r, lead, sides: 6, bands: 4);
  }
  _pileBase(b, all);
}

void _brassPile(PlainBuild b) {
  final c = b.c;
  final all = heap(22, 0.0285, 0.0079, 0.05, seed: 11);
  for (final (i, f) in all.indexed) {
    // (Mostly the pistol's, some of the revolver's.)
    final form = i % 4 == 0 ? revolverForm : pistolForm;
    _casing(
      b,
      f.mid - f.along * (form.mouth / 2),
      form,
      i % 5 == 2 ? c[1] : c[0],
      axis: f.along,
      sides: 6,
      fine: false,
    );
  }
  _pileBase(b, all);
}

void _hullPile(PlainBuild b) {
  final c = b.c;
  final all = heap(14, 0.066, 0.0112, 0.075, seed: 4);
  for (final (i, f) in all.indexed) {
    _hullOn(
      b,
      f.mid - f.along * 0.033,
      c[i % 3 == 1 ? 1 : 0],
      c[2],
      axis: f.along,
      sides: 6,
      fine: false,
    );
  }
  _pileBase(b, all);
}

void _roundPile(PlainBuild b) {
  final c = b.c;
  final all = heap(18, pistolForm.length, 0.0062, 0.036, seed: 21);
  for (final f in all) {
    _round(
      b,
      f.mid - f.along * (pistolForm.length / 2),
      _farPistol,
      c[0],
      c[1],
      axis: f.along,
      sides: 6,
      tip: c[2],
    );
  }
  _pileBase(b, all);
}

/// The pistol's round as it is made in a heap.
const _farPistol = RoundForm(
  [(0.0062, 0), (0.0062, 0.0014), (0.0056, 0.0032), (0.0061, 0.0205)],
  [(0.0055, 0.0207), (0.0051, 0.0256), (0.0014, 0.0312)],
);

void _bulletPile(PlainBuild b) {
  final c = b.c;
  final all = heap(20, 0.0168, 0.0056, 0.03, seed: 8);
  for (final (i, f) in all.indexed) {
    _bulletOn(
      b,
      f.mid - f.along * 0.0084,
      i % 4 == 1 ? c[1] : c[0],
      axis: f.along,
      sides: 6,
    );
  }
  _pileBase(b, all);
}

// ------------------------------------------------------------ magazines

/// The pistol's magazine on its side: its foot to -X, its rounds out of
/// the +X end, bullets to the back (-Z).
void _pistolMagazine(PlainBuild b, bool full) {
  final c = b.c;
  const t = 0.022, x0 = -0.05, x1 = 0.046, w = 0.038;
  Tex face(bool top) => b.art('metal', c[0], 72, 32, (a) {
    a.rect(0, 5, 72, 1, shade(c[0], 0.62));
    a.rect(0, 6, 72, 1, mix(c[0], 0xFFFFFFFF, 0.25));
    a.rect(0, 26, 72, 1, shade(c[0], 0.62));
    if (!top) return;
    // (A row of windows: brass behind them while it is full.)
    for (var i = 0; i < 5; i++) {
      final x = 12 + i * 11;
      a.disc(x, 16, 3.4, shade(c[0], 0.5));
      a.disc(x, 16, 2.5, full ? c[2] : _dark);
      if (full) a.px(x - 1, 14, mix(c[2], 0xFFFFFFFF, 0.6));
    }
  });
  final wall = b.mat('metal', shade(c[0], 0.85), w: 24, h: 16);
  final mouth = b.art('metal', c[0], 24, 16, (a) {
    a.rect(2, 3, 20, 10, _dark, as: 'flat');
    // (What pushes the rounds up.)
    if (!full) a.rect(3, 4, 18, 8, c[1], as: 'plastic');
  });
  extrude(
    b.s,
    const [(x0, -w / 2), (x1, -w / 2), (x1, w / 2), (x0, w / 2)],
    const [(0, 0.96), (0.002, 1), (t - 0.002, 1), (t, 0.96)],
    frameUp(v3(0, 0.002, 0)),
    side: wall,
    sides: [wall, mouth, wall, wall],
    cap0: face(false),
    cap1: face(true),
  );
  // (Its foot, wider all round.)
  extrude(
    b.s,
    const [
      (x0 - 0.0125, -w / 2 - 0.006),
      (x0 - 0.0005, -w / 2 - 0.004),
      (x0 - 0.0005, w / 2 + 0.004),
      (x0 - 0.0125, w / 2 + 0.002),
    ],
    const [(0, 0.94), (0.002, 1), (t + 0.002, 1), (t + 0.004, 0.94)],
    frameUp(),
    side: b.mat('plastic', shade(c[1], 0.85), w: 16, h: 8),
    cap0: b.mat('plastic', c[1], w: 12, h: 32),
    cap1: b.mat('plastic', c[1], w: 12, h: 32),
  );
  _lips(b, x1, 0.002, t, w, c[0]);
  if (full) {
    _round(
      b,
      v3(x1 + 0.0072, 0.002 + t / 2, 0.0145),
      pistolForm,
      c[2],
      c[3],
      axis: v3(0, 0, -1),
    );
  }
  b.hold = v3(-0.01, t / 2, 0);
  b.holdRadius = w / 2;
  b.points['mouth'] = v3(x1, 0.002 + t / 2, 0);
  b.points['foot'] = v3(x0 - 0.0125, 0.002 + t / 2, 0);
}

/// The two lips that keep the rounds in, at the end [x] of a magazine
/// [t] thick lying at [y].
void _lips(PlainBuild b, double x, double y, double t, double w, int color) {
  final m = b.mat('metal', shade(color, 0.92), w: 16, h: 8);
  for (final (a, c) in [(y, y + 0.002), (y + t - 0.002, y + t)]) {
    pbox(b.s, v3(x + 0.0003, a, -w * 0.2), v3(x + 0.0075, c, w * 0.46), m);
  }
}

/// The small machine gun's curved magazine on its side, its foot to -X.
void _smgMagazine(PlainBuild b, bool full) {
  final c = b.c;
  const n = 0.105, t = 0.025;
  // (The gun's own curve: k down it from its mouth, s ahead; laid along
  // X with its middle over the origin.)
  P2 bent(double k, double s) =>
      (0.05 - k * n + s * 0.32 * k, 0.012 - (s + 0.34 * n * k * k));
  final front = [for (var i = 0; i <= 4; i++) bent(i / 4, 0.018)];
  final back = [for (var i = 0; i <= 4; i++) bent(i / 4, -0.017)];
  final shape = [...back, ...front.reversed];
  Tex face() => b.art('metal', c[0], 80, 48, (a) {
    // (Two pressed ribs down its curve; a slot shows the rounds.)
    var x0 = double.infinity, x1 = -x0, y0 = x0, y1 = -x0;
    for (final (x, y) in shape) {
      x0 = math.min(x0, x);
      x1 = math.max(x1, x);
      y0 = math.min(y0, y);
      y1 = math.max(y1, y);
    }
    (double, double) px(P2 p) =>
        ((p.$1 - x0) / (x1 - x0) * 80, (1 - (p.$2 - y0) / (y1 - y0)) * 48);
    void rib(double s, int col, double from, double to) {
      for (var i = 0; i < 40; i++) {
        final k0 = from + (to - from) * i / 40;
        final k1 = from + (to - from) * (i + 1) / 40;
        final p = px(bent(k0, s)), q = px(bent(k1, s));
        a.line(p.$1, p.$2, q.$1, q.$2, col);
      }
    }

    for (final s in [-0.011, 0.012]) {
      rib(s, shade(c[0], 0.6), 0.06, 0.92);
      rib(s + 0.0008, mix(c[0], 0xFFFFFFFF, 0.25), 0.06, 0.92);
    }
    for (var i = 0; i < 6; i++) {
      final (x, y) = px(bent(0.14 + i * 0.13, 0));
      a.disc(x, y, 3.6, shade(c[0], 0.5));
      a.disc(x, y, 2.7, full ? c[2] : _dark);
      if (full) a.px(x.round() - 1, y.round() - 2, mix(c[2], 0xFFFFFFFF, 0.6));
    }
  });
  final wall = b.mat('metal', shade(c[0], 0.85), w: 24, h: 16);
  final mouth = b.art('metal', c[0], 24, 16, (a) {
    a.rect(2, 3, 20, 10, _dark, as: 'flat');
    if (!full) a.rect(3, 4, 18, 8, c[1], as: 'plastic');
  });
  extrude(
    b.s,
    shape,
    const [(0, 1), (t, 1)],
    frameUp(v3(0, 0.002, 0)),
    side: wall,
    sides: [for (var i = 0; i < 9; i++) wall, mouth],
    cap0: face(),
    cap1: face(),
  );
  final foot = [
    bent(1.005, -0.0195),
    bent(1.005, 0.0205),
    bent(1.075, 0.0205),
    bent(1.075, -0.0195),
  ];
  extrude(
    b.s,
    foot,
    const [(0, 1), (t + 0.004, 1)],
    frameUp(),
    side: b.mat('plastic', shade(c[1], 0.85), w: 16, h: 8),
    cap0: b.mat('plastic', c[1], w: 12, h: 32),
    cap1: b.mat('plastic', c[1], w: 12, h: 32),
  );
  const x1 = 0.05, z = -0.012;
  final m = b.mat('metal', shade(c[0], 0.92), w: 16, h: 8);
  for (final (a, d) in [(0.002, 0.004), (t, t + 0.002)]) {
    pbox(b.s, v3(x1 + 0.0003, a, z - 0.007), v3(x1 + 0.0075, d, z + 0.016), m);
  }
  if (full) {
    _round(
      b,
      v3(x1 + 0.0072, 0.002 + t / 2, z + 0.0165),
      smgForm,
      c[2],
      c[3],
      axis: v3(0, 0, -1),
    );
  }
  b.hold = v3(-0.01, 0.002 + t / 2, 0);
  b.holdRadius = 0.0175;
  b.points['mouth'] = v3(x1, 0.002 + t / 2, z);
  b.points['foot'] = v3(x1 - n * 1.07, 0.002 + t / 2, 0.012 - 0.34 * n);
}

/// The sci-fi rifle's cell, standing as it goes in: contacts up.
void _energyCell(PlainBuild b, bool full) {
  final c = b.c;
  const h = 0.062, d = 0.018;
  final glow = full ? c[1] : mix(shade(c[1], 0.32), _dark, 0.35);
  Tex face() => b.art('metal', c[0], 48, 64, (a) {
    a.frame(4, 5, 40, 54, shade(c[0], 0.6));
    for (var i = 0; i < 4; i++) {
      final y = 12 + i * 11;
      a.rect(9, y, 30, 7, shade(c[0], 0.4), as: 'flat');
      // (Spent, one last bar flickers low.)
      final lit = full || i == 3;
      final g = full ? glow : (lit ? 0xFFE8304E : glow);
      a.rect(10, y + 1, full || !lit ? 28 : 8, 5, g, as: 'flat');
      if (!full && lit) a.rect(18, y + 1, 20, 5, glow, as: 'flat');
      if (full) {
        a.rect(10, y + 2, 28, 2, mix(glow, 0xFFFFFFFF, 0.65), as: 'flat');
      }
    }
  });
  final wall = b.art('metal', shade(c[0], 0.85), 24, 32, (a) {
    a.rect(0, 14, 24, 4, shade(c[2], 0.95), as: 'plastic');
  });
  extrude(
    b.s,
    const [(-0.0205, 0), (0.0205, 0), (0.025, h), (-0.025, h)],
    const [(-d, 0.88), (-d + 0.005, 1), (d - 0.005, 1), (d, 0.88)],
    frameFwd(),
    about: (0, h / 2),
    side: wall,
    cap0: face(),
    cap1: face(),
  );
  // (Bottom kept flat on the ground: its foot plate.)
  final brass = b.mat('brass', c[3], w: 8, h: 8);
  for (final s in const [-1, 1]) {
    pbox(
      b.s,
      v3(s * 0.011 - 0.005, h + 0.0002, -0.006),
      v3(s * 0.011 + 0.005, h + 0.0045, 0.006),
      brass,
    );
  }
  b.hold = v3(0, h * 0.45, 0);
  b.holdRadius = d;
  b.points['mouth'] = v3(0, h, 0);
  b.game['glows'] = full;
  if (full) b.game['glowColour'] = _hex(c[1]);
}

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Six rounds in a ring, points up, on the loader's knob.
void _speedLoader(PlainBuild b, bool full) {
  final c = b.c;
  const ring = 0.0185, foot = 0.013, top = 0.024;
  turned(
    b.s,
    Vector3.zero(),
    const [(0.0125, 0), (0.0135, 0.002), (0.0135, 0.009), (0.01, foot)],
    b.art('metal', c[1], 48, 16, (a) {
      // (Milled, to turn with the fingers.)
      for (var x = 0; x < 48; x += 4) {
        a.rect(x, 2, 2, 10, shade(c[1], 0.62));
      }
    }, edge: 'v'),
    sides: 12,
    end1: false,
  );
  turned(
    b.s,
    Vector3.zero(),
    const [
      (0.01, foot),
      (0.027, foot),
      (0.028, 0.0145),
      (0.028, 0.0225),
      (0.0265, top),
    ],
    b.mat('plastic', c[0], w: 24, h: 24),
    sides: 12,
    end0: false,
    cap1: b.art('plastic', c[0], 48, 48, (a) {
      a.disc(24, 24, 5, shade(c[0], 0.7));
      a.disc(24, 24, 3, c[1]);
      for (var i = 0; i < 6; i++) {
        final t = i * math.pi / 3 + math.pi / 6;
        const k = 24 / 0.0265;
        final x = 24 + math.sin(t) * ring * k, y = 24 + math.cos(t) * ring * k;
        a.disc(x, y, 7.6, shade(c[0], 0.55));
        a.disc(x, y, 6.6, _dark);
      }
    }, edge: 'none'),
  );
  if (full) {
    for (var i = 0; i < 6; i++) {
      final t = i * math.pi / 3 + math.pi / 6;
      _round(
        b,
        v3(math.sin(t) * ring, top + 0.0002, math.cos(t) * ring),
        revolverForm,
        c[2],
        c[3],
        end: false,
      );
    }
  }
  b.hold = v3(0, 0.018, 0);
  b.holdRadius = 0.027;
  b.points['knob'] = Vector3.zero();
  b.points['tips'] = v3(0, top + revolverForm.length, 0);
}

/// Six shells in loops on a card of webbing, lying on its back.
void _shellHolder(PlainBuild b) {
  final c = b.c;
  const pitch = 0.0262, n = 6, w = pitch * n + 0.012, d = 0.05, y0 = 0.004;
  final cloth = b.art('canvas', c[2], 96, 32, (a) {
    a.frame(2, 2, 92, 28, mix(c[2], 0xFFFFFFFF, 0.3));
  });
  pbox(
    b.s,
    v3(-w / 2, 0, -d / 2),
    v3(w / 2, y0, d / 2),
    b.mat('canvas', shade(c[2], 0.8), w: 24, h: 8),
    top: cloth,
    bottom: b.mat('canvas', shade(c[2], 0.7), w: 24, h: 16),
  );
  final loop = b.mat('nylon', mix(c[2], 0xFFFFFFFF, 0.16), w: 24, h: 16);
  const r = _shellRim, cy = y0 + r + 0.0004;
  P2 arc(double rad, int k) {
    final a = math.pi * k / 6;
    return (-rad * math.cos(a), math.sin(a) * rad);
  }

  for (var i = 0; i < n; i++) {
    final x = (i - (n - 1) / 2) * pitch;
    // (Every shell the same way up, one shoved further in.)
    final slip = i == 2 ? -0.004 : 0.0;
    _shellOn(b, v3(x, cy, 0.03 + slip), c[0], c[1], axis: v3(0, 0, -1));
    extrude(
      b.s,
      [
        (-0.0128, y0 + 0.0002 - cy),
        for (var k = 0; k <= 6; k++) arc(0.0128, k),
        (0.0128, y0 + 0.0002 - cy),
        (0.0114, y0 + 0.0002 - cy),
        for (var k = 6; k >= 0; k--) arc(0.0114, k),
        (-0.0114, y0 + 0.0002 - cy),
      ],
      const [(-0.012, 1), (0.012, 1)],
      frameFwd(v3(x, cy, 0)),
      side: loop,
    );
  }
  b.hold = v3(0, y0 / 2, 0);
  b.holdRadius = d / 2;
}

// ------------------------------------------------------------ card boxes

/// A card box of rounds standing in rows: how it is laid out.
class BoxSize {
  const BoxSize(this.across, this.deep, this.pitch, this.h, this.shells);
  final int across, deep;
  final double pitch, h;
  final bool shells;
  int get count => across * deep;
  double get w => across * pitch + 0.006;
  double get d => deep * pitch + 0.006;
}

const roundBoxSize = BoxSize(8, 5, 0.0136, 0.036, false);
const shellBoxSize = BoxSize(5, 5, 0.0236, 0.066, true);

/// The two rounds' pictures on a box: [shells] or bullets.
void _rounds(PlainArt a, int x, int y, bool shells, int body, int metal) {
  for (var i = 0; i < 3; i++) {
    final q = x + i * 9;
    if (shells) {
      a.rect(q, y, 6, 11, body, as: 'print');
      a.rect(q, y + 11, 6, 4, metal, as: 'print');
      a.rect(q + 1, y - 1, 4, 1, shade(body, 0.7), as: 'print');
    } else {
      a.rect(q, y + 5, 6, 10, metal, as: 'print');
      a.rect(q + 1, y + 1, 4, 4, body, as: 'print');
      a.rect(q + 2, y, 2, 1, body, as: 'print');
    }
  }
}

/// How a card box is printed ([PlainWay.c]'s fifth): the looks of real
/// ones, with no maker on any of them.
void _boxPrint(PlainArt a, PlainBuild b, BoxSize z, {bool top = false}) {
  final c = b.c, w = a.w, h = a.h;
  final n = '${z.count}';
  final word = z.shells ? 'SHELLS' : 'ROUNDS';
  final card = c[0], ink = c[1];
  void round(int x, int y) => _rounds(a, x, y, z.shells, c[3], c[2]);
  switch (c[4]) {
    case 0:
      // (Pale, washing into a full colour foot with the number in it.)
      for (var y = h * 2 ~/ 5; y < h; y++) {
        final k = ((y - h * 0.4) / (h * 0.22)).clamp(0.0, 1.0);
        a.rect(0, y, w, 1, ink, a: k);
      }
      a.text(word, w * 0.42, h * 0.24, _ink, pw: 2, ph: top ? 2 : 1);
      a.print(6, (h * 0.72).round(), w ~/ 2 - 6, 2, card, gap: 3);
      a.text(n, w - 13, h * 0.76, card, pw: 2, ph: 2);
    case 1:
      // (Two halves: a mark on the dark one, the number on the bright.)
      final half = (w * 0.4).round();
      a.rect(0, 0, half, h, ink);
      final r = math.min(half, h) * 0.32;
      a.ring(half / 2, h / 2, r, 1.6, card);
      a.disc(half / 2, h / 2, r * 0.38, card);
      a.text(n, (half + w) / 2, h * 0.34, ink, pw: 3, ph: 2);
      a.rect(half + 5, (h * 0.56).round(), w - half - 10, 1, ink);
      a.text(word, (half + w) / 2, h * 0.76, ink);
    case 2:
      // (One deep colour, a bright lip, letters across it.)
      a.rect(0, 0, w, 2, ink);
      a.rect(0, h - 2, w, 2, ink);
      a.text(word, w / 2, h * 0.36, ink, pw: 2, ph: 2);
      a.print(w ~/ 4, (h * 0.68).round(), w ~/ 2, 2, ink, gap: 3);
    case 3:
      // (A bright label pasted over a dark box.)
      final m = w ~/ 9;
      a.mat(m, 0, w - 2 * m, h - (top ? 0 : 5), 'paper', ink);
      a.text(n, w / 2, h * 0.32, _white, pw: 4, ph: top ? 4 : 2);
      a.text(word, w / 2, h * (top ? 0.72 : 0.64), _white);
    default:
      // (Plain, a second colour's chip with the number, small print.)
      a.text(word, w * 0.42, h * 0.3, _white, pw: 2, ph: top ? 2 : 1);
      a.rect(5, (h * 0.56).round(), w ~/ 3, h ~/ 4 + 1, ink);
      a.text(n, 5 + w / 6, h * 0.56 + (h ~/ 4 + 1) / 2, _ink);
      a.print(w ~/ 2, (h * 0.58).round(), w ~/ 2 - 6, 3, _white, gap: 3);
  }
  if (top && c[4] != 3 && c[4] != 1) {
    round(w - 31, h ~/ 2 - 7);
  }
}

/// c: card, ink, brass, bullet or hull, how it is printed.
void _cardBox(PlainBuild b, BoxSize z, bool open) {
  final c = b.c;
  final w = z.w, d = z.d, h = z.h;
  Tex lid() => b.art(
    'board',
    c[0],
    88,
    z.shells ? 72 : 48,
    (a) => _boxPrint(a, b, z, top: true),
    wearK: 1.2,
  );
  Tex wall(int px, {bool end = false}) => b.art(
    'board',
    c[4] == 0 && end ? c[1] : c[0],
    px,
    z.shells ? 40 : 26,
    (a) {
      if (!end) return _boxPrint(a, b, z);
      a.text(
        '${z.count}',
        px / 2,
        a.h / 2,
        switch (c[4]) {
          0 => c[0],
          4 => _white,
          _ => c[1],
        },
        pw: 2,
        ph: 2,
      );
    },
    wearK: 1.2,
  );
  final long = wall(80), end = wall(48, end: true);
  if (!open) {
    pbox(
      b.s,
      v3(-w / 2, 0, -d / 2),
      v3(w / 2, h, d / 2),
      long,
      top: lid(),
      bottom: b.mat('board', shade(c[0], 0.85)),
      left: end,
      right: end,
    );
    b.hold = v3(0, h / 2, 0);
    b.holdRadius = math.min(d, 0.07) / 2;
    return;
  }
  const t = 0.0012;
  final tray = z.shells ? h - 0.012 : h - 0.008;
  final raw = b.mat('board', mix(c[0], 0xFFB89A6A, 0.6), w: 24, h: 16);
  extrude(
    b.s,
    [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)],
    [(0, 1), (h, 1)],
    frameUp(),
    hole: [
      (-w / 2 + t, -d / 2 + t),
      (w / 2 - t, -d / 2 + t),
      (w / 2 - t, d / 2 - t),
      (-w / 2 + t, d / 2 - t),
    ],
    side: long,
    sides: [long, end, long, end],
    holeSide: raw,
    cap1: raw,
    cap0: raw,
  );
  // (The tray the rounds stand in, a dark hole round each.)
  final face = b.art('board', shade(c[0], 0.6), 64, 48, (a) {
    for (var i = 0; i < z.across; i++) {
      for (var j = 0; j < z.deep; j++) {
        final x = (i + 0.5) / z.across * 60 + 2;
        final y = (j + 0.5) / z.deep * 45 + 1.5;
        a.disc(x, y, 60 / z.across * 0.52, shade(c[0], 0.3));
      }
    }
  }, wearK: 0.4);
  pbox(
    b.s,
    v3(-w / 2 + t * 1.5, t, -d / 2 + t * 1.5),
    v3(w / 2 - t * 1.5, tray, d / 2 - t * 1.5),
    raw,
    top: face,
  );
  final base = _baseArt(b, c[2]);
  final side = b.mat('brass', c[2], w: 8, h: 8, edge: 'none');
  final r = z.pitch * 0.45;
  for (var i = 0; i < z.across; i++) {
    for (var j = 0; j < z.deep; j++) {
      // (Two are gone from a corner.)
      if (j == z.deep - 1 && i >= z.across - 2) continue;
      turned(
        b.s,
        v3(
          (i - (z.across - 1) / 2) * z.pitch,
          tray + 0.0002,
          (j - (z.deep - 1) / 2) * z.pitch,
        ),
        [(r, 0), (r, z.shells ? 0.006 : 0.004)],
        side,
        sides: z.shells ? 8 : 6,
        end0: false,
        cap1: base,
      );
    }
  }
  // (The lid folded back over its hinge, its tuck flap at the top.)
  final inner = b.mat('board', mix(c[0], 0xFFB89A6A, 0.6), w: 32, h: 24);
  placed(b.s, xf(at: v3(0, h, -d / 2 - 0.0008), rx: -0.38), () {
    pbox(
      b.s,
      v3(-w / 2, 0, -t),
      v3(w / 2, d, 0),
      inner,
      front: inner,
      back: lid(),
    );
  });
  final up = xf(at: v3(0, h, -d / 2 - 0.0008), rx: -0.38)(v3(0, d + 0.0004, 0));
  placed(b.s, xf(at: up, rx: 0.5), () {
    pbox(b.s, v3(-w / 2 + 0.004, 0, -t), v3(w / 2 - 0.004, h * 0.34, 0), inner);
  });
  b.hold = v3(0, h / 2, 0);
  b.holdRadius = math.min(d, 0.07) / 2;
  b.game['rounds'] = z.count - 2;
}

// ------------------------------------------------------------ tins, crates

/// A steel ammo tin: a lid that lifts at one end, a wire catch, a folding
/// handle. c: paint, stencil, trim, brass, bullet.
void _tin(PlainBuild b, bool open) {
  final c = b.c;
  const w = 0.28, d = 0.144, h = 0.166, lidH = 0.022;
  final sideArt = b.art('paint', c[0], 96, 56, (a) {
    a.frame(7, 9, 82, 40, shade(c[0], 0.66));
    a.frame(8, 10, 80, 38, mix(c[0], 0xFFFFFFFF, 0.22));
    a.rect(0, 2, 96, 1, shade(c[0], 0.6));
    a.text('ROUNDS', 48, 22, c[1], pw: 2, ph: 2);
    a.print(20, 33, 56, 3, c[1], gap: 3);
  });
  final endArt = b.art('paint', c[0], 48, 56, (a) {
    a.frame(6, 9, 36, 40, shade(c[0], 0.66));
    a.stripes(6, 40, 36, 7, c[1], period: 8, on: 4);
  });
  final low = b.mat('paint', shade(c[0], 0.6), w: 24, h: 16);
  if (!open) {
    pbox(
      b.s,
      v3(-w / 2, 0, -d / 2),
      v3(w / 2, h, d / 2),
      sideArt,
      left: endArt,
      right: endArt,
      bottom: low,
    );
  } else {
    const t = 0.003;
    final inside = b.mat('paint', shade(c[0], 0.5), w: 32, h: 24);
    extrude(
      b.s,
      const [
        (-w / 2, -d / 2),
        (w / 2, -d / 2),
        (w / 2, d / 2),
        (-w / 2, d / 2),
      ],
      const [(0, 1), (h, 1)],
      frameUp(),
      hole: const [
        (-w / 2 + t, -d / 2 + t),
        (w / 2 - t, -d / 2 + t),
        (w / 2 - t, d / 2 - t),
        (-w / 2 + t, d / 2 - t),
      ],
      side: sideArt,
      sides: [sideArt, endArt, sideArt, endArt],
      holeSide: inside,
      cap1: b.mat('paint', shade(c[0], 0.8), w: 16, h: 16),
      cap0: low,
    );
    // (Rifle rounds lying side by side on those under them.)
    const y = 0.112, pitch = 0.0138, n = 19;
    pbox(
      b.s,
      v3(-w / 2 + t + 0.001, 0.001, -d / 2 + t + 0.001),
      v3(w / 2 - t - 0.001, y, d / 2 - t - 0.001),
      inside,
      top: b.mat('brass', shade(c[3], 0.4), w: 32, h: 24),
    );
    const slim = RoundForm(
      [(0.0063, 0), (0.0062, 0.074), (0.0043, 0.083), (0.0043, 0.092)],
      [(0.004, 0.0921), (0.0024, 0.112), (0, 0.118)],
    );
    final cs = b.mat('brass', c[3], w: 16, h: 16, edge: 'none');
    final bl = b.mat('brass', c[4], w: 16, h: 8, edge: 'none');
    final base = _baseArt(b, c[3]);
    for (var i = 0; i < n; i++) {
      final flip = i.isOdd ? -1.0 : 1.0;
      final o = v3(
        (i - (n - 1) / 2) * pitch,
        y + 0.0064 + (i % 3 == 1 ? 0.0014 : 0),
        flip * 0.06,
      );
      final axis = v3(0, 0, -flip);
      turned(
        b.s,
        o,
        slim.casing,
        cs,
        axis: axis,
        sides: 6,
        cap0: base,
        end1: false,
      );
      turned(
        b.s,
        o,
        [slim.casing.last, ...slim.bullet.skip(1)],
        bl,
        axis: axis,
        sides: 6,
        end0: false,
      );
    }
  }
  final roof = b.art('paint', c[0], 96, 48, (a) {
    a.frame(5, 5, 86, 38, shade(c[0], 0.66));
    a.frame(6, 6, 84, 36, mix(c[0], 0xFFFFFFFF, 0.22));
    a.rect(20, 8, 56, 4, c[2]);
    a.rect(20, 36, 56, 4, c[2]);
  });
  final rim = b.mat('paint', shade(c[0], 0.9), w: 48, h: 8);
  final wire = b.mat('metal', _steel, w: 16, h: 8, edge: 'none');
  // The lid, from its hinge at -X.
  void lid() {
    pbox(
      b.s,
      v3(0, 0.0005, -d / 2 - 0.003),
      v3(w + 0.006, lidH, d / 2 + 0.003),
      rim,
      top: roof,
      bottom: b.mat('rubber', _ink, w: 24, h: 16),
    );
    // (The handle, folded down on it.)
    pipe(
      b.s,
      [
        v3(w * 0.28, lidH, 0),
        v3(w * 0.28, lidH + 0.011, 0),
        v3(w * 0.34, lidH + 0.018, 0),
        v3(w * 0.68, lidH + 0.018, 0),
        v3(w * 0.74, lidH + 0.011, 0),
        v3(w * 0.74, lidH, 0),
      ],
      0.0055,
      wire,
      sides: 6,
      normal: v3(0, 0, 1),
    );
  }

  if (!open) {
    placed(b.s, xf(at: v3(-w / 2 - 0.003, h, 0)), lid);
  } else {
    placed(b.s, xf(at: v3(-w / 2 - 0.0012, h + 0.0008, 0), rz: 1.83), lid);
  }
  // (Its catch, on the +X end.)
  pbox(
    b.s,
    v3(w / 2 + 0.0004, 0.075, -0.024),
    v3(w / 2 + 0.006, open ? 0.12 : 0.158, 0.024),
    b.art('metal', c[2], 24, 24, (a) {
      a.rect(5, 5, 14, 14, shade(c[2], 0.55));
    }),
  );
  b.hold = v3(0, open ? h / 2 : h + lidH + 0.018, 0);
  b.holdRadius = open ? d / 2 : 0.012;
  if (!open) b.points['handle'] = v3(0, h + lidH + 0.018, 0);
  b.points['catch'] = v3(w / 2 + 0.006, 0.12, 0);
}

/// A moulded plastic case, wider at its shoulders, a ribbed collar under
/// the lid, a big catch at one end. c: plastic, stencil, catch, brass,
/// bullet.
void _case(PlainBuild b, bool open) {
  final c = b.c;
  const w0 = 0.27, w1 = 0.3, d0 = 0.13, d1 = 0.155, h = 0.175;
  final art = b.art('plastic', c[0], 96, 56, (a) {
    // (The collar's teeth, a round stencil on the front.)
    a.rect(0, 0, 96, 6, shade(c[0], 0.72));
    for (var x = 4; x < 96; x += 12) {
      for (var k = 0; k < 6; k++) {
        a.rect(x + k ~/ 2, 6 + k, 8 - k, 1, shade(c[0], 0.6));
      }
    }
    a.disc(48, 34, 13, c[1]);
    a.disc(48, 34, 11, c[0]);
    a.disc(48, 34, 8, c[1]);
    a.disc(48, 34, 5.5, c[0]);
    a.disc(48, 34, 2.5, c[1]);
  });
  final end = b.art('plastic', c[0], 48, 56, (a) {
    a.rect(0, 0, 48, 6, shade(c[0], 0.72));
    a.frame(8, 14, 32, 34, shade(c[0], 0.7));
    a.frame(9, 15, 30, 32, mix(c[0], 0xFFFFFFFF, 0.2));
  });
  final low = b.mat('plastic', shade(c[0], 0.6), w: 24, h: 16);
  // (Four walls leaning out, the foot, the shoulder's rim.)
  Vector3 at(int x, int z, bool top) =>
      v3(x * (top ? w1 : w0) / 2, top ? h : 0, z * (top ? d1 : d0) / 2);
  void wall(Vector3 tl, Vector3 tr, Vector3 br, Vector3 bl, Tex t) {
    final q = [tl, tr, br, bl];
    const uv = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)];
    b.s.face(q, (p) {
      final (u, v) = uv[q.indexOf(p)];
      return t.at(u, v);
    }, inside: v3(0, h / 2, 0));
  }

  wall(at(-1, 1, true), at(1, 1, true), at(1, 1, false), at(-1, 1, false), art);
  wall(
    at(1, -1, true),
    at(-1, -1, true),
    at(-1, -1, false),
    at(1, -1, false),
    art,
  );
  wall(at(1, 1, true), at(1, -1, true), at(1, -1, false), at(1, 1, false), end);
  wall(
    at(-1, -1, true),
    at(-1, 1, true),
    at(-1, 1, false),
    at(-1, -1, false),
    end,
  );
  wall(
    at(-1, 1, false),
    at(1, 1, false),
    at(1, -1, false),
    at(-1, -1, false),
    low,
  );
  final rim = b.mat('plastic', shade(c[0], 0.85), w: 48, h: 8);
  const rw = w1 + 0.016, rd = d1 + 0.016;
  if (!open) {
    pbox(b.s, v3(-rw / 2, h, -rd / 2), v3(rw / 2, h + 0.012, rd / 2), rim);
  } else {
    const t = 0.012;
    extrude(
      b.s,
      const [
        (-rw / 2, -rd / 2),
        (rw / 2, -rd / 2),
        (rw / 2, rd / 2),
        (-rw / 2, rd / 2),
      ],
      const [(h, 1), (h + 0.012, 1)],
      frameUp(),
      hole: const [
        (-rw / 2 + t, -rd / 2 + t),
        (rw / 2 - t, -rd / 2 + t),
        (rw / 2 - t, rd / 2 - t),
        (-rw / 2 + t, rd / 2 - t),
      ],
      side: rim,
    );
    // (Loose rounds to the brim, a bed of them painted, some on it.)
    const top = h + 0.0015;
    final bed = b.art(
      'brass',
      shade(c[3], 0.45),
      96,
      56,
      (a) {
        final r = math.Random(3);
        for (var i = 0; i < 130; i++) {
          final x = r.nextInt(96), y = r.nextInt(56);
          final t = r.nextDouble() * math.pi;
          final dx = math.cos(t), dy = math.sin(t);
          for (var k = -4; k <= 4; k++) {
            final col = k > 2 ? c[4] : c[3];
            final px = x + dx * k, py = y + dy * k;
            a.disc(px + 0.5, py + 0.5, 1.3, shade(col, 0.72));
            a.px(px.round(), (py - 0.6).round(), mix(col, 0xFFFFFFFF, 0.3));
          }
        }
      },
      edge: 'none',
      wearK: 0.2,
    );
    pbox(
      b.s,
      v3(-rw / 2 + t + 0.0006, h - 0.004, -rd / 2 + t + 0.0006),
      v3(rw / 2 - t - 0.0006, top, rd / 2 - t - 0.0006),
      low,
      top: bed,
    );
    for (final f in heap(11, pistolForm.length, 0.0062, 0.052, seed: 2)) {
      _round(
        b,
        v3(f.mid.x * 1.8, f.mid.y + top + 0.0004, f.mid.z) -
            f.along * (pistolForm.length / 2),
        _farPistol,
        c[3],
        c[4],
        axis: f.along,
        sides: 6,
      );
    }
  }
  final roof = b.art('plastic', c[0], 96, 48, (a) {
    a.frame(10, 9, 76, 30, shade(c[0], 0.7));
    a.frame(11, 10, 74, 28, mix(c[0], 0xFFFFFFFF, 0.2));
    a.text('AMMO', 48, 24, c[1], pw: 3, ph: 3);
  });
  // The lid, from its hinge at the back: a rim, then a sloped dome.
  void lid() {
    const y0 = 0.0005, y1 = 0.012, y2 = 0.032, z1 = rd;
    extrude(
      b.s,
      const [(-rw / 2, 0), (rw / 2, 0), (rw / 2, -z1), (-rw / 2, -z1)],
      const [(y0, 1), (y1, 1), (y1 + 0.0005, 0.95), (y2, 0.84)],
      frameUp(),
      about: (0, -z1 / 2),
      side: rim,
      cap0: low,
      cap1: roof,
    );
  }

  placed(
    b.s,
    open
        ? xf(at: v3(0, h + 0.0125, -rd / 2 - 0.0012), rx: -1.9)
        : xf(at: v3(0, h + 0.012, -rd / 2)),
    lid,
  );
  // (The catch stands off the +X end, hooked over the rim.)
  pbox(
    b.s,
    v3(rw / 2 + 0.0004, h - 0.045, -0.03),
    v3(rw / 2 + 0.014, h + (open ? 0.006 : 0.022), 0.03),
    b.art('plastic', c[2], 24, 32, (a) {
      a.rect(4, 6, 16, 2, shade(c[2], 0.6));
      a.rect(4, 12, 16, 12, shade(c[2], 0.75));
    }),
  );
  b.hold = v3(0, h * 0.8, 0);
  b.holdRadius = d1 / 2;
  b.points['catch'] = v3(rw / 2 + 0.014, h, 0);
}

/// A plank crate with rope handles. c: wood, stencil, rope, box card, box
/// bands, a second box's card.
void _crate(PlainBuild b, bool open) {
  final c = b.c;
  const w = 0.5, d = 0.29, foot = 0.018, h = 0.22, lidT = 0.018;
  Tex planks(int pw, int ph, int n, [void Function(PlainArt a)? more]) =>
      b.art('wood', c[0], pw, ph, (a) {
        for (var i = 1; i < n; i++) {
          final y = (ph * i / n).round();
          a.rect(0, y - 1, pw, 1, shade(c[0], 0.45));
          a.rect(0, y, pw, 1, mix(c[0], 0xFFFFFFFF, 0.16));
        }
        more?.call(a);
      });
  final front = planks(112, 48, 3, (a) {
    a.text('AMMO', 56, 24, c[1], pw: 5, ph: 4);
    a.print(10, 38, 24, 2, c[1], gap: 3);
    a.stripes(84, 37, 20, 6, c[1], period: 6, on: 3);
  });
  final end = planks(56, 48, 3);
  final low = b.mat('wood', shade(c[0], 0.6), w: 32, h: 16);
  final raw = b.mat('wood', shade(c[0], 0.85), w: 32, h: 8);
  // (It stands on two runners.)
  for (final s in const [-1, 1]) {
    pbox(
      b.s,
      v3(s * 0.18 - 0.02, 0, -d / 2 + 0.004),
      v3(s * 0.18 + 0.02, foot - 0.0004, d / 2 - 0.004),
      raw,
    );
  }
  if (!open) {
    pbox(
      b.s,
      v3(-w / 2, foot, -d / 2),
      v3(w / 2, h, d / 2),
      front,
      left: end,
      right: end,
      bottom: low,
      top: low,
    );
  } else {
    const t = 0.014;
    final inside = planks(64, 32, 3);
    extrude(
      b.s,
      const [
        (-w / 2, -d / 2),
        (w / 2, -d / 2),
        (w / 2, d / 2),
        (-w / 2, d / 2),
      ],
      const [(foot, 1), (h, 1)],
      frameUp(),
      hole: const [
        (-w / 2 + t, -d / 2 + t),
        (w / 2 - t, -d / 2 + t),
        (w / 2 - t, d / 2 - t),
        (-w / 2 + t, d / 2 - t),
      ],
      side: front,
      sides: [front, end, front, end],
      holeSide: inside,
      cap1: raw,
      cap0: low,
    );
    // (Packed with card boxes, one taken out, on a floor of straw paper.)
    const floor = 0.13;
    pbox(
      b.s,
      v3(-w / 2 + t + 0.001, foot + 0.001, -d / 2 + t + 0.001),
      v3(w / 2 - t - 0.001, floor, d / 2 - t - 0.001),
      low,
      top: b.art('paper', 0xFFCDB182, 48, 32, (a) {
        for (var i = 0; i < 40; i++) {
          final x = (i * 37) % 48, y = (i * 23) % 32;
          a.line(x, y, x + (i % 7) - 3, y + (i % 5) - 2, 0xFF9A7A48);
        }
      }),
    );
    Tex box(int card, int band) => b.art('board', card, 40, 40, (a) {
      a.rect(0, 0, 40, 6, band);
      a.rect(0, 34, 40, 6, band);
      _rounds(a, 7, 12, card == c[5], c[1] == _white ? c[4] : band, 0xFFD9A93D);
      a.print(8, 29, 24, 1, band);
    });
    final faces = [box(c[3], c[4]), box(c[5], c[4])];
    final sides = [
      b.mat('board', c[3], w: 24, h: 16),
      b.mat('board', c[5], w: 24, h: 16),
    ];
    for (var i = 0; i < 4; i++) {
      for (var j = 0; j < 2; j++) {
        if (i == 3 && j == 1) continue;
        final k = (i ~/ 2) % 2;
        final x = (i - 1.5) * 0.114, z = (j - 0.5) * 0.126;
        final tall = 0.06 + (i == 1 && j == 0 ? 0.012 : 0);
        pbox(
          b.s,
          v3(x - 0.054, floor + 0.0004, z - 0.059),
          v3(x + 0.054, floor + tall, z + 0.059),
          sides[k],
          top: faces[k],
        );
      }
    }
  }
  final roof = planks(112, 64, 4, (a) {
    a.text('AMMO', 56, 33, c[1], pw: 4, ph: 3);
  });
  void lid() {
    pbox(
      b.s,
      v3(-w / 2 - 0.004, 0.0005, 0),
      v3(w / 2 + 0.004, lidT, d + 0.004),
      raw,
      top: roof,
      bottom: planks(64, 40, 4),
    );
    // (Two battens across it.)
    for (final s in const [-1, 1]) {
      pbox(
        b.s,
        v3(s * 0.19 - 0.018, lidT + 0.0004, 0.006),
        v3(s * 0.19 + 0.018, lidT + 0.012, d - 0.004),
        raw,
      );
    }
  }

  if (!open) {
    placed(b.s, xf(at: v3(0, h, -d / 2 - 0.002)), lid);
  } else {
    placed(b.s, xf(at: v3(0, h + 0.0008, -d / 2 - 0.0012), rx: -1.86), lid);
  }
  final rope = b.art('canvas', c[2], 16, 16, (a) {
    a.stripes(0, 0, 16, 16, shade(c[2], 0.6), period: 5, on: 2);
  }, edge: 'none');
  for (final s in const [-1.0, 1.0]) {
    pbox(
      b.s,
      v3(s > 0 ? w / 2 + 0.0004 : -w / 2 - 0.0124, 0.128, -0.08),
      v3(s > 0 ? w / 2 + 0.0124 : -w / 2 - 0.0004, 0.156, 0.08),
      raw,
    );
    pipe(
      b.s,
      [
        v3(s * (w / 2 + 0.0126), 0.142, -0.055),
        v3(s * (w / 2 + 0.024), 0.132, -0.05),
        v3(s * (w / 2 + 0.028), 0.104, -0.02),
        v3(s * (w / 2 + 0.028), 0.104, 0.02),
        v3(s * (w / 2 + 0.024), 0.132, 0.05),
        v3(s * (w / 2 + 0.0126), 0.142, 0.055),
      ],
      0.0065,
      rope,
      sides: 5,
    );
  }
  b.hold = v3(w / 2 + 0.028, 0.104, 0);
  b.holdRadius = 0.012;
  b.points['handleRight'] = v3(w / 2 + 0.028, 0.104, 0);
  b.points['handleLeft'] = v3(-w / 2 - 0.028, 0.104, 0);
}
