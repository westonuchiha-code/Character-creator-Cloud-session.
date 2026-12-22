/// The pictures on the arcade cabinets (arcade_objects.dart) and the pond
/// set (pond_objects.dart), drawn in code with pixel_kit and kept as
/// Pixel Forge files (assets/art). The owner's ChatGPT concepts were only
/// the brief: every picture here is our own, in ROOM_STYLE.md's world
/// colours (purple-black ink, flat bands, a few placed specks).
///
/// The cabinets' art slots start BLANK: a dark marquee, a dark CRT that
/// glows deep blue when the cabinet is on, a plain control panel, plain
/// sides. A game's artwork is a new set of Pixel Forge files of the same
/// sizes (see EXPORTS.md, "Arcade cabinets").
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'finishes.dart' show shade;
import 'skater_graphics.dart';

const paInk = 0xFF1E1A2A, paCream = 0xFFEDE2C4, paCreamShade = 0xFFD2C4A2;
const paCharcoal = 0xFF3A3642, paBrick = 0xFFA04E3A;

// ------------------------------------------------------------- blanks

/// A blank marquee ([w]×[h]): smoked dark glass in a thin lit frame, one
/// soft glare streak, unlit or lit it stays dark.
Uint32List blankMarqueeArt(int w, int h) {
  final a = Art(w, h, 31);
  a.fill(0xFF2A2436);
  a.rect(0, 0, w, 1, 0xFF3E384C);
  a.rect(0, h - 1, w, 1, paInk);
  a.rect(0, 0, 1, h, 0xFF342E42);
  a.rect(w - 1, 0, 1, h, paInk);
  // (A glare streak leaning right, two texels wide.)
  for (var y = 1; y < h - 1; y++) {
    final x = w ~/ 5 + (h - y) ~/ 2;
    a.rect(x, y, 2, 1, 0xFF363044);
  }
  a.set(w - 6, 2, 0xFF4A4458);
  return a.px;
}

/// A blank CRT ([w]×[h]): dark blue glass, a soft bloom in the middle,
/// scanlines (every other row a step darker), rounded dark corners and a
/// few specks of static. Lit (the cabinet on) it glows deep blue; off
/// (dimmed) it reads as a dead screen.
Uint32List blankScreenArt(int w, int h) {
  final a = Art(w, h, 47);
  a.fill(0xFF16203A);
  a.disc(w / 2, h / 2, w * 0.36, h * 0.36, 0xFF1C2A4A);
  a.disc(w / 2, h / 2, w * 0.22, h * 0.22, 0xFF22345A);
  for (var y = 1; y < h; y += 2) {
    for (var x = 0; x < w; x++) {
      a.set(x, y, shade(a.get(x, y), 0.86));
    }
  }
  for (final (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]) {
    a.set(x, y, paInk);
  }
  a.set(1, 0, 0xFF101828);
  a.set(w - 2, h - 1, 0xFF101828);
  for (var i = 0; i < w * h ~/ 60; i++) {
    a.set(a.next(w), a.next(h), i.isEven ? 0xFF3C4E78 : 0xFF5A6C98);
  }
  // A small glare top left.
  a.rect(2, 2, 3, 1, 0xFF34466C);
  a.set(2, 3, 0xFF34466C);
  return a.px;
}

/// A broken CRT ([w]×[h]), the screen of a `broken` cabinet over its
/// own: dead grey-black glass (no bloom, no glow), a web of cracks from
/// a knock off-centre (pale lines with a dark shadow under each, two
/// broken rings round the hit, a crushed spot where it landed), and the
/// thin grey line a dead tube leaves across its middle.
Uint32List brokenScreenArt(int w, int h) {
  final a = Art(w, h, 61);
  const glass = 0xFF14171E, line = 0xFF8A909C, shadow = 0xFF07080C;
  a.fill(glass);
  for (var y = 1; y < h; y += 2) {
    for (var x = 0; x < w; x++) {
      a.set(x, y, shade(glass, 0.82));
    }
  }
  // (The dead tube's line, broken where the cracks cross it.)
  final mid = h ~/ 2;
  for (var x = 3; x < w - 3; x++) {
    a.set(x, mid, x % 7 == 0 ? glass : 0xFF2E3440);
  }
  for (final (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]) {
    a.set(x, y, paInk);
  }
  // A crack from ([x0], [y0]) at angle [ang], [len] texels, wandering.
  final hx = w * 0.62, hy = h * 0.38;
  void crack(double ang, double len) {
    var x = hx, y = hy;
    var dir = ang;
    for (var i = 0; i < len; i++) {
      dir += (a.next(5) - 2) * 0.08;
      x += math.cos(dir);
      y += math.sin(dir);
      final ix = x.round(), iy = y.round();
      if (!a.inside(ix, iy)) return;
      a.set(ix, iy, line);
      if (a.inside(ix, iy + 1) && a.get(ix, iy + 1) != line) {
        a.set(ix, iy + 1, shadow);
      }
    }
  }

  for (var i = 0; i < 7; i++) {
    crack(i * 0.9 + 0.3, 6.0 + a.next(w ~/ 2));
  }
  // (Two broken rings round the hit: arcs, not whole circles.)
  for (final (r, from, to) in [(3.2, 0.4, 3.6), (6.5, 2.2, 5.6)]) {
    for (var t = from; t < to; t += 0.12) {
      final ix = (hx + math.cos(t) * r * 1.2).round();
      final iy = (hy + math.sin(t) * r).round();
      if (a.inside(ix, iy)) a.set(ix, iy, line);
    }
  }
  // (Where it landed: crushed glass.)
  for (final (dx, dy, c) in [
    (0, 0, 0xFFC4C8D0),
    (1, 0, line),
    (0, 1, shadow),
    (-1, 0, line),
    (1, -1, 0xFFC4C8D0),
  ]) {
    a.set((hx + dx).round(), (hy + dy).round(), c);
  }
  return a.px;
}

/// A blank control panel overlay ([w]×[h], the top row toward the
/// screen): plain charcoal, a lit back edge, a shaded front edge, four
/// screw heads.
Uint32List blankPanelArt(int w, int h) {
  final a = Art(w, h, 53);
  a.fill(0xFF34303E);
  a.rect(0, 0, w, 1, 0xFF45404F);
  a.rect(0, h - 1, w, 1, 0xFF26222E);
  for (final (x, y) in [(1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)]) {
    a.set(x, y, 0xFF8C9096);
  }
  return a.px;
}

/// A plain side ([w]×[h]) in [base]: banded light (a lit top, a shaded
/// foot), a few scuffs to primer low down.
Uint32List blankSideArt(int w, int h, {int base = 0xFF24202E}) {
  final a = Art(w, h, 61);
  a.fill(base);
  a.rect(0, 0, w, h ~/ 8, shade(base, 1.12));
  a.rect(0, h - h ~/ 10, w, h ~/ 10, shade(base, 0.85));
  for (var i = 0; i < 5; i++) {
    a.set(a.next(w), h - 2 - a.next(h ~/ 5), 0xFF8C9096);
  }
  return a.px;
}

/// A blank lit strip ([w]×[h]): a red lens with ribs, its ends darker
/// (the sit-down cabinet's canopy strip, a bike cabinet's marquee).
Uint32List blankStripArt(int w, int h, {int lens = 0xFFC8343C}) {
  final a = Art(w, h, 67);
  a.fill(lens);
  a.rect(0, 0, w, 1, shade(lens, 1.2));
  a.rect(0, h - 1, w, 1, shade(lens, 0.75));
  for (var x = 3; x < w; x += 4) {
    a.rect(x, 1, 1, h - 2, shade(lens, 0.88));
  }
  a.rect(0, 0, 1, h, shade(lens, 0.6));
  a.rect(w - 1, 0, 1, h, shade(lens, 0.6));
  return a.px;
}

/// Nothing ([w]×[h], all clear): an empty decal slot (no decal is built).
Uint32List clearArt(int w, int h) => Uint32List(w * h);

// --------------------------------------------------------- shell sides

/// A cabinet's or a bike's side ([w]×[h] texels over [box]: a0, b0, a1,
/// b1 of its side profile, a growing to the right, b up): [base], lit
/// above [litAbove] and shaded below [shadeBelow]; then [fills]
/// (polygons, profile coordinates) and [lines] (polylines [thick]
/// texels wide), in order; a few wear specks low down.
Uint32List paSideArt(
  int w,
  int h,
  (double, double, double, double) box, {
  required int base,
  double? litAbove,
  double? shadeBelow,
  List<(List<(double, double)>, int)> fills = const [],
  List<(List<(double, double)>, int, int)> lines = const [],
}) {
  final a = Art(w, h, 71);
  double tx(double p) => (p - box.$1) / (box.$3 - box.$1) * w;
  double ty(double p) => (box.$4 - p) / (box.$4 - box.$2) * h;
  a.fill(base);
  for (var y = 0; y < h; y++) {
    final b = box.$4 - (y + 0.5) / h * (box.$4 - box.$2);
    if (litAbove != null && b > litAbove) a.rect(0, y, w, 1, shade(base, 1.12));
    if (shadeBelow != null && b < shadeBelow) {
      a.rect(0, y, w, 1, shade(base, 0.86));
    }
  }
  for (final (pts, c) in fills) {
    a.poly([for (final (p, q) in pts) (tx(p), ty(q))], c);
  }
  for (final (pts, c, thick) in lines) {
    for (var i = 0; i + 1 < pts.length; i++) {
      final (x0, y0) = (tx(pts[i].$1), ty(pts[i].$2));
      final (x1, y1) = (tx(pts[i + 1].$1), ty(pts[i + 1].$2));
      final n = ((x1 - x0).abs() + (y1 - y0).abs()).ceil() * 2 + 1;
      for (var s = 0; s <= n; s++) {
        final x = x0 + (x1 - x0) * s / n, y = y0 + (y1 - y0) * s / n;
        a.rect(
          (x - thick / 2).round(),
          (y - thick / 2).round(),
          thick,
          thick,
          c,
        );
      }
    }
  }
  for (var i = 0; i < 6; i++) {
    a.set(a.next(w), h - 1 - a.next(h ~/ 6), 0xFF8C9096);
  }
  return a.px;
}

/// The pod's smoked top panel (32×32): dark blue glass with two soft
/// light streaks across it (painted reflections, no see-through).
Uint32List podGlassArt() {
  final a = Art(32, 32, 83);
  a.fill(0xFF26304A);
  for (var y = 0; y < 32; y++) {
    if (y % 8 == 0) a.rect(0, y, 32, 1, 0xFF222A42);
  }
  for (var i = 0; i < 32; i++) {
    a.rect(i, 6 + i ~/ 3, 3, 2, 0xFF4A5A7C);
    a.set(i, 18 + i ~/ 4, 0xFF3C4A6A);
  }
  a.rect(9, 8, 4, 1, 0xFF7888A8);
  a.set(24, 26, 0xFF7888A8);
  return a.px;
}

// ------------------------------------------------------------------ pond

/// Pond water (40×40, a metre): dark teal, calm, a few lighter ripple
/// dashes in a staggered pattern, darker troughs and the odd glint.
Uint32List pondWaterArt() {
  final a = Art(40, 40, 97);
  a.fill(0xFF1F5458);
  for (var row = 0; row < 8; row++) {
    final y = row * 5 + 2, off = (row * 13) % 40;
    for (var k = 0; k < 3; k++) {
      final x = (off + k * 14 + a.next(4)) % 40;
      final len = 3 + a.next(3);
      for (var i = 0; i < len; i++) {
        a.set((x + i) % 40, y, 0xFF2E6E72);
      }
      a.set((x + len + 3) % 40, y + 1, 0xFF184246);
      a.set((x + len + 4) % 40, y + 1, 0xFF184246);
    }
  }
  for (final (x, y) in [(6, 9), (27, 21), (15, 33), (35, 4)]) {
    a.set(x, y, 0xFF7CC8C4);
  }
  return a.px;
}

/// Red brick (32×16: a metre across, half a metre up, bricks 8×4 a
/// texel each 3 cm): dark warm grout, a lit top row and a shaded bottom
/// row a brick, a little tone between bricks, chipped corners.
Uint32List pondBrickArt() {
  final a = Art(32, 16, 101);
  const grout = 0xFF6A3428;
  a.fill(grout);
  for (var row = 0; row < 4; row++) {
    final off = row.isEven ? 0 : 4;
    for (var k = -1; k < 4; k++) {
      final x = k * 8 + off, y = row * 4;
      final tone = [1.0, 0.95, 1.04, 0.92, 1.0][(row * 3 + k + 1) % 5];
      final c = shade(paBrick, tone);
      for (var i = 0; i < 7; i++) {
        final px = x + i;
        if (px < 0 || px >= 32) continue;
        a.rect(px, y, 1, 3, c);
        a.set(px, y, shade(c, 1.12));
        a.set(px, y + 2, shade(c, 0.86));
      }
      if (a.next(4) == 0 && x + 6 >= 0 && x + 6 < 32) a.set(x + 6, y, grout);
    }
  }
  return a.px;
}

/// A lighthouse facet (16×32, its height 0.8 m a repeat): cream planks
/// running up, a charcoal batten down each side (the tower's stripes).
Uint32List towerArt() {
  final a = Art(16, 32, 103);
  a.fill(paCream);
  for (final x in [5, 10]) {
    a.rect(x, 0, 1, 32, paCreamShade);
  }
  a.rect(0, 0, 2, 32, paCharcoal);
  a.rect(14, 0, 2, 32, paCharcoal);
  a.rect(2, 0, 1, 32, 0xFFF4EEDC);
  a.set(7, 9, paCreamShade);
  a.set(12, 22, 0xFFC8B898);
  return a.px;
}

/// Board and batten (32×32, 0.8 m): cream boards, a lit batten every 8
/// texels with its shade, grime low down.
Uint32List plankArt() {
  final a = Art(32, 32, 107);
  a.fill(paCream);
  for (var x = 0; x < 32; x += 8) {
    a.rect(x, 0, 1, 32, 0xFFF4EEDC);
    a.rect(x + 1, 0, 1, 32, paCreamShade);
  }
  for (var x = 0; x < 32; x++) {
    if (a.next(3) == 0) a.set(x, 31, 0xFFC8B898);
  }
  a.set(13, 6, paCreamShade);
  a.set(27, 18, paCreamShade);
  return a.px;
}

/// A ripple ring's dashes (32×4, round the ring): pale crests between
/// teal gaps.
Uint32List rippleArt() {
  final a = Art(32, 4, 109);
  a.fill(0xFF2E6E72);
  for (var x = 0; x < 32; x += 8) {
    a.rect(x, 1, 5, 2, 0xFFB8E8E4);
    a.set(x + 5, 2, 0xFF7CC8C4);
  }
  return a.px;
}
