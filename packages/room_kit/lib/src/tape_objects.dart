/// Tapes and CDs as small decor: a few plain models ([tapeObjects]) with
/// their colour slots and colourways ([tapeSlots], [tapeColourways]:
/// colourways.dart reads them). An audio cassette, a cassette in its
/// clear box with its insert card, a VHS tape, a VHS half out of its
/// slip case, a CD, an open jewel case (cover in the lid, disc on the
/// tray), a slim case with a coloured base, an open CD wallet and a
/// stack of jewel cases.
///
/// Our own made-up makes and records (tape_art.dart), never a real
/// brand. Each model's only options: its colourway and its second
/// picture (the swap: a printed label instead of a hand-written one,
/// another album's cover and disc); the audio cassette has four
/// hand-painted labels too (its more looks).
///
/// True sizes: a cassette is 100 × 64 × 9.5 mm, its box 111 × 69 × 17
/// mm, a VHS tape 187 × 102 × 25 mm, a CD 120 mm across and 1.2 mm
/// thick, a jewel case 142 × 125 × 10.4 mm. Clear plastic (the boxes'
/// shells, the lids, the wallet's sleeves) is the `clear` group. Layers
/// that lie over each other face apart or stand at least 2 mm apart (no
/// depth buffer: docs/MODEL_RULES.md); things lying on the floor and
/// stacked leave their hidden bottoms out.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agTop;
import 'catalogue.dart';
import 'colourways.dart';
import 'tape_art.dart' show jcardFrontH, jcardH, sleeveFaces, sleeveH, sleeveW;

/// A colour picture's tint (it keeps its own colours).
const _pic = 0xFFFFFFFF;

/// Shells, trays, clear plastic and the rest.
const _casShell = 0xFF2C2A34, _vhsShell = 0xFF26262C;
const _tray = 0xFF2A2A30, _clearTint = 0xFFDCE6EC, _lidTint = 0xFFE4ECF0;
const _slimPink = 0xFFF03C8C, _silver = 0xFFC4C8D0, _hub = 0xFFB4BCC6;
const _cardEdge = 0xFFE0D8C4, _boardIn = 0xFF6E6252;
const _bookletCream = 0xFFF0EAD8, _pageWhite = 0xFFECEEF2;
const _nylon = 0xFF22242C, _zipMetal = 0xFFB8BCC4;

/// How a face looks: its colour, picture, the swap's picture and group;
/// the part of the face the picture spans ([rect]: s0, t0, s1, t1) and
/// the part of the picture it uses ([pic]: u0, v0, u1, v1).
///
/// [inside]: only in a clear colourway (a reel seen through the shell);
/// [solid]: never in one (the printed window it replaces).
class _Look {
  const _Look(
    this.colour, {
    this.tex,
    this.alt,
    this.looks,
    this.group = 'body',
    this.rect = (0, 0, 1, 1),
    this.pic = (0, 0, 1, 1),
    this.inside = false,
    this.solid = false,
  });
  final int colour;
  final String? tex, alt;
  final bool inside, solid;

  /// Its pictures in the type's more looks ([RoomTags.looks]).
  final List<String>? looks;
  final String group;
  final (double, double, double, double) rect, pic;

  _Look over((double, double, double, double) r) => _Look(
    colour,
    tex: tex,
    alt: alt,
    looks: looks,
    group: group,
    rect: r,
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

/// One look over a whole face.
_Look? Function(double, double) _all(_Look l) =>
    (_, _) => l;

/// A face's look and cuts ([_F.plain]: one look, cut [nu] × [nv]:
/// smaller pieces sort better).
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

/// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]): the faces given
/// (the rest left out). Pictures read the right way up from outside: the
/// top's front (+z) at its bottom, the sides' top at theirs.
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

/// [cuts] sorted, with 0 and 1.
List<double> _cuts(List<double> cuts) => {0.0, ...cuts, 1.0}.toList()..sort();

bool _inR((double, double, double, double) r, double s, double t) =>
    s > r.$1 && s < r.$3 && t > r.$2 && t < r.$4;

// ------------------------------------------------------------- round

/// A flat ring at height [y] from [r0] to [r1] round ([cx], [cz]),
/// facing up or down: its picture laid flat over [fitR] round the
/// middle, the front (+z) at its bottom.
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

/// A CD lying with its underside at [y] round ([cx], [cz]): the print
/// on top ([tex], swapped for [alt]), the silver rim, the hole's wall;
/// [under]: its data side too (a disc on its own).
List<_Pc> _disc(
  double y,
  String tex,
  String alt, {
  double cx = 0,
  double cz = 0,
  bool under = false,
}) {
  const r = 0.06, hole = 0.0075, t = 0.0012;
  return [
    _Pc(_ring(y + t, hole, r, cx: cx, cz: cz), _Look(_pic, tex: tex, alt: alt)),
    if (under)
      _Pc(
        _ring(y, hole, r, up: false, cx: cx, cz: cz),
        const _Look(_pic, tex: 'tp_cdData'),
      ),
    _Pc(_wall(y, y + t, r, cx: cx, cz: cz), const _Look(_silver)),
    _Pc(
      _wall(y, y + t, hole, out: false, cx: cx, cz: cz, seg: 12),
      const _Look(_hub),
    ),
  ];
}

// --------------------------------------------------------- cassette

const _casW = 0.1, _casD = 0.064, _casH = 0.0095;

/// The label and the window over a cassette's top, as parts of it (s
/// across, t from the back).
const _casLabel = (0.04, 0.046875, 0.96, 0.71875);
const _casWin = (0.21, 0.3125, 0.79, 0.5625);

/// An audio cassette lying on y = 0, its head end to the front (+z):
/// the shell's top with its label round the window, the head end and
/// three edges; [inBox]: only its ends and back, lifted a little (a
/// cassette inside its box, under the card).
List<_Pc> _cassette({
  String label = 'tp_casLabelA',
  String alt = 'tp_casLabelB',
  List<String>? looks,
  bool inBox = false,
}) {
  const x0 = -_casW / 2, x1 = _casW / 2, z0 = -_casD / 2, z1 = _casD / 2;
  final shell = const _Look(_casShell, tex: 'tp_casTop', group: 'body');
  final labelL = _Look(
    _pic,
    tex: label,
    alt: alt,
    looks: looks,
    rect: _casLabel,
  );
  const win = _Look(_pic, tex: 'tp_casWindow', rect: _casWin, solid: true);
  const edge = _Look(_casShell, tex: 'tp_edge');
  final (l0, lt0, l1, lt1) = _casLabel;
  final (w0, wt0, w1, wt1) = _casWin;
  return _box(
    x0,
    x1,
    inBox ? 0.0015 : 0,
    inBox ? 0.0015 + _casH : _casH,
    z0,
    z1,
    top: inBox
        ? null
        : _F(
            (s, t) => _inR(_casWin, s, t)
                ? win
                : (_inR(_casLabel, s, t) ? labelL : shell),
            ss: _cuts([l0, w0, 0.5, w1, l1]),
            ts: _cuts([lt0, wt0, wt1, lt1]),
          ),
    front: inBox ? null : _F.plain(const _Look(_casShell, tex: 'tp_casHead')),
    back: _F.plain(edge, nu: 2),
    left: _F.plain(edge),
    right: _F.plain(edge),
  );
}

/// The cassette's hand-painted labels (its more looks, after the
/// printed one): Memphis confetti, bold flowers, stripes, a face.
const _casPainted = [
  ('tp_casPaintMemphis', 'Painted: Memphis squiggles'),
  ('tp_casPaintFlowers', 'Painted: bold flowers'),
  ('tp_casPaintStripes', 'Painted: stripes and zigzags'),
  ('tp_casPaintFace', 'Painted: cartoon face'),
];

void _cassetteModel(ShapeKit k) => _add(k, [
  ..._cassette(looks: [for (final (t, _) in _casPainted) t]),
  ..._cassetteInside(),
], Matrix4.rotationY(0.15));

/// What a clear shell shows ([_Look.inside]): plain plastic for the
/// printed window and a bottom, the two tape packs on their hubs (one
/// nearly full), the tape run round the head end.
List<_Pc> _cassetteInside() {
  const x0 = -_casW / 2, z0 = -_casD / 2;
  const shell = _Look(_casShell, inside: true);
  final (w0, wt0, w1, wt1) = _casWin;
  const cz = z0 + (0.3125 + 0.5625) / 2 * _casD;
  return [
    ..._face(
      _v(x0 + w0 * _casW, _casH, z0 + wt0 * _casD),
      _v((w1 - w0) * _casW, 0, 0),
      _v(0, 0, (wt1 - wt0) * _casD),
      _all(shell),
      ss: _even(2),
    ),
    ..._box(x0, -x0, 0, _casH, z0, -z0, bottom: _F.plain(shell, nu: 2, nv: 2)),
    ..._reel(-0.02125, cz, 0.019, 0.0055, 0.0029, 0.0067, 0.0022, 0.0073),
    ..._reel(0.02125, cz, 0.012, 0.0055, 0.0029, 0.0067, 0.0022, 0.0073),
    _Pc(
      _ribbon(
        const [
          (-0.0307, 0.0125),
          (-0.037, 0.0262),
          (0.037, 0.0262),
          (0.0273, 0.0064),
        ],
        0.0029,
        0.0067,
      ),
      _tapeIn,
    ),
  ];
}

/// The tape inside a clear shell, its hubs and their holes.
const _tapeIn = _Look(0xFF3A2618, inside: true);
const _packTop = _Look(0xFF4E3626, inside: true);
const _hubIn = _Look(0xFFE8E4DC, inside: true);
const _holeIn = _Look(0xFF3A3840, inside: true);

/// A tape pack [r] round ([cx], [cz]) from [y0] up to [y1] on its hub
/// ([hub] round, from [h0] up to [h1], a hole through it): only inside a
/// clear shell.
List<_Pc> _reel(
  double cx,
  double cz,
  double r,
  double hub,
  double y0,
  double y1,
  double h0,
  double h1,
) => [
  _Pc(_wall(y0, y1, r, cx: cx, cz: cz, seg: 20), _tapeIn),
  _Pc(_ring(y1, hub, r, cx: cx, cz: cz, seg: 20), _packTop),
  _Pc(_ring(y0, hub, r, up: false, cx: cx, cz: cz, seg: 20), _packTop),
  _Pc(_wall(y1, h1, hub, cx: cx, cz: cz, seg: 12), _hubIn),
  _Pc(_wall(h0, y0, hub, cx: cx, cz: cz, seg: 12), _hubIn),
  _Pc(_ring(h1, hub * 0.6, hub, cx: cx, cz: cz, seg: 12), _hubIn),
  _Pc(_ring(h0, hub * 0.6, hub, up: false, cx: cx, cz: cz, seg: 12), _hubIn),
  _Pc(_wall(h0, h1, hub * 0.6, out: false, cx: cx, cz: cz, seg: 12), _holeIn),
];

/// Tape on its edge from [y0] up to [y1] along [path] ((x, z) points):
/// both its sides.
AgGeo _ribbon(List<AgP> path, double y0, double y1) {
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

/// A cassette in its closed clear box: the insert card's front under
/// the lid and its spine at the front, the cassette's edges seen through
/// the box's ends and back.
void _cassetteBox(ShapeKit k) {
  const x = 0.0555, h = 0.0172, z = 0.0345;
  const clear = _Look(_clearTint, group: 'clear');
  final ps = <_Pc>[
    ..._box(
      -x,
      x,
      0,
      h,
      -z,
      z,
      top: _F.plain(clear, nu: 3, nv: 2),
      front: _F.plain(clear, nu: 3),
      back: _F.plain(clear, nu: 3),
      left: _F.plain(clear, nu: 2),
      right: _F.plain(clear, nu: 2),
    ),
    // The card: its front lying under the lid, its spine standing at the
    // front.
    ..._box(
      -0.0535,
      0.0535,
      0.0015,
      0.0146,
      -0.0325,
      0.031,
      top: _F.plain(
        const _Look(
          _pic,
          tex: 'tp_jcardA',
          alt: 'tp_jcardB',
          pic: (0, 0, 1, jcardFrontH / jcardH),
        ),
        nu: 2,
        nv: 2,
      ),
      front: _F.plain(
        const _Look(
          _pic,
          tex: 'tp_jcardA',
          alt: 'tp_jcardB',
          pic: (0, jcardFrontH / jcardH, 1, 1),
        ),
        nu: 2,
      ),
    ),
    ..._cassette(inBox: true),
  ];
  _add(k, ps, Matrix4.rotationY(0.15));
}

// --------------------------------------------------------------- VHS

const _vhsW = 0.187, _vhsH = 0.025, _vhsD = 0.102;

/// The face label and the spine label, as parts of their faces.
const _vhsFace = (0.2861, 0.2059, 0.7139, 0.7451);
const _vhsSpine = (0.0989, 0.16, 0.9011, 0.84);

/// A VHS tape lying on y = [y0] (its middle at x = [cx]), its spine to
/// the front (+z), the flap to the back: the shell's top with the face
/// label, the spine label, the flap end and the grip ends; [from]: only
/// what lies beyond x = [from] (the rest is inside a slip case).
List<_Pc> _vhs({double cx = 0, double y0 = 0, double? from}) {
  final x0 = cx - _vhsW / 2, x1 = cx + _vhsW / 2;
  const z0 = -_vhsD / 2, z1 = _vhsD / 2;
  const shellTop = _Look(_vhsShell, tex: 'tp_vhsTop');
  const edge = _Look(_vhsShell, tex: 'tp_edge');
  const face = _Look(
    _pic,
    tex: 'tp_vhsLabelA',
    alt: 'tp_vhsLabelB',
    rect: _vhsFace,
  );
  const spine = _Look(
    _pic,
    tex: 'tp_vhsSpineA',
    alt: 'tp_vhsSpineB',
    rect: _vhsSpine,
  );
  final cut = from == null ? <double>[] : [(from - x0) / _vhsW];
  final (f0, ft0, f1, ft1) = _vhsFace;
  final (p0, pt0, p1, pt1) = _vhsSpine;
  return _box(
    x0,
    x1,
    y0,
    y0 + _vhsH,
    z0,
    z1,
    keep: from == null ? null : (m) => m.x > from,
    top: _F(
      (s, t) => _inR(_vhsFace, s, t) ? face : shellTop,
      ss: _cuts([f0, 0.5, f1, 0.25, 0.75, ...cut]),
      ts: _cuts([ft0, 0.5, ft1]),
    ),
    front: _F(
      (s, t) => _inR(_vhsSpine, s, t) ? spine : edge,
      ss: _cuts([p0, 0.3, 0.5, 0.7, p1, ...cut]),
      ts: _cuts([pt0, pt1]),
    ),
    back: _F(
      _all(const _Look(_vhsShell, tex: 'tp_vhsFlap')),
      ss: _cuts([0.25, 0.5, 0.75, ...cut.map((c) => 1 - c)]),
    ),
    left: from == null
        ? _F.plain(const _Look(_vhsShell, tex: 'tp_vhsEnd'))
        : null,
    right: _F.plain(const _Look(_vhsShell, tex: 'tp_vhsEnd')),
  );
}

void _vhsModel(ShapeKit k) =>
    _add(k, [..._vhs(), ..._vhsInside()], Matrix4.rotationY(0.15));

/// What a clear VHS shell shows: its bottom, the two big tape packs on
/// their hubs, the tape run along the flap end between its guides.
List<_Pc> _vhsInside() {
  const x = _vhsW / 2, z = _vhsD / 2;
  return [
    ..._box(
      -x,
      x,
      0,
      _vhsH,
      -z,
      z,
      bottom: _F.plain(const _Look(_vhsShell, inside: true), nu: 3, nv: 2),
    ),
    ..._reel(-0.047, 0.012, 0.036, 0.013, 0.0062, 0.0189, 0.0045, 0.0205),
    ..._reel(0.047, 0.012, 0.022, 0.013, 0.0062, 0.0189, 0.0045, 0.0205),
    _Pc(
      _ribbon(
        const [
          (-0.0672, -0.0178),
          (-0.084, -0.043),
          (0.084, -0.043),
          (0.0593, -0.0062),
        ],
        0.0062,
        0.0189,
      ),
      _tapeIn,
    ),
  ];
}

/// A VHS tape pulled half out of its cardboard slip case: the case's
/// front, spines and closed end in print, its open end's rim and dark
/// inside; the tape's part outside it.
void _vhsSleeve(ShapeKit k) {
  const x = 0.096, h = 0.0285, z = 0.0535, wall = 0.001;
  _Look net(String face) {
    final (fx, fy, fw, fh) = sleeveFaces[face]!;
    return _Look(
      _pic,
      tex: 'tp_sleeveA',
      alt: 'tp_sleeveB',
      pic: (
        fx / sleeveW,
        fy / sleeveH,
        (fx + fw) / sleeveW,
        (fy + fh) / sleeveH,
      ),
    );
  }

  const rim = _Look(_cardEdge);
  const inside = _Look(_boardIn);
  final ps = <_Pc>[
    ..._box(
      -x,
      x,
      0,
      h,
      -z,
      z,
      top: _F.plain(net('front'), nu: 4, nv: 2),
      front: _F.plain(net('spine'), nu: 4),
      back: _F.plain(net('back'), nu: 4),
      left: _F.plain(net('end'), nu: 2),
    ),
    // The open end: the board's cut edge round it, the inside a little
    // way in.
    ..._face(_v(x, h, z), _v(0, 0, -2 * z), _v(0, -wall, 0), _all(rim)),
    ..._face(_v(x, h, z), _v(0, 0, -wall), _v(0, -h, 0), _all(rim)),
    ..._face(_v(x, h, -z + wall), _v(0, 0, -wall), _v(0, -h, 0), _all(rim)),
    ..._face(
      _v(x - 0.02, h - wall, -z + wall),
      _v(0, 0, 2 * (z - wall)),
      _v(0.02, 0, 0),
      _all(inside),
      ts: _even(2),
    ),
    ..._face(
      _v(x, h - wall, z - wall),
      _v(-0.02, 0, 0),
      _v(0, -(h - wall), 0),
      _all(inside),
    ),
    ..._face(
      _v(x - 0.02, h - wall, -z + wall),
      _v(0.02, 0, 0),
      _v(0, -(h - wall), 0),
      _all(inside),
    ),
    ..._vhs(cx: 0.06, y0: 0.0012, from: x - 0.002),
  ];
  _add(k, ps, Matrix4.rotationY(0.15));
}

// ---------------------------------------------------------------- CDs

void _cd(ShapeKit k) =>
    _add(k, _disc(0, 'tp_cdA', 'tp_cdB', under: true), Matrix4.rotationY(0.3));

/// A jewel case's half-width and half-depth.
const _jx = 0.071, _jz = 0.0625;

/// A jewel case opened a little: the tray with its disc in the base,
/// the back insert's spines at both ends; the clear lid raised on its
/// hinge with the cover booklet in it.
void _jewelCase(ShapeKit k) {
  const base = 0.0065, lidTop = 0.0104;
  const spine = _Look(_pic, tex: 'tp_spineA', alt: 'tp_spineB');
  const clear = _Look(_clearTint, group: 'clear');
  final ps = <_Pc>[
    ..._box(
      -_jx,
      _jx,
      0,
      base,
      -_jz,
      _jz,
      top: _F.plain(const _Look(_tray, tex: 'tp_tray'), nu: 3, nv: 3),
      front: _F.plain(const _Look(_tray, tex: 'tp_edge'), nu: 2),
      back: _F.plain(const _Look(_tray, tex: 'tp_edge'), nu: 2),
      left: _F.plain(spine),
      right: _F.plain(spine),
    ),
    ..._disc(base + 0.0008, 'tp_cdA', 'tp_cdB', cx: 0.006),
  ];
  // The lid, shut, then raised on the hinge along its left edge.
  final lid = <_Pc>[
    ..._box(
      -_jx,
      _jx,
      base + 0.0001,
      lidTop,
      -_jz,
      _jz,
      top: _F.plain(clear, nu: 3, nv: 3),
      front: _F.plain(clear, nu: 3),
      back: _F.plain(clear, nu: 3),
      right: _F.plain(clear, nu: 2),
    ),
    ..._box(
      -0.058,
      0.062,
      0.0078,
      0.008,
      -0.06,
      0.06,
      top: _F.plain(
        const _Look(_pic, tex: 'tp_coverA', alt: 'tp_coverB'),
        nu: 2,
        nv: 2,
      ),
      bottom: _F.plain(
        const _Look(_bookletCream, tex: 'tp_booklet'),
        nu: 2,
        nv: 2,
      ),
    ),
  ];
  ps.addAll(
    _moved(
      lid,
      Matrix4.translation(_v(-_jx, base, 0)) *
          Matrix4.rotationZ(0.28) *
          Matrix4.translation(_v(_jx, -base, 0)),
    ),
  );
  _add(k, ps, Matrix4.rotationY(0.2));
}

/// A slim case: a coloured see-through base, the disc on its hub, a
/// clear lid shut over it.
void _slimCase(ShapeKit k) {
  const base = 0.0024, top = 0.007;
  const tinted = _Look(_slimPink, group: 'clear');
  const lid = _Look(_lidTint, group: 'clear');
  final ps = <_Pc>[
    ..._box(
      -_jx,
      _jx,
      0,
      base,
      -_jz,
      _jz,
      top: _F.plain(tinted, nu: 3, nv: 3),
      front: _F.plain(tinted, nu: 2),
      back: _F.plain(tinted, nu: 2),
      left: _F.plain(tinted),
      right: _F.plain(tinted),
    ),
    ..._box(
      -_jx,
      _jx,
      base,
      top,
      -_jz,
      _jz,
      top: _F.plain(lid, nu: 3, nv: 3),
      front: _F.plain(lid, nu: 2),
      back: _F.plain(lid, nu: 2),
      left: _F.plain(lid),
      right: _F.plain(lid),
    ),
    ..._disc(base + 0.001, 'tp_cdC', 'tp_cdA', cx: 0.004),
  ];
  _add(k, ps, Matrix4.rotationY(-0.2));
}

/// A closed jewel case lying on [y]: the hinge strip and the cover
/// through the lid on top, the spines at the ends, the tray's edge front
/// and back.
List<_Pc> _closedCase(double y, String cover, String alt) {
  const hinge = 0.141;
  final c = cover.substring(cover.length - 1),
      a = alt.substring(alt.length - 1);
  final spine = _Look(_pic, tex: 'tp_spine$c', alt: 'tp_spine$a');
  final coverL = _Look(_pic, tex: cover, alt: alt, rect: (hinge, 0, 1, 1));
  const hingeL = _Look(_tray, tex: 'tp_hinge', rect: (0, 0, hinge, 1));
  return _box(
    -_jx,
    _jx,
    y,
    y + 0.0104,
    -_jz,
    _jz,
    top: _F(
      (s, t) => s < hinge ? hingeL : coverL,
      ss: _cuts([hinge, 0.57]),
      ts: _even(2),
    ),
    front: _F.plain(const _Look(_tray, tex: 'tp_edge'), nu: 2),
    back: _F.plain(const _Look(_tray, tex: 'tp_edge'), nu: 2),
    left: _F.plain(spine),
    right: _F.plain(spine),
  );
}

/// Five jewel cases in a loose stack, each turned a little.
void _cdStack(ShapeKit k) {
  const covers = ['A', 'B', 'C', 'B', 'A'];
  const turns = [0.0, 0.07, -0.05, 0.11, -0.03];
  const shifts = [
    (0.0, 0.0),
    (0.004, -0.003),
    (-0.003, 0.004),
    (0.006, 0.002),
    (0.0, -0.004),
  ];
  final ps = <_Pc>[];
  for (var i = 0; i < 5; i++) {
    final c = covers[i], a = const {'A': 'B', 'B': 'C', 'C': 'A'}[c]!;
    final (dx, dz) = shifts[i];
    ps.addAll(
      _moved(
        _closedCase(0, 'tp_cover$c', 'tp_cover$a'),
        Matrix4.translation(_v(dx, i * 0.0104, dz)) *
            Matrix4.rotationY(turns[i]),
      ),
    );
  }
  _add(k, ps, Matrix4.rotationY(0.2));
}

// ------------------------------------------------------------ wallet

/// A rounded rectangle [w] × [d] round ([cx], [cz]) seen from above
/// (x, z), its corners [r] round.
List<AgP> _rounded(double cx, double cz, double w, double d, double r) {
  final x = w / 2 - r, z = d / 2 - r;
  return [
    for (final (ox, oz, a0) in [
      (x, z, 0.0),
      (-x, z, 90.0),
      (-x, -z, 180.0),
      (x, -z, 270.0),
    ])
      for (var k = 0; k <= 3; k++)
        () {
          final a = (a0 + 30 * k) * math.pi / 180;
          return (cx + ox + r * math.cos(a), cz + oz + r * math.sin(a));
        }(),
  ];
}

/// A padded half of a wallet from y = 0 to [h] over outline [o]: the
/// nylon lining on top (a texel a millimetre), the zip round its side.
List<_Pc> _padded(List<AgP> o, double h) {
  final top = AgGeo(), side = AgGeo();
  var cx = 0.0, cz = 0.0;
  for (final p in o) {
    cx += p.$1 / o.length;
    cz += p.$2 / o.length;
  }
  var along = 0.0;
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    top.tri(
      _v(cx, h, cz),
      _v(a.$1, h, a.$2),
      _v(b.$1, h, b.$2),
      (cx / 0.032, cz / 0.032),
      (a.$1 / 0.032, a.$2 / 0.032),
      (b.$1 / 0.032, b.$2 / 0.032),
      _v(0, 1, 0),
    );
    final l = math.sqrt(math.pow(b.$1 - a.$1, 2) + math.pow(b.$2 - a.$2, 2));
    side.quad(
      _v(a.$1, 0, a.$2),
      _v(b.$1, 0, b.$2),
      _v(b.$1, h, b.$2),
      _v(a.$1, h, a.$2),
      (along / 0.008, 1),
      ((along + l) / 0.008, 1),
      ((along + l) / 0.008, 0),
      (along / 0.008, 0),
      _v((a.$1 + b.$1) / 2 - cx, 0, (a.$2 + b.$2) / 2 - cz),
    );
    along += l;
  }
  return [
    _Pc(top, const _Look(_nylon, tex: 'tp_nylon')),
    _Pc(side, const _Look(_nylon, tex: 'tp_zip')),
  ];
}

/// A zip wallet lying open: two padded halves on a spine, a block of
/// pages on each, a disc in the clear sleeve of each top page, the zip's
/// pull hanging off the right.
void _wallet(ShapeKit k) {
  const h = 0.007, pw = 0.134, pd = 0.14;
  const pageTop = _Look(_pageWhite, tex: 'tp_page');
  const pageEdge = _Look(_pageWhite, tex: 'tp_pageEdge');
  const sleeve = _Look(_lidTint, group: 'clear');
  const nylon = _Look(_nylon, tex: 'tp_nylon');
  final ps = <_Pc>[
    ..._padded(_rounded(-0.079, 0, 0.15, 0.155, 0.014), h),
    ..._padded(_rounded(0.079, 0, 0.15, 0.155, 0.014), h),
    ..._box(
      -0.004,
      0.004,
      0,
      0.004,
      -0.0745,
      0.0745,
      top: _F.plain(nylon, nv: 2),
      front: _F.plain(nylon),
      back: _F.plain(nylon),
    ),
    // The zip's pull.
    ..._box(
      0.154,
      0.168,
      0.0015,
      0.0045,
      0.02,
      0.03,
      top: _F.plain(const _Look(_zipMetal)),
      front: _F.plain(const _Look(_zipMetal)),
      back: _F.plain(const _Look(_zipMetal)),
      right: _F.plain(const _Look(_zipMetal)),
    ),
  ];
  for (final (cx, pages, tex, alt) in const [
    (-0.079, 0.004, 'tp_cdB', 'tp_cdC'),
    (0.079, 0.008, 'tp_cdA', 'tp_cdB'),
  ]) {
    final top = h + pages;
    ps.addAll(
      _box(
        cx - pw / 2,
        cx + pw / 2,
        h,
        top,
        -pd / 2,
        pd / 2,
        top: _F.plain(pageTop, nu: 2, nv: 2),
        front: _F.plain(pageEdge, nu: 2),
        back: _F.plain(pageEdge, nu: 2),
        left: _F.plain(pageEdge),
        right: _F.plain(pageEdge),
      ),
    );
    ps.addAll(_disc(top + 0.0008, tex, alt, cx: cx));
    ps.addAll(
      _face(
        _v(cx - pw / 2 + 0.003, top + 0.0042, -pd / 2 + 0.006),
        _v(pw - 0.006, 0, 0),
        _v(0, 0, pd - 0.009),
        _all(sleeve),
        ss: _even(2),
        ts: _even(2),
      ),
    );
  }
  _add(k, ps, Matrix4.rotationY(0.15));
}

// ---------------------------------------------------------- catalogue

RoomObjectType _type(
  String id,
  String label,
  void Function(ShapeKit k) f,
  String swap, {
  List<String>? looks,
}) => RoomObjectType(
  id,
  label,
  'Small things',
  1,
  1,
  agTop(f),
  f,
  small: true,
  tags: RoomTags(swap: swap, looks: looks),
);

/// The tapes and CDs: tapes, then discs.
final tapeObjects = <RoomObjectType>[
  _type(
    'tpCassette',
    'Audio cassette',
    _cassetteModel,
    'Printed label',
    looks: [for (final (_, n) in _casPainted) n],
  ),
  _type(
    'tpCassetteBox',
    'Cassette in its box',
    _cassetteBox,
    'Hand-written card',
  ),
  _type('tpVhs', 'VHS tape', _vhsModel, 'Printed labels'),
  _type('tpVhsSleeve', 'VHS tape in its case', _vhsSleeve, 'Memphis print'),
  _type('tpCd', 'CD', _cd, 'LAVA CLUB disc'),
  _type('tpJewelCase', 'Open CD case', _jewelCase, 'LAVA CLUB'),
  _type('tpSlimCase', 'Slim CD case', _slimCase, 'NEON DRIFT disc'),
  _type('tpCdWallet', 'CD wallet', _wallet, 'Other discs'),
  _type('tpCdStack', 'Stack of CDs', _cdStack, 'Other albums'),
];

const _cds = {'tp_cdA', 'tp_cdB', 'tp_cdC'};
const _covers = {
  'tp_coverA',
  'tp_coverB',
  'tp_coverC',
  'tp_spineA',
  'tp_spineB',
  'tp_spineC',
};

/// The tapes' colour slots: labels, cards, prints and covers (`body`,
/// their pictures), shells and trays (`trim`), clear plastic and the
/// slim case's coloured base (`accent`).
final tapeSlots = <String, List<ColourSlot>>{
  'tpCassette': const [
    ColourSlot('body', [_pic], textures: {'tp_casLabelA', 'tp_casLabelB'}),
    ColourSlot('trim', [_casShell]),
  ],
  'tpCassetteBox': const [
    ColourSlot('body', [_pic], textures: {'tp_jcardA', 'tp_jcardB'}),
    ColourSlot('trim', [_casShell]),
    ColourSlot('accent', [_clearTint]),
  ],
  'tpVhs': const [
    ColourSlot(
      'body',
      [_pic],
      textures: {
        'tp_vhsLabelA',
        'tp_vhsLabelB',
        'tp_vhsSpineA',
        'tp_vhsSpineB',
      },
    ),
    ColourSlot('trim', [_vhsShell]),
  ],
  'tpVhsSleeve': const [
    ColourSlot('body', [_pic], textures: {'tp_sleeveA', 'tp_sleeveB'}),
    ColourSlot('trim', [_vhsShell]),
  ],
  'tpCd': const [
    ColourSlot('body', [_pic], textures: _cds),
  ],
  'tpJewelCase': const [
    ColourSlot('body', [_pic], textures: {..._cds, ..._covers}),
    ColourSlot('trim', [_tray]),
    ColourSlot('accent', [_clearTint]),
  ],
  'tpSlimCase': const [
    ColourSlot('body', [_pic], textures: _cds),
    ColourSlot('accent', [_slimPink, _lidTint]),
  ],
  'tpCdWallet': const [
    ColourSlot('body', [_pic], textures: _cds),
    ColourSlot('trim', [_nylon]),
  ],
  'tpCdStack': const [
    ColourSlot('body', [_pic], textures: _covers),
    ColourSlot('trim', [_tray]),
  ],
};

const _cassetteWays = [
  RoomColourway(
    'mintPink',
    'Mint shell, pink label',
    colours: {'body': 0xFFF06AA8, 'trim': 0xFF2EC4B6},
  ),
  RoomColourway(
    'tangerine',
    'Tangerine shell, lemon label',
    colours: {'body': 0xFFFFD23A, 'trim': 0xFFF27A1A},
  ),
  RoomColourway(
    'clearBlue',
    'Clear blue shell, lime label',
    colours: {'body': 0xFF8CE04A, 'trim': 0xFF6AA8F8},
    clear: {'trim'},
  ),
  RoomColourway(
    'chalk',
    'Chalk',
    colours: {'body': 0xFFD8D2C4, 'trim': 0xFFE6E2DA},
    muted: true,
  ),
];

const _boxWays = [
  RoomColourway(
    'pinkBox',
    'Pink box, white tape',
    colours: {'body': 0xFF2AB8C8, 'trim': 0xFFE8E4DC, 'accent': 0xFFF4A0C8},
  ),
  RoomColourway(
    'aquaBox',
    'Aqua box, orange card',
    colours: {'body': 0xFFF07418, 'trim': 0xFF1E1E26, 'accent': 0xFF8CE0E8},
  ),
  RoomColourway(
    'lemonBox',
    'Lemon box, violet card',
    colours: {'body': 0xFF6A30D0, 'trim': 0xFFE23A44, 'accent': 0xFFF4E070},
  ),
  RoomColourway(
    'smoke',
    'Smoke',
    colours: {'body': 0xFFB0A890, 'trim': 0xFF3A3A40, 'accent': 0xFF9C9CA4},
    muted: true,
  ),
];

const _vhsWays = [
  RoomColourway(
    'redShell',
    'Red shell, yellow labels',
    colours: {'body': 0xFFF4E04A, 'trim': 0xFFC8202C},
  ),
  RoomColourway(
    'tealShell',
    'Teal shell, pink labels',
    colours: {'body': 0xFFF07AB0, 'trim': 0xFF189C9C},
  ),
  RoomColourway(
    'clearIce',
    'Clear ice shell, blue labels',
    colours: {'body': 0xFF3A6AE0, 'trim': 0xFFC8E4F4},
    clear: {'trim'},
  ),
  RoomColourway(
    'grey',
    'Grey',
    colours: {'body': 0xFFC8C0AC, 'trim': 0xFF6A6C74},
    muted: true,
  ),
];

const _sleeveWays = [
  RoomColourway(
    'magenta',
    'Magenta case',
    colours: {'body': 0xFFC0287C, 'trim': _vhsShell},
  ),
  RoomColourway(
    'teal',
    'Teal case, white tape',
    colours: {'body': 0xFF10868C, 'trim': 0xFFE8E6E0},
  ),
  RoomColourway(
    'orange',
    'Orange case, blue tape',
    colours: {'body': 0xFFF07418, 'trim': 0xFF2A3A9C},
  ),
  RoomColourway(
    'kraft',
    'Kraft',
    colours: {'body': 0xFF9C8460, 'trim': 0xFF4A4A50},
    muted: true,
  ),
];

const _cdWays = [
  RoomColourway('cobalt', 'Cobalt', colours: {'body': 0xFF2048D0}),
  RoomColourway('lime', 'Lime', colours: {'body': 0xFF7CD428}),
  RoomColourway('coral', 'Coral', colours: {'body': 0xFFF0604A}),
  RoomColourway('silver', 'Silver', colours: {'body': 0xFF9CA2AC}, muted: true),
];

const _jewelWays = [
  RoomColourway(
    'blueTray',
    'Blue tray, coral print',
    colours: {'body': 0xFFF0604A, 'trim': 0xFF2A62E0, 'accent': _clearTint},
  ),
  RoomColourway(
    'pinkTray',
    'Pink tray, aqua print',
    colours: {'body': 0xFF2AB8C8, 'trim': 0xFFF05AA0, 'accent': 0xFFF0D8E8},
  ),
  RoomColourway(
    'greenTray',
    'Green tray, violet print',
    colours: {'body': 0xFF7A30C0, 'trim': 0xFF3CB44A, 'accent': 0xFFD8F0D0},
  ),
  RoomColourway(
    'smoke',
    'Smoke',
    colours: {'body': 0xFF8A8C94, 'trim': 0xFF3A3A40, 'accent': 0xFFA8A8B0},
    muted: true,
  ),
];

const _slimWays = [
  RoomColourway(
    'aqua',
    'Aqua base, orange disc',
    colours: {'body': 0xFFF07418, 'accent': 0xFF2AC8D8},
  ),
  RoomColourway(
    'lime',
    'Lime base, violet disc',
    colours: {'body': 0xFF7A30C0, 'accent': 0xFF9CE020},
  ),
  RoomColourway(
    'orange',
    'Orange base, blue disc',
    colours: {'body': 0xFF2048D0, 'accent': 0xFFFF8A1C},
  ),
  RoomColourway(
    'smoke',
    'Smoke',
    colours: {'body': 0xFFB0A890, 'accent': 0xFF8A8C94},
    muted: true,
  ),
];

const _walletWays = [
  RoomColourway(
    'purple',
    'Purple nylon, lime discs',
    colours: {'body': 0xFF7CD428, 'trim': 0xFF6A2CB0},
  ),
  RoomColourway(
    'red',
    'Red nylon, aqua discs',
    colours: {'body': 0xFF2AB8C8, 'trim': 0xFFC8202C},
  ),
  RoomColourway(
    'teal',
    'Teal nylon, pink discs',
    colours: {'body': 0xFFF05AA0, 'trim': 0xFF10868C},
  ),
  RoomColourway(
    'denim',
    'Denim',
    colours: {'body': 0xFFB0A890, 'trim': 0xFF3A4A6A},
    muted: true,
  ),
];

const _stackWays = [
  RoomColourway(
    'blueTray',
    'Blue trays, coral prints',
    colours: {'body': 0xFFF0604A, 'trim': 0xFF2A62E0},
  ),
  RoomColourway(
    'pinkTray',
    'Pink trays, aqua prints',
    colours: {'body': 0xFF2AB8C8, 'trim': 0xFFF05AA0},
  ),
  RoomColourway(
    'greenTray',
    'Green trays, violet prints',
    colours: {'body': 0xFF7A30C0, 'trim': 0xFF3CB44A},
  ),
  RoomColourway(
    'smoke',
    'Smoke',
    colours: {'body': 0xFF8A8C94, 'trim': 0xFF3A3A40},
    muted: true,
  ),
];

/// The tapes' colourways (after their own look).
final tapeColourways = <String, List<RoomColourway>>{
  'tpCassette': _cassetteWays,
  'tpCassetteBox': _boxWays,
  'tpVhs': _vhsWays,
  'tpVhsSleeve': _sleeveWays,
  'tpCd': _cdWays,
  'tpJewelCase': _jewelWays,
  'tpSlimCase': _slimWays,
  'tpCdWallet': _walletWays,
  'tpCdStack': _stackWays,
};
