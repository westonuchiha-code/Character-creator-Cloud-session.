/// Soda as small decor: a few plain models ([sodaObjects]) with their
/// colour slots and colourways ([sodaSlots], [sodaColourways]:
/// colourways.dart reads them). A can (shut, open, crushed), a tall can,
/// six cans in their rings, a 12-pack box, a glass bottle with a crown
/// cap, a plastic half-litre bottle and a two-litre one.
///
/// Our own made-up drinks (soda_art.dart), never a real brand. Each
/// model's only options: its colourway and its second label (the swap:
/// FRUZZ's or HAVOX's picture instead of the first).
///
/// True sizes: a can is 66 × 122 mm (the tall one 168 mm), the glass
/// bottle 60 × 226 mm, the half litre 65 × 212 mm, the two litres
/// 108 × 332 mm, the box 400 × 134 × 124 mm. A bottle is a see-through
/// shell (the `clear` group), left out where the label goes round, with
/// the drink standing 3 mm inside it up to its fill line. Layers that lie over each other face apart
/// or stand at least 2 mm apart (no depth buffer: docs/MODEL_RULES.md);
/// the lying can rests on an edge, never a face; standing cans and the
/// box leave their hidden bottoms out.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agTop;
import 'catalogue.dart';
import 'colourways.dart';
import 'low_detail.dart';
import 'soda_art.dart' show caseFaces, caseNetH, caseNetW;

/// A colour picture's tint (it keeps its own colours).
const _pic = 0xFFFFFFFF;

/// A can's aluminium, a crown cap's gold.
const _alu = 0xFFC8CED8, _gold = 0xFFE0B848;

/// The six-pack's rings.
const _rings = 0xFFB4C6D0;

/// The drinks and each bottle's own pale tint; the plastic caps.
const _orangeade = 0xFFF08A1E, _glassTint = 0xFFD2ECDC;
const _grapeade = 0xFF7A2CA8, _petTint = 0xFFDCE8F2;
const _cola = 0xFF5A2A12, _petTint2 = 0xFFE0E6EE;
const _capYellow = 0xFFFFD21E, _capPink = 0xFFEE3A98;

/// A piece: its triangles, colour, picture (none: plain), the swapped
/// look's and its group.
class _Pc {
  _Pc(this.geo, this.colour, this.tex, {this.alt, this.group = 'body'});
  final AgGeo geo;
  final int colour;
  final String? tex;
  final String? alt;
  final String group;

  _Pc moved(Matrix4 m) =>
      _Pc(geo.moved(m), colour, tex, alt: alt, group: group);
}

void _add(ShapeKit k, List<_Pc> ps, [Matrix4? m]) {
  for (final p in ps) {
    if (p.geo.tris.isEmpty) continue;
    k.mesh(
      p.geo.build(m ?? Matrix4.identity()),
      p.colour,
      group: p.group,
      tex: p.tex,
      alt: p.alt,
      map: p.tex == null ? null : const TexMap.mesh(),
    );
  }
}

List<_Pc> _moved(List<_Pc> ps, Matrix4 m) => [for (final p in ps) p.moved(m)];

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

// ----------------------------------------------------------------- round

/// Round things stand along y, [_seg] sides round (8 in low detail:
/// low_detail.dart); a picture goes once round them, its start at -x, a
/// quarter of it facing the front (+z).
int get _seg => _lo ? 8 : 12;

/// Building in low detail: fewer sides, fewer rings, no small bits (a
/// can's tab, a cap's underside, a bottle's neck ring).
bool get _lo => buildingLowDetail;

/// A label's three panels: turned so the middle of one faces the front.
const _labelShift = 1 / 12;

/// A ring of a round thing: its height, its radius and the picture's v
/// there.
typedef _Ring = (double y, double r, double v);

/// How a ring at height y is squashed: its radius scaled along x and z,
/// and moved along z.
typedef _Bend = (double fx, double fz, double dz) Function(double y);

Vector3 _pt(double y, double r, double turn, _Bend? bend) {
  final t = 2 * math.pi * turn;
  var x = -math.cos(t) * r, z = math.sin(t) * r;
  if (bend != null) {
    final (fx, fz, dz) = bend(y);
    x *= fx;
    z = z * fz + dz;
  }
  return _v(x, y, z);
}

/// The skin through [rings]: going up it faces out, going down it faces
/// in; a flat step faces up going in, down going out. The picture goes
/// [reps] times round, starting [shift] of a turn on.
AgGeo _skin(
  List<_Ring> rings, {
  double reps = 1,
  double shift = 0,
  _Bend? bend,
}) {
  final g = AgGeo();
  for (var i = 0; i + 1 < rings.length; i++) {
    final (ya, ra, va) = rings[i];
    final (yb, rb, vb) = rings[i + 1];
    for (var k = 0; k < _seg; k++) {
      final t0 = k / _seg, t1 = (k + 1) / _seg;
      final tm = 2 * math.pi * (k + 0.5) / _seg;
      final rad = _v(-math.cos(tm), 0, math.sin(tm));
      final out = rad * (yb - ya) - _v(0, 1, 0) * (rb - ra);
      g.quad(
        _pt(ya, ra, t0, bend),
        _pt(ya, ra, t1, bend),
        _pt(yb, rb, t1, bend),
        _pt(yb, rb, t0, bend),
        (t0 * reps - shift, va),
        (t1 * reps - shift, va),
        (t1 * reps - shift, vb),
        (t0 * reps - shift, vb),
        out,
      );
    }
  }
  return g;
}

/// A flat end at [y], [r] across, facing up or down; its picture seen
/// from above, the front (+z) at its bottom.
AgGeo _disc(double y, double r, {bool up = true, _Bend? bend}) {
  final g = AgGeo();
  final c = _pt(y, 0, 0, bend);
  AgP uv(double turn, double k) {
    final t = 2 * math.pi * turn;
    return (0.5 - 0.5 * k * math.cos(t), 0.5 + 0.5 * k * math.sin(t));
  }

  for (var k = 0; k < _seg; k++) {
    final t0 = k / _seg, t1 = (k + 1) / _seg;
    g.tri(
      c,
      _pt(y, r, t0, bend),
      _pt(y, r, t1, bend),
      uv(0, 0),
      uv(t0, 1),
      uv(t1, 1),
      _v(0, up ? 1 : -1, 0),
    );
  }
  return g;
}

/// Rings from height [y0] to [y1] at [r], no further than [step] apart,
/// the picture's v from [v0] to [v1].
List<_Ring> _run(
  double y0,
  double y1,
  double r,
  double v0,
  double v1, {
  double step = 0.035,
}) {
  final n = math.max(1, ((y1 - y0).abs() / step).ceil());
  return [
    for (var i = 0; i <= n; i++)
      (y0 + (y1 - y0) * i / n, r, v0 + (v1 - v0) * i / n),
  ];
}

// ------------------------------------------------------------------ cans

/// A can's radius; how far its lid lies under its rim.
const _canR = 0.033, _lidDrop = 0.005;

/// Where a can's neck is as wide as the six-pack's rings: this far under
/// the rim, this radius.
const _ringDrop = 0.007, _ringR = 0.0287;

/// A slab from outline [o] (x, z; counter-clockwise from above), from
/// [y0] up to [y1], its top picture laid over (x0..x1, z0..z1) with +z
/// at the bottom; [bottom]: closed below too.
List<_Pc> _slab(
  List<AgP> o,
  double y0,
  double y1,
  (double, double, double, double) fit, {
  bool bottom = false,
}) {
  final (x0, x1, z0, z1) = fit;
  AgP uv(AgP p) => ((p.$1 - x0) / (x1 - x0), (p.$2 - z0) / (z1 - z0));
  var cx = 0.0, cz = 0.0;
  for (final p in o) {
    cx += p.$1 / o.length;
    cz += p.$2 / o.length;
  }
  final top = AgGeo(), side = AgGeo();
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    top.tri(
      _v(cx, y1, cz),
      _v(a.$1, y1, a.$2),
      _v(b.$1, y1, b.$2),
      uv((cx, cz)),
      uv(a),
      uv(b),
      _v(0, 1, 0),
    );
    if (bottom) {
      side.tri(
        _v(cx, y0, cz),
        _v(a.$1, y0, a.$2),
        _v(b.$1, y0, b.$2),
        (0.5, 0.1),
        (0.4, 0.2),
        (0.6, 0.2),
        _v(0, -1, 0),
      );
    }
    side.quad(
      _v(a.$1, y0, a.$2),
      _v(b.$1, y0, b.$2),
      _v(b.$1, y1, b.$2),
      _v(a.$1, y1, a.$2),
      (0.1, 0.4),
      (0.6, 0.4),
      (0.6, 0.3),
      (0.1, 0.3),
      _v((a.$1 + b.$1) / 2 - cx, 0, (a.$2 + b.$2) / 2 - cz),
    );
  }
  return [_Pc(top, _alu, 'sd_tab'), _Pc(side, _alu, 'sd_alu')];
}

/// A can's pull tab on a lid at [y]: lying flat over the scored mouth,
/// or ([up]) its ring lifted, its nose pushed in.
List<_Pc> _tab(double y, bool up) {
  const fit = (-0.007, 0.007, -0.015, 0.005);
  if (!up) {
    return _slab(
      const [
        (-0.004, 0.005),
        (0.004, 0.005),
        (0.007, 0.002),
        (0.007, -0.012),
        (0.004, -0.015),
        (-0.004, -0.015),
        (-0.007, -0.012),
        (-0.007, 0.002),
      ],
      y,
      y + 0.002,
      fit,
    );
  }
  final ring = _slab(
    const [
      (-0.007, 0),
      (0.007, 0),
      (0.007, -0.012),
      (0.004, -0.015),
      (-0.004, -0.015),
      (-0.007, -0.012),
    ],
    0,
    0.002,
    fit,
    bottom: true,
  );
  return _moved(
    ring,
    Matrix4.translation(_v(0, y, 0)) * Matrix4.rotationX(0.4),
  );
}

/// A can [hgt] tall standing on y = 0, its name to the front: the foot,
/// the printed wall, the neck, the rolled rim, the sunk lid and its tab;
/// [open]: the tab up, the mouth open; [bottom]: its stand ring and
/// dome too (a can that lies); [bend]: crushed.
List<_Pc> _can(
  double hgt,
  String label,
  String alt, {
  bool open = false,
  bool bottom = false,
  _Bend? bend,
}) {
  const r = _canR;
  final l1 = hgt - 0.018, lid = hgt - _lidDrop;
  _Pc metal(List<_Ring> rings) => _Pc(_skin(rings, bend: bend), _alu, 'sd_alu');
  if (_lo) {
    return [
      metal(const [(0, 0.025, 1), (0.009, r, 0.4)]),
      _Pc(
        _skin(
          _run(0.009, l1, r, 1, 0, step: bend == null ? 1 : 0.024),
          shift: _labelShift,
          bend: bend,
        ),
        _pic,
        label,
        alt: alt,
      ),
      metal([
        (l1, r, 1),
        (hgt - 0.012, 0.0315, 0.8),
        (hgt, 0.029, 0.2),
        (lid, 0.025, 0),
      ]),
      _Pc(_disc(lid, 0.025, bend: bend), _alu, open ? 'sd_lidOpen' : 'sd_lid'),
      if (bottom) metal(const [(0.008, 0, 0), (0, 0.025, 1)]),
    ];
  }
  return [
    metal(const [(0, 0.025, 1), (0.003, 0.0305, 0.7), (0.009, r, 0.4)]),
    _Pc(
      _skin(
        _run(0.009, l1, r, 1, 0, step: bend == null ? 0.035 : 0.009),
        shift: _labelShift,
        bend: bend,
      ),
      _pic,
      label,
      alt: alt,
    ),
    metal([
      (l1, r, 1),
      (hgt - 0.012, 0.0315, 0.8),
      (hgt - _ringDrop, _ringR, 0.6),
      (lid, 0.0275, 0.5),
      (hgt - 0.0035, 0.029, 0.4),
      (hgt, 0.029, 0.2),
      // The rim's top, then its inner wall down to the lid.
      (hgt, 0.0265, 0.1),
      (lid, 0.025, 0),
    ]),
    _Pc(_disc(lid, 0.025, bend: bend), _alu, open ? 'sd_lidOpen' : 'sd_lid'),
    ..._tab(lid, open),
    if (bottom)
      metal(const [
        (0.008, 0, 0),
        (0.006, 0.012, 0.3),
        (0, 0.021, 0.7),
        (0, 0.025, 1),
      ]),
  ];
}

void _canShut(ShapeKit k) =>
    _add(k, _can(0.122, 'sd_canA', 'sd_canB'), Matrix4.rotationY(0.15));

void _canOpen(ShapeKit k) => _add(
  k,
  _can(0.122, 'sd_canA', 'sd_canB', open: true),
  Matrix4.rotationY(0.15),
);

void _canTall(ShapeKit k) =>
    _add(k, _can(0.168, 'sd_tallA', 'sd_tallB'), Matrix4.rotationY(0.15));

/// A crushed can lying on its side: stepped on in the middle (flat
/// there, spread wide), a little bent, its mouth open.
void _canCrushed(ShapeKit k) {
  (double, double, double) bend(double y) {
    final g = math.exp(-math.pow((y - 0.058) / 0.024, 2));
    final b = math.exp(-math.pow((y - 0.058) / 0.032, 2));
    return (1 - 0.6 * g, 1 + 0.2 * g, 0.007 * b);
  }

  final ps = _can(
    0.122,
    'sd_canA',
    'sd_canB',
    open: true,
    bottom: true,
    bend: bend,
  );
  // (Laid along x, its top to the right: what was -x is up.)
  _add(
    k,
    ps,
    Matrix4.rotationY(0.4) *
        Matrix4.translation(_v(-0.061, _canR, 0)) *
        Matrix4.rotationZ(-math.pi / 2),
  );
}

/// Six cans in their rings, two rows of three: the rings a see-through
/// sheet round every neck, open where four cans meet.
void _sixPack(ShapeKit k) {
  const s = 0.067, hgt = 0.122;
  final ps = <_Pc>[];
  final sheet = AgGeo();
  final up = _v(0, 1, 0);
  const y = hgt - _ringDrop;
  var n = 0;
  for (final cz in [-s / 2, s / 2]) {
    for (final cx in [-s, 0.0, s]) {
      final at = Matrix4.translation(_v(cx, 0, cz));
      ps.addAll(
        _moved(
          _can(hgt, 'sd_canA', 'sd_canB'),
          // (Turned by whole sides: every neck meets its ring.)
          at * Matrix4.rotationY(math.pi / 6 * const [0, 5, 2, 9, 4, 7][n++]),
        ),
      );
      Vector3 edge(int i) {
        final t = 2 * math.pi * i / _seg;
        final c = -math.cos(t), sn = math.sin(t);
        final f = s / 2 / math.max(c.abs(), sn.abs());
        return _v(cx + c * f, y, cz + sn * f);
      }

      for (var i = 0; i < _seg; i++) {
        sheet.quad(
          at.transformed3(_pt(y, _ringR, i / _seg, null)),
          at.transformed3(_pt(y, _ringR, (i + 1) / _seg, null)),
          edge(i + 1),
          edge(i),
          (0, 0),
          (0, 0),
          (0, 0),
          (0, 0),
          up,
        );
      }
    }
  }
  ps.add(_Pc(sheet, _rings, null, group: 'clear'));
  _add(k, ps, Matrix4.rotationY(0.3));
}

// --------------------------------------------------------------- bottles

/// A see-through bottle standing on y = 0: its outline [shape] (height,
/// radius) from its base to where its cap starts, the label round it
/// from [l0] to [l1] (two of its heights), the drink inside up to
/// [fill] (another): a shell tinted [pale], left out behind the label,
/// and the [drink] 3 mm inside it with its top.
List<_Pc> _bottle(
  List<(double, double)> shape,
  double l0,
  double l1,
  double fill,
  int drink,
  int pale,
  String label,
  String alt,
) {
  const gap = 0.003;
  final shell = <_Ring>[], inside = <_Ring>[];
  final ps = <_Pc>[];
  void close() {
    if (shell.length > 1) {
      ps.add(_Pc(_skin([...shell]), pale, null, group: 'clear'));
    }
    shell.clear();
  }

  for (final (y, r) in shape) {
    shell.add((y, r, 0));
    if ((y - l0).abs() < 1e-9) close();
    if ((y - l1).abs() < 1e-9) shell.add((y, r, 0));
    if (y <= fill + 1e-9) {
      inside.add((math.max(y, gap), r - gap, -y / 0.08));
    }
  }
  close();
  final r = shape.firstWhere((s) => (s.$1 - l0).abs() < 1e-9).$2;
  ps.add(
    _Pc(
      _skin(_run(l0, l1, r, 1, 0, step: _lo ? 1 : 0.035), shift: _labelShift),
      _pic,
      label,
      alt: alt,
    ),
  );
  ps.add(_Pc(_skin(inside, reps: 4), drink, 'sd_fizz'));
  ps.add(_Pc(_disc(inside.last.$1, inside.last.$2), drink, 'sd_fizz'));
  return ps;
}

/// A twist cap from [y0] to [y1], [r] across, round a neck [neck]
/// across: its closed underside, ridged side and top.
List<_Pc> _twistCap(double y0, double y1, double r, double neck, int c) => [
  if (_lo) ...[
    _Pc(_skin([(y0, r, 1), (y1, r, 0)], reps: 4), c, 'sd_cap'),
    _Pc(_disc(y1, r), c, 'sd_capTop'),
  ] else ...[
    _Pc(_skin([(y0, neck, 0.95), (y0, r, 1)]), c, 'sd_cap'),
    _Pc(
      _skin([(y0, r, 1), (y1 - 0.002, r, 0.1), (y1, r - 0.0015, 0)], reps: 4),
      c,
      'sd_cap',
    ),
    _Pc(_disc(y1, r - 0.0015), c, 'sd_capTop'),
  ],
];

/// A glass bottle with a crown cap: straight sides, a round shoulder, a
/// long neck with a lip; a paper label round its middle.
void _glass(ShapeKit k) {
  final ps = _bottle(
    _lo
        ? const [
            (0, 0.026),
            (0.006, 0.03),
            (0.04, 0.03),
            (0.1, 0.03),
            (0.136, 0.0285),
            (0.163, 0.019),
            (0.188, 0.0138),
            (0.205, 0.0131),
            (0.22, 0.0128),
          ]
        : const [
            (0, 0.026),
            (0.002, 0.029),
            (0.006, 0.03),
            (0.04, 0.03),
            (0.1, 0.03),
            (0.122, 0.03),
            (0.136, 0.0285),
            (0.15, 0.0245),
            (0.163, 0.019),
            (0.175, 0.015),
            (0.188, 0.0138),
            (0.216, 0.0125),
            (0.2175, 0.014),
            (0.22, 0.014),
          ],
    0.04,
    0.1,
    0.188,
    _orangeade,
    _glassTint,
    'sd_bandFruzz',
    'sd_bandHavox',
  );
  // The crown: its underside, the crimped skirt, the top (in low
  // detail its skirt and top).
  if (_lo) {
    ps.add(
      _Pc(
        _skin(const [(0.22, 0.0158, 1), (0.227, 0.0128, 0)], reps: 5),
        _gold,
        'sd_crown',
      ),
    );
    ps.add(_Pc(_disc(0.227, 0.0128), _gold, 'sd_capTop'));
    _add(k, ps, Matrix4.rotationY(0.15));
    return;
  }
  ps.add(
    _Pc(
      _skin(const [(0.22, 0.014, 0.9), (0.22, 0.0158, 1)]),
      _gold,
      'sd_crown',
    ),
  );
  ps.add(
    _Pc(
      _skin(const [
        (0.22, 0.0158, 1),
        (0.2225, 0.0147, 0.5),
        (0.226, 0.0143, 0.2),
        (0.227, 0.0128, 0),
      ], reps: 5),
      _gold,
      'sd_crown',
    ),
  );
  ps.add(_Pc(_disc(0.227, 0.0128), _gold, 'sd_capTop'));
  _add(k, ps, Matrix4.rotationY(0.15));
}

/// A plastic half-litre bottle: a footed base, a grip waist, the label,
/// a round shoulder, the neck's ring and a twist cap.
void _halfLitre(ShapeKit k) {
  final ps = _bottle(
    _lo
        ? const [
            (0, 0.02),
            (0.012, 0.0325),
            (0.03, 0.0308),
            (0.062, 0.0325),
            (0.122, 0.0325),
            (0.16, 0.0252),
            (0.177, 0.0165),
            (0.193, 0.0128),
          ]
        : const [
            (0, 0.02),
            (0.004, 0.028),
            (0.012, 0.0325),
            (0.03, 0.0308),
            (0.048, 0.0308),
            (0.062, 0.0325),
            (0.122, 0.0325),
            (0.13, 0.0325),
            (0.146, 0.03),
            (0.16, 0.0252),
            (0.171, 0.0195),
            (0.177, 0.0165),
            (0.183, 0.0138),
            (0.188, 0.0128),
            (0.189, 0.016),
            (0.1905, 0.016),
            (0.1915, 0.0128),
            (0.193, 0.0128),
          ],
    0.062,
    0.122,
    0.177,
    _grapeade,
    _petTint,
    'sd_bandHavox',
    'sd_bandBlitzo',
  );
  ps.addAll(_twistCap(0.193, 0.212, 0.015, 0.0128, _capYellow));
  _add(k, ps, Matrix4.rotationY(0.15));
}

/// A two-litre plastic bottle: a wide footed base, the label high on
/// its straight sides, a long shoulder, the neck's ring and a twist cap.
void _twoLitre(ShapeKit k) {
  final ps = _bottle(
    _lo
        ? const [
            (0, 0.03),
            (0.02, 0.054),
            (0.12, 0.054),
            (0.226, 0.054),
            (0.256, 0.05),
            (0.291, 0.0262),
            (0.308, 0.0128),
            (0.313, 0.0128),
          ]
        : const [
            (0, 0.03),
            (0.006, 0.044),
            (0.02, 0.054),
            (0.07, 0.054),
            (0.12, 0.054),
            (0.226, 0.054),
            (0.238, 0.054),
            (0.256, 0.05),
            (0.273, 0.041),
            (0.286, 0.031),
            (0.291, 0.0262),
            (0.297, 0.02),
            (0.303, 0.0148),
            (0.308, 0.0128),
            (0.309, 0.016),
            (0.3105, 0.016),
            (0.3115, 0.0128),
            (0.313, 0.0128),
          ],
    0.12,
    0.226,
    0.291,
    _cola,
    _petTint2,
    'sd_bandBlitzo',
    'sd_bandFruzz',
  );
  ps.addAll(_twistCap(0.313, 0.332, 0.0155, 0.0128, _capPink));
  _add(k, ps, Matrix4.rotationY(0.15));
}

// ------------------------------------------------------------ the 12-pack

/// A cardboard box of twelve cans (two rows of six, lying): the print
/// on its front, back, ends and top, each long face in four.
void _case(ShapeKit k) {
  const w = 0.4, h = 0.134, d = 0.124;
  final g = AgGeo();
  void face(String name, Vector3 o, Vector3 u, Vector3 v, int cut) {
    final (fx, fy, fw, fh) = caseFaces[name]!;
    final n = u.cross(v);
    for (var i = 0; i < cut; i++) {
      final a = o + u * (i / cut), b = o + u * ((i + 1) / cut);
      final u0 = (fx + fw * i / cut) / caseNetW;
      final u1 = (fx + fw * (i + 1) / cut) / caseNetW;
      final v0 = fy / caseNetH, v1 = (fy + fh) / caseNetH;
      g.quad(a, b, b + v, a + v, (u0, v1), (u1, v1), (u1, v0), (u0, v0), n);
    }
  }

  face('front', _v(-w / 2, 0, d / 2), _v(w, 0, 0), _v(0, h, 0), 4);
  face('front', _v(w / 2, 0, -d / 2), _v(-w, 0, 0), _v(0, h, 0), 4);
  face('end', _v(w / 2, 0, d / 2), _v(0, 0, -d), _v(0, h, 0), 1);
  face('end', _v(-w / 2, 0, -d / 2), _v(0, 0, d), _v(0, h, 0), 1);
  face('top', _v(-w / 2, h, d / 2), _v(w, 0, 0), _v(0, 0, -d), 4);
  _add(k, [_Pc(g, _pic, 'sd_caseA', alt: 'sd_caseB')], Matrix4.rotationY(0.2));
}

// ------------------------------------------------------------ catalogue

RoomObjectType _type(
  String id,
  String label,
  void Function(ShapeKit k) f,
  String swap,
) => RoomObjectType(
  id,
  label,
  'Small things',
  1,
  1,
  agTop(f),
  f,
  small: true,
  tags: RoomTags(
    swap: swap,
    breaks: id == 'sdGlass' ? const BreakTag('smashes', speed: 1) : null,
  ),
);

/// The soda: cans, then bottles.
final sodaObjects = <RoomObjectType>[
  _type('sdCan', 'Soda can', _canShut, 'FRUZZ can'),
  _type('sdCanOpen', 'Open soda can', _canOpen, 'FRUZZ can'),
  _type('sdCanCrushed', 'Crushed soda can', _canCrushed, 'FRUZZ can'),
  _type('sdCanTall', 'Tall soda can', _canTall, 'FRUZZ can'),
  _type('sdSixPack', 'Six-pack of soda', _sixPack, 'FRUZZ cans'),
  _type('sdCase', '12-pack of soda', _case, 'HAVOX box'),
  _type('sdGlass', 'Glass soda bottle', _glass, 'HAVOX label'),
  _type('sdBottle', 'Soda bottle', _halfLitre, 'BLITZO label'),
  _type('sdBottle2L', 'Two-litre soda bottle', _twoLitre, 'FRUZZ label'),
];

const _canPics = {'sd_canA', 'sd_canB', 'sd_tallA', 'sd_tallB'};
const _bandPics = {'sd_bandBlitzo', 'sd_bandFruzz', 'sd_bandHavox'};

/// The soda's colour slots: a can's print (`body`, its label pictures)
/// and aluminium (`metal`); the box's print (`body`); a bottle's label
/// (`body`), its cap (`metal` for the crown, `trim` for a twist cap)
/// and its drink (`accent`: the drink and the shell's tint).
final sodaSlots = <String, List<ColourSlot>>{
  for (final t in sodaObjects)
    t.id: switch (t.id) {
      'sdCase' => const [
        ColourSlot('body', [_pic], textures: {'sd_caseA', 'sd_caseB'}),
      ],
      'sdGlass' => const [
        ColourSlot('body', [_pic], textures: _bandPics),
        ColourSlot('accent', [_orangeade, _glassTint]),
        ColourSlot('metal', [_gold]),
      ],
      'sdBottle' => const [
        ColourSlot('body', [_pic], textures: _bandPics),
        ColourSlot('trim', [_capYellow]),
        ColourSlot('accent', [_grapeade, _petTint]),
      ],
      'sdBottle2L' => const [
        ColourSlot('body', [_pic], textures: _bandPics),
        ColourSlot('trim', [_capPink]),
        ColourSlot('accent', [_cola, _petTint2]),
      ],
      _ => const [
        ColourSlot('body', [_pic], textures: _canPics),
        ColourSlot('metal', [_alu]),
      ],
    },
};

/// Cans: the print's main colour and the aluminium (one muted).
const _canWays = [
  RoomColourway(
    'limeGold',
    'Lime, gold metal',
    colours: {'body': 0xFF58C420, 'metal': 0xFFE6C458},
  ),
  RoomColourway(
    'tangerine',
    'Tangerine',
    colours: {'body': 0xFFF07418, 'metal': _alu},
  ),
  RoomColourway(
    'tealCopper',
    'Teal, copper metal',
    colours: {'body': 0xFF10A8A0, 'metal': 0xFFE8A07C},
  ),
  RoomColourway(
    'graphite',
    'Graphite',
    colours: {'body': 0xFF4C505C, 'metal': 0xFFB4BAC4},
    muted: true,
  ),
];

/// The box: its print's main colour.
const _caseWays = [
  RoomColourway('lime', 'Lime', colours: {'body': 0xFF58C420}),
  RoomColourway('tangerine', 'Tangerine', colours: {'body': 0xFFF07418}),
  RoomColourway('teal', 'Teal', colours: {'body': 0xFF10A8A0}),
  RoomColourway('kraft', 'Kraft', colours: {'body': 0xFFB08A5C}, muted: true),
];

/// The glass bottle: label, drink and crown.
const _glassWays = [
  RoomColourway(
    'cherry',
    'Cherry red, teal label',
    colours: {'body': 0xFF10A8A0, 'accent': 0xFFD42034, 'metal': _alu},
  ),
  RoomColourway(
    'limeade',
    'Limeade, violet label',
    colours: {'body': 0xFF6A30D0, 'accent': 0xFF7CD428, 'metal': _gold},
  ),
  RoomColourway(
    'blueRasp',
    'Blue raspberry, orange label',
    colours: {'body': 0xFFF07418, 'accent': 0xFF2090F0, 'metal': 0xFFE23A44},
  ),
  RoomColourway(
    'rootBeer',
    'Root beer, cream label',
    colours: {'body': 0xFFD8C8A0, 'accent': 0xFF6A3A1A, 'metal': 0xFF8A8E96},
    muted: true,
  ),
];

/// Plastic bottles: label, cap and drink.
const _bottleWays = [
  RoomColourway(
    'lemonLime',
    'Lemon-lime, green label',
    colours: {'body': 0xFF22A83C, 'trim': 0xFF1E8A3A, 'accent': 0xFF8CDC3C},
  ),
  RoomColourway(
    'orange',
    'Orange, blue label',
    colours: {'body': 0xFF2048D0, 'trim': 0xFFF4F0E6, 'accent': 0xFFF48A1C},
  ),
  RoomColourway(
    'cherryCola',
    'Cherry cola, red label',
    colours: {'body': 0xFFD8242E, 'trim': 0xFF26222C, 'accent': 0xFF7A1820},
  ),
  RoomColourway(
    'creamSoda',
    'Cream soda, silver label',
    colours: {'body': 0xFF8E96A4, 'trim': 0xFFE8E2D0, 'accent': 0xFFE2B45A},
    muted: true,
  ),
];

/// The soda's colourways (after its own look).
final sodaColourways = <String, List<RoomColourway>>{
  for (final t in sodaObjects)
    t.id: switch (t.id) {
      'sdCase' => _caseWays,
      'sdGlass' => _glassWays,
      'sdBottle' || 'sdBottle2L' => _bottleWays,
      _ => _canWays,
    },
};
