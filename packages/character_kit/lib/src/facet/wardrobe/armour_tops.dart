import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../fit.dart';
import '../mesh.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'fabric.dart';
import 'materials.dart';
import 'underclothes.dart';

const _white = 0xFFFFFFFF, _black = 0xFF000000;

/// Armour tops (owner, 2026-12-17: armour is clothing, in the slots there
/// are): a breastplate, the same with pauldrons, a leather cuirass and a
/// one-shoulder half plate. The cuirasses are a top of their own, or
/// armour over the top (`TopPart.overTop`, picked on the Jacket page):
/// then the top's sleeves are the arms, and it shows where the armour
/// leaves it open. Worn as the top itself, the arms are bare. The half
/// plate is a top only (worn instead of one: on the bare skin).
///
/// Channels: the plate (top), its leather straps and lining (accent).
/// The pauldrons' lames are painted in [Tex.outer] (a jacket's shell,
/// never worn with them: armour is always closed).

// ------------------------------------------------------------------ cut

/// A cuirass: stiff, clear of the body all round, a fuller front (its
/// keel), down to the hips in a skirt of fauld lames, a low standing
/// collar.
TopFit _cuirass(BodyForm f) {
  final b = f.base, u = f.unit;
  final sh = f.shoulders;
  final hip = f.hips, chest = f.outline(f.y(3.0));
  TorsoRing at(double y, double ease, double add, {double keel = 1}) {
    final o = f.outline(y), a = add * u;
    return TorsoRing(
      y,
      o.w * ease + a,
      o.front * ease * keel + a,
      o.back * ease + a,
      square: 0.3,
    );
  }

  // (Stiff: never in much under the chest; over the hips' width.)
  // (The faulds hang over the hips, clear of a thigh swung out or up.)
  final hem = TorsoRing(
    b.hipsY - 0.12 * u,
    [hip.w * 1.2, chest.w * 1.02, b.legX + f.thighR * 1.7].reduce(math.max),
    math.max(hip.front * 1.24, f.thighR * 1.5),
    math.max(hip.back * 1.2, f.thighR * 1.5),
    square: 0.4,
  );
  final mid = at(f.y(2.0), 1.17, 0.008);
  return (
    torso: [
      hem,
      at(f.y(1.5), 1.16, 0.008),
      TorsoRing(
        mid.y,
        math.max(mid.w, (hem.w + chest.w * 1.2) / 2),
        math.max(mid.front, chest.front * 1.06),
        math.max(mid.back, chest.back * 1.04),
        square: 0.3,
      ),
      at(f.y(2.55), 1.18, 0.012, keel: 1.06),
      at(f.y(3.0), 1.19, 0.014, keel: 1.1),
      at(f.y(_armhole), 1.12, 0.01, keel: 1.06),
      TorsoRing(
        b.shoulderY - 0.012 * u,
        sh.w * 1.07,
        sh.front * 1.16,
        sh.back * 1.12,
        square: 0.3,
      ),
      // The collar: plate standing round the neck's foot.
      TorsoRing(
        b.neckY + 0.045 * u,
        b.neckR * 1.75,
        b.neckR * 1.72,
        b.neckR * 1.62,
        square: 0.2,
      ),
    ],
    arm: underBareChest.fit!(f).arm,
  );
}

/// Where the armholes' lowest point is (see [BodyForm.y]).
const _armhole = 3.42;

/// The half plate lies close: the bare torso's own rings, a little out.
TopFit _close(BodyForm f) {
  final bare = underBareChest.fit!(f);
  final u = f.unit;
  return (
    torso: [
      for (final (i, r) in bare.torso.indexed)
        // (The first ring meets the seat: no step there.)
        i == 0
            ? r
            : TorsoRing(
                r.y,
                r.w * 1.04 + 0.004 * u,
                r.front * 1.08 + 0.005 * u,
                r.back * 1.04 + 0.004 * u,
                square: r.square,
                z: r.z,
              ),
    ],
    arm: bare.arm,
  );
}

// ---------------------------------------------------------------- paint

/// Armour's colour [c] at a shine [t] (0 shadow .. 1 glint), with the
/// grain of the lab's metal (or of leather, if [leather]) at ([x], [y]).
int armourShine(int c, double t, double x, double y, bool leather) {
  final tx = x.floor(), ty = y.floor();
  if (leather) {
    // Moulded leather: a soft sheen, no glint; the photo's grain.
    final k = t.clamp(0.0, 1.0);
    final base = k < 0.55
        ? mixColor(c, _black, (0.55 - k) * 0.95)
        : mixColor(c, _white, (k - 0.55) * 0.42);
    return photoTile('leather')?.texel(base, tx, ty, gain: 0.4) ?? base;
  }
  // Polished: deep shadow at the turn, the colour, a white glint.
  final k = t.clamp(0.0, 1.0);
  final deep = mixColor(c, 0xFF0E0E14, 0.82);
  final base = k < 0.55
      ? mixColor(c, deep, math.pow((0.55 - k) / 0.55, 0.8) * 0.9)
      : mixColor(c, _white, math.pow((k - 0.55) / 0.45, 1.6) * 0.7);
  final m = metalLike(c);
  // (The lab metal's own brightness, about its middle: brushed grain.)
  int lum(int v) => ((v >> 16) & 255) + ((v >> 8) & 255) + (v & 255);
  final mid = lum(m.ramp[m.ramp.length ~/ 2]);
  final d = (lum(m.photo(tx, ty)) - mid) / 3 / 255;
  return d < 0
      ? mixColor(base, _black, (-d * 1.6).clamp(0.0, 0.3))
      : mixColor(base, _white, (d * 1.2).clamp(0.0, 0.25));
}

/// Round [x] to the front's middle: -w/2 .. w/2, plus toward the right
/// (the -x side).
double _fromFront(double x, double w) {
  var d = (x - Tex.torsoFront * w) % w;
  if (d > w / 2) d -= w;
  return d;
}

/// How the armour is cut on the torso picture.
enum _Cut { cuirass, half }

/// Paints the armour's torso: [leather] moulded leather in place of
/// metal; [cut] its shape. What it leaves open is the top under it (or
/// the bare skin).
void _paint(Painter p, FacetSpec s, _Cut cut, {bool leather = false}) {
  final c = s.palette;
  p.region(Tex.torso);
  final w = p.w, h = p.h;
  final top = s.torso.last.y, bottom = s.torso.first.y;
  double row(double y) => (top - y) / (top - bottom) * h;
  // (Worn as the top itself, bare skin where it is open.)
  if (s.underTop == null) underBareChest.paintTorso!(p, s);
  final quarter = w / 4;
  final hemY = cut == _Cut.cuirass ? _hemOf(s) : s.hipsY;
  final hem = row(hemY);
  final arm = row(s.chestY + (_armhole - 3) * (s.shoulderY - s.chestY));
  final neck = row(s.neckY), chest = row(s.chestY), waist = row(s.spineY);
  final strap = c.accent, strapDark = mixColor(c.accent, _black, 0.45);
  final iron = leather ? 0xFFA8A8B0 : c.top;
  // The armholes: ellipses at the sides, from the top down to [arm].
  double holeD(double x, double y) {
    final d = _fromFront(x, w).abs() - quarter;
    return math.sqrt(
      math.pow(d / 5.4, 2) + math.pow(y / math.max(arm, 1), 2).toDouble(),
    );
  }

  // The half plate's edges: from the right shoulder across to under the
  // left arm (above, open), down to the ribs on the right and under the
  // chest on the left (below, open but for the strap round).
  final crop = row(s.chestY - 0.5 * (s.chestY - s.spineY));
  final cropR = row(s.spineY + 0.1 * (s.chestY - s.spineY));
  double upper(double d) {
    // d: from the front's (or the back's) middle, + to the right.
    // From the right shoulder down across the breast to under the left
    // one: the left shoulder and the top of the left breast open.
    final a = quarter * 0.45, b = -quarter * 0.75;
    if (d >= a) return 0;
    return ((a - d) / (a - b)).clamp(0.0, 1.0) * chest;
  }

  double lower(double d) {
    final k = ((d + quarter) / (2 * quarter)).clamp(0.0, 1.0);
    return crop + (cropR - crop) * k;
  }

  bool plate(double x, double y) {
    if (cut == _Cut.cuirass) return y < hem && holeD(x, y) > 1;
    final d = _fromFront(x, w);
    // (The back: the same, seen from behind, right still the right.)
    final dd = d.abs() <= w / 4 ? d : (d > 0 ? w / 2 - d : -w / 2 - d);
    return y >= upper(dd) && y < lower(dd) && holeD(x, y) > 1;
  }

  p.plotEach(0, 0, w, h, (x, y) {
    if (!plate(x, y)) return null;
    final d = _fromFront(x, w);
    final phi = d / w * 2 * math.pi;
    final front = math.cos(phi);
    // Lit front and back, the sides turning away into shadow.
    var t = 0.12 + 0.6 * math.pow(front.abs(), 1.3);
    // The breast swells out to the chest.
    if (front > 0 && y > neck && y < waist) {
      t += 0.14 * math.sin(math.pi * (y - neck) / (waist - neck)) * front;
    }
    if (front > 0 && cut == _Cut.cuirass) {
      // The plackart: a plate rising to a point from the waist, over
      // the breast's lower half.
      final arch = chest + 3 + d.abs() * 0.8;
      if (y > arch - 0.6 && y < arch + 0.5) t = leather ? 0.2 : 0.16;
      if (y >= arch + 0.5 && y < arch + 1.3) t += 0.22;
    }
    // (The half plate: one streak of glint down its curve.)
    if (!leather && front > 0 && cut == _Cut.half && d > 4 && d < 5.4) {
      t = 0.95;
    }
    if (!leather && front > 0 && cut == _Cut.cuirass) {
      // The keel down the middle, its shadowed flank; a streak of glint
      // and the dark of the room mirrored across the chest.
      if (d.abs() < 0.7 && y < waist) t = 1;
      if (d > 0.7 && d < 2.4 && y < waist) t -= 0.18;
      if (d > -7 && d < -5.4 && y > neck + 2 && y < waist - 2) t = 0.98;
      if (y > chest - 1 && y < chest + 2) t -= 0.3 * front;
    }
    // Rims: rolled at the armholes, the collar and the half plate's
    // edges.
    final rim = holeD(x, y);
    if (rim < 1.22) t = rim < 1.1 ? 0.9 : 0.22;
    if (y < 1.1) t = y < 0.6 ? 0.9 : 0.3;
    if (cut == _Cut.cuirass) {
      // The gorget's lame over the breast.
      if ((y - neck - 1).abs() < 0.5) t = 0.2;
      // Faulds: three lames from the waist to the hem, each lit at its
      // top and shadowed under the next.
      if (y >= waist && y < hem) {
        final band = (hem - waist) / 3;
        final k = ((y - waist) / band) % 1;
        if (k < 0.18) t += 0.16;
        if (k > 0.82) t -= 0.26;
      }
      if (y > hem - 1) t = 0.2;
    } else {
      final dd = d.abs() <= w / 4 ? d : (d > 0 ? w / 2 - d : -w / 2 - d);
      // A broad rolled edge along the diagonal, dark under it.
      if (y - upper(dd) < 1.6) t = y - upper(dd) < 1.1 ? 1 : 0.18;
      if (lower(dd) - y < 1.2) t = 0.15;
    }
    return armourShine(c.top, t, x, y, leather);
  });
  // Leather straps, buckles and rivets.
  void buckle(double x, double y) {
    p.rect(x - 1, y - 1.1, x + 1, y + 1.1, mixColor(iron, _white, 0.3));
    p.rect(x - 0.4, y - 0.5, x + 0.4, y + 0.5, strap);
  }

  void rivet(double x, double y) {
    p.rect(x - 0.5, y - 0.5, x + 0.5, y + 0.5, mixColor(iron, _white, 0.6));
    p.rect(x - 0.5, y + 0.5, x + 0.5, y + 1, mixColor(iron, _black, 0.55));
  }

  final fx = Tex.torsoFront * w;
  if (cut == _Cut.cuirass) {
    paintWrapped(p, (o) {
      for (final side in [-1.0, 1.0]) {
        // Down each side, where the breast and back plates meet: a dark
        // seam and two straps across it.
        final sx = o + fx + side * quarter;
        p.rect(
          sx - 0.4,
          arm + 1,
          sx + 0.4,
          waist,
          mixColor(c.top, _black, 0.7),
        );
        for (final k in [0.3, 0.72]) {
          final y = arm + (waist - arm) * k;
          p.rect(sx - 3.4, y - 0.9, sx + 3.4, y + 0.9, strap);
          p.rect(sx - 3.4, y + 0.5, sx + 3.4, y + 0.9, strapDark);
          buckle(sx - side * 1.8, y);
        }
        // Rivets down the faulds' ends and on the gorget.
        final band = (hem - waist) / 3;
        for (var k = 0; k < 3; k++) {
          rivet(sx - side * 3, waist + band * (k + 0.35));
          rivet(o + fx + side * 7, waist + band * (k + 0.35));
        }
        rivet(o + fx + side * 4.5, neck - 0.4);
      }
      // The belt the faulds hang from.
      p.rect(o, waist - 0.9, o + w, waist + 0.8, strap);
      p.rect(o, waist + 0.3, o + w, waist + 0.8, strapDark);
      buckle(o + fx, waist - 0.05);
      // The back plate's spine.
      final bx = o + ((Tex.torsoFront + 0.5) % 1) * w;
      p.rect(
        bx - 0.4,
        neck + 1,
        bx + 0.4,
        waist - 1,
        mixColor(c.top, _black, 0.5),
      );
    });
    if (s.underTop == null) {
      // (Bare under it: the gap between the plates shows the lining.)
      paintSideShade(p, Tex.torsoFront, hem - 1, hem, strapDark, max: 0.4);
    }
    paintSeatOf(p, s, hem + 1.8);
  } else {
    // The plate's edge casts a shadow on what is under it.
    p.plotEach(0, 0, w, h, (x, y) {
      final d = _fromFront(x, w);
      final dd = d.abs() <= w / 4 ? d : (d > 0 ? w / 2 - d : -w / 2 - d);
      final u = upper(dd);
      if (u <= 0 || y >= u || y < u - 1.2 || holeD(x, y) <= 1) return null;
      return mixColor(c.skinShade, _black, 0.25);
    });
    // The strap round under the left arm, from the plate's lower edge.
    p.plotEach(0, 0, w, h, (x, y) {
      final d = _fromFront(x, w);
      final dd = d.abs() <= w / 4 ? d : (d > 0 ? w / 2 - d : -w / 2 - d);
      if (dd > -1) return null;
      final l = lower(dd);
      if (y < l - 2.2 || y >= l) return null;
      return y > l - 0.6 ? strapDark : strap;
    });
    paintWrapped(p, (o) {
      buckle(o + fx - quarter * 0.55, lower(-quarter * 0.55) - 1.1);
      for (final k in [0.25, 0.55, 0.85]) {
        rivet(o + fx + 2.5, chest - (chest - neck) * (1 - k) + 2);
      }
    });
  }
}

/// The armour's hem: the widest ring with a narrower one just under it.
double _hemOf(FacetSpec s) {
  var hemY = s.hipsY;
  for (var i = 1; i < s.torso.length; i++) {
    if ((s.torso[i].y - s.torso[i - 1].y).abs() < 0.012) hemY = s.torso[i].y;
  }
  return hemY;
}

/// Bare arms (worn as the top itself; over a top, the top's own).
void _arm(Painter p, FacetSpec s) => underBareChest.paintArm!(p, s);

// ------------------------------------------------------------- pauldrons

/// Lames a pauldron has, top to bottom.
const _lames = 3;

/// Rows of [Tex.outer] each lame's outside takes; its inside is the
/// last rows.
const _lameRows = 12.0, _liningRow = 36.0;

/// Paints the pauldrons' lames into [Tex.outer].
void _paintLames(Painter p, FacetSpec s, {bool leather = false}) {
  final c = s.palette;
  p.region(Tex.outer);
  final w = p.w;
  for (var k = 0; k < _lames; k++) {
    final y0 = k * _lameRows;
    p.plotEach(0, y0, w, y0 + _lameRows, (x, y) {
      final across = (x / w - 0.5) * 2; // -1 front .. 1 back, 0 outside
      final down = (y - y0) / _lameRows;
      var t = 0.14 + 0.66 * math.pow(1 - across.abs(), 1.2);
      // Rolled at its lower edge, lit at its top; the cap brighter.
      if (down < 0.15) t += 0.18;
      if (down > 0.8) t = down > 0.9 ? 0.18 : 0.86;
      if (k == 0) t += 0.06;
      if (!leather && (x - w * 0.36).abs() < 0.9 && down < 0.8) t = 0.98;
      return armourShine(c.top, t, x, y, leather);
    });
    // Rivets at both ends of each lame.
    final iron = leather ? 0xFFA8A8B0 : c.top;
    for (final x in [3.0, w - 3]) {
      final y = y0 + _lameRows * 0.45;
      p.rect(x - 0.6, y - 0.6, x + 0.6, y + 0.6, mixColor(iron, _white, 0.6));
      p.rect(x - 0.6, y + 0.6, x + 0.6, y + 1.1, mixColor(iron, _black, 0.55));
    }
  }
  // The inside: leather lining.
  p.rect(0, _liningRow, w, p.h, mixColor(c.accent, _black, 0.35));
  p.rect(0, _liningRow, w, p.h, mixColor(c.accent, _black, 0.6), dither: 0.3);
}

/// Pauldrons of [_lames] overlapping lames round the shoulder caps, clear
/// of the arms (whatever sleeves are on them) and of the plate: [sides]
/// 1 the left, -1 the right.
void _pauldrons(
  FacetBuilder b,
  FacetSpec s,
  List<double> sides, {
  double size = 1,
}) {
  // The upper arm's reach about its axis, sleeves and all.
  var r = 0.0;
  for (final ring in s.arm) {
    if (ring.t < -0.05 || ring.t > 0.8) continue;
    r = math.max(r, math.max(ring.rx + ring.x.abs(), ring.rz + ring.z.abs()));
  }
  // ... and the plate's reach at the shoulder, about the same axis.
  final sh = s.torso.lastWhere(
    (t) => t.y <= s.shoulderY + 0.01,
    orElse: () => s.torso.last,
  );
  final over = math.max(0.0, sh.w - s.shoulderX);
  final cx = s.shoulderX + over * 0.35;
  final len = s.upperArm;
  final rr =
      ([r * 1.35, over * 0.9 + r * 0.6, len * 0.36].reduce(math.max) + 0.006) *
      size;
  for (final side in sides) {
    Wt wt(Wt w) => side > 0 ? w : w.mirrored;
    for (var k = 0; k < _lames; k++) {
      final yHi = s.shoulderY + rr * 0.7 - k * len * 0.21 * size;
      final yLo = yHi - len * 0.3 * size;
      final rHi = k == 0 ? rr * 0.62 : rr * (1 + 0.05 * k);
      final rLo = rr * (1.1 + 0.06 * k);
      final reach = k == 0 ? 1.95 : 1.75; // radians either way round
      const n = 6;
      Vector3 pt(double a, double y, double rad) =>
          Vector3(side * (cx + math.cos(a) * rad), y, math.sin(a) * rad * 0.94);
      final hiW = wt(
        k == 0 ? const Wt(FJ.chest, FJ.upperArmL, 0.5) : const Wt(FJ.upperArmL),
      );
      final loW = wt(const Wt(FJ.upperArmL));
      final hi = <int>[], lo = <int>[], hiIn = <int>[], loIn = <int>[];
      for (var i = 0; i <= n; i++) {
        final a = -reach + 2 * reach * i / n;
        hi.add(b.vert(pt(a, yHi, rHi), hiW));
        lo.add(b.vert(pt(a, yLo, rLo), loW));
        hiIn.add(b.vert(pt(a, yHi, rHi - 0.002), hiW, shade: 0.7));
        loIn.add(b.vert(pt(a, yLo, rLo - 0.002), loW, shade: 0.7));
      }
      for (var i = 0; i < n; i++) {
        final a = -reach + 2 * reach * (i + 0.5) / n;
        final axis = Vector3(side * cx, (yHi + yLo) / 2, 0);
        final out = pt(a, (yHi + yLo) / 2, rLo * 3);
        // (Across the lame: front to back; down: its own rows.)
        final u0 = i / n, u1 = (i + 1) / n;
        final v0 = (k * _lameRows + 0.3) / Tex.outer.h;
        final v1 = ((k + 1) * _lameRows - 0.3) / Tex.outer.h;
        b.polyFacing(
          [hi[i], hi[i + 1], lo[i + 1], lo[i]],
          [
            Tex.outer.at(u0, v0),
            Tex.outer.at(u1, v0),
            Tex.outer.at(u1, v1),
            Tex.outer.at(u0, v1),
          ],
          axis,
        );
        final lv = (_liningRow + 1) / Tex.outer.h;
        b.polyFacing(
          [hiIn[i], hiIn[i + 1], loIn[i + 1], loIn[i]],
          [
            Tex.outer.at(u0, lv),
            Tex.outer.at(u1, lv),
            Tex.outer.at(u1, 0.98),
            Tex.outer.at(u0, 0.98),
          ],
          out,
        );
      }
    }
  }
}

// ---------------------------------------------------------------- parts

const _metalWays = [
  Colorway('Steel', {
    ColorChannel.top: 0xFFB4B8BE,
    ColorChannel.accent: 0xFF6A4228,
  }),
  Colorway('Dark worn steel', {
    ColorChannel.top: 0xFF5C5E64,
    ColorChannel.accent: 0xFF2A2220,
  }),
  Colorway('Gold', {
    ColorChannel.top: 0xFFD8B04A,
    ColorChannel.accent: 0xFF4A2A18,
  }),
  Colorway('Bronze', {
    ColorChannel.top: 0xFFB0703A,
    ColorChannel.accent: 0xFF2E3A30,
  }),
  Colorway('Blued steel, gold straps', {
    ColorChannel.top: 0xFF3A4C80,
    ColorChannel.accent: 0xFFC89A3A,
  }),
  Colorway('Red enamel, black straps', {
    ColorChannel.top: 0xFFB4232C,
    ColorChannel.accent: 0xFF1A1A1E,
  }),
  Colorway('Verdigris, oxblood straps', {
    ColorChannel.top: 0xFF4FA08A,
    ColorChannel.accent: 0xFF5A1A1E,
  }),
];

const _leatherWays = [
  Colorway('Brown leather', {
    ColorChannel.top: 0xFF7A4A2A,
    ColorChannel.accent: 0xFF3A2416,
  }),
  Colorway('Black leather', {
    ColorChannel.top: 0xFF2A2522,
    ColorChannel.accent: 0xFF4A4448,
  }),
  Colorway('Oxblood, black straps', {
    ColorChannel.top: 0xFF6A1C22,
    ColorChannel.accent: 0xFF1A1618,
  }),
  Colorway('Tan, teal straps', {
    ColorChannel.top: 0xFFC08A50,
    ColorChannel.accent: 0xFF1E5A5A,
  }),
  Colorway('Moss, rust straps', {
    ColorChannel.top: 0xFF4A5A2E,
    ColorChannel.accent: 0xFF9A4A22,
  }),
];

const _channels = [ColorChannel.top, ColorChannel.accent];

/// `armour_breastplate`: a steel cuirass, keeled, with a skirt of fauld
/// lames, strapped at the sides.
const armourBreastplate = TopPart(
  id: 'armour_breastplate',
  label: 'Breastplate',
  fit: _cuirass,
  paintTorso: _breastplate,
  paintArm: _arm,
  overTop: true,
  channels: _channels,
  colorways: _metalWays,
);

void _breastplate(Painter p, FacetSpec s) => _paint(p, s, _Cut.cuirass);

/// `armour_breastplate_pauldrons`: the breastplate with a pauldron of
/// three lames on each shoulder.
const armourBreastplatePauldrons = TopPart(
  id: 'armour_breastplate_pauldrons',
  label: 'Breastplate with pauldrons',
  fit: _cuirass,
  paintTorso: _breastplateLames,
  paintArm: _arm,
  buildExtra: _bothPauldrons,
  overTop: true,
  channels: _channels,
  colorways: _metalWays,
);

void _breastplateLames(Painter p, FacetSpec s) {
  _paint(p, s, _Cut.cuirass);
  _paintLames(p, s);
}

void _bothPauldrons(FacetBuilder b, FacetSpec s) =>
    _pauldrons(b, s, const [1, -1]);

/// `armour_leather_cuirass`: the cuirass in moulded leather, with
/// leather pauldrons.
const armourLeatherCuirass = TopPart(
  id: 'armour_leather_cuirass',
  label: 'Leather cuirass',
  fit: _cuirass,
  paintTorso: _leatherCuirass,
  paintArm: _arm,
  buildExtra: _bothPauldrons,
  overTop: true,
  channels: _channels,
  colorways: _leatherWays,
);

void _leatherCuirass(Painter p, FacetSpec s) {
  _paint(p, s, _Cut.cuirass, leather: true);
  _paintLames(p, s, leather: true);
}

/// `armour_half_plate`: a plate over the right of the chest and the
/// right shoulder, a pauldron on that shoulder, strapped round under the
/// left arm; the left shoulder and the midriff open.
const armourHalfPlate = TopPart(
  id: 'armour_half_plate',
  label: 'Half plate',
  fit: _close,
  joinsSeat: true,
  paintTorso: _halfPlate,
  paintArm: _arm,
  buildExtra: _rightPauldron,
  channels: _channels,
  colorways: _metalWays,
);

void _halfPlate(Painter p, FacetSpec s) {
  _paint(p, s, _Cut.half);
  _paintLames(p, s);
}

void _rightPauldron(FacetBuilder b, FacetSpec s) =>
    // (Bigger: the one shoulder carries the look.)
    _pauldrons(b, s, const [-1], size: 1.3);

final List<FacetPart> armourTops = [
  armourBreastplate,
  armourBreastplatePauldrons,
  armourLeatherCuirass,
  armourHalfPlate,
];
