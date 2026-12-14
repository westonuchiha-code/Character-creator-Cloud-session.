/// Tobacco as small decor: a few plain models ([tobaccoObjects]) with
/// their colour slots and colourways ([tobaccoSlots],
/// [tobaccoColourways]: colourways.dart reads them). A cigarette (new,
/// burning, stubbed out), a cigar (new, burning, half smoked), a soft
/// pack, an open flip-top pack, a carton, an open metal cigarette case,
/// a cigar tube, an open wooden cigar box and a slide-out gift box.
///
/// Our own made-up makes (tobacco_art.dart), never a real brand. Each
/// model's only options: its colourway and its second design (the swap:
/// VIREO's pack instead of TOLLAN's, CAYO's cigars instead of BAROSA's,
/// a white tip instead of cork, the crest case instead of the
/// engine-turned one).
///
/// True sizes: a king-size cigarette is 84 × 7.8 mm with a 25 mm tip, a
/// corona cigar 140 × 16.6 mm, a pack 55 × 22 × 87 mm, a carton of ten
/// 275 × 90 × 46 mm. Layers that lie over each other face apart or stand
/// at least 2 mm apart (no depth buffer: docs/MODEL_RULES.md); round
/// things lie on an edge, never a face; things resting on things leave
/// their hidden bottoms out.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart'
    show AgGeo, AgP, agCap, agCcw, agInset, agRR, agRing, agTop, agOnTop;
import 'catalogue.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId;
import 'tobacco_art.dart'
    show
        cartonFaces,
        cartonNetH,
        cartonNetW,
        giftNetH,
        giftNetW,
        giftSideH,
        giftTopW,
        packD,
        packFaces,
        packH,
        packNetH,
        packNetW,
        packW;

/// A colour picture's tint (it keeps its own colours).
const _pic = 0xFFFFFFFF;

/// Cigarette paper, a cigar's wrapper, the inside of a pack, the cut
/// tobacco, a filter's end, ash, char.
const _paper = 0xFFF4F2EC, _wrapper = 0xFF9A6238, _card = 0xFFE8E2D4;
const _tobacco = 0xFF8A5A34, _filter = 0xFFF0ECE2, _ashC = 0xFFB8B4AE;
const _charC = 0xFF4A3A30;

/// The cigar box's cedar, the gift box's drawer, the metals.
const _cedar = 0xFFB0703C, _drawer = 0xFFF0E2C0;
const _silver = 0xFFC8CED8, _gold = 0xFFE0B848;

/// A piece: its triangles, colour, picture and the swapped look's.
class _Pc {
  _Pc(this.geo, this.colour, this.tex, {this.alt});
  final AgGeo geo;
  final int colour;
  final String tex;
  final String? alt;

  _Pc moved(Matrix4 m) => _Pc(geo.moved(m), colour, tex, alt: alt);
}

void _add(ShapeKit k, List<_Pc> ps, [Matrix4? m]) {
  for (final p in ps) {
    if (p.geo.tris.isEmpty) continue;
    k.mesh(
      p.geo.build(m ?? Matrix4.identity()),
      p.colour,
      tex: p.tex,
      alt: p.alt,
      map: const TexMap.mesh(),
    );
  }
}

List<_Pc> _moved(List<_Pc> ps, Matrix4 m) => [for (final p in ps) p.moved(m)];

/// Placed at ([x], [y], [z]), turned [yaw] about the upright.
Matrix4 _at(double x, double y, double z, double yaw) =>
    Matrix4.translation(Vector3(x, y, z)) * Matrix4.rotationY(yaw);

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

const _mm = 0.001;

// ----------------------------------------------------------------- round

/// A ring of a round piece: its middle, its two across-axes, its radii
/// on each, and the picture's v there.
typedef _Ring = (
  Vector3 c,
  Vector3 e1,
  Vector3 e2,
  double r1,
  double r2,
  double v,
);

/// [seg] points round [r], the first straight down [e2] (so a piece
/// lying along a floor stands on an edge, not a face).
List<Vector3> _round(_Ring r, int seg) {
  final (c, e1, e2, r1, r2, _) = r;
  return [
    for (var k = 0; k <= seg; k++)
      () {
        final t = -math.pi / 2 + 2 * math.pi * k / seg;
        return c + e1 * (r1 * math.cos(t)) + e2 * (r2 * math.sin(t));
      }(),
  ];
}

/// The skin between [rings], [seg] round; the picture once round (u)
/// and the rings' v along. [axis]: the way the rings go (for a step
/// between two rings in one place).
AgGeo _skin(List<_Ring> rings, int seg, Vector3 axis) {
  final g = AgGeo();
  for (var i = 0; i + 1 < rings.length; i++) {
    final a = rings[i], b = rings[i + 1];
    final pa = _round(a, seg), pb = _round(b, seg);
    final d = b.$1 - a.$1;
    final ax = d.length > 1e-9 ? (d.clone()..normalize()) : axis;
    final along = d.dot(ax);
    for (var k = 0; k < seg; k++) {
      final mid = (pa[k] + pa[k + 1]) * 0.5 - a.$1;
      final rad = mid - ax * mid.dot(ax);
      if (rad.length > 1e-12) rad.normalize();
      final dr = (b.$4 + b.$5 - a.$4 - a.$5) / 2;
      final out = rad * along - ax * dr;
      g.quad(
        pa[k],
        pa[k + 1],
        pb[k + 1],
        pb[k],
        (k / seg, a.$6),
        ((k + 1) / seg, a.$6),
        ((k + 1) / seg, b.$6),
        (k / seg, b.$6),
        out,
      );
    }
  }
  return g;
}

/// A flat end over ring [r] facing [out], its picture once over it.
AgGeo _end(_Ring r, int seg, Vector3 out) {
  final g = AgGeo();
  final pts = _round(r, seg);
  for (var k = 0; k < seg; k++) {
    final t0 = -math.pi / 2 + 2 * math.pi * k / seg;
    final t1 = -math.pi / 2 + 2 * math.pi * (k + 1) / seg;
    g.tri(
      r.$1,
      pts[k],
      pts[k + 1],
      (0.5, 0.5),
      (0.5 + 0.5 * math.cos(t0), 0.5 - 0.5 * math.sin(t0)),
      (0.5 + 0.5 * math.cos(t1), 0.5 - 0.5 * math.sin(t1)),
      out,
    );
  }
  return g;
}

/// A ring lying along x at [x] (its middle [h] up and [dz] aside), [r]
/// across ([r2] up and down), v [v].
_Ring _lx(
  double x,
  double h,
  double r,
  double v, {
  double? r2,
  double dz = 0,
}) => (_v(x, h, dz), _v(0, 0, 1), _v(0, 1, 0), r, r2 ?? r, v);

final _xAxis = _v(1, 0, 0);

/// Rings from [x0] to [x1] at [r] ([h] up), no longer than [step] apart;
/// v from x by [vOf].
List<_Ring> _run(
  double x0,
  double x1,
  double r,
  double h,
  double Function(double x) vOf, {
  double step = 0.02,
}) {
  final n = math.max(1, ((x1 - x0).abs() / step).ceil());
  return [
    for (var i = 0; i <= n; i++)
      () {
        final x = x0 + (x1 - x0) * i / n;
        return _lx(x, h, r, vOf(x));
      }(),
  ];
}

// ------------------------------------------------------------ cigarette

/// A cigarette's radius and tip; its paper's picture repeat.
const _cigR = 0.0039, _tipL = 0.025, _paperRep = 0.06;

/// A cigarette lying along x on y = 0, its mouth end at x = 0; its
/// paper to [paperTo] (from the mouth end), then: a cut end
/// ([burn] 'new'), char, the ember and ash ('lit'), or crushed and
/// burnt out ('butt').
List<_Pc> _cigarette(double paperTo, String burn) {
  const r = _cigR, h = _cigR, seg = 8;
  final ps = <_Pc>[];
  final tip = _skin(_run(0, _tipL, r, h, (x) => x / _tipL), seg, _xAxis);
  ps.add(_Pc(tip, _pic, 'tb_tipA', alt: 'tb_tipB'));
  ps.add(_Pc(_end(_lx(0, h, r, 0), seg, -_xAxis), _filter, 'tb_filterEnd'));
  double pv(double x) => (x - _tipL) / _paperRep;
  switch (burn) {
    case 'new':
      ps.add(
        _Pc(
          _skin(_run(_tipL, paperTo, r, h, pv), seg, _xAxis),
          _paper,
          'tb_paper',
        ),
      );
      ps.add(
        _Pc(_end(_lx(paperTo, h, r, 0), seg, _xAxis), _tobacco, 'tb_shreds'),
      );
    case 'lit':
      final c0 = paperTo - 0.0015, e1 = paperTo + 0.0016;
      ps.add(
        _Pc(_skin(_run(_tipL, c0, r, h, pv), seg, _xAxis), _paper, 'tb_paper'),
      );
      ps.add(
        _Pc(
          _skin(
            [_lx(c0, h, r, 0), _lx(paperTo, h, r * 0.99, 0.4)],
            seg,
            _xAxis,
          ),
          _charC,
          'tb_char',
        ),
      );
      ps.add(
        _Pc(
          _skin(
            [_lx(paperTo, h, r * 0.99, 0), _lx(e1, h, r * 0.95, 1)],
            seg,
            _xAxis,
          ),
          _pic,
          'tb_ember',
        ),
      );
      // The ash: a little rough, narrowing to its end.
      final ash = [
        _lx(e1, h, r * 0.95, 0),
        _lx(e1 + 0.002, h, r * 0.97, 0.25),
        _lx(e1 + 0.004, h, r * 0.9, 0.5),
        _lx(e1 + 0.0062, h, r * 0.86, 0.75),
        _lx(e1 + 0.0074, h, r * 0.66, 0.9),
      ];
      ps.add(_Pc(_skin(ash, seg, _xAxis), _ashC, 'tb_ash'));
      ps.add(_Pc(_end(ash.last, seg, _xAxis), 0xFF8A8580, 'tb_ash'));
    case 'butt':
      // Paper to [paperTo], then crushed: flattened, bent aside, burnt.
      ps.add(
        _Pc(
          _skin(_run(_tipL, paperTo, r, h, pv), seg, _xAxis),
          _paper,
          'tb_paper',
        ),
      );
      final crush = [
        _lx(paperTo, h, r, 0),
        _lx(
          paperTo + 0.003,
          h - 0.0006,
          r * 1.12,
          0.5,
          r2: r * 0.78,
          dz: 0.0007,
        ),
        _lx(paperTo + 0.0055, h - 0.0015, r * 1.24, 1, r2: r * 0.5, dz: 0.002),
      ];
      ps.add(_Pc(_skin(crush.sublist(0, 2), seg, _xAxis), _paper, 'tb_paper'));
      ps.add(_Pc(_skin(crush.sublist(1), seg, _xAxis), _charC, 'tb_char'));
      ps.add(_Pc(_end(crush.last, seg, _xAxis), 0xFF6A6460, 'tb_ash'));
  }
  return ps;
}

void _cigNew(ShapeKit k) =>
    _add(k, _cigarette(0.084, 'new'), _at(-0.042, 0, 0, 0.35));

void _cigLit(ShapeKit k) =>
    _add(k, _cigarette(0.061, 'lit'), _at(-0.035, 0, 0, -0.4));

void _cigButt(ShapeKit k) =>
    _add(k, _cigarette(0.03, 'butt'), _at(-0.017, 0, 0, 0.6));

/// A stubbed-out butt's length (mouth end to the crushed end), metres.
const cigButtLength = 0.0355;

/// A stubbed-out butt (the cigarette butt's) into [k], moved by [m]: it
/// lies along x on y = 0, its mouth end at x = 0 ([cigButtLength] long).
/// Its swap is the white tip (the ashtrays put butts in theirs).
void addCigaretteButt(ShapeKit k, Matrix4 m) =>
    _add(k, _cigarette(0.03, 'butt'), m);

// ---------------------------------------------------------------- cigar

/// A corona's radius; its band (14 mm wide, standing 0.45 mm proud).
const _cgR = 0.0083, _bandW = 0.014, _bandT = 0.00045;

/// A cigar lying along x on y = 0, its foot at x = 0, its head at [len]
/// (the band 18 mm from it); the foot: 'new' (cut), 'lit' (ash, ember
/// and char) or 'half' (burnt down, a short ash). [ash]: the ash's
/// length.
List<_Pc> _cigar(double len, String foot, {double ash = 0.016}) {
  const r = _cgR, h = _cgR + _bandT, seg = 10;
  final ps = <_Pc>[];
  double lv(double x) => x / 0.064;
  // The head: a rounded cap.
  final b1 = len - 0.012, b0 = b1 - _bandW;
  final head = [
    _lx(b1, h, r, lv(b1)),
    ..._run(b1, len - 0.006, r, h, lv).skip(1),
    _lx(len - 0.003, h, r * 0.8, lv(len - 0.003)),
    _lx(len - 0.001, h, r * 0.45, lv(len - 0.001)),
    _lx(len, h, 0, lv(len)),
  ];
  ps.add(_Pc(_skin(head, seg, _xAxis), _wrapper, 'tb_leaf'));
  // The band, with its edges.
  const rb = r + _bandT;
  ps.add(
    _Pc(
      _skin(
        [
          _lx(b0, h, r, 0),
          _lx(b0, h, rb, 0),
          _lx(b1, h, rb, 1),
          _lx(b1, h, r, 1),
        ],
        seg,
        _xAxis,
      ),
      _pic,
      'tb_bandA',
      alt: 'tb_bandB',
    ),
  );
  // The body from the foot to the band.
  final x0 = switch (foot) {
    'new' => 0.0,
    'lit' => ash + 0.0035,
    _ => 0.008,
  };
  ps.add(_Pc(_skin(_run(x0, b0, r, h, lv), seg, _xAxis), _wrapper, 'tb_leaf'));
  switch (foot) {
    case 'new':
      ps.add(_Pc(_end(_lx(0, h, r, 0), seg, -_xAxis), _tobacco, 'tb_shreds'));
    case 'lit' || 'half':
      // Char, then the ember, then the ash out to its end.
      final e0 = x0 - 0.0015, a0 = e0 - 0.002;
      ps.add(
        _Pc(
          _skin([_lx(e0, h, r * 0.99, 0), _lx(x0, h, r, 0.5)], seg, _xAxis),
          _charC,
          'tb_char',
        ),
      );
      ps.add(
        _Pc(
          _skin(
            [_lx(a0, h, r * 0.95, 0), _lx(e0, h, r * 0.99, 1)],
            seg,
            _xAxis,
          ),
          _pic,
          'tb_ember',
        ),
      );
      final ends = foot == 'lit'
          ? [
              _lx(a0, h, r * 0.95, 1),
              _lx(a0 - ash * 0.3, h, r * 0.97, 0.7),
              _lx(a0 - ash * 0.55, h, r * 0.92, 0.45),
              _lx(a0 - ash * 0.8, h, r * 0.95, 0.2),
              _lx(0, h, r * 0.86, 0),
            ]
          : [
              _lx(a0, h, r * 0.95, 1),
              _lx(a0 - 0.0025, h, r * 0.9, 0.5),
              _lx(0, h, r * 0.7, 0),
            ];
      ps.add(_Pc(_skin(ends, seg, -_xAxis), _ashC, 'tb_ash'));
      ps.add(_Pc(_end(ends.last, seg, -_xAxis), 0xFF8A8580, 'tb_ash'));
  }
  return ps;
}

void _cigarNew(ShapeKit k) =>
    _add(k, _cigar(0.14, 'new'), _at(-0.07, 0, 0, 0.3));

void _cigarLit(ShapeKit k) =>
    _add(k, _cigar(0.122, 'lit'), _at(-0.061, 0, 0, -0.35));

void _cigarHalf(ShapeKit k) =>
    _add(k, _cigar(0.07, 'half'), _at(-0.035, 0, 0, 0.5));

// ---------------------------------------------------------------- faces

/// A texel box (x, y, w, h) of a [w] × [h] picture as (u0, v0, u1, v1).
(double, double, double, double) _uvBox((int, int, int, int) b, int w, int h) =>
    (b.$1 / w, b.$2 / h, (b.$1 + b.$3) / w, (b.$2 + b.$4) / h);

/// A flat face of points [pts] (convex, in order), its picture laid
/// over a face whose bottom-left is [o], running [uLen] along [uDir] and
/// [vLen] up [vDir], into [box]; facing [out].
AgGeo _flat(
  List<Vector3> pts,
  Vector3 o,
  Vector3 uDir,
  double uLen,
  Vector3 vDir,
  double vLen,
  (double, double, double, double) box,
  Vector3 out, {
  bool fine = false,
}) {
  final g = AgGeo();
  final (u0, v0, u1, v1) = box;
  AgP uv(Vector3 p) {
    final a = (p - o).dot(uDir) / uLen, b = (p - o).dot(vDir) / vLen;
    return (u0 + (u1 - u0) * a, v1 - (v1 - v0) * b);
  }

  for (var i = 1; i + 1 < pts.length; i++) {
    g.tri(
      pts[0],
      pts[i],
      pts[i + 1],
      uv(pts[0]),
      uv(pts[i]),
      uv(pts[i + 1]),
      out,
    );
  }
  return fine ? _fine(g) : g;
}

/// [g]'s triangles cut in four, again and again, until none is over
/// 12 mm a side (big faces next to small pieces sort badly; all cut
/// alike, so their shared edges still meet).
AgGeo _fine(AgGeo g) {
  var longest = 0.0;
  for (final (a, b, c, _, _, _) in g.tris) {
    for (final e in [b - a, c - b, a - c]) {
      longest = math.max(longest, e.length);
    }
  }
  var tris = g.tris;
  for (var cut = longest; cut > 0.012; cut /= 2) {
    final next = <(Vector3, Vector3, Vector3, AgP, AgP, AgP)>[];
    AgP mid(AgP p, AgP q) => ((p.$1 + q.$1) / 2, (p.$2 + q.$2) / 2);
    for (final (a, b, c, ua, ub, uc) in tris) {
      final ab = (a + b) * 0.5, bc = (b + c) * 0.5, ca = (c + a) * 0.5;
      final uab = mid(ua, ub), ubc = mid(ub, uc), uca = mid(uc, ua);
      next
        ..add((a, ab, ca, ua, uab, uca))
        ..add((ab, b, bc, uab, ub, ubc))
        ..add((ca, bc, c, uca, ubc, uc))
        ..add((ab, bc, ca, uab, ubc, uca));
    }
    tris = next;
  }
  return AgGeo()..tris.addAll(tris);
}

/// A rectangle from [o] along [u] and [v], its picture tiled [rep]
/// metres a repeat; facing [out].
AgGeo _tiled(Vector3 o, Vector3 u, Vector3 v, double rep, Vector3 out) {
  final g = AgGeo();
  final lu = u.length / rep, lv = v.length / rep;
  g.quad(o, o + u, o + u + v, o + v, (0, lv), (lu, lv), (lu, 0), (0, 0), out);
  return g;
}

/// A pack's faces: each face's frame on the pack (bottom-left, its u
/// and v ways and lengths) and its box in the net.
typedef _Frame = (Vector3, Vector3, double, Vector3, double);

const _pW = packW * _mm, _pD = packD * _mm, _pH = packH * _mm;

final _packFrames = <String, _Frame>{
  'front': (_v(-_pW / 2, 0, _pD / 2), _v(1, 0, 0), _pW, _v(0, 1, 0), _pH),
  'back': (_v(_pW / 2, 0, -_pD / 2), _v(-1, 0, 0), _pW, _v(0, 1, 0), _pH),
  'left': (_v(-_pW / 2, 0, -_pD / 2), _v(0, 0, 1), _pD, _v(0, 1, 0), _pH),
  'right': (_v(_pW / 2, 0, _pD / 2), _v(0, 0, -1), _pD, _v(0, 1, 0), _pH),
  'top': (_v(-_pW / 2, _pH, _pD / 2), _v(1, 0, 0), _pW, _v(0, 0, -1), _pD),
};

/// Points [pts] of a pack face [face] (its picture from the net's
/// [box] face, default the same), facing [out].
_Pc _packFace(
  String face,
  List<Vector3> pts,
  Vector3 out, {
  String? box,
  int colour = _pic,
}) {
  final (o, u, ul, v, vl) = _packFrames[face]!;
  return _Pc(
    _flat(
      pts,
      o,
      u,
      ul,
      v,
      vl,
      _uvBox(packFaces[box ?? face]!, packNetW, packNetH),
      out,
      fine: true,
    ),
    colour,
    'tb_packA',
    alt: 'tb_packB',
  );
}

// ------------------------------------------------------------ soft pack

/// A soft pack standing: its front and back a little full (a ridge down
/// the middle), the tax strip over its top; its bottom left out.
void _softPack(ShapeKit k) {
  const w = _pW / 2, d = _pD / 2, h = _pH, bulge = 0.0012;
  final ps = <_Pc>[];
  for (final (face, z, s) in [('front', d, 1.0), ('back', -d, -1.0)]) {
    for (final side in [-1.0, 1.0]) {
      ps.add(
        _packFace(face, [
          _v(side * w, 0, z),
          _v(0, 0, z + s * bulge),
          _v(0, h, z + s * bulge),
          _v(side * w, h, z),
        ], _v(0, 0, s)),
      );
    }
  }
  ps.add(
    _packFace('left', [
      _v(-w, 0, -d),
      _v(-w, 0, d),
      _v(-w, h, d),
      _v(-w, h, -d),
    ], _v(-1, 0, 0)),
  );
  ps.add(
    _packFace('right', [
      _v(w, 0, d),
      _v(w, 0, -d),
      _v(w, h, -d),
      _v(w, h, d),
    ], _v(1, 0, 0)),
  );
  ps.add(
    _packFace(
      'top',
      [
        _v(-w, h, d),
        _v(0, h, d + bulge),
        _v(w, h, d),
        _v(w, h, -d),
        _v(0, h, -d - bulge),
        _v(-w, h, -d),
      ],
      _v(0, 1, 0),
      box: 'stamp',
    ),
  );
  _add(k, ps, _at(0, 0, 0, 0.3));
}

// ------------------------------------------------------------- flip-top

/// The flip-top's card, its collar's card; the body's front and back
/// cut heights, the collar's top, the twenty's tops.
const _t = 0.0006, _tc = 0.0006;
const _yF = 0.062, _yB = 0.074, _yC = 0.078, _yT = 0.084;

/// The cut's height at depth [z] (the sides slope from front to back).
double _cut(double z) => _yF + (_yB - _yF) * (_pD / 2 - z) / _pD;

/// An open flip-top: the body cut low at the front; the gold collar
/// standing up inside; the twenty's tops showing over it, three pulled
/// up; the lid tipped back 110° on its hinge.
void _flipTop(ShapeKit k) {
  const w = _pW / 2, d = _pD / 2;
  final ps = <_Pc>[];
  // The body's outsides and its cut edges.
  ps.add(
    _packFace('front', [
      _v(-w, 0, d),
      _v(w, 0, d),
      _v(w, _yF, d),
      _v(-w, _yF, d),
    ], _v(0, 0, 1)),
  );
  ps.add(
    _packFace('back', [
      _v(w, 0, -d),
      _v(-w, 0, -d),
      _v(-w, _yB, -d),
      _v(w, _yB, -d),
    ], _v(0, 0, -1)),
  );
  for (final s in [-1.0, 1.0]) {
    final pts = [
      _v(s * w, 0, -d),
      _v(s * w, 0, d),
      _v(s * w, _yF, d),
      _v(s * w, _yB, -d),
    ];
    ps.add(
      _packFace(
        s < 0 ? 'left' : 'right',
        s < 0 ? pts : pts.reversed.toList(),
        _v(s, 0, 0),
      ),
    );
  }
  // (Cut edges: the front and back tops, the sloping sides.)
  ps.add(
    _packFace('front', [
      _v(-w, _yF, d - _t),
      _v(-w, _yF, d),
      _v(w, _yF, d),
      _v(w, _yF, d - _t),
    ], _v(0, 1, 0)),
  );
  ps.add(
    _packFace('back', [
      _v(-w, _yB, -d),
      _v(-w, _yB, -d + _t),
      _v(w, _yB, -d + _t),
      _v(w, _yB, -d),
    ], _v(0, 1, 0)),
  );
  final slopeUp = _v(0, 1, (_yB - _yF) / _pD);
  for (final s in [-1.0, 1.0]) {
    final xo = s * w, xi = s * (w - _t);
    ps.add(
      _packFace(s < 0 ? 'left' : 'right', [
        _v(xo, _yF, d),
        _v(xi, _yF, d),
        _v(xi, _yB, -d),
        _v(xo, _yB, -d),
      ], slopeUp),
    );
  }
  // The collar: its front and sides from the cut up to its top, its top
  // edge, its sides' back ends.
  const cw = w - _t, cz = d - _t;
  final collar = _uvBox(packFaces['collar']!, packNetW, packNetH);
  _Pc collarFace(
    List<Vector3> pts,
    Vector3 o,
    Vector3 u,
    double ul,
    Vector3 out,
  ) => _Pc(
    _flat(pts, o, u, ul, _v(0, 1, 0), _yC - _yF, collar, out, fine: true),
    _pic,
    'tb_packA',
    alt: 'tb_packB',
  );
  ps.add(
    collarFace(
      [_v(-cw, _yF, cz), _v(cw, _yF, cz), _v(cw, _yC, cz), _v(-cw, _yC, cz)],
      _v(-cw, _yF, cz),
      _v(1, 0, 0),
      2 * cw,
      _v(0, 0, 1),
    ),
  );
  for (final s in [-1.0, 1.0]) {
    final pts = [
      _v(s * cw, _cut(-d + _t), -d + _t),
      _v(s * cw, _cut(cz), cz),
      _v(s * cw, _yC, cz),
      _v(s * cw, _yC, -d + _t),
    ];
    ps.add(
      collarFace(
        s < 0 ? pts : pts.reversed.toList(),
        _v(s * cw, _yF, -d + _t),
        _v(0, 0, 1),
        2 * d,
        _v(s, 0, 0),
      ),
    );
    // Its back end.
    final ci = s * (cw - _tc);
    final end = [
      _v(s * cw, _cut(-d + _t), -d + _t),
      _v(s * cw, _yC, -d + _t),
      _v(ci, _yC, -d + _t),
      _v(ci, _cut(-d + _t), -d + _t),
    ];
    ps.add(
      collarFace(
        s < 0 ? end : end.reversed.toList(),
        _v(s * cw, _yF, -d + _t),
        _v(0, 0, 1),
        2 * d,
        _v(0, 0, -1),
      ),
    );
  }
  // Its top edge.
  const iw = cw - _tc, iz = cz - _tc, bz = -d + _t;
  for (final (a, b, c, e) in [
    (_v(-cw, _yC, cz), _v(cw, _yC, cz), _v(iw, _yC, iz), _v(-iw, _yC, iz)),
    (_v(-cw, _yC, bz), _v(-cw, _yC, cz), _v(-iw, _yC, iz), _v(-iw, _yC, bz)),
    (_v(iw, _yC, bz), _v(iw, _yC, iz), _v(cw, _yC, cz), _v(cw, _yC, bz)),
  ]) {
    ps.add(
      collarFace(
        [a, b, c, e],
        _v(-cw, _yF, cz),
        _v(1, 0, 0),
        2 * cw,
        _v(0, 1, 0),
      ),
    );
  }
  // The twenty: their tips' sides above the collar (and the back wall),
  // their ends on top.
  const tipRep = 0.0074;
  AgGeo tips(Vector3 o, Vector3 u, Vector3 v, Vector3 out) {
    final g = AgGeo();
    final lu = u.length / tipRep;
    final v0 = v.length / _tipL;
    g.quad(o, o + u, o + u + v, o + v, (0, v0), (lu, v0), (lu, 0), (0, 0), out);
    return g;
  }

  const tipH = _yT - _yC;
  for (final g in [
    tips(_v(-iw, _yC, iz), _v(2 * iw, 0, 0), _v(0, tipH, 0), _v(0, 0, 1)),
    tips(_v(-iw, _yC, bz), _v(0, 0, iz - bz), _v(0, tipH, 0), _v(-1, 0, 0)),
    tips(_v(iw, _yC, iz), _v(0, 0, bz - iz), _v(0, tipH, 0), _v(1, 0, 0)),
    tips(_v(iw, _yB, bz), _v(-2 * iw, 0, 0), _v(0, _yT - _yB, 0), _v(0, 0, -1)),
  ]) {
    ps.add(_Pc(g, _pic, 'tb_tipA', alt: 'tb_tipB'));
  }
  {
    final g = AgGeo();
    final a = _v(-iw, _yT, iz), b = _v(iw, _yT, iz);
    final c = _v(iw, _yT, bz), e = _v(-iw, _yT, bz);
    g.quad(a, b, c, e, (0, 1), (1, 1), (1, 0), (0, 0), _v(0, 1, 0));
    ps.add(_Pc(g, _pic, 'tb_ends'));
  }
  // Three pulled up (where the ends picture has them: 7, 6, 7 across).
  for (final (row, i, rise) in [(1, 3, 0.009), (2, 1, 0.016), (2, 4, 0.012)]) {
    final cx = -iw + (row == 1 ? 0.0074 : 0.0037) + i * 0.0074;
    final cz2 = bz + 0.0035 + row * 0.0065;
    _Ring up(double y, double v) =>
        (_v(cx, y, cz2), _v(1, 0, 0), _v(0, 0, 1), 0.0036, 0.0036, v);
    final top = _yT + rise;
    ps.add(
      _Pc(
        _skin(
          [
            up(_yT, rise / _tipL),
            up((_yT + top) / 2, rise / _tipL / 2),
            up(top, 0),
          ],
          8,
          _v(0, 1, 0),
        ),
        _pic,
        'tb_tipA',
        alt: 'tb_tipB',
      ),
    );
    ps.add(_Pc(_end(up(top, 0), 8, _v(0, 1, 0)), _filter, 'tb_filterEnd'));
  }
  // The lid, built shut, then tipped back on its hinge.
  final lid = <_Pc>[];
  lid.add(
    _packFace('top', [
      _v(-w, _pH, d),
      _v(w, _pH, d),
      _v(w, _pH, -d),
      _v(-w, _pH, -d),
    ], _v(0, 1, 0)),
  );
  lid.add(
    _packFace('front', [
      _v(-w, _yF, d),
      _v(w, _yF, d),
      _v(w, _pH, d),
      _v(-w, _pH, d),
    ], _v(0, 0, 1)),
  );
  lid.add(
    _packFace('back', [
      _v(w, _yB, -d),
      _v(-w, _yB, -d),
      _v(-w, _pH, -d),
      _v(w, _pH, -d),
    ], _v(0, 0, -1)),
  );
  for (final s in [-1.0, 1.0]) {
    final pts = [
      _v(s * w, _yB, -d),
      _v(s * w, _yF, d),
      _v(s * w, _pH, d),
      _v(s * w, _pH, -d),
    ];
    lid.add(
      _packFace(
        s < 0 ? 'left' : 'right',
        s < 0 ? pts.reversed.toList() : pts,
        _v(s, 0, 0),
      ),
    );
  }
  // Its card inside and its cut edges.
  const lw = w - _t, ld = d - _t, lh = _pH - _t;
  const rep = 0.05;
  final cardTex = photoTexId('paper');
  _Pc card(Vector3 o, Vector3 u, Vector3 v, Vector3 out) =>
      _Pc(_tiled(o, u, v, rep, out), _card, cardTex);
  lid.add(
    card(_v(-lw, lh, -ld), _v(2 * lw, 0, 0), _v(0, 0, 2 * ld), _v(0, -1, 0)),
  );
  lid.add(
    card(_v(-lw, _yF, ld), _v(2 * lw, 0, 0), _v(0, lh - _yF, 0), _v(0, 0, -1)),
  );
  lid.add(
    card(_v(-lw, _yB, -ld), _v(2 * lw, 0, 0), _v(0, lh - _yB, 0), _v(0, 0, 1)),
  );
  for (final s in [-1.0, 1.0]) {
    final g = AgGeo();
    final a = _v(s * lw, _cut(ld), ld), b = _v(s * lw, _cut(-ld), -ld);
    final c = _v(s * lw, lh, -ld), e = _v(s * lw, lh, ld);
    g.quad(a, b, c, e, (0, 1), (1, 1), (1, 0), (0, 0), _v(-s, 0, 0));
    lid.add(_Pc(g, _card, cardTex));
  }
  lid.add(
    _packFace('front', [
      _v(-w, _yF, d),
      _v(-w, _yF, d - _t),
      _v(w, _yF, d - _t),
      _v(w, _yF, d),
    ], _v(0, -1, 0)),
  );
  for (final s in [-1.0, 1.0]) {
    lid.add(
      _packFace(s < 0 ? 'left' : 'right', [
        _v(s * w, _yF, d),
        _v(s * w, _yB, -d),
        _v(s * lw, _yB, -d),
        _v(s * lw, _yF, d),
      ], -slopeUp),
    );
  }
  final hinge =
      Matrix4.translation(_v(0, _yB, -d)) *
      Matrix4.rotationX(-110 * math.pi / 180) *
      Matrix4.translation(_v(0, -_yB, d));
  ps.addAll(_moved(lid, hinge));
  _add(k, ps, _at(0, 0, 0.012, -0.3));
}

// --------------------------------------------------------------- carton

/// A carton of ten lying flat (275 × 90 × 46 mm); its bottom left out.
void _carton(ShapeKit k) {
  const l = 0.275, dd = 0.09, h = 0.046;
  const x = l / 2, z = dd / 2;
  final ps = <_Pc>[];
  _Pc face(
    String f,
    List<Vector3> pts,
    Vector3 o,
    Vector3 u,
    double ul,
    Vector3 v,
    double vl,
    Vector3 out,
  ) => _Pc(
    _flat(
      pts,
      o,
      u,
      ul,
      v,
      vl,
      _uvBox(cartonFaces[f]!, cartonNetW, cartonNetH),
      out,
    ),
    _pic,
    'tb_cartonA',
    alt: 'tb_cartonB',
  );
  ps.add(
    face(
      'top',
      [_v(-x, h, z), _v(x, h, z), _v(x, h, -z), _v(-x, h, -z)],
      _v(-x, h, z),
      _v(1, 0, 0),
      l,
      _v(0, 0, -1),
      dd,
      _v(0, 1, 0),
    ),
  );
  ps.add(
    face(
      'side',
      [_v(-x, 0, z), _v(x, 0, z), _v(x, h, z), _v(-x, h, z)],
      _v(-x, 0, z),
      _v(1, 0, 0),
      l,
      _v(0, 1, 0),
      h,
      _v(0, 0, 1),
    ),
  );
  ps.add(
    face(
      'side',
      [_v(x, 0, -z), _v(-x, 0, -z), _v(-x, h, -z), _v(x, h, -z)],
      _v(x, 0, -z),
      _v(-1, 0, 0),
      l,
      _v(0, 1, 0),
      h,
      _v(0, 0, -1),
    ),
  );
  ps.add(
    face(
      'end',
      [_v(-x, 0, -z), _v(-x, 0, z), _v(-x, h, z), _v(-x, h, -z)],
      _v(-x, 0, -z),
      _v(0, 0, 1),
      dd,
      _v(0, 1, 0),
      h,
      _v(-1, 0, 0),
    ),
  );
  ps.add(
    face(
      'end',
      [_v(x, 0, z), _v(x, 0, -z), _v(x, h, -z), _v(x, h, z)],
      _v(x, 0, z),
      _v(0, 0, -1),
      dd,
      _v(0, 1, 0),
      h,
      _v(1, 0, 0),
    ),
  );
  _add(k, ps, _at(0, 0, 0, 0.25));
}

// ----------------------------------------------------------------- case

/// A slim cigarette case lying open (92 × 70 mm, 10 mm shut): eight
/// cigarettes in a row in its tray, its lid up and back 100° on the
/// hinge along the back, the engraving on the lid's outside.
void _case(ShapeKit k) {
  const hw = 0.046, hd = 0.035, depth = 0.005, wall = 0.0008;
  final metal = photoTexId('silver_chrome');
  final outline = agCcw(agRR(0, 0, 2 * hw, 2 * hd, 0.006, seg: 3));
  final inner = agInset(outline, wall);
  // A half, built in its own space (x right, y back, z up).
  List<_Pc> half({required bool lid}) {
    final ring = agRing(outline, inner, 0, wall, depth, rep: 0.04);
    final floor = AgGeo();
    agCap(floor, inner, wall, _v(0, 0, 1), null, 0.04);
    return [
      _Pc(ring, _silver, metal),
      _Pc(floor, _silver, metal),
      if (lid)
        () {
          final g = AgGeo();
          agCap(g, outline, 0, _v(0, 0, -1), (-hw, -hd, 2 * hw, 2 * hd), 1);
          // (Seen from below, the picture's x runs the other way: turn
          // it back.)
          for (var i = 0; i < g.tris.length; i++) {
            final (a, b, c, ua, ub, uc) = g.tris[i];
            g.tris[i] = (
              a,
              b,
              c,
              (1 - ua.$1, ua.$2),
              (1 - ub.$1, ub.$2),
              (1 - uc.$1, uc.$2),
            );
          }
          return _Pc(g, _silver, 'tb_caseA', alt: 'tb_caseB');
        }(),
    ];
  }

  final ps = <_Pc>[..._moved(half(lid: false), agOnTop(0))];
  // Shut, the lid is the tray turned over onto it; open, it turns back
  // about the hinge.
  final shut =
      Matrix4.translation(_v(0, depth, 0)) *
      Matrix4.rotationX(math.pi) *
      Matrix4.translation(_v(0, -depth, 0));
  final hinge =
      Matrix4.translation(_v(0, depth, -hd)) *
      Matrix4.rotationX(-100 * math.pi / 180) *
      Matrix4.translation(_v(0, -depth, hd));
  ps.addAll(_moved(half(lid: true), hinge * shut * agOnTop(0)));
  // The row: filters to the left, each a hair from the next.
  for (var i = 0; i < 8; i++) {
    final z = -0.0275 + i * 0.00785;
    ps.addAll(_moved(_cigarette(0.084, 'new'), _at(-0.042, wall, z, 0)));
  }
  _add(k, ps, _at(0, 0, 0, -0.25));
}

// ----------------------------------------------------------- cigar tube

/// A screw-top cigar tube lying (160 × 22 mm): a rounded closed end,
/// the printed body, a step up to the ridged cap, its rounded top.
void _tube(ShapeKit k) {
  const r = 0.011, rc = 0.0114, h = rc, seg = 12;
  const body = 0.126, len = 0.16;
  final ps = <_Pc>[];
  final printed = [
    _lx(0, h, 0, 0),
    _lx(0.0012, h, r * 0.62, 0.008),
    _lx(0.004, h, r * 0.92, 0.03),
    ..._run(0.008, body, r, h, (x) => x / body),
  ];
  ps.add(_Pc(_skin(printed, seg, _xAxis), _pic, 'tb_tubeA', alt: 'tb_tubeB'));
  double cv(double x) => (x - body) / 0.008;
  final cap = [
    _lx(body, h, r, cv(body)),
    _lx(body, h, rc, cv(body)),
    ..._run(body, len - 0.005, rc, h, cv).skip(1),
    _lx(len - 0.0018, h, rc * 0.84, cv(len - 0.0018)),
    _lx(len, h, 0, cv(len)),
  ];
  ps.add(_Pc(_skin(cap, seg, _xAxis), _gold, 'tb_cap'));
  _add(k, ps, _at(-0.08, 0, 0, 0.3));
}

// ------------------------------------------------------------ cigar box

/// The box's outside (200 × 160 mm, 30 mm deep), its walls, floor and
/// lid (8 mm).
const _bxW = 0.1, _bxD = 0.08, _bxH = 0.03, _bxWall = 0.007;
const _bxFloor = 0.006, _bxLid = 0.008;

/// A wooden cigar box, open: ten cigars side by side, their bands at the
/// front; the lid up and back 105°, the label inside it; the make burnt
/// into its top.
void _cigarBox(ShapeKit k) {
  const w = _bxW, d = _bxD, h = _bxH, t = _bxWall;
  const iw = w - t, id = d - t;
  const rep = 0.064;
  final ps = <_Pc>[];
  _Pc wood(Vector3 o, Vector3 u, Vector3 v, Vector3 out) =>
      _Pc(_tiled(o, u, v, rep, out), _cedar, 'tb_wood');
  // Outsides.
  ps.add(wood(_v(-w, 0, d), _v(2 * w, 0, 0), _v(0, h, 0), _v(0, 0, 1)));
  ps.add(wood(_v(w, 0, -d), _v(-2 * w, 0, 0), _v(0, h, 0), _v(0, 0, -1)));
  ps.add(wood(_v(-w, 0, -d), _v(0, 0, 2 * d), _v(0, h, 0), _v(-1, 0, 0)));
  ps.add(wood(_v(w, 0, d), _v(0, 0, -2 * d), _v(0, h, 0), _v(1, 0, 0)));
  // The rim, round the top of the walls.
  ps.add(wood(_v(-w, h, d), _v(2 * w, 0, 0), _v(0, 0, -t), _v(0, 1, 0)));
  ps.add(wood(_v(w, h, -d), _v(-2 * w, 0, 0), _v(0, 0, t), _v(0, 1, 0)));
  ps.add(wood(_v(-w, h, -id), _v(t, 0, 0), _v(0, 0, 2 * id), _v(0, 1, 0)));
  ps.add(wood(_v(iw, h, -id), _v(t, 0, 0), _v(0, 0, 2 * id), _v(0, 1, 0)));
  // Insides and the floor.
  const ih = h - _bxFloor;
  ps.add(
    wood(_v(iw, _bxFloor, id), _v(-2 * iw, 0, 0), _v(0, ih, 0), _v(0, 0, -1)),
  );
  ps.add(
    wood(_v(-iw, _bxFloor, -id), _v(2 * iw, 0, 0), _v(0, ih, 0), _v(0, 0, 1)),
  );
  ps.add(
    wood(_v(-iw, _bxFloor, id), _v(0, 0, -2 * id), _v(0, ih, 0), _v(1, 0, 0)),
  );
  ps.add(
    wood(_v(iw, _bxFloor, -id), _v(0, 0, 2 * id), _v(0, ih, 0), _v(-1, 0, 0)),
  );
  ps.add(
    wood(
      _v(-iw, _bxFloor, id),
      _v(2 * iw, 0, 0),
      _v(0, 0, -2 * id),
      _v(0, 1, 0),
    ),
  );
  // Ten cigars along z, heads (and bands) at the front, each a hair from
  // the next.
  for (var i = 0; i < 10; i++) {
    final x = -0.0792 + i * 0.0176;
    ps.addAll(
      _moved(
        _cigar(0.14, 'new'),
        Matrix4.translation(_v(x, _bxFloor, -0.07)) *
            Matrix4.rotationY(-math.pi / 2),
      ),
    );
  }
  // The lid, shut: its top (the burnt stamp), its edges, its inside
  // (wood round the label).
  final lid = <_Pc>[];
  const lt = h + _bxLid;
  {
    final g = AgGeo();
    g.quad(
      _v(-w, lt, d),
      _v(w, lt, d),
      _v(w, lt, -d),
      _v(-w, lt, -d),
      (0, 1),
      (1, 1),
      (1, 0),
      (0, 0),
      _v(0, 1, 0),
    );
    lid.add(_Pc(g, _cedar, 'tb_lidA', alt: 'tb_lidB'));
  }
  lid.add(wood(_v(-w, h, d), _v(2 * w, 0, 0), _v(0, _bxLid, 0), _v(0, 0, 1)));
  lid.add(wood(_v(w, h, -d), _v(-2 * w, 0, 0), _v(0, _bxLid, 0), _v(0, 0, -1)));
  lid.add(wood(_v(-w, h, -d), _v(0, 0, 2 * d), _v(0, _bxLid, 0), _v(-1, 0, 0)));
  lid.add(wood(_v(w, h, d), _v(0, 0, -2 * d), _v(0, _bxLid, 0), _v(1, 0, 0)));
  const lx = 0.075, lz = 0.055;
  for (final (o, u, v) in [
    (_v(-w, h, -d), _v(2 * w, 0, 0), _v(0, 0, d - lz)),
    (_v(-w, h, lz), _v(2 * w, 0, 0), _v(0, 0, d - lz)),
    (_v(-w, h, -lz), _v(w - lx, 0, 0), _v(0, 0, 2 * lz)),
    (_v(lx, h, -lz), _v(w - lx, 0, 0), _v(0, 0, 2 * lz)),
  ]) {
    lid.add(wood(o, u, v, _v(0, -1, 0)));
  }
  {
    final g = AgGeo();
    // (Seen from below, shut; open it reads the right way up.)
    g.quad(
      _v(-lx, h, -lz),
      _v(lx, h, -lz),
      _v(lx, h, lz),
      _v(-lx, h, lz),
      (0, 1),
      (1, 1),
      (1, 0),
      (0, 0),
      _v(0, -1, 0),
    );
    lid.add(_Pc(g, _pic, 'tb_labelA', alt: 'tb_labelB'));
  }
  final hinge =
      Matrix4.translation(_v(0, h, -d)) *
      Matrix4.rotationX(-105 * math.pi / 180) *
      Matrix4.translation(_v(0, -h, d));
  ps.addAll(_moved(lid, hinge));
  _add(k, ps, _at(0, 0, 0.02, 0.2));
}

// ------------------------------------------------------------- gift box

/// A slide-out gift box (80 × 152 × 26 mm): a printed sleeve open at
/// both ends, the drawer pulled 40 mm out of it to the right, four
/// cigars in it along its length.
void _giftBox(ShapeKit k) {
  const sx = 0.04, sz = 0.076, sh = 0.026, st = 0.0015;
  const isx = sx, isz = sz - st, ish = sh - st;
  const out = 0.04;
  // The drawer: 76 × 148 × 22 mm, 1 mm walls, on the sleeve's bottom.
  const dx0 = -0.038 + out, dx1 = 0.038 + out, dz = 0.074, dt = 0.001;
  const dy0 = st, dy1 = st + 0.022;
  final ps = <_Pc>[];
  final top = _uvBox((0, 0, giftTopW, giftNetH), giftNetW, giftNetH);
  final side = _uvBox((giftTopW, 0, giftSideH, giftNetH), giftNetW, giftNetH);
  _Pc sleeve(
    List<Vector3> pts,
    Vector3 o,
    Vector3 u,
    double ul,
    Vector3 v,
    double vl,
    (double, double, double, double) box,
    Vector3 n,
  ) => _Pc(
    _flat(pts, o, u, ul, v, vl, box, n),
    _pic,
    'tb_giftA',
    alt: 'tb_giftB',
  );
  // Its top: x across the picture, the cigars' way (z) up it.
  ps.add(
    sleeve(
      [_v(-sx, sh, sz), _v(sx, sh, sz), _v(sx, sh, -sz), _v(-sx, sh, -sz)],
      _v(-sx, sh, sz),
      _v(1, 0, 0),
      2 * sx,
      _v(0, 0, -1),
      2 * sz,
      top,
      _v(0, 1, 0),
    ),
  );
  // Its long sides: the strip's width up the side, its length along x.
  for (final s in [1.0, -1.0]) {
    final pts = [
      _v(-s * sx, 0, s * sz),
      _v(s * sx, 0, s * sz),
      _v(s * sx, sh, s * sz),
      _v(-s * sx, sh, s * sz),
    ];
    ps.add(
      sleeve(
        pts,
        _v(-s * sx, 0, s * sz),
        _v(0, 1, 0),
        sh,
        _v(s, 0, 0),
        2 * sx,
        side,
        _v(0, 0, s),
      ),
    );
  }
  // Its card inside (seen through its open ends) and its cut ends.
  final board = photoTexId('board');
  _Pc card(Vector3 o, Vector3 u, Vector3 v, Vector3 n, [int c = _drawer]) =>
      _Pc(_tiled(o, u, v, 0.05, n), c, board);
  ps.add(
    card(
      _v(-isx, ish, -isz),
      _v(2 * isx, 0, 0),
      _v(0, 0, 2 * isz),
      _v(0, -1, 0),
    ),
  );
  ps.add(
    card(
      _v(-isx, st, isz),
      _v(2 * isx, 0, 0),
      _v(0, ish - st, 0),
      _v(0, 0, -1),
    ),
  );
  ps.add(
    card(
      _v(-isx, st, -isz),
      _v(2 * isx, 0, 0),
      _v(0, ish - st, 0),
      _v(0, 0, 1),
    ),
  );
  ps.add(
    card(
      _v(-isx, st, isz),
      _v(dx0 + sx, 0, 0),
      _v(0, 0, -2 * isz),
      _v(0, 1, 0),
    ),
  );
  for (final s in [-1.0, 1.0]) {
    final x = s * sx;
    for (final (o, u, v) in [
      (_v(x, ish, -sz), _v(0, 0, 2 * sz), _v(0, st, 0)),
      (_v(x, 0, -sz), _v(0, 0, 2 * sz), _v(0, st, 0)),
      (_v(x, st, isz), _v(0, 0, st), _v(0, ish - st, 0)),
      (_v(x, st, -sz), _v(0, 0, st), _v(0, ish - st, 0)),
    ]) {
      ps.add(card(o, u, v, _v(s, 0, 0)));
    }
  }
  // The drawer: its outsides where they show (out of the sleeve, and its
  // inner end through the sleeve's open end), rims, insides, floor.
  ps.add(
    card(_v(sx, dy0, dz), _v(dx1 - sx, 0, 0), _v(0, dy1 - dy0, 0), _v(0, 0, 1)),
  );
  ps.add(
    card(
      _v(dx1, dy0, -dz),
      _v(sx - dx1, 0, 0),
      _v(0, dy1 - dy0, 0),
      _v(0, 0, -1),
    ),
  );
  ps.add(
    card(_v(dx1, dy0, dz), _v(0, 0, -2 * dz), _v(0, dy1 - dy0, 0), _v(1, 0, 0)),
  );
  ps.add(
    card(
      _v(dx0, dy0, -dz),
      _v(0, 0, 2 * dz),
      _v(0, dy1 - dy0, 0),
      _v(-1, 0, 0),
    ),
  );
  for (final (o, u, v) in [
    (_v(dx0, dy1, dz), _v(dx1 - dx0, 0, 0), _v(0, 0, -dt)),
    (_v(dx0, dy1, -dz + dt), _v(dx1 - dx0, 0, 0), _v(0, 0, -dt)),
    (_v(dx0, dy1, dz - dt), _v(dt, 0, 0), _v(0, 0, -2 * dz + 2 * dt)),
    (_v(dx1 - dt, dy1, dz - dt), _v(dt, 0, 0), _v(0, 0, -2 * dz + 2 * dt)),
  ]) {
    ps.add(card(o, u, v, _v(0, 1, 0)));
  }
  const fy = dy0 + dt;
  const ix0 = dx0 + dt, ix1 = dx1 - dt, iz = dz - dt;
  ps.add(
    card(
      _v(ix1, fy, iz),
      _v(ix0 - ix1, 0, 0),
      _v(0, dy1 - fy, 0),
      _v(0, 0, -1),
    ),
  );
  ps.add(
    card(
      _v(ix0, fy, -iz),
      _v(ix1 - ix0, 0, 0),
      _v(0, dy1 - fy, 0),
      _v(0, 0, 1),
    ),
  );
  ps.add(
    card(_v(ix0, fy, iz), _v(0, 0, -2 * iz), _v(0, dy1 - fy, 0), _v(1, 0, 0)),
  );
  ps.add(
    card(_v(ix1, fy, -iz), _v(0, 0, 2 * iz), _v(0, dy1 - fy, 0), _v(-1, 0, 0)),
  );
  ps.add(
    card(_v(ix0, fy, iz), _v(ix1 - ix0, 0, 0), _v(0, 0, -2 * iz), _v(0, 1, 0)),
  );
  // Four cigars, heads at the front, a hair apart.
  for (var i = 0; i < 4; i++) {
    final x = out - 0.0264 + i * 0.0176;
    ps.addAll(
      _moved(
        _cigar(0.14, 'new'),
        Matrix4.translation(_v(x, fy, -0.07)) * Matrix4.rotationY(-math.pi / 2),
      ),
    );
  }
  _add(k, ps, _at(-0.02, 0, 0, -0.35));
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
  tags: RoomTags(swap: swap),
);

/// The tobacco: cigarettes, cigars, then their packs and boxes.
final tobaccoObjects = <RoomObjectType>[
  _type('tbCig', 'Cigarette', _cigNew, 'white tip'),
  _type('tbCigLit', 'Burning cigarette', _cigLit, 'white tip'),
  _type('tbCigButt', 'Cigarette butt', _cigButt, 'white tip'),
  _type('tbCigar', 'Cigar', _cigarNew, 'CAYO band'),
  _type('tbCigarLit', 'Burning cigar', _cigarLit, 'CAYO band'),
  _type('tbCigarHalf', 'Half-smoked cigar', _cigarHalf, 'CAYO band'),
  _type('tbSoftPack', 'Soft pack', _softPack, 'VIREO pack'),
  _type('tbFlipTop', 'Open flip-top pack', _flipTop, 'VIREO pack'),
  _type('tbCarton', 'Carton of cigarettes', _carton, 'VIREO carton'),
  _type('tbCase', 'Cigarette case', _case, 'crest case'),
  _type('tbTube', 'Cigar tube', _tube, 'CAYO tube'),
  _type('tbCigarBox', 'Cigar box', _cigarBox, 'CAYO box'),
  _type('tbGiftBox', 'Cigar gift box', _giftBox, 'CAYO box'),
];

const _cigIds = {'tbCig', 'tbCigLit', 'tbCigButt'};
const _cigarIds = {'tbCigar', 'tbCigarLit', 'tbCigarHalf'};
const _packIds = {'tbSoftPack', 'tbFlipTop'};

/// The tobacco's colour slots: cigarettes' paper (`body`) and tips
/// (`trim`, the tip pictures); cigars' wrappers (`body`) and bands
/// (`trim`); packs, cartons, tubes and gift boxes their print (`body`),
/// a tube's cap (`metal`), a drawer (`trim`); a cigar box's wood
/// (`body`) and its label and bands (`trim`); a case's metal.
final tobaccoSlots = <String, List<ColourSlot>>{
  for (final t in tobaccoObjects)
    t.id: switch (t.id) {
      final id when _cigIds.contains(id) => const [
        ColourSlot('body', [_paper]),
        ColourSlot('trim', [_pic], textures: {'tb_tipA', 'tb_tipB'}),
      ],
      final id when _cigarIds.contains(id) => const [
        ColourSlot('body', [_wrapper]),
        ColourSlot('trim', [_pic], textures: {'tb_bandA', 'tb_bandB'}),
      ],
      final id when _packIds.contains(id) => const [
        ColourSlot('body', [_pic], textures: {'tb_packA', 'tb_packB'}),
      ],
      'tbCarton' => const [
        ColourSlot('body', [_pic], textures: {'tb_cartonA', 'tb_cartonB'}),
      ],
      'tbCase' => const [
        ColourSlot('metal', [_silver]),
      ],
      'tbTube' => const [
        ColourSlot('body', [_pic], textures: {'tb_tubeA', 'tb_tubeB'}),
        ColourSlot('metal', [_gold]),
      ],
      'tbCigarBox' => const [
        ColourSlot('body', [_cedar]),
        ColourSlot(
          'trim',
          [_pic],
          textures: {'tb_labelA', 'tb_labelB', 'tb_bandA', 'tb_bandB'},
        ),
      ],
      _ => const [
        ColourSlot(
          'body',
          [_pic],
          textures: {'tb_giftA', 'tb_giftB', 'tb_bandA', 'tb_bandB'},
        ),
        ColourSlot('trim', [_drawer]),
      ],
    },
};

/// Cigarettes: paper and tip.
const _cigWays = [
  RoomColourway(
    'blackGold',
    'Black paper, gold tip',
    colours: {'body': 0xFF2A2830, 'trim': 0xFFE2B444},
  ),
  RoomColourway(
    'pinkMint',
    'Pink paper, mint tip',
    colours: {'body': 0xFFF4A0C4, 'trim': 0xFF7AD8B0},
  ),
  RoomColourway(
    'skyWhite',
    'Sky blue paper, white tip',
    colours: {'body': 0xFF8CC8F0, 'trim': 0xFFF4F2EC},
  ),
  RoomColourway(
    'lilacCork',
    'Lilac paper, cork tip',
    colours: {'body': 0xFFB8A0E8, 'trim': 0xFFD8A060},
  ),
];

/// Cigars: wrapper and band.
const _cigarWays = [
  RoomColourway(
    'maduro',
    'Maduro, gold band',
    colours: {'body': 0xFF4E3020, 'trim': 0xFFE2B444},
  ),
  RoomColourway(
    'candela',
    'Candela green, blue band',
    colours: {'body': 0xFF7A9A40, 'trim': 0xFF2C6CD8},
  ),
  RoomColourway(
    'claro',
    'Claro, purple band',
    colours: {'body': 0xFFC8955C, 'trim': 0xFF8A2CB8},
  ),
  RoomColourway(
    'rosado',
    'Rosado, green band',
    colours: {'body': 0xFFA0503A, 'trim': 0xFF1E8A52},
  ),
];

/// Packs and cartons: the print's main colour (one muted).
const _packWays = [
  RoomColourway('teal', 'Teal', colours: {'body': 0xFF14A098}),
  RoomColourway('violet', 'Violet', colours: {'body': 0xFF7A34C8}),
  RoomColourway('tangerine', 'Tangerine', colours: {'body': 0xFFF07820}),
  RoomColourway('slate', 'Slate', colours: {'body': 0xFF5E6672}, muted: true),
];

const _caseWays = [
  RoomColourway('gold', 'Gold', colours: {'metal': _gold}),
  RoomColourway('roseGold', 'Rose gold', colours: {'metal': 0xFFE8A08C}),
  RoomColourway('redEnamel', 'Red enamel', colours: {'metal': 0xFFD0303C}),
  RoomColourway(
    'gunmetal',
    'Gunmetal',
    colours: {'metal': 0xFF5F5A59},
    muted: true,
  ),
];

const _tubeWays = [
  RoomColourway(
    'blackSilver',
    'Black, silver cap',
    colours: {'body': 0xFF26242C, 'metal': _silver},
  ),
  RoomColourway(
    'cobaltSilver',
    'Cobalt, silver cap',
    colours: {'body': 0xFF2050C8, 'metal': _silver},
  ),
  RoomColourway(
    'tangerineGold',
    'Tangerine, gold cap',
    colours: {'body': 0xFFF07A20, 'metal': _gold},
  ),
  RoomColourway(
    'brushed',
    'Brushed, gunmetal cap',
    colours: {'body': 0xFF9AA0A8, 'metal': 0xFF5F5A59},
    muted: true,
  ),
];

const _boxWays = [
  RoomColourway(
    'ebony',
    'Ebony, gold label',
    colours: {'body': 0xFF3A2620, 'trim': 0xFFE2B444},
  ),
  RoomColourway(
    'tealLacquer',
    'Teal lacquer, orange label',
    colours: {'body': 0xFF1A8A8A, 'trim': 0xFFF07820},
  ),
  RoomColourway(
    'oxblood',
    'Oxblood, green label',
    colours: {'body': 0xFF7A1A24, 'trim': 0xFF1E8A52},
  ),
  RoomColourway(
    'paleAsh',
    'Pale ash, blue label',
    colours: {'body': 0xFFD8C4A0, 'trim': 0xFF2654C4},
    muted: true,
  ),
];

const _giftWays = [
  RoomColourway(
    'midnight',
    'Midnight, gold drawer',
    colours: {'body': 0xFF1E2A5A, 'trim': 0xFFE2B444},
  ),
  RoomColourway(
    'emerald',
    'Emerald, black drawer',
    colours: {'body': 0xFF14905A, 'trim': 0xFF2A2630},
  ),
  RoomColourway(
    'fuchsia',
    'Fuchsia, white drawer',
    colours: {'body': 0xFFD02A8A, 'trim': 0xFFF4F0E6},
  ),
  RoomColourway(
    'kraft',
    'Kraft, brown drawer',
    colours: {'body': 0xFFB89468, 'trim': 0xFF6A4A32},
    muted: true,
  ),
];

/// The tobacco's colourways (after its own look).
final tobaccoColourways = <String, List<RoomColourway>>{
  for (final t in tobaccoObjects)
    t.id: switch (t.id) {
      final id when _cigIds.contains(id) => _cigWays,
      final id when _cigarIds.contains(id) => _cigarWays,
      final id when _packIds.contains(id) || id == 'tbCarton' => _packWays,
      'tbCase' => _caseWays,
      'tbTube' => _tubeWays,
      'tbCigarBox' => _boxWays,
      _ => _giftWays,
    },
};
