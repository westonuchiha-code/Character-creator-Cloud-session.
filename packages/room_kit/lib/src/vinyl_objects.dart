/// Vinyl records and turntables as plain models ([vinylObjects]) with
/// their colour slots and colourways ([vinylSlots], [vinylColourways]:
/// colourways.dart reads them): a 12 inch record, a record half out of
/// its cover, a 7 inch single in its card sleeve, a turntable with its
/// lid open, a clear acrylic turntable, a clear bin of records, a wire
/// stand of three records and two inner sleeves (paper and clear poly)
/// with a record half out.
///
/// Our own made-up labels and covers (vinyl_art.dart), never a real
/// artist, label or record, nor a real make of turntable. Each model's
/// only options: its colourway and its second picture (the swap: the
/// other label, cover or record); the 12 inch record, its cover and the
/// 7 inch have more looks (marble, splatter, half and half and glitter
/// pressings; more covers and sleeves).
///
/// True sizes: a 12 inch record is 301 mm across and about 2 mm thick,
/// its label 100 mm; its cover 314 mm square; a 7 inch record 175 mm,
/// its label 90 mm round a 38 mm hole, its sleeve 180 mm; a turntable
/// 460 × 360 mm. Clear plastic (the clear pressings, a lid, an acrylic
/// plinth and platter, the bin, a poly sleeve) is the `clear` group.
/// Layers that lie over each other face apart or stand at least 2 mm
/// apart (no depth buffer: docs/MODEL_RULES.md); things lying on the
/// floor leave their hidden bottoms out; holes are real holes.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agLathe, agTop, agTube;
import 'catalogue.dart';
import 'colourways.dart';
import 'vinyl_art.dart'
    show
        tt33,
        tt45,
        ttD,
        ttPitch,
        ttPitchX,
        ttStart,
        ttW,
        vinylBlack,
        vinylFaces;

/// A colour picture's tint (it keeps its own colours).
const _pic = 0xFFFFFFFF;

const _walnut = 0xFF6A4026, _plate = 0xFFB8BCC4, _alu = 0xFFC8CCD4;
const _dark = 0xFF26242C, _smoke = 0xFF8C9098, _acrylic = 0xFFDCE6EC;
const _gold = 0xFFD8B860, _card = 0xFFE8E2D4, _wire = 0xFF2A2A30;
const _paper = 0xFFF4F0E6, _poly = 0xFFE4ECF0, _cartRed = 0xFFC8303A;

/// How a face looks: its colour, picture, the swap's picture, the more
/// looks' pictures and group. [inside]: only in a clear colourway;
/// [solid]: never in one.
class _Look {
  const _Look(
    this.colour, {
    this.tex,
    this.alt,
    this.looks,
    this.group = 'body',
    this.inside = false,
    this.solid = false,
  });
  final int colour;
  final String? tex, alt;
  final List<String>? looks;
  final String group;
  final bool inside, solid;

  /// Its picture spans the whole face.
  AgP uv(double s, double t) => (s, t);
}

/// A piece: its triangles and how they look.
class _Pc {
  _Pc(this.geo, this.look);
  final AgGeo geo;
  final _Look look;

  _Pc moved(Matrix4 m) => _Pc(geo.moved(m), look);
}

void _add(ShapeKit k, List<_Pc> ps, [Matrix4? m]) {
  for (final p in ps) {
    if (p.geo.tris.isEmpty) continue;
    final l = p.look;
    k.mesh(
      p.geo.build(m ?? Matrix4.identity()),
      l.colour,
      group: l.group,
      tex: l.tex,
      alt: l.alt,
      looks: l.looks,
      map: l.tex == null ? null : const TexMap.mesh(),
      inside: l.inside,
      solid: l.solid,
    );
  }
}

List<_Pc> _moved(List<_Pc> ps, Matrix4 m) => [for (final p in ps) p.moved(m)];

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

List<double> _even(int n) => [for (var i = 0; i <= n; i++) i / n];

List<double> _cuts(List<double> cuts) =>
    {0.0, ...cuts.where((c) => c > 1e-9 && c < 1 - 1e-9), 1.0}.toList()..sort();

/// A flat face: corner [o], [u] across and [v] down its picture, facing
/// v × u, cut at [ss] (across) and [ts] (down); [keep]: only the cells
/// whose middle it passes.
List<_Pc> _face(
  Vector3 o,
  Vector3 u,
  Vector3 v,
  _Look look, {
  List<double>? ss,
  List<double>? ts,
  bool Function(Vector3 mid)? keep,
}) {
  ss ??= const [0, 1];
  ts ??= const [0, 1];
  final out = v.cross(u);
  final g = AgGeo();
  Vector3 at(double s, double t) => o + u * s + v * t;
  for (var i = 0; i + 1 < ss.length; i++) {
    for (var j = 0; j + 1 < ts.length; j++) {
      final s0 = ss[i], s1 = ss[i + 1], t0 = ts[j], t1 = ts[j + 1];
      if (s1 - s0 < 1e-9 || t1 - t0 < 1e-9) continue;
      if (keep != null && !keep(at((s0 + s1) / 2, (t0 + t1) / 2))) continue;
      g.quad(
        at(s0, t0),
        at(s1, t0),
        at(s1, t1),
        at(s0, t1),
        look.uv(s0, t0),
        look.uv(s1, t0),
        look.uv(s1, t1),
        look.uv(s0, t1),
        out,
      );
    }
  }
  return [_Pc(g, look)];
}

/// A face's look and cuts.
class _F {
  _F(this.look, {int nu = 1, int nv = 1, List<double>? ss, List<double>? ts})
    : ss = ss ?? _even(nu),
      ts = ts ?? _even(nv);
  final _Look look;
  final List<double> ss, ts;
}

/// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]): the faces given.
/// Pictures read the right way up from outside: the top's front (+z) at
/// its bottom, the sides' top at theirs.
List<_Pc> _box(
  double x0,
  double x1,
  double y0,
  double y1,
  double z0,
  double z1, {
  _F? top,
  _F? bottom,
  _F? front,
  _F? back,
  _F? left,
  _F? right,
  bool Function(Vector3 mid)? keep,
}) {
  final dx = x1 - x0, dy = y1 - y0, dz = z1 - z0;
  final ps = <_Pc>[];
  void f(_F? f, Vector3 o, Vector3 u, Vector3 v) {
    if (f == null) return;
    ps.addAll(_face(o, u, v, f.look, ss: f.ss, ts: f.ts, keep: keep));
  }

  f(top, _v(x0, y1, z0), _v(dx, 0, 0), _v(0, 0, dz));
  f(bottom, _v(x0, y0, z1), _v(dx, 0, 0), _v(0, 0, -dz));
  f(front, _v(x0, y1, z1), _v(dx, 0, 0), _v(0, -dy, 0));
  f(back, _v(x1, y1, z0), _v(-dx, 0, 0), _v(0, -dy, 0));
  f(right, _v(x1, y1, z1), _v(0, 0, -dz), _v(0, -dy, 0));
  f(left, _v(x0, y1, z0), _v(0, 0, dz), _v(0, -dy, 0));
  return ps;
}

/// A plain box's sides and top (its bottom rests on something).
List<_Pc> _block(
  double x0,
  double x1,
  double y0,
  double y1,
  double z0,
  double z1,
  _Look l, {
  bool bottom = false,
}) => _box(
  x0,
  x1,
  y0,
  y1,
  z0,
  z1,
  top: _F(l),
  bottom: bottom ? _F(l) : null,
  front: _F(l),
  back: _F(l),
  left: _F(l),
  right: _F(l),
);

// ------------------------------------------------------------- round

/// A flat ring at height [y] from [r0] to [r1] round ([cx], [cz]), in
/// [rings] bands, facing up (or down: [up] false); its picture laid flat
/// over [fitR] round the middle (the front at its bottom; seen from
/// below, the right way round from there).
AgGeo _annulus(
  double y,
  double r0,
  double r1, {
  bool up = true,
  double cx = 0,
  double cz = 0,
  int seg = 32,
  int rings = 1,
  double? fitR,
}) {
  final g = AgGeo();
  final fr = fitR ?? r1;
  Vector3 p(double r, double a) =>
      _v(cx + math.cos(a) * r, y, cz + math.sin(a) * r);
  AgP uv(double r, double a) => (
    0.5 + (up ? 1 : -1) * math.cos(a) * r / (2 * fr),
    0.5 + math.sin(a) * r / (2 * fr),
  );
  final n = _v(0, up ? 1 : -1, 0);
  for (var j = 0; j < rings; j++) {
    final ra = r0 + (r1 - r0) * j / rings,
        rb = r0 + (r1 - r0) * (j + 1) / rings;
    for (var k = 0; k < seg; k++) {
      final a0 = 2 * math.pi * k / seg, a1 = 2 * math.pi * (k + 1) / seg;
      if (ra < 1e-9) {
        g.tri(
          p(0, 0),
          p(rb, a0),
          p(rb, a1),
          uv(0, 0),
          uv(rb, a0),
          uv(rb, a1),
          n,
        );
      } else {
        g.quad(
          p(ra, a0),
          p(rb, a0),
          p(rb, a1),
          p(ra, a1),
          uv(ra, a0),
          uv(rb, a0),
          uv(rb, a1),
          uv(ra, a1),
          n,
        );
      }
    }
  }
  return g;
}

/// A round wall from [y0] to [y1] at [r] round ([cx], [cz]), facing out
/// (or in), from angle [a0] to [a1]; its picture tiled round it once
/// (or, with [fitR], the flat picture's own rim at each point: a
/// record's edge in its pressing's colours).
AgGeo _wall(
  double y0,
  double y1,
  double r, {
  bool out = true,
  double cx = 0,
  double cz = 0,
  int seg = 24,
  double a0 = 0,
  double a1 = 2 * math.pi,
  double? fitR,
}) {
  final g = AgGeo();
  for (var k = 0; k < seg; k++) {
    final b0 = a0 + (a1 - a0) * k / seg, b1 = a0 + (a1 - a0) * (k + 1) / seg;
    final bm = (b0 + b1) / 2;
    Vector3 p(double y, double a) =>
        _v(cx + math.cos(a) * r, y, cz + math.sin(a) * r);
    AgP rim(double a) => (
      0.5 + math.cos(a) * 0.485 * r / fitR!,
      0.5 + math.sin(a) * 0.485 * r / fitR,
    );
    final n = _v(math.cos(bm), 0, math.sin(bm)) * (out ? 1 : -1);
    g.quad(
      p(y0, b0),
      p(y0, b1),
      p(y1, b1),
      p(y1, b0),
      fitR != null ? rim(b0) : (k / seg, 1),
      fitR != null ? rim(b1) : ((k + 1) / seg, 1),
      fitR != null ? rim(b1) : ((k + 1) / seg, 0),
      fitR != null ? rim(b0) : (k / seg, 0),
      n,
    );
  }
  return g;
}

/// A cylinder's wall and top from [y0] to [y1] (no bottom: it stands
/// on something).
List<_Pc> _post(
  double cx,
  double cz,
  double r,
  double y0,
  double y1,
  _Look l, {
  int seg = 12,
  bool top = true,
}) => [
  _Pc(_wall(y0, y1, r, cx: cx, cz: cz, seg: seg), l),
  if (top) _Pc(_annulus(y1, 0, r, cx: cx, cz: cz, seg: seg), l),
];

/// The part of a disc ([r] round ([cx], [cz]) at [y], facing up) right
/// of x = [xc]: strips from the cut to the rim, its picture laid flat
/// over [r]; with its rim's wall from [y0] up.
(AgGeo, AgGeo) _chordCap(
  double y,
  double y0,
  double r,
  double cx,
  double cz,
  double xc, {
  int seg = 16,
}) {
  final top = AgGeo();
  final th = math.acos(((xc - cx) / r).clamp(-1.0, 1.0));
  AgP uv(Vector3 p) => (0.5 + (p.x - cx) / (2 * r), 0.5 + (p.z - cz) / (2 * r));
  final n = _v(0, 1, 0);
  for (var k = 0; k < seg; k++) {
    final a0 = -th + 2 * th * k / seg, a1 = -th + 2 * th * (k + 1) / seg;
    final arc0 = _v(cx + math.cos(a0) * r, y, cz + math.sin(a0) * r);
    final arc1 = _v(cx + math.cos(a1) * r, y, cz + math.sin(a1) * r);
    final c0 = _v(xc, y, arc0.z), c1 = _v(xc, y, arc1.z);
    final m0 = (c0 + arc0) * 0.5, m1 = (c1 + arc1) * 0.5;
    top.quad(c0, m0, m1, c1, uv(c0), uv(m0), uv(m1), uv(c1), n);
    top.quad(m0, arc0, arc1, m1, uv(m0), uv(arc0), uv(arc1), uv(m1), n);
  }
  return (
    top,
    _wall(y0, y, r, cx: cx, cz: cz, seg: seg, a0: -th, a1: th, fitR: r),
  );
}

// ----------------------------------------------------------- records

const _r12 = 0.1505, _l12 = 0.05, _h12 = 0.002;

/// A 12 inch record lying at [y0] round ([cx], [cz]): its face in
/// [face] (the swap [alt], the more looks [looks]), its label [label]
/// ([labelAlt], [labelLooks]); [bottom]: its B side too (it stands on
/// nothing); [clearable]: in a clear colourway its face turns to clear
/// vinyl (plain parts of [vinylBlack] there); [cutX]: only what is
/// right of x = cutX (half out of a sleeve; its label inside).
List<_Pc> _record({
  double cx = 0,
  double cz = 0,
  double y0 = 0,
  String face = 'vr_black',
  String? alt,
  List<String>? looks,
  String label = 'vr_labelKomet',
  String? labelAlt,
  List<String>? labelLooks,
  bool bottom = false,
  bool clearable = false,
  double? cutX,
}) {
  final vinyl = _Look(
    _pic,
    tex: face,
    alt: alt,
    looks: looks,
    solid: clearable,
  );
  final lab = _Look(_pic, tex: label, alt: labelAlt, looks: labelLooks);
  const plain = _Look(vinylBlack, inside: true);
  final y1 = y0 + _h12;
  final AgGeo top, edge;
  if (cutX != null) {
    (top, edge) = _chordCap(y1, y0, _r12, cx, cz, cutX);
  } else {
    top = _annulus(y1, _l12, _r12, cx: cx, cz: cz, rings: 3);
    edge = _wall(y0, y1, _r12, cx: cx, cz: cz, seg: 32, fitR: _r12);
  }
  final under = bottom
      ? _annulus(y0, _l12, _r12, cx: cx, cz: cz, rings: 3, up: false)
      : null;
  return [
    _Pc(top, vinyl),
    _Pc(edge, vinyl),
    if (cutX == null)
      _Pc(_annulus(y1, 0, _l12, cx: cx, cz: cz, seg: 24, fitR: _l12), lab),
    if (under != null) ...[
      _Pc(under, vinyl),
      _Pc(_annulus(y0, 0, _l12, cx: cx, cz: cz, seg: 24, up: false), lab),
    ],
    if (clearable) ...[
      _Pc(top, plain),
      _Pc(edge, plain),
      if (under != null) _Pc(under, plain),
    ],
  ];
}

/// The 12 inch record's more looks: its pressings, each with its label.
const _pressings = [
  ('Marble', 'vr_marble', 'vr_labelLunar'),
  ('Splatter', 'vr_splatter', 'vr_labelVolt'),
  ('Half and half', 'vr_halves', 'vr_labelTest'),
  ('Glitter', 'vr_glitter', 'vr_labelDub'),
];

void _record12(ShapeKit k) => _add(
  k,
  _record(
    looks: [for (final (_, f, _) in _pressings) f],
    labelAlt: 'vr_labelHiFi',
    labelLooks: [for (final (_, _, l) in _pressings) l],
    clearable: true,
  ),
);

// ------------------------------------------------------------ sleeves

const _cover = 0.314, _coverH = 0.003;

/// The covers after the original (HEAT HAZE): the swap, then the more
/// looks.
const _covers = [
  ('ROBOT FUNK', 'vr_coverRobot'),
  ('LUNAR', 'vr_coverLunar'),
  ('DUB CLUB', 'vr_coverDub'),
];

final _coverLook = _Look(
  _pic,
  tex: 'vr_coverHeat',
  alt: _covers[0].$2,
  looks: [for (final (_, t) in _covers.skip(1)) t],
);

const _cardEdge = _Look(_card, tex: 'vr_card');

/// A record in its cover lying flat, the record sticking out of the
/// open side.
void _recordSleeve(ShapeKit k) {
  const x0 = -_cover / 2 - 0.035, x1 = _cover / 2 - 0.035;
  const out = 0.07, cx = x1 + out - _r12;
  final chord = math.sqrt(_r12 * _r12 - (x1 - cx) * (x1 - cx));
  final ps = <_Pc>[
    ..._box(
      x0,
      x1,
      0,
      _coverH,
      -_cover / 2,
      _cover / 2,
      top: _F(_coverLook, nu: 3, nv: 3),
      front: _F(_cardEdge, nu: 3),
      back: _F(_cardEdge, nu: 3),
      left: _F(_cardEdge, nu: 3),
    ),
    // The open side: card beyond the record.
    ..._face(
      _v(x1, _coverH, _cover / 2),
      _v(0, 0, -_cover),
      _v(0, -_coverH, 0),
      _cardEdge,
      ss: _cuts([0.5 - chord / _cover, 0.5 + chord / _cover]),
      keep: (m) => m.z.abs() > chord,
    ),
    ..._record(
      cx: cx,
      y0: 0.0005,
      alt: 'vr_halves',
      looks: const ['vr_glitter', 'vr_splatter'],
      cutX: x1,
    ),
  ];
  _add(k, ps, Matrix4.rotationY(0.12));
}

const _s7 = 0.18, _s7h = 0.003, _hole7 = 0.042, _sq7 = 0.048;

/// A square at height [y] from -[sq] to [sq] each way with a round hole
/// of [r] at its middle, facing up: its picture as [look] lays it over
/// the face [face] (x0, z0, x1, z1).
_Pc _holed(
  double y,
  double sq,
  double r,
  _Look look,
  (double, double, double, double) face,
) {
  final g = AgGeo();
  final (fx0, fz0, fx1, fz1) = face;
  AgP uv(Vector3 p) =>
      look.uv((p.x - fx0) / (fx1 - fx0), (p.z - fz0) / (fz1 - fz0));
  const n = 24;
  Vector3 circle(int k) {
    final a = 2 * math.pi * k / n;
    return _v(math.cos(a) * r, y, math.sin(a) * r);
  }

  Vector3 edge(int k) {
    final a = 2 * math.pi * k / n;
    final c = math.cos(a), s = math.sin(a);
    final t = math.min(
      c.abs() < 1e-9 ? 1e9 : sq / c.abs(),
      s.abs() < 1e-9 ? 1e9 : sq / s.abs(),
    );
    return _v(c * t, y, s * t);
  }

  for (var k = 0; k < n; k++) {
    final a = circle(k), b = circle(k + 1), c = edge(k + 1), d = edge(k);
    g.quad(a, b, c, d, uv(a), uv(b), uv(c), uv(d), _v(0, 1, 0));
  }
  return _Pc(g, look);
}

/// A sleeve [size] square and [h] thick lying on the floor, [top] its
/// picture, with a round hole of [r] (its square [sq]) at its middle;
/// [right]: its right side (null: left out, built by the caller).
List<_Pc> _holedSleeve(
  double size,
  double h,
  double r,
  double sq,
  _Look top,
  _Look edge, {
  bool right = true,
}) {
  final f = size / 2;
  final c0 = 0.5 - sq / size, c1 = 0.5 + sq / size;
  return [
    ..._box(
      -f,
      f,
      0,
      h,
      -f,
      f,
      keep: (m) => !(m.y > h - 1e-6 && m.x.abs() < sq && m.z.abs() < sq),
      top: _F(
        top,
        ss: _cuts([..._even(3), c0, c1]),
        ts: _cuts([..._even(3), c0, c1]),
      ),
      front: _F(edge, nu: 2),
      back: _F(edge, nu: 2),
      left: _F(edge, nu: 2),
      right: right ? _F(edge, nu: 2) : null,
    ),
    _holed(h, sq, r, top, (-f, -f, f, f)),
  ];
}

/// A 7 inch single in its card sleeve: the label shows through the
/// sleeve's round hole.
void _single7(ShapeKit k) {
  const sleeve = _Look(
    _pic,
    tex: 'vr_7sun',
    alt: 'vr_7stripes',
    looks: ['vr_7kraft'],
  );
  const label = _Look(
    _pic,
    tex: 'vr_7labelKomet',
    alt: 'vr_7labelVolt',
    looks: ['vr_7labelHand'],
  );
  const yl = 0.0015;
  _add(k, [
    ..._holedSleeve(_s7, _s7h, _hole7, _sq7, sleeve, _cardEdge),
    // The hole's cut edge, then the record's label inside.
    _Pc(_wall(yl, _s7h, _hole7, out: false, seg: 24), _cardEdge),
    _Pc(_annulus(yl, 0, _hole7, seg: 24, fitR: 0.045), label),
  ], Matrix4.rotationY(-0.15));
}

// --------------------------------------------------------- turntables

/// A tone arm standing on a deck's top at [y] with its pivot at ([px],
/// [pz]), resting on its rest at the front, its head turned in; [base]
/// and [arm] its metals.
List<_Pc> _toneArm(double y, double px, double pz, _Look base, _Look arm) {
  final ya = y + 0.045;
  const tr = 0.0035;
  final s = _v(px, ya, pz + 0.012);
  final m = _v(px + 0.004, ya, pz + 0.17);
  final e = _v(px - 0.01, ya, pz + 0.2);
  final dir = (e - m)..normalize();
  final side = _v(-dir.z, 0, dir.x);
  // The rest, under the tube.
  final restAt = s + (m - s) * 0.82;
  final ps = <_Pc>[
    ..._post(px, pz, 0.026, y, y + 0.01, base, seg: 16),
    ..._post(px, pz, 0.009, y + 0.01, ya - 0.006, arm, top: false),
    ..._post(px, pz, 0.012, ya - 0.006, ya + 0.006, arm, seg: 12),
    _Pc(agTube([s, m, e], tr, sides: 8, capStart: false), arm),
    ..._post(restAt.x, restAt.z, 0.004, y, ya - tr - 0.0005, base),
    // The counterweight behind the pivot, on a stub.
    _Pc(
      agTube(
        [_v(px, ya, pz - 0.012), _v(px, ya, pz - 0.017)],
        0.0025,
        capStart: false,
        caps: false,
      ),
      arm,
    ),
    _Pc(
      agLathe(const [
        (0, 0),
        (0, 0.013),
        (0.028, 0.013),
        (0.028, 0),
      ], seg: 12).moved(Matrix4.translation(_v(px, ya, pz - 0.045))),
      base,
    ),
  ];
  // The head shell and its cartridge.
  final hc = e + dir * 0.017;
  final turn =
      Matrix4.translation(hc) *
      Matrix4.rotationY(-math.atan2(dir.z, dir.x) + math.pi / 2);
  ps.addAll(
    _moved([
      ..._block(-0.008, 0.008, -0.002, 0.002, -0.015, 0.015, arm, bottom: true),
      ..._box(
        -0.006,
        0.006,
        -0.016,
        -0.002,
        -0.012,
        0.01,
        bottom: _F(const _Look(_dark)),
        front: _F(const _Look(_cartRed)),
        back: _F(const _Look(_cartRed)),
        left: _F(const _Look(_cartRed)),
        right: _F(const _Look(_cartRed)),
      ),
    ], turn),
  );
  // (The finger lift, out to the side.)
  final lift = hc + side * 0.012 + dir * 0.008;
  ps.add(
    _Pc(agTube([hc + side * 0.008 + dir * 0.008, lift], 0.0012, sides: 4), arm),
  );
  return ps;
}

const _ttFoot = 0.014, _ttTop = _ttFoot + 0.09;
const _pcx = -0.06, _pcz = -0.005, _platR = 0.148, _platH = 0.018;

/// A turntable on a wooden plinth, its smoked lid open, a record on its
/// platter.
void _turntable(ShapeKit k) {
  const x0 = -ttW / 2, x1 = ttW / 2, z0 = -ttD / 2, z1 = ttD / 2;
  const wood = _Look(_walnut, tex: 'sg_wood');
  const plate = _Look(_plate, tex: 'vr_ttTop');
  const metal = _Look(_alu);
  const black = _Look(_dark);
  const ry = _ttTop + _platH;
  final ps = <_Pc>[
    ..._box(
      x0,
      x1,
      _ttFoot,
      _ttTop,
      z0,
      z1,
      top: _F(plate, nu: 4, nv: 3),
      front: _F(wood, nu: 4),
      back: _F(wood, nu: 4),
      left: _F(wood, nu: 3),
      right: _F(wood, nu: 3),
    ),
    for (final sx in [-1.0, 1.0])
      for (final sz in [-1.0, 1.0])
        _Pc(
          _wall(0, _ttFoot, 0.022, cx: sx * (x1 - 0.04), cz: sz * (z1 - 0.04)),
          black,
        ),
    // The platter's rim with its strobe dots, the record, the spindle.
    _Pc(
      _wall(_ttTop, ry, _platR, cx: _pcx, cz: _pcz, seg: 32),
      const _Look(_alu, tex: 'vr_strobe'),
    ),
    ..._record(
      cx: _pcx,
      cz: _pcz,
      y0: ry,
      alt: 'vr_marble',
      labelAlt: 'vr_labelLunar',
    ),
    ..._post(_pcx, _pcz, 0.0035, ry + _h12, ry + _h12 + 0.012, metal, seg: 8),
    // Start, 33 and 45, the pitch slider.
    ..._block(
      ttStart.$1 - 0.011,
      ttStart.$1 + 0.011,
      _ttTop,
      _ttTop + 0.006,
      ttStart.$2 - 0.007,
      ttStart.$2 + 0.007,
      black,
    ),
    for (final (x, z) in [tt33, tt45])
      ..._block(
        x - 0.009,
        x + 0.009,
        _ttTop,
        _ttTop + 0.005,
        z - 0.006,
        z + 0.006,
        metal,
      ),
    ..._block(
      ttPitchX - 0.006,
      ttPitchX + 0.006,
      _ttTop,
      _ttTop + 0.006,
      (ttPitch.$1 + ttPitch.$2) / 2 - 0.004,
      (ttPitch.$1 + ttPitch.$2) / 2 + 0.004,
      black,
    ),
    ..._toneArm(_ttTop, 0.165, -0.105, metal, metal),
    // The lid's hinges on the back.
    for (final x in [-0.15, 0.15])
      ..._box(
        x - 0.02,
        x + 0.02,
        _ttTop - 0.03,
        _ttTop - 0.004,
        z0 - 0.004,
        z0,
        top: _F(metal),
        bottom: _F(metal),
        back: _F(metal),
        left: _F(metal),
        right: _F(metal),
      ),
    ..._lid(_ttTop, z0, ttW - 0.004, ttD, 0.075, 1.35),
    // (Clear: the motor, the bearing, the board, the bottom.)
    for (final p in [
      ..._post(
        0.06,
        -0.12,
        0.022,
        _ttFoot,
        _ttFoot + 0.045,
        const _Look(0xFF4A4A52),
      ),
      ..._post(
        _pcx,
        _pcz,
        0.012,
        _ttFoot,
        _ttTop - 0.004,
        const _Look(0xFF4A4A52),
      ),
      ..._block(
        0.07,
        0.19,
        _ttFoot,
        _ttFoot + 0.012,
        0.0,
        0.12,
        const _Look(0xFF1E6A3A),
      ),
      ..._face(
        _v(x0, _ttFoot, z0),
        _v(ttW, 0, 0),
        _v(0, 0, ttD),
        const _Look(0xFF3A3842),
        ss: _even(3),
        ts: _even(3),
      ),
    ])
      _Pc(p.geo, _Look(p.look.colour, inside: true)),
  ];
  _add(k, ps, Matrix4.rotationY(0.1));
}

/// A deck's clear lid opened [open] radians about its back edge (at
/// height [y], depth [z0]): [w] wide, [d] deep, [h] tall.
List<_Pc> _lid(double y, double z0, double w, double d, double h, double open) {
  const lid = _Look(_smoke, group: 'clear');
  final f = w / 2;
  final ps = [
    ..._box(
      -f,
      f,
      0,
      h,
      0,
      d,
      top: _F(lid, nu: 3, nv: 3),
      front: _F(lid, nu: 3),
      back: _F(lid, nu: 3),
      left: _F(lid, nu: 3),
      right: _F(lid, nu: 3),
    ),
  ];
  return _moved(
    ps,
    Matrix4.translation(_v(0, y, z0)) * Matrix4.rotationX(-open),
  );
}

/// A clear acrylic turntable: a clear plinth on metal feet, a clear
/// platter on its bearing, a motor pod with its belt round the platter,
/// a metal arm.
void _acrylicDeck(ShapeKit k) {
  const w = 0.42, d = 0.33, foot = 0.04, slab = 0.02, top = foot + slab;
  const pr = 0.15, ph = 0.02, cx = -0.04, cz = 0.0;
  const clear = _Look(_acrylic, group: 'clear');
  const feet = _Look(_gold);
  const arm = _Look(_alu);
  const py = top + 0.012, ry = py + ph;
  const mx = -0.175, mz = 0.125, mr = 0.03;
  final ps = <_Pc>[
    ..._box(
      -w / 2,
      w / 2,
      foot,
      top,
      -d / 2,
      d / 2,
      top: _F(clear, nu: 4, nv: 3),
      bottom: _F(clear, nu: 4, nv: 3),
      front: _F(clear, nu: 4),
      back: _F(clear, nu: 4),
      left: _F(clear, nu: 3),
      right: _F(clear, nu: 3),
    ),
    for (final sx in [-1.0, 1.0])
      for (final sz in [-1.0, 1.0])
        _Pc(_wall(0, foot, 0.018, cx: sx * 0.18, cz: sz * 0.135), feet),
    // The bearing, the clear platter (its top under the record).
    _Pc(_wall(top, py, 0.022, cx: cx, cz: cz, seg: 16), feet),
    _Pc(_wall(py, ry, pr, cx: cx, cz: cz, seg: 32), clear),
    _Pc(_annulus(py, 0, pr, cx: cx, cz: cz, rings: 3, up: false), clear),
    ..._record(
      cx: cx,
      cz: cz,
      y0: ry,
      face: 'vr_halves',
      alt: 'vr_splatter',
      label: 'vr_labelTest',
      labelAlt: 'vr_labelVolt',
      bottom: true,
    ),
    ..._post(cx, cz, 0.0035, ry + _h12, ry + _h12 + 0.012, arm, seg: 8),
    ..._post(mx, mz, mr, top, top + 0.035, feet, seg: 16),
    _Pc(
      _belt(cx, cz, pr + 0.0014, mx, mz, mr + 0.0014, top + 0.022),
      const _Look(_dark),
    ),
    ..._toneArm(top, 0.155, -0.1, feet, arm),
  ];
  _add(k, ps, Matrix4.rotationY(0.1));
}

/// A belt round two wheels ([r1] round ([x1], [z1]), [r2] round ([x2],
/// [z2])) at height [y].
AgGeo _belt(
  double x1,
  double z1,
  double r1,
  double x2,
  double z2,
  double r2,
  double y,
) {
  final dx = x2 - x1, dz = z2 - z1;
  final dist = math.sqrt(dx * dx + dz * dz);
  final th = math.atan2(dz, dx);
  final b = math.acos((r1 - r2) / dist);
  final path = <Vector3>[];
  Vector3 on(double x, double z, double r, double a) =>
      _v(x + math.cos(a) * r, y, z + math.sin(a) * r);
  // Round the big wheel the long way, then the small one's far side.
  for (var i = 0; i <= 28; i++) {
    path.add(on(x1, z1, r1, th + b + (2 * math.pi - 2 * b) * i / 28));
  }
  for (var i = 0; i <= 8; i++) {
    path.add(on(x2, z2, r2, th - b + 2 * b * i / 8));
  }
  path.add(path.first);
  return agTube(path, 0.0012, sides: 4, caps: false);
}

// ------------------------------------------------------ bin and stand

/// A record in its cover standing up: [front] and [back] its faces
/// (null: hidden by its neighbours), [edge] its edges' look; x across,
/// y up from its bottom, z out of its front.
List<_Pc> _standing(_Look edge, {_Look? front, _Look? back}) {
  const f = _cover / 2, t = _coverH / 2;
  return _box(
    -f,
    f,
    0,
    _cover,
    -t,
    t,
    top: _F(edge, nu: 3),
    front: front == null ? null : _F(front, nu: 3, nv: 3),
    back: back == null ? null : _F(back, nu: 3, nv: 3),
    left: _F(edge, nv: 3),
    right: _F(edge, nv: 3),
  );
}

/// The covers' edges in a crate: (colour) by record.
const _spines = [
  0xFFE8402E,
  0xFF1E1C22,
  0xFFF2E8CC,
  0xFF2A62E0,
  0xFFF2C21E,
  0xFF18A8A0,
  0xFFF06AA8,
  0xFF2A2A30,
  0xFFE8E4DC,
  0xFF7A3AC8,
  0xFFF07A1C,
  0xFF3A8A3A,
  0xFF8A2A2A,
  0xFFDCD0B0,
  0xFF1E2A6C,
  0xFFC8303A,
];

/// A clear plastic bin of records, a lower front so the first cover
/// shows.
void _recordBin(ShapeKit k) {
  const n = 34, pitch = _coverH + 0.0006;
  const hx = 0.165, hz = 0.09, back = 0.24, front = 0.13, floor = 0.004;
  const clear = _Look(_acrylic, group: 'clear');
  final ps = <_Pc>[
    ..._face(
      _v(-hx, floor, -hz),
      _v(2 * hx, 0, 0),
      _v(0, 0, 2 * hz),
      clear,
      ss: _even(3),
      ts: _even(2),
    ),
    ..._face(
      _v(hx, back, -hz),
      _v(-2 * hx, 0, 0),
      _v(0, -back, 0),
      clear,
      ss: _even(3),
      ts: _even(2),
    ),
    ..._face(
      _v(-hx, front, hz),
      _v(2 * hx, 0, 0),
      _v(0, -front, 0),
      clear,
      ss: _even(3),
    ),
  ];
  // The sides: high at the back, sloping down to the front.
  for (final sx in [-1.0, 1.0]) {
    final g = AgGeo();
    const cuts = 3;
    for (var i = 0; i < cuts; i++) {
      final za = -hz + 2 * hz * i / cuts, zb = -hz + 2 * hz * (i + 1) / cuts;
      double hAt(double z) => back + (front - back) * (z + hz) / (2 * hz);
      g.quad(
        _v(sx * hx, 0, za),
        _v(sx * hx, 0, zb),
        _v(sx * hx, hAt(zb), zb),
        _v(sx * hx, hAt(za), za),
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        _v(sx, 0, 0),
      );
    }
    ps.add(_Pc(g, clear));
  }
  final z0 = -n * pitch / 2 + 0.006;
  for (var i = 0; i < n; i++) {
    final z = z0 + i * pitch;
    final edge = _Look(_spines[(i * 7) % _spines.length], tex: 'vr_card');
    ps.addAll(
      _moved(
        _standing(
          edge,
          front: i == n - 1 ? _coverLook : null,
          back: i == 0 ? const _Look(_pic, tex: 'vr_coverBack') : null,
        ),
        Matrix4.translation(_v(0, floor, z)),
      ),
    );
  }
  _add(k, ps, Matrix4.rotationY(-0.2));
}

/// A stepped wire stand of three records leaning back, each on a bar
/// with a bar behind it.
void _recordStand(ShapeKit k) {
  const r = 0.0025, hx = 0.172, lean = 0.17;
  const wire = _Look(_wire);
  const backL = _Look(_pic, tex: 'vr_coverBack');
  final records = [
    (0.07, 0.012, _coverLook),
    (0.0, 0.072, const _Look(_pic, tex: 'vr_coverLunar')),
    (-0.07, 0.132, const _Look(_pic, tex: 'vr_coverDub')),
  ];
  final ps = <_Pc>[];
  final side = <Vector3>[];
  final bars = <Vector3>[];
  for (final (i, (z, y, cover)) in records.indexed) {
    final m = Matrix4.translation(_v(0, y, z)) * Matrix4.rotationX(-lean);
    ps.addAll(
      _moved(
        _standing(
          _Look(_spines[i * 5 + 2], tex: 'vr_card'),
          front: cover,
          back: i == records.length - 1 ? backL : null,
        ),
        m,
      ),
    );
    // Its bar underneath, its bar behind (touching its back).
    final under = _v(0, y - r - 0.0005, z);
    final behind = m.transformed3(_v(0, 0.2, -_coverH / 2 - r - 0.0004));
    bars
      ..add(under)
      ..add(behind);
    side
      ..add(_v(0, under.y, under.z))
      ..add(_v(0, behind.y, behind.z));
  }
  // The side frames: from the front foot up the bars' ends, down at
  // the back, along the floor.
  // (The loop starts and ends mid-floor, where its rings meet straight.)
  final mid = _v(0, r, (side.first.z + 0.03 + side.last.z) / 2);
  final path = [
    mid,
    _v(0, r, side.first.z + 0.03),
    ...side,
    _v(0, r, side.last.z),
    mid,
  ];
  for (final sx in [-1.0, 1.0]) {
    ps.add(
      _Pc(
        agTube(
          [for (final p in path) _v(sx * hx, p.y, p.z)],
          r,
          caps: false,
          // (No flat side in the frame's plane: corners would overlap.)
          up: _v(1, 0, 0),
        ),
        wire,
      ),
    );
  }
  for (final b in bars) {
    ps.add(
      _Pc(
        agTube(
          [_v(-hx, b.y, b.z), _v(hx, b.y, b.z)],
          r,
          caps: false,
          up: _v(0, 0, 1),
        ),
        wire,
      ),
    );
  }
  _add(k, ps, Matrix4.rotationY(0.15));
}

// ------------------------------------------------------- inner sleeves

const _inner = 0.305, _innerH = 0.0045, _innerCx = 0.1;

/// A paper inner sleeve lying flat, a record half out of its open side,
/// its grooves showing through the sleeve's round hole.
void _innerPaper(ShapeKit k) {
  const f = _inner / 2, ry = 0.0025;
  const paper = _Look(_paper, tex: 'vr_inner');
  final chord = math.sqrt(_r12 * _r12 - (f - _innerCx) * (f - _innerCx));
  _add(k, [
    ..._holedSleeve(_inner, _innerH, 0.045, 0.05, paper, paper, right: false),
    _Pc(_wall(ry, _innerH, 0.045, out: false, seg: 24), paper),
    // The open side: above the record, and down to the floor beyond it.
    ..._face(
      _v(f, _innerH, f),
      _v(0, 0, -_inner),
      _v(0, -_innerH, 0),
      paper,
      ss: _cuts([0.5 - chord / _inner, 0.5 + chord / _inner]),
      ts: _cuts([(_innerH - ry) / _innerH]),
      keep: (m) => m.z.abs() > chord || m.y > ry,
    ),
    ..._record(cx: _innerCx, alt: 'vr_marble', labelAlt: 'vr_labelLunar'),
  ], Matrix4.rotationY(-0.1));
}

/// A clear poly inner sleeve lying flat, a record half out of it.
void _innerPoly(ShapeKit k) {
  const f = _inner / 2;
  const poly = _Look(_poly, group: 'clear');
  _add(k, [
    ..._face(
      _v(-f, _innerH + 0.0005, -f),
      _v(_inner, 0, 0),
      _v(0, 0, _inner),
      poly,
      ss: _even(4),
      ts: _even(4),
    ),
    ..._record(
      cx: _innerCx,
      y0: 0.0005,
      face: 'vr_splatter',
      alt: 'vr_glitter',
      label: 'vr_labelVolt',
      labelAlt: 'vr_labelDub',
    ),
  ], Matrix4.rotationY(0.12));
}

// ---------------------------------------------------------- catalogue

RoomObjectType _type(
  String id,
  String label,
  void Function(ShapeKit k) f, {
  String? swap,
  List<String>? looks,
  String group = 'Small things',
  bool small = true,
}) => RoomObjectType(
  id,
  label,
  group,
  1,
  1,
  agTop(f),
  f,
  small: small,
  tags: RoomTags(swap: swap, looks: looks),
);

/// The records, the turntables, the bin and the stand.
final vinylObjects = <RoomObjectType>[
  _type(
    'vrRecord',
    '12 inch record',
    _record12,
    swap: 'Other label',
    looks: [for (final (n, _, _) in _pressings) n],
  ),
  _type(
    'vrRecordSleeve',
    'Record in its cover',
    _recordSleeve,
    swap: _covers[0].$1,
    looks: [for (final (n, _) in _covers.skip(1)) n],
  ),
  _type(
    'vrSingle',
    '7 inch single in its sleeve',
    _single7,
    swap: 'Striped sleeve',
    looks: const ['Hand-written sleeve'],
  ),
  _type(
    'vrTurntable',
    'Turntable',
    _turntable,
    swap: 'Other record',
    group: 'Electronics',
  ),
  _type(
    'vrAcrylicDeck',
    'Clear acrylic turntable',
    _acrylicDeck,
    swap: 'Other record',
    group: 'Electronics',
  ),
  _type(
    'vrRecordBin',
    'Clear bin of records',
    _recordBin,
    swap: _covers[0].$1,
    looks: [for (final (n, _) in _covers.skip(1)) n],
    group: 'Storage',
  ),
  _type(
    'vrRecordStand',
    'Wire record stand',
    _recordStand,
    swap: _covers[0].$1,
    looks: [for (final (n, _) in _covers.skip(1)) n],
    group: 'Storage',
  ),
  _type(
    'vrInnerPaper',
    'Paper inner sleeve with a record',
    _innerPaper,
    swap: 'Other record',
  ),
  _type(
    'vrInnerPoly',
    'Clear inner sleeve with a record',
    _innerPoly,
    swap: 'Other record',
  ),
];

const _vinylSlot = ColourSlot('body', [vinylBlack], textures: {...vinylFaces});
const _labels12 = {
  'vr_labelKomet',
  'vr_labelHiFi',
  'vr_labelLunar',
  'vr_labelVolt',
  'vr_labelTest',
  'vr_labelDub',
};
const _coverTexes = {
  'vr_coverHeat',
  'vr_coverRobot',
  'vr_coverLunar',
  'vr_coverDub',
};

/// Each model's colour slots: the pressing or the main part (`body`),
/// covers, sleeves or plates (`trim`), labels or metal (`accent`).
final vinylSlots = <String, List<ColourSlot>>{
  'vrRecord': const [
    _vinylSlot,
    ColourSlot('accent', [_pic], textures: _labels12),
  ],
  'vrRecordSleeve': const [
    ColourSlot('body', [_pic], textures: _coverTexes),
    ColourSlot('trim', [vinylBlack], textures: {...vinylFaces}),
    ColourSlot('accent', [_card]),
  ],
  'vrSingle': const [
    ColourSlot(
      'body',
      [_pic],
      textures: {'vr_7sun', 'vr_7stripes', 'vr_7kraft'},
    ),
    ColourSlot(
      'accent',
      [_pic],
      textures: {'vr_7labelKomet', 'vr_7labelVolt', 'vr_7labelHand'},
    ),
    ColourSlot('trim', [_card]),
  ],
  'vrTurntable': const [
    ColourSlot('body', [_walnut]),
    ColourSlot('trim', [_plate]),
    ColourSlot('accent', [_alu]),
  ],
  'vrAcrylicDeck': const [
    ColourSlot('body', [_acrylic]),
    ColourSlot('trim', [_gold]),
    ColourSlot('accent', [_alu]),
  ],
  'vrRecordBin': const [
    ColourSlot('body', [_acrylic]),
    ColourSlot('trim', [_pic], textures: _coverTexes),
  ],
  'vrRecordStand': const [
    ColourSlot('body', [_wire]),
    ColourSlot('trim', [_pic], textures: _coverTexes),
  ],
  'vrInnerPaper': const [
    ColourSlot('body', [_paper]),
    ColourSlot('trim', [_pic], textures: {...vinylFaces}),
    ColourSlot('accent', [_pic], textures: _labels12),
  ],
  'vrInnerPoly': const [
    ColourSlot('body', [_poly]),
    ColourSlot('trim', [_pic], textures: {...vinylFaces}),
    ColourSlot('accent', [_pic], textures: _labels12),
  ],
};

/// Colourways from (id, name, body, trim, accent) rows; [muted]: the
/// calm one's id; [clear]: the clear ones' see-through slots, by id.
List<RoomColourway> _ways(
  List<(String, String, int?, int?, int?)> rows, {
  String? muted,
  Map<String, Set<String>> clear = const {},
}) => [
  for (final (id, name, b, t, a) in rows)
    RoomColourway(
      id,
      name,
      colours: {'body': ?b, 'trim': ?t, 'accent': ?a},
      muted: id == muted,
      clear: clear[id] ?? const {},
    ),
];

/// The records' and turntables' colourways (after their own look). A
/// slot a row leaves out keeps its own colour.
final vinylColourways = <String, List<RoomColourway>>{
  for (final MapEntry(:key, :value) in _vinylWays.entries)
    key: [
      for (final w in value)
        RoomColourway(
          w.id,
          w.label,
          colours: {
            for (final s in vinylSlots[key] ?? const <ColourSlot>[])
              s.name: w.colours[s.name] ?? s.key,
          },
          muted: w.muted,
          clear: w.clear,
        ),
    ],
};

final _vinylWays = <String, List<RoomColourway>>{
  'vrRecord': _ways(
    [
      ('red', 'Red vinyl, cream label', 0xFFD8202E, null, 0xFFF2E8CC),
      (
        'clearOrange',
        'Clear orange, white label',
        0xFFF8A030,
        null,
        0xFFF6F2E8,
      ),
      ('clearBlue', 'Clear blue, yellow label', 0xFF4A8CF0, null, 0xFFFFD020),
      ('bone', 'Bone white, black label', 0xFFE8E0CC, null, 0xFF2A2830),
    ],
    muted: 'bone',
    clear: {
      'clearOrange': {'body'},
      'clearBlue': {'body'},
    },
  ),
  'vrRecordSleeve': _ways([
    ('blue', 'Blue cover, red vinyl', 0xFF2A4AC8, 0xFFD8202E, 0xFFE8E4DC),
    ('green', 'Green cover, orange vinyl', 0xFF3AB848, 0xFFF07A1C, 0xFFE8E4DC),
    ('violet', 'Violet cover, white vinyl', 0xFF7A3AC8, 0xFFF0ECE4, 0xFFF0E0F8),
    ('kraft', 'Kraft', 0xFFB09068, vinylBlack, 0xFFC8A070),
  ], muted: 'kraft'),
  'vrSingle': _ways([
    ('pink', 'Pink sleeve, lime label', 0xFFF06AA8, 0xFF2A2A30, 0xFF9CE04A),
    ('sky', 'Sky sleeve, red label', 0xFF6CC4F0, 0xFF2A2A30, 0xFFD8282E),
    ('black', 'Black sleeve, gold label', 0xFF2A2830, 0xFFE8E4DC, 0xFFE0B848),
    ('kraft', 'Kraft', 0xFFC8A070, 0xFFB09068, 0xFFE8E0CC),
  ], muted: 'kraft'),
  'vrTurntable': _ways(
    [
      ('black', 'Gloss black, chrome', 0xFF2A2A30, 0xFFC8CCD4, 0xFFC8CCD4),
      (
        'clearRed',
        'Clear red plinth, gold arm',
        0xFFF0506A,
        0xFF2A2A30,
        0xFFE0C060,
      ),
      ('white', 'White, mint plate', 0xFFF0ECE4, 0xFF7AD8B8, 0xFFC8CCD4),
      ('orange', 'Orange, black plate', 0xFFF07418, 0xFF2A2A30, 0xFFE8E4DC),
    ],
    clear: {
      'clearRed': {'body'},
    },
  ),
  'vrAcrylicDeck': _ways([
    ('amber', 'Amber acrylic, gold', 0xFFF8B060, 0xFFE0B848, 0xFFE0C060),
    ('pink', 'Pink acrylic, chrome', 0xFFF4A0C8, 0xFFC8CCD4, 0xFFC8CCD4),
    ('blue', 'Blue acrylic, black feet', 0xFF90BCF8, 0xFF2A2A30, 0xFF2A2A30),
    ('smoke', 'Smoke', 0xFF9CA0A8, 0xFF5A5A62, 0xFF8A8C94),
  ], muted: 'smoke'),
  'vrRecordBin': _ways([
    ('pink', 'Pink bin', 0xFFF4A0C8, 0xFF2A4AC8, null),
    ('lime', 'Lime bin', 0xFFC0F078, 0xFFF06AA8, null),
    ('blue', 'Blue bin', 0xFF90BCF8, 0xFFF07A1C, null),
    ('smoke', 'Smoke', 0xFF9CA0A8, 0xFFB09068, null),
  ], muted: 'smoke'),
  'vrRecordStand': _ways([
    ('gold', 'Gold wire', 0xFFE0B848, 0xFF2A4AC8, null),
    ('red', 'Red wire', 0xFFD8282E, 0xFF18A8A0, null),
    ('mint', 'Mint wire', 0xFF7AD8B8, 0xFFF06AA8, null),
    ('white', 'White wire', 0xFFE8E4DC, 0xFFF07A1C, null),
  ]),
  'vrInnerPaper': _ways([
    ('pink', 'Pink paper, red vinyl', 0xFFF4C0D8, 0xFFD8202E, 0xFF1E1C22),
    ('blue', 'Blue paper, yellow vinyl', 0xFFB8D0F0, 0xFFFFD020, 0xFFD8282E),
    ('black', 'Black paper, white vinyl', 0xFF2A2830, 0xFFF0ECE4, 0xFFF07A1C),
    ('kraft', 'Kraft', 0xFFC8A070, vinylBlack, 0xFFE8E0CC),
  ], muted: 'kraft'),
  'vrInnerPoly': _ways([
    ('pink', 'Pink poly, blue vinyl', 0xFFF4A0C8, 0xFF2A62E0, 0xFFF2E8CC),
    ('mint', 'Mint poly, red vinyl', 0xFFB0F0D8, 0xFFD8202E, 0xFFFFD020),
    ('amber', 'Amber poly, violet vinyl', 0xFFF8C880, 0xFF7A3AC8, 0xFF9CE04A),
    ('smoke', 'Smoke', 0xFF9CA0A8, vinylBlack, 0xFFE8E0CC),
  ], muted: 'smoke'),
};
