import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../clear.dart';
import '../design.dart';
import '../fit.dart';
import '../mesh.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'armour_tops.dart' show armourShine;
import 'legwear.dart';

const _white = 0xFFFFFFFF, _black = 0xFF000000;

/// Armour for the legs (owner, 2026-12-17: armour is clothing): tassets
/// on a padded skirt over arming hose, as Bottoms. Plates hang from a
/// belt over the front and the sides of the thighs (the skirt of
/// `legwear.dart`, painted as plates over quilted cloth); the hose are
/// the legs below. With mail: a drop of mail at the front between the
/// side plates.
///
/// Channels: the plates (bottom), the hose and padding (bottomTrim), the
/// mail (bottomMetal).
enum _Kind { plates, mail, leatherMail }

/// Stiff, standing out from the hips, two thirds of the way to the knee
/// (long enough for the hip plates to hang well below a breastplate).
const _cut = SkirtCut(
  hemT: 0.7,
  flare: 1.34,
  mid: [(0.35, 0.5), (0.7, 0.85)],
  rows: 20,
  follow: 0.5,
  // (Three cloth bones: a lame each, two rings to a lame.)
  bones: 3,
);

List<LimbRing> _fit(BodyForm f) => skirtLegs(f, _cut);

int _cloth(FacetSpec s) => bottomTrimOf(s, 0xFF34343C);

/// Quilted padding at ([x], [y]): diamonds stitched in a darker line.
int _quilt(int c, double x, double y) {
  final a = (x + y) % 5, b = (x - y) % 5;
  if ((a + 5) % 5 < 0.5 || (b + 5) % 5 < 0.5) return mixColor(c, _black, 0.22);
  return c;
}

/// Mail at ([x], [y]): rows of rings, each row set half a ring along,
/// lit at their tops, dark through their middles.
int _mail(int m, double x, double y) {
  const rw = 1.3, rh = 0.95;
  final row = (y / rh).floor();
  final u = (x / rw + (row.isOdd ? 0.5 : 0)) % 1, v = (y / rh) % 1;
  final dx = u - 0.5, dy = v - 0.5;
  final r = math.sqrt(dx * dx + dy * dy);
  if (r < 0.2) return mixColor(m, _black, 0.5);
  if (r > 0.5) return mixColor(m, _black, 0.32);
  return dy < 0 ? mixColor(m, _white, 0.22) : mixColor(m, _black, 0.08);
}

/// Where the hip lames start down the skirt (0 its top, 1 its hem).
const _lames = [0.0, 1 / 3, 2 / 3];

/// Where the plates of [k] are across the skirt's picture [w] wide (from
/// the back's middle to the front's): the hip plates, and the front
/// plate.
((double, double), (double, double)) _platesAt(_Kind k, double w) => (
  k == _Kind.plates ? (w * 0.3, w * 0.86) : (w * 0.24, w * 0.8),
  (w * 0.86, w),
);

/// Whether [s]'s tassets are in glass (`FacetSpec.clear['bottom']`).
bool _inGlass(FacetSpec s) =>
    clearTint(s.clear[CharacterDesign.bottomClear]) != null;

/// Glass tassets' plates (opt-in, as clear things are: owner,
/// 2026-12-14): each lame of the hip plates, and the front plate, a slab
/// of glass standing over the skirt where the steel would be painted,
/// each lame a little further out than the one above, with a gap between
/// them (their edges catch the light). The mail and the padding stay as
/// they are under it.
void _glass(FacetBuilder glass, FacetSpec s, _Kind k) {
  final skirt = FacetBuilder(glass.pageSize);
  buildSkirt(skirt, FacetBuilder(glass.pageSize), s, _cut);
  // (Its plates stand off the skirt's cloth: they go with its bones.)
  skirt.clothOffGrid();
  if (skirt.triangleCount == 0) return;
  // (Its picture: the leg picture's top rows, as `_plates` paints them.)
  final w = Tex.leg.w;
  final (top, hem) = skirtRows(_cut, Tex.leg.h);
  final (hip, front) = _platesAt(k, w);
  final mail = k != _Kind.plates;
  final mid = (hip.$1 + hip.$2) / 2, half = (hip.$2 - hip.$1) / 2;
  // Its middle, to stand out from.
  var cx = 0.0, cz = 0.0, n = 0;
  skirt.eachPoly((c) {
    for (final p in c) {
      cx += p.x;
      cz += p.z;
      n++;
    }
  });
  cx /= n;
  cz /= n;
  final u = s.neckY - s.hipsY;
  void slab(bool Function(double x, double v) keep, double out) {
    final b = skirt.whereTexel((x, y) {
      final v = (y - Tex.leg.y - top) / (hem - top);
      return keep(x - Tex.leg.x, v);
    });
    b.reshape((p) {
      final dx = p.x - cx, dz = p.z - cz;
      final l = math.sqrt(dx * dx + dz * dz);
      if (l < 1e-6) return p;
      return Vector3(p.x + dx / l * out, p.y, p.z + dz / l * out);
    });
    glass.addAll(b);
  }

  for (var i = 0; i < _lames.length; i++) {
    final grow = 0.78 + 0.11 * i;
    final from = _lames[i], to = i + 1 < _lames.length ? _lames[i + 1] : 1.0;
    slab(
      (x, v) => (x - mid).abs() <= half * grow && v >= from && v < to,
      (0.022 + 0.012 * i) * u,
    );
  }
  slab((x, v) => x >= front.$1 && v < (mail ? 0.4 : 0.75), 0.02 * u);
}

/// The skirt's picture (the top rows of the leg picture): x = 0 is the
/// middle of the back, x = w the middle of the front.
void _plates(Painter p, FacetSpec s, _Kind k) {
  final c = s.palette;
  final w = p.w;
  final (top, hem) = skirtRows(_cut, p.h);
  final leather = k == _Kind.leatherMail;
  final mail = k != _Kind.plates;
  final cloth = _cloth(s), metal = bottomMetalOf(s, 0xFFB8BCC4);
  // The hip plates: big, curved, three lames deep over each hip (a little
  // to the front of it),
  // reaching the hem. In front of them, a pointed plate at the belt over
  // the mail's drop (with mail) or a long pointed plate (without).
  final (hip, front) = _platesAt(k, w);
  // (In glass the plates are their own, over the cloth: `_glass`.)
  final glass = _inGlass(s);
  p.plotEach(0, top, w, hem + 0.6, (x, y) {
    final v = (y - top) / (hem - top);
    // The front plate.
    if (!glass) {
      final (x0, x1) = front;
      if (x >= x0) {
        final a = (x - x0) / (x1 - x0);
        final bottom = mail ? 0.34 + 0.2 * a : 0.62 + 0.3 * a;
        if (v <= bottom) {
          var t = 0.3 + 0.5 * math.sin(math.pi * a / 2);
          if (v < 0.07) t = 0.95;
          if (a < 0.09 || bottom - v < 0.05) t = 0.9;
          if (!leather && (a - 0.45).abs() < 0.06 && v > 0.1) t = 0.97;
          return armourShine(c.bottom, t, x, y, leather);
        }
      }
    }
    // The hip plates: each lame a little wider than the one above, its
    // lower edge curved down at the middle, rolled and lit.
    final (x0, x1) = hip;
    final mid = (x0 + x1) / 2, half = (x1 - x0) / 2;
    for (var i = glass ? -1 : _lames.length - 1; i >= 0; i--) {
      final grow = 0.78 + 0.11 * i;
      final a = (x - mid) / (half * grow);
      if (a.abs() > 1) continue;
      final from = _lames[i];
      // (Each lame's bottom: the next one's top, a curve down at the
      // middle; the last at the hem, rounded at its corners.)
      final last = i == _lames.length - 1;
      final edge = last
          ? 1.0 - 0.16 * a * a * a * a
          : _lames[i + 1] + 0.1 * (1 - a * a);
      if (v < from || v > edge) continue;
      final k = (v - from) / math.max(0.01, edge - from);
      // Curved across: lit down the middle, dark at the sides.
      var t = 0.2 + 0.62 * (1 - a * a);
      if (k < 0.12) t = 0.12; // in the shadow of the lame above
      if (edge - v < 0.05) t = 0.94; // its rolled edge
      if (a.abs() > 0.9) t = 0.88; // the rim down its sides
      if (!leather && (a + 0.35).abs() < 0.06 && k > 0.15) t = 0.98;
      return armourShine(c.bottom, t, x, y, leather);
    }
    if (mail && x > hip.$2 - 1) {
      // The mail's drop between the hip plates: the whole front at the
      // belt, rounding in to a point (a heart's lower half).
      final reach = (w - hip.$2 + 1) * (1 - math.pow(v, 1.6) * 0.92);
      if (x >= w - reach) {
        final m = _mail(metal, x, y);
        return x - (w - reach) < 0.7 ? mixColor(m, _black, 0.25) : m;
      }
    }
    return _quilt(mixColor(cloth, _black, 0.18), x, y);
  });
  // Rivets: at the top corners of the front plate and down the middle
  // of each hip lame.
  final iron = leather ? metal : c.bottom;
  void rivet(double x, double y) {
    p.rect(x - 0.5, y, x + 0.5, y + 1, mixColor(iron, _white, 0.6));
    p.rect(x - 0.5, y + 1, x + 0.5, y + 1.5, mixColor(iron, _black, 0.5));
  }

  if (!glass) {
    rivet(front.$1 + 1.6, top + 2);
    for (final f in _lames) {
      final y = top + (hem - top) * f + 1.6;
      rivet((hip.$1 + hip.$2) / 2 - 2.5, y);
      rivet((hip.$1 + hip.$2) / 2 + 2.5, y);
    }
  }
  paintCast(p, top, 2, mixColor(cloth, _black, 0.6), max: 0.6);
  p.rect(0, hem, w, hem + 0.6, mixColor(c.bottomShade, c.line, 0.5));
}

/// The hose below the skirt: snug cloth, shade down the inside, the
/// knee's crease.
void _leg(Painter p, FacetSpec s, _Kind k) {
  final c = s.palette;
  p.region(Tex.leg);
  paintSkirtLegs(p, s, _cut);
  final w = p.w, h = p.h;
  final from = _cut.skinV * h;
  final hose = _cloth(s);
  final shade = mixColor(hose, _black, 0.4);
  p.rect(0, from, w, h, hose);
  paintSideShade(p, Tex.legFront, from, h, shade);
  final knee = skirtLegRow(_cut, 1, h);
  final fx = Tex.legFront * w;
  paintWrapped(p, (o) {
    p.line(o + fx - 3, knee, o + fx + 3, knee + 0.4, shade);
    p.rect(
      o + fx - 1.6,
      from,
      o + fx - 0.8,
      knee - 2,
      mixColor(hose, _white, 0.2),
    );
    p.rect(
      o + fx - 1.4,
      knee + 3,
      o + fx - 0.7,
      h - 4,
      mixColor(hose, _white, 0.2),
    );
  });
  // In the skirt's shade just under its hem.
  p.tint(0, from, w, from + 3, mixColor(c.line, _black, 0.3), (x, y) {
    return 1 - (y - from) / 3;
  }, max: 0.6);
  _plates(p, s, k);
}

/// The seat: the padded skirt's top under a leather belt the plates
/// hang from.
void _seat(Painter p, FacetSpec s, double from, _Kind k) {
  final w = p.w, h = p.h;
  final row = torsoRowOf(s, h);
  final start = row(skirtTopY(s));
  final cloth = _cloth(s);
  p.plotEach(0, from, w, h, (x, y) => _quilt(cloth, x, y));
  paintSideShade(p, Tex.torsoFront, from, h, mixColor(cloth, _black, 0.4));
  // The belt round the top of the skirt, a buckle at the front.
  final belt = mixColor(cloth, 0xFF3A2416, 0.7);
  final band = math.max(from + 0.5, start - 3);
  p.rect(0, band, w, band + 2.2, belt);
  p.rect(0, band + 1.7, w, band + 2.2, mixColor(belt, _black, 0.5));
  final fx = Tex.torsoFront * w;
  final metal = bottomMetalOf(s, 0xFFB8BCC4);
  p.rect(
    fx - 1.2,
    band - 0.2,
    fx + 1.2,
    band + 2.4,
    mixColor(metal, _white, 0.2),
  );
  p.rect(fx - 0.5, band + 0.5, fx + 0.5, band + 1.7, belt);
  paintSkirtLining(p, s);
}

BottomPart _part(_Kind k, String id, String label, List<Colorway> colorways) =>
    BottomPart(
      id: id,
      label: label,
      fit: _fit,
      seatEase: 1.08,
      paintLeg: (p, s) => _leg(p, s, k),
      paintSeat: (p, s, from) => _seat(p, s, from, k),
      buildExtra: (b, shade, s) => buildSkirt(b, shade, s, _cut),
      // (Leather stays leather.)
      buildGlass: k == _Kind.leatherMail ? null : (b, s) => _glass(b, s, k),
      channels: [
        ColorChannel.bottom,
        ColorChannel.bottomTrim,
        if (k != _Kind.plates) ColorChannel.bottomMetal,
      ],
      colorways: colorways,
    );

/// The armour bottoms, in the order the creator lists them.
final List<BottomPart> armourBottoms = [
  _part(_Kind.plates, 'armour_tassets', 'Tassets', const [
    Colorway('Steel, charcoal hose', {
      ColorChannel.bottom: 0xFFB4B8BE,
      ColorChannel.bottomTrim: 0xFF34343C,
    }),
    Colorway('Dark worn steel, oxblood hose', {
      ColorChannel.bottom: 0xFF5C5E64,
      ColorChannel.bottomTrim: 0xFF5A1A1E,
    }),
    Colorway('Gold, black hose', {
      ColorChannel.bottom: 0xFFD8B04A,
      ColorChannel.bottomTrim: 0xFF1C1C22,
    }),
    Colorway('Bronze, olive hose', {
      ColorChannel.bottom: 0xFFB0703A,
      ColorChannel.bottomTrim: 0xFF4A5230,
    }),
    Colorway('Blued steel, slate hose', {
      ColorChannel.bottom: 0xFF3A4C80,
      ColorChannel.bottomTrim: 0xFF5A6068,
    }),
    Colorway('Red enamel, black hose', {
      ColorChannel.bottom: 0xFFB4232C,
      ColorChannel.bottomTrim: 0xFF1A1A1E,
    }),
    Colorway('Verdigris, cream hose', {
      ColorChannel.bottom: 0xFF4FA08A,
      ColorChannel.bottomTrim: 0xFFD8CCAA,
    }),
  ]),
  _part(_Kind.mail, 'armour_tassets_mail', 'Tassets with mail', const [
    Colorway('Steel', {
      ColorChannel.bottom: 0xFFB4B8BE,
      ColorChannel.bottomTrim: 0xFF26262C,
      ColorChannel.bottomMetal: 0xFFA8ACB4,
    }),
    Colorway('Gold over steel mail', {
      ColorChannel.bottom: 0xFFD8B04A,
      ColorChannel.bottomTrim: 0xFF1C1C22,
      ColorChannel.bottomMetal: 0xFFA8ACB4,
    }),
    Colorway('Bronze, bronze mail', {
      ColorChannel.bottom: 0xFFB0703A,
      ColorChannel.bottomTrim: 0xFF2E3A30,
      ColorChannel.bottomMetal: 0xFFC08A50,
    }),
    Colorway('Blued steel, gold mail', {
      ColorChannel.bottom: 0xFF3A4C80,
      ColorChannel.bottomTrim: 0xFF181820,
      ColorChannel.bottomMetal: 0xFFD8B04A,
    }),
    Colorway('Verdigris', {
      ColorChannel.bottom: 0xFF4FA08A,
      ColorChannel.bottomTrim: 0xFF3A2A22,
      ColorChannel.bottomMetal: 0xFF7AB8A0,
    }),
  ]),
  _part(
    _Kind.leatherMail,
    'armour_tassets_leather',
    'Leather tassets with mail',
    const [
      Colorway('Black leather', {
        ColorChannel.bottom: 0xFF2A2522,
        ColorChannel.bottomTrim: 0xFF1C1C22,
        ColorChannel.bottomMetal: 0xFFA8ACB4,
      }),
      Colorway('Brown leather', {
        ColorChannel.bottom: 0xFF7A4A2A,
        ColorChannel.bottomTrim: 0xFF3A3A30,
        ColorChannel.bottomMetal: 0xFFA8ACB4,
      }),
      Colorway('Oxblood, brass mail', {
        ColorChannel.bottom: 0xFF6A1C22,
        ColorChannel.bottomTrim: 0xFF1A1618,
        ColorChannel.bottomMetal: 0xFFC8A050,
      }),
      Colorway('Tan, teal hose', {
        ColorChannel.bottom: 0xFFC08A50,
        ColorChannel.bottomTrim: 0xFF1E5A5A,
        ColorChannel.bottomMetal: 0xFFA8ACB4,
      }),
    ],
  ),
];
