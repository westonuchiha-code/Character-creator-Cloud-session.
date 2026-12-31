/// The outdoors' plants and rocks ([natureObjects]): nine trees (round,
/// spreading, tall, pine, cypress, and four palms: the palm, a tall palm,
/// a leaning palm and a twin palm), five bushes (round, wide, a
/// clipped hedge run, a berry bush, a cone shrub), six rocks (a stone, a
/// boulder, a slab, a standing stone, a pile, a mossy boulder), five
/// grasses (a tuft, tall grass, a low patch, reeds, a fern) and five
/// flowers (tulips, daisies, a sunflower, flower spikes, a flowering
/// mound), with their colour slots and colourways ([natureSlots],
/// [natureColourways]: colourways.dart reads them).
///
/// Low-poly and chunky like the rest of the catalogue: faceted skins in
/// three flat tones (a shaded underside, a lit crown), painted grey
/// grain tinted by each part's colour (nature_art.dart). Built by
/// nature_shapes.dart: a tree is one skin from its roots to its crown,
/// so nothing cuts through anything. Each stands on y = 0, its
/// footprint centred on the origin; a tree's footprint is its trunk's
/// and its crown claims the ground it reaches over ([RoomCrown]: nothing
/// tall stands under it, no wall or other crown cuts into it).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';
import 'adventure_props.dart';
import 'bunker_props.dart';
import 'range_props.dart';
import 'grave_props.dart';
import 'hall_props.dart';
import 'lab_props.dart';
import 'rail_props.dart';
import 'shore_props.dart';
import 'school_props.dart' show schoolColourways, schoolSlots;
import 'inn_props.dart';
import 'tavern_props.dart';
import 'town_square_props.dart';
import 'workshop_props.dart';
import 'village_props.dart';
import 'wasteland_camp.dart';
import 'wasteland_props.dart';

const _leafTex = 'nt_leaf', _needleTex = 'nt_needle', _barkTex = 'nt_bark';
const _rockTex = 'nt_rock', _frondTex = 'nt_frond';

/// A plant's three tones: its lit crown, its sides and its shaded
/// underside.
typedef _Tones = ({int light, int mid, int dark});

const _Tones _summer = (light: 0xFF70D76B, mid: 0xFF47B853, dark: 0xFF336B41);
const _Tones _blossom = (light: 0xFFF8B9DB, mid: 0xFFF594BE, dark: 0xFFCB2985);
const _Tones _gold = (light: 0xFFF7DF7E, mid: 0xFFF2B636, dark: 0xFF9C621B);
const _Tones _pine = (light: 0xFF2DD28D, mid: 0xFF2F8E74, dark: 0xFF23524C);
const _Tones _cypress = (light: 0xFF29C2A1, mid: 0xFF2A7E79, dark: 0xFF1F4649);
const _Tones _shrub = (light: 0xFFA0DC74, mid: 0xFF6DBE50, dark: 0xFF3C7335);
const _Tones _stone = (light: 0xFFCAC2D0, mid: 0xFF9C94AC, dark: 0xFF6C667E);
const _Tones _blade = (light: 0xFF8FDA72, mid: 0xFF5CBC4E, dark: 0xFF357036);

const _bark = 0xFF9C6A48, _barkDark = 0xFF6C4448;
const _plumBark = 0xFF745058, _plumBarkDark = 0xFF4C3242;
const _paleBark = 0xFFB09C8C, _paleBarkDark = 0xFF78646E;
const _palmBark = 0xFFC49C68, _palmBarkDark = 0xFF98724E;
const _palmLight = 0xFF84DC60, _palmMid = 0xFF3EAC68;
const _coconut = 0xFF7C4A32;
const _berry = 0xFFE23A44;
const _moss = 0xFF6CBC4A, _mossLight = 0xFFA8E05C;
const _reedHead = 0xFF7C4A32;
const _stem = 0xFF4CAC56, _stemDark = 0xFF2E8062;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

NtRing _leaf(
  double y,
  double r,
  int c, {
  double? rz,
  double cx = 0,
  double turn = 0,
  double rough = 0.09,
  double lift = 0,
  int lobes = 0,
  double lobe = 0,
  String tex = _leafTex,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  turn: turn,
  rough: rough,
  lift: lift,
  lobes: lobes,
  lobe: lobe,
  tex: tex,
);

// ================================================================= trees

/// A round-crowned tree, 3.8 m.
void _treeRound(ShapeKit k) => _build(k, (n) {
  const t = _summer;
  n.skin(
    [
      const NtRing(0, 0.36, _barkDark, tex: _barkTex),
      const NtRing(0.3, 0.22, _bark, tex: _barkTex),
      _leaf(1.55, 0.18, t.dark, rough: 0),
      _leaf(1.5, 1.0, t.dark, turn: 0.5),
      _leaf(2.05, 1.45, t.mid),
      _leaf(2.75, 1.38, t.light, turn: 0.5, lift: 0.06),
      _leaf(3.35, 0.85, t.light, lift: 0.05),
    ],
    6,
    seed: 3,
    apex: 3.78,
    m: 1.0,
  );
});

/// A low spreading tree, 3.6 m tall and 4.4 m across, its trunk
/// leaning.
void _treeSpread(ShapeKit k) => _build(k, (n) {
  const t = _blossom;
  n.skin(
    [
      const NtRing(0, 0.36, _plumBarkDark, tex: _barkTex),
      const NtRing(0.32, 0.2, _plumBark, cx: 0.03, tex: _barkTex),
      _leaf(1.25, 0.17, t.dark, cx: 0.12, rough: 0),
      _leaf(1.45, 1.2, t.dark, cx: 0.12, turn: 0.5, lobes: 3, lobe: 0.14),
      _leaf(1.85, 1.95, t.mid, cx: 0.12, lobes: 3, lobe: 0.18, lift: 0.1),
      _leaf(2.4, 2.05, t.mid, cx: 0.1, turn: 0.5, lobes: 3, lobe: 0.18),
      _leaf(2.95, 1.6, t.light, cx: 0.1, lobes: 3, lobe: 0.14, lift: 0.1),
      _leaf(3.3, 0.9, t.light, cx: 0.1, turn: 0.5, lift: 0.06),
    ],
    7,
    seed: 5,
    apex: 3.58,
    m: 1.0,
  );
});

/// A tall tree of three crowns one over the other, 5.6 m.
void _treeTall(ShapeKit k) => _build(k, (n) {
  const t = _gold;
  n.skin(
    [
      const NtRing(0, 0.27, _paleBarkDark, tex: _barkTex),
      const NtRing(0.3, 0.18, _paleBark, tex: _barkTex),
      _leaf(1.7, 0.15, t.dark, rough: 0),
      _leaf(1.65, 0.85, t.dark, turn: 0.5),
      _leaf(2.3, 1.2, t.mid),
      _leaf(3.05, 0.82, t.light, turn: 0.5),
      _leaf(3.3, 0.45, t.dark, rough: 0),
      _leaf(3.32, 0.95, t.mid, turn: 0.5),
      _leaf(3.95, 0.86, t.light),
      _leaf(4.45, 0.4, t.dark, turn: 0.5, rough: 0),
      _leaf(4.47, 0.72, t.mid),
      _leaf(5.05, 0.5, t.light, turn: 0.5),
    ],
    6,
    seed: 8,
    apex: 5.6,
    m: 1.0,
  );
});

/// A pine of three tiers, 4.7 m.
void _treePine(ShapeKit k) => _build(k, (n) {
  const t = _pine;
  NtRing tier(double y, double r, int c, {double turn = 0}) => NtRing(
    y,
    r,
    c,
    turn: turn,
    rough: r > 0.5 ? 0.07 : 0,
    lift: r > 0.5 ? 0.06 : 0,
    tex: _needleTex,
  );
  n.skin(
    [
      const NtRing(0, 0.21, _barkDark, tex: _barkTex),
      tier(0.95, 0.13, t.dark),
      tier(0.8, 1.25, t.mid, turn: 0.5),
      tier(2.05, 0.42, t.dark),
      tier(1.85, 0.98, t.mid),
      tier(3.15, 0.32, t.dark),
      tier(3.0, 0.68, t.light, turn: 0.5),
      tier(4.7, 0, t.light),
    ],
    6,
    seed: 11,
    m: 1.0,
  );
});

/// A slender cypress, its facets turning as they climb, 4.9 m.
void _treeCypress(ShapeKit k) => _build(k, (n) {
  const t = _cypress;
  NtRing ring(double y, double r, int c, double turn) =>
      NtRing(y, r, c, turn: turn, rough: 0.06, tex: _needleTex);
  n.skin(
    [
      const NtRing(0, 0.15, _barkDark, tex: _barkTex),
      NtRing(0.35, 0.1, t.dark, tex: _needleTex),
      ring(0.45, 0.52, t.dark, 0.3),
      ring(1.3, 0.72, t.mid, 0.6),
      ring(2.5, 0.64, t.mid, 0.9),
      ring(3.7, 0.42, t.light, 1.2),
      NtRing(4.9, 0, t.light, tex: _needleTex),
    ],
    5,
    seed: 13,
    m: 1.0,
  );
});

/// A palm, its ringed trunk bending, seven fronds and three coconuts,
/// 4.9 m.
void _treePalm(ShapeKit k) => _build(k, (n) {
  const top = 0.56, crown = 4.3;
  n.skin(
    const [
      NtRing(0, 0.25, _palmBarkDark, tex: _barkTex),
      NtRing(0.9, 0.17, _palmBark, cx: 0.16, tex: _barkTex),
      NtRing(2.2, 0.15, _palmBarkDark, cx: 0.4, tex: _barkTex),
      NtRing(3.4, 0.13, _palmBark, cx: 0.53, tex: _barkTex),
      NtRing(4.0, 0.12, _palmMid, cx: top),
      NtRing(4.15, 0.2, _palmMid, cx: top),
    ],
    5,
    apex: 4.4,
  );
  for (var i = 0; i < 7; i++) {
    final a = i * 2 * math.pi / 7 + 0.2;
    final dir = Vector3(math.sin(a), 0, math.cos(a));
    final side = Vector3(dir.z, 0, -dir.x);
    final long = i.isEven ? 1.0 : 0.84, rise = i.isEven ? 0.0 : 0.22;
    Vector3 at(double r, double y) =>
        Vector3(top, crown, 0) + dir * (r * long) + Vector3(0, y + rise * r, 0);
    n.strip(
      [at(0.12, 0), at(0.85, 0.5), at(1.7, 0.2), at(2.3, -0.7)],
      const [0.04, 0.34, 0.3, 0],
      side,
      i.isEven ? _palmMid : _palmLight,
      tex: _frondTex,
      m: 0.5,
    );
  }
  for (final a in const [0.9, 3.0, 5.1]) {
    n.bud(
      Vector3(top + math.sin(a) * 0.24, 3.97, math.cos(a) * 0.24),
      Vector3(0, 1, 0),
      0.09,
      0.1,
      0.1,
      4,
      _coconut,
      turn: a,
    );
  }
});

// The beach town's palms (the owner's beach photos, 2026-12-21: the tall
// thin palms lining a resort's sand, one leaning out over the water, a
// pair from one root): the palm's own way of building, other shapes.

const _tallLight = 0xFF74D08A, _tallMid = 0xFF2E9A72;
const _skirt = 0xFFB88C54;

/// One frond from [root], out along angle [a] (radians about +y from
/// +z), [len] times the palm's own frond (2.3 m), rising then falling
/// [droop] times as far, a little more [rise] along it; [short]: three
/// points, not four (a smaller palm's), starting clear of its crown.
void _frond(
  NtKit n,
  Vector3 root,
  double a,
  double len,
  double droop,
  int c, {
  double rise = 0,
  bool short = false,
}) {
  final dir = Vector3(math.sin(a), 0, math.cos(a));
  final side = Vector3(dir.z, 0, -dir.x);
  Vector3 at(double r, double y) =>
      root + dir * (r * len) + Vector3(0, y * droop + rise * r, 0);
  n.strip(
    short
        ? [at(0.25, 0.03), at(1.1, 0.42), at(2.2, -0.6)]
        : [at(0.12, 0), at(0.85, 0.5), at(1.7, 0.2), at(2.3, -0.7)],
    short ? const [0.04, 0.34, 0] : const [0.04, 0.34, 0.3, 0],
    side,
    c,
    tex: _frondTex,
    m: 0.5,
  );
}

/// A tall, thin palm, 7.6 m: a slim trunk with a slight bend, a small
/// crown of eight drooping fronds and a skirt of dry fronds hanging
/// under it.
void _palmTall(ShapeKit k) => _build(k, (n) {
  const top = 0.2, crown = 7.0;
  n.skin(
    const [
      NtRing(0, 0.22, _palmBarkDark, tex: _barkTex),
      NtRing(2.4, 0.15, _palmBark, cx: 0.18, tex: _barkTex),
      NtRing(4.8, 0.13, _palmBarkDark, cx: 0.3, tex: _barkTex),
      NtRing(6.7, 0.12, _palmBark, cx: top, tex: _barkTex),
      NtRing(6.85, 0.11, _tallMid, cx: top),
      NtRing(7.0, 0.17, _tallMid, cx: top),
    ],
    5,
    seed: 17,
    apex: 7.2,
  );
  final root = Vector3(top, crown, 0);
  for (var i = 0; i < 8; i++) {
    _frond(
      n,
      root,
      i * 2 * math.pi / 8 + 0.3,
      i.isEven ? 0.88 : 0.76,
      1.25,
      i.isEven ? _tallMid : _tallLight,
      rise: i.isEven ? 0 : 0.18,
    );
  }
  // (The skirt: dry fronds hanging down round the trunk's top.)
  for (var i = 0; i < 3; i++) {
    final a = i * 2 * math.pi / 3 + 0.9;
    final dir = Vector3(math.sin(a), 0, math.cos(a));
    final side = Vector3(dir.z, 0, -dir.x);
    final o = Vector3(top, 0, 0);
    n.strip(
      [
        o + dir * 0.16 + Vector3(0, crown - 0.12, 0),
        o + dir * 0.34 + Vector3(0, crown - 0.75, 0),
        o + dir * 0.3 + Vector3(0, crown - 1.45, 0),
      ],
      const [0.16, 0.2, 0],
      side,
      _skirt,
      tex: _frondTex,
      m: 0.5,
    );
  }
});

/// A palm leaning out (over the water), 5.6 m: its trunk curving 2.5 m
/// to +x and turning up at the top, seven fronds and a bunch of five
/// coconuts.
void _palmLean(ShapeKit k) => _build(k, (n) {
  const top = 2.5, crown = 5.15;
  n.skin(
    const [
      NtRing(0, 0.27, _palmBarkDark, tex: _barkTex),
      NtRing(1.1, 0.2, _palmBark, cx: 0.3, tex: _barkTex),
      NtRing(2.3, 0.18, _palmBarkDark, cx: 0.95, tex: _barkTex),
      NtRing(3.5, 0.16, _palmBark, cx: 1.75, tex: _barkTex),
      NtRing(4.5, 0.15, _palmBarkDark, cx: 2.3, tex: _barkTex),
      NtRing(4.95, 0.13, _palmMid, cx: top),
      NtRing(5.1, 0.2, _palmMid, cx: top),
    ],
    5,
    seed: 19,
    apex: 5.3,
  );
  final root = Vector3(top, crown, 0);
  for (var i = 0; i < 7; i++) {
    _frond(
      n,
      root,
      i * 2 * math.pi / 7 + 0.5,
      i.isEven ? 0.95 : 0.8,
      1.0,
      i.isEven ? _palmMid : _palmLight,
      rise: i.isEven ? 0 : 0.22,
    );
  }
  for (var i = 0; i < 5; i++) {
    final a = i * 2 * math.pi / 5 + 0.4;
    final y = i.isEven ? 4.84 : 4.98;
    n.bud(
      Vector3(top + math.sin(a) * 0.25, y, math.cos(a) * 0.25),
      Vector3(0, 1, 0),
      0.1,
      0.11,
      0.11,
      4,
      _coconut,
      turn: a,
    );
  }
});

/// Two palms from one root, 5.0 m: one leaning left to 3.9 m, the other
/// up and right to 5 m, a few coconuts under the taller one's fronds.
void _palmTwin(ShapeKit k) => _build(k, (n) {
  n.skin(
    const [
      NtRing(0, 0.16, _palmBarkDark, cx: -0.14, tex: _barkTex),
      NtRing(1.6, 0.13, _palmBark, cx: -0.45, tex: _barkTex),
      NtRing(3.0, 0.12, _palmBarkDark, cx: -0.85, tex: _barkTex),
      NtRing(3.55, 0.11, _palmMid, cx: -0.95),
      NtRing(3.7, 0.17, _palmMid, cx: -0.95),
    ],
    5,
    seed: 23,
    apex: 3.85,
  );
  n.skin(
    const [
      NtRing(0, 0.17, _palmBarkDark, cx: 0.15, tex: _barkTex),
      NtRing(2.0, 0.14, _palmBark, cx: 0.45, cz: 0.15, tex: _barkTex),
      NtRing(3.8, 0.12, _palmBarkDark, cx: 0.8, cz: 0.3, tex: _barkTex),
      NtRing(4.7, 0.11, _palmMid, cx: 0.9, cz: 0.35),
      NtRing(4.85, 0.17, _palmMid, cx: 0.9, cz: 0.35),
    ],
    5,
    seed: 29,
    apex: 5.0,
  );
  for (var i = 0; i < 5; i++) {
    _frond(
      n,
      Vector3(-0.95, 3.7, 0),
      i * 2 * math.pi / 5 + 0.1,
      0.72,
      0.9,
      i.isEven ? _palmLight : _palmMid,
      short: true,
    );
  }
  for (var i = 0; i < 6; i++) {
    _frond(
      n,
      Vector3(0.9, 4.85, 0.35),
      i * 2 * math.pi / 6 + 0.6,
      0.82,
      1.0,
      i.isEven ? _palmMid : _palmLight,
      short: true,
    );
  }
  for (final a in const [1.2, 3.6]) {
    n.bud(
      Vector3(0.9 + math.sin(a) * 0.2, 4.6, 0.35 + math.cos(a) * 0.2),
      Vector3(0, 1, 0),
      0.09,
      0.1,
      0.1,
      4,
      _coconut,
      turn: a,
    );
  }
});

// ================================================================ bushes

/// A bush's rings: [w] and [d] across, [h] tall (with its top, [apex]
/// times [h]), a dome bulging in [lobes] clumps: a tucked-in foot, a
/// full middle and a rounded crown.
List<NtRing> _bushRings(
  _Tones t,
  double w,
  double d,
  double h,
  int lobes, {
  double lobe = 0.12,
}) {
  NtRing ring(double y, double r, int c, double turn, double rough) => NtRing(
    y * h,
    r * w / 2,
    c,
    rz: r * d / 2,
    turn: turn,
    rough: rough,
    lift: rough * 0.3 * h,
    lobes: lobes,
    lobe: lobe,
    tex: _leafTex,
  );
  return [
    ring(0, 0.76, t.dark, 0, 0.03),
    ring(0.2, 0.96, t.mid, 0.5, 0.05),
    ring(0.48, 1, t.mid, 0, 0.06),
    ring(0.74, 0.84, t.light, 0.5, 0.06),
    ring(0.92, 0.47, t.light, 0, 0.05),
  ];
}

/// A round bush, 1.3 m across and 1 m tall.
void _bushRound(ShapeKit k) => _build(
  k,
  (n) => n.skin(
    _bushRings(_shrub, 1.2, 1.2, 1, 3),
    10,
    seed: 2,
    apex: 1.0,
    m: 0.8,
    smooth: true,
  ),
);

/// A wide bush in clumps, 1.9 m by 1.3 m, 0.8 m tall.
void _bushWide(ShapeKit k) => _build(
  k,
  (n) => n.skin(
    _bushRings(_shrub, 1.66, 1.16, 0.8, 4),
    12,
    seed: 6,
    apex: 0.82,
    m: 0.8,
    smooth: true,
  ),
);

/// A run of clipped hedge, 1 m long (runs stand end to end), 0.55 m
/// deep, 1 m tall.
void _hedge(ShapeKit k) => _build(k, (n) {
  const t = _shrub;
  // (Its end faces at x = ±0.5 exactly.)
  final r = 0.5 / math.pow(math.sin(3 * math.pi / 8), 0.4);
  NtRing ring(double y, double scale, int c, {double lift = 0}) => NtRing(
    y,
    r * scale,
    c,
    rz: 0.28 * scale,
    turn: 0.5,
    square: 0.8,
    lift: lift,
    tex: _leafTex,
  );
  n.skin(
    [
      ring(0, 1, t.dark),
      ring(0.3, 1, t.mid, lift: 0.07),
      ring(0.88, 1, t.light, lift: 0.03),
      ring(1.0, 0.86, t.light, lift: 0.015),
    ],
    8,
    seed: 4,
    apex: 1.02,
    m: 0.6,
  );
});

/// A berry bush, 0.9 m across and 1.25 m tall, bunches of berries
/// sitting on its leaves.
void _bushBerry(ShapeKit k) => _build(k, (n) {
  const sides = 9, seed = 9;
  final rings = _bushRings(_summer, 0.82, 0.82, 1.25, 0);
  n.skin(rings, sides, seed: seed, apex: 1.24, m: 0.8, smooth: true);
  // (A bunch in the middle of a facet, by how it faces: each berry a
  // small ball resting on the leaves, just clear of them so the two
  // never cut into each other.)
  for (final (b, (i, j)) in const [
    (1, 0),
    (1, 3),
    (1, 6),
    (2, 2),
    (2, 5),
    (2, 8),
  ].indexed) {
    final l0 = NtKit.point(rings, sides, seed, i, j);
    final l1 = NtKit.point(rings, sides, seed, i, j + 1);
    final h0 = NtKit.point(rings, sides, seed, i + 1, j);
    final h1 = NtKit.point(rings, sides, seed, i + 1, j + 1);
    final mid = (l0 + l1 + h0 + h1) / 4;
    var out = (l1 - l0).cross(h1 - l0).normalized();
    if (out.dot(Vector3(mid.x, 0, mid.z)) < 0) out = -out;
    final along = (l1 - l0).normalized(), up = (h0 - l0).normalized();
    final bunch = b % 3 == 1
        ? const [(-0.05, 0.025), (0.05, 0.035), (0.0, -0.05)]
        : const [(-0.045, 0.0), (0.045, -0.02)];
    for (final (bi, (x, y)) in bunch.indexed) {
      n.bud(
        mid + along * x + up * y + out * 0.05,
        out,
        0.045,
        0.045,
        0.04,
        4,
        _berry,
        turn: bi * 0.5 + b,
        smooth: true,
      );
    }
  }
});

/// A cone shrub, 1.7 m.
void _bushCone(ShapeKit k) => _build(k, (n) {
  const t = _cypress;
  NtRing ring(double y, double r, int c, double turn) =>
      NtRing(y, r, c, turn: turn, rough: 0.06, tex: _needleTex);
  n.skin(
    [
      ring(0, 0.38, t.dark, 0),
      ring(0.3, 0.5, t.mid, 0.5),
      ring(0.75, 0.42, t.mid, 1),
      ring(1.2, 0.24, t.light, 1.5),
      ring(1.7, 0, t.light, 1.5),
    ],
    6,
    seed: 15,
    m: 0.8,
  );
});

// ================================================================= rocks

NtRing _rock(
  double y,
  double r,
  int c, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double turn = 0,
  double rough = 0.14,
  double lift = 0,
  String tex = _rockTex,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  cz: cz,
  turn: turn,
  rough: rough,
  lift: lift,
  tex: tex,
);

/// A stone, 0.6 m across.
void _rockSmall(ShapeKit k) => _build(k, (n) {
  const t = _stone;
  n.skin(
    [
      _rock(0, 0.3, t.dark, rz: 0.24),
      _rock(0.13, 0.3, t.mid, rz: 0.23, turn: 0.5, rough: 0.17),
      _rock(0.23, 0.17, t.light, rz: 0.13, rough: 0.2),
    ],
    5,
    seed: 21,
    apex: 0.28,
  );
});

/// A boulder, 1.1 m across and 0.8 m tall.
void _rockBoulder(ShapeKit k) => _build(k, (n) {
  const t = _stone;
  n.skin(
    [
      _rock(0, 0.5, t.dark, rz: 0.42, rough: 0.1),
      _rock(0.3, 0.57, t.mid, rz: 0.47, turn: 0.5, lift: 0.05),
      _rock(0.62, 0.36, t.light, rz: 0.3, cx: 0.04, rough: 0.17, lift: 0.04),
    ],
    6,
    seed: 23,
    apex: 0.79,
  );
});

/// A flat slab, 1.4 m by 1 m, 0.36 m tall.
void _rockFlat(ShapeKit k) => _build(k, (n) {
  const t = _stone;
  n.skin(
    [
      _rock(0, 0.68, t.dark, rz: 0.48, rough: 0.09),
      _rock(0.2, 0.7, t.mid, rz: 0.5, turn: 0.5, rough: 0.11),
      _rock(0.33, 0.52, t.light, rz: 0.35, rough: 0.11, lift: 0.015),
    ],
    7,
    seed: 25,
    apex: 0.36,
  );
});

/// A standing stone, leaning, 1.7 m.
void _rockTall(ShapeKit k) => _build(k, (n) {
  const t = _stone;
  n.skin(
    [
      _rock(0, 0.4, t.dark, rz: 0.32, rough: 0.09),
      _rock(0.55, 0.38, t.mid, rz: 0.28, cx: 0.03, turn: 0.4, rough: 0.11),
      _rock(1.2, 0.28, t.mid, rz: 0.2, cx: 0.08, turn: 0.8, rough: 0.11),
      _rock(1.58, 0.14, t.light, rz: 0.1, cx: 0.12, turn: 1.0),
    ],
    5,
    seed: 27,
    apex: 1.72,
  );
});

/// Three rocks side by side, 1.3 m across.
void _rockPile(ShapeKit k) => _build(k, (n) {
  const t = _stone;
  n.skin(
    [
      _rock(0, 0.36, t.dark, cx: -0.28, cz: -0.08, rough: 0.1),
      _rock(0.24, 0.38, t.mid, cx: -0.28, cz: -0.08, turn: 0.5, rough: 0.1),
      _rock(0.46, 0.22, t.light, cx: -0.25, cz: -0.08),
    ],
    5,
    seed: 29,
    apex: 0.56,
  );
  n.skin(
    [
      _rock(0, 0.26, t.dark, cx: 0.5, cz: 0.02, rough: 0.1),
      _rock(0.2, 0.2, t.light, cx: 0.5, cz: 0.02, turn: 0.5, rough: 0.12),
    ],
    5,
    seed: 31,
    apex: 0.32,
  );
  n.skin(
    [
      _rock(0, 0.2, t.dark, cx: 0.15, cz: 0.5, rough: 0.1),
      _rock(0.12, 0.16, t.mid, cx: 0.15, cz: 0.5, turn: 0.5, rough: 0.12),
    ],
    5,
    seed: 33,
    apex: 0.2,
  );
});

/// A boulder with moss over its top, 1.2 m across and 0.85 m tall.
void _rockMossy(ShapeKit k) => _build(k, (n) {
  const t = _stone;
  n.skin(
    [
      _rock(0, 0.55, t.dark, rz: 0.5, rough: 0.1),
      _rock(0.28, 0.62, t.mid, rz: 0.55, turn: 0.5),
      _rock(0.55, 0.47, _moss, rz: 0.42, lift: 0.05, tex: _leafTex),
      _rock(0.73, 0.25, _mossLight, rz: 0.22, turn: 0.5, tex: _leafTex),
    ],
    6,
    seed: 35,
    apex: 0.84,
  );
});

// ================================================================= grass

/// A blade standing at ([x], [z]), [h] tall and [r] thick at its root,
/// its tip [lean] metres out towards [a] (radians round +y); in two
/// tones with a bend when [bent] (else all in [high]).
void _bladeAt(
  NtKit n,
  double x,
  double z,
  double a,
  double h,
  double lean,
  double r,
  int low,
  int high, {
  bool bent = false,
}) {
  final dx = math.sin(a) * lean, dz = math.cos(a) * lean;
  final turn = a / (2 * math.pi / 3);
  n.skin([
    NtRing(0, r, bent ? low : high, cx: x, cz: z, turn: turn),
    if (bent)
      NtRing(
        h * 0.55,
        r * 0.62,
        high,
        cx: x + dx * 0.3,
        cz: z + dz * 0.3,
        turn: turn,
      ),
    NtRing(h, 0, high, cx: x + dx, cz: z + dz, turn: turn),
  ], 3);
}

/// A tuft of [count] blades round one in the middle at ([x], [z]):
/// their roots [ring] out, [h] tall or less, leaning out up to [lean].
void _tuft(
  NtKit n,
  double x,
  double z,
  int count,
  double ring,
  double h,
  double lean,
  double r,
  _Tones t, {
  bool bent = false,
  int seed = 0,
}) {
  _bladeAt(n, x, z, seed * 1.3, h, lean * 0.15, r, t.mid, t.light, bent: bent);
  for (var i = 0; i < count; i++) {
    final a = i * 2 * math.pi / count + seed * 0.7;
    final vary = ((i * 7 + seed * 3) % 5) / 4;
    _bladeAt(
      n,
      x + math.sin(a) * ring,
      z + math.cos(a) * ring,
      a,
      h * (0.62 + 0.3 * vary),
      lean * (0.65 + 0.35 * (1 - vary)),
      r,
      i.isEven ? t.dark : t.mid,
      i.isEven ? t.mid : t.light,
      bent: bent,
    );
  }
}

/// A grass tuft, 0.32 m.
void _grassTuft(ShapeKit k) =>
    _build(k, (n) => _tuft(n, 0, 0, 6, 0.065, 0.32, 0.16, 0.03, _blade));

/// Tall grass, 0.95 m, its blades bending out.
void _grassTall(ShapeKit k) => _build(
  k,
  (n) => _tuft(n, 0, 0, 6, 0.1, 0.95, 0.42, 0.04, _blade, bent: true, seed: 2),
);

/// A low patch of four small tufts, 0.9 m across.
void _grassPatch(ShapeKit k) => _build(k, (n) {
  for (final (i, (x, z)) in const [
    (-0.24, -0.2),
    (0.26, -0.12),
    (-0.08, 0.28),
    (0.3, 0.3),
  ].indexed) {
    _tuft(n, x, z, 3, 0.062, 0.2 + i * 0.02, 0.1, 0.028, _blade, seed: i + 1);
  }
});

/// Reeds: four stalks with seed heads among three leaves, 1.6 m.
void _reeds(ShapeKit k) => _build(k, (n) {
  const t = _blade;
  for (final (i, (x, z, h)) in const [
    (0.0, 0.0, 1.5),
    (0.13, 0.06, 1.25),
    (-0.1, 0.1, 1.38),
    (-0.03, -0.14, 1.12),
  ].indexed) {
    final a = i * 1.7 + 0.4;
    final tx = x + math.sin(a) * 0.05 * h, tz = z + math.cos(a) * 0.05 * h;
    n.skin([
      NtRing(0, 0.016, t.dark, cx: x, cz: z, turn: i * 0.3),
      NtRing(h - 0.11, 0.008, t.mid, cx: tx, cz: tz, turn: i * 0.3),
    ], 3);
    n.bud(
      Vector3(tx, h, tz),
      Vector3(0, 1, 0),
      0.036,
      0.1,
      0.11,
      3,
      _reedHead,
      turn: i * 0.4,
    );
  }
  for (final (i, (x, z)) in const [
    (0.1, -0.1),
    (-0.14, -0.04),
    (0.04, 0.16),
  ].indexed) {
    final a = math.atan2(x, z);
    _bladeAt(
      n,
      x,
      z,
      a,
      0.85 - i * 0.12,
      0.3,
      0.03,
      t.dark,
      t.light,
      bent: true,
    );
  }
});

/// A fern: six arching fronds, 1.5 m across and 0.4 m tall.
void _fern(ShapeKit k) => _build(k, (n) {
  const t = _blade;
  for (var i = 0; i < 6; i++) {
    final a = i * 2 * math.pi / 6 + 0.3;
    final dir = Vector3(math.sin(a), 0, math.cos(a));
    final side = Vector3(dir.z, 0, -dir.x);
    final long = i.isEven ? 1.0 : 0.8, up = i.isEven ? 1.0 : 1.25;
    Vector3 at(double r, double y) => dir * (r * long) + Vector3(0, y * up, 0);
    n.strip(
      [at(0.04, 0.02), at(0.28, 0.3), at(0.6, 0.3), at(0.86, 0.08)],
      const [0.018, 0.13, 0.11, 0],
      side,
      i.isEven ? t.mid : t.light,
      tex: _frondTex,
      m: 0.3,
    );
  }
});

// =============================================================== flowers

const _tulip = 0xFFE8443C, _tulipUnder = 0xFFB22C4C;
const _daisy = 0xFFF6F0E0, _daisyUnder = 0xFFD6C6DA, _daisyEye = 0xFFFFD648;
const _sun = 0xFFFFCA2C, _sunUnder = 0xFFE08C22, _sunEye = 0xFF6C3E28;
const _spike = 0xFF9C6EEA, _spikeUnder = 0xFF6E4ABA;
const _mound = 0xFFFF8CC2, _moundSecond = 0xFFFFF2DC;

/// A leaf from ([x], [z]) on the ground up and out towards [a], [long]
/// long and [wide] across.
void _leafAt(
  NtKit n,
  double x,
  double z,
  double a,
  double long,
  double wide,
  int c, {
  double y = 0,
  double rise = 1.6,
}) {
  final dir = Vector3(math.sin(a), 0, math.cos(a));
  final side = Vector3(dir.z, 0, -dir.x);
  Vector3 at(double r, double up) =>
      Vector3(x, y, z) + dir * (r * long) + Vector3(0, up * long * rise, 0);
  n.strip(
    [at(0.12, 0), at(0.55, 0.42), at(1, 0.62)],
    [wide * 0.3, wide, 0],
    side,
    c,
  );
}

/// Three tulips, 0.45 m.
void _tulips(ShapeKit k) => _build(k, (n) {
  for (final (i, (x, z, h)) in const [
    (0.0, 0.02, 0.4),
    (0.15, -0.09, 0.32),
    (-0.13, -0.07, 0.35),
  ].indexed) {
    // (Each leans, and spreads its leaves, away from the others.)
    final a = math.atan2(x - 0.007, z + 0.047);
    final tx = x + math.sin(a) * 0.03, tz = z + math.cos(a) * 0.03;
    n.skin([
      NtRing(0, 0.014, _stemDark, cx: x, cz: z),
      NtRing(h - 0.05, 0.007, _stem, cx: tx, cz: tz),
    ], 3);
    n.bud(
      Vector3(tx, h, tz),
      Vector3(0, 1, 0),
      0.05,
      0.1,
      0.04,
      5,
      _tulip,
      under: _tulipUnder,
      turn: i * 0.3,
    );
    _leafAt(n, x, z, a + 0.9, 0.17, 0.04, _stem);
    _leafAt(n, x, z, a - 0.9, 0.14, 0.035, _stemDark);
  }
});

/// A flower on a stem from ([x], [z]) to its face [h] up, leaning
/// [lean] out towards [a] and looking that way.
void _daisyAt(
  NtKit n,
  double x,
  double z,
  double a,
  double h,
  double lean,
  double r,
  int petals,
  int c,
  int under,
  int eye, {
  double thick = 0.014,
  double tilt = 0.25,
  double notch = 0.45,
  double eyeSize = 0.34,
}) {
  final dir = Vector3(math.sin(a), 0, math.cos(a));
  final axis = (Vector3(0, 1, 0) + dir * tilt).normalized();
  final face = Vector3(x, h, z) + dir * lean;
  const dish = 0.3;
  final back = face - axis * (r * dish);
  n.skin([
    NtRing(0, thick, _stem, cx: x, cz: z),
    NtRing(back.y, 0, _stem, cx: back.x, cz: back.z),
  ], 3);
  n.bloom(
    face,
    axis,
    r,
    petals,
    c,
    under,
    eye,
    dish: dish,
    notch: notch,
    eye: eyeSize,
    turn: a,
  );
}

/// Three daisies over a few leaves, 0.4 m.
void _daisies(ShapeKit k) => _build(k, (n) {
  for (final (i, (x, z, h)) in const [
    (0.0, 0.0, 0.38),
    (0.12, 0.1, 0.27),
    (-0.13, 0.06, 0.31),
  ].indexed) {
    _daisyAt(
      n,
      x,
      z,
      i * 2.2 + 0.3,
      h,
      0.05 + i * 0.02,
      0.075,
      5,
      _daisy,
      _daisyUnder,
      _daisyEye,
    );
  }
  for (final (i, a) in const [1.3, 3.4, 4.6].indexed) {
    _leafAt(
      n,
      math.sin(a) * 0.05,
      math.cos(a) * 0.05 - 0.06,
      a,
      0.13,
      0.03,
      i.isEven ? _stem : _stemDark,
      rise: 1.0,
    );
  }
});

/// A sunflower, 1.6 m, its head turned to the front.
void _sunflower(ShapeKit k) => _build(k, (n) {
  _daisyAt(
    n,
    0,
    -0.08,
    0,
    1.45,
    0.14,
    0.24,
    8,
    _sun,
    _sunUnder,
    _sunEye,
    thick: 0.035,
    tilt: 2.2,
    notch: 0.7,
    eyeSize: 0.52,
  );
  _leafAt(n, 0.03, -0.07, 1.5, 0.36, 0.11, _stem, y: 0.55, rise: 0.5);
  _leafAt(n, -0.03, -0.07, -1.7, 0.32, 0.1, _stemDark, y: 0.85, rise: 0.5);
});

/// Five flower spikes over a few leaves, 0.75 m.
void _flowerSpikes(ShapeKit k) => _build(k, (n) {
  for (final (i, (x, z, h)) in const [
    (0.0, 0.0, 0.62),
    (0.11, 0.05, 0.48),
    (-0.1, 0.07, 0.52),
    (0.04, -0.12, 0.44),
    (-0.08, -0.08, 0.38),
  ].indexed) {
    final a = i == 0 ? 0.0 : math.atan2(x, z);
    final lean = i == 0 ? 0.0 : 0.16;
    final tx = x + math.sin(a) * lean, tz = z + math.cos(a) * lean;
    final axis = Vector3(tx - x, h, tz - z).normalized();
    final foot = Vector3(tx, h, tz);
    n.skin([
      NtRing(0, 0.012, _stemDark, cx: x, cz: z, turn: i * 0.4),
      NtRing(h, 0, _stem, cx: tx, cz: tz, turn: i * 0.4),
    ], 3);
    n.bud(
      foot + axis * 0.07,
      axis,
      0.036,
      0.15,
      0.07,
      4,
      _spike,
      under: _spikeUnder,
      turn: i * 0.35,
    );
  }
  for (final (i, a) in const [0.8, 2.9, 4.9].indexed) {
    _leafAt(
      n,
      math.sin(a) * 0.17,
      math.cos(a) * 0.17,
      a,
      0.14,
      0.03,
      i.isEven ? _stem : _stemDark,
      rise: 0.9,
    );
  }
});

/// A low mound of leaves in flower, 0.85 m across.
void _flowerMound(ShapeKit k) => _build(k, (n) {
  const top = 0.21, sides = 7, seed = 41;
  final rings = [
    const NtRing(0, 0.42, _stemDark, rough: 0.06, tex: _leafTex),
    const NtRing(0.11, 0.38, _stem, turn: 0.5, rough: 0.08, tex: _leafTex),
  ];
  n.skin(rings, sides, seed: seed, apex: top, m: 0.6);
  // (A flower on each facet of its top, just off it.)
  final peak = Vector3(0, top, 0);
  for (var j = 0; j < sides; j++) {
    final a = NtKit.point(rings, sides, seed, 1, j);
    final b = NtKit.point(rings, sides, seed, 1, j + 1);
    final normal = (a - peak).cross(b - peak).normalized();
    n.bud(
      (peak + a * 1.3 + b * 1.3) / 3.6 + normal * 0.006,
      normal,
      0.055,
      0.03,
      0,
      4,
      j % 3 == 1 ? _moundSecond : _mound,
      turn: j * 0.3,
    );
  }
});

// ============================================================= catalogue

/// The outdoors' plants and rocks, in the order of the picture grid.
/// Every nature piece's second look: the owner's photo grain for its
/// leaves, needles, bark and stone (nature_photos.dart; its own look the
/// painted one).
const _photoLook = RoomTags(swap: 'Photo');

/// The same on a plant drawn with no leaf, bark or stone the photo grain
/// goes on.
const _photoAlike = RoomTags(swap: 'Photo', swapAlike: true);

final natureObjects = <RoomObjectType>[
  RoomObjectType(
    'ntTreeRound',
    'Round tree',
    'Trees',
    2,
    2,
    3.8,
    _treeRound,
    tags: _photoLook,
    crown: RoomCrown(-1.45, -1.47, 1.52, 1.44, 1.5),
  ),
  RoomObjectType(
    'ntTreeSpread',
    'Spreading tree',
    'Trees',
    2,
    2,
    3.6,
    _treeSpread,
    tags: _photoLook,
    crown: RoomCrown(-2.23, -2.02, 2.0, 2.28, 1.25),
  ),
  RoomObjectType(
    'ntTreeTall',
    'Tall tree',
    'Trees',
    2,
    2,
    5.6,
    _treeTall,
    tags: _photoLook,
    crown: RoomCrown(-1.09, -1.17, 1.12, 1.25, 1.65),
  ),
  RoomObjectType(
    'ntTreePine',
    'Pine',
    'Trees',
    2,
    2,
    4.7,
    _treePine,
    tags: _photoLook,
    crown: RoomCrown(-1.22, -1.08, 1.27, 1.15, 0.75),
  ),
  RoomObjectType(
    'ntTreeCypress',
    'Cypress',
    'Trees',
    2,
    2,
    4.9,
    _treeCypress,
    tags: _photoLook,
    crown: RoomCrown(-0.77, -0.73, 0.69, 0.68, 0.35),
  ),
  RoomObjectType(
    'ntTreePalm',
    'Palm',
    'Trees',
    2,
    2,
    4.9,
    _treePalm,
    tags: _photoLook,
    crown: RoomCrown(-1.4, -1.9, 2.69, 2.28, 3.6),
  ),
  RoomObjectType(
    'ntPalmTall',
    'Tall palm',
    'Trees',
    2,
    2,
    7.8,
    _palmTall,
    tags: _photoLook,
    crown: RoomCrown(-1.76, -1.96, 2.16, 1.96, 5.5),
  ),
  RoomObjectType(
    'ntPalmLean',
    'Leaning palm',
    'Trees',
    2,
    2,
    5.85,
    _palmLean,
    tags: _photoLook,
    crown: RoomCrown(0.69, -1.87, 4.34, 2.04, 4.4),
  ),
  RoomObjectType(
    'ntPalmTwin',
    'Twin palm',
    'Trees',
    2,
    2,
    5.3,
    _palmTwin,
    tags: _photoLook,
    crown: RoomCrown(-2.43, -1.4, 2.73, 2.01, 3.1),
  ),
  RoomObjectType(
    'ntBushRound',
    'Round bush',
    'Bushes',
    3,
    3,
    1.0,
    _bushRound,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntBushWide',
    'Wide bush',
    'Bushes',
    4,
    3,
    0.82,
    _bushWide,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntHedge',
    'Hedge',
    'Bushes',
    2,
    1,
    1.02,
    _hedge,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntBushBerry',
    'Berry bush',
    'Bushes',
    2,
    2,
    1.25,
    _bushBerry,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntBushCone',
    'Cone shrub',
    'Bushes',
    2,
    2,
    1.7,
    _bushCone,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntRockSmall',
    'Stone',
    'Rocks',
    1,
    1,
    0.28,
    _rockSmall,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntRockBoulder',
    'Boulder',
    'Rocks',
    2,
    2,
    0.8,
    _rockBoulder,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntRockFlat',
    'Flat rock',
    'Rocks',
    3,
    2,
    0.36,
    _rockFlat,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntRockTall',
    'Standing stone',
    'Rocks',
    2,
    2,
    1.72,
    _rockTall,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntRockPile',
    'Rock pile',
    'Rocks',
    3,
    3,
    0.56,
    _rockPile,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntRockMossy',
    'Mossy boulder',
    'Rocks',
    3,
    3,
    0.84,
    _rockMossy,
    tags: _photoLook,
  ),
  RoomObjectType(
    'ntGrassTuft',
    'Grass tuft',
    'Grass',
    1,
    1,
    0.32,
    _grassTuft,
    tags: _photoAlike,
  ),
  RoomObjectType(
    'ntGrassTall',
    'Tall grass',
    'Grass',
    2,
    2,
    0.95,
    _grassTall,
    tags: _photoAlike,
  ),
  RoomObjectType(
    'ntGrassPatch',
    'Grass patch',
    'Grass',
    2,
    2,
    0.26,
    _grassPatch,
    tags: _photoAlike,
  ),
  RoomObjectType(
    'ntReeds',
    'Reeds',
    'Grass',
    1,
    1,
    1.6,
    _reeds,
    tags: _photoAlike,
  ),
  RoomObjectType(
    'ntFern',
    'Fern',
    'Grass',
    3,
    3,
    0.4,
    _fern,
    tags: _photoAlike,
  ),
  RoomObjectType(
    'ntTulips',
    'Tulips',
    'Flowers',
    1,
    1,
    0.48,
    _tulips,
    tags: _photoAlike,
  ),
  RoomObjectType(
    'ntDaisies',
    'Daisies',
    'Flowers',
    1,
    1,
    0.42,
    _daisies,
    tags: _photoAlike,
  ),
  RoomObjectType(
    'ntSunflower',
    'Sunflower',
    'Flowers',
    1,
    1,
    1.62,
    _sunflower,
    tags: _photoAlike,
  ),
  RoomObjectType(
    'ntFlowerSpikes',
    'Flower spikes',
    'Flowers',
    1,
    1,
    0.78,
    _flowerSpikes,
    tags: _photoAlike,
  ),
  RoomObjectType(
    'ntFlowerMound',
    'Flowering mound',
    'Flowers',
    2,
    2,
    0.24,
    _flowerMound,
    tags: _photoLook,
  ),
];

// ============================================================ colourways

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// The family's colour slots: `body` the leaves, needles, stone or
/// petals (its three tones), `trim` the trunk or the stems and leaves
/// under a flower, `accent` coconuts, berries, moss, seed heads, a
/// flower's eye.
final natureSlots = <String, List<ColourSlot>>{
  'ntTreeRound': [
    ColourSlot('body', _all(_summer)),
    const ColourSlot('trim', [_bark, _barkDark]),
  ],
  'ntTreeSpread': [
    ColourSlot('body', _all(_blossom)),
    const ColourSlot('trim', [_plumBark, _plumBarkDark]),
  ],
  'ntTreeTall': [
    ColourSlot('body', _all(_gold)),
    const ColourSlot('trim', [_paleBark, _paleBarkDark]),
  ],
  'ntTreePine': [
    ColourSlot('body', _all(_pine)),
    const ColourSlot('trim', [_barkDark]),
  ],
  'ntTreeCypress': [
    ColourSlot('body', _all(_cypress)),
    const ColourSlot('trim', [_barkDark]),
  ],
  'ntTreePalm': const [
    ColourSlot('body', [_palmMid, _palmLight]),
    ColourSlot('trim', [_palmBark, _palmBarkDark]),
    ColourSlot('accent', [_coconut]),
  ],
  'ntPalmTall': const [
    ColourSlot('body', [_tallMid, _tallLight]),
    ColourSlot('trim', [_palmBark, _palmBarkDark]),
    ColourSlot('accent', [_skirt]),
  ],
  for (final id in const ['ntPalmLean', 'ntPalmTwin'])
    id: const [
      ColourSlot('body', [_palmMid, _palmLight]),
      ColourSlot('trim', [_palmBark, _palmBarkDark]),
      ColourSlot('accent', [_coconut]),
    ],
  'ntBushRound': [ColourSlot('body', _all(_shrub))],
  'ntBushWide': [ColourSlot('body', _all(_shrub))],
  'ntHedge': [ColourSlot('body', _all(_shrub))],
  'ntBushBerry': [
    ColourSlot('body', _all(_summer)),
    const ColourSlot('accent', [_berry]),
  ],
  'ntBushCone': [ColourSlot('body', _all(_cypress))],
  for (final id in const [
    'ntRockSmall',
    'ntRockBoulder',
    'ntRockFlat',
    'ntRockTall',
    'ntRockPile',
  ])
    id: [ColourSlot('body', _all(_stone))],
  'ntRockMossy': [
    ColourSlot('body', [_stone.mid, _stone.dark]),
    const ColourSlot('accent', [_moss, _mossLight]),
  ],
  for (final id in const ['ntGrassTuft', 'ntGrassTall', 'ntGrassPatch'])
    id: [ColourSlot('body', _all(_blade))],
  'ntReeds': [
    ColourSlot('body', _all(_blade)),
    const ColourSlot('accent', [_reedHead]),
  ],
  'ntFern': [
    ColourSlot('body', [_blade.mid, _blade.light]),
  ],
  'ntTulips': const [
    ColourSlot('body', [_tulip, _tulipUnder]),
    ColourSlot('trim', [_stem, _stemDark]),
  ],
  'ntDaisies': const [
    ColourSlot('body', [_daisy, _daisyUnder]),
    ColourSlot('trim', [_stem, _stemDark]),
    ColourSlot('accent', [_daisyEye]),
  ],
  'ntSunflower': const [
    ColourSlot('body', [_sun, _sunUnder]),
    ColourSlot('trim', [_stem, _stemDark]),
    ColourSlot('accent', [_sunEye]),
  ],
  'ntFlowerSpikes': const [
    ColourSlot('body', [_spike, _spikeUnder]),
    ColourSlot('trim', [_stem, _stemDark]),
  ],
  'ntFlowerMound': const [
    ColourSlot('body', [_mound]),
    ColourSlot('trim', [_stem, _stemDark]),
    ColourSlot('accent', [_moundSecond]),
  ],
  ...wastelandSlots,
  ...campSlots,
  ...villageSlots,
  ...adventureSlots,
  ...tavernSlots,
  ...hallSlots,
  ...shoreSlots,
  ...graveSlots,
  ...railSlots,
  ...labSlots,
  ...innSlots,
  ...schoolSlots,
  ...workshopSlots,
  ...rangeSlots,
  ...townSquareSlots,
  ...bunkerSlots,
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent},
);

List<RoomColourway> _leafWays({
  bool summer = true,
  bool blossom = true,
  bool gold = true,
}) => [
  if (summer) _way('summer', 'Summer green', _summer.mid, trim: _bark),
  _way('ember', 'Ember fall', 0xFFF27830, trim: 0xFF5C3A4A),
  if (blossom) _way('blossom', 'Blossom', _blossom.mid, trim: _plumBark),
  if (gold) _way('ginkgo', 'Ginkgo gold', _gold.mid, trim: _paleBark),
  _way('jacaranda', 'Jacaranda', 0xFF9C7CEA, trim: 0xFF6C5C5C),
];

final _needleWays = [
  _way('blueSpruce', 'Blue spruce', 0xFF4C8EB4, trim: 0xFF6C4C54),
  _way('goldLarch', 'Gold larch', 0xFFE4A232, trim: 0xFF7C4E3C),
  _way('frosted', 'Frosted mint', 0xFFA4D8CC, trim: 0xFF8C7C84),
  _way('midnight', 'Midnight indigo', 0xFF4450A0, trim: 0xFF3C3448),
];

final _bushWays = [
  _way('ember', 'Ember fall', 0xFFF27830),
  _way('azalea', 'Azalea', 0xFFEA4C9C),
  _way('hydrangea', 'Hydrangea', 0xFF7490EA),
  _way('goldTip', 'Gold tip', 0xFFE8C83C),
];

final _rockWays = [
  _way('sandstone', 'Sandstone', 0xFFDCAC6C),
  _way('slate', 'Blue slate', 0xFF5C72A0),
  _way('rose', 'Rose quartz', 0xFFD08094),
  _way('basalt', 'Basalt', 0xFF4C485C),
];

final _grassWays = [
  _way('straw', 'Dry straw', 0xFFE4C464),
  _way('plume', 'Pink plume', 0xFFF28CB6),
  _way('fescue', 'Blue fescue', 0xFF70B4CC),
  _way('rust', 'Rust', 0xFFDC743C),
];

/// The family's colourways after each one's own look: seasons and
/// garden varieties for the plants, kinds of stone for the rocks.
final natureColourways = <String, List<RoomColourway>>{
  'ntTreeRound': _leafWays(summer: false),
  'ntTreeSpread': _leafWays(blossom: false),
  'ntTreeTall': _leafWays(gold: false),
  'ntTreePine': _needleWays,
  'ntTreeCypress': _needleWays,
  'ntTreePalm': [
    _way('sunset', 'Sunset', 0xFFF28C3C, trim: 0xFF8C4C6C, accent: 0xFFFFD84A),
    _way('lagoon', 'Lagoon', 0xFF3CCCC4, trim: 0xFFE8D8C8, accent: 0xFFF08CB4),
    _way('neon', 'Neon', 0xFFEA6CAA, trim: 0xFF3C3448, accent: 0xFF9CFF4A),
    _way('dry', 'Dry season', 0xFFCCB454, trim: 0xFFB48C6C, accent: 0xFF6C4A30),
  ],
  'ntPalmTall': [
    _way(
      'miami',
      'Miami mint',
      0xFF5CE0C0,
      trim: 0xFFE8C8B0,
      accent: 0xFFF0A0C8,
    ),
    _way(
      'strip',
      'Sunset strip',
      0xFFF2783C,
      trim: 0xFF5C3A5C,
      accent: 0xFFFFD45C,
    ),
    _way(
      'midnight',
      'Midnight',
      0xFF3C5CC8,
      trim: 0xFF2C2838,
      accent: 0xFF9C7CEA,
    ),
    _way('dry', 'Dry season', 0xFFC8B05C, trim: 0xFFA88A6A, accent: 0xFF8C6A44),
  ],
  'ntPalmLean': [
    _way('lagoon', 'Lagoon', 0xFF3CCCC4, trim: 0xFFE8D8C8, accent: 0xFFF08CB4),
    _way('sunset', 'Sunset', 0xFFF28C3C, trim: 0xFF8C4C6C, accent: 0xFFFFD84A),
    _way(
      'bubblegum',
      'Bubblegum',
      0xFFFF8CC8,
      trim: 0xFFF2E6D8,
      accent: 0xFF5CD8F0,
    ),
    _way('dry', 'Dry season', 0xFFCCB454, trim: 0xFFB48C6C, accent: 0xFF6C4A30),
  ],
  'ntPalmTwin': [
    _way('lime', 'Lime', 0xFFA8F04C, trim: 0xFF6C4C3C, accent: 0xFFFF6C3C),
    _way(
      'grape',
      'Grape soda',
      0xFF9C6CE8,
      trim: 0xFFE8D8C8,
      accent: 0xFF3CE0B0,
    ),
    _way('sunset', 'Sunset', 0xFFF28C3C, trim: 0xFF8C4C6C, accent: 0xFFFFD84A),
    _way('dry', 'Dry season', 0xFFCCB454, trim: 0xFFB48C6C, accent: 0xFF6C4A30),
  ],
  'ntBushRound': _bushWays,
  'ntBushWide': _bushWays,
  'ntHedge': _bushWays,
  'ntBushBerry': [
    _way('blueberry', 'Blueberry', 0xFF58B078, accent: 0xFF5460D0),
    _way('ember', 'Ember fall', 0xFFF27830, accent: 0xFFFFE06C),
    _way('snowberry', 'Snowberry', 0xFF3C8C8C, accent: 0xFFF6F0E0),
    _way('goldTip', 'Gold tip', 0xFFE8C83C, accent: 0xFFEA4C9C),
  ],
  'ntBushCone': _needleWays.map((w) => _way(w.id, w.label, w.swatch)).toList(),
  for (final id in const [
    'ntRockSmall',
    'ntRockBoulder',
    'ntRockFlat',
    'ntRockTall',
    'ntRockPile',
  ])
    id: _rockWays,
  'ntRockMossy': [
    _way('sandstone', 'Sandstone', 0xFFDCAC6C, accent: 0xFFE4C454),
    _way('slate', 'Blue slate', 0xFF5C72A0, accent: 0xFF3CCCA4),
    _way('rose', 'Rose quartz', 0xFFD08094, accent: 0xFF9CD84C),
    _way('basalt', 'Basalt', 0xFF4C485C, accent: 0xFFF28C3C),
  ],
  for (final id in const [
    'ntGrassTuft',
    'ntGrassTall',
    'ntGrassPatch',
    'ntFern',
  ])
    id: _grassWays,
  'ntReeds': [
    _way('straw', 'Dry straw', 0xFFE4C464, accent: 0xFF5C3C2C),
    _way('plume', 'Pink plume', 0xFFF28CB6, accent: 0xFFF6F0E0),
    _way('fescue', 'Blue fescue', 0xFF70B4CC, accent: 0xFFE8C83C),
    _way('rust', 'Rust', 0xFFDC743C, accent: 0xFF3C2C34),
  ],
  'ntTulips': [
    _way('sunshine', 'Sunshine', 0xFFFFD84A, trim: 0xFF3C9C7C),
    _way('candy', 'Candy pink', 0xFFFF8CC2, trim: 0xFF5CB44C),
    _way('violet', 'Violet', 0xFF8C5CE8, trim: 0xFF4CA48C),
    _way('cream', 'Cream', 0xFFF6F0E0, trim: 0xFF5C9C4C),
  ],
  'ntDaisies': [
    _way('cosmos', 'Cosmos', 0xFFFF7CBA, trim: 0xFF62B048, accent: 0xFFFFE06C),
    _way('sky', 'Sky blue', 0xFF70C8F0, trim: 0xFF3C9C7C, accent: 0xFFF6F0E0),
    _way(
      'tangerine',
      'Tangerine',
      0xFFFF8C2C,
      trim: 0xFF5CB44C,
      accent: 0xFF6C3C2C,
    ),
    _way('lilac', 'Lilac', 0xFFB48CE8, trim: 0xFF4CA48C, accent: 0xFFFFD84A),
  ],
  'ntSunflower': [
    _way(
      'velvet',
      'Red velvet',
      0xFFCC343C,
      trim: 0xFF4C9C5C,
      accent: 0xFF3C2424,
    ),
    _way(
      'lemon',
      'Lemon ice',
      0xFFFFF27C,
      trim: 0xFF5CB44C,
      accent: 0xFF8C9C3C,
    ),
    _way('peach', 'Peach', 0xFFF8A47C, trim: 0xFF3C9C7C, accent: 0xFF7C3C5C),
    _way(
      'moon',
      'Moonflower',
      0xFFE8E4F8,
      trim: 0xFF4CA48C,
      accent: 0xFF5C4C8C,
    ),
  ],
  'ntFlowerSpikes': [
    _way('foxglove', 'Foxglove pink', 0xFFF26CAA, trim: 0xFF62B048),
    _way('salvia', 'Salvia blue', 0xFF4C9CE8, trim: 0xFF3C9C7C),
    _way('butter', 'Butter', 0xFFF8E070, trim: 0xFF5CB44C),
    _way('coral', 'Coral', 0xFFFF6C4C, trim: 0xFF4CA48C),
  ],
  'ntFlowerMound': [
    _way('sunny', 'Sunny', 0xFFFFD84A, trim: 0xFF62B048, accent: 0xFFFF8C2C),
    _way('ocean', 'Ocean', 0xFF4C9CE8, trim: 0xFF3C9C7C, accent: 0xFFB8ECF0),
    _way('grape', 'Grape', 0xFF8C5CE8, trim: 0xFF5CB44C, accent: 0xFFFF8CC2),
    _way('snow', 'Snow', 0xFFF6F0E0, trim: 0xFF4CA48C, accent: 0xFFFFD84A),
  ],
  ...wastelandColourways,
  ...campColourways,
  ...villageColourways,
  ...adventureColourways,
  ...tavernColourways,
  ...hallColourways,
  ...shoreColourways,
  ...graveColourways,
  ...railColourways,
  ...labColourways,
  ...innColourways,
  ...schoolColourways,
  ...workshopColourways,
  ...rangeColourways,
  ...townSquareColourways,
  ...bunkerColourways,
};
