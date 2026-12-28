// Blood on a character: pictures that wrap any body and whatever it
// wears. They are laid out by the parts of a body (character_kit's
// BodyBloodMap gives every corner of a character its place in them, as a
// second set of texture coordinates), so the same pictures go on every
// character, every garment and both creators' bodies.
part of 'spatter.dart';

/// One part of a body in the pictures: its place ([x], [y], [w], [h],
/// texels). Across it runs once round the part in [around] texels
/// (the middle of those: the front, or the outside of an arm); past them
/// the start comes again, for the faces that lie over the join.
typedef BodyCell = ({int x, int y, int w, int h, int around});

/// A picture of blood on a body.
class BodyBlood {
  const BodyBlood._(this.id, this.label, this.note, this._paint);
  final String id, label, note;
  final void Function(_Body b) _paint;

  /// Its tones laid out by [cells] in a [size] texels square, to colour
  /// ([renderSpatter]) or tint ([spatterTint]).
  Spatter picture(Map<String, BodyCell> cells, int size) => Spatter._(
    'body_$id',
    SpatterGroup.splat,
    label,
    const ['character'],
    (p) {
      final body = _Body(p, cells);
      _paint(body);
      body.lay();
    },
    width: size,
    height: size,
    lay: 'on TEXCOORD_1',
  );
}

class _Body {
  _Body(this.to, this.cells);
  final _Pad to;
  final Map<String, BodyCell> cells;
  final _pads = <String, _Part>{};

  /// The parts it lies thin on.
  final sheer = <String>{};

  _Part part(String name) => _pads[name] ??= _Part(
    _Pad(
      cells[name]!.around * 3,
      cells[name]!.h,
      to.seed + name.hashFnv,
      false,
      even: true,
    ),
    cells[name]!,
  );

  /// The left and the right one.
  List<_Part> both(String name) => [part('${name}L'), part('${name}R')];

  /// Folds each part's three turns into one and lays it in its place.
  void lay() {
    for (final e in _pads.entries) {
      final c = e.value.cell, p = e.value.p;
      final thin = sheer.contains(e.key);
      if (thin) to.sheer ??= Uint8List(to.w * to.h);
      for (var y = 0; y < c.h; y++) {
        for (var x = 0; x < c.w; x++) {
          var v = 0.0;
          var hi = 0;
          for (var k = 0; k < 3; k++) {
            final i = y * p.w + x % c.around + k * c.around;
            if (p.t[i] > v) v = p.t[i];
            if (p.hi[i] != 0) hi = 1;
          }
          final o = (c.y + y) * to.w + c.x + x;
          to.t[o] = v;
          to.hi[o] = hi;
          if (thin) to.sheer![o] = 1;
        }
      }
    }
  }
}

extension on String {
  int get hashFnv {
    var h = 0x811C9DC5;
    for (final c in codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xFFFFFF;
    }
    return h;
  }
}

/// A part to paint on: places are shares of it, across (0.5 the front,
/// or the outside of an arm; 0 and 1 the back or the inside) and down.
class _Part {
  _Part(this.p, this.cell);
  final _Pad p;
  final BodyCell cell;
  double x(double u) => (1 + u) * cell.around;
  double y(double v) => v * cell.h;

  void splat(double u, double v, double r, {double k = 1.3, int drops = 14}) {
    p.blob(x(u), y(v), r, k: k, lump: 0.32, lobes: 7, shine: false);
    p.scatter(x(u), y(v), r * 3.2, drops, r0: 0.6, r1: math.max(1, r * 0.3));
  }

  void runs(double u, double v, double wide, int n, double long) {
    for (var i = 0; i < n; i++) {
      p.run(
        x(u + p.rnd(-0.5, 0.5) * wide),
        y(v),
        y(long) * p.rnd(0.3, 1),
        p.rnd(0.8, 1.5),
        wander: 1,
      );
    }
  }

  /// Drops flown onto it, most round ([u], [v]).
  void drops(double u, double v, double spread, int n, {double r = 1.8}) =>
      p.scatter(x(u), y(v), spread * cell.h, n, r0: 0.6, r1: r, power: 1.3);

  /// All of it from [v0] to [v1], ragged at its ends, thin in places.
  void soak(
    double v0,
    double v1, {
    double bare = 0.2,
    double u0 = 0,
    double u1 = 1,
  }) {
    final seed = p.seed + 77;
    final n = cell.around;
    for (var yy = 0; yy < cell.h; yy++) {
      for (var xx = 0; xx < n; xx++) {
        final v = yy / cell.h, u = (xx + 0.5) / n;
        // (Noise on a ring, so the two ends of a turn meet.)
        final a = 2 * _pi * u, rr = n / 2 / _pi;
        final cx = 60 + math.cos(a) * rr, cz = 60 + math.sin(a) * rr;
        double noise(double s, int k) =>
            0.5 * _noise(cx / s, yy / s, seed + k) +
            0.5 * _noise(cz / s, yy / s + 40, seed + k + 9);
        final rag = (noise(9, 1) - 0.5) * 0.36;
        if (v < v0 + rag || v > v1 + rag) continue;
        if (u0 > 0 || u1 < 1) {
          final side = (noise(7, 5) - 0.5) * 0.24;
          if (u < u0 + side || u > u1 + side) continue;
        }
        final m = 0.66 * noise(9, 3) + 0.34 * noise(3.4, 4);
        if (m < bare) continue;
        final i = yy * p.w + n + xx;
        final d = m < bare + 0.06 ? 0.5 : (m > 0.55 ? 1.75 : 1.1);
        if (d > p.t[i]) p.t[i] = d;
      }
    }
  }
}

void _handsBloody(_Body b) {
  for (final h in b.both('hand')) {
    h.soak(-0.2, 1.3, bare: 0.27);
  }
  for (final a in b.both('arm')) {
    a.soak(0.92, 1.3, bare: 0.3);
    a.drops(0.5, 0.86, 0.2, 16);
    for (var i = 0; i < 5; i++) {
      // (Up the sleeve: it ran back as the hands were raised.)
      a.p.line(
        a.x(0.1 + i * 0.2),
        a.y(1),
        a.x(0.12 + i * 0.2),
        a.y(a.p.rnd(0.7, 0.92)),
        1.3,
        0.7,
      );
    }
  }
}

/// A trickle on a face through [at] (across, down, half-width in texels),
/// over a thinner stain of itself.
void _trickle(_Part f, List<(double, double, double)> at, {double k = 1.1}) {
  final pts = [for (final (u, v, r) in at) (f.x(u), f.y(v), r)];
  f.p.path([for (final (x, y, r) in pts) (x, y, r + 0.7)], k: 0.3);
  f.p.path(pts, k: k);
}

/// Smeared thin over skin from one place to another, in strands [wide]
/// texels across all told.
void _smear(_Part f, double u0, double v0, double u1, double v1, double wide) {
  final p = f.p;
  final x0 = f.x(u0), y0 = f.y(v0), dx = f.x(u1) - x0, dy = f.y(v1) - y0;
  final l = math.sqrt(dx * dx + dy * dy);
  for (var i = 0; i < wide; i++) {
    final o = i - (wide - 1) / 2, sx = -dy / l * o, sy = dx / l * o;
    final from = p.rnd(0, 0.2), to = p.rnd(0.5, 1);
    p.line(
      x0 + sx + dx * from,
      y0 + sy + dy * from,
      x0 + sx + dx * to,
      y0 + sy + dy * to,
      0.7,
      0.3,
      p.rnd(0.2, 0.5),
    );
  }
}

/// A beaten face: a cut cheekbone smeared toward the ear, a split lip.
/// Nothing over the eyes.
void _faceBloody(_Body b) {
  b.sheer.add('head');
  final f = b.part('head');
  _smear(f, 0.56, 0.692, 0.645, 0.648, 6);
  _trickle(f, [(0.553, 0.686, 0.5), (0.572, 0.678, 1.2), (0.59, 0.667, 0.5)]);
  _trickle(f, [
    (0.572, 0.682, 0.9),
    (0.576, 0.725, 0.6),
    (0.57, 0.77, 0.7),
  ], k: 0.9);
  _trickle(f, [(0.474, 0.735, 1.1), (0.471, 0.77, 0.7), (0.477, 0.815, 0.8)]);
  f.p.scatter(f.x(0.6), f.y(0.725), 9, 9, r0: 0.5, r1: 0.9);
}

/// What a small damage leaves, one place each: what a fight in a game
/// usually wants.
const bodyDamages = <BodyBlood>[
  BodyBlood._(
    'shot_chest',
    'Shot, chest',
    'A bullet hole and a run or two',
    _shotChest,
  ),
  BodyBlood._(
    'shot_belly',
    'Shot, belly',
    'A bullet hole low in the front',
    _shotBelly,
  ),
  BodyBlood._(
    'shot_shoulder',
    'Shot, shoulder',
    'A bullet hole by the right shoulder',
    _shotShoulder,
  ),
  BodyBlood._(
    'shot_back',
    'Shot, back',
    'A bullet hole in the back',
    _shotBack,
  ),
  BodyBlood._(
    'shot_arm',
    'Shot, arm',
    'A bullet hole in the right upper arm',
    _shotArm,
  ),
  BodyBlood._(
    'shot_leg',
    'Shot, leg',
    'A bullet hole in the left thigh',
    _shotLeg,
  ),
  BodyBlood._(
    'shots',
    'Shot three times',
    'Three bullet holes across the front',
    _shots,
  ),
  BodyBlood._(
    'wiped_shirt',
    'Wiped on shirt',
    'Bloody fingers dragged down the shirt',
    _wipedShirt,
  ),
  BodyBlood._(
    'wiped_legs',
    'Wiped on trousers',
    'Both palms wiped down the thighs',
    _wipedLegs,
  ),
  BodyBlood._(
    'hand_print',
    'Hand print',
    'One hand pressed on the chest',
    _handPrint,
  ),
  BodyBlood._(
    'slash_chest',
    'Slashed chest',
    'One thin cut across the front',
    _slashChest,
  ),
  BodyBlood._(
    'stab_side',
    'Stabbed side',
    'A short cut in the side, running a little',
    _stabSide,
  ),
  BodyBlood._(
    'claw_chest',
    'Clawed chest',
    'Three cuts side by side',
    _clawChest,
  ),
  BodyBlood._('cut_arm', 'Cut arm', 'One cut on the left fore arm', _cutArm),
  BodyBlood._('cut_cheek', 'Cut cheek', 'A nick on the cheek', _cutCheek),
  BodyBlood._(
    'split_lip',
    'Split lip',
    'At the corner of the mouth',
    _splitLip,
  ),
  BodyBlood._(
    'cough',
    'Coughed up',
    'On the chin, a few drops on the shirt',
    _cough,
  ),
  BodyBlood._('knuckles', 'Knuckles', 'Skinned from punching', _knuckles),
  BodyBlood._('knees', 'Skinned knees', 'Both knees grazed', _knees),
  BodyBlood._(
    'specks',
    'Specks',
    'Stood by when someone was hit: fine spots up one side',
    _specks,
  ),
];

/// Bigger ones, a place each.
const bodyPlaces = <BodyBlood>[
  BodyBlood._('hands', 'Hands', 'Both hands red, up to the wrists', _hands),
  BodyBlood._(
    'face',
    'Face',
    'A cut cheek, wiped at, and a split lip',
    _faceBloody,
  ),
  BodyBlood._(
    'head_wound',
    'Head wound',
    'Running down one side of the face from the hair, onto the shoulder',
    _headWound,
  ),
  BodyBlood._(
    'nose',
    'Bloody nose',
    'From one nostril, past the mouth to the chin',
    _nose,
  ),
  BodyBlood._('chest', 'Chest wound', 'Spreading from the chest', _chest),
  BodyBlood._('belly', 'Belly wound', 'Spreading from the belly', _belly),
  BodyBlood._('back', 'Back wound', 'Spreading from the back', _back),
  BodyBlood._('arms', 'Arms', 'Cut arms, running to the hands', _arms),
  BodyBlood._('legs', 'Legs', 'Cut legs, running to the shoes', _legs),
  BodyBlood._('feet', 'Feet', 'Walked through a pool', _feet),
];

/// Over the whole body, more and more of it.
const bodyCovers = <BodyBlood>[
  BodyBlood._('light', 'Light', 'A few drops and a small splat or two', _light),
  BodyBlood._(
    'medium',
    'Medium',
    'Splats over the front, spots on the face, bloody hands',
    _medium,
  ),
  BodyBlood._(
    'heavy',
    'Heavy',
    'The front soaked and running, arms and face splashed',
    _heavy,
  ),
  BodyBlood._(
    'drenched',
    'Drenched',
    'Head to foot, running off everything',
    _drenched,
  ),
];

/// Every one of them, the smallest first.
const bodyBloods = [...bodyDamages, ...bodyPlaces, ...bodyCovers];

void _light(_Body b) {
  final t = b.part('torso');
  t.splat(0.43, 0.24, 4.5);
  t.splat(0.6, 0.42, 3);
  t.drops(0.5, 0.32, 0.26, 34);
  b.part('head').drops(0.55, 0.6, 0.24, 12);
  for (final a in b.both('arm')) {
    a.drops(0.6, 0.7, 0.24, 11);
  }
  for (final h in b.both('hand')) {
    h.drops(0.5, 0.4, 0.4, 9);
  }
  for (final l in b.both('leg')) {
    l.drops(0.5, 0.25, 0.2, 9);
  }
}

void _medium(_Body b) {
  _light(b);
  final t = b.part('torso');
  t.splat(0.52, 0.3, 11, drops: 40);
  t.splat(0.38, 0.46, 7);
  t.splat(0.66, 0.2, 5);
  t.runs(0.52, 0.32, 0.12, 7, 0.24);
  t.drops(0.5, 0.34, 0.36, 70);
  final f = b.part('head');
  _faceBloody(b);
  f.drops(0.62, 0.62, 0.16, 10, r: 1.2);
  for (final a in b.both('arm')) {
    a.splat(0.5, 0.74, 6);
    a.runs(0.5, 0.76, 0.2, 3, 0.2);
    a.drops(0.5, 0.6, 0.4, 24);
  }
  for (final h in b.both('hand')) {
    h.soak(0.1, 1.3, bare: 0.4);
  }
  for (final l in b.both('leg')) {
    l.splat(0.5, 0.16, 6);
    l.runs(0.5, 0.18, 0.16, 3, 0.2);
    l.drops(0.5, 0.3, 0.3, 26);
  }
  for (final l in b.both('foot')) {
    l.drops(0.5, 0.5, 0.4, 12);
  }
}

void _heavy(_Body b) {
  _medium(b);
  final t = b.part('torso');
  t.soak(0.17, 0.56, bare: 0.3, u0: 0.27, u1: 0.73);
  t.runs(0.5, 0.52, 0.4, 16, 0.28);
  t.drops(0.5, 0.4, 0.5, 90);
  _headWound(b);
  for (final a in b.both('arm')) {
    a.soak(0.62, 1.3, bare: 0.33);
    a.runs(0.5, 0.4, 0.7, 6, 0.36);
  }
  _handsBloody(b);
  for (final l in b.both('leg')) {
    l.splat(0.46, 0.3, 9);
    l.runs(0.5, 0.06, 0.6, 11, 0.44);
    l.drops(0.5, 0.55, 0.4, 36);
  }
  for (final l in b.both('foot')) {
    l.splat(0.5, 0.4, 6);
    l.drops(0.5, 0.5, 0.5, 22);
  }
}

void _drenched(_Body b) {
  _heavy(b);
  b.part('torso')
    ..soak(-0.3, 0.8, bare: 0.36)
    ..runs(0.5, 0.78, 1, 26, 0.2);
  b.part('head')
    ..soak(-0.3, 0.36, bare: 0.42)
    ..runs(0.5, 0.3, 1, 24, 0.55);
  for (final a in b.both('arm')) {
    a.soak(-0.3, 1.3, bare: 0.38);
  }
  for (final l in b.both('leg')) {
    l
      ..soak(-0.3, 0.46, bare: 0.38)
      ..runs(0.5, 0.44, 1, 16, 0.5);
  }
  for (final l in b.both('foot')) {
    l.soak(-0.3, 1.3, bare: 0.45);
  }
}

void _hands(_Body b) => _handsBloody(b);

void _headWound(_Body b) {
  b.sheer.add('head');
  final f = b.part('head');
  // (Soaked into the hair over the temple, down past the outside of the
  // eye, along the cheek to the jaw.)
  for (var i = 0; i < 12; i++) {
    final u = f.p.rnd(0.575, 0.655), v = f.p.rnd(0.24, 0.32);
    f.p.line(
      f.x(u),
      f.y(v),
      f.x(u + f.p.rnd(-0.01, 0.01)),
      f.y(v + f.p.rnd(0.06, 0.14)),
      1.1,
      0.4,
      f.p.rnd(0.3, 0.75),
    );
  }
  _trickle(f, [(0.598, 0.375, 0.6), (0.614, 0.36, 1.6), (0.632, 0.37, 0.6)]);
  _trickle(f, [
    (0.614, 0.37, 1.5),
    (0.633, 0.46, 1.2),
    (0.634, 0.55, 1.2),
    (0.622, 0.64, 1),
    (0.606, 0.73, 1.1),
    (0.578, 0.82, 0.8),
    (0.57, 0.87, 1),
  ]);
  _trickle(f, [
    (0.628, 0.37, 0.9),
    (0.655, 0.48, 0.7),
    (0.658, 0.6, 0.6),
    (0.65, 0.7, 0.8),
  ], k: 0.9);
  _trickle(f, [(0.622, 0.64, 0.6), (0.602, 0.69, 0.5), (0.583, 0.74, 0.6)]);
  final t = b.part('torso');
  t.p.blob(t.x(0.6), t.y(0.1), 3.4, k: 1.2, lump: 0.35, shine: false);
  t.p.run(t.x(0.605), t.y(0.1), 11, 1.1);
  t.p.scatter(t.x(0.6), t.y(0.12), 11, 9, r0: 0.6, r1: 1.6);
}

void _nose(_Body b) {
  b.sheer.add('head');
  final f = b.part('head');
  // (From one nostril mostly, round the mouth to the chin; the lip under
  // it wiped.)
  _smear(f, 0.496, 0.697, 0.54, 0.69, 4);
  _trickle(f, [
    (0.509, 0.672, 0.8),
    (0.511, 0.7, 1.1),
    (0.521, 0.725, 0.8),
    (0.526, 0.76, 0.8),
    (0.521, 0.8, 0.7),
    (0.519, 0.835, 0.9),
  ]);
  _trickle(f, [(0.493, 0.675, 0.6), (0.491, 0.705, 0.8)], k: 0.9);
  final t = b.part('torso');
  t.drops(0.51, 0.16, 0.06, 7);
}

void _wound(_Part t, double u, double v) {
  t.p.blob(t.x(u), t.y(v), 17, k: 1.7, lump: 0.26, lobes: 7, shine: false);
  t.p.blob(t.x(u) + 4, t.y(v) + 13, 13, k: 1.3, lump: 0.3, shine: false);
  t.runs(u, v + 0.04, 0.13, 9, 0.36);
  t.drops(u, v, 0.2, 26);
}

void _chest(_Body b) => _wound(b.part('torso'), 0.56, 0.2);

void _belly(_Body b) {
  _wound(b.part('torso'), 0.47, 0.42);
  for (final l in b.both('leg')) {
    l.runs(0.5, 0, 0.3, 4, 0.3);
  }
  // (A hand held to it.)
  b.part('handR').soak(0.1, 1.3, bare: 0.3);
}

void _back(_Body b) => _wound(b.part('torso'), 1.02, 0.24);

void _arms(_Body b) {
  for (final (i, a) in b.both('arm').indexed) {
    for (var k = 0; k < 3; k++) {
      final v = 0.3 + k * 0.17 + i * 0.06;
      a.p.line(a.x(0.36), a.y(v), a.x(0.66), a.y(v + 0.05), 1.7, 1.1, 1.6);
      a.runs(0.5, v + 0.03, 0.26, 4, 0.34);
    }
    a.runs(0.5, 0.66, 0.4, 5, 0.34);
  }
  for (final h in b.both('hand')) {
    h.runs(0.5, 0, 0.8, 8, 0.9);
  }
}

void _legs(_Body b) {
  for (final (i, l) in b.both('leg').indexed) {
    l.splat(0.48, 0.3 + 0.14 * i, 8);
    l.p.line(
      l.x(0.36),
      l.y(0.28 + 0.14 * i),
      l.x(0.64),
      l.y(0.33 + 0.14 * i),
      2,
      1.3,
      1.6,
    );
    l.runs(0.5, 0.33 + 0.14 * i, 0.26, 8, 0.52);
  }
  for (final f in b.both('foot')) {
    f.drops(0.5, 0.7, 0.4, 16);
  }
}

void _feet(_Body b) {
  // (The sole and up its sides; across a foot the middle is its top.)
  for (final f in b.both('foot')) {
    f
      ..soak(-0.3, 1.3, bare: 0.24, u1: 0.26)
      ..soak(-0.3, 1.3, bare: 0.24, u0: 0.74)
      ..drops(0.5, 0.4, 0.6, 26);
  }
  for (final l in b.both('leg')) {
    l.drops(0.5, 0.95, 0.24, 26);
  }
}

/// A bullet's hole: dark in the middle, a ragged ring soaked in round it,
/// [n] thin runs and a few spots.
void _shot(_Part t, double u, double v, {double r = 5, int n = 2}) {
  final x = t.x(u), y = t.y(v);
  t.p.blob(x, y, r, k: 1.1, lump: 0.3, lobes: 7, shine: false);
  t.p.blob(x, y, r * 0.55, k: 2, lump: 0.2, shine: false);
  for (var i = 0; i < n; i++) {
    t.p.run(
      x + (i - (n - 1) / 2) * r * 0.9,
      y + r * 0.4,
      t.p.rnd(12, 30),
      1.3,
      wander: 0.8,
    );
  }
  t.p.scatter(x, y, r * 3, 9, r0: 0.6, r1: 1.4);
}

void _shotChest(_Body b) => _shot(b.part('torso'), 0.57, 0.24);
void _shotBelly(_Body b) => _shot(b.part('torso'), 0.46, 0.41);
void _shotShoulder(_Body b) => _shot(b.part('torso'), 0.615, 0.14);
void _shotBack(_Body b) => _shot(b.part('torso'), 1.05, 0.26);
void _shotArm(_Body b) => _shot(b.part('armR'), 0.5, 0.34, r: 4);
void _shotLeg(_Body b) => _shot(b.part('legL'), 0.5, 0.26, r: 4.5);
void _shots(_Body b) {
  final t = b.part('torso');
  _shot(t, 0.41, 0.23, r: 4.5);
  _shot(t, 0.56, 0.33);
  _shot(t, 0.47, 0.48, r: 4, n: 1);
}

/// Four fingers dragged from ([u], [v]) down [long] texels, leaning
/// [lean]: thick where they start, dry and broken where they leave.
void _wipe(_Part t, double u, double v, double long, double lean) {
  final p = t.p;
  for (var f = 0; f < 4; f++) {
    final x = t.x(u) + (f - 1.5) * 5.4, y = t.y(v) + const [4, 0, 1, 6][f];
    final l = long * p.rnd(0.75, 1);
    p.blob(x, y, 2.6, k: 1.3, lump: 0.15, sy: 1.3, shine: false);
    // (Bristly: several thin strands that stop one after another.)
    for (var s = 0; s < 5; s++) {
      final off = (s - 2) * 0.95, end = l * p.rnd(0.35, 1);
      p.line(x + off, y, x + off + lean * end, y + end, 0.75, 0.4, 0.8);
    }
  }
}

void _wipedShirt(_Body b) {
  final t = b.part('torso');
  _wipe(t, 0.41, 0.27, 52, 0.16);
  _wipe(t, 0.6, 0.35, 40, -0.12);
  b.part('handR').drops(0.5, 0.6, 0.3, 14);
  b.part('handL').drops(0.5, 0.6, 0.3, 14);
}

void _wipedLegs(_Body b) {
  for (final l in b.both('leg')) {
    _wipe(l, 0.52, 0.2, 46, 0.04);
  }
}

void _handPrint(_Body b) {
  final t = b.part('torso'), p = t.p;
  final x = t.x(0.45), y = t.y(0.36);
  p.blob(x, y, 7.6, k: 1.1, lump: 0.16, sy: 1.25, shine: false);
  for (var f = 0; f < 4; f++) {
    final a = -_pi / 2 + (f - 1.5) * 0.24;
    final long = const [20.0, 24.0, 23.0, 18.0][f];
    double fx(double d) => x + (f - 1.5) * 3.6 + math.cos(a) * d;
    double fy(double d) => y + math.sin(a) * d * 1.25;
    p.line(fx(8), fy(8), fx(long * 0.6), fy(long * 0.6), 1.9, 1.8, 1.1);
    p.blob(fx(long * 0.86), fy(long * 0.86), 2.1, sy: 1.3, shine: false);
  }
  p.line(x + 7, y + 1, x + 14, y - 8, 2.3, 1.9, 1.1);
  t.runs(0.45, 0.4, 0.06, 2, 0.1);
}

/// A thin cut from one place to another, [n] short runs off it.
void _slit(
  _Part t,
  double u0,
  double v0,
  double u1,
  double v1, {
  double r = 1.6,
  int n = 3,
  double long = 16,
}) {
  final p = t.p;
  double x(double f) => t.x(u0 + (u1 - u0) * f);
  double y(double f) => t.y(v0 + (v1 - v0) * f) + 3 * math.sin(f * _pi);
  p.path([
    for (var i = 0; i <= 8; i++)
      (x(i / 8), y(i / 8), math.max(0.4, r * math.sin((i + 0.6) / 9.2 * _pi))),
  ], k: 1.7);
  for (var i = 0; i < n; i++) {
    final f = (i + p.rnd(0.3, 0.8)) / n;
    p.run(x(f), y(f), long * p.rnd(0.4, 1), 1, wander: 0.6);
  }
  p.scatter(x(0.5), y(0.5), (x(1) - x(0)).abs() * 0.7, 7, r0: 0.6, r1: 1.2);
}

void _slashChest(_Body b) =>
    _slit(b.part('torso'), 0.35, 0.18, 0.64, 0.36, r: 2.2, n: 6);
void _stabSide(_Body b) =>
    _slit(b.part('torso'), 0.655, 0.4, 0.7, 0.42, r: 2.6, n: 3, long: 34);
void _clawChest(_Body b) {
  for (var i = 0; i < 3; i++) {
    final o = i * 0.055;
    _slit(b.part('torso'), 0.4 + o, 0.17 + o / 3, 0.5 + o, 0.36 + o / 3, n: 1);
  }
}

void _cutArm(_Body b) =>
    _slit(b.part('armL'), 0.4, 0.68, 0.62, 0.76, r: 1.8, n: 3);
void _cutCheek(_Body b) =>
    _slit(b.part('head'), 0.55, 0.665, 0.6, 0.635, r: 1.3, n: 1, long: 9);
void _splitLip(_Body b) {
  final f = b.part('head');
  f.p.blob(f.x(0.527), f.y(0.735), 1.8, k: 1.6, shine: false);
  f.p.run(f.x(0.53), f.y(0.74), 11, 1.1, wander: 0.5);
}

void _cough(_Body b) {
  final f = b.part('head');
  f.p.blob(f.x(0.5), f.y(0.75), 3.2, k: 1.2, lump: 0.3, sy: 0.7, shine: false);
  for (final (u, l) in [(0.485, 12.0), (0.505, 17.0), (0.52, 9.0)]) {
    f.p.run(f.x(u), f.y(0.75), l, 1.2, wander: 0.5);
  }
  f.p.scatter(f.x(0.5), f.y(0.8), 9, 9, r0: 0.6, r1: 1.2);
  b.part('torso').drops(0.5, 0.17, 0.09, 13);
}

void _knuckles(_Body b) {
  for (final h in b.both('hand')) {
    for (var i = 0; i < 4; i++) {
      h.p.blob(h.x(0.35 + i * 0.1), h.y(0.45), 4.4, k: 1.3, shine: false);
    }
    h.drops(0.5, 0.56, 0.2, 14);
  }
}

void _knees(_Body b) {
  for (final (i, l) in b.both('leg').indexed) {
    for (var k = 0; k < 9; k++) {
      final x = l.x(0.5) + l.p.rnd(-8, 8), y = l.y(0.5) + l.p.rnd(-7, 7);
      l.p.line(x, y, x + l.p.rnd(-1, 1), y + l.p.rnd(4, 9), 0.9, 0.5, 1.1);
    }
    l.p.scatter(l.x(0.5), l.y(0.5), 10, 12, r0: 0.6, r1: 1.7);
    if (i == 0) l.p.run(l.x(0.52), l.y(0.52), 22, 1.1);
  }
}

void _specks(_Body b) {
  b.part('torso').drops(0.6, 0.26, 0.24, 70, r: 2);
  b.part('head').drops(0.6, 0.6, 0.2, 24, r: 1.3);
  b.part('armR').drops(0.5, 0.5, 0.45, 40, r: 1.8);
}
