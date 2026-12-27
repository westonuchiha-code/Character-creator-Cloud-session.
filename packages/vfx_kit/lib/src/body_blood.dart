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

/// The levels, each on its own over the whole body, then the places.
const bodyBloodLevels = ['light', 'medium', 'heavy', 'drenched'];

class _Body {
  _Body(this.to, this.cells);
  final _Pad to;
  final Map<String, BodyCell> cells;
  final _pads = <String, _Part>{};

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

void _faceBloody(_Body b) {
  final f = b.part('head');
  f.splat(0.44, 0.52, 5.5, drops: 26);
  f.splat(0.575, 0.63, 3.6, drops: 16);
  f.p.spray(f.x(0.36), f.y(0.66), -0.5, 0.7, 60, 26, r1: 2.2);
  f.drops(0.5, 0.55, 0.32, 46);
  f.runs(0.44, 0.54, 0.05, 3, 0.24);
}

/// Every one of them.
const bodyBloods = <BodyBlood>[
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
  BodyBlood._('hands', 'Hands', 'Both hands red, up to the wrists', _hands),
  BodyBlood._('face', 'Face', 'Splashed across the face', _faceBloody),
  BodyBlood._(
    'head_wound',
    'Head wound',
    'Running down one side of the face from the hair, onto the shoulder',
    _headWound,
  ),
  BodyBlood._('nose', 'Bloody nose', 'From the nose, over the mouth', _nose),
  BodyBlood._('chest', 'Chest wound', 'Spreading from the chest', _chest),
  BodyBlood._('belly', 'Belly wound', 'Spreading from the belly', _belly),
  BodyBlood._('back', 'Back wound', 'Spreading from the back', _back),
  BodyBlood._('arms', 'Arms', 'Cut arms, running to the hands', _arms),
  BodyBlood._('legs', 'Legs', 'Cut legs, running to the shoes', _legs),
  BodyBlood._('feet', 'Feet', 'Walked through a pool', _feet),
];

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
  f.splat(0.42, 0.58, 3.4);
  f.drops(0.48, 0.6, 0.3, 26);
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
  final f = b.part('head');
  _faceBloody(b);
  f.runs(0.57, 0.62, 0.08, 3, 0.24);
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
  final f = b.part('head');
  f.splat(0.63, 0.2, 8, k: 1.6, drops: 8);
  f.runs(0.62, 0.22, 0.13, 9, 0.62);
  f.p.path([
    (f.x(0.62), f.y(0.22), 3.2),
    (f.x(0.6), f.y(0.45), 2.4),
    (f.x(0.61), f.y(0.7), 2),
    (f.x(0.6), f.y(0.98), 1.6),
  ], k: 1.4);
  final t = b.part('torso');
  t.splat(0.62, 0.1, 6);
  t.runs(0.62, 0.1, 0.1, 5, 0.16);
}

void _nose(_Body b) {
  final f = b.part('head');
  for (final s in [-1, 1]) {
    f.p.path([
      (f.x(0.5 + s * 0.008), f.y(0.62), 1.5),
      (f.x(0.5 + s * 0.013), f.y(0.7), 1.6),
      (f.x(0.5 + s * 0.02), f.y(0.82 + s * 0.03), 1),
    ], k: 1.3);
  }
  f.drops(0.5, 0.74, 0.07, 9, r: 1.2);
  b.part('torso').drops(0.5, 0.16, 0.08, 10);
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
