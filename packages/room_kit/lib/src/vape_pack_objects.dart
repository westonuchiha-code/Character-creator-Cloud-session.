/// Vape packaging and a cartridge stand as plain models
/// ([vapePackObjects]), from the owner's vape photos: a slim card box with
/// a die-cut window (a Weapon Creator cartridge stands inside, seen
/// through clear film), a stand-up foil pouch with a zip and a hang hole,
/// a tube with a knurled cap (a cartridge inside, seen in its clear
/// colourways), a tall card box with a hang tab, and a stepped stand
/// holding a row of the Weapon Creator's cartridges.
///
/// Their options: the picture (the swap and the more looks: our own
/// made-up brands and words, vape_pack_art.dart) and their colourways
/// (the boxes' card, the pouch's foil, the tube's plastic and cap, the
/// stand's plastic with its word). The cartridges are the Weapon
/// Creator's own (vape_wands.dart: built-in wands, read only).
///
/// True sizes (mm): the window box 50 × 26 × 110; the pouch 108 across
/// its seals, 154 tall; the tube 22 across, its cap 25.6, 112 tall; the
/// tall box 45 × 28 × 130, its tab to 152; the stand 200 × 68, its rows
/// 22 and 38 tall. Each stands on y = 0 with its hidden bottom left out;
/// nothing cuts into anything (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP;
import 'catalogue.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId, propTexels, roomPhotos;
import 'vape_pack_art.dart';
import 'vape_wands.dart';

/// Pictures are white parts: the picture carries the colour.
const _pic = 0xFFFFFFFF;

/// The slot colours (each a slot's key): the boxes' card outside and
/// their inside, the window film, the pouch's foil, the tube's plastic
/// and its cap, the stand's plastic.
const _card = vapeCardColour, _liner = 0xFFE8E4DC, _film = 0xFFE4EEF4;
const _foil = 0xFFC8CCD4, _tubeC = 0xFFE86A1C, _capC = 0xFF1E1E22;
const _standC = 0xFFE8E6E0;

/// Kraft card: a colourway that turns a whole box, its print too, to it
/// (vape_pack_art.dart keeps each picture's kraft print).
const _kraft = vapeKraft;

/// A hole's floor (no slot: it stays dark).
const _holeC = 0xFF34343A;

/// How far a cartridge stands off its floor.
const _cartLift = 0.001;

/// Clear parts of a cartridge (its glass).
const _glassC = 0xFFE8EEF2;

typedef _Uv = AgP Function(Vector3 v);

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

AgP _none(Vector3 v) => (0, 0);

void _q(
  AgGeo g,
  Vector3 a,
  Vector3 b,
  Vector3 c,
  Vector3 d,
  _Uv uv,
  Vector3 out,
) => g.quad(a, b, c, d, uv(a), uv(b), uv(c), uv(d), out);

void _t(AgGeo g, Vector3 a, Vector3 b, Vector3 c, _Uv uv, Vector3 out) =>
    g.tri(a, b, c, uv(a), uv(b), uv(c), out);

/// A piece: its triangles and either its pictures (one a look) or its
/// plain colour, made of photo tile [photo].
class _Pc {
  _Pc(
    this.g, {
    this.texes,
    this.colour = _pic,
    this.photo,
    this.group = 'body',
    this.inside = false,
  });
  final AgGeo g;
  final List<String>? texes;
  final int colour;
  final String? photo;
  final String group;
  final bool inside;
}

void _add(ShapeKit k, List<_Pc> ps) {
  for (final p in ps) {
    if (p.g.tris.isEmpty) continue;
    final m = p.g.build(Matrix4.identity());
    final t = p.texes;
    if (t != null) {
      k.mesh(
        m,
        _pic,
        tex: t[0],
        alt: t[1],
        looks: t.sublist(2),
        map: const TexMap.mesh(),
        inside: p.inside,
      );
      continue;
    }
    final ph = p.photo == null ? null : roomPhotos[p.photo];
    final r = ph == null ? 1.0 : ph.size / propTexels;
    k.mesh(
      m,
      p.colour,
      group: p.group,
      tex: ph == null ? null : photoTexId(p.photo!),
      map: ph == null ? null : TexMap(r, r),
      inside: p.inside,
    );
  }
}

/// A Weapon Creator cartridge (with its mouthpiece; the whole wand if
/// [whole]) of wand ([type], [colourway]) standing at [at].
void _cart(
  ShapeKit k,
  String type,
  String colourway,
  Vector3 at, {
  bool inside = false,
  bool whole = false,
}) {
  // (Lifted off what it stands on: its bottom never lies on a floor.)
  final lifted = at + _v(0, _cartLift, 0);
  final (solid, clear, _) = vapeMeshes(
    vapeWand(type, colourway),
    slots: whole ? null : cartSlots,
  );
  k.mesh(
    solid,
    _pic,
    at: lifted,
    tex: vapeWandTex(type, colourway),
    map: const TexMap.mesh(),
    inside: inside,
  );
  if (clear != null) {
    k.mesh(clear, _glassC, group: 'clear', at: lifted, inside: inside);
  }
}

/// A cartridge's (half width, height).
(double, double) _cartSize(String type, String colourway) =>
    vapeMeshes(vapeWand(type, colourway), slots: cartSlots).$3;

// -------------------------------------------------------------- faces

/// The part of a flat face between [s0]..[s1] across and [t0]..[t1]
/// down: the face's top left corner [o], [du] across it, [dv] down it;
/// cut [ns] × [nt] (long faces next to small pieces sort badly); its
/// picture lies once over the whole face (u = s, v = t).
void _face(
  AgGeo g,
  Vector3 o,
  Vector3 du,
  Vector3 dv,
  Vector3 out, {
  double s0 = 0,
  double s1 = 1,
  double t0 = 0,
  double t1 = 1,
  int ns = 1,
  int nt = 1,
}) {
  for (var j = 0; j < nt; j++) {
    for (var i = 0; i < ns; i++) {
      final sa = s0 + (s1 - s0) * i / ns, sb = s0 + (s1 - s0) * (i + 1) / ns;
      final ta = t0 + (t1 - t0) * j / nt, tb = t0 + (t1 - t0) * (j + 1) / nt;
      Vector3 at(double s, double t) => o + du * s + dv * t;
      g.quad(
        at(sa, ta),
        at(sb, ta),
        at(sb, tb),
        at(sa, tb),
        (sa, ta),
        (sb, ta),
        (sb, tb),
        (sa, tb),
        out,
      );
    }
  }
}

/// A flat rectangle [hx] × [hy] (half) round a hole (an ellipse [rx] ×
/// [ry], [n] sides), in a plane: [at] places local (a, b); faces [out].
/// The hole's wall goes [depth] back from [out] (none: 0) to a floor in
/// [floor] (null: open).
void _ring(
  AgGeo g,
  Vector3 Function(double a, double b) at,
  double hx,
  double hy,
  double rx,
  double ry,
  Vector3 out, {
  int n = 16,
  double depth = 0,
  AgGeo? floor,
}) {
  final corners = [
    for (final (a, b) in [(1, 1), (-1, 1), (-1, -1), (1, -1)])
      (math.atan2(b * hy, a * hx) % (2 * math.pi), a * hx, b * hy),
  ];
  (double, double) rim(double th) {
    final c = math.cos(th), s = math.sin(th);
    final r = 1 / math.sqrt((c / rx) * (c / rx) + (s / ry) * (s / ry));
    return (c * r, s * r);
  }

  (double, double) edge(double th) {
    final c = math.cos(th), s = math.sin(th);
    final r = math.min(
      c.abs() < 1e-9 ? 1e9 : hx / c.abs(),
      s.abs() < 1e-9 ? 1e9 : hy / s.abs(),
    );
    return (c * r, s * r);
  }

  for (var i = 0; i < n; i++) {
    final t0 = 2 * math.pi * i / n, t1 = 2 * math.pi * (i + 1) / n;
    final (ia, ib) = rim(t0);
    final (ja, jb) = rim(t1);
    final (oa, ob) = edge(t0);
    final (pa, pb) = edge(t1);
    g.quad(
      at(ia, ib),
      at(ja, jb),
      at(pa, pb),
      at(oa, ob),
      (0, 0),
      (0, 0),
      (0, 0),
      (0, 0),
      out,
    );
    for (final (ct, ca, cb) in corners) {
      if (ct > t0 + 1e-9 && ct < t1 - 1e-9) {
        g.tri(at(oa, ob), at(pa, pb), at(ca, cb), (0, 0), (0, 0), (0, 0), out);
      }
    }
    if (depth > 0) {
      final back = out * -depth;
      final mid = (at(ia, ib) + at(ja, jb)) * 0.5 - at(0, 0);
      g.quad(
        at(ia, ib),
        at(ja, jb),
        at(ja, jb) + back,
        at(ia, ib) + back,
        (0, 0),
        (0, 0),
        (0, 0),
        (0, 0),
        -mid,
      );
      floor?.tri(
        at(0, 0) + back,
        at(ia, ib) + back,
        at(ja, jb) + back,
        (0, 0),
        (0, 0),
        (0, 0),
        out,
      );
    }
  }
}

// ---------------------------------------------------------- window box

/// A box's two sides ([x] out, [z] deep, [h] tall), each read from
/// outside (its picture the right way round).
void _sides(AgGeo g, double x, double z, double h) {
  for (final s in [-1.0, 1.0]) {
    _face(
      g,
      _v(s * x, h, s * z),
      _v(0, 0, -2 * s * z),
      _v(0, -h, 0),
      _v(s, 0, 0),
      nt: 3,
    );
  }
}

const _wbW = 0.05, _wbH = 0.11, _wbD = 0.026;

/// The window in the front picture (vape_pack_art's 60 × 132 layout).
const _ws0 = 31 / 60, _ws1 = 53 / 60, _wt0 = 31 / 132, _wt1 = 118 / 132;

void _windowBox(ShapeKit k) {
  const x = _wbW / 2, z = _wbD / 2, h = _wbH, card = 0.001;
  final front = AgGeo(), back = AgGeo(), sides = AgGeo(), inner = AgGeo();
  final film = AgGeo(), lid = AgGeo();
  final o = _v(-x, h, z), du = _v(_wbW, 0, 0), dv = _v(0, -h, 0);
  final out = _v(0, 0, 1);
  _face(front, o, du, dv, out, s1: _ws0, nt: 4);
  _face(front, o, du, dv, out, s0: _ws1, nt: 4);
  _face(front, o, du, dv, out, s0: _ws0, s1: _ws1, t1: _wt0);
  _face(front, o, du, dv, out, s0: _ws0, s1: _ws1, t0: _wt1);
  // The window's cut edges (the card's thickness) and its film.
  final wx0 = -x + _ws0 * _wbW, wx1 = -x + _ws1 * _wbW;
  final wy0 = h - _wt1 * h, wy1 = h - _wt0 * h;
  for (final (a, b, n) in [
    (_v(wx0, wy0, z), _v(wx0, wy1, z), _v(1, 0, 0)),
    (_v(wx1, wy1, z), _v(wx1, wy0, z), _v(-1, 0, 0)),
    (_v(wx0, wy1, z), _v(wx1, wy1, z), _v(0, -1, 0)),
    (_v(wx1, wy0, z), _v(wx0, wy0, z), _v(0, 1, 0)),
  ]) {
    final c = _v(0, 0, -card);
    _q(inner, a, b, b + c, a + c, _none, n);
  }
  final fz = z - card / 2;
  _q(
    film,
    _v(wx0, wy0, fz),
    _v(wx1, wy0, fz),
    _v(wx1, wy1, fz),
    _v(wx0, wy1, fz),
    _none,
    out,
  );
  _face(back, _v(x, h, -z), _v(-_wbW, 0, 0), dv, _v(0, 0, -1), nt: 4);
  _sides(sides, x, z, h);
  _face(lid, _v(-x, h, -z), du, _v(0, 0, _wbD), _v(0, 1, 0), nt: 2);
  // The inside (seen through the window): a card tray.
  const ix = x - card, iz = z - card;
  _face(
    inner,
    _v(-ix, h - card, -iz),
    _v(2 * ix, 0, 0),
    _v(0, card - h + card, 0),
    _v(0, 0, 1),
    nt: 3,
  );
  for (final s in [-1.0, 1.0]) {
    _face(
      inner,
      _v(s * ix, h - card, -iz),
      _v(0, 0, 2 * iz),
      _v(0, card - h + card, 0),
      _v(-s, 0, 0),
      nt: 3,
    );
  }
  _face(
    inner,
    _v(-ix, card, -iz),
    _v(2 * ix, 0, 0),
    _v(0, 0, 2 * iz),
    _v(0, 1, 0),
  );
  _face(
    inner,
    _v(-ix, h - card, -iz),
    _v(2 * ix, 0, 0),
    _v(0, 0, 2 * iz),
    _v(0, -1, 0),
  );
  _add(k, [
    _Pc(front, texes: vapeWindowFront),
    _Pc(back, texes: vapeWindowBack),
    _Pc(sides, texes: vapeWindowSide),
    _Pc(lid, colour: _card, photo: 'board'),
    _Pc(inner, colour: _liner, photo: 'board'),
    _Pc(film, colour: _film, group: 'clear'),
  ]);
  _cart(k, 'steelPen', 'gold', _v((wx0 + wx1) / 2, card, 0));
}

// --------------------------------------------------------------- pouch

const _pW = 0.1, _pFin = 0.004, _pHb = 0.13, _pStrip = 0.024, _pBelly = 0.016;

void _pouch(ShapeKit k) {
  const nx = 12, ny = 10, hw = _pW / 2, xs = hw + _pFin, t = 0.0003;
  double depth(double y) => _pBelly * math.pow(1 - y / _pHb, 0.55);
  Vector3 at(int i, int j, double side) {
    final x = -hw + _pW * i / nx, y = _pHb * j / ny;
    final f = 1 - (2 * x / _pW) * (2 * x / _pW);
    return _v(x, y, side * depth(y) * math.sqrt(math.max(0, f)));
  }

  final front = AgGeo(), back = AgGeo(), foil = AgGeo();
  for (final (g, side) in [(front, 1.0), (back, -1.0)]) {
    for (var j = 0; j < ny; j++) {
      for (var i = 0; i < nx; i++) {
        AgP uv(int a, int b) => (side > 0 ? a / nx : 1 - a / nx, 1 - b / ny);
        g.quad(
          at(i, j, side),
          at(i + 1, j, side),
          at(i + 1, j + 1, side),
          at(i, j + 1, side),
          uv(i, j),
          uv(i + 1, j),
          uv(i + 1, j + 1),
          uv(i, j + 1),
          _v(0, 0, side),
        );
      }
    }
  }
  // The side seals.
  for (final s in [-1.0, 1.0]) {
    for (final side in [-1.0, 1.0]) {
      _q(
        foil,
        _v(s * hw, 0, side * t),
        _v(s * xs, 0, side * t),
        _v(s * xs, _pHb, side * t),
        _v(s * hw, _pHb, side * t),
        _none,
        _v(0, 0, side),
      );
    }
    _q(
      foil,
      _v(s * xs, 0, t),
      _v(s * xs, 0, -t),
      _v(s * xs, _pHb, -t),
      _v(s * xs, _pHb, t),
      _none,
      _v(s, 0, 0),
    );
  }
  // The sealed top: a band, the zip (raised), the band with the hang
  // hole, its edges.
  const z0 = _pHb + 0.004, z1 = _pHb + 0.0065, top = _pHb + _pStrip;
  const zt = 0.001, hole = 0.014;
  const hy = (top - z1) / 2, cy = z1 + hy;
  for (final side in [-1.0, 1.0]) {
    final o = _v(0, 0, side);
    _q(
      foil,
      _v(-xs, _pHb, side * t),
      _v(xs, _pHb, side * t),
      _v(xs, z0, side * t),
      _v(-xs, z0, side * t),
      _none,
      o,
    );
    _face(
      foil,
      _v(-xs, z1, side * zt),
      _v(2 * xs, 0, 0),
      _v(0, z0 - z1, 0),
      o,
      ns: 4,
    );
    _q(
      foil,
      _v(-xs, z0, side * t),
      _v(xs, z0, side * t),
      _v(xs, z0, side * zt),
      _v(-xs, z0, side * zt),
      _none,
      _v(0, -1, 0),
    );
    _q(
      foil,
      _v(-xs, z1, side * t),
      _v(xs, z1, side * t),
      _v(xs, z1, side * zt),
      _v(-xs, z1, side * zt),
      _none,
      _v(0, 1, 0),
    );
    for (final (a, b) in [(-xs, -hole), (hole, xs)]) {
      _q(
        foil,
        _v(a, z1, side * t),
        _v(b, z1, side * t),
        _v(b, top, side * t),
        _v(a, top, side * t),
        _none,
        o,
      );
    }
    _ring(
      foil,
      (a, b) => _v(a, cy + b, side * t),
      hole,
      hy,
      0.011,
      0.0035,
      o,
      depth: side > 0 ? 2 * t : 0,
    );
  }
  _q(
    foil,
    _v(-xs, top, t),
    _v(xs, top, t),
    _v(xs, top, -t),
    _v(-xs, top, -t),
    _none,
    _v(0, 1, 0),
  );
  for (final s in [-1.0, 1.0]) {
    for (final (y0, y1, d) in [(_pHb, z0, t), (z0, z1, zt), (z1, top, t)]) {
      _q(
        foil,
        _v(s * xs, y0, d),
        _v(s * xs, y0, -d),
        _v(s * xs, y1, -d),
        _v(s * xs, y1, d),
        _none,
        _v(s, 0, 0),
      );
    }
  }
  _add(k, [
    _Pc(front, texes: vapePouchFront),
    _Pc(back, texes: vapePouchBack),
    _Pc(foil, colour: _foil, photo: 'silver_chrome'),
  ]);
}

// ---------------------------------------------------------------- tube

const _tR = 0.011, _tBody = 0.088, _tCapR = 0.0128, _tTop = 0.112;
const _tL0 = 0.016, _tL1 = 0.070, _tSeg = 16;

Vector3 _round(double r, double y, double u) {
  final th = 2 * math.pi * u;
  return _v(-r * math.sin(th), y, -r * math.cos(th));
}

void _tube(ShapeKit k) {
  final plain = AgGeo(), label = AgGeo(), cap = AgGeo();
  final inner = AgGeo(), capIn = AgGeo(), floor = AgGeo();
  for (var i = 0; i < _tSeg; i++) {
    final u0 = i / _tSeg, u1 = (i + 1) / _tSeg;
    final out = _round(1, 0, (u0 + u1) / 2);
    for (final (y0, y1, g) in [
      (0.0, _tL0, plain),
      (_tL0, _tL1, label),
      (_tL1, _tBody, plain),
    ]) {
      final m = g == label ? 2 : 1;
      for (var s = 0; s < m; s++) {
        final ya = y0 + (y1 - y0) * s / m, yb = y0 + (y1 - y0) * (s + 1) / m;
        AgP uv(Vector3 v) => (
          ((v - _round(_tR, v.y, u0)).length < 1e-9 ? u0 : u1),
          (_tL1 - v.y) / (_tL1 - _tL0),
        );
        _q(
          g,
          _round(_tR, ya, u0),
          _round(_tR, ya, u1),
          _round(_tR, yb, u1),
          _round(_tR, yb, u0),
          uv,
          out,
        );
      }
    }
    // (Seen through clear plastic: the label's back, the floor, the
    // cap's underside.)
    const ri = _tR - 0.0003;
    _q(
      inner,
      _round(ri, _tL0, u0),
      _round(ri, _tL0, u1),
      _round(ri, _tL1, u1),
      _round(ri, _tL1, u0),
      _none,
      -out,
    );
    _t(
      floor,
      _v(0, 0.0008, 0),
      _round(_tR - 0.0006, 0.0008, u0),
      _round(_tR - 0.0006, 0.0008, u1),
      _none,
      _v(0, 1, 0),
    );
    _t(
      capIn,
      _v(0, _tBody, 0),
      _round(_tR, _tBody, u0),
      _round(_tR, _tBody, u1),
      _none,
      _v(0, -1, 0),
    );
  }
  // The cap: knurled, its top flat, its underside round the tube.
  const ks = _tSeg * 2;
  double kr(int i) => i.isEven ? _tCapR : _tCapR - 0.0005;
  for (var i = 0; i < ks; i++) {
    final u0 = i / ks, u1 = (i + 1) / ks;
    final a = _round(kr(i), _tBody, u0), b = _round(kr(i + 1), _tBody, u1);
    final out = _round(1, 0, (u0 + u1) / 2);
    _q(
      cap,
      a,
      b,
      b + _v(0, _tTop - _tBody, 0),
      a + _v(0, _tTop - _tBody, 0),
      _none,
      out,
    );
    _t(
      cap,
      _v(0, _tTop, 0),
      a + _v(0, _tTop - _tBody, 0),
      b + _v(0, _tTop - _tBody, 0),
      _none,
      _v(0, 1, 0),
    );
    _q(
      cap,
      _round(_tR, _tBody, u0),
      _round(_tR, _tBody, u1),
      b,
      a,
      _none,
      _v(0, -1, 0),
    );
  }
  _add(k, [
    _Pc(plain, colour: _tubeC, photo: 'plastic'),
    _Pc(label, texes: vapeTubeLabel),
    _Pc(cap, colour: _capC, photo: 'plastic'),
    _Pc(inner, colour: _liner, inside: true),
    _Pc(floor, colour: _tubeC, inside: true),
    _Pc(capIn, colour: _capC, inside: true),
  ]);
  _cart(k, 'steelPen', 'pearl', _v(0, 0.0008, 0), inside: true);
}

// ------------------------------------------------------------ tall box

const _tbW = 0.045, _tbH = 0.13, _tbD = 0.028;

void _tallBox(ShapeKit k) {
  const x = _tbW / 2, z = _tbD / 2, h = _tbH;
  final front = AgGeo(), back = AgGeo(), card = AgGeo(), sides = AgGeo();
  final dv = _v(0, -h, 0);
  _face(front, _v(-x, h, z), _v(_tbW, 0, 0), dv, _v(0, 0, 1), nt: 4);
  _face(back, _v(x, h, -z), _v(-_tbW, 0, 0), dv, _v(0, 0, -1), nt: 4);
  _sides(sides, x, z, h);
  _face(
    card,
    _v(-x, h, -z),
    _v(_tbW, 0, 0),
    _v(0, 0, _tbD),
    _v(0, 1, 0),
    nt: 2,
  );
  // The hang tab: card standing up off the back edge, a hole in it.
  const tw = 0.016, th = 0.022, t = 0.0006, foot = 0.004;
  const hy = (th - foot) / 2, cy = h + foot + hy;
  for (final (zz, side) in [(-z, -1.0), (-z + t, 1.0)]) {
    final o = _v(0, 0, side);
    _q(
      card,
      _v(-tw, h, zz),
      _v(tw, h, zz),
      _v(tw, h + foot, zz),
      _v(-tw, h + foot, zz),
      _none,
      o,
    );
    _ring(
      card,
      (a, b) => _v(a, cy + b, zz),
      tw,
      hy,
      0.008,
      0.003,
      o,
      depth: side > 0 ? t : 0,
    );
  }
  _q(
    card,
    _v(-tw, h + th, -z),
    _v(tw, h + th, -z),
    _v(tw, h + th, -z + t),
    _v(-tw, h + th, -z + t),
    _none,
    _v(0, 1, 0),
  );
  for (final s in [-1.0, 1.0]) {
    _q(
      card,
      _v(s * tw, h, -z),
      _v(s * tw, h, -z + t),
      _v(s * tw, h + th, -z + t),
      _v(s * tw, h + th, -z),
      _none,
      _v(s, 0, 0),
    );
  }
  _add(k, [
    _Pc(front, texes: vapeTallFront),
    _Pc(back, texes: vapeTallBack),
    _Pc(sides, texes: vapeTallSide),
    _Pc(card, colour: _card, photo: 'board'),
  ]);
}

// --------------------------------------------------------------- stand

const _sW = 0.2, _sD = 0.068, _sY1 = 0.022, _sY2 = 0.038;
const _sPitch = 0.032, _sHole = 0.0128, _sDeep = 0.009;

/// The cartridges in the stand's holes, front row then back (null: an
/// empty hole).
const _standCarts = <(String, String)?>[
  ('steelPen', 'gold'),
  ('steelPen', 'pearl'),
  ('steelPen', 'steel'),
  null,
  ('steelPen', 'gunmetal'),
  ('steelPen', 'pearl'),
  ('steelPen', 'gunmetal'),
  ('steelPen', 'gold'),
  null,
  ('steelPen', 'steel'),
  null,
  ('steelPen', 'gold'),
];

void _stand(ShapeKit k) {
  const x = _sW / 2, z = _sD / 2, hz = _sD / 4;
  final front = AgGeo(), body = AgGeo(), floors = AgGeo();
  _face(
    front,
    _v(-x, _sY1, z),
    _v(_sW, 0, 0),
    _v(0, -_sY1, 0),
    _v(0, 0, 1),
    ns: 6,
  );
  _face(
    body,
    _v(-x, _sY2, 0),
    _v(_sW, 0, 0),
    _v(0, _sY1 - _sY2, 0),
    _v(0, 0, 1),
    ns: 6,
  );
  _face(
    body,
    _v(x, _sY2, -z),
    _v(-_sW, 0, 0),
    _v(0, -_sY2, 0),
    _v(0, 0, -1),
    ns: 6,
  );
  for (final s in [-1.0, 1.0]) {
    _q(
      body,
      _v(s * x, 0, 0),
      _v(s * x, 0, z),
      _v(s * x, _sY1, z),
      _v(s * x, _sY1, 0),
      _none,
      _v(s, 0, 0),
    );
    _q(
      body,
      _v(s * x, 0, -z),
      _v(s * x, 0, 0),
      _v(s * x, _sY2, 0),
      _v(s * x, _sY2, -z),
      _none,
      _v(s, 0, 0),
    );
  }
  const margin = (_sW - 6 * _sPitch) / 2;
  for (final (y, cz) in [(_sY1, hz), (_sY2, -hz)]) {
    // The ends beyond the holes.
    for (final s in [-1.0, 1.0]) {
      _q(
        body,
        _v(s * x, y, cz - hz),
        _v(s * (x - margin), y, cz - hz),
        _v(s * (x - margin), y, cz + hz),
        _v(s * x, y, cz + hz),
        _none,
        _v(0, 1, 0),
      );
    }
    for (var i = 0; i < 6; i++) {
      final cx = -x + margin + _sPitch * (i + 0.5);
      _ring(
        body,
        (a, b) => _v(cx + a, y, cz + b),
        _sPitch / 2,
        hz,
        _sHole,
        _sHole,
        _v(0, 1, 0),
        n: 12,
        depth: _sDeep,
        floor: floors,
      );
    }
  }
  _add(k, [
    _Pc(front, texes: vapeStandFront),
    _Pc(body, colour: _standC, photo: 'plastic'),
    _Pc(floors, colour: _holeC),
  ]);
  for (final (n, c) in _standCarts.indexed) {
    if (c == null) continue;
    final row = n ~/ 6, i = n % 6;
    final cx = -x + margin + _sPitch * (i + 0.5);
    final y = (row == 0 ? _sY1 : _sY2) - _sDeep;
    _cart(k, c.$1, c.$2, _v(cx, y, row == 0 ? hz : -hz));
  }
}

/// The stand's height: its back row's floor and its tallest cartridge.
double get _standTop =>
    _sY2 -
    _sDeep +
    _cartLift +
    [
      for (final c in _standCarts)
        if (c != null) _cartSize(c.$1, c.$2).$2,
    ].reduce(math.max);

// ------------------------------------------------------------ catalogue

RoomObjectType _type(
  String id,
  String label,
  double height,
  void Function(ShapeKit k) f,
  List<String> looks,
) => RoomObjectType(
  id,
  label,
  'Small things',
  1,
  1,
  height,
  f,
  small: true,
  tags: RoomTags(swap: looks[1], looks: looks.sublist(2)),
);

/// The packaging and the stand. (Their heights are known: nothing is
/// built until one is shown.)
final vapePackObjects = <RoomObjectType>[
  _type(
    'vpWindowBox',
    'Vape box with a window',
    _wbH,
    _windowBox,
    vapeWindowNames,
  ),
  _type('vpPouch', 'Vape foil pouch', _pHb + _pStrip, _pouch, vapePouchNames),
  _type('vpTube', 'Vape tube', _tTop, _tube, vapeTubeNames),
  _type('vpTallBox', 'Tall vape box', _tbH + 0.022, _tallBox, vapeTallNames),
  _type('vpStand', 'Cartridge stand', 0.1145, _stand, vapeStandNames),
];

/// The stand's height as built (the test holds the catalogue's to it).
double get vapeStandTop => _standTop;

/// Each one's picture names, in order: its own, the swap, the more
/// looks.
final vapePackLookNames = <String, List<String>>{
  for (final t in vapePackObjects)
    t.id: [
      switch (t.id) {
        'vpWindowBox' => vapeWindowNames.first,
        'vpPouch' => vapePouchNames.first,
        'vpTube' => vapeTubeNames.first,
        'vpTallBox' => vapeTallNames.first,
        _ => vapeStandNames.first,
      },
      t.tags.swap!,
      ...t.tags.looks!,
    ],
};

/// The colour slots: the boxes' card and sides (`body`), their front
/// and back print (`fabric`, the world's fifth role: only the kraft
/// colourway turns it), their
/// inside (`trim`) and window film (`accent`); the pouch's foil (`metal`); the tube's
/// plastic (`accent`: clear in its clear colourways) and cap (`trim`);
/// the stand's plastic and the word on it (`body`).
final vapePackSlots = <String, List<ColourSlot>>{
  'vpWindowBox': [
    ColourSlot('body', const [_card], textures: {...vapeWindowSide}),
    ColourSlot(
      'fabric',
      const [vapePrintAsIs],
      textures: {...vapeWindowFront, ...vapeWindowBack},
    ),
    ColourSlot('trim', [_liner]),
    ColourSlot('accent', [_film]),
  ],
  'vpPouch': const [
    ColourSlot('metal', [_foil]),
  ],
  'vpTube': const [
    ColourSlot('accent', [_tubeC]),
    ColourSlot('trim', [_capC]),
  ],
  'vpTallBox': [
    ColourSlot('body', const [_card], textures: {...vapeTallSide}),
    ColourSlot(
      'fabric',
      const [vapePrintAsIs],
      textures: {...vapeTallFront, ...vapeTallBack},
    ),
  ],
  'vpStand': [
    ColourSlot('body', const [_standC], textures: {...vapeStandFront}),
  ],
};

const _boxWays = [
  RoomColourway(
    'hotPink',
    'Hot pink, lime inside',
    colours: {
      'body': 0xFFF02A8C,
      'fabric': vapePrintAsIs,
      'trim': 0xFFB8F03A,
      'accent': 0xFFF8D8EC,
    },
  ),
  RoomColourway(
    'cobalt',
    'Cobalt, orange inside',
    colours: {
      'body': 0xFF2A4AD8,
      'fabric': vapePrintAsIs,
      'trim': 0xFFFF8A1E,
      'accent': _film,
    },
  ),
  RoomColourway(
    'acid',
    'Acid green, violet inside',
    colours: {
      'body': 0xFF8AE02A,
      'fabric': vapePrintAsIs,
      'trim': 0xFF7A3AE0,
      'accent': 0xFFE0F8C8,
    },
  ),
  RoomColourway(
    'kraft',
    'Kraft, cream inside',
    colours: {
      'body': _kraft,
      'fabric': _kraft,
      'trim': 0xFFF0E6D0,
      'accent': _film,
    },
    materials: {'body': 'paper'},
    muted: true,
  ),
];

const _pouchWays = [
  RoomColourway(
    'gold',
    'Gold foil',
    colours: {'metal': 0xFFE0B848},
    materials: {'metal': 'gold'},
  ),
  RoomColourway(
    'rose',
    'Rose foil',
    colours: {'metal': 0xFFF0A0B8},
    materials: {'metal': 'silver_chrome'},
  ),
  RoomColourway(
    'violet',
    'Violet foil',
    colours: {'metal': 0xFF9A6AF0},
    materials: {'metal': 'silver_chrome'},
  ),
  RoomColourway(
    'matte',
    'Matte black',
    colours: {'metal': 0xFF2A2A30},
    materials: {'metal': 'plastic'},
    muted: true,
  ),
];

const _tubeWays = [
  RoomColourway(
    'clearSmoke',
    'Clear smoke, white cap',
    colours: {'accent': 0xFFB8BCC8, 'trim': 0xFFF2F0EA},
    clear: {'accent'},
  ),
  RoomColourway(
    'clearGrape',
    'Clear grape, lime cap',
    colours: {'accent': 0xFFB878F0, 'trim': 0xFF8AE02A},
    clear: {'accent'},
  ),
  RoomColourway(
    'blackGold',
    'Black, gold cap',
    colours: {'accent': 0xFF1E1E24, 'trim': 0xFFE0B848},
  ),
  RoomColourway(
    'bone',
    'Bone, grey cap',
    colours: {'accent': 0xFFE8E0D0, 'trim': 0xFF8A8C90},
    muted: true,
  ),
];

const _tallWays = [
  RoomColourway(
    'hotPink',
    'Hot pink',
    colours: {'body': 0xFFF02A8C, 'fabric': vapePrintAsIs},
  ),
  RoomColourway(
    'cobalt',
    'Cobalt',
    colours: {'body': 0xFF2A4AD8, 'fabric': vapePrintAsIs},
  ),
  RoomColourway(
    'tangerine',
    'Tangerine',
    colours: {'body': 0xFFFF8A1E, 'fabric': vapePrintAsIs},
  ),
  RoomColourway(
    'kraft',
    'Kraft',
    colours: {'body': _kraft, 'fabric': _kraft},
    materials: {'body': 'paper'},
    muted: true,
  ),
];

const _standWays = [
  RoomColourway('bubblegum', 'Bubblegum', colours: {'body': 0xFFF47AB8}),
  RoomColourway('cobalt', 'Cobalt', colours: {'body': 0xFF3A5AE0}),
  RoomColourway('black', 'Black', colours: {'body': 0xFF26262C}),
  RoomColourway('bone', 'Bone', colours: {'body': 0xFFD8D0BC}, muted: true),
];

/// The colourways (after their own look).
final vapePackColourways = <String, List<RoomColourway>>{
  'vpWindowBox': _boxWays,
  'vpPouch': _pouchWays,
  'vpTube': _tubeWays,
  'vpTallBox': _tallWays,
  'vpStand': _standWays,
};
