/// Food for kitchens, dining rooms, restaurants and food courts: a few
/// plain models ([foodObjects]) from the owner's photos (Japanese
/// family-restaurant hamburg plates, set meals, bento, donburi, noodles,
/// burgers and home cooking). Each model's options are its looks (what
/// is on it: the topping, the filling, the noodles; [foodLookNames],
/// state `alt` / `look`) and its colourway, which turns the dish, tray
/// or glass another colour and keeps the food ([foodSlots],
/// [foodColourways]: colourways.dart reads them). A look is not only a
/// picture: its pieces are its own ([ShapePart.inLooks]).
///
/// - A hamburg steak plate on a round wooden plate with rice and a
///   cabbage salad: glazed, a fried egg, pineapple rings, cheese sticks,
///   curry, a breaded menchi katsu, or glazed on a white plate with
///   broccoli and carrots.
/// - A set-meal tray: a black tray with a rice bowl, miso soup and a
///   sauce dish, and tonkatsu on a wire rack with cabbage, or tempura on
///   paper.
/// - Miso soup in a lacquer bowl.
/// - A donburi bowl: gyudon with pickled ginger, or tendon.
/// - A noodle bowl: ramen (egg, chashu, nori), soba in broth, or zaru
///   soba on a bamboo tray.
/// - A bento in a black partitioned tray: makunouchi, or sushi rolls
///   with teriyaki.
/// - A burger: cheeseburger, bacon and egg, a fried filling with tartar,
///   or a hot dog.
/// - A fast-food tray: paper, a drink with a straw, and fries or onion
///   rings.
/// - A wooden bowl: cheese fries, or fried chicken and fries on paper
///   with ketchup and mayo.
/// - Cheese toast on a lace doily on a wooden plate, a boiled egg in a
///   cup.
/// - A drink: a glass of beer, iced coffee in a footed glass, or a
///   paper cup with a straw. The glass is clear (its tint the colourway).
/// - A steel mixing bowl: the hamburg mix (mince, egg, crumbs, onion,
///   milk), or minced pork.
/// - A frying pan: patties under a glass lid, onions, or a sauce.
/// - An open menu of food photos (the swap: its other pages). No words.
///
/// True sizes; each stands on y = 0 with its bottom left out, pieces on
/// pieces touch and never cut into each other (docs/MODEL_RULES.md). No
/// words, logos or marks anywhere.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agTop;
import 'bake_geo.dart';
import 'catalogue.dart';
import 'low_detail.dart';
import 'colourways.dart';

// ---------------------------------------------------------------- colours

/// The dishes (their colourways' slots).
const _wood = 0xFFA65A2C, _tray = 0xFF26262A, _lacquer = 0xFF2A1E1E;
const _donBowl = 0xFFEEEAE0, _noodleBowl = 0xFFF2EEE6, _bento = 0xFF1E1E22;
const _ffTray = 0xFFF2C21E, _glass = 0xFFD8ECE8, _steel = 0xFFC4C8CC;
const _pan = 0xFF2A2A2E;

/// Each piece's colour and picture (null: plain), by key.
const _looks = <String, (int, String?)>{
  'wood': (_wood, 'fd_wood'),
  'tray': (_tray, 'fd_lacquer'),
  'lacquer': (_lacquer, 'fd_lacquer'),
  'donBowl': (_donBowl, 'fd_lacquer'),
  'noodleBowl': (_noodleBowl, 'fd_lacquer'),
  'bento': (_bento, 'fd_lacquer'),
  'ffTray': (_ffTray, 'fd_lacquer'),
  'glass': (_glass, null),
  'steel': (_steel, 'bk_metal'),
  'pan': (_pan, 'fd_lacquer'),
  'china': (0xFFF6F4EE, 'fd_lacquer'),
  'blackPlate': (0xFF323034, 'fd_lacquer'),
  'paper': (0xFFF2EADA, 'bk_paper'),
  'zaru': (0xFFB0302A, 'fd_lacquer'),
  'slats': (0xFFD8B070, 'fd_slats'),
  'menuEdge': (0xFF3A2A22, null),
  // The hamburg plate.
  'glazeTop': (0xFF6A2A1A, 'fd_glaze'),
  'pattyTop': (0xFF8A5434, 'fd_patty'),
  'pattySide': (0xFF6A3C24, 'fd_pattySide'),
  'curryTop': (0xFF8A5020, 'fd_curry'),
  'curry': (0xFF8A5020, 'fd_curry'),
  'rice': (0xFFF8F6F0, 'fd_rice'),
  'riceSesame': (0xFFF8F6F0, 'fd_riceSesame'),
  'salad': (0xFFFFFFFF, 'fd_salad'),
  'mayo': (0xFFF6EEC8, 'fd_gloss'),
  'tomato': (0xFFE02A20, 'fd_shine'),
  'stem': (0xFF3A7A2A, null),
  'eggWhite': (0xFFFCFAF2, 'fd_eggWhite'),
  'yolk': (0xFFF4A020, 'fd_shine'),
  'pineapple': (0xFFF6D048, 'fd_pineapple'),
  'pineSide': (0xFFE8B830, null),
  'cheeseStick': (0xFFF4D274, 'bk_cheese'),
  'katsu': (0xFFD08838, 'bk_panko'),
  'katsuCut': (0xFFF2E2D2, null),
  'broccoli': (0xFF4A8A30, 'fd_broccoli'),
  'carrot': (0xFFF0822C, 'fd_shine'),
  'sauce': (0xFF5A2414, 'fd_gloss'),
  // The set meals, bowls and bento.
  'miso': (0xFFFFFFFF, 'fd_miso'),
  'rack': (0xFFD0D4D8, 'fd_rack'),
  'batter': (0xFFE8B464, 'fd_batter'),
  'shrimpTail': (0xFFE8502C, null),
  'beef': (0xFF7A4630, 'fd_beef'),
  'onionSlice': (0xFFEEDC9A, 'fd_gloss'),
  'ginger': (0xFFE8404E, 'fd_ginger'),
  'gingerPink': (0xFFF2A4B6, 'fd_ginger'),
  'broth': (0xFFD0A86A, 'fd_broth'),
  'sobaBroth': (0xFF9A6430, 'fd_broth'),
  'ramen': (0xFFF2DA8A, 'fd_noodles'),
  'soba': (0xFFB8A488, 'fd_noodles'),
  'chashu': (0xFFFFFFFF, 'fd_chashu'),
  'chashuSide': (0xFF9A5632, null),
  'eggHalf': (0xFFF8F2E6, 'fd_shine'),
  'eggCut': (0xFFFFFFFF, 'fd_eggCut'),
  'nori': (0xFF26301E, 'fd_nori'),
  'scallion': (0xFF8CC860, 'fd_onion'),
  'kamaboko': (0xFFFFFFFF, 'fd_kamaboko'),
  'karaage': (0xFFB86A2A, 'fd_batter'),
  'salmon': (0xFFFFFFFF, 'fd_salmon'),
  'salmonSkin': (0xFF8A8A88, null),
  'tamago': (0xFFF2CC48, 'fd_tamago'),
  'umeboshi': (0xFFB8283A, 'fd_shine'),
  'pickle': (0xFFF0A0B4, 'fd_ginger'),
  'lotus': (0xFFEEE4CC, null),
  'teriyaki': (0xFFFFFFFF, 'fd_teriyaki'),
  'teriSide': (0xFF5A2C14, null),
  'maki': (0xFFFFFFFF, 'fd_maki'),
  'lettuce': (0xFF7AB848, 'fd_lettuce'),
  // Burgers and fast food.
  'bunTop': (0xFFD08838, 'bk_crustTop'),
  'bunSide': (0xFFE0A050, 'bk_crust'),
  'bunCut': (0xFFF0D8A8, 'bk_crumb'),
  'cheeseSlice': (0xFFF4C030, 'fd_gloss'),
  'bacon': (0xFFFFFFFF, 'fd_bacon'),
  'tartar': (0xFFF4F0DC, 'fd_onion'),
  'sausage': (0xFFA8442A, 'fd_gloss'),
  'mustard': (0xFFE8B820, null),
  'ketchup': (0xFFC8201A, 'fd_gloss'),
  'fry': (0xFFF2DCA0, 'fd_fry'),
  'friesCheese': (0xFFF0A828, 'fd_gloss'),
  'cheeseSauce': (0xFFF4B030, 'fd_gloss'),
  'onionRing': (0xFFD89A48, 'fd_batter'),
  'cup': (0xFFF6F4F0, 'fd_lacquer'),
  'cupBand': (0xFFD83A30, null),
  'straw': (0xFF303034, null),
  // Toast, drinks, the bowl and the pan.
  'lace': (0xFFF8F6F0, 'fd_lace'),
  'toastTop': (0xFFF0C468, 'bk_cheese'),
  'crust': (0xFFC07A34, 'bk_crust'),
  'boiledEgg': (0xFFFFFCF6, 'fd_shine'),
  'beer': (0xFFE8A82A, 'fd_beer'),
  'foam': (0xFFF8F4E8, 'fd_foam'),
  'coffee': (0xFF3A2014, 'fd_beer'),
  'coffeeTop': (0xFF4A2A1A, 'fd_coffeeTop'),
  'mixBase': (0xFFFFFFFF, 'fd_mixBase'),
  'mince': (0xFFC0404A, 'fd_mince'),
  'pork': (0xFFE8A0A4, 'fd_mince'),
  'crumbs': (0xFFE8D6A6, 'bk_panko'),
  'onion': (0xFFF2EEDC, 'fd_onion'),
  'panFloor': (0xFF2E2E32, 'fd_panFloor'),
  'panSauce': (0xFF6A3018, 'fd_sauce'),
  'onionBits': (0xFFEAE0C0, 'fd_onion'),
  'knob': (0xFF1E1E20, 'fd_lacquer'),
  'rim': (0xFFB8BCC2, 'bk_metal'),
};

// ---------------------------------------------------------------- the kit

/// A model's pieces, each set in the looks it shows in (null: all).
class _Kit {
  final _sets = <(Set<int>?, BkParts)>[];

  /// A new set of pieces shown in [looks] (null: every look).
  BkParts on([Set<int>? looks]) {
    final p = BkParts();
    _sets.add((looks, p));
    return p;
  }

  void emit(ShapeKit k) {
    for (final (looks, p) in _sets) {
      for (final e in p.geo.entries) {
        if (e.value.tris.isEmpty) continue;
        final (c, tex) = _looks[e.key]!;
        k.mesh(
          e.value.build(Matrix4.identity()),
          c,
          group: e.key == 'glass' ? 'clear' : 'body',
          tex: tex,
          map: tex == null ? null : const TexMap.mesh(),
          inLooks: looks,
        );
      }
    }
  }
}

typedef _H = double Function(double x, double z);

/// The height of [under]'s pieces over each spot (at least [floor]),
/// plus [lift]: for things lying on them.
_H _on(List<BkParts> under, {double floor = 0, double lift = 0.0008}) =>
    (x, z) {
      var h = floor;
      for (final p in under) {
        for (final g in p.geo.values) {
          h = math.max(h, bkHeightAt(g, x, z));
        }
      }
      return h + lift;
    };

/// The radius of a profile [pts] ((r, y), y in order either way) at
/// height [y].
double _rAt(List<(double, double)> pts, double y) {
  for (var i = 0; i + 1 < pts.length; i++) {
    final (r0, y0) = pts[i];
    final (r1, y1) = pts[i + 1];
    if ((y - y0) * (y - y1) <= 0 && y0 != y1) {
      return r0 + (r1 - r0) * (y - y0) / (y1 - y0);
    }
  }
  return pts.last.$1;
}

/// A lathe round the y axis through ([cx], [cz]): [prof] of (r, y)
/// walked with the seen side on its outside (up the outside, over the
/// rim, down the inside; a top walked inward). Pictures: once over it
/// from above ([planarR]), else tiled [rep] metres a repeat.
void _spin(
  BkParts p,
  String key,
  List<(double, double)> prof, {
  int seg = 24,
  double? planarR,
  double rep = 0.04,
  double cx = 0,
  double cz = 0,
  double y0 = 0,
  double sx = 1,
  double sz = 1,
}) {
  final g = p.of(key);
  final rMax = prof.fold(0.0, (m, q) => math.max(m, q.$1));
  final around = math.max(1, (2 * math.pi * rMax / rep).round());
  final along = <double>[0];
  for (var i = 1; i < prof.length; i++) {
    final (ra, ya) = prof[i - 1];
    final (rb, yb) = prof[i];
    along.add(
      along.last + math.sqrt((rb - ra) * (rb - ra) + (yb - ya) * (yb - ya)),
    );
  }
  Vector3 at(double r, double y, double t) =>
      Vector3(cx + r * math.cos(t) * sx, y0 + y, cz + r * math.sin(t) * sz);
  AgP uv(double r, double y, double t, int i, double f) => planarR != null
      ? (
          (r * math.cos(t) / planarR + 1) / 2,
          (r * math.sin(t) / planarR + 1) / 2,
        )
      : (f * around, along[i] / rep);
  for (var i = 0; i + 1 < prof.length; i++) {
    final (r0, y0) = prof[i];
    final (r1, y1) = prof[i + 1];
    final nr = y1 - y0, ny = -(r1 - r0);
    if (nr == 0 && ny == 0) continue;
    for (var k = 0; k < seg; k++) {
      final f0 = k / seg, f1 = (k + 1) / seg;
      final t0 = 2 * math.pi * f0, t1 = 2 * math.pi * f1;
      final tm = (t0 + t1) / 2;
      final out = Vector3(nr * math.cos(tm) / sx, ny, nr * math.sin(tm) / sz);
      g.quad(
        at(r0, y0, t0),
        at(r0, y0, t1),
        at(r1, y1, t1),
        at(r1, y1, t0),
        uv(r0, y0, t0, i, f0),
        uv(r0, y0, t1, i, f1),
        uv(r1, y1, t1, i + 1, f1),
        uv(r1, y1, t0, i + 1, f0),
        out,
      );
    }
  }
}

/// A round profile: (scale, height fraction) from the floor to the top.
const _round = [
  (1.0, 0.0),
  (0.97, 0.35),
  (0.85, 0.65),
  (0.6, 0.88),
  (0.3, 0.98),
  (0.0, 1.0),
];

/// A patty's: steep sides, a flat top.
const _flat = [
  (1.0, 0.0),
  (1.02, 0.3),
  (0.97, 0.75),
  (0.8, 0.95),
  (0.45, 1.0),
  (0.0, 1.0),
];

/// A mound's (rice, a heap).
const _mound = [(1.0, 0.0), (0.9, 0.4), (0.7, 0.75), (0.4, 0.95), (0.0, 1.0)];

/// A dome [rx] × [rz] and [h] tall round ([cx], [cz]), turned [turn],
/// on [on] (else at [y0]), each ring nudged by up to [lump] its own way
/// ([sq] > 2: squarer). Its picture once over it from above, or tiled
/// [tile] metres a repeat (its walls round it); [side]: faces steeper
/// than 60° take that piece.
void _dome(
  BkParts p,
  String key,
  double cx,
  double cz,
  double rx,
  double rz,
  double h, {
  double y0 = 0,
  _H? on,
  List<(double, double)> prof = _round,
  double lump = 0,
  int seed = 1,
  int seg = 16,
  double turn = 0,
  double sq = 2,
  double? tile,
  String? side,
}) {
  final c = math.cos(turn), s = math.sin(turn);
  final rings = <List<Vector3>>[];
  for (final (j, (sc, f)) in prof.indexed) {
    rings.add([
      for (var i = 0; i < seg; i++)
        () {
          final t = 2 * math.pi * i / seg;
          final ct = math.cos(t), st = math.sin(t);
          final ex = ct.sign * math.pow(ct.abs(), 2 / sq);
          final ez = st.sign * math.pow(st.abs(), 2 / sq);
          final d = j == 0 || sc == 0 ? 0.0 : (bkRand(i, j, seed) - 0.5) * lump;
          final dy = j == 0 ? 0.0 : (bkRand(i, j, seed + 7) - 0.5) * lump / 3;
          final lx = ex * (rx * sc + d), lz = ez * (rz * sc + d);
          final x = cx + lx * c - lz * s, z = cz + lx * s + lz * c;
          return Vector3(x, (on?.call(x, z) ?? y0) + h * f + dy, z);
        }(),
    ]);
  }
  final base = bkBounds([for (final v in rings.first) (v.x, v.z)]);
  bkLoft3(
    p,
    rings,
    key: key,
    pick: side == null ? null : (mid, n) => n.y / n.length > 0.5 ? key : side,
    planarFrom: tile == null ? 0 : math.max(0, prof.length - 3),
    rep: tile ?? 0.03,
    fit: tile == null ? base : (0, 0, tile, tile),
  );
}

/// A slab [t] thick over outline [outline] (x, z), lying on [on] (else
/// at [y0]) and following it, its top edge bevelled. Its top's picture
/// once over [fit] (else the outline), or tiled [tile]; [side] (or
/// [pick]) for its walls; [bottom]: its underside too.
void _slab(
  BkParts p,
  String key,
  List<AgP> outline,
  double t, {
  double y0 = 0,
  _H? on,
  String? side,
  BkPick? pick,
  (double, double, double, double)? fit,
  double? tile,
  double bevel = 0.0006,
  bool bottom = false,
}) {
  final o = bkCcw(outline);
  final inset = bkOffset(o, -bevel);
  double b(AgP q) => on?.call(q.$1, q.$2) ?? y0;
  bkLoft3(
    p,
    [
      [for (final q in o) Vector3(q.$1, b(q), q.$2)],
      [for (final q in o) Vector3(q.$1, b(q) + t * 0.75, q.$2)],
      [for (final (i, q) in inset.indexed) Vector3(q.$1, b(o[i]) + t, q.$2)],
    ],
    key: key,
    pick:
        pick ??
        (side == null ? null : (mid, n) => n.y / n.length > 0.5 ? key : side),
    planarFrom: 1,
    rep: tile ?? 0.02,
    fit: fit ?? (tile != null ? (0, 0, tile, tile) : bkBounds(o)),
    bottom: bottom,
  );
}

/// A layer of a burger: [r] out at each angle, [t] thick from [y0], its
/// underside shown where it reaches past [rUnder] (the layer below).
void _layer(
  BkParts p,
  String key,
  double Function(double t) r,
  double y0,
  double t, {
  double rUnder = 0,
  String? side,
  int seg = 24,
  double bevel = 0.0015,
}) {
  final out = bkRing(seg, r);
  if (rUnder > 0) {
    final under = bkRing(seg, (_) => rUnder);
    for (var i = 0; i < seg; i++) {
      final j = (i + 1) % seg;
      final (ax, az) = under[i];
      final (bx, bz) = under[j];
      final (cx, cz) = out[j];
      final (dx, dz) = out[i];
      p
          .of(side ?? key)
          .quad(
            Vector3(ax, y0, az),
            Vector3(bx, y0, bz),
            Vector3(cx, y0, cz),
            Vector3(dx, y0, dz),
            (ax / 0.02, az / 0.02),
            (bx / 0.02, bz / 0.02),
            (cx / 0.02, cz / 0.02),
            (dx / 0.02, dz / 0.02),
            Vector3(0, -1, 0),
          );
    }
  }
  final inset = bkRing(seg, (a) => r(a) - bevel);
  bkLoft(
    p,
    [(out, y0), (out, y0 + t - bevel), (inset, y0 + t)],
    key: key,
    pick: side == null ? null : (mid, n) => n.y / n.length > 0.5 ? key : side,
    planarFrom: 1,
    fit: bkBounds(out),
  );
}

/// A ball of radius [r] (stretched [sy] up) resting on [y0] at
/// ([cx], [cz]).
void _ball(
  BkParts p,
  String key,
  double cx,
  double cz,
  double r, {
  double y0 = 0,
  double sy = 1,
  int seg = 12,
}) => _spin(
  p,
  key,
  [
    for (var i = 0; i <= 6; i++)
      () {
        final a = -math.pi / 2 + math.pi * i / 6;
        return (r * math.cos(a), r * sy * (1 + math.sin(a)));
      }(),
  ],
  seg: seg,
  planarR: r,
  cx: cx,
  cz: cz,
  y0: y0,
);

/// A lumpy round outline [r] across round ([cx], [cz]), [n] points.
List<AgP> _blob(
  double cx,
  double cz,
  double rx,
  double rz, {
  double lump = 0.15,
  int seed = 3,
  int n = 16,
  double turn = 0,
}) {
  final c = math.cos(turn), s = math.sin(turn);
  return [
    for (var i = 0; i < n; i++)
      () {
        final t = 2 * math.pi * i / n;
        final k = 1 + (bkRand(i, 0, seed) - 0.5) * lump;
        final lx = rx * k * math.cos(t), lz = rz * k * math.sin(t);
        return (cx + lx * c - lz * s, cz + lx * s + lz * c);
      }(),
  ];
}

/// A rounded rectangle (half [hx] × [hz], corners [r]) round ([cx],
/// [cz]), turned [turn].
List<AgP> _rr(
  double hx,
  double hz,
  double r, {
  double cx = 0,
  double cz = 0,
  double turn = 0,
  int n = 4,
}) {
  final c = math.cos(turn), s = math.sin(turn);
  final out = <AgP>[];
  for (final (qx, qz, a0) in [
    (hx - r, hz - r, 0.0),
    (-(hx - r), hz - r, math.pi / 2),
    (-(hx - r), -(hz - r), math.pi),
    (hx - r, -(hz - r), 1.5 * math.pi),
  ]) {
    for (var k = 0; k <= n; k++) {
      final a = a0 + math.pi / 2 * k / n;
      final lx = qx + r * math.cos(a), lz = qz + r * math.sin(a);
      out.add((cx + lx * c - lz * s, cz + lx * s + lz * c));
    }
  }
  return out;
}

/// [o]'s points pulled toward ([cx], [cz]) until each is [gap] outside
/// every ellipse of [keep] ((x, z, rx, rz)) and within [maxR] of the
/// middle.
List<AgP> _avoid(
  List<AgP> o,
  double cx,
  double cz,
  List<(double, double, double, double)> keep, {
  double gap = 0.003,
  double maxR = 1,
}) => [
  for (final (x0, z0) in o)
    () {
      var (x, z) = (x0, z0);
      for (var k = 0; k < 60; k++) {
        final clash =
            math.sqrt(x * x + z * z) > maxR ||
            keep.any((e) {
              final dx = (x - e.$1) / (e.$3 + gap);
              final dz = (z - e.$2) / (e.$4 + gap);
              return dx * dx + dz * dz < 1;
            });
        if (!clash) break;
        x = cx + (x - cx) * 0.95;
        z = cz + (z - cz) * 0.95;
      }
      return (x, z);
    }(),
];

/// A box [w] × [h] × [d] standing at ([x], [y], [z]), turned [turn].
void _box(
  BkParts p,
  String key,
  double w,
  double h,
  double d,
  double x,
  double y,
  double z, {
  double turn = 0,
  double rep = 0.02,
}) => bkBlock(
  p,
  w,
  h,
  d,
  key: key,
  rep: rep,
  m: Matrix4.translation(Vector3(x, y, z)) * Matrix4.rotationY(-turn),
);

// ------------------------------------------------------------ the dishes

/// The wooden plate's profile, 260 mm across, its floor at 8 mm.
const _plateProf = [
  (0.095, 0.0),
  (0.118, 0.012),
  (0.13, 0.022),
  (0.127, 0.026),
  (0.119, 0.022),
  (0.108, 0.013),
  (0.092, 0.008),
  (0.0, 0.008),
];

/// A bowl's outside up to its rim (r, y); its inside is [wall] in.
class _Bowl {
  _Bowl(this.outside, {this.wall = 0.004, required this.fill});
  final List<(double, double)> outside;
  final double wall, fill;

  double get top => outside.last.$2;
  double rIn(double y) => _rAt(outside, y) - wall;

  /// Its walls, rim and inside down to [fill].
  List<(double, double)> get prof {
    final (rt, h) = outside.last;
    return [
      ...outside,
      (rt - wall / 2, h + 0.001),
      for (var k = 0; k <= 4; k++)
        () {
          final y = h - 0.001 - (h - 0.001 - fill) * k / 4;
          return (rIn(y), y);
        }(),
    ];
  }

  void build(
    BkParts p,
    String key, {
    double cx = 0,
    double cz = 0,
    double y0 = 0,
  }) => _spin(p, key, prof, cx: cx, cz: cz, y0: y0, rep: 0.03);

  /// A flat surface (soup, a sauce) filling it at [fill].
  void surface(
    BkParts p,
    String key, {
    double cx = 0,
    double cz = 0,
    double y0 = 0,
    bool once = false,
  }) => _spin(
    p,
    key,
    [(rIn(fill), fill), (0, fill)],
    planarR: once ? rIn(fill) : null,
    rep: 0.03,
    cx: cx,
    cz: cz,
    y0: y0,
  );
}

/// A rice bowl (120 mm), a miso bowl (lacquer, 115 mm), a small sauce
/// dish (70 mm), a donburi bowl (150 mm), a ramen bowl (200 mm), a
/// sauce cup (48 mm).
final _riceBowl = _Bowl([
  (0.024, 0.0),
  (0.026, 0.008),
  (0.03, 0.01),
  (0.046, 0.03),
  (0.056, 0.048),
  (0.06, 0.06),
], fill: 0.048);
final _misoBowl = _Bowl([
  (0.026, 0.0),
  (0.027, 0.008),
  (0.032, 0.01),
  (0.048, 0.03),
  (0.055, 0.05),
  (0.057, 0.066),
], fill: 0.052);
final _sauceDish = _Bowl(
  [(0.022, 0.0), (0.024, 0.004), (0.032, 0.012), (0.035, 0.018)],
  wall: 0.003,
  fill: 0.01,
);
final _donBowl0 = _Bowl([
  (0.03, 0.0),
  (0.031, 0.01),
  (0.036, 0.012),
  (0.06, 0.04),
  (0.072, 0.06),
  (0.075, 0.072),
], fill: 0.058);
final _ramenBowl = _Bowl(
  [
    (0.035, 0.0),
    (0.036, 0.01),
    (0.042, 0.012),
    (0.075, 0.04),
    (0.094, 0.07),
    (0.1, 0.085),
  ],
  wall: 0.005,
  fill: 0.066,
);
final _sauceCup = _Bowl(
  [(0.017, 0.0), (0.018, 0.004), (0.022, 0.006), (0.024, 0.03)],
  wall: 0.003,
  fill: 0.024,
);

// ------------------------------------------------------------ the models

/// The hamburg plate: glazed (the original), a fried egg (the swap),
/// pineapple rings, cheese sticks, curry, menchi katsu, a white plate
/// with vegetables.
void _hamburg(ShapeKit k) {
  final f = _Kit();
  final wooden = {0, 1, 2, 3, 4, 5};
  final plate = f.on(wooden);
  _spin(plate, 'wood', _plateProf, seg: 28);
  // Rice to the right, salad at the back left, the patty front left.
  final sides = f.on(wooden);
  _dome(
    sides,
    'rice',
    0.048,
    -0.008,
    0.04,
    0.055,
    0.045,
    y0: 0.008,
    prof: _mound,
    lump: 0.004,
    seed: 11,
    tile: 0.03,
  );
  _dome(
    sides,
    'salad',
    -0.035,
    -0.05,
    0.042,
    0.032,
    0.03,
    y0: 0.008,
    prof: _mound,
    lump: 0.006,
    seed: 13,
    tile: 0.03,
  );
  final mayo = f.on(wooden);
  final onSalad = _on([sides]);
  _dome(
    mayo,
    'mayo',
    -0.035,
    -0.05,
    0.012,
    0.012,
    0.006,
    on: onSalad,
    seed: 15,
  );
  final top = _on([sides, mayo], lift: 0);
  final ty = top(-0.035, -0.05);
  final tom = f.on(wooden);
  _ball(tom, 'tomato', -0.035, -0.05, 0.009, y0: ty);
  _dome(
    tom,
    'stem',
    -0.035,
    -0.05,
    0.003,
    0.003,
    0.002,
    y0: ty + 0.018,
    seg: 6,
  );

  const px = -0.034, pz = 0.03, pt = 0.3;
  final floor = _on([plate]);
  // The patty, its glazed top (the original) or plain (egg, pineapple,
  // cheese).
  for (final (looks, topKey) in [
    ({0}, 'glazeTop'),
    ({1, 2, 3}, 'pattyTop'),
  ]) {
    _dome(
      f.on(looks),
      topKey,
      px,
      pz,
      0.048,
      0.036,
      0.022,
      on: floor,
      prof: _flat,
      lump: 0.002,
      seed: 17,
      turn: pt,
      side: 'pattySide',
    );
  }
  final patty = BkParts();
  _dome(
    patty,
    'p',
    px,
    pz,
    0.048,
    0.036,
    0.022,
    on: floor,
    prof: _flat,
    lump: 0.002,
    seed: 17,
    turn: pt,
  );
  final onPatty = _on([patty], lift: 0.001);
  AgP local(double x, double z) => (
    px + x * math.cos(pt) - z * math.sin(pt),
    pz + x * math.sin(pt) + z * math.cos(pt),
  );
  // A fried egg.
  final egg = f.on({1});
  final white = _blob(px + 0.003, pz, 0.03, 0.026, lump: 0.2, seed: 19, n: 20);
  _slab(egg, 'eggWhite', white, 0.0025, on: onPatty);
  final onWhite = _on([patty, egg], lift: 0);
  _dome(
    egg,
    'yolk',
    px + 0.004,
    pz,
    0.013,
    0.013,
    0.008,
    on: onWhite,
    seed: 21,
  );
  // Three pineapple half-rings side by side.
  final pine = f.on({2});
  for (final dx in [-0.024, 0.0, 0.024]) {
    final ring = <AgP>[
      for (var i = 0; i <= 8; i++)
        () {
          final a = -math.pi / 2 + math.pi * i / 8;
          return local(dx + 0.009 * math.cos(a), 0.02 * math.sin(a));
        }(),
      for (var i = 8; i >= 0; i--)
        () {
          final a = -math.pi / 2 + math.pi * i / 8;
          return local(dx + 0.0035 * math.cos(a), 0.008 * math.sin(a));
        }(),
    ];
    final (cx, cz) = local(dx, 0);
    _slab(
      pine,
      'pineapple',
      ring,
      0.007,
      on: onPatty,
      side: 'pineSide',
      fit: (cx - 0.02, cz - 0.02, 0.04, 0.04),
    );
  }
  // Two cheese sticks, a little apart.
  final cheese = f.on({3});
  for (final (dz, turn) in [(-0.009, 0.12), (0.009, -0.1)]) {
    final (cx, cz) = local(0, dz);
    _slab(
      cheese,
      'cheeseStick',
      _rr(0.03, 0.0055, 0.004, cx: cx, cz: cz, turn: pt + turn),
      0.009,
      on: onPatty,
    );
  }
  // Curry: a pool round the patty (clear of the rice and the salad), the
  // patty on it, its top under the curry.
  final pool = f.on({4});
  final poolOutline = _avoid(
    _blob(-0.03, 0.035, 0.07, 0.054, lump: 0.12, seed: 23, n: 24),
    -0.03,
    0.035,
    [(0.048, -0.008, 0.04, 0.055), (-0.035, -0.05, 0.042, 0.032)],
    gap: 0.005,
    maxR: 0.087,
  );
  _slab(pool, 'curry', poolOutline, 0.004, on: floor, tile: 0.03);
  _dome(
    pool,
    'curryTop',
    px,
    pz,
    0.048,
    0.036,
    0.022,
    y0: 0.0128,
    prof: _flat,
    lump: 0.002,
    seed: 17,
    turn: pt,
    side: 'pattySide',
  );
  // Menchi katsu: breaded, rounder and taller.
  _dome(
    f.on({5}),
    'katsu',
    px,
    pz,
    0.05,
    0.04,
    0.03,
    on: floor,
    prof: _round,
    lump: 0.003,
    seed: 25,
    turn: pt,
    tile: 0.025,
  );
  // The white plate: a domed glazed patty in its sauce, broccoli and
  // carrots.
  final china = f.on({6});
  _spin(china, 'china', _plateProf, seg: 28);
  const wx = 0.025, wz = -0.01;
  final greens = [(-0.05, -0.045, 0.022, 0.022), (-0.012, 0.062, 0.022, 0.022)];
  final carrots = [(-0.072, 0.012), (-0.06, 0.044)];
  _slab(
    china,
    'sauce',
    _avoid(_blob(wx, wz, 0.066, 0.06, lump: 0.15, seed: 27, n: 24), wx, wz, [
      ...greens,
      for (final (x, z) in carrots) (x, z, 0.016, 0.013),
    ], maxR: 0.087),
    0.003,
    y0: 0.008,
    tile: 0.03,
  );
  _dome(
    china,
    'glazeTop',
    wx,
    wz,
    0.045,
    0.042,
    0.036,
    y0: 0.0112,
    prof: _round,
    lump: 0.003,
    seed: 29,
  );
  for (final (i, (x, z, r, _)) in greens.indexed) {
    _dome(
      china,
      'broccoli',
      x,
      z,
      r,
      r,
      0.032,
      y0: 0.008,
      prof: _round,
      lump: 0.008,
      seed: 31 + i,
      tile: 0.03,
    );
  }
  for (final (i, (x, z)) in carrots.indexed) {
    _dome(
      china,
      'carrot',
      x,
      z,
      0.016,
      0.013,
      0.011,
      y0: 0.008,
      prof: _flat,
      seed: 35 + i,
      turn: 0.6 * i,
    );
  }
  f.emit(k);
}

/// The set-meal tray: a black tray (460 × 360 mm) with a rice bowl,
/// miso soup and a sauce dish, and tonkatsu on a rack with cabbage (the
/// original) or tempura on paper (the swap).
void _setTray(ShapeKit k) {
  final f = _Kit();
  final all = f.on();
  bkLoft(
    all,
    [
      (_rr(0.23, 0.18, 0.02), 0.0),
      (_rr(0.23, 0.18, 0.02), 0.016),
      (_rr(0.222, 0.172, 0.014), 0.018),
      (_rr(0.215, 0.165, 0.01), 0.006),
    ],
    key: 'tray',
    rep: 0.04,
    planarFrom: 3,
    fit: (0, 0, 0.04, 0.04),
  );
  const y = 0.006;
  _riceBowl.build(all, 'china', cx: -0.16, cz: -0.08, y0: y);
  _dome(
    all,
    'rice',
    -0.16,
    -0.08,
    _riceBowl.rIn(_riceBowl.fill),
    _riceBowl.rIn(_riceBowl.fill),
    0.022,
    y0: y + _riceBowl.fill,
    prof: _mound,
    lump: 0.003,
    seed: 41,
    tile: 0.03,
  );
  _misoBowl.build(all, 'lacquer', cx: 0.15, cz: 0.04, y0: y);
  _misoBowl.surface(all, 'miso', cx: 0.15, cz: 0.04, y0: y, once: true);
  _sauceDish.build(all, 'china', cx: 0.06, cz: -0.1, y0: y);
  _sauceDish.surface(all, 'sauce', cx: 0.06, cz: -0.1, y0: y);
  // Tonkatsu: a black plate, a wire rack, six slices, a heap of cabbage.
  const cx = -0.03, cz = 0.045;
  final katsu = f.on({0});
  _spin(
    katsu,
    'blackPlate',
    [
      (0.08, 0.0),
      (0.1, 0.012),
      (0.11, 0.02),
      (0.106, 0.021),
      (0.096, 0.012),
      (0.09, 0.006),
      (0.0, 0.006),
    ],
    cx: cx,
    cz: cz,
    y0: y,
    seg: 28,
  );
  const fy = y + 0.006;
  final rack = BkParts();
  _slab(
    rack,
    'rack',
    _blob(cx - 0.035, cz, 0.05, 0.05, lump: 0, n: 20),
    0.004,
    y0: fy,
    tile: 0.012,
  );
  katsu.addAll(rack);
  for (var i = 0; i < 5; i++) {
    final x = cx - 0.07 + i * 0.0175;
    _slab(
      katsu,
      'katsu',
      _rr(0.0078, 0.034, 0.003, cx: x, cz: cz + (i.isEven ? 0.002 : -0.002)),
      0.016,
      y0: fy + 0.004,
      tile: 0.025,
      pick: (mid, n) {
        final l = n.length;
        if (n.y / l > 0.5) return 'katsu';
        return (n.x / l).abs() > 0.7 ? 'katsuCut' : 'katsu';
      },
    );
  }
  _dome(
    katsu,
    'salad',
    cx + 0.055,
    cz,
    0.036,
    0.048,
    0.05,
    y0: fy,
    prof: _mound,
    lump: 0.008,
    seed: 43,
    tile: 0.03,
  );
  // Tempura: a square plate, paper, two prawns and three vegetables.
  final tem = f.on({1});
  const ux = -0.015, uz = 0.05;
  final sq = BkParts();
  bkLoft(
    sq,
    [
      (_rr(0.08, 0.08, 0.012, cx: ux, cz: uz), y),
      (_rr(0.09, 0.09, 0.014, cx: ux, cz: uz), y + 0.016),
      (_rr(0.086, 0.086, 0.012, cx: ux, cz: uz), y + 0.017),
      (_rr(0.076, 0.076, 0.01, cx: ux, cz: uz), y + 0.006),
    ],
    key: 'china',
    rep: 0.04,
    planarFrom: 3,
    fit: (0, 0, 0.04, 0.04),
  );
  tem.addAll(sq);
  final paper = BkParts();
  _slab(
    paper,
    'paper',
    _rr(0.062, 0.062, 0.004, cx: ux, cz: uz, turn: 0.3),
    0.0012,
    y0: y + 0.006,
    tile: 0.04,
  );
  tem.addAll(paper);
  final onPaper = _on([paper, sq]);
  for (final (i, (x, z)) in [(-0.025, 0.005), (0.005, -0.02)].indexed) {
    _dome(
      tem,
      'batter',
      ux + x * 0.9,
      uz + z * 0.9,
      0.045,
      0.012,
      0.018,
      on: onPaper,
      lump: 0.004,
      seed: 45 + i,
      turn: 0.9,
      tile: 0.03,
    );
    // (The tail at its far end, just past the batter.)
    final tx = ux + x * 0.9 - 0.054 * math.cos(0.9),
        tz = uz + z * 0.9 - 0.054 * math.sin(0.9);
    _dome(
      tem,
      'shrimpTail',
      tx,
      tz,
      0.006,
      0.008,
      0.012,
      on: onPaper,
      seg: 6,
      turn: 0.9,
    );
  }
  for (final (i, (x, z)) in [
    (0.05, 0.05),
    (-0.05, 0.04),
    (0.05, -0.05),
  ].indexed) {
    _dome(
      tem,
      'batter',
      ux + x * 0.9,
      uz + z * 0.9,
      0.022,
      0.018,
      0.012,
      on: onPaper,
      lump: 0.005,
      seed: 51 + i,
      turn: i * 0.7,
      tile: 0.03,
    );
  }
  f.emit(k);
}

/// Miso soup in a lacquer bowl.
void _miso(ShapeKit k) {
  final f = _Kit();
  final p = f.on();
  _misoBowl.build(p, 'lacquer');
  _misoBowl.surface(p, 'miso', once: true);
  f.emit(k);
}

/// The donburi bowl: gyudon with pickled ginger (the original), tendon
/// (the swap).
void _donburi(ShapeKit k) {
  final f = _Kit();
  final b = _donBowl0;
  final r = b.rIn(b.fill);
  _spin(f.on(), 'donBowl', b.prof, rep: 0.03);
  final beef = f.on({0});
  final heap = BkParts();
  _dome(
    heap,
    'beef',
    0,
    0,
    r,
    r,
    0.024,
    y0: b.fill,
    prof: _mound,
    lump: 0.006,
    seed: 61,
    tile: 0.03,
  );
  beef.addAll(heap);
  final onBeef = _on([heap]);
  for (final (x, z, t) in [
    (-0.03, 0.02, 0.4),
    (0.025, 0.03, -0.8),
    (0.01, -0.035, 1.6),
  ]) {
    _slab(
      beef,
      'onionSlice',
      [
        for (var j = 0; j <= 6; j++)
          () {
            final a = math.pi * j / 6;
            final lx = 0.016 * math.cos(a), lz = 0.006 * math.sin(a);
            return (
              x + lx * math.cos(t) - lz * math.sin(t),
              z + lx * math.sin(t) + lz * math.cos(t),
            );
          }(),
      ],
      0.002,
      on: onBeef,
      tile: 0.02,
    );
  }
  _dome(
    beef,
    'ginger',
    0.0,
    0.0,
    0.016,
    0.014,
    0.014,
    on: onBeef,
    lump: 0.005,
    seed: 63,
    tile: 0.02,
  );
  final ten = f.on({1});
  final rice = BkParts();
  _dome(
    rice,
    'rice',
    0,
    0,
    r,
    r,
    0.02,
    y0: b.fill,
    prof: _mound,
    lump: 0.003,
    seed: 65,
    tile: 0.03,
  );
  ten.addAll(rice);
  final onRice = _on([rice], lift: 0.001);
  for (final (i, (x, z, t, rx, rz)) in [
    (-0.018, -0.012, 0.6, 0.042, 0.012),
    (0.016, -0.026, 0.4, 0.036, 0.011),
    (0.0, 0.032, -0.3, 0.03, 0.02),
  ].indexed) {
    _dome(
      ten,
      'batter',
      x,
      z,
      rx,
      rz,
      0.018,
      on: onRice,
      lump: 0.005,
      seed: 67 + i,
      turn: t,
      tile: 0.03,
    );
  }
  f.emit(k);
}

/// The noodle bowl: ramen (the original), soba in broth (the swap),
/// zaru soba on a bamboo tray.
void _noodles(ShapeKit k) {
  final f = _Kit();
  final b = _ramenBowl;
  final bowl = f.on({0, 1});
  b.build(bowl, 'noodleBowl');
  // Ramen.
  final ramen = f.on({0});
  b.surface(ramen, 'broth');
  final y = b.fill + 0.0008;
  _slab(
    ramen,
    'ramen',
    _blob(-0.03, -0.01, 0.03, 0.03, seed: 71),
    0.004,
    y0: y,
    tile: 0.03,
  );
  for (final (i, x) in [-0.028, 0.017].indexed) {
    final o = _blob(x, 0.052, 0.021, 0.021, lump: 0.08, seed: 73 + i);
    _slab(
      ramen,
      'chashu',
      o,
      0.006,
      y0: y,
      side: 'chashuSide',
      fit: bkBounds(o),
    );
  }
  for (final (i, (x, z)) in [(0.034, -0.005), (0.063, 0.0)].indexed) {
    _dome(
      ramen,
      'eggCut',
      x,
      z,
      0.014,
      0.021,
      0.012,
      y0: y,
      prof: _flat,
      seed: 75 + i,
      side: 'eggHalf',
    );
  }
  _slab(
    ramen,
    'nori',
    _rr(0.025, 0.011, 0.001, cx: -0.01, cz: -0.055),
    0.0015,
    y0: y,
    tile: 0.02,
  );
  _dome(
    ramen,
    'scallion',
    0.03,
    -0.05,
    0.013,
    0.013,
    0.008,
    y0: y,
    lump: 0.004,
    seed: 77,
    tile: 0.02,
  );
  // Soba in broth.
  final soba = f.on({1});
  b.surface(soba, 'sobaBroth');
  final noodles = BkParts();
  _slab(
    noodles,
    'soba',
    _blob(0, 0, 0.055, 0.05, lump: 0.1, seed: 79, n: 20),
    0.005,
    y0: y,
    tile: 0.03,
  );
  soba.addAll(noodles);
  final onSoba = _on([noodles]);
  final kama = _blob(0.02, 0.018, 0.016, 0.012, lump: 0, seed: 81);
  _slab(
    soba,
    'kamaboko',
    kama,
    0.006,
    on: onSoba,
    fit: bkBounds(kama),
    side: 'china',
  );
  _dome(
    soba,
    'scallion',
    -0.018,
    -0.01,
    0.016,
    0.016,
    0.008,
    on: onSoba,
    lump: 0.004,
    seed: 83,
    tile: 0.02,
  );
  // Zaru soba: a red-rimmed round tray of slats, a heap of noodles.
  final zaru = f.on({2});
  _spin(zaru, 'zaru', [
    (0.1, 0.0),
    (0.11, 0.022),
    (0.106, 0.024),
    (0.1, 0.016),
  ], seg: 28);
  _spin(zaru, 'slats', [(0.1, 0.016), (0.0, 0.016)], seg: 28, rep: 0.04);
  _dome(
    zaru,
    'soba',
    0,
    0,
    0.07,
    0.064,
    0.034,
    y0: 0.016,
    prof: _mound,
    lump: 0.008,
    seed: 85,
    tile: 0.03,
  );
  f.emit(k);
}

/// The bento: a black tray (240 × 180 mm) of four compartments,
/// makunouchi (the original) or sushi rolls with teriyaki (the swap).
void _bentoBox(ShapeKit k) {
  final f = _Kit();
  final all = f.on();
  bkLoft(
    all,
    [
      (_rr(0.12, 0.09, 0.012), 0.0),
      (_rr(0.12, 0.09, 0.012), 0.035),
      (_rr(0.116, 0.086, 0.009), 0.035),
      (_rr(0.116, 0.086, 0.009), 0.006),
    ],
    key: 'bento',
    rep: 0.04,
    planarFrom: 3,
    fit: (0, 0, 0.04, 0.04),
  );
  const y = 0.006, dh = 0.026;
  _box(all, 'bento', 0.004, dh, 0.172, 0, y, 0);
  _box(all, 'bento', 0.114, dh, 0.004, -0.059, y, 0);
  _box(all, 'bento', 0.004, dh, 0.084, -0.058, y, 0.044);
  // Makunouchi.
  final m = f.on({0});
  final rice = BkParts();
  _slab(
    rice,
    'riceSesame',
    _rr(0.052, 0.081, 0.01, cx: 0.059),
    0.022,
    y0: y,
    tile: 0.03,
    side: 'rice',
  );
  m.addAll(rice);
  _dome(
    m,
    'umeboshi',
    0.06,
    -0.04,
    0.011,
    0.011,
    0.009,
    on: _on([rice]),
    seed: 91,
  );
  _dome(
    m,
    'karaage',
    -0.09,
    -0.045,
    0.02,
    0.022,
    0.022,
    y0: y,
    lump: 0.006,
    seed: 93,
    tile: 0.025,
  );
  _slab(
    m,
    'salmon',
    _rr(0.028, 0.018, 0.004, cx: -0.037, cz: -0.058, turn: 0.3),
    0.014,
    y0: y,
    side: 'salmonSkin',
    tile: 0.03,
  );
  _box(m, 'tamago', 0.04, 0.02, 0.02, -0.04, y, -0.016);
  _slab(
    m,
    'pickle',
    _blob(-0.088, 0.045, 0.02, 0.02, seed: 95),
    0.008,
    y0: y,
    tile: 0.02,
  );
  _dome(
    m,
    'carrot',
    -0.04,
    0.03,
    0.014,
    0.012,
    0.014,
    y0: y,
    prof: _flat,
    seed: 97,
  );
  final lotus = _blob(-0.02, 0.062, 0.016, 0.016, lump: 0);
  _slab(m, 'lotus', lotus, 0.008, y0: y);
  // Sushi rolls, ginger, a salad with tomatoes, teriyaki on rice.
  final s = f.on({1});
  final rice2 = BkParts();
  _slab(
    rice2,
    'rice',
    _rr(0.052, 0.081, 0.01, cx: 0.059),
    0.012,
    y0: y,
    tile: 0.03,
  );
  s.addAll(rice2);
  final teri = _blob(0.059, 0.0, 0.045, 0.068, lump: 0.08, seed: 99, n: 20);
  _slab(
    s,
    'teriyaki',
    teri,
    0.01,
    on: _on([rice2]),
    side: 'teriSide',
    fit: bkBounds(teri),
  );
  for (final x in [-0.09, -0.06, -0.03]) {
    _spin(
      s,
      'nori',
      [(0.014, 0.0), (0.014, 0.022)],
      cx: x,
      cz: -0.045,
      y0: y,
      seg: 12,
      rep: 0.03,
    );
    _spin(
      s,
      'maki',
      [(0.014, 0.022), (0.0, 0.022)],
      cx: x,
      cz: -0.045,
      y0: y,
      seg: 12,
      planarR: 0.014,
    );
  }
  _dome(
    s,
    'gingerPink',
    -0.088,
    0.045,
    0.018,
    0.018,
    0.012,
    y0: y,
    lump: 0.005,
    seed: 101,
    tile: 0.02,
  );
  _dome(
    s,
    'lettuce',
    -0.022,
    0.04,
    0.017,
    0.017,
    0.02,
    y0: y,
    lump: 0.006,
    seed: 103,
    tile: 0.03,
  );
  _ball(s, 'tomato', -0.043, 0.072, 0.009, y0: y);
  _ball(s, 'tomato', -0.044, 0.018, 0.009, y0: y);
  f.emit(k);
}

/// The burger: a cheeseburger (the original), bacon and egg (the swap),
/// a fried filling with tartar, a hot dog.
void _burger(ShapeKit k) {
  final f = _Kit();
  final buns = f.on({0, 1, 2});
  _spin(buns, 'bunSide', [
    (0.046, 0.0),
    (0.05, 0.008),
    (0.05, 0.017),
    (0.048, 0.02),
  ], rep: 0.03);
  _spin(
    buns,
    'bunCut',
    [(0.048, 0.02), (0.0, 0.02)],
    planarR: 0.048,
    rep: 0.03,
  );
  double ruffle(double t) => 0.056 + 0.004 * math.sin(t * 9);
  // (Each look's stack, bottom up: a key, its radius at each angle, its
  // thickness; then the top bun.)
  final stacks =
      <int, List<(String, double Function(double), double, String?)>>{
        0: [
          ('pattyTop', (_) => 0.049, 0.014, 'pattySide'),
          (
            'cheeseSlice',
            (t) => 0.05 + 0.006 * math.cos(4 * t).abs(),
            0.002,
            null,
          ),
          ('lettuce', ruffle, 0.004, null),
          ('tomato', (_) => 0.044, 0.006, null),
        ],
        1: [
          ('pattyTop', (_) => 0.049, 0.014, 'pattySide'),
          ('bacon', (t) => 0.054 + 0.006 * math.sin(t * 3), 0.004, null),
          ('eggWhite', (t) => 0.05 + 0.003 * math.sin(t * 5), 0.005, null),
          ('lettuce', ruffle, 0.004, null),
        ],
        2: [
          ('katsu', (_) => 0.054, 0.02, null),
          ('tartar', (t) => 0.046 + 0.004 * math.sin(t * 6), 0.006, null),
          ('lettuce', ruffle, 0.004, null),
        ],
      };
  for (final e in stacks.entries) {
    final p = f.on({e.key});
    var y = 0.0202, under = 0.048;
    for (final (key, r, t, side) in e.value) {
      _layer(p, key, r, y, t, rUnder: under, side: side);
      y += t + 0.0002;
      under =
          [for (var i = 0; i < 24; i++) r(2 * math.pi * i / 24)]
              .reduce(math.min) -
          0.0015;
    }
    _layer(p, 'bunCut', (_) => 0.052, y, 0.003, rUnder: under, side: 'bunCut');
    _dome(
      p,
      'bunTop',
      0,
      0,
      0.052,
      0.052,
      0.04,
      y0: y + 0.003,
      prof: _round,
      seg: 20,
      seed: 111,
      side: 'bunSide',
    );
  }
  // The hot dog: a long bun, a sausage on it, mustard and ketchup.
  final dog = f.on({3});
  final bun = BkParts();
  _dome(
    bun,
    'bunSide',
    0,
    0,
    0.085,
    0.032,
    0.03,
    prof: _flat,
    seg: 20,
    seed: 113,
    sq: 2.4,
    side: 'bunSide',
  );
  dog.addAll(bun);
  final sausage = BkParts();
  _dome(
    sausage,
    'sausage',
    0,
    0,
    0.08,
    0.012,
    0.02,
    on: _on([bun]),
    seg: 16,
    seed: 115,
  );
  dog.addAll(sausage);
  final onSausage = _on([sausage]);
  for (final (key, phase) in [('mustard', 0.0), ('ketchup', math.pi)]) {
    final line = <AgP>[];
    for (var i = 0; i <= 12; i++) {
      final x = -0.06 + 0.12 * i / 12;
      line.add((x, 0.004 * math.sin(i * 1.6 + phase) - 0.0015));
    }
    for (var i = 12; i >= 0; i--) {
      final x = -0.06 + 0.12 * i / 12;
      line.add((x, 0.004 * math.sin(i * 1.6 + phase) + 0.0015));
    }
    _slab(dog, key, line, 0.002, on: onSausage, bevel: 0.0003);
  }
  f.emit(k);
}

/// The fast-food tray (400 × 300 mm): paper, a drink with a straw, and
/// fries in a paper sleeve (the original) or onion rings (the swap).
void _fastTray(ShapeKit k) {
  final f = _Kit();
  final all = f.on();
  bkLoft(
    all,
    [
      (_rr(0.2, 0.15, 0.025), 0.0),
      (_rr(0.2, 0.15, 0.025), 0.014),
      (_rr(0.194, 0.144, 0.02), 0.016),
      (_rr(0.188, 0.138, 0.016), 0.006),
    ],
    key: 'ffTray',
    rep: 0.04,
    planarFrom: 3,
    fit: (0, 0, 0.04, 0.04),
  );
  final paper = BkParts();
  _slab(paper, 'paper', _rr(0.15, 0.11, 0.004), 0.0012, y0: 0.006, tile: 0.04);
  all.addAll(paper);
  const y = 0.0072;
  _cup(all, -0.1, -0.04, y);
  // Fries standing in a paper sleeve.
  final fries = f.on({0});
  bkLoft(
    fries,
    [
      (_rr(0.032, 0.016, 0.006, cx: 0.06, cz: -0.05), y),
      (_rr(0.042, 0.02, 0.006, cx: 0.06, cz: -0.05), y + 0.075),
      (_rr(0.0395, 0.0175, 0.005, cx: 0.06, cz: -0.05), y + 0.075),
      (_rr(0.034, 0.0155, 0.005, cx: 0.06, cz: -0.05), y + 0.045),
    ],
    key: 'cup',
    rep: 0.03,
  );
  for (var i = 0; i < 7; i++) {
    for (var j = 0; j < 2; j++) {
      final x = 0.06 - 0.03 + i * 0.01, z = -0.05 - 0.005 + j * 0.01;
      final h = 0.045 + bkRand(i, j, 121) * 0.04;
      _box(
        fries,
        'fry',
        0.0075,
        h,
        0.0075,
        x,
        y + 0.045,
        z,
        turn: (bkRand(i, j, 123) - 0.5) * 0.6,
      );
    }
  }
  // Onion rings lying on the paper.
  final rings = f.on({1});
  for (final (x, z) in [(0.03, -0.06), (0.1, -0.045), (0.065, 0.02)]) {
    _spin(
      rings,
      'onionRing',
      [
        for (var i = 0; i <= 10; i++)
          () {
            final a = -math.pi + 2 * math.pi * i / 10;
            return (0.026 + 0.009 * math.cos(a), 0.009 + 0.009 * math.sin(a));
          }(),
      ],
      cx: x,
      cz: z,
      y0: y,
      seg: 16,
      rep: 0.03,
    );
  }
  f.emit(k);
}

/// A paper cup (90 mm across the top, 150 tall) with a lid and a straw
/// at ([x], [z]) on [y].
void _cup(BkParts p, double x, double z, double y) {
  _spin(
    p,
    'cup',
    [(0.03, 0.0), (0.031, 0.002), (0.038, 0.07)],
    cx: x,
    cz: z,
    y0: y,
    rep: 0.03,
  );
  _spin(
    p,
    'cupBand',
    [(0.038, 0.07), (0.041, 0.11)],
    cx: x,
    cz: z,
    y0: y,
    rep: 0.03,
  );
  _spin(
    p,
    'cup',
    [
      (0.041, 0.11),
      (0.042, 0.14),
      (0.044, 0.142),
      (0.044, 0.147),
      (0.04, 0.15),
      (0.0, 0.15),
    ],
    cx: x,
    cz: z,
    y0: y,
    rep: 0.03,
  );
  _box(p, 'straw', 0.006, 0.09, 0.006, x + 0.012, y + 0.15, z + 0.008);
}

/// Fries in layers inside a round dish whose inside is [rIn] across at
/// each height: [layers] of them from [y0], each fry lying on fries
/// below (or the floor), clear of the others in its layer, of the dish's
/// wall and of [keep] (circles: x, z, r, top).
void _friesIn(
  BkParts p,
  double Function(double y) rIn,
  double y0,
  int layers,
  int seed, {
  List<(double, double, double, double)> keep = const [],
  double cheesy = 0,
}) {
  const fw = 0.0085, gap = 0.0003;
  // Each fry: middle, half length, angle.
  final below = <(double, double, double, double)>[];
  for (var l = 0; l < layers; l++) {
    final y = y0 + l * (fw + gap);
    final now = <(double, double, double, double)>[];
    for (var i = 0; i < 400 && now.length < 14 - l * 2; i++) {
      final r = rIn(y) - 0.004;
      final a = bkRand(i, l, seed) * 2 * math.pi;
      final d = math.sqrt(bkRand(i, l + 9, seed)) * r * 0.8;
      final x = d * math.cos(a), z = d * math.sin(a);
      final hl = 0.022 + bkRand(i, l + 19, seed) * 0.014;
      final t = l * 1.1 + (bkRand(i, l + 29, seed) - 0.5) * 1.2;
      final fry = (x, z, hl, t);
      final corners = _corners(fry, fw / 2);
      if (corners.any((c) => math.sqrt(c.$1 * c.$1 + c.$2 * c.$2) > r)) {
        continue;
      }
      if (now.any((o) => _hit(fry, o, fw / 2 + 0.0008))) continue;
      if (keep.any(
        (k) =>
            k.$4 > y &&
            corners.followedBy([(x, z)]).any((c) {
              final dx = c.$1 - k.$1, dz = c.$2 - k.$2;
              return math.sqrt(dx * dx + dz * dz) < k.$3 + 0.003;
            }),
      )) {
        continue;
      }
      if (l > 0 && !below.any((o) => _hit(fry, o, fw / 2 - 0.002))) continue;
      now.add(fry);
      final key = l >= layers - 2 && bkRand(i, l + 39, seed) < cheesy
          ? 'friesCheese'
          : 'fry';
      _box(p, key, hl * 2, fw, fw, x, y, z, turn: t);
    }
    below
      ..clear()
      ..addAll(now);
  }
}

List<AgP> _corners((double, double, double, double) f, double hw) {
  final (x, z, hl, t) = f;
  final c = math.cos(t), s = math.sin(t);
  return [
    for (final (u, v) in [(hl, hw), (-hl, hw), (-hl, -hw), (hl, -hw)])
      (x + u * c - v * s, z + u * s + v * c),
  ];
}

/// Whether two fries (each [hw] half wide) overlap: separating axes.
bool _hit(
  (double, double, double, double) a,
  (double, double, double, double) b,
  double hw,
) {
  final ca = _corners(a, hw), cb = _corners(b, hw);
  for (final t in [a.$4, b.$4]) {
    for (final (ax, az) in [
      (math.cos(t), math.sin(t)),
      (-math.sin(t), math.cos(t)),
    ]) {
      double lo(List<AgP> c) =>
          c.map((q) => q.$1 * ax + q.$2 * az).reduce(math.min);
      double hi(List<AgP> c) =>
          c.map((q) => q.$1 * ax + q.$2 * az).reduce(math.max);
      if (hi(ca) < lo(cb) || hi(cb) < lo(ca)) return false;
    }
  }
  return true;
}

/// The wooden bowl (180 mm): cheese fries (the original), or fried
/// chicken and fries on paper with ketchup and mayo (the swap).
void _friesBowl(ShapeKit k) {
  final f = _Kit();
  const outside = [
    (0.06, 0.0),
    (0.062, 0.004),
    (0.08, 0.02),
    (0.09, 0.045),
    (0.091, 0.05),
  ];
  final bowl = _Bowl(outside, wall: 0.005, fill: 0.012);
  bowl.build(f.on(), 'wood');
  final cheese = f.on({0});
  bowl.surface(cheese, 'cheeseSauce');
  _friesIn(cheese, bowl.rIn, 0.0122, 4, 131, cheesy: 0.55);
  final chicken = f.on({1});
  // (The paper: a liner 1.5 mm inside the bowl.)
  _spin(chicken, 'paper', [
    for (var i = 0; i <= 4; i++)
      () {
        final y = 0.046 - 0.0325 * i / 4;
        return (bowl.rIn(y) - 0.0015, y);
      }(),
    (0.0, 0.0135),
  ], rep: 0.04);
  const y = 0.0137;
  final cups = [(0.035, -0.028), (0.035, 0.028)];
  for (final (i, (x, z)) in cups.indexed) {
    _sauceCup.build(chicken, 'china', cx: x, cz: z, y0: y);
    _sauceCup.surface(
      chicken,
      i == 0 ? 'ketchup' : 'mayo',
      cx: x,
      cz: z,
      y0: y,
    );
  }
  final floor = _on([chicken], lift: 0.0008);
  final birds = [(-0.008, -0.055), (-0.008, 0.055), (-0.055, 0.0)];
  for (final (i, (x, z)) in birds.indexed) {
    _dome(
      chicken,
      'karaage',
      x,
      z,
      0.021,
      0.018,
      0.022,
      on: (x, z) => math.max(floor(x, z), y + 0.0008),
      lump: 0.007,
      seed: 133 + i,
      turn: i * 1.3,
      tile: 0.025,
    );
  }
  _friesIn(
    chicken,
    (yy) => bowl.rIn(yy) - 0.0015,
    y + 0.0002,
    2,
    137,
    keep: [
      for (final (x, z) in cups) (x, z, 0.024, 0.06),
      for (final (x, z) in birds) (x, z, 0.022, 0.06),
    ],
  );
  f.emit(k);
}

/// Cheese toast: two slices on a lace doily on a wooden plate, a boiled
/// egg in a cup.
void _toast(ShapeKit k) {
  final f = _Kit();
  final p = f.on();
  final plate = BkParts();
  _spin(plate, 'wood', _plateProf, seg: 28);
  p.addAll(plate);
  final doily = BkParts();
  final lace = _blob(0, 0, 0.085, 0.085, lump: 0, n: 24);
  _slab(doily, 'lace', lace, 0.0012, y0: 0.008, fit: bkBounds(lace));
  p.addAll(doily);
  final under = _on([plate, doily], lift: 0.0006);
  for (final (x, t) in [(-0.045, 0.15), (0.045, -0.15)]) {
    _slab(
      p,
      'toastTop',
      _rr(0.0375, 0.0325, 0.006, cx: x, cz: 0.03, turn: t),
      0.018,
      on: under,
      side: 'crust',
      tile: 0.04,
    );
  }
  const ex = 0.0, ez = -0.05, ey = 0.0094;
  final cup = _Bowl(
    [(0.014, 0.0), (0.015, 0.006), (0.02, 0.012), (0.026, 0.03)],
    wall: 0.003,
    fill: 0.012,
  );
  cup.build(p, 'china', cx: ex, cz: ez, y0: ey);
  // (The egg: its lower end down in the cup, clear of the walls.)
  _ball(p, 'boiledEgg', ex, ez, 0.02, y0: ey + 0.013, sy: 1.3);
  f.emit(k);
}

/// A drink: a glass of beer (the original), iced coffee in a footed
/// glass (the swap), a paper cup with a straw. The glasses are clear.
void _drink(ShapeKit k) {
  final f = _Kit();
  // Beer: a straight glass, 74 mm across, 150 tall (in low detail,
  // low_detail.dart: 8 sides, the beer in one ring).
  final lo = buildingLowDetail;
  final seg = lo ? 8 : 24, rings = lo ? 1 : 4;
  final beer = f.on({0});
  const pint = [(0.03, 0.0), (0.031, 0.003), (0.036, 0.14), (0.037, 0.15)];
  final pb = _Bowl(pint, wall: 0.003, fill: 0.012);
  _spin(beer, 'glass', [...pb.prof, (0.0, 0.012)], rep: 0.03, seg: seg);
  _spin(
    beer,
    'beer',
    [
      for (var i = 0; i <= rings; i++)
        (
          pb.rIn(0.0125 + 0.1075 * i / rings) - 0.0012,
          0.0125 + 0.1075 * i / rings,
        ),
    ],
    rep: 0.03,
    seg: seg,
  );
  _spin(
    beer,
    'foam',
    [
      (pb.rIn(0.12) - 0.0012, 0.12),
      if (!lo) (pb.rIn(0.138) - 0.0012, 0.138),
      (0.0, 0.14),
    ],
    rep: 0.03,
    seg: seg,
  );
  // Iced coffee: a footed glass, 84 mm across, 160 tall.
  final coffee = f.on({1});
  const outside = [
    (0.035, 0.0),
    (0.036, 0.004),
    (0.03, 0.007),
    (0.008, 0.012),
    (0.006, 0.04),
    (0.014, 0.05),
    (0.03, 0.08),
    (0.038, 0.12),
    (0.042, 0.16),
  ];
  final inside = [
    (0.039, 0.161),
    (0.038, 0.155),
    (0.034, 0.12),
    (0.026, 0.08),
    (0.012, 0.056),
    (0.0, 0.055),
  ];
  _spin(coffee, 'glass', [...outside, ...inside], rep: 0.03);
  double rC(double y) => _rAt(inside, y) - 0.0012;
  _spin(coffee, 'coffee', [
    for (var i = 0; i <= 4; i++)
      (rC(0.0558 + 0.0742 * i / 4), 0.0558 + 0.0742 * i / 4),
  ], rep: 0.03);
  _spin(coffee, 'coffeeTop', [
    (rC(0.13), 0.13),
    (0.0, 0.13),
  ], planarR: rC(0.13));
  // A paper cup with a straw.
  _cup(f.on({2}), 0, 0, 0);
  f.emit(k);
}

/// The steel mixing bowl (240 mm): the hamburg mix (the original), or
/// minced pork (the swap).
void _mixBowl(ShapeKit k) {
  final f = _Kit();
  const outside = [
    (0.06, 0.0),
    (0.062, 0.003),
    (0.09, 0.03),
    (0.115, 0.075),
    (0.12, 0.09),
  ];
  final bowl = _Bowl(outside, wall: 0.002, fill: 0.03);
  bowl.build(f.on(), 'steel');
  final mix = f.on({0});
  final base = BkParts();
  bowl.surface(base, 'mixBase', once: true);
  mix.addAll(base);
  const y = 0.0308;
  _dome(
    mix,
    'crumbs',
    -0.005,
    -0.058,
    0.035,
    0.02,
    0.02,
    y0: y,
    lump: 0.005,
    seed: 141,
    tile: 0.025,
  );
  _dome(
    mix,
    'mince',
    -0.01,
    0.0,
    0.03,
    0.03,
    0.025,
    y0: y,
    lump: 0.007,
    seed: 143,
    tile: 0.03,
  );
  _dome(
    mix,
    'mince',
    0.05,
    -0.025,
    0.02,
    0.02,
    0.02,
    y0: y,
    lump: 0.006,
    seed: 145,
    tile: 0.03,
  );
  _dome(
    mix,
    'onion',
    0.05,
    0.03,
    0.022,
    0.022,
    0.015,
    y0: y,
    lump: 0.005,
    seed: 147,
    tile: 0.03,
  );
  final egg = BkParts();
  _slab(
    egg,
    'eggWhite',
    _blob(-0.045, 0.04, 0.02, 0.02, lump: 0.2, seed: 149),
    0.003,
    y0: y,
    fit: (-0.065, 0.02, 0.04, 0.04),
  );
  mix.addAll(egg);
  _dome(
    mix,
    'yolk',
    -0.045,
    0.04,
    0.011,
    0.011,
    0.009,
    on: _on([egg], lift: 0),
    seed: 151,
  );
  final r = bowl.rIn(bowl.fill);
  _dome(
    f.on({1}),
    'pork',
    0,
    0,
    r,
    r,
    0.05,
    y0: bowl.fill,
    prof: _mound,
    lump: 0.01,
    seed: 153,
    tile: 0.03,
  );
  f.emit(k);
}

/// The frying pan (260 mm, a 160 mm handle): two patties under a glass
/// lid (the original), onions (the swap), a sauce.
void _fryingPan(ShapeKit k) {
  final f = _Kit();
  final all = f.on();
  const inner = [(0.124, 0.046), (0.1, 0.008), (0.097, 0.006)];
  _spin(
    all,
    'pan',
    [
      (0.1, 0.0),
      (0.102, 0.003),
      (0.125, 0.04),
      (0.13, 0.048),
      (0.127, 0.05),
      ...inner,
    ],
    seg: 28,
    rep: 0.04,
  );
  final floor = BkParts();
  _spin(
    floor,
    'panFloor',
    [(0.097, 0.006), (0.0, 0.006)],
    seg: 28,
    planarR: 0.097,
  );
  all.addAll(floor);
  // The handle, rising a little away from the pan.
  final h = BkParts();
  bkBlock(h, 0.16, 0.014, 0.026, key: 'knob', rep: 0.03);
  all.addAll(
    h,
    Matrix4.translation(Vector3(0.212, 0.034, 0)) * Matrix4.rotationZ(0.12),
  );
  // Patties under the lid.
  final lid = f.on({0});
  for (final (i, (x, z)) in [(-0.035, 0.022), (0.04, -0.025)].indexed) {
    _dome(
      lid,
      'pattyTop',
      x,
      z,
      0.04,
      0.032,
      0.02,
      y0: 0.0062,
      prof: _flat,
      lump: 0.002,
      seed: 161 + i,
      turn: i * 0.8,
      side: 'pattySide',
    );
  }
  _spin(
    lid,
    'rim',
    [(0.127, 0.0502), (0.132, 0.0502), (0.132, 0.056), (0.126, 0.058)],
    seg: 28,
    rep: 0.04,
  );
  _spin(lid, 'glass', [
    (0.126, 0.058),
    (0.1, 0.074),
    (0.06, 0.085),
    (0.0, 0.089),
  ], seg: 28);
  _spin(
    lid,
    'knob',
    [
      (0.008, 0.0886),
      (0.012, 0.095),
      (0.016, 0.1),
      (0.016, 0.104),
      (0.012, 0.106),
      (0.0, 0.107),
    ],
    seg: 12,
    rep: 0.03,
  );
  // Onions.
  _slab(
    f.on({1}),
    'onionBits',
    _blob(0.005, 0.0, 0.05, 0.042, lump: 0.25, seed: 163, n: 20),
    0.003,
    y0: 0.0062,
    tile: 0.03,
  );
  // A sauce filling the floor.
  _spin(
    f.on({2}),
    'panSauce',
    [(_rAt(inner, 0.014), 0.014), (0.0, 0.014)],
    seg: 28,
    rep: 0.03,
  );
  f.emit(k);
}

/// The open menu: two laminated pages 220 × 300 mm side by side, its
/// food photos the pictures (the swap: two more pages).
void _menu(ShapeKit k) {
  for (final (x, l, r) in [
    (-0.1115, 'fd_menuL1', 'fd_menuL2'),
    (0.1115, 'fd_menuR1', 'fd_menuR2'),
  ]) {
    final top = AgGeo();
    const w = 0.11, d = 0.15, t = 0.004;
    top.quad(
      Vector3(x - w, t, -d),
      Vector3(x + w, t, -d),
      Vector3(x + w, t, d),
      Vector3(x - w, t, d),
      (0, 0),
      (1, 0),
      (1, 1),
      (0, 1),
      Vector3(0, 1, 0),
    );
    k.mesh(
      top.build(Matrix4.identity()),
      0xFFFFFFFF,
      tex: l,
      alt: r,
      map: const TexMap.mesh(),
    );
    final edge = BkParts();
    final g = edge.of('menuEdge');
    for (final (ax, az, bx, bz, n) in [
      (-w, d, w, d, Vector3(0, 0, 1)),
      (w, d, w, -d, Vector3(1, 0, 0)),
      (w, -d, -w, -d, Vector3(0, 0, -1)),
      (-w, -d, -w, d, Vector3(-1, 0, 0)),
    ]) {
      g.quad(
        Vector3(x + ax, 0, az),
        Vector3(x + bx, 0, bz),
        Vector3(x + bx, t, bz),
        Vector3(x + ax, t, az),
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        n,
      );
    }
    k.mesh(g.build(Matrix4.identity()), _looks['menuEdge']!.$1);
  }
}

// ------------------------------------------------------------ catalogue

/// Each model's looks, in order: the original, the swap, then the more
/// looks (state `alt` / `look`).
const foodLookNames = <String, List<String>>{
  'fdHamburg': [
    'Glazed',
    'Fried egg',
    'Pineapple',
    'Cheese sticks',
    'Curry',
    'Menchi katsu',
    'White plate, vegetables',
  ],
  'fdSetTray': ['Tonkatsu', 'Tempura'],
  'fdMiso': [],
  'fdDonburi': ['Gyudon', 'Tendon'],
  'fdNoodles': ['Ramen', 'Soba in broth', 'Zaru soba'],
  'fdBento': ['Makunouchi', 'Sushi and teriyaki'],
  'fdBurger': ['Cheeseburger', 'Bacon and egg', 'Fried filling', 'Hot dog'],
  'fdFastTray': ['Fries', 'Onion rings'],
  'fdFries': ['Cheese fries', 'Fried chicken and fries'],
  'fdToast': [],
  'fdDrink': ['Beer', 'Iced coffee', 'Paper cup'],
  'fdMixBowl': ['Hamburg mix', 'Minced pork'],
  'fdPan': ['Patties, lid on', 'Onions', 'Sauce'],
  'fdMenu': ['Pages 1-2', 'Pages 3-4'],
};

RoomObjectType _type(String id, String label, void Function(ShapeKit k) f) {
  final names = foodLookNames[id]!;
  return RoomObjectType(
    id,
    label,
    'Small things',
    1,
    1,
    agTop(f),
    f,
    small: true,
    tags: RoomTags(
      swap: names.length > 1 ? names[1] : null,
      looks: names.length > 2 ? names.sublist(2) : null,
    ),
  );
}

/// The food.
final foodObjects = <RoomObjectType>[
  _type('fdHamburg', 'Hamburg steak plate', _hamburg),
  _type('fdSetTray', 'Set meal tray', _setTray),
  _type('fdMiso', 'Miso soup', _miso),
  _type('fdDonburi', 'Donburi bowl', _donburi),
  _type('fdNoodles', 'Noodle bowl', _noodles),
  _type('fdBento', 'Bento', _bentoBox),
  _type('fdBurger', 'Burger', _burger),
  _type('fdFastTray', 'Fast-food tray', _fastTray),
  _type('fdFries', 'Fries bowl', _friesBowl),
  _type('fdToast', 'Cheese toast plate', _toast),
  _type('fdDrink', 'Drink', _drink),
  _type('fdMixBowl', 'Mixing bowl', _mixBowl),
  _type('fdPan', 'Frying pan', _fryingPan),
  _type('fdMenu', 'Menu, open', _menu),
];

/// The dish, tray or glass each turns (the food keeps its colours).
final foodSlots = <String, List<ColourSlot>>{
  for (final t in foodObjects) t.id: const [],
  'fdHamburg': const [
    ColourSlot('body', [_wood]),
  ],
  'fdSetTray': const [
    ColourSlot('body', [_tray]),
  ],
  'fdMiso': const [
    ColourSlot('body', [_lacquer]),
  ],
  'fdDonburi': const [
    ColourSlot('body', [_donBowl]),
  ],
  'fdNoodles': const [
    ColourSlot('body', [_noodleBowl]),
  ],
  'fdBento': const [
    ColourSlot('body', [_bento]),
  ],
  'fdFastTray': const [
    ColourSlot('body', [_ffTray]),
  ],
  'fdFries': const [
    ColourSlot('body', [_wood]),
  ],
  'fdToast': const [
    ColourSlot('body', [_wood]),
  ],
  'fdDrink': const [
    ColourSlot('accent', [_glass]),
  ],
  'fdMixBowl': const [
    ColourSlot('metal', [_steel]),
  ],
  'fdPan': const [
    ColourSlot('body', [_pan]),
    ColourSlot('accent', [_glass]),
  ],
};

List<RoomColourway> _ways(String slot, List<(String, String, int)> ws) => [
  for (final (id, label, c) in ws) RoomColourway(id, label, colours: {slot: c}),
];

final _woodWays = _ways('body', [
  ('walnut', 'Dark walnut', 0xFF5A3420),
  ('birch', 'Pale birch', 0xFFE0C08A),
  ('redLacquer', 'Red lacquer', 0xFFB82A24),
  ('tealGlaze', 'Teal glaze', 0xFF2A8A8A),
]);

/// Their colourways.
final foodColourways = <String, List<RoomColourway>>{
  for (final t in foodObjects) t.id: const [],
  'fdHamburg': _woodWays,
  'fdFries': _woodWays,
  'fdToast': _woodWays,
  'fdSetTray': _ways('body', [
    ('vermilion', 'Vermilion', 0xFFC8382A),
    ('woodGrain', 'Wood brown', 0xFF8A5A34),
    ('jade', 'Jade', 0xFF3A8A6A),
    ('cream', 'Cream', 0xFFE8DCC0),
  ]),
  'fdMiso': _ways('body', [
    ('red', 'Red lacquer', 0xFFA82A24),
    ('wood', 'Wood', 0xFF9A6234),
    ('white', 'White china', 0xFFF0ECE2),
    ('indigo', 'Indigo', 0xFF2A3A6A),
  ]),
  'fdDonburi': _ways('body', [
    ('indigo', 'Indigo glaze', 0xFF34508A),
    ('celadon', 'Celadon', 0xFF9CC0A4),
    ('rust', 'Rust glaze', 0xFFA8502A),
    ('black', 'Black glaze', 0xFF2A2626),
  ]),
  'fdNoodles': _ways('body', [
    ('red', 'Red', 0xFFC8302A),
    ('navy', 'Navy', 0xFF24306A),
    ('black', 'Black', 0xFF26242A),
    ('mint', 'Mint', 0xFF9CD8C0),
  ]),
  'fdBento': _ways('body', [
    ('red', 'Red lacquer', 0xFFA82A24),
    ('pink', 'Bubblegum pink', 0xFFF08AB4),
    ('lime', 'Lime', 0xFF9CD040),
    ('sky', 'Sky blue', 0xFF60B0E8),
  ]),
  'fdFastTray': _ways('body', [
    ('red', 'Red', 0xFFD8302A),
    ('teal', 'Teal', 0xFF20A0A0),
    ('purple', 'Grape', 0xFF7A4AB0),
    ('orange', 'Orange', 0xFFF08A20),
  ]),
  'fdDrink': [
    for (final (id, label, c) in [
      ('blue', 'Blue glass', 0xFF8CC0F0),
      ('amber', 'Amber glass', 0xFFF0B060),
      ('pink', 'Pink glass', 0xFFF0A8C8),
      ('green', 'Green glass', 0xFF9CE09C),
    ])
      RoomColourway(id, label, colours: {'accent': c}),
  ],
  'fdMixBowl': _ways('metal', [
    ('copper', 'Copper', 0xFFC87850),
    ('white', 'White enamel', 0xFFF2F0EA),
    ('red', 'Red enamel', 0xFFC83030),
    ('mint', 'Mint enamel', 0xFFA0D8C0),
  ]),
  'fdPan': [
    for (final (id, label, pan, glass) in [
      ('red', 'Red pan, clear lid', 0xFFC83A2A, _glass),
      ('steel', 'Steel pan, blue lid', 0xFFB0B4BA, 0xFF8CC0F0),
      ('cream', 'Cream pan, amber lid', 0xFFE8DCC0, 0xFFF0B060),
      ('teal', 'Teal pan, smoke lid', 0xFF2A8A8A, 0xFF9A9AA4),
    ])
      RoomColourway(id, label, colours: {'body': pan, 'accent': glass}),
  ],
};
