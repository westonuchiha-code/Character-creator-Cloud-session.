/// The audio gear you carry (audio_objects.dart lists them): portable CD
/// players (a round one, a sporty oval one with a rubber bumper, a chunky
/// kids' one with a carry handle, one sealed in a blister pack on a
/// card, two with headphones lying beside on their cable), a clear Y2K
/// tabletop player, a remote and a cassette adapter.
///
/// Real sizes: a disc player is a little over a disc across (13.6 cm),
/// 2-3 cm thick. Pieces are built facing +z (audio_geo.dart) then laid
/// face up or stood on a little stand. No text and no logos: displays
/// show segment digits only.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart';
import 'catalogue.dart';

const _ink = 0xFF24222A;
const _white = 0xFFFFFFFF;
const _bubble = 0xFFE6EEF2;
const _foam = 'ph_foam_teal';

/// A player's colours: shell, lid / plate (metal), small parts (trim),
/// buttons and hub (accent).
class AgCols {
  const AgCols(this.body, this.metal, this.trim, this.accent);
  final int body, metal, trim, accent;
}

/// Points of [o] below [y] pulled up to it (a flat front).
List<AgP> _flat(List<AgP> o, double y) => [
  for (final (x, yy) in o) (x, math.max(yy, y)),
];

/// The front-wall frame of a player whose flat front is at [y]: local x
/// along it, local y up from the back, local z out.
Matrix4 _frontWall(double y) =>
    Matrix4.translation(Vector3(0, y, 0)) * Matrix4.rotationX(math.pi / 2);

AgPiece _p(AgGeo g, int c, String? tex, {String group = 'body'}) =>
    AgPiece(g, c, tex, group: group);

/// A small rubber button [o] on the face at [z], [h] tall.
AgPiece _btn(List<AgP> o, double z, double h, int c, {double bevel = 0.0004}) =>
    _p(agPrism(o, z, z + h, bevel: bevel, rep: 0.05), c, 'hh_rubber');

/// What a clear shell shows inside ([AgPiece.inside]): the disc on its
/// motor at ([x], [y]) ([r] round, its top [top] under the face), the
/// laser's sled under it and the green board at ([bx], [by]) ([bw] ×
/// [bh]) on the back.
List<AgPiece> _discInside(
  double top, {
  double x = 0,
  double y = 0,
  double r = 0.059,
  required double bx,
  required double by,
  required double bw,
  required double bh,
}) {
  const b0 = 0.004, b1 = 0.0055;
  final d1 = top, d0 = top - 0.0012;
  AgPiece p(AgGeo g, int c, [String? tex]) => AgPiece(g, c, tex, inside: true);
  return [
    p(agPrism(agRR(bx, by, bw, bh, 0.004), b0, b1, back: true), _boardIn),
    p(agPrism(agCircle(x, y, 0.009, seg: 10), b1, d0 - 0.001), _ink),
    p(
      agPrism(agRR(x + r * 0.55, y, r * 0.6, 0.014, 0.002), b1, b1 + 0.004),
      _sled,
    ),
    p(
      agPrism(agCircle(x, y, r, seg: 24), d0, d1, back: true, fitTop: true),
      _white,
      'ag_shiny',
    ),
  ];
}

const _boardIn = 0xFF2E8A4E, _sled = 0xFF5A5C66;

/// A little LCD over [o] at [z].
AgPiece _lcd(List<AgP> o, double z, {String tex = 'ag_lcd'}) =>
    _p(agPrism(o, z, z + 0.0008, fitTop: true), _white, tex);

// ------------------------------------------------------------ players

/// Where a player's jack is (toy space) and which way it faces.
typedef _Jack = (Vector3, Vector3);

/// The round one: a disc with a flat front, a brushed lid, the spindle
/// cap, a small LCD with four keys beside it, a hold switch and the
/// headphone jack on the front.
(List<AgPiece>, _Jack) _round(AgCols c) {
  const t = 0.022, flat = -0.060;
  final o = _flat(agCircle(0, 0, 0.068, seg: 24), flat);
  final front = _frontWall(flat);
  return (
    [
      _p(agPrism(o, 0, t, bevel: 0.003, back: true), c.body, 'hh_shell'),
      _p(
        agPrism(
          agCircle(0, 0.008, 0.052, seg: 20),
          t,
          t + 0.0015,
          bevel: 0.0008,
          fitTop: true,
        ),
        c.metal,
        'ag_lid',
      ),
      _btn(agCircle(0, 0.008, 0.009, seg: 10), t + 0.0015, 0.003, c.accent),
      _lcd(agRR(0.018, -0.051, 0.028, 0.008, 0.0015), t),
      for (var i = 0; i < 4; i++)
        _btn(
          agPill(-0.032 + i * 0.0085, -0.051, 0.007, 0.0038, seg: 2),
          t,
          0.0014,
          c.trim,
        ),
      ...[
        _btn(agCircle(0.02, 0.010, 0.0028, seg: 8), 0, 0.0015, _ink),
        _btn(agPill(-0.014, 0.010, 0.010, 0.0035, seg: 2), 0, 0.0015, c.trim),
      ].map((p) => p.moved(front)),
      ..._discInside(
        t - 0.006,
        y: 0.003,
        bx: 0,
        by: -0.04,
        bw: 0.07,
        bh: 0.022,
      ),
    ],
    (Vector3(0.02, flat - 0.0015, 0.010), Vector3(0, -1, 0)),
  );
}

/// The sporty oval: a rubber bumper round its side, a brushed swoosh
/// across the lid with a big hub and buttons along it, a small LCD and
/// three keys low down.
(List<AgPiece>, _Jack) _sport(AgCols c) {
  const t = 0.024, flat = -0.060, rx = 0.072, ry = 0.066, seg = 24;
  final o = _flat(agEllipse(0, 0, rx, ry, seg: seg), flat);
  final bump = _flat(
    agEllipse(0, 0, rx + 0.0035, ry + 0.0035, seg: seg),
    flat - 0.0035,
  );
  const tilt = 0.5;
  List<AgP> turned(List<AgP> o) => [
    for (final (x, y) in o)
      (
        x * math.cos(tilt) - y * math.sin(tilt),
        x * math.sin(tilt) + y * math.cos(tilt),
      ),
  ];
  AgP along(double d) => (d * math.cos(tilt), d * math.sin(tilt));
  const z1 = t + 0.0015;
  final front = _frontWall(flat - 0.0035);
  return (
    [
      _p(agPrism(o, 0, t, bevel: 0.003, back: true), c.body, 'hh_shell'),
      _p(agRing(bump, o, 0, 0.016, 0.016), c.trim, 'hh_rubber'),
      _p(
        agPrism(
          turned(agEllipse(0, 0, 0.056, 0.022, seg: 16)),
          t,
          z1,
          bevel: 0.0006,
          rep: 0.04,
        ),
        c.metal,
        'ag_brushed',
      ),
      _btn(agCircle(0, 0, 0.017, seg: 14), z1, 0.003, c.accent),
      _p(
        agPrism(agCircle(0, 0, 0.007, seg: 10), z1 + 0.003, z1 + 0.0042),
        c.metal,
        'ag_brushed',
      ),
      for (final d in [-0.043, -0.03, 0.03, 0.043])
        _btn(
          agPill(along(d).$1, along(d).$2, 0.008, 0.0045),
          z1,
          0.0016,
          c.accent,
        ),
      _lcd(agRR(0.03, -0.042, 0.022, 0.008, 0.0015), t),
      for (var i = 0; i < 3; i++)
        _btn(
          agPill(-0.03 + i * 0.009, -0.05, 0.007, 0.0036, seg: 2),
          t,
          0.0014,
          c.trim,
        ),
      ...[_btn(agCircle(0.012, 0.010, 0.0028, seg: 8), 0, 0.0015, _ink)]
          .map((p) => p.moved(front)),
      ..._discInside(
        t - 0.006,
        y: 0.003,
        bx: 0,
        by: -0.04,
        bw: 0.08,
        bh: 0.022,
      ),
    ],
    (Vector3(0.012, flat - 0.005, 0.010), Vector3(0, -1, 0)),
  );
}

/// The chunky kids' one: a rounded block, a big lid, two big buttons
/// either side of a wide LCD, a bumper strip on the front and a carry
/// handle looping off the back.
(List<AgPiece>, _Jack) _kids(AgCols c) {
  const t = 0.034;
  final o = agRR(0, 0, 0.15, 0.14, 0.03, seg: 4);
  final front = _frontWall(-0.07);
  return (
    [
      _p(agPrism(o, 0, t, bevel: 0.004, back: true), c.body, 'hh_shell'),
      _p(
        agPrism(agCircle(0, 0.016, 0.05, seg: 20), t, t + 0.003, bevel: 0.0012),
        c.trim,
        'hh_shell',
      ),
      _btn(agCircle(0, 0.016, 0.011, seg: 10), t + 0.003, 0.003, c.accent),
      _lcd(agRR(0, -0.05, 0.044, 0.014, 0.002), t),
      for (final x in [-0.045, 0.045])
        _btn(
          agCircle(x, -0.05, 0.009, seg: 10),
          t,
          0.004,
          c.accent,
          bevel: 0.0012,
        ),
      ...[
        _p(
          agPrism(agRR(0, 0.014, 0.08, 0.014, 0.004), 0, 0.004, bevel: 0.001),
          c.accent,
          'hh_rubber',
        ),
      ].map((p) => p.moved(front)),
      _p(
        agTube(
          [
            Vector3(-0.035, 0.07, t / 2),
            Vector3(-0.035, 0.084, t / 2),
            Vector3(-0.026, 0.096, t / 2),
            Vector3(0.026, 0.096, t / 2),
            Vector3(0.035, 0.084, t / 2),
            Vector3(0.035, 0.07, t / 2),
          ],
          0.005,
          r2: 0.009,
          sides: 8,
          up: Vector3(0, 0, 1),
          caps: false,
        ),
        c.trim,
        'hh_shell',
      ),
      ..._discInside(
        t - 0.008,
        y: 0.008,
        bx: 0,
        by: -0.048,
        bw: 0.11,
        bh: 0.028,
      ),
    ],
    (Vector3(0.03, -0.07, 0.024), Vector3(0, -1, 0)),
  );
}

/// Headphones lying flat (face space, facing +z): two foam pads with
/// little housings, a thin band arching between them. Returns the
/// pieces and where the cable leaves the left pad.
(List<AgPiece>, Vector3) _phones(AgCols c, {double spread = 0.065}) {
  const r = 0.024, h = 0.014;
  return (
    [
      for (final x in [-spread, spread]) ...[
        _p(
          agPrism(agCircle(x, 0, r, seg: 12), 0, h, bevel: 0.003, back: true),
          c.accent,
          _foam,
        ),
        _p(
          agPrism(agCircle(x, 0, 0.011, seg: 10), h, h + 0.003, bevel: 0.001),
          c.metal,
          'ag_brushed',
        ),
      ],
      _p(
        agTube(
          [
            Vector3(-spread, r, 0.004),
            Vector3(-spread, r + 0.03, 0.004),
            Vector3(-spread * 0.7, r + 0.068, 0.004),
            Vector3(0, r + 0.086, 0.004),
            Vector3(spread * 0.7, r + 0.068, 0.004),
            Vector3(spread, r + 0.03, 0.004),
            Vector3(spread, r, 0.004),
          ],
          0.0035,
          r2: 0.0016,
          sides: 6,
          up: Vector3(0, 0, 1),
          caps: false,
        ),
        c.metal,
        'ag_brushed',
      ),
    ],
    Vector3(-spread - r, 0, 0.005),
  );
}

/// A player loose, turned [yaw], at ([x], [z]).
List<AgPiece> _laid(List<AgPiece> ps, double yaw, double x, double z) {
  final (lo, _) = agZRange(ps);
  final m = agFaceUp(lo, yaw: yaw, x: x, z: z);
  return [for (final p in ps) p.moved(m)];
}

/// A player loose on its back, turned a little.
void _loose(
  ShapeKit k,
  (List<AgPiece>, _Jack) Function(AgCols) make,
  AgCols c,
  double yaw,
) {
  agAdd(k, _laid(make(c).$1, yaw, 0, 0), Matrix4.identity());
}

/// A player with its headphones lying beside it, the cable running from
/// the left pad over the surface to the jack.
void _withPhones(
  ShapeKit k,
  (List<AgPiece>, _Jack) Function(AgCols) make,
  AgCols c,
  AgCols phones,
) {
  final (player, (jack, out)) = make(c);
  final (lo, _) = agZRange(player);
  final pm = agFaceUp(lo, yaw: -0.35, x: -0.08, z: 0.04);
  final (hp, leave) = _phones(phones);
  final hm = agFaceUp(0, yaw: 0.5, x: 0.13, z: -0.06);
  final j = pm.transformed3(jack.clone());
  final o = (pm.transformed3(jack + out) - j)..normalize();
  final pad = hm.transformed3(leave.clone());
  // The plug in the jack, then the cable down to the surface and over.
  final plugEnd = j + o * 0.012;
  const r = 0.0015;
  final low = plugEnd + o * 0.02;
  final path = <Vector3>[
    plugEnd,
    Vector3(low.x, (plugEnd.y + r) / 2, low.z),
    Vector3(low.x + 0.02, r, low.z + 0.03),
    Vector3(-0.02, r, 0.13),
    Vector3(0.08, r, 0.12),
    Vector3(pad.x - 0.03, r, pad.z + 0.06),
    Vector3(pad.x - 0.012, r, pad.z + 0.01),
    Vector3(pad.x + 0.002, 0.005, pad.z),
  ];
  agAdd(k, [
    for (final p in player) p.moved(pm),
    for (final p in hp) p.moved(hm),
    _p(
      agTube([j, plugEnd], 0.0024, sides: 8, capStart: false),
      c.metal,
      'ag_brushed',
    ),
    _p(agTube(path, r, sides: 4, caps: false), _ink, 'hh_rubber'),
  ], Matrix4.identity());
}

// ------------------------------------------------------------ the card

/// The stand's lean back from upright.
const _lean = 0.27;
const _wood = 0xFFF0E4D8;

/// A shape pushed along x from [x0] to [x1]: a convex [profile] of (z, y)
/// points, the sides of [skip] left out (they lie on something).
AgGeo _alongX(
  List<AgP> profile,
  double x0,
  double x1, {
  Set<int> skip = const {},
}) {
  final g = AgGeo();
  const rep = 0.25;
  final n = profile.length;
  final c = agCentre(profile);
  Vector3 at(double x, AgP p) => Vector3(x, p.$2, p.$1);
  for (final (x, d) in [(x0, -1.0), (x1, 1.0)]) {
    for (var i = 0; i < n; i++) {
      final a = profile[i], b = profile[(i + 1) % n];
      g.tri(
        at(x, c),
        at(x, a),
        at(x, b),
        (c.$1 / rep, -c.$2 / rep),
        (a.$1 / rep, -a.$2 / rep),
        (b.$1 / rep, -b.$2 / rep),
        Vector3(d, 0, 0),
      );
    }
  }
  for (var i = 0; i < n; i++) {
    if (skip.contains(i)) continue;
    final a = profile[i], b = profile[(i + 1) % n];
    final mz = (a.$1 + b.$1) / 2 - c.$1, my = (a.$2 + b.$2) / 2 - c.$2;
    final l = math.sqrt(
      (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
    );
    g.quad(
      at(x0, a),
      at(x1, a),
      at(x1, b),
      at(x0, b),
      (x0 / rep, 0),
      (x1 / rep, 0),
      (x1 / rep, l / rep),
      (x0 / rep, l / rep),
      Vector3(0, my, mz),
    );
  }
  return g;
}

/// [ps] (facing +z, bottom at y 0, back at [lo], front at [hi]) leaning
/// on a little wooden plate stand [stand] wide with a rest [rest] tall.
void _onStand(
  ShapeKit k,
  List<AgPiece> ps,
  double lo,
  double hi, {
  required double stand,
  required double rest,
}) {
  const base = 0.004, gap = 0.001, thick = 0.004;
  final s = math.sin(_lean), c = math.cos(_lean);
  agAdd(
    k,
    ps,
    Matrix4.translation(Vector3(0, base, 0)) *
        Matrix4.rotationX(-_lean) *
        Matrix4.translation(Vector3(0, 0, -lo)),
  );
  AgP back(double along, double off) =>
      (-along * s - off * c, base + along * c - off * s);
  final front = (hi - lo) * c;
  final x0 = -stand / 2, x1 = stand / 2;
  final f0 = back(gap * s / c, gap),
      b0 = back((gap + thick) * s / c, gap + thick);
  final restP = [f0, back(rest, gap), back(rest, gap + thick), b0];
  final e = back(rest * 0.6, gap + thick),
      f = back(rest * 0.6 - 0.01, gap + thick);
  final zs = e.$1 - 0.036;
  final strut = [e, (zs, base), (zs + 0.009, base), f];
  for (final g in [
    _alongX(
      [
        (zs - 0.006, 0),
        (front + gap + 0.005, 0),
        (front + gap + 0.005, base),
        (zs - 0.006, base),
      ],
      x0,
      x1,
    ),
    _alongX(
      [
        (front + gap, base),
        (front + gap + 0.005, base),
        (front + gap + 0.005, base + 0.008),
        (front + gap, base + 0.008),
      ],
      x0,
      x1,
      skip: {0},
    ),
    _alongX(restP, x0 * 0.8, x1 * 0.8, skip: {3}),
    _alongX(strut, -0.006, 0.006, skip: {1, 3}),
  ]) {
    k.mesh(
      g.build(Matrix4.identity()),
      _wood,
      tex: 'wood',
      map: const TexMap.mesh(),
    );
  }
}

/// The round player and its headphones sealed in a blister pack on a
/// plain card, the card on a stand.
void _carded(ShapeKit k, AgCols c, AgCols phones, int card) {
  const cardT = 0.0015, gap = 0.001;
  const cw = 0.17, bottom = 0.02, top = 0.055;
  final (player, _) = _round(c);
  final (hp, _) = _phones(phones, spread: 0.042);
  // The contents: the player up top, the phones under it (their band
  // round below), each back on the card.
  final contents = <AgPiece>[
    for (final p in player) p.moved(Matrix4.translation(Vector3(0, 0.068, 0))),
    for (final p in hp)
      p.moved(
        Matrix4.translation(Vector3(0, -0.035, 0)) * Matrix4.rotationZ(math.pi),
      ),
  ];
  // Contents span y -0.035 - 0.11 .. 0.136.
  const y0 = -0.148, y1 = 0.138;
  final lift = bottom - y0;
  final (lo, hi) = agZRange(contents);
  final ch = (y1 - y0) + bottom + top;
  final face = cardT + gap + hi - lo;
  final cardGeo = () {
    final g = agPrism(agRR(0, ch / 2, cw, ch, 0.006), 0, cardT, back: true);
    final fit = (-cw / 2, 0.0, cw, ch);
    final out = AgGeo();
    for (final (a, b, cc, _, _, _) in g.tris) {
      final flat = (a.z - b.z).abs() < 1e-9 && (a.z - cc.z).abs() < 1e-9;
      AgP uv(Vector3 v) => flat
          ? ((v.x - fit.$1) / fit.$3, 1 - (v.y - fit.$2) / fit.$4)
          : (0.02, 0.5);
      out.tris.add((a, b, cc, uv(a), uv(b), uv(cc)));
    }
    return out;
  }();
  final ps = <AgPiece>[
    _p(cardGeo, card, 'hh_card'),
    for (final p in contents)
      p.moved(Matrix4.translation(Vector3(0, lift, cardT + gap - lo))),
    _p(
      agPrism(
        agRR(0, lift + (y0 + y1) / 2, 0.152, y1 - y0 + 0.012, 0.03, seg: 4),
        cardT,
        face + 0.004,
        bevel: 0.005,
      ),
      _bubble,
      null,
      group: 'clear',
    ),
  ];
  _onStand(k, ps, 0, face + 0.004, stand: 0.11, rest: 0.15);
}

// ------------------------------------------------------- the clear one

/// A clear Y2K tabletop player: a slab of see-through plastic over a
/// brushed plate, the disc on its spindle on the right, two speakers
/// under round grilles on the left, the green board along the front
/// with its chips and LCD, buttons poking through the front wall.
void _clearPlayer(ShapeKit k, AgCols c) {
  const w = 0.30, d = 0.20, h = 0.032, wall = 0.003, plate = 0.004;
  const board = 0xFF2E8A4E;
  // The plate and the feet.
  k.box(
    w - 0.004,
    plate,
    d - 0.004,
    c.metal,
    0,
    plate / 2,
    0,
    tex: 'ag_brushed',
    map: const TexMap(0.2, 0.2),
  );
  // The disc on its spindle.
  k.mesh(
    agLathe([(0, 0.012), (0.006, 0.012), (0.006, 0)], seg: 10).build(
      Matrix4.translation(Vector3(0.07, plate, 0)) *
          Matrix4.rotationX(-math.pi / 2),
    ),
    _ink,
  );
  agAdd(k, [
    _p(
      agPrism(
        agCircle(0, 0, 0.06, seg: 24),
        0,
        0.0012,
        back: true,
        fitTop: true,
      ),
      _white,
      'ag_shiny',
    ),
  ], agOnTop(plate + 0.0065, x: 0.07));
  // The speakers: drums with grilles on top.
  for (final z in [-0.05, 0.022]) {
    agAdd(k, [
      _p(agLathe([(0, 0.032), (0.018, 0.032)], seg: 14), _ink, 'hh_rubber'),
      _p(
        agLathe([(0.018, 0.032), (0.018, 0)], seg: 14, fitR: 0.032),
        c.trim,
        'ag_grille',
      ),
    ], agOnTop(plate, x: -0.085, z: z));
  }
  // The board along the front, its chips and LCD.
  k.box(0.27, 0.003, 0.03, board, 0, plate + 0.0015, 0.074);
  for (final (x, cw) in [(-0.1, 0.018), (-0.06, 0.012), (0.1, 0.016)]) {
    k.box(cw, 0.003, 0.012, _ink, x, plate + 0.0045, 0.074);
  }
  k.box(
    0.04,
    0.002,
    0.012,
    _white,
    0.02,
    plate + 0.004,
    0.074,
    tex: 'ag_lcd',
    map: const TexMap(0.04, 0.012, u0: -0.02, v0: -0.006),
  );
  // Buttons through the front wall.
  for (var i = 0; i < 5; i++) {
    k.box(
      0.012,
      0.006,
      0.01,
      c.accent,
      -0.06 + i * 0.024,
      0.016,
      d / 2,
      tex: 'hh_rubber',
    );
  }
  // The clear shell: a lid and four walls.
  const ch = h - plate - wall;
  k.box(w, wall, d, c.body, 0, h - wall / 2, 0, group: 'clear');
  for (final s in [-1.0, 1.0]) {
    k.box(
      w,
      ch,
      wall,
      c.body,
      0,
      plate + ch / 2,
      s * (d / 2 - wall / 2),
      group: 'clear',
    );
    k.box(
      wall,
      ch,
      d - 2 * wall,
      c.body,
      s * (w / 2 - wall / 2),
      plate + ch / 2,
      0,
      group: 'clear',
    );
  }
}

// ----------------------------------------------------------- the extras

/// A remote control lying on its back: a long shell, a brushed keypad
/// plate, rubber keys in rows, four coloured ones and the dark IR
/// window at its end.
void _remote(ShapeKit k, AgCols c) {
  const yaw = 0.35, w = 0.05, h = 0.018, l = 0.19;
  void b(
    double bw,
    double bh,
    double bd,
    int col,
    double x,
    double y,
    double z, {
    String? tex,
    TexMap? map,
  }) {
    final p = Matrix4.rotationY(yaw).transformed3(Vector3(x, y, z));
    k.box(bw, bh, bd, col, p.x, p.y, p.z, turnY: yaw, tex: tex, map: map);
  }

  b(w, h, l, c.body, 0, h / 2, 0, tex: 'hh_shell', map: const TexMap(0.1, 0.1));
  b(
    0.042,
    0.002,
    0.12,
    c.metal,
    0,
    h + 0.001,
    0.015,
    tex: 'ag_brushed',
    map: const TexMap(0.1, 0.1),
  );
  for (var row = 0; row < 7; row++) {
    for (var col = 0; col < 3; col++) {
      b(
        0.009,
        0.003,
        0.007,
        c.trim,
        -0.013 + col * 0.013,
        h + 0.0035,
        0.065 - row * 0.016,
        tex: 'hh_rubber',
      );
    }
  }
  for (var i = 0; i < 4; i++) {
    b(
      0.007,
      0.003,
      0.006,
      c.accent,
      -0.0165 + i * 0.011,
      h + 0.0035,
      -0.05,
      tex: 'hh_rubber',
    );
  }
  b(0.03, 0.008, 0.004, 0xFF5A1C24, 0, h / 2, l / 2 + 0.002);
}

/// A cassette adapter lying flat, its cable snaking off to a 3.5 mm plug.
void _adapter(ShapeKit k, AgCols c) {
  const w = 0.1, h = 0.012, d = 0.064;
  k.box(
    w,
    h,
    d,
    c.body,
    0.04,
    h / 2,
    0.06,
    tex: 'ag_cassette',
    map: const TexMap(w, d, u0: -w / 2, v0: -d / 2),
  );
  const r = 0.0016;
  final path = [
    Vector3(0.04 - w / 2, 0.006, 0.06 - 0.02),
    Vector3(0.04 - w / 2 - 0.012, 0.004, 0.06 - 0.024),
    Vector3(-0.04, r, 0.02),
    Vector3(-0.1, r, -0.05),
    Vector3(-0.04, r, -0.12),
    Vector3(0.06, r, -0.1),
    Vector3(0.11, r, -0.04),
    Vector3(0.14, r, 0.02),
  ];
  agAdd(k, [
    _p(agTube(path, r, sides: 4, caps: false), _ink, 'hh_rubber'),
    _p(
      agTube([path.last, Vector3(0.152, 0.004, 0.06)], 0.004, sides: 8),
      c.accent,
      'hh_rubber',
    ),
    _p(
      agTube(
        [Vector3(0.152, 0.004, 0.06), Vector3(0.157, 0.004, 0.073)],
        0.0018,
        sides: 8,
      ),
      c.metal,
      'ag_brushed',
    ),
  ], Matrix4.identity());
}

// ------------------------------------------------------------ catalogue

const _roundCols = AgCols(0xFF2E5AC8, 0xFFC8D0DC, 0xFF8CA4D8, 0xFFE8ECF4);
const _sportCols = AgCols(0xFF26408C, 0xFFC4CCD8, 0xFF34405E, 0xFFF08A1E);
const _kidsCols = AgCols(0xFFF2F0EA, 0xFFF4C82C, 0xFF2E6AD8, 0xFFE03A3A);
const _phoneCols = AgCols(0xFF26242C, 0xFFB8C0CC, 0xFF34323A, 0xFFF08C1E);
const _clearCols = AgCols(0xFFCFE6F2, 0xFFC4CAD2, 0xFF8C96A4, 0xFF38A8E8);
const _remoteCols = AgCols(0xFF2A2830, 0xFFB8BEC8, 0xFF4A4852, 0xFFE8483A);
const _adapterCols = AgCols(0xFF2C2A32, 0xFFC8CCD4, 0xFF4A4852, 0xFF3A3840);
const _cardColour = 0xFF9CD83A;

/// A small electronic thing at its own height.
RoomObjectType _small(
  String id,
  String label,
  void Function(ShapeKit k) f, {
  String sound = 'cdplayer',
}) => RoomObjectType(
  id,
  label,
  'Electronics',
  1,
  1,
  agTop(f),
  f,
  small: true,
  tags: RoomTags(sound: sound),
);

/// The carried gear: (type, its colours, the headphones' colours if it
/// has them, its card's colour if carded).
final portableAudio = <(RoomObjectType, AgCols, AgCols?, int?)>[
  (
    _small(
      'agCdRound',
      'Round CD player',
      (k) => _loose(k, _round, _roundCols, 0.3),
    ),
    _roundCols,
    null,
    null,
  ),
  (
    _small(
      'agCdSport',
      'Sporty CD player',
      (k) => _loose(k, _sport, _sportCols, -0.25),
    ),
    _sportCols,
    null,
    null,
  ),
  (
    _small(
      'agCdKids',
      "Kids' CD player",
      (k) => _loose(k, _kids, _kidsCols, 0.2),
    ),
    _kidsCols,
    null,
    null,
  ),
  (
    _small(
      'agCdRoundPhones',
      'Round CD player with headphones',
      (k) => _withPhones(k, _round, _roundCols, _phoneCols),
    ),
    _roundCols,
    _phoneCols,
    null,
  ),
  (
    _small(
      'agCdSportPhones',
      'Sporty CD player with headphones',
      (k) => _withPhones(k, _sport, _sportCols, _phoneCols),
    ),
    _sportCols,
    _phoneCols,
    null,
  ),
  (
    _small(
      'agCdCarded',
      'CD player, carded',
      (k) => _carded(k, _roundCols, _phoneCols, _cardColour),
    ),
    _roundCols,
    _phoneCols,
    _cardColour,
  ),
  (
    _small('agCdClear', 'Clear CD player', (k) => _clearPlayer(k, _clearCols)),
    _clearCols,
    null,
    null,
  ),
  (
    _small(
      'agRemote',
      'Remote control',
      (k) => _remote(k, _remoteCols),
      sound: 'remote',
    ),
    _remoteCols,
    null,
    null,
  ),
  (
    _small(
      'agCassetteAdapter',
      'Cassette adapter',
      (k) => _adapter(k, _adapterCols),
      sound: 'tape',
    ),
    _adapterCols,
    null,
    null,
  ),
];
