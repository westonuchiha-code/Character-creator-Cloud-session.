/// Storage media and old tech as small decor and a few racks: plain
/// models ([storageObjects]) with their colour slots and colourways
/// ([storageSlots], [storageColourways]: colourways.dart reads them).
/// Floppy disks (8, 5.25 and 3.5 inch, a see-through 3.5 inch, a box of
/// ten), a small disc in its coloured shell, a disk card and a thin game
/// card of our own, a big disk cartridge, a tape data cartridge, mini
/// cassettes, an open reel spilling its tape, a bare hard drive
/// (storage_tech.dart: two beige drives, a carton of tapes, a home
/// computer with its monitor and data recorder, four CD racks).
///
/// Our own made-up makes, games and shapes (storage_art.dart), never a
/// real brand, console or computer. Each model's only options: its
/// colourway and its second picture (the swap: a printed label instead
/// of a hand-written one, the other game's art, another shelf of CDs).
///
/// True sizes: an 8 inch disk is 203 mm square, a 5.25 inch 133 mm, both
/// 1.6 mm thick; a 3.5 inch 90 × 94 × 3.3 mm; the small disc 72 × 68 × 5
/// mm; a jewel case 142 × 125 × 10.4 mm, a cassette box 111 × 69 × 17
/// mm; a hard drive 147 × 102 × 26 mm. Clear plastic (see-through shells,
/// reel flanges, the acrylic rack) is the `clear` group. Layers that lie
/// over each other face apart or stand at least 1 mm apart (no depth
/// buffer: docs/MODEL_RULES.md); things lying on the floor leave their
/// hidden bottoms out; holes are real holes.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agTop, agTube;
import 'catalogue.dart';
import 'colourways.dart';
import 'storage_art.dart'
    show cdSpineRows, fBoxFaces, fBoxH, fBoxW, kbCols, kbRows, tSpineRows;

part 'storage_tech.dart';

/// A colour picture's tint (it keeps its own colours).
const _pic = 0xFFFFFFFF;

const _sleeveBlack = 0xFF2A282E, _shell35 = 0xFF3A3C44, _metal = 0xFFC8CCD2;
const _clearRed = 0xFFF0506A, _clearBlue = 0xFF7AA8F0, _cardShell = 0xFFF2C21E;
const _gameCard = 0xFFEDEAE2, _bigShell = 0xFF2E2E36, _tapeShell = 0xFF34343C;
const _microDark = 0xFF2A2A30,
    _microClear = 0xFFDCE6EC,
    _tapeBrown = 0xFF5A3A24;
const _hubWhite = 0xFFE8E4DC, _flange = 0xFFB8D8F0, _alu = 0xFFB4B8C0;
const _pcbGreen = 0xFF1E6A3A, _dark = 0xFF26242C;

/// How a face looks: its colour, picture, the swap's picture and group;
/// the part of the face the picture spans ([rect]: s0, t0, s1, t1) and
/// the part of the picture it uses ([pic]: u0, v0, u1, v1). [inside]:
/// only in a clear colourway (a disc seen through the shell); [solid]:
/// never in one.
class _Look {
  const _Look(
    this.colour, {
    this.tex,
    this.alt,
    this.group = 'body',
    this.rect = (0, 0, 1, 1),
    this.pic = (0, 0, 1, 1),
    this.inside = false,
    this.solid = false,
  });
  final int colour;
  final String? tex, alt;
  final String group;
  final (double, double, double, double) rect, pic;
  final bool inside, solid;

  _Look only({bool inside = false, bool solid = false}) => _Look(
    colour,
    tex: tex,
    alt: alt,
    group: group,
    rect: rect,
    pic: pic,
    inside: inside,
    solid: solid,
  );

  AgP uv(double s, double t) {
    final (s0, t0, s1, t1) = rect;
    final (u0, v0, u1, v1) = pic;
    final a = (s - s0) / (s1 - s0), b = (t - t0) / (t1 - t0);
    return (u0 + a * (u1 - u0), v0 + b * (v1 - v0));
  }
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
      map: l.tex == null ? null : const TexMap.mesh(),
      inside: l.inside,
      solid: l.solid,
    );
  }
}

/// [ps] shown only in a clear colourway ([inside]) or never in one.
List<_Pc> _only(List<_Pc> ps, {bool inside = false}) => [
  for (final p in ps) _Pc(p.geo, p.look.only(inside: inside, solid: !inside)),
];

List<_Pc> _moved(List<_Pc> ps, Matrix4 m) => [for (final p in ps) p.moved(m)];

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

List<double> _even(int n) => [for (var i = 0; i <= n; i++) i / n];

/// A flat face: corner [o], [u] across and [v] down its picture, facing
/// v × u. Cut at [ss] (across) and [ts] (down), each cell looking as
/// [look] says at its middle (null: left out); [keep]: only the cells
/// whose middle it passes.
List<_Pc> _face(
  Vector3 o,
  Vector3 u,
  Vector3 v,
  _Look? Function(double s, double t) look, {
  List<double>? ss,
  List<double>? ts,
  bool Function(Vector3 mid)? keep,
}) {
  ss ??= const [0, 1];
  ts ??= const [0, 1];
  final out = v.cross(u);
  final by = <_Look, AgGeo>{};
  Vector3 at(double s, double t) => o + u * s + v * t;
  for (var i = 0; i + 1 < ss.length; i++) {
    for (var j = 0; j + 1 < ts.length; j++) {
      final s0 = ss[i], s1 = ss[i + 1], t0 = ts[j], t1 = ts[j + 1];
      if (s1 - s0 < 1e-9 || t1 - t0 < 1e-9) continue;
      final sm = (s0 + s1) / 2, tm = (t0 + t1) / 2;
      final l = look(sm, tm);
      if (l == null) continue;
      if (keep != null && !keep(at(sm, tm))) continue;
      (by[l] ??= AgGeo()).quad(
        at(s0, t0),
        at(s1, t0),
        at(s1, t1),
        at(s0, t1),
        l.uv(s0, t0),
        l.uv(s1, t0),
        l.uv(s1, t1),
        l.uv(s0, t1),
        out,
      );
    }
  }
  return [for (final e in by.entries) _Pc(e.value, e.key)];
}

_Look? Function(double, double) _all(_Look l) =>
    (_, _) => l;

/// A face's look and cuts.
class _F {
  _F(this.look, {List<double>? ss, List<double>? ts})
    : ss = ss ?? const [0, 1],
      ts = ts ?? const [0, 1];
  _F.plain(_Look l, {int nu = 1, int nv = 1})
    : look = _all(l),
      ss = _even(nu),
      ts = _even(nv);
  final _Look? Function(double s, double t) look;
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

List<double> _cuts(List<double> cuts) =>
    {0.0, ...cuts.where((c) => c > 0 && c < 1), 1.0}.toList()..sort();

bool _inR((double, double, double, double) r, double s, double t) =>
    s > r.$1 && s < r.$3 && t > r.$2 && t < r.$4;

/// The cuts of [rs]' edges, across and down.
(List<double>, List<double>) _rectCuts(
  List<(double, double, double, double)> rs, {
  int nu = 2,
  int nv = 2,
}) => (
  _cuts([
    ..._even(nu),
    for (final r in rs) ...[r.$1, r.$3],
  ]),
  _cuts([
    ..._even(nv),
    for (final r in rs) ...[r.$2, r.$4],
  ]),
);

// ------------------------------------------------------------- round

/// A flat ring at height [y] from [r0] to [r1] round ([cx], [cz]): its
/// picture laid flat over [fitR] round the middle, the front at its
/// bottom.
AgGeo _ring(
  double y,
  double r0,
  double r1, {
  bool up = true,
  double fitR = 0.06,
  double cx = 0,
  double cz = 0,
  int seg = 24,
}) {
  final g = AgGeo();
  Vector3 p(double r, double a) =>
      _v(cx + math.cos(a) * r, y, cz + math.sin(a) * r);
  AgP uv(double r, double a) =>
      (0.5 + math.cos(a) * r / (2 * fitR), 0.5 + math.sin(a) * r / (2 * fitR));
  final n = _v(0, up ? 1 : -1, 0);
  for (var k = 0; k < seg; k++) {
    final a0 = 2 * math.pi * k / seg, a1 = 2 * math.pi * (k + 1) / seg;
    if (r0 < 1e-9) {
      g.tri(p(0, 0), p(r1, a0), p(r1, a1), uv(0, 0), uv(r1, a0), uv(r1, a1), n);
    } else {
      g.quad(
        p(r0, a0),
        p(r1, a0),
        p(r1, a1),
        p(r0, a1),
        uv(r0, a0),
        uv(r1, a0),
        uv(r1, a1),
        uv(r0, a1),
        n,
      );
    }
  }
  return g;
}

/// A round wall from [y0] to [y1] at [r] round ([cx], [cz]), facing out
/// (or in).
AgGeo _wall(
  double y0,
  double y1,
  double r, {
  bool out = true,
  double cx = 0,
  double cz = 0,
  int seg = 24,
}) {
  final g = AgGeo();
  for (var k = 0; k < seg; k++) {
    final a0 = 2 * math.pi * k / seg, a1 = 2 * math.pi * (k + 1) / seg;
    final am = (a0 + a1) / 2;
    Vector3 p(double y, double a) =>
        _v(cx + math.cos(a) * r, y, cz + math.sin(a) * r);
    final n = _v(math.cos(am), 0, math.sin(am)) * (out ? 1 : -1);
    g.quad(
      p(y0, a0),
      p(y0, a1),
      p(y1, a1),
      p(y1, a0),
      (k / seg, 1),
      ((k + 1) / seg, 1),
      ((k + 1) / seg, 0),
      (k / seg, 0),
      n,
    );
  }
  return g;
}

/// A square [x0]..[x1] × [z0]..[z1] at height [y], facing up, with a
/// round hole of [r] at its middle: its picture as [look] lays it over
/// the face [fx0]..[fx1] × [fz0]..[fz1].
_Pc _holed(
  double y,
  double x0,
  double x1,
  double z0,
  double z1,
  double r,
  _Look look,
  (double, double, double, double) face,
) {
  final g = AgGeo();
  final cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
  final hx = (x1 - x0) / 2, hz = (z1 - z0) / 2;
  final (fx0, fz0, fx1, fz1) = face;
  AgP uv(Vector3 p) =>
      look.uv((p.x - fx0) / (fx1 - fx0), (p.z - fz0) / (fz1 - fz0));
  const n = 16;
  Vector3 circle(int k) {
    final a = 2 * math.pi * k / n;
    return _v(cx + math.cos(a) * r, y, cz + math.sin(a) * r);
  }

  Vector3 edge(int k) {
    final a = 2 * math.pi * k / n;
    final c = math.cos(a), s = math.sin(a);
    final t = math.min(
      c.abs() < 1e-9 ? 1e9 : hx / c.abs(),
      s.abs() < 1e-9 ? 1e9 : hz / s.abs(),
    );
    return _v(cx + c * t, y, cz + s * t);
  }

  for (var k = 0; k < n; k++) {
    final a = circle(k), b = circle(k + 1), c = edge(k + 1), d = edge(k);
    g.quad(a, b, c, d, uv(a), uv(b), uv(c), uv(d), _v(0, 1, 0));
  }
  return _Pc(g, look);
}

/// A thin card or shell [w] across, [d] deep and [h] thick lying on
/// [y0]: its top in looks ([top], cut at [ss], [ts]), its edges [edge]
/// (the front's cells by [front]), [corners] cut off [c] (0: front
/// right, 1: front left, 2: back left, 3: back right); [keep]: only the
/// cells whose middle it passes; [hole]: (x, z, half-square, radius) of
/// a round hole through the top.
List<_Pc> _slab(
  double w,
  double d,
  double h, {
  required _Look? Function(double s, double t) top,
  List<double> ss = const [],
  List<double> ts = const [],
  required _Look edge,
  _Look? Function(double s, double t)? front,
  List<double> frontCuts = const [],
  Set<int> corners = const {},
  double c = 0.003,
  double y0 = 0,
  bool Function(Vector3 mid)? keep,
  List<double> zCuts = const [],
  (double, double, double, double)? hole,
}) {
  final x0 = -w / 2, x1 = w / 2, z0 = -d / 2, z1 = d / 2;
  const at = [(1, 1), (-1, 1), (-1, -1), (1, -1)];
  bool inCorner(Vector3 m) {
    for (final i in corners) {
      final (sx, sz) = at[i];
      if ((m.x - sx * w / 2).abs() < c - 1e-7 &&
          (m.z - sz * d / 2).abs() < c - 1e-7) {
        return true;
      }
    }
    return false;
  }

  bool inHole(Vector3 m) =>
      hole != null &&
      m.y > y0 + h - 1e-6 &&
      (m.x - hole.$1).abs() < hole.$3 &&
      (m.z - hole.$2).abs() < hole.$3;
  final cw = c / w, cd = c / d;
  final hs = hole == null
      ? <double>[]
      : [(hole.$1 - hole.$3 - x0) / w, (hole.$1 + hole.$3 - x0) / w];
  final ht = hole == null
      ? <double>[]
      : [(hole.$2 - hole.$3 - z0) / d, (hole.$2 + hole.$3 - z0) / d];
  final eL = edge;
  final ps = _box(
    x0,
    x1,
    y0,
    y0 + h,
    z0,
    z1,
    keep: (m) => !inCorner(m) && !inHole(m) && (keep == null || keep(m)),
    top: _F(
      top,
      ss: _cuts([...ss, cw, 1 - cw, ...hs]),
      ts: _cuts([...ts, cd, 1 - cd, ...ht, for (final z in zCuts) z / d + 0.5]),
    ),
    front: _F(front ?? _all(eL), ss: _cuts([...frontCuts, cw, 1 - cw, 0.5])),
    back: _F(_all(eL), ss: _cuts([cw, 1 - cw, 0.5])),
    left: _F(
      _all(eL),
      ss: _cuts([cd, 1 - cd, for (final z in zCuts) z / d + 0.5]),
    ),
    right: _F(
      _all(eL),
      ss: _cuts([cd, 1 - cd, for (final z in zCuts) 0.5 - z / d]),
    ),
  );
  for (final i in corners) {
    final (sx, sz) = at[i];
    final cx = sx * w / 2, cz = sz * d / 2;
    final a = _v(cx - sx * c, y0 + h, cz), b = _v(cx, y0 + h, cz - sz * c);
    final m = _v(cx - sx * c, y0 + h, cz - sz * c);
    final s = (m.x - x0) / w, t = (m.z - z0) / d;
    if (keep != null && !keep(_v(cx - sx * c / 3, y0 + h, cz - sz * c / 3))) {
      continue;
    }
    final l = top(s + sx * cw / 3, t + sz * cd / 3);
    if (l != null) {
      AgP uv(Vector3 p) => l.uv((p.x - x0) / w, (p.z - z0) / d);
      ps.add(_Pc(AgGeo()..tri(m, a, b, uv(m), uv(a), uv(b), _v(0, 1, 0)), l));
    }
    final g = AgGeo()
      ..quad(
        a,
        b,
        _v(b.x, y0, b.z),
        _v(a.x, y0, a.z),
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        _v(sx.toDouble(), 0, sz.toDouble()),
      );
    ps.add(_Pc(g, eL));
  }
  return ps;
}

// ---------------------------------------------------------- floppies

const _edgeLook = 'tp_edge';

/// A floppy in its paper sleeve lying on [y0]: [size] square, its
/// label at [label] (s0, t0, s1, t1 of the top), its head slot at
/// [slot], the index hole at [index]; the sleeve's round hole of
/// [sleeveR] showing the disk's ring down to its own hole of [diskR].
List<_Pc> _sleeved(
  double size, {
  required (double, double, double, double) label,
  required (double, double, double, double) slot,
  required (double, double, double, double) index,
  required double sleeveR,
  required double diskR,
  required String tex,
  required String alt,
  double y0 = 0,
}) {
  const h = 0.0016;
  const sleeve = _Look(_sleeveBlack, tex: 'sg_sleeve');
  final labelL = _Look(_pic, tex: tex, alt: alt, rect: label);
  final slotL = _Look(_pic, tex: 'sg_oxide', rect: slot);
  const indexL = _Look(0xFF4A3020);
  final sq = sleeveR + 0.006;
  final (cs, ct) = _rectCuts([label, slot, index], nu: 4, nv: 4);
  _Look look(double s, double t) => _inR(label, s, t)
      ? labelL
      : _inR(slot, s, t)
      ? slotL
      : _inR(index, s, t)
      ? indexL
      : sleeve;
  final f = size / 2;
  return [
    ..._slab(
      size,
      size,
      h,
      y0: y0,
      top: look,
      ss: cs,
      ts: ct,
      edge: const _Look(_sleeveBlack, tex: _edgeLook),
      hole: (0, 0, sq, sleeveR),
    ),
    _holed(y0 + h, -sq, sq, -sq, sq, sleeveR, sleeve, (-f, -f, f, f)),
    // Through the hole: the sleeve's cut edge, the disk's ring (its hub
    // ring a shade lighter) and the disk's own hole.
    _Pc(
      _wall(y0 + h / 2, y0 + h, sleeveR, out: false, seg: 16),
      const _Look(_sleeveBlack),
    ),
    _Pc(
      _ring(y0 + h / 2, diskR, sleeveR, fitR: sleeveR, seg: 16),
      const _Look(0xFF7A5A40, tex: 'sg_reelPack'),
    ),
    _Pc(
      _wall(y0, y0 + h / 2, diskR, out: false, seg: 16),
      const _Look(_tapeBrown),
    ),
  ];
}

void _floppy8(ShapeKit k) => _add(
  k,
  _sleeved(
    0.203,
    label: (0.56, 0.05, 0.93, 0.21),
    slot: (0.47, 0.66, 0.53, 0.9),
    index: (0.36, 0.49, 0.38, 0.51),
    sleeveR: 0.026,
    diskR: 0.019,
    tex: 'sg_f8LabelA',
    alt: 'sg_f8LabelB',
  ),
  Matrix4.rotationY(0.12),
);

void _floppy5(ShapeKit k) => _add(
  k,
  _sleeved(
    0.133,
    label: (0.06, 0.04, 0.66, 0.25),
    slot: (0.455, 0.69, 0.545, 0.94),
    index: (0.36, 0.48, 0.385, 0.505),
    sleeveR: 0.0195,
    diskR: 0.0143,
    tex: 'sg_f5LabelA',
    alt: 'sg_f5LabelB',
  ),
  Matrix4.rotationY(-0.18),
);

/// A 3.5 inch disk's parts, as parts of its top (s across, t from the
/// back): the label's recess and the shutter at the front.
const _f35Label = (0.12, 0.04, 0.88, 0.56);
const _f35Shutter = (0.2333, 0.649, 0.7667, 1.0);

/// A 3.5 inch disk lying on [y0], its shutter to the front, the front
/// right corner cut; [clear]: a see-through shell (the disk inside it);
/// [keep]: only what it passes.
List<_Pc> _disk35({
  bool clear = false,
  double y0 = 0,
  bool Function(Vector3 mid)? keep,
  List<double> zCuts = const [],
  String tex = 'sg_f35LabelA',
  String alt = 'sg_f35LabelB',
}) {
  const w = 0.09, d = 0.094, h = 0.0033;
  final shell = clear
      ? const _Look(_clearBlue, group: 'clear')
      : const _Look(_shell35, tex: 'sg_f35Shell');
  final edge = clear
      ? const _Look(_clearBlue, group: 'clear')
      : const _Look(_shell35, tex: _edgeLook);
  final labelL = _Look(_pic, tex: tex, alt: alt, rect: _f35Label);
  const shutter = _Look(_metal, tex: 'sg_shutter', rect: _f35Shutter);
  const wrap = _Look(
    _metal,
    tex: 'sg_shutterPlain',
    rect: (0.2333, 0, 0.7667, 1),
  );
  final (cs, ct) = _rectCuts([_f35Label, _f35Shutter], nu: 3, nv: 3);
  return [
    ..._slab(
      w,
      d,
      h,
      y0: y0,
      keep: keep,
      zCuts: zCuts,
      corners: const {0},
      top: (s, t) => _inR(_f35Shutter, s, t)
          ? shutter
          : _inR(_f35Label, s, t)
          ? labelL
          : shell,
      ss: cs,
      ts: ct,
      edge: edge,
      front: (s, t) => s > 0.2333 && s < 0.7667 ? wrap : edge,
      frontCuts: const [0.2333, 0.7667],
    ),
    if (clear)
      _Pc(
        _ring(y0 + 0.0012, 0, 0.043, fitR: 0.043, cz: -0.002),
        const _Look(_pic, tex: 'sg_media'),
      ),
  ];
}

void _floppy35(ShapeKit k) => _add(k, [
  ..._disk35(),
  // (Clear: the disc and the shell's bottom.)
  _Pc(
    _ring(0.0012, 0, 0.043, fitR: 0.043, cz: -0.002),
    const _Look(_pic, tex: 'sg_media', inside: true),
  ),
  ..._bottom(0.09, 0.094, _shell35, corners: const {0}, c: 0.003),
], Matrix4.rotationY(0.2));

/// A clear shell's bottom ([w] × [d] at y = 0, facing down, its
/// [corners] cut [c] as [_slab]'s): only in a clear colourway.
List<_Pc> _bottom(
  double w,
  double d,
  int shell, {
  Set<int> corners = const {},
  double c = 0.003,
}) {
  const at = [(1, 1), (-1, 1), (-1, -1), (1, -1)];
  final look = _Look(shell, inside: true);
  final ps = _box(
    -w / 2,
    w / 2,
    0,
    0,
    -d / 2,
    d / 2,
    keep: (m) {
      for (final i in corners) {
        final (sx, sz) = at[i];
        if ((m.x - sx * w / 2).abs() < c - 1e-7 &&
            (m.z - sz * d / 2).abs() < c - 1e-7) {
          return false;
        }
      }
      return true;
    },
    bottom: _F(
      _all(look),
      ss: _cuts([c / w, 1 - c / w, 0.5]),
      ts: _cuts([c / d, 1 - c / d, 0.5]),
    ),
  );
  for (final i in corners) {
    final (sx, sz) = at[i];
    final cx = sx * w / 2, cz = sz * d / 2;
    ps.add(
      _Pc(
        AgGeo()..tri(
          _v(cx - sx * c, 0, cz - sz * c),
          _v(cx - sx * c, 0, cz),
          _v(cx, 0, cz - sz * c),
          (0, 0),
          (1, 0),
          (0, 1),
          _v(0, -1, 0),
        ),
        look,
      ),
    );
  }
  return ps;
}

void _floppy35Clear(ShapeKit k) =>
    _add(k, _disk35(clear: true), Matrix4.rotationY(-0.15));

/// A box of ten 3.5 inch disks, its end open to the right, the top disk
/// pulled half out of it.
void _floppyBox(ShapeKit k) {
  const x = 0.049, h = 0.036, z = 0.048, wall = 0.001;
  _Look net(String face) {
    final (fx, fy, fw, fh) = fBoxFaces[face]!;
    return _Look(
      _pic,
      tex: 'sg_fBoxA',
      alt: 'sg_fBoxB',
      pic: (fx / fBoxW, fy / fBoxH, (fx + fw) / fBoxW, (fy + fh) / fBoxH),
    );
  }

  const rim = _Look(0xFFE0D8C4);
  const inside = _Look(0xFF6E6252, tex: 'sg_fBoxIn');
  final ps = <_Pc>[
    ..._box(
      -x,
      x,
      0,
      h,
      -z,
      z,
      top: _F.plain(net('top'), nu: 3, nv: 3),
      front: _F.plain(net('spine'), nu: 3),
      back: _F.plain(net('back'), nu: 3),
      left: _F.plain(net('end'), nu: 2),
    ),
    // The open end: the board's edge round it, the inside a way in.
    ..._face(_v(x, h, z), _v(0, 0, -2 * z), _v(0, -wall, 0), _all(rim)),
    ..._face(_v(x, h, z), _v(0, 0, -wall), _v(0, -h, 0), _all(rim)),
    ..._face(_v(x, h, -z + wall), _v(0, 0, -wall), _v(0, -h, 0), _all(rim)),
    ..._face(
      _v(x - 0.02, h - wall, z - wall),
      _v(0, 0, -2 * (z - wall)),
      _v(0, -(h - wall), 0),
      _all(inside),
      ss: _even(2),
    ),
    ..._face(
      _v(x - 0.02, h - wall, -z + wall),
      _v(0, 0, 2 * (z - wall)),
      _v(0.02, 0, 0),
      _all(const _Look(0xFF6E6252)),
      ts: _even(2),
    ),
    ..._face(
      _v(x, h - wall, z - wall),
      _v(-0.02, 0, 0),
      _v(0, -(h - wall), 0),
      _all(const _Look(0xFF6E6252)),
    ),
    ..._face(
      _v(x - 0.02, h - wall, -z + wall),
      _v(0.02, 0, 0),
      _v(0, -(h - wall), 0),
      _all(const _Look(0xFF6E6252)),
    ),
    // The top disk, turned a quarter (its shutter end out of the box):
    // only its part beyond the box's end (2 mm in).
    ..._moved(
      _disk35(
        y0: h - wall - 0.0045,
        keep: (m) => m.z > 0.002,
        zCuts: const [0.002],
      ),
      Matrix4.translation(_v(0.045, 0, 0)) * Matrix4.rotationY(math.pi / 2),
    ),
  ];
  _add(k, ps, Matrix4.rotationY(0.25));
}

// --------------------------------------------------- disc and cards

/// The small disc in its see-through coloured shell: the label on the
/// back half, the metal shutter across the front, the silver disc seen
/// through the rest.
void _miniDisc(ShapeKit k) {
  const w = 0.072, d = 0.068, h = 0.005;
  const label = (0.1, 0.05, 0.9, 0.42), shut = (0.15, 0.6, 0.85, 1.0);
  const clear = _Look(_clearRed, group: 'clear');
  const labelL = _Look(
    _pic,
    tex: 'sg_mdLabelA',
    alt: 'sg_mdLabelB',
    rect: label,
  );
  const shutter = _Look(_metal, tex: 'sg_shutterPlain', rect: shut);
  const wrap = _Look(_metal, tex: 'sg_shutterPlain', rect: (0.15, 0, 0.85, 1));
  final (cs, ct) = _rectCuts([label, shut], nu: 3, nv: 3);
  final ps = [
    ..._slab(
      w,
      d,
      h,
      corners: const {0, 1},
      c: 0.002,
      top: (s, t) => _inR(shut, s, t)
          ? shutter
          : _inR(label, s, t)
          ? labelL
          : clear,
      ss: cs,
      ts: ct,
      edge: clear,
      front: (s, _) => s > 0.15 && s < 0.85 ? wrap : clear,
      frontCuts: const [0.15, 0.85],
    ),
    _Pc(
      _ring(h / 2, 0, 0.032, fitR: 0.032),
      const _Look(_pic, tex: 'sg_mdDisc'),
    ),
  ];
  _add(k, ps, Matrix4.rotationY(0.3));
}

/// A game disk card of our own: a flat shell with its front corners
/// cut, ribbed grips down both sides, the art label on the back half, a
/// metal shutter with a pill window at the front.
void _diskCard(ShapeKit k) {
  const art = (0.12, 0.05, 0.88, 0.55), shut = (0.27, 0.64, 0.73, 0.95);
  const shell = _Look(_cardShell, tex: 'sg_dcShell');
  const artL = _Look(_pic, tex: 'sg_dcArtA', alt: 'sg_dcArtB', rect: art);
  const shutter = _Look(_metal, tex: 'sg_shutterPill', rect: shut);
  final (cs, ct) = _rectCuts([art, shut], nu: 3, nv: 3);
  _add(
    k,
    _slab(
      0.086,
      0.104,
      0.0046,
      corners: const {0, 1},
      c: 0.006,
      top: (s, t) => _inR(shut, s, t)
          ? shutter
          : _inR(art, s, t)
          ? artL
          : shell,
      ss: cs,
      ts: ct,
      edge: const _Look(_cardShell, tex: _edgeLook),
    )..addAll([
      // (Clear: the disc on its hub and the shell's bottom.)
      _Pc(
        _ring(0.0023, 0, 0.037, fitR: 0.037, cz: 0.006),
        const _Look(_pic, tex: 'sg_media', inside: true),
      ),
      ..._bottom(0.086, 0.104, _cardShell, corners: const {0, 1}, c: 0.006),
    ]),
    Matrix4.rotationY(-0.25),
  );
}

/// A thin game card of our own: its art over two thirds, gold contacts
/// at its front end, one corner cut.
///
/// Clear, it is 2.4 mm thick (its layers stand 2 mm off each other: no
/// depth buffer), its green board its bottom.
void _gameCardModel(ShapeKit k) {
  const art = (0.03, 0.05, 0.97, 0.7), pins = (0.03, 0.75, 0.97, 0.96);
  const body = _Look(_gameCard, tex: 'sg_plastic');
  const artL = _Look(_pic, tex: 'sg_gcArtA', alt: 'sg_gcArtB', rect: art);
  const pinL = _Look(_pic, tex: 'sg_gcPins', rect: pins);
  final (cs, ct) = _rectCuts([art, pins], nu: 3, nv: 2);
  List<_Pc> card(double h) => _slab(
    0.086,
    0.054,
    h,
    corners: const {1},
    c: 0.004,
    top: (s, t) => _inR(art, s, t)
        ? artL
        : _inR(pins, s, t)
        ? pinL
        : body,
    ss: cs,
    ts: ct,
    edge: const _Look(_gameCard, tex: _edgeLook),
  );
  _add(k, [
    ..._only(card(0.0018)),
    ..._only(card(0.0024), inside: true),
    // The board, a little smaller than the card, is its bottom (a clear
    // bottom under it would lie within a millimetre of it).
    ..._face(
      _v(-0.04, 0.0001, -0.024),
      _v(0.08, 0, 0),
      _v(0, 0, 0.046),
      _all(const _Look(_pic, tex: 'sg_pcb', inside: true)),
      ss: _even(2),
    ),
  ], Matrix4.rotationY(0.35));
}

// ----------------------------------------------------- cartridges

/// A big removable-disk cartridge: thick, its back corners cut, a big
/// metal shutter with ribs either side, the label below it.
void _bigCart(ShapeKit k) {
  const shut = (0.3, 0.05, 0.7, 0.46), label = (0.12, 0.55, 0.88, 0.93);
  const shell = _Look(_bigShell, tex: 'sg_bcShell');
  const shutter = _Look(_metal, tex: 'sg_shutter', rect: shut);
  const labelL = _Look(
    _pic,
    tex: 'sg_bcLabelA',
    alt: 'sg_bcLabelB',
    rect: label,
  );
  final (cs, ct) = _rectCuts([shut, label], nu: 3, nv: 3);
  _add(
    k,
    _slab(
      0.136,
      0.14,
      0.009,
      corners: const {2, 3},
      c: 0.006,
      top: (s, t) => _inR(shut, s, t)
          ? shutter
          : _inR(label, s, t)
          ? labelL
          : shell,
      ss: cs,
      ts: ct,
      edge: const _Look(_bigShell, tex: _edgeLook),
    )..addAll([
      // (Clear: the disc and the shell's bottom.)
      _Pc(
        _ring(0.0045, 0, 0.058, fitR: 0.058, cz: 0.004),
        const _Look(_pic, tex: 'sg_media', inside: true),
      ),
      ..._bottom(0.136, 0.14, _bigShell, corners: const {2, 3}, c: 0.006),
    ]),
    Matrix4.rotationY(0.18),
  );
}

/// A tape data cartridge: a dark square shell, a window over its reel,
/// the label along its front edge, the write-protect slider beside it.
void _dataTape(ShapeKit k) {
  const win = (0.25, 0.18, 0.75, 0.6), label = (0.12, 0.2, 0.88, 0.8);
  const shell = _Look(_tapeShell, tex: 'sg_plastic');
  const winL = _Look(_pic, tex: 'sg_dtWindow', rect: win, solid: true);
  const labelL = _Look(
    _pic,
    tex: 'sg_dtLabelA',
    alt: 'sg_dtLabelB',
    rect: label,
  );
  const end = _Look(_tapeShell, tex: 'sg_dtEnd');
  final (cs, ct) = _rectCuts([win], nu: 3, nv: 3);
  _add(
    k,
    _slab(
      0.102,
      0.105,
      0.0215,
      corners: const {0},
      c: 0.008,
      top: (s, t) => _inR(win, s, t) ? winL : shell,
      ss: cs,
      ts: ct,
      edge: const _Look(_tapeShell, tex: _edgeLook),
      front: (s, t) => _inR(label, s, t) ? labelL : end,
      frontCuts: const [0.12, 0.88],
    )..addAll(_dataTapeInside(win)),
    Matrix4.rotationY(-0.22),
  );
}

/// What a clear data cartridge shows: plain plastic where the printed
/// window was, the metal base plate under it, two tape packs on their
/// hubs and the tape run along the front.
List<_Pc> _dataTapeInside((double, double, double, double) win) {
  const w = 0.102, d = 0.105, h = 0.0215;
  final (s0, t0, s1, t1) = win;
  return [
    ..._face(
      _v(-w / 2 + s0 * w, h, -d / 2 + t0 * d),
      _v((s1 - s0) * w, 0, 0),
      _v(0, 0, (t1 - t0) * d),
      _all(const _Look(_tapeShell, inside: true)),
      ss: _even(2),
    ),
    ..._bottom(w, d, _alu, corners: const {0}, c: 0.008),
    ..._reelIn(-0.025, -0.008, 0.022, 0.0075, 0.0139, 0.006, 0.0155),
    ..._reelIn(0.025, -0.008, 0.015, 0.0075, 0.0139, 0.006, 0.0155),
    _Pc(
      _tapeRun(
        const [
          (-0.0404, 0.0077),
          (-0.042, 0.044),
          (0.04, 0.044),
          (0.0356, 0.0028),
        ],
        0.0075,
        0.0139,
      ),
      const _Look(_tapeBrown, inside: true),
    ),
  ];
}

/// A tape pack [r] round ([cx], [cz]) from [y0] up to [y1] on its white
/// hub (from [h0] up to [h1], a hole through it): only in a clear
/// colourway.
List<_Pc> _reelIn(
  double cx,
  double cz,
  double r,
  double y0,
  double y1,
  double h0,
  double h1, {
  double hub = 0.0055,
}) {
  const tape = _Look(_tapeBrown, inside: true);
  const pack = _Look(0xFF4A3426, inside: true);
  const white = _Look(_hubWhite, inside: true);
  return [
    _Pc(_wall(y0, y1, r, cx: cx, cz: cz, seg: 20), tape),
    _Pc(_ring(y1, hub, r, cx: cx, cz: cz, seg: 20), pack),
    _Pc(_ring(y0, hub, r, up: false, cx: cx, cz: cz, seg: 20), pack),
    _Pc(_wall(y1, h1, hub, cx: cx, cz: cz, seg: 12), white),
    _Pc(_wall(h0, y0, hub, cx: cx, cz: cz, seg: 12), white),
    _Pc(_ring(h1, hub * 0.6, hub, cx: cx, cz: cz, seg: 12), white),
    _Pc(_ring(h0, hub * 0.6, hub, up: false, cx: cx, cz: cz, seg: 12), white),
    _Pc(
      _wall(h0, h1, hub * 0.6, out: false, cx: cx, cz: cz, seg: 12),
      const _Look(_dark, inside: true),
    ),
  ];
}

/// Tape on its edge from [y0] up to [y1] along [path] ((x, z)): both
/// sides.
AgGeo _tapeRun(List<AgP> path, double y0, double y1) {
  final g = AgGeo();
  for (var i = 0; i + 1 < path.length; i++) {
    final (x0, z0) = path[i];
    final (x1, z1) = path[i + 1];
    final dx = x1 - x0, dz = z1 - z0;
    final l = math.sqrt(dx * dx + dz * dz);
    final n = _v(dz / l, 0, -dx / l);
    for (final side in [1.0, -1.0]) {
      final o = n * (0.00015 * side);
      g.quad(
        _v(x0, y0, z0) + o,
        _v(x1, y0, z1) + o,
        _v(x1, y1, z1) + o,
        _v(x0, y1, z0) + o,
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        n * side,
      );
    }
  }
  return g;
}

// ----------------------------------------------------------- tapes

/// A mini cassette (50 × 33 × 7.5 mm) lying on y = 0, head end to the
/// front: a dark one with its label and window, or a clear one (its two
/// tape packs seen through it, a label on top).
List<_Pc> _micro({required bool clear}) {
  const w = 0.05, d = 0.033, h = 0.0075;
  const label = (0.08, 0.06, 0.92, 0.38), win = (0.24, 0.44, 0.76, 0.74);
  final shell = clear
      ? const _Look(_microClear, group: 'clear')
      : const _Look(_microDark, tex: 'sg_plastic');
  final labelL = clear
      ? const _Look(_pic, tex: 'sg_mcLabelB', alt: 'sg_mcLabelA', rect: label)
      : const _Look(_pic, tex: 'sg_mcLabelA', alt: 'sg_mcLabelB', rect: label);
  const winL = _Look(_pic, tex: 'tp_casWindow', rect: win, solid: true);
  final (cs, ct) = _rectCuts([label, win], nu: 2, nv: 2);
  return [
    ..._slab(
      w,
      d,
      h,
      top: (s, t) => _inR(label, s, t)
          ? labelL
          : !clear && _inR(win, s, t)
          ? winL
          : shell,
      ss: cs,
      ts: ct,
      edge: clear ? shell : const _Look(_microDark, tex: _edgeLook),
      front: clear ? null : _all(const _Look(_microDark, tex: 'tp_casHead')),
    ),
    // (The dark one, clear: plain plastic where its window was printed,
    // its bottom, the tape packs as the clear one has them.)
    if (!clear) ...[
      ..._face(
        _v(-w / 2 + win.$1 * w, h, -d / 2 + win.$2 * d),
        _v((win.$3 - win.$1) * w, 0, 0),
        _v(0, 0, (win.$4 - win.$2) * d),
        _all(const _Look(_microDark, inside: true)),
      ),
      ..._bottom(w, d, _microDark),
      for (final x in [-0.012, 0.012])
        ..._reelIn(
          x,
          0.003,
          0.0085,
          0.0024,
          0.0054,
          0.002,
          0.0055,
          hub: 0.0032,
        ),
    ],
    if (clear)
      for (final x in [-0.012, 0.012]) ...[
        _Pc(
          _wall(0.0015, 0.0054, 0.0085, cx: x, cz: 0.003, seg: 12),
          const _Look(_tapeBrown),
        ),
        _Pc(
          _ring(
            0.0054,
            0.0032,
            0.0085,
            cx: x,
            cz: 0.003,
            fitR: 0.0085,
            seg: 12,
          ),
          const _Look(_tapeBrown, tex: 'sg_reelPack'),
        ),
        _Pc(
          _ring(0.0054, 0.0012, 0.0032, cx: x, cz: 0.003, seg: 12),
          const _Look(_hubWhite),
        ),
        _Pc(
          _wall(0.0015, 0.0054, 0.0012, out: false, cx: x, cz: 0.003, seg: 8),
          const _Look(_dark),
        ),
      ],
  ];
}

/// Two mini cassettes side by side, a dark one and a clear one.
void _microPair(ShapeKit k) {
  final ps = [
    ..._moved(
      _micro(clear: false),
      Matrix4.translation(_v(-0.032, 0, 0.004)) * Matrix4.rotationY(0.3),
    ),
    ..._moved(
      _micro(clear: true),
      Matrix4.translation(_v(0.034, 0, -0.006)) * Matrix4.rotationY(-0.2),
    ),
  ];
  _add(k, ps);
}

/// An open tape reel lying flat: clear flanges, the tape wound on the
/// hub, its loose end run out under the top flange and lying across
/// the table in waves, on its edge.
void _tapeReel(ShapeKit k) {
  const r = 0.0635, pack = 0.045, hub = 0.012, hole = 0.004;
  const flange = _Look(_flange, group: 'clear');
  const tape = _Look(_tapeBrown);
  final ps = <_Pc>[
    // The bottom flange, the tape pack and the hub.
    _Pc(_ring(0.0012, hole, r, seg: 32), flange),
    _Pc(_wall(0, 0.0012, r, seg: 32), flange),
    _Pc(_wall(0.0014, 0.0076, pack, seg: 32), tape),
    _Pc(
      _ring(0.0076, hub, pack, fitR: pack, seg: 32),
      const _Look(_tapeBrown, tex: 'sg_reelPack'),
    ),
    _Pc(_wall(0.0076, 0.0094, hub, seg: 16), const _Look(_hubWhite)),
    _Pc(_ring(0.0094, hole, hub, seg: 16), const _Look(_hubWhite)),
    _Pc(_wall(0.0012, 0.0094, hole, out: false, seg: 8), const _Look(_dark)),
    // The top flange, its hole round the hub.
    _Pc(_ring(0.0098, hub + 0.0004, r, seg: 32), flange),
    _Pc(_wall(0.0086, 0.0098, r, seg: 32), flange),
  ];
  // The loose tape: a ribbon on its edge (6 mm), out from the pack,
  // down past the flanges onto the table, then in growing waves.
  final path = <(double, double, double)>[
    (pack, 0, 0.0016),
    (0.058, 0.002, 0.0016),
    (0.066, 0.004, 0.0016),
    (0.072, 0.006, 0.0002),
  ];
  for (var i = 1; i <= 28; i++) {
    final x = 0.072 + i * 0.0055;
    final a = 0.006 + i * 0.0011;
    path.add((x, 0.006 + a * math.sin(i * 0.55), 0.0002));
  }
  final ribbon = AgGeo();
  for (var i = 0; i + 1 < path.length; i++) {
    final (x0, z0, b0) = path[i];
    final (x1, z1, b1) = path[i + 1];
    final dx = x1 - x0, dz = z1 - z0;
    final l = math.sqrt(dx * dx + dz * dz);
    final n = _v(dz / l, 0, -dx / l);
    for (final side in [1.0, -1.0]) {
      final o = n * (0.00015 * side);
      ribbon.quad(
        _v(x0, b0, z0) + o,
        _v(x1, b1, z1) + o,
        _v(x1, b1 + 0.006, z1) + o,
        _v(x0, b0 + 0.006, z0) + o,
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        n * side,
      );
    }
  }
  ps.add(_Pc(ribbon, tape));
  _add(k, ps, Matrix4.translation(_v(-0.06, 0, 0)) * Matrix4.rotationY(0.1));
}

// ------------------------------------------------------ hard drive

/// A bare 3.5 inch hard drive lying on its board: the cast lid with
/// its cover plate and screws, the label, the sockets at the back end,
/// the green board under it a little smaller.
void _hardDrive(ShapeKit k) {
  const w = 0.147, d = 0.1016, top = 0.0261, board = 0.0016, inset = 0.004;
  const label = (0.28, 0.14, 0.76, 0.79);
  const lid = _Look(_alu, tex: 'sg_hdTop');
  const labelL = _Look(
    _pic,
    tex: 'sg_hdLabelA',
    alt: 'sg_hdLabelB',
    rect: label,
  );
  const side = _Look(_alu, tex: 'sg_hdSide');
  final (cs, ct) = _rectCuts([label], nu: 3, nv: 3);
  const pcb = _Look(_pic, tex: 'sg_pcb');
  const pcbEdge = _Look(_pcbGreen);
  final ps = [
    ..._box(
      -w / 2,
      w / 2,
      board,
      top,
      -d / 2,
      d / 2,
      top: _F((s, t) => _inR(label, s, t) ? labelL : lid, ss: cs, ts: ct),
      front: _F.plain(side, nu: 3),
      back: _F.plain(side, nu: 3),
      right: _F.plain(side, nu: 2),
      left: _F.plain(const _Look(_pic, tex: 'sg_hdBack'), nu: 2),
    ),
    // (The lid's underside round the board, seen from low down.)
    ..._face(
      _v(-w / 2, board, d / 2),
      _v(w, 0, 0),
      _v(0, 0, -d),
      (s, t) {
        final x = -w / 2 + s * w, z = d / 2 - t * d;
        return (x.abs() < w / 2 - inset && z.abs() < d / 2 - inset)
            ? null
            : const _Look(_alu);
      },
      ss: _cuts([inset / w, 1 - inset / w]),
      ts: _cuts([inset / d, 1 - inset / d]),
    ),
    ..._box(
      -w / 2 + inset,
      w / 2 - inset,
      0,
      board,
      -d / 2 + inset,
      d / 2 - inset,
      bottom: _F.plain(pcb, nu: 2, nv: 2),
      front: _F.plain(pcbEdge, nu: 2),
      back: _F.plain(pcbEdge, nu: 2),
      left: _F.plain(pcbEdge),
      right: _F.plain(pcbEdge),
    ),
  ];
  _add(k, ps, Matrix4.rotationY(-0.2));
}

// ---------------------------------------------------------- catalogue

RoomObjectType _type(
  String id,
  String label,
  void Function(ShapeKit k) f, {
  String? swap,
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
  tags: RoomTags(swap: swap),
);

/// The storage media and old tech: media, drives and machines, racks.
final storageObjects = <RoomObjectType>[
  _type('sgFloppy8', '8 inch floppy disk', _floppy8, swap: 'Printed label'),
  _type(
    'sgFloppy525',
    '5.25 inch floppy disk',
    _floppy5,
    swap: 'Printed label',
  ),
  _type(
    'sgFloppy35',
    '3.5 inch floppy disk',
    _floppy35,
    swap: 'Hand-written label',
  ),
  _type(
    'sgFloppy35Clear',
    'See-through 3.5 inch floppy',
    _floppy35Clear,
    swap: 'Hand-written label',
  ),
  _type('sgFloppyBox', 'Box of floppy disks', _floppyBox, swap: 'Other print'),
  _type(
    'sgMiniDisc',
    'Small disc in its shell',
    _miniDisc,
    swap: 'Printed label',
  ),
  _type('sgDiskCard', 'Game disk card', _diskCard, swap: 'PIXEL PIRATE'),
  _type('sgGameCard', 'Thin game card', _gameCardModel, swap: 'TURBO KART'),
  _type(
    'sgBigCart',
    'Big disk cartridge',
    _bigCart,
    swap: 'Hand-written label',
  ),
  _type(
    'sgDataTape',
    'Tape data cartridge',
    _dataTape,
    swap: 'Hand-written label',
  ),
  _type('sgMicroCassettes', 'Mini cassettes', _microPair, swap: 'Other labels'),
  _type('sgTapeReel', 'Open tape reel', _tapeReel),
  _type(
    'sgHardDrive',
    'Bare hard drive',
    _hardDrive,
    swap: 'Masking-tape label',
  ),
  _type(
    'sgDrive525',
    '5.25 inch disk drive',
    _drive525,
    swap: 'Other badge and disk',
    group: 'Electronics',
  ),
  _type(
    'sgCartDrive',
    'Cartridge drive',
    _cartDrive,
    swap: 'Other badge',
    group: 'Electronics',
  ),
  _type(
    'sgTapeBox',
    'Carton of tapes',
    _tapeBox,
    swap: 'Other tapes',
    group: 'Storage',
  ),
  _type('sgComputer', 'Home computer', _computer, group: 'Electronics'),
  _type(
    'sgMonitor',
    'Home computer monitor',
    _monitor,
    swap: 'Game on screen',
    group: 'Electronics',
  ),
  _type(
    'sgDataRecorder',
    'Data recorder',
    _dataRecorder,
    swap: 'Other tape',
    group: 'Electronics',
  ),
  _type(
    'sgCdTower',
    'Twin CD tower',
    _cdTower,
    swap: 'Other CDs',
    group: 'Storage',
    small: false,
  ),
  _type(
    'sgCdCorner',
    'Corner CD rack',
    _cdCorner,
    swap: 'Other CDs',
    group: 'Storage',
  ),
  _type(
    'sgCdSpiral',
    'Spiral CD tower',
    _cdSpiral,
    swap: 'Other CDs',
    group: 'Storage',
    small: false,
  ),
  _type(
    'sgCdAcrylic',
    'Curved acrylic CD rack',
    _cdAcrylic,
    swap: 'Other CDs',
    group: 'Storage',
  ),
];

ColourSlot _labels(String a, String b) =>
    ColourSlot('body', const [_pic], textures: {a, b});

/// Each model's colour slots: labels, art and prints (`body`, their
/// pictures) or its main colour, its shell (`trim`), its metal or clear
/// parts (`accent`).
final storageSlots = <String, List<ColourSlot>>{
  'sgFloppy8': [
    _labels('sg_f8LabelA', 'sg_f8LabelB'),
    const ColourSlot('trim', [_sleeveBlack]),
  ],
  'sgFloppy525': [
    _labels('sg_f5LabelA', 'sg_f5LabelB'),
    const ColourSlot('trim', [_sleeveBlack]),
  ],
  'sgFloppy35': [
    _labels('sg_f35LabelA', 'sg_f35LabelB'),
    const ColourSlot('trim', [_shell35]),
    const ColourSlot('accent', [_metal]),
  ],
  'sgFloppy35Clear': [
    _labels('sg_f35LabelA', 'sg_f35LabelB'),
    const ColourSlot('trim', [_clearBlue]),
    const ColourSlot('accent', [_metal]),
  ],
  'sgFloppyBox': [
    _labels('sg_fBoxA', 'sg_fBoxB'),
    const ColourSlot('trim', [_shell35]),
  ],
  'sgMiniDisc': [
    _labels('sg_mdLabelA', 'sg_mdLabelB'),
    const ColourSlot('trim', [_clearRed]),
    const ColourSlot('accent', [_metal]),
  ],
  'sgDiskCard': [
    _labels('sg_dcArtA', 'sg_dcArtB'),
    const ColourSlot('trim', [_cardShell]),
    const ColourSlot('accent', [_metal]),
  ],
  'sgGameCard': [
    _labels('sg_gcArtA', 'sg_gcArtB'),
    const ColourSlot('trim', [_gameCard]),
  ],
  'sgBigCart': [
    _labels('sg_bcLabelA', 'sg_bcLabelB'),
    const ColourSlot('trim', [_bigShell]),
    const ColourSlot('accent', [_metal]),
  ],
  'sgDataTape': [
    _labels('sg_dtLabelA', 'sg_dtLabelB'),
    const ColourSlot('trim', [_tapeShell]),
  ],
  'sgMicroCassettes': [
    _labels('sg_mcLabelA', 'sg_mcLabelB'),
    const ColourSlot('trim', [_microDark]),
    const ColourSlot('accent', [_microClear]),
  ],
  'sgTapeReel': const [
    ColourSlot('body', [_tapeBrown]),
    ColourSlot('trim', [_flange]),
    ColourSlot('accent', [_hubWhite]),
  ],
  'sgHardDrive': [
    _labels('sg_hdLabelA', 'sg_hdLabelB'),
    const ColourSlot('trim', [_alu]),
    const ColourSlot('accent', [_pcbGreen], textures: {'sg_pcb'}),
  ],
  'sgDrive525': const [
    ColourSlot('body', [_beige], textures: {'sg_d5FrontA', 'sg_d5FrontB'}),
    ColourSlot('trim', [_beigeDark]),
  ],
  'sgCartDrive': const [
    ColourSlot('body', [_beige], textures: {'sg_cdFrontA', 'sg_cdFrontB'}),
    ColourSlot('trim', [_beigeDark]),
  ],
  'sgTapeBox': const [
    ColourSlot('body', [_kraft], textures: {'sg_carton'}),
    ColourSlot('trim', [_caseGrey]),
    ColourSlot('accent', [_boardIn]),
  ],
  'sgComputer': const [
    ColourSlot('body', [_beige]),
    ColourSlot('trim', [_keyPlate], textures: {'sg_kbPlate'}),
    ColourSlot('accent', [_pic], textures: {'sg_kbKeys'}),
  ],
  'sgMonitor': const [
    ColourSlot('body', [_beige], textures: {'sg_monFront'}),
    ColourSlot('trim', [0xFF3A3842]),
  ],
  'sgDataRecorder': const [
    ColourSlot('body', [_beige], textures: {'sg_recTopA', 'sg_recTopB'}),
    ColourSlot('trim', [0xFF3A3842], textures: {'sg_recKeys'}),
  ],
  'sgCdTower': const [
    ColourSlot('body', [_rackBlack]),
    ColourSlot('accent', [_caseGrey]),
  ],
  'sgCdCorner': const [
    ColourSlot('body', [_wood]),
    ColourSlot('trim', [_rackBlack]),
    ColourSlot('accent', [_caseGrey]),
  ],
  'sgCdSpiral': const [
    ColourSlot('body', [_wire]),
    ColourSlot('accent', [_caseGrey]),
  ],
  'sgCdAcrylic': const [
    ColourSlot('body', [_acrylic]),
    ColourSlot('accent', [_caseGrey]),
  ],
};

/// Colourways from (id, name, body, trim, accent) rows; the last one
/// muted; [clear]: the clear ones' see-through slots, by id.
List<RoomColourway> _ways(
  List<(String, String, int?, int?, int?)> rows, {
  Map<String, Set<String>> clear = const {},
}) => [
  for (final (i, (id, name, b, t, a)) in rows.indexed)
    RoomColourway(
      id,
      name,
      colours: {'body': ?b, 'trim': ?t, 'accent': ?a},
      muted: i == rows.length - 1,
      clear: clear[id] ?? const {},
    ),
];

/// The storage media's colourways (after their own look). A slot a row
/// leaves out keeps its own colour.
final storageColourways = <String, List<RoomColourway>>{
  for (final MapEntry(:key, :value) in _storageWays.entries)
    key: [
      for (final w in value)
        RoomColourway(
          w.id,
          w.label,
          colours: {
            for (final s in storageSlots[key] ?? const <ColourSlot>[])
              s.name: w.colours[s.name] ?? s.key,
          },
          muted: w.muted,
          clear: w.clear,
        ),
    ],
};

Map<String, Set<String>> _clearTrim(String id) => {
  id: const {'trim'},
};

final _storageWays = <String, List<RoomColourway>>{
  'sgFloppy8': _ways([
    ('tealSleeve', 'Teal sleeve, pink label', 0xFFF27AA8, 0xFF138A8A, null),
    ('redSleeve', 'Red sleeve, lemon label', 0xFFFFE04A, 0xFFB8202C, null),
    ('violetSleeve', 'Violet sleeve, lime label', 0xFF9CE04A, 0xFF5A2CA0, null),
    ('manila', 'Manila', 0xFFE8E0C8, 0xFFC8B48A, null),
  ]),
  'sgFloppy525': _ways([
    ('orangeSleeve', 'Orange sleeve, sky label', 0xFF6CC4F0, 0xFFE8641C, null),
    ('greenSleeve', 'Green sleeve, coral label', 0xFFF2664A, 0xFF2A8A3A, null),
    ('pinkSleeve', 'Pink sleeve, navy label', 0xFF243A9C, 0xFFE0508C, null),
    ('grey', 'Grey', 0xFFD8D2C4, 0xFF6A6C74, null),
  ]),
  'sgFloppy35': _ways([
    ('mint', 'Mint shell, gold shutter', 0xFFF06AA8, 0xFF7AD8B8, 0xFFE0C060),
    ('tangerine', 'Tangerine shell', 0xFF2A62E0, 0xFFF0841C, null),
    ('clearPurple', 'Clear purple, lime label', 0xFF9CE04A, 0xFFB890F8, null),
    ('beige', 'Office beige', 0xFFE8E0C8, 0xFFC8BEA4, null),
  ], clear: _clearTrim('clearPurple')),
  'sgFloppy35Clear': _ways([
    ('grape', 'Clear grape', null, 0xFFB070F0, null),
    ('lime', 'Clear lime, pink label', 0xFFF06AA8, 0xFFA8F060, null),
    ('tangerine', 'Clear tangerine', 0xFF3A6AE0, 0xFFF0A040, null),
    ('smoke', 'Clear smoke', null, 0xFF9CA0A8, null),
  ]),
  'sgFloppyBox': _ways([
    ('magenta', 'Magenta box, black disk', 0xFFC0287C, 0xFF1E1C24, null),
    ('lime', 'Lime box, blue disk', 0xFF8CD43A, 0xFF2A62E0, null),
    ('orange', 'Orange box, white disk', 0xFFF07418, 0xFFE8E4DC, null),
    ('kraft', 'Kraft', 0xFF9C8460, 0xFF3A3C44, null),
  ]),
  'sgMiniDisc': _ways([
    ('blue', 'Clear blue, yellow label', 0xFFFFD84A, 0xFF4A8CF0, null),
    ('green', 'Clear green, pink label', 0xFFF06AA8, 0xFF60D080, null),
    (
      'violet',
      'Clear violet, gold shutter',
      0xFF8CE0E8,
      0xFFA070F0,
      0xFFE0C060,
    ),
    ('smoke', 'Smoke', 0xFFD8D2C4, 0xFF8C9096, null),
  ]),
  'sgDiskCard': _ways([
    ('sky', 'Sky shell', 0xFFF07A4A, 0xFF4AA8F0, null),
    ('coral', 'Coral shell, gold shutter', 0xFF3AB8A8, 0xFFF0604A, 0xFFE0C060),
    ('clearAqua', 'Clear aqua, coral art', 0xFFF07A4A, 0xFF8CE0F0, null),
    ('grey', 'Grey', 0xFFC8C0AC, 0xFF8A8C94, null),
  ], clear: _clearTrim('clearAqua')),
  'sgGameCard': _ways([
    ('clearLime', 'Clear lime card, pink art', 0xFFF06AA8, 0xFFC0F078, null),
    ('red', 'Red card', 0xFF4AA8F0, 0xFFD8282E, null),
    ('teal', 'Teal card, orange art', 0xFFF0841C, 0xFF18A8A0, null),
    ('cream', 'Cream', 0xFFD8D2C4, 0xFFE0D8C0, null),
  ], clear: _clearTrim('clearLime')),
  'sgBigCart': _ways([
    ('navy', 'Navy shell, lime label', 0xFF9CE04A, 0xFF1E2A6C, null),
    ('red', 'Red shell, gold shutter', 0xFFFFE04A, 0xFFB8202C, 0xFFE0C060),
    (
      'clearBlue',
      'Clear blue shell, violet label',
      0xFF7A3AC8,
      0xFF90BCF8,
      null,
    ),
    ('graphite', 'Graphite', 0xFFC8C0AC, 0xFF4A4A52, null),
  ], clear: _clearTrim('clearBlue')),
  'sgDataTape': _ways([
    ('orange', 'Orange shell, teal label', 0xFF2AB8C8, 0xFFE8641C, null),
    ('blue', 'Blue shell, pink label', 0xFFF06AA8, 0xFF2A4AC8, null),
    ('clearOrange', 'Clear orange shell', 0xFF6A30D0, 0xFFF8B060, null),
    ('grey', 'Grey', 0xFFC8C0AC, 0xFF6A6C74, null),
  ], clear: _clearTrim('clearOrange')),
  'sgMicroCassettes': _ways([
    ('red', 'Red shell, clear pink', 0xFFFFE04A, 0xFFC8202C, 0xFFF4A0C8),
    ('white', 'White shell, clear aqua', 0xFF2A62E0, 0xFFE8E4DC, 0xFF8CE0E8),
    (
      'clearLime',
      'Clear lime and clear amber',
      0xFF6A30D0,
      0xFFC0F078,
      0xFFF0C060,
    ),
    ('smoke', 'Smoke', 0xFFB0A890, 0xFF4A4A52, 0xFF9C9CA4),
  ], clear: _clearTrim('clearLime')),
  'sgTapeReel': _ways([
    ('blueReel', 'Blue reel', null, 0xFF4A8CF0, 0xFFE8E4DC),
    ('redReel', 'Red reel, black hub', null, 0xFFF05A6A, 0xFF26242C),
    ('greenReel', 'Green reel, orange hub', null, 0xFF60D080, 0xFFF07418),
    ('smoke', 'Smoke', 0xFF3A2A20, 0xFF9CA0A8, 0xFF8A8C94),
  ]),
  'sgHardDrive': _ways([
    ('gold', 'Gold lid, red board', 0xFF2AB8C8, 0xFFD8B860, 0xFFB8202C),
    ('blackLid', 'Black lid, blue board', 0xFFF07A4A, 0xFF34343C, 0xFF2A4AC8),
    ('blueLid', 'Blue lid, purple board', 0xFFFFE04A, 0xFF4A6AD8, 0xFF6A2CB0),
    ('steel', 'Steel', 0xFFD8D2C4, 0xFF8A8C94, 0xFF2A4A3A),
  ]),
  'sgDrive525': _ways([
    ('cherry', 'Cherry red', 0xFFD8303A, 0xFF26242C, null),
    ('mint', 'Mint, navy band', 0xFF9CE0C0, 0xFF1E2A6C, null),
    ('black', 'Black, orange band', 0xFF2A2A30, 0xFFF07418, null),
    ('grey', 'Office grey', 0xFFB8B8B4, 0xFF5A5A62, null),
  ]),
  'sgCartDrive': _ways([
    ('teal', 'Teal, coral bezel', 0xFF18A8A0, 0xFFF0604A, null),
    ('purple', 'Purple, lime bezel', 0xFF7A3AC8, 0xFF8CD43A, null),
    ('yellow', 'Yellow, black bezel', 0xFFF0C820, 0xFF26242C, null),
    ('grey', 'Office grey', 0xFFB8B8B4, 0xFF5A5A62, null),
  ]),
  'sgTapeBox': _ways([
    ('pink', 'Painted pink carton', 0xFFF06AA8, 0xFF2A2A30, 0xFFC0507C),
    ('blue', 'Blue carton, white boxes', 0xFF4A6AD8, 0xFFE8E4DC, 0xFF2A3A8C),
    ('green', 'Green carton, red boxes', 0xFF4CB848, 0xFFC8202C, 0xFF2A7A30),
    ('grey', 'Grey board', 0xFFA8A49C, 0xFF3A3A42, 0xFF7A7670),
  ]),
  'sgComputer': _ways([
    ('black', 'Black, red keys', 0xFF2E2C34, 0xFF1A1A1E, 0xFFC8303A),
    ('white', 'White, teal keys', 0xFFF0ECE4, 0xFF3A3A44, 0xFF18A8A0),
    ('orange', 'Orange, cream keys', 0xFFF07418, 0xFF26242C, 0xFFE8E0CC),
    ('grey', 'Office grey', 0xFFB8B8B4, 0xFF4A4A52, 0xFF5A5A62),
  ]),
  'sgMonitor': _ways([
    ('black', 'Black cabinet', 0xFF2E2C34, 0xFF1A1A1E, null),
    ('white', 'White, teal well', 0xFFF0ECE4, 0xFF18A8A0, null),
    ('orange', 'Orange cabinet', 0xFFF07418, 0xFF26242C, null),
    ('grey', 'Office grey', 0xFFB8B8B4, 0xFF4A4A52, null),
  ]),
  'sgDataRecorder': _ways([
    ('black', 'Black, red keys', 0xFF2E2C34, 0xFFC8303A, null),
    ('white', 'White, teal keys', 0xFFF0ECE4, 0xFF18A8A0, null),
    ('orange', 'Orange, cream keys', 0xFFF07418, 0xFFE8E0CC, null),
    ('grey', 'Office grey', 0xFFB8B8B4, 0xFF4A4A52, null),
  ]),
  'sgCdTower': _ways([
    ('red', 'Red tower', 0xFFC8202C, 0xFF3A3A42, null),
    ('white', 'White tower, blue trays', 0xFFE8E4DC, 0xFF2A4AC8, null),
    ('chrome', 'Chrome, pink trays', 0xFFC8CCD4, 0xFFE0508C, null),
    ('walnut', 'Walnut', 0xFF5A3A24, 0xFF3A3A42, null),
  ]),
  'sgCdCorner': _ways([
    ('blackAsh', 'Black ash, red cap', 0xFF3A3A40, 0xFFC8202C, null),
    ('pine', 'Pine, teal cap', 0xFFE0B070, 0xFF18A8A0, null),
    ('cherry', 'Cherry wood, cream cap', 0xFF9C3A2A, 0xFFE8E0CC, null),
    ('oak', 'Oak', 0xFFB09068, 0xFF4A4A52, null),
  ]),
  'sgCdSpiral': _ways([
    ('mint', 'Mint wire', 0xFF7AD8B8, null, null),
    ('yellow', 'Yellow wire, blue trays', 0xFFF0D020, 0xFF2A4AC8, null),
    ('purple', 'Purple wire, white trays', 0xFF8A4AD8, 0xFFE8E4DC, null),
    ('chrome', 'Chrome wire', 0xFFC8CCD4, null, null),
  ]),
  'sgCdAcrylic': _ways([
    ('pink', 'Pink acrylic', 0xFFF070B0, null, null),
    ('blue', 'Blue acrylic, white trays', 0xFF60A0F0, 0xFFE8E4DC, null),
    ('green', 'Green acrylic', 0xFF60D080, 0xFF26242C, null),
    ('clear', 'Clear', 0xFFDCE6EC, null, null),
  ]),
};
