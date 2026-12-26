/// What fills the back, painted on the cabin page ([BackAtlas]): the
/// linings in the 'back' colour (carpet, shag, ribbed rubber, wooden
/// boards), the fit-outs' things in the 'back2' colour (a gingham
/// blanket, a couch's cloth, a tool chest, a bike's frame, crates, a
/// four-wheeler's plastics) and the loads in their own (hay, sacks,
/// logs, lumber, rusty brake discs). From the owner's camper and kei
/// truck photos: no lettering, no badges.
library;

import 'dart:math' as math;

import '../paint/cabin_page.dart';
import '../paint/tiles.dart';
import 'interior_paint.dart' show furAt;

const _white = 0xFFFFFFFF, _hole = 0xFF141416;

/// A texel's own little number, 0..1.
double _h(int x, int y, [int salt = 0]) {
  var h = (x * 374761393 + y * 668265263 + salt * 2246822519) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
}

/// The tools on the pegboard (64 x 32): '#' steel, 'r' a red handle,
/// 'y' a yellow one, 'b' a blue one, 'k' black.
const _tools = [
  '................................................................',
  '..##.......##........rr...yy......bb...........##.##............',
  '.#..#.....#..#......rrrr..yy......bb.........##.....##..........',
  '.#..#.....#..#......rrrr..yy......bb........#.........#.........',
  '..##.......##.......rrrr..yy......bb........#.........#.........',
  '...#........#.......rrrr..yy......bb.........##.....##..........',
  '...#........#.......rrrr..yy......bb...........#...#............',
  '...#........#........rr...yy......bb...........#...#....kkkkkk..',
  '...#........#........##...##......##...........#...#....k####k..',
  '...#........#........##...##......##...........#...#....kkkkkk..',
  '...#........#........##...##......##...........#...#.......##...',
  '...#........#........##...##......##..........##...##......##...',
  '...#........#........##...##......##..........##...##......##...',
  '...#........#.........#....#.......#..........rr...rr......##...',
  '..#.#......#.#........#....#.......#..........rr...rr......##...',
  '.#...#....#...#.......#....#.......#..........rr...rr......##...',
  '.#...#....#...#.......#....#.......#..........rr...rr......kk...',
  '..#.#......#.#................................rr...rr......kk...',
  '...............................................................',
  '.......####.####...............................................',
  '......#....#....#.........kk...kk...kk...kk....................',
  '......#.........#.........##...##...##...##....................',
  '......#.........#.........##...##...##...##....................',
  '.......#.......#..........##...##...##...##....................',
  '........#.....#...........##...##...##...##....................',
  '.........##.##..............................yyyyyyyyyyyyy......',
  '...........#................................y###########y......',
  '...........#................................yyyyyyyyyyyyy......',
  '...........#...................................................',
  '...........#...................................................',
  '...........#...................................................',
  '...............................................................',
];

/// Paints the back's tiles on [page]: [lining] the 'back' colour, [fit]
/// the 'back2' colour.
void paintBack(CabinPage page, {required int lining, required int fit}) {
  final carpet = grain('carpet'), rubber = grain('rubber');
  final board = grain('board'), plastic = grain('plastic');
  final chrome = grain('chrome'), cloth = grain('jersey_dark_b');
  final enamel = grain('enamel'), vinyl = grain('vinyl');
  final paper = grain('paper');

  // --- The linings ----------------------------------------------------------
  page.fill(BackAtlas.carpet, (x, y, tx, ty) {
    return carpet.tint(shade(lining, 0.92), x, y, 0.24);
  });
  page.fill(BackAtlas.shag, (x, y, tx, ty) {
    return furAt(lining, tx, ty, x, y);
  });
  page.fill(BackAtlas.rubber, (x, y, tx, ty) {
    final c = rubber.tint(mix(shade(lining, 0.55), 0xFF26272B, 0.4), x, y);
    return ty % 4 == 0 ? shade(c, 0.6) : (ty % 4 == 1 ? shade(c, 1.22) : c);
  });
  // Boards: planks along the tile 8 texels wide, their ends staggered,
  // the wood stained in the lining colour.
  final wood = mix(0xFFC8975E, lining, 0.45);
  page.fill(BackAtlas.boards, (x, y, tx, ty) {
    final plank = ty ~/ 8, joint = (plank * 13 + 5) % 32;
    var c = board.tint(shade(wood, 0.92 + 0.16 * _h(plank, 3)), x, y, 0.2);
    // (Long streaks of grain along each plank.)
    if (_h(tx ~/ 6, ty, 7) > 0.72) c = shade(c, 0.88);
    if (ty % 8 == 0) return shade(c, 0.55);
    if (ty % 8 == 1) return shade(c, 1.12);
    if (tx == joint) return shade(c, 0.62);
    return c;
  });

  // --- The camper -------------------------------------------------------------
  // A gingham blanket: checks of four in 'back2' and white.
  page.fill(BackAtlas.blanket, (x, y, tx, ty) {
    final a = (tx ~/ 4).isEven, b = (ty ~/ 4).isEven;
    final c = a && b
        ? fit
        : (a || b ? mix(fit, _white, 0.55) : mix(fit, _white, 0.9));
    return cloth.tint(c, x, y, 0.08);
  });
  page.fill(BackAtlas.mattress, (x, y, tx, ty) {
    final c = paper.tint(0xFFECE6D8, x, y, 0.06);
    if (ty == 0 || ty == 15) return shade(c, 0.72);
    if (ty == 1 || ty == 14) return shade(c, 0.9);
    return tx % 6 == 0 ? mix(c, 0xFF7A96B8, 0.35) : c;
  });
  page.fill(BackAtlas.pillow, (x, y, tx, ty) {
    final c = cloth.tint(0xFFF2EEE4, x, y, 0.06);
    if (tx == 0 || ty == 0 || tx == 15 || ty == 15) return shade(c, 0.8);
    final dx = tx - 7.5, dy = ty - 7.5;
    return shade(c, 1.04 - 0.0016 * (dx * dx + dy * dy));
  });
  page.fill(BackAtlas.fur, (x, y, tx, ty) {
    return furAt(0xFF9C6A40, tx * 2, ty * 2, x, y);
  });
  page.fill(BackAtlas.tub, (x, y, tx, ty) {
    final c = plastic.tint(0xFFC8CCD0, x, y, 0.06);
    if (ty <= 2) return ty == 2 ? shade(c, 0.7) : mix(c, _white, 0.2);
    if (tx % 8 == 0) return shade(c, 0.86);
    // (What is inside, dim through the milky plastic.)
    if (ty > 6 && _h(tx ~/ 3, ty ~/ 3, 2) > 0.55) return shade(c, 0.78);
    return c;
  });
  page.fill(BackAtlas.tubLid, (x, y, tx, ty) {
    final c = plastic.tint(0xFF5A8CA8, x, y, 0.06);
    if (tx <= 1 || ty <= 1 || tx >= 14 || ty >= 14) return shade(c, 0.8);
    return tx == 7 || tx == 8 ? shade(c, 0.9) : c;
  });
  // A boho cushion: diamonds in the two colours on cream.
  page.fill(BackAtlas.cushion, (x, y, tx, ty) {
    final d = (tx - 7.5).abs() + (ty - 7.5).abs();
    final c = d < 3
        ? lining
        : d < 5
        ? 0xFFF2E6C8
        : d < 7.5
        ? fit
        : (tx + ty).isEven
        ? mix(fit, 0xFFF2E6C8, 0.6)
        : 0xFFF2E6C8;
    return cloth.tint(c, x, y, 0.08);
  });

  // --- The lounge -------------------------------------------------------------
  // The couch: a soft corded cloth in 'back2'.
  page.fill(BackAtlas.couch, (x, y, tx, ty) {
    // Soft woven cloth: a fine slub, a piped seam round each 16 texels.
    final c = cloth.tint(fit, x, y, 0.1);
    if (tx % 16 == 0 || ty % 16 == 0) return shade(c, 0.74);
    if (tx % 16 == 1 || ty % 16 == 1) return mix(c, _white, 0.12);
    return (tx * 7 + ty * 3) % 11 == 0 ? shade(c, 0.93) : c;
  });
  page.fill(BackAtlas.bulb, (x, y, tx, ty) {
    final dx = tx - 3.5, dy = ty - 3.5;
    final q = math.sqrt(dx * dx + dy * dy);
    if (q > 3.6) return 0xFF2A3424;
    return mix(0xFFF0D890, _white, (1 - q / 3.6) * 0.5);
  });
  page.fill(BackAtlas.wire, (x, y, tx, ty) {
    return ty.isEven ? 0xFF243020 : 0xFF34402C;
  });

  // --- The tools --------------------------------------------------------------
  page.fill(BackAtlas.pegboard, (x, y, tx, ty) {
    final row = ty < _tools.length ? _tools[ty] : '';
    final t = tx < row.length ? row[tx] : '.';
    final c = board.tint(0xFFC8A272, x, y, 0.1);
    switch (t) {
      case '#':
        return chrome.tint(0xFFB4B8BE, x, y, 0.2);
      case 'r':
        return plastic.tint(0xFFC8302C, x, y, 0.1);
      case 'y':
        return plastic.tint(0xFFF2C230, x, y, 0.1);
      case 'b':
        return plastic.tint(0xFF2A62D8, x, y, 0.1);
      case 'k':
        return plastic.tint(0xFF1C1C20, x, y, 0.1);
    }
    if (tx == 0 || ty == 0 || tx == 63 || ty == 31) return shade(c, 0.7);
    return tx % 4 == 2 && ty % 4 == 2 ? shade(c, 0.4) : c;
  });
  page.fill(BackAtlas.chest, (x, y, tx, ty) {
    final c = enamel.tint(fit, x, y, 0.06);
    if (tx <= 1 || tx >= 30) return shade(c, 0.82);
    // Drawers: shallow ones up top, deep ones below.
    const lines = [0, 5, 9, 13, 18, 24, 31];
    if (lines.contains(ty)) return shade(c, 0.45);
    for (var i = 0; i + 1 < lines.length; i++) {
      if (ty == lines[i] + 1 && tx > 5 && tx < 26) {
        return chrome.tint(0xFFC4C8CE, x, y, 0.18);
      }
    }
    return c;
  });
  page.fill(BackAtlas.chestSide, (x, y, tx, ty) {
    final c = enamel.tint(shade(fit, 0.9), x, y, 0.06);
    if (ty >= 3 && ty <= 6 && tx > 3 && tx < 12 && tx.isEven) {
      return shade(c, 0.5);
    }
    return c;
  });
  page.fill(BackAtlas.chestTop, (x, y, tx, ty) {
    if (tx == 0 || ty == 0 || tx == 15 || ty == 15) return shade(fit, 0.7);
    final c = rubber.tint(0xFF202024, x, y, 0.1);
    return ty % 3 == 0 ? shade(c, 0.7) : c;
  });
  page.fill(BackAtlas.toolbox, (x, y, tx, ty) {
    final c = enamel.tint(0xFF2E4A8C, x, y, 0.08);
    if (ty == 5 || ty == 6) return shade(c, 0.5);
    if (ty == 4 && (tx == 3 || tx == 12)) return 0xFFC4C8CE;
    return c;
  });
  page.fill(BackAtlas.can, (x, y, tx, ty) {
    final c = enamel.tint(0xFFB8282A, x, y, 0.08);
    if (tx == 0 || ty == 0 || tx == 15 || ty == 15) return shade(c, 0.7);
    // The pressed X.
    final a = (tx - ty).abs(), b = (tx + ty - 15).abs();
    if ((a <= 1 || b <= 1) && tx > 2 && tx < 13) return shade(c, 1.25);
    return c;
  });

  // --- Bikes and boards -------------------------------------------------------
  page.fill(BackAtlas.frame, (x, y, tx, ty) {
    final c = enamel.tint(fit, x, y, 0.05);
    return ty == 1 ? mix(c, _white, 0.35) : (ty >= 6 ? shade(c, 0.8) : c);
  });
  page.fill(BackAtlas.tyre, (x, y, tx, ty) {
    final c = rubber.tint(0xFF1E1E22, x, y, 0.1);
    return (tx + (ty ~/ 2)) % 4 == 0 ? shade(c, 1.5) : c;
  });
  page.fill(BackAtlas.saddle, (x, y, tx, ty) {
    final c = vinyl.tint(0xFF222226, x, y, 0.12);
    return ty == 0 ? mix(c, _white, 0.15) : c;
  });
  page.fill(BackAtlas.grips, (x, y, tx, ty) {
    final c = rubber.tint(0xFF2A2A2E, x, y, 0.1);
    return tx.isEven ? shade(c, 0.7) : c;
  });
  // Grip tape: black and gritty.
  page.fill(BackAtlas.grip, (x, y, tx, ty) {
    return _h(tx, ty, 9) > 0.85 ? 0xFF3A3A40 : 0xFF141416;
  });
  // Under a deck: its ply edge, a band in 'back2', two stripes and a
  // ring in the lining colour (no logos).
  page.fill(BackAtlas.deck, (x, y, tx, ty) {
    final ply = board.tint(0xFFD8B482, x, y, 0.12);
    if (ty <= 1 || ty >= 14) return ply;
    final u = tx / 31;
    final dx = tx - 22.0, dy = (ty - 7.5) * 1.6;
    final q = math.sqrt(dx * dx + dy * dy);
    if (q > 3 && q < 5) return lining;
    if (u > 0.12 && u < 0.88) {
      final s = (tx + ty) % 10;
      if (tx < 16 && (s == 0 || s == 1 || s == 5)) {
        return mix(lining, _white, 0.3);
      }
      return enamel.tint(fit, x, y, 0.05);
    }
    return ply;
  });
  page.fill(BackAtlas.urethane, (x, y, tx, ty) {
    return tx == 0 || tx == 7 ? 0xFFC8BC98 : 0xFFF2E8C8;
  });
  page.fill(BackAtlas.helmet, (x, y, tx, ty) {
    final c = enamel.tint(fit, x, y, 0.04);
    if (ty == 3) return mix(c, _white, 0.4);
    if (ty >= 7 && ty <= 9 && tx % 4 == 1) return _hole;
    return c;
  });

  // --- Car parts --------------------------------------------------------------
  final rust = grain('gunmetal');
  int rusty(int x, int y) {
    final c = rust.tint(0xFF8A5236, x, y, 0.22);
    return _h(x, y, 4) > 0.8 ? shade(c, 0.7) : c;
  }

  page.fill(BackAtlas.disc, (x, y, tx, ty) {
    final dx = tx - 15.5, dy = ty - 15.5;
    final q = math.sqrt(dx * dx + dy * dy);
    if (q > 15.6) return 0xFF6A4430;
    if (q > 9) {
      // The swept face: rust, rings where the pads ran.
      final c = rusty(x, y);
      return (q * 2).round() % 5 == 0 ? shade(c, 1.18) : c;
    }
    if (q < 2.2) return _hole;
    // The hat: painted dark, five stud holes.
    final a = math.atan2(dy, dx);
    final k = (a / (2 * math.pi / 5)).round() * 2 * math.pi / 5;
    final hx = 5.5 * math.cos(k), hy = 5.5 * math.sin(k);
    if ((dx - hx) * (dx - hx) + (dy - hy) * (dy - hy) < 1.6) return _hole;
    return q > 8 ? 0xFF2A2A2E : 0xFF3A3A40;
  });
  page.fill(BackAtlas.discEdge, (x, y, tx, ty) {
    final c = rusty(x, y);
    return ty >= 3 && ty <= 4 && tx % 3 != 0 ? _hole : c;
  });
  page.fill(BackAtlas.rust, (x, y, tx, ty) => rusty(x, y));

  // --- A four-wheeler ---------------------------------------------------------
  page.fill(BackAtlas.plastic, (x, y, tx, ty) {
    final c = plastic.tint(fit, x, y, 0.05);
    return ty == 2 ? mix(c, _white, 0.3) : c;
  });
  page.fill(BackAtlas.knobbly, (x, y, tx, ty) {
    final c = rubber.tint(0xFF1C1C20, x, y, 0.1);
    final row = ty ~/ 4;
    return (tx + row * 2) % 6 < 3 && ty % 4 != 3 ? shade(c, 1.6) : c;
  });
  page.fill(BackAtlas.seat, (x, y, tx, ty) {
    final c = vinyl.tint(0xFF1A1A1E, x, y, 0.12);
    return ty == 1 ? mix(c, _white, 0.14) : c;
  });

  // --- Lumber, crates, straps -------------------------------------------------
  // Pressure-treated pine: pale green-tan, the grain along the board,
  // a knot or two.
  page.fill(BackAtlas.plank, (x, y, tx, ty) {
    var c = board.tint(0xFFB8AE80, x, y, 0.16);
    if (_h(tx ~/ 5, ty, 11) > 0.7) c = shade(c, 0.9);
    final dx = tx - 20.0, dy = ty - 8.0;
    if (dx * dx + dy * dy * 3 < 5) return shade(c, 0.6);
    return ty == 0 || ty == 15 ? shade(c, 0.78) : c;
  });
  page.fill(BackAtlas.plankEnd, (x, y, tx, ty) {
    final dx = tx - 4.0, dy = ty - 18.0;
    final q = math.sqrt(dx * dx + dy * dy);
    final c = board.tint(0xFFD0C08C, x, y, 0.1);
    return q.round() % 3 == 0 ? shade(c, 0.82) : c;
  });
  page.fill(BackAtlas.strap, (x, y, tx, ty) {
    final c = cloth.tint(0xFF6CC83C, x, y, 0.12);
    if (ty == 0 || ty == 7) return shade(c, 0.6);
    return (ty == 2 || ty == 5) && tx.isEven ? mix(c, _white, 0.3) : c;
  });
  // A crate's side: a rim on top, a hand hole, slots in rows.
  page.fill(BackAtlas.crate, (x, y, tx, ty) {
    final c = plastic.tint(fit, x, y, 0.06);
    if (ty <= 2) return ty == 0 ? mix(c, _white, 0.25) : c;
    if (ty >= 4 && ty <= 6 && tx >= 11 && tx <= 20) return _hole;
    if (ty == 30 || ty == 31) return shade(c, 0.75);
    final inRow = (ty - 9) % 7, inCol = tx % 5;
    if (ty >= 9 && ty < 29 && inRow < 4 && inCol >= 1 && inCol <= 3) {
      return shade(c, 0.3);
    }
    return c;
  });
  // Into an open crate from above: its rim, the walls going down, its
  // slotted floor.
  page.fill(BackAtlas.crateTop, (x, y, tx, ty) {
    final c = plastic.tint(fit, x, y, 0.06);
    final edge = math.min(math.min(tx, 31 - tx), math.min(ty, 31 - ty));
    if (edge < 2) return mix(c, _white, 0.15);
    if (edge < 5) return shade(c, 0.62);
    return (tx + ty) % 4 == 0 ? shade(c, 0.3) : shade(c, 0.48);
  });

  // --- Hay, sacks, firewood ---------------------------------------------------
  page.fill(BackAtlas.hay, (x, y, tx, ty) {
    // Stalks along the bale, two twines round it.
    if (ty == 9 || ty == 22) return 0xFF8C6E3A;
    final run = _h(tx ~/ 4 + (ty * 7), ty, 5);
    final c = mix(0xFFD8B860, 0xFFF0D890, run);
    return _h(tx, ty, 6) > 0.86 ? shade(c, 0.74) : c;
  });
  page.fill(BackAtlas.hayEnd, (x, y, tx, ty) {
    if (tx == 4 || tx == 11) return 0xFF8C6E3A;
    final v = _h(tx, ty, 8);
    return v > 0.7 ? 0xFFB8963E : (v > 0.35 ? 0xFFE0C470 : 0xFFF0D890);
  });
  page.fill(BackAtlas.sack, (x, y, tx, ty) {
    // Woven plastic: a fine basket weave, darker where it folds.
    final weave = (tx.isEven) != (ty.isEven) ? 1.08 : 0.94;
    final c = shade(0xFF4E5250, weave);
    return _h(tx ~/ 8, ty ~/ 3, 12) > 0.8 ? shade(c, 0.8) : c;
  });
  page.fill(BackAtlas.bark, (x, y, tx, ty) {
    final ridge = (_h(ty ~/ 3, 1, 13) * 4).floor();
    final c = mix(0xFF5A3E2A, 0xFF7A5A3C, _h(tx ~/ 3, ty ~/ 2, 14));
    return (tx + ridge) % 5 == 0 ? shade(c, 0.6) : c;
  });
  page.fill(BackAtlas.logEnd, (x, y, tx, ty) {
    final dx = tx - 7.5, dy = ty - 7.5;
    final q = math.sqrt(dx * dx + dy * dy);
    if (q > 7) return 0xFF5A3E2A;
    final c = mix(0xFFE0C08C, 0xFFC89C64, q / 7);
    if ((q * 1.4).round() % 3 == 0) return shade(c, 0.86);
    // (A split along it.)
    if ((dx - dy * 0.3).abs() < 0.5 && q > 2) return shade(c, 0.55);
    return c;
  });
  // Checker plate: raised dashes, each cell turned the other way.
  page.fill(BackAtlas.plate, (x, y, tx, ty) {
    final c = chrome.tint(0xFFB8BCC2, x, y, 0.14);
    final u = tx % 4, v = ty % 4, turn = (tx ~/ 4 + ty ~/ 4).isEven;
    final on = turn ? u == v && u < 3 : u + v == 3 && v > 0;
    if (on) return mix(c, _white, 0.35);
    final under = turn ? u == v - 1 : u + v == 4;
    return under ? shade(c, 0.7) : c;
  });
  page.fill(BackAtlas.mat, (x, y, tx, ty) {
    final c = rubber.tint(mix(shade(lining, 0.5), 0xFF26272B, 0.5), x, y);
    return ty % 4 == 0 ? shade(c, 0.6) : c;
  });
  // A tarp: heavy vinyl in the fit-out colour, soft creases running
  // across it (it tiles: no hem in it).
  page.fill(BackAtlas.tarp, (x, y, tx, ty) {
    var c = vinyl.tint(fit, x, y, 0.03);
    // (Long soft creases across it, seamless over the tile.)
    final crease = math.sin(2 * math.pi * (2 * tx + ty) / 32);
    c = shade(c, 1 + crease * 0.025);
    return c;
  });
  // Its clear window: dark, a pale glint, the stitched hem round it.
  page.fill(BackAtlas.tarpWindow, (x, y, tx, ty) {
    if (tx < 2 || ty < 2 || tx > 13 || ty > 13) {
      return shade(vinyl.tint(fit, x, y, 0.08), 0.8);
    }
    final g = (tx - ty).abs() < 2 && tx > 3 && tx < 10;
    return g ? 0xFF9AA4A8 : 0xFF2E3438;
  });
  // Rope: twisted pale cord.
  page.fill(BackAtlas.rope, (x, y, tx, ty) {
    return (tx + ty) % 3 == 0 ? 0xFFB8AE90 : 0xFFE4DCC4;
  });
  // The bar: a dark wood counter top with a chrome edge, a front of
  // tongue-and-groove boards in the lining colour, the shelves' back
  // a mirror-dark panel.
  final barWood = mix(0xFF5A3A24, lining, 0.3);
  page.fill(BackAtlas.counterTop, (x, y, tx, ty) {
    if (ty <= 1 || ty >= 14) return chrome.tint(0xFFD8DCE0, x, y, 0.1);
    final c = board.tint(barWood, x, y, 0.15);
    return (ty * 5 + tx ~/ 8) % 9 == 0 ? shade(c, 0.85) : c;
  });
  page.fill(BackAtlas.counterFront, (x, y, tx, ty) {
    final c = board.tint(mix(0xFFC8975E, lining, 0.5), x, y, 0.15);
    if (tx % 5 == 0) return shade(c, 0.7);
    if (tx % 5 == 1) return mix(c, _white, 0.1);
    return c;
  });
  page.fill(BackAtlas.shelfBack, (x, y, tx, ty) {
    final c = 0xFF1E2226;
    return (tx + ty * 2) % 13 == 0 ? 0xFF3C4650 : c;
  });
}

/// Paints the fitted interiors' tiles (a show van's, a sound wall's, a
/// camp kitchen's) on [page]: [lining] the 'back' colour, [fit] the
/// 'back2' colour. Only a car with one of them carries them.
void paintFittedBack(CabinPage page, {required int lining, required int fit}) {
  final carpet = grain('carpet'), board = grain('board');
  final chrome = grain('chrome'), cloth = grain('jersey_dark_b');
  final enamel = grain('enamel');
  final wood = mix(0xFFC8975E, lining, 0.45);
  final barWood = mix(0xFF5A3A24, lining, 0.3);

  // --- A show van -------------------------------------------------------------
  // Button-tufted padding: diamonds of velvet pulled down to a button
  // at each corner, a soft light on each pillow's upper side.
  page.fill(BackAtlas.tufted, (x, y, tx, ty) {
    // (Diamonds eight texels across: the tile holds two each way.)
    final u = (tx + ty) % 8, v = (tx - ty) % 8;
    final c = cloth.tint(lining, x, y, 0.06);
    if (u == 0 && v == 0) return mix(shade(lining, 0.35), 0xFFE8D9A0, 0.55);
    if (u == 0 || v == 0) return shade(c, 0.62);
    if (u == 1 || v == 1) return shade(c, 0.84);
    if (u == 7 || v == 7) return shade(c, 0.9);
    return mix(c, _white, u + v < 9 ? 0.12 : 0.03);
  });
  // The floor: squares of the fit-out's colour and white, polished.
  page.fill(BackAtlas.checker, (x, y, tx, ty) {
    final dark = (tx ~/ 8 + ty ~/ 8).isEven;
    final c = enamel.tint(dark ? fit : 0xFFF2EFE6, x, y, 0.05);
    return tx % 8 == 0 || ty % 8 == 0 ? shade(c, 0.86) : c;
  });
  // A cabinet's door: a framed panel of stained wood, a brass-ringed
  // porthole in it, a knob.
  page.fill(BackAtlas.porthole, (x, y, tx, ty) {
    final c = board.tint(barWood, x, y, 0.14);
    if (tx == 0 || ty == 0 || tx == 15 || ty == 15) return shade(c, 0.55);
    final dx = tx - 7.5, dy = ty - 6.5;
    final q = math.sqrt(dx * dx + dy * dy);
    if (q < 3.0) {
      // (Glass: dark, a glint across its upper left.)
      return dx + dy < -2.2 ? 0xFF9CC4D8 : 0xFF24303A;
    }
    if (q < 4.3) return chrome.tint(0xFFD8B45A, x, y, 0.12);
    if (tx >= 12 && tx <= 13 && ty >= 12 && ty <= 13) return 0xFFE0C068;
    if (tx == 1 || ty == 1) return mix(c, _white, 0.12);
    if (tx == 14 || ty == 14) return shade(c, 0.78);
    return c;
  });
  // The control panel: brushed metal, a row of rocker switches, two
  // dials, pilot lights.
  page.fill(BackAtlas.panel, (x, y, tx, ty) {
    final c = chrome.tint(0xFF8C9298, x, y, 0.08);
    if (tx == 0 || ty == 0 || tx == 31 || ty == 15) return shade(c, 0.5);
    // Two dials on the left.
    for (final cx in const [5.5, 13.5]) {
      final dx = tx - cx, dy = ty - 5.5;
      final q = math.sqrt(dx * dx + dy * dy);
      if (q < 2.6) {
        // (A needle from the middle up to the right.)
        return (dx - dy * -0.6).abs() < 0.6 && dy < 0.5 && dx > -0.5
            ? 0xFFE8742A
            : 0xFFF0ECE0;
      }
      if (q < 3.6) return 0xFF202226;
    }
    // Pilot lights on the right: green, amber, red.
    if (ty >= 3 && ty <= 4) {
      for (final (lx, lc) in const [
        (20, 0xFF58D878),
        (24, 0xFFF2C440),
        (28, 0xFFE0483C),
      ]) {
        if (tx >= lx && tx <= lx + 1) return lc;
      }
    }
    // Rockers along the foot.
    if (ty >= 10 && ty <= 13 && tx >= 3 && tx <= 28) {
      final k = (tx - 3) % 4;
      if (k == 3) return c;
      return ty <= 11 ? 0xFF3A3E44 : 0xFF16181C;
    }
    return c;
  });

  // --- A sound wall -----------------------------------------------------------
  // A speaker in its box: black carpet, a ring, the cone, its dust cap
  // in the fit-out's colour.
  page.fill(BackAtlas.speaker, (x, y, tx, ty) {
    final box = carpet.tint(0xFF24262A, x, y, 0.2);
    if (tx == 0 || ty == 0 || tx == 15 || ty == 15) return shade(box, 0.6);
    final dx = tx - 7.5, dy = ty - 7.5;
    final q = math.sqrt(dx * dx + dy * dy);
    if (q > 6.9) return box;
    if (q > 5.9) return chrome.tint(0xFFB8BCC4, x, y, 0.12);
    if (q > 5.0) return 0xFF101114;
    if (q < 2.1) return dx + dy < -1.0 ? mix(fit, _white, 0.35) : fit;
    // (The cone: dark paper, lit a little from the upper left.)
    return shade(0xFF34363C, 1.0 - 0.05 * (dx + dy) / 5);
  });
  // Two horns: flared mouths, bright rims.
  page.fill(BackAtlas.horns, (x, y, tx, ty) {
    final box = carpet.tint(0xFF24262A, x, y, 0.2);
    if (tx == 0 || ty == 0 || tx == 15 || ty == 15) return shade(box, 0.6);
    final dx = (tx % 8) - 3.5, dy = ty - 7.5;
    final q = math.max(dx.abs() / 3.2, dy.abs() / 5.6);
    if (q > 1) return box;
    if (q > 0.8) return chrome.tint(0xFFC8CCD2, x, y, 0.1);
    return q < 0.3 ? 0xFF08080A : shade(0xFF50545A, 1 - q * 0.7);
  });

  // --- A camp kitchen ---------------------------------------------------------
  // A cupboard's door: boards in a frame, a pull at its top.
  page.fill(BackAtlas.cupboard, (x, y, tx, ty) {
    final c = board.tint(shade(wood, 1.06), x, y, 0.16);
    if (tx == 0 || ty == 0 || tx == 15 || ty == 15) return shade(c, 0.55);
    if (ty == 3 && tx >= 5 && tx <= 10) return 0xFFD8DCE0;
    if (ty == 4 && tx >= 5 && tx <= 10) return shade(c, 0.6);
    if (tx <= 2 || ty <= 1 || tx >= 13 || ty >= 13) return shade(c, 0.9);
    return tx % 4 == 0 ? shade(c, 0.82) : c;
  });
  // The unit's top: a steel sink on the left, two gas rings on the
  // right.
  page.fill(BackAtlas.hob, (x, y, tx, ty) {
    final steel = chrome.tint(0xFFC4C8CE, x, y, 0.08);
    if (tx == 0 || ty == 0 || tx == 31 || ty == 15) return shade(steel, 0.6);
    if (tx >= 2 && tx <= 12 && ty >= 2 && ty <= 13) {
      // The bowl, its plug, a tap at its back.
      if (tx == 2 || ty == 2) return shade(steel, 0.55);
      if (tx == 12 || ty == 13) return mix(steel, _white, 0.3);
      if (tx == 7 && ty == 8) return 0xFF202226;
      return shade(steel, 0.78);
    }
    for (final cx in const [18.5, 26.5]) {
      final dx = tx - cx, dy = ty - 7.5;
      final q = math.sqrt(dx * dx + dy * dy);
      if (q < 1.2) return 0xFF2848C8;
      if (q < 2.4) return 0xFF16181C;
      if (q < 3.4) return 0xFF54585E;
      // (The pan stand's four arms.)
      if (q < 4.6 && (dx.abs() < 0.6 || dy.abs() < 0.6)) return 0xFF16181C;
    }
    return steel;
  });
}

/// The fairy lights' bulbs lit (the lit cabin page): warm and bright.
void litBulbs(CabinPage lit) {
  lit.fill(BackAtlas.bulb, (x, y, tx, ty) {
    final dx = tx - 3.5, dy = ty - 3.5;
    final q = math.sqrt(dx * dx + dy * dy);
    if (q > 3.6) return 0xFF6A5A30;
    return mix(0xFFFFD050, _white, (1 - q / 3.6) * 0.8);
  });
}
