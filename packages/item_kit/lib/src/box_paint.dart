part of 'paint.dart';

/// A box's page: each box's walls in a strip with its top under it (as
/// many texels as the game shows: [BoxPlan.texels] a metre), then what
/// every box shares: the inside, the flute at a cut edge, packing
/// peanuts, a slice, swatches.
abstract final class BoxAtlas {
  static const innerWall = Tex(0, 172, 64, 32);
  static const floor = Tex(64, 172, 48, 32);
  static const plainOut = Tex(112, 172, 32, 32);
  static const peanuts = Tex(144, 172, 48, 48);
  static const slice = Tex(192, 172, 48, 48);
  static const innerFlap = Tex(0, 204, 64, 16);
  static const itemA = Tex(64, 204, 16, 16);
  static const itemB = Tex(80, 204, 16, 16);
  static const itemC = Tex(96, 204, 16, 16);

  /// A cut edge across the flutes, and one along them.
  static const flute = Tex(0, 220, 128, 4);
  static const fluteSide = Tex(0, 224, 128, 4);

  static Tex _sw(int i) => Tex(i * 16.0, 232, 16, 16);
  static final crease = _sw(0),
      handle = _sw(1),
      handleLit = _sw(2),
      boardEdge = _sw(3),
      crust = _sw(4);
  static Tex itemTop(int i) => _sw(5 + i);
}

/// Wall [i] of [u] on the page (a box: front, right, back, left; a slice
/// box: right, back, left).
Tex boxFaceTex(BoxUnit u, int i) {
  var x = u.bx;
  for (var k = 0; k < i; k++) {
    x += u.faces[k];
  }
  return Tex(
    x.toDouble(),
    u.by.toDouble(),
    u.faces[i].toDouble(),
    u.hT.toDouble(),
  );
}

/// [u]'s top on the page.
Tex boxTopTex(BoxUnit u) => Tex(
  u.bx.toDouble(),
  (u.by + u.hT).toDouble(),
  u.wT.toDouble(),
  u.dT.toDouble(),
);

const _boxPaper = 0xFFF4EEDC, _boxInkDark = 0xFF26262B;

/// A region being painted, in its own texels (clipped to it).
class _BoxArt {
  _BoxArt(this.p, Tex t)
    : x0 = t.x.toInt(),
      y0 = t.y.toInt(),
      w = t.w.toInt(),
      h = t.h.toInt(),
      tex = t;
  final _Page p;
  final Tex tex;
  final int x0, y0, w, h;

  bool has(int x, int y) => x >= 0 && y >= 0 && x < w && y < h;
  int get(int x, int y) => has(x, y) ? p.get(x0 + x, y0 + y) : 0;
  void set(int x, int y, int c) {
    if (has(x, y)) p.set(x0 + x, y0 + y, c);
  }

  void rect(int x, int y, int rw, int rh, int c) {
    for (var j = y; j < y + rh; j++) {
      for (var i = x; i < x + rw; i++) {
        set(i, j, c);
      }
    }
  }

  /// The texel at ([x], [y]) darker or lighter by [k].
  void light(int x, int y, double k) {
    if (!has(x, y)) return;
    final c = get(x, y);
    set(x, y, k <= 1 ? shade(c, k) : mix(c, 0xFFFFFFFF, k - 1));
  }

  void tint(int x, int y, int c, double t) {
    if (has(x, y)) set(x, y, mix(get(x, y), c, t));
  }
}

const _boxIcons = [
  // Fragile: a glass.
  ['#...#', '#...#', '.###.', '..#..', '..#..', '..#..', '.###.'],
  // This way up.
  ['..#..', '.###.', '#.#.#', '..#..', '..#..', '.....', '#####'],
  // Keep dry: an umbrella.
  ['.###.', '#####', '#.#.#', '..#..', '..#..', '#.#..', '.#...'],
];

class _BoxPaint {
  _BoxPaint(this.p, this.plan)
    : d = plan.design,
      out = switch (plan.material) {
        'white' => boxWhite,
        'board' => boxBoard,
        'printed' => _col(plan.design, 'boxColour'),
        _ => boxKraft,
      },
      inn = switch (plan.material) {
        'board' => shade(boxBoard, 0.95),
        'printed' => _col(plan.design, 'boxInside'),
        _ => boxKraftInside,
      };
  final _Page p;
  final BoxPlan plan;
  final GameItemDesign d;
  final int out, inn;

  late final accent = _col(d, 'boxAccent'), ink = _col(d, 'boxInk');
  late final tape = _col(d, 'boxTape');
  double get k => plan.texels;
  double get wear => plan.wear;

  /// The outside's own texel: the owner's pressed-board tile in the
  /// box's colour (paper for a white mailer), the flutes showing faintly
  /// through a corrugated wall.
  int outAt(int x, int y) => switch (plan.material) {
    'white' => _paperTile.texel(out, x, y, gain: 0.7),
    'board' => _boardTile.texel(out, x, y, gain: 0.8),
    _ => _boardTile.texel(out, x, y, gain: 0.3),
  };

  int inAt(int x, int y) => shade(
    _boardTile.texel(inn, x, y, gain: 0.55),
    plan.fluted && x.isEven ? 0.94 : 1,
  );

  void ground(_BoxArt a) {
    for (var y = 0; y < a.h; y++) {
      for (var x = 0; x < a.w; x++) {
        a.set(x, y, outAt(a.x0 + x, a.y0 + y));
      }
    }
  }

  /// A wall: its ground, a rubbed top edge, a corner fold and the dirt
  /// along the bottom.
  void wallGround(_BoxArt a) {
    ground(a);
    for (var x = 0; x < a.w; x++) {
      a.light(x, 0, 1.1);
      a.light(x, a.h - 1, 0.86);
    }
    for (var y = 0; y < a.h; y++) {
      a.light(0, y, 0.93);
    }
  }

  void topGround(_BoxArt a) {
    ground(a);
    for (var x = 0; x < a.w; x++) {
      a.light(x, 0, 1.07);
      a.light(x, a.h - 1, 1.07);
    }
    for (var y = 0; y < a.h; y++) {
      a.light(0, y, 1.07);
      a.light(a.w - 1, y, 1.07);
    }
  }

  // ---------------------------------------------------------- common

  void common() {
    final r = math.Random(plan.seed);
    // Inside walls: darker toward the floor in bands.
    final iw = _BoxArt(p, BoxAtlas.innerWall);
    const bands = [0.97, 0.88, 0.78, 0.68];
    for (var y = 0; y < iw.h; y++) {
      for (var x = 0; x < iw.w; x++) {
        iw.set(x, y, shade(inAt(x, y), bands[y * 4 ~/ iw.h]));
      }
    }
    final fl = _BoxArt(p, BoxAtlas.floor);
    for (var y = 0; y < fl.h; y++) {
      for (var x = 0; x < fl.w; x++) {
        final edge = math.min(
          math.min(x, fl.w - 1 - x),
          math.min(y, fl.h - 1 - y),
        );
        var c = shade(
          _boardTile.texel(inn, x, y, gain: 0.5),
          plan.fluted && y.isEven ? 0.6 : 0.64,
        );
        if (edge == 0) c = shade(c, 0.72);
        if (edge == 1) c = shade(c, 0.88);
        fl.set(x, y, c);
      }
    }
    // (Where the bottom flaps meet.)
    for (var x = 1; x < fl.w - 1; x++) {
      fl.light(x, fl.h ~/ 2, 0.66);
      fl.light(x, fl.h ~/ 2 - 1, 1.08);
    }
    final ifl = _BoxArt(p, BoxAtlas.innerFlap);
    for (var y = 0; y < ifl.h; y++) {
      for (var x = 0; x < ifl.w; x++) {
        ifl.set(x, y, shade(inAt(x, y), y == 0 ? 0.86 : 1));
      }
    }
    ground(_BoxArt(p, BoxAtlas.plainOut));
    // The flute: two liners, the wave between them.
    const kraft = boxKraftInside;
    final liner = mix(kraft, 0xFFFFFFFF, 0.24);
    final fz = _BoxArt(p, BoxAtlas.flute), fs = _BoxArt(p, BoxAtlas.fluteSide);
    for (var x = 0; x < 128; x++) {
      fz.set(x, 0, liner);
      fz.set(x, 3, shade(liner, 0.92));
      fz.set(x, 1, shade(kraft, x.isEven ? 0.5 : 0.92));
      fz.set(x, 2, shade(kraft, x.isOdd ? 0.5 : 0.92));
      fs.set(x, 0, liner);
      fs.set(x, 3, shade(liner, 0.92));
      fs.set(x, 1, shade(kraft, 0.74));
      fs.set(x, 2, shade(kraft, 0.66));
    }
    p.fill(BoxAtlas.crease, shade(out, 0.9));
    p.fill(BoxAtlas.handle, 0xFF26262B);
    p.fill(BoxAtlas.handleLit, 0xFF50535E);
    p.fill(BoxAtlas.boardEdge, shade(out, 0.68));
    p.fill(BoxAtlas.crust, 0xFFC98A3C);
    // The things inside: a carton, a can, a flat case (their sides read
    // top to bottom).
    void column(Tex t, int Function(int y) at) {
      final a = _BoxArt(p, t);
      for (var y = 0; y < 16; y++) {
        a.rect(0, y, 16, 1, at(y));
      }
    }

    const cyan = 0xFF19D3F0, pink = 0xFFFF3EA5, yellow = 0xFFF2E26B;
    column(
      BoxAtlas.itemA,
      (y) => y == 0
          ? mix(cyan, 0xFFFFFFFF, 0.3)
          : y >= 4 && y <= 6
          ? _boxPaper
          : y == 7
          ? 0xFF2E3A6E
          : y >= 14
          ? shade(cyan, 0.8)
          : cyan,
    );
    column(
      BoxAtlas.itemB,
      (y) => y <= 1 || y >= 14
          ? 0xFFC8CDD6
          : y >= 6 && y <= 9
          ? yellow
          : y == 2
          ? mix(pink, 0xFFFFFFFF, 0.3)
          : pink,
    );
    column(
      BoxAtlas.itemC,
      (y) => y >= 9 && y <= 11
          ? 0xFF8A4BFF
          : y >= 14
          ? shade(yellow, 0.8)
          : yellow,
    );
    p.fill(BoxAtlas.itemTop(0), mix(cyan, 0xFFFFFFFF, 0.22));
    p.fill(BoxAtlas.itemTop(1), 0xFFD9DDE4);
    p.fill(BoxAtlas.itemTop(2), mix(yellow, 0xFFFFFFFF, 0.25));
    _peanuts(r);
    _slice(r);
  }

  /// Packing peanuts from above: pale foam eights, each with its shade
  /// and the dark between them.
  void _peanuts(math.Random r) {
    final a = _BoxArt(p, BoxAtlas.peanuts);
    final dark = mix(shade(inn, 0.5), 0xFF8C8676, 0.5);
    a.rect(0, 0, a.w, a.h, dark);
    const white = 0xFFF1ECDD, mint = 0xFFBFE6CF;
    void blob(int cx, int cy, int c) {
      for (var y = -2; y <= 2; y++) {
        for (var x = -2; x <= 2; x++) {
          if (x * x + y * y > 5) continue;
          a.set(
            cx + x,
            cy + y,
            x + y >= 2
                ? shade(c, 0.82)
                : x + y <= -3
                ? mix(c, 0xFFFFFFFF, 0.6)
                : c,
          );
        }
      }
    }

    for (var i = 0; i < 150; i++) {
      final cx = r.nextInt(a.w), cy = r.nextInt(a.h);
      final c = i % 9 == 4 ? mint : white;
      final (dx, dy) = const [(3, 1), (1, 3), (3, -1), (-1, 3)][r.nextInt(4)];
      // (Its shadow on what lies under it.)
      for (var y = -2; y <= 3; y++) {
        for (var x = -2; x <= 3; x++) {
          if ((x - 1) * (x - 1) + (y - 1) * (y - 1) <= 5) {
            a.tint(cx + x, cy + y, dark, 0.45);
            a.tint(cx + dx + x, cy + dy + y, dark, 0.45);
          }
        }
      }
      blob(cx, cy, c);
      blob(cx + dx, cy + dy, c);
    }
  }

  /// A pizza slice from above: crust at the back, the tip to the front.
  void _slice(math.Random r) {
    final a = _BoxArt(p, BoxAtlas.slice);
    const cheese = 0xFFF2C84A, sauce = 0xFFC8452E, crust = 0xFFC98A3C;
    for (var y = 0; y < a.h; y++) {
      for (var x = 0; x < a.w; x++) {
        a.set(
          x,
          y,
          y < 2
              ? mix(crust, 0xFFFFFFFF, 0.25)
              : y < 7
              ? crust
              : y == 7
              ? sauce
              : (x * 7 + y * 3) % 11 == 0
              ? mix(cheese, 0xFFFFFFFF, 0.35)
              : cheese,
        );
      }
    }
    for (final (px, py) in const [
      (15, 14),
      (31, 13),
      (23, 23),
      (20, 33),
      (27, 30),
    ]) {
      for (var y = -3; y <= 3; y++) {
        for (var x = -3; x <= 3; x++) {
          final q = x * x + y * y;
          if (q > 10) continue;
          a.set(px + x, py + y, q > 5 ? shade(sauce, 0.78) : sauce);
        }
      }
      a.set(px - 1, py - 1, mix(sauce, 0xFFFFFFFF, 0.35));
    }
    for (var i = 0; i < 7; i++) {
      final y = 10 + r.nextInt(26);
      final half = (24 * (1 - y / 48) * 0.7).round();
      a.set(24 - half + r.nextInt(2 * half + 1), y, 0xFF3F8A3A);
    }
  }

  // ---------------------------------------------------------- marks

  /// Packing tape over [w] by [h] texels: what is under it shows through
  /// its tint, a sheen along one edge, darker edges; [ragged]: the end
  /// it was torn at (0 none, 1 the far end, -1 the near end).
  void tapeOn(
    _BoxArt a,
    int x,
    int y,
    int w,
    int h, {
    required bool across,
    int ragged = 0,
    int? colour,
    double cover = 0.42,
  }) {
    final c = colour ?? tape;
    final len = across ? w : h, wide = across ? h : w;
    for (var i = 0; i < len; i++) {
      for (var j = 0; j < wide; j++) {
        if (ragged != 0 &&
            (ragged > 0 ? i == len - 1 : i == 0) &&
            (j % 3 == 1)) {
          continue;
        }
        final px = across ? x + i : x + j, py = across ? y + j : y + i;
        if (!a.has(px, py)) continue;
        var t = mix(a.get(px, py), c, cover);
        if (j == 0 || j == wide - 1) {
          t = shade(mix(a.get(px, py), c, cover + 0.15), 0.9);
        } else if (j == 1 && wide > 3 && (i * 5 + x + y) % 7 != 3) {
          t = mix(t, 0xFFFFFFFF, 0.42);
        }
        a.set(px, py, t);
      }
    }
  }

  int get tapeWide => math.max(3, (0.05 * k).round());
  int get tapeDown => math.max(3, (0.075 * k).round());

  /// A shipping label at ([x], [y]): paper, a dark header, address
  /// lines, a bar code and a priority mark.
  void labelOn(_BoxArt a, int x, int y, int lw, int lh, math.Random r) {
    for (var i = 1; i <= lw; i++) {
      a.light(x + i, y + lh, 0.8);
    }
    for (var j = 1; j < lh; j++) {
      a.light(x + lw, y + j, 0.86);
    }
    a.rect(x, y, lw, lh, _boxPaper);
    for (var i = 0; i < lw; i++) {
      a.set(x + i, y + lh - 1, shade(_boxPaper, 0.9));
    }
    const grey = 0xFF6A6670;
    final head = math.max(3, (lw * 0.4).round());
    a.rect(x + 1, y + 1, head, lh >= 9 ? 2 : 1, _boxInkDark);
    if (lw >= 12) a.rect(x + lw - 3, y + 1, 2, 2, 0xFFFF3EA5);
    final codeRows = lh >= 9 ? 2 : 1;
    final codeY = y + lh - 1 - codeRows;
    var row = y + (lh >= 9 ? 4 : 3);
    for (final part in const [0.75, 0.5, 0.62, 0.4]) {
      if (row >= codeY - 1) break;
      a.rect(x + 1, row, math.max(2, ((lw - 2) * part).round()), 1, grey);
      row += 2;
    }
    var i = x + 1;
    while (i < x + lw - 1) {
      final bar = 1 + r.nextInt(2);
      a.rect(i, codeY, math.min(bar, x + lw - 1 - i), codeRows, _boxInkDark);
      i += bar + 1;
    }
  }

  /// The handling icons, their right bottom corner at ([x1], [y1]): as
  /// many of the three as fit in [room] texels.
  void iconsOn(_BoxArt a, int x1, int y1, int room) {
    final n = math.min(3, room ~/ 8);
    for (var i = 0; i < n; i++) {
      final x = x1 - (n - i) * 8 + 1, y = y1 - 9;
      for (var j = 0; j < 9; j++) {
        for (var q = 0; q < 7; q++) {
          final frame = j == 0 || j == 8 || q == 0 || q == 6;
          final on = frame || _boxIcons[i][j - 1].codeUnitAt(q - 1) == 0x23;
          if (on) a.tint(x + q, y + j, ink, 0.85);
        }
      }
    }
  }

  /// A marker's arrow (this way up) with a wavy line under it, in the
  /// box ([x], [y], [w], [h]).
  void arrowOn(_BoxArt a, int x, int y, int w, int h) {
    if (w < 7 || h < 8) return;
    final cx = x + w ~/ 2;
    final tall = math.min(h - 4, math.max(6, (0.16 * k).round()));
    final bot = y + h - 5, top = bot - tall;
    final head = math.min(math.min(4, w ~/ 2 - 1), tall ~/ 2);
    final fat = tall >= 9 ? 2 : 1;
    for (var j = top; j <= bot; j++) {
      // (A hand's line: it wanders a texel.)
      final lean = (j - top) % 6 == 5 ? 1 : 0;
      a.rect(cx + lean, j, fat, 1, ink);
    }
    for (var s = 1; s <= head; s++) {
      a.rect(cx - s, top + s, fat, 1, ink);
      a.rect(cx + s, top + s, fat, 1, ink);
    }
    final half = math.min(w ~/ 2 - 1, head + 3);
    for (var i = -half; i <= half + 1; i++) {
      a.set(cx + i, y + h - 2 + ((i + 8) % 4 < 2 ? 0 : 1), ink);
    }
  }

  /// A word in marker, underlined, in the box; an arrow if it has no
  /// room.
  void wordOn(_BoxArt a, int x, int y, int w, int h) {
    final word = boxWordOf(d);
    for (final s in const [2, 1]) {
      final tw = (word.length * 4 - 1) * s, th = 5 * s;
      if (tw + 2 > w || th + 4 > h) continue;
      p.text(a.tex, word, x + w / 2, y + (h - 3) / 2, s, s, ink, null);
      final x0 = x + (w - tw) ~/ 2;
      for (var i = -1; i <= tw; i++) {
        a.set(
          x0 + i,
          y + (h - 3) ~/ 2 + th ~/ 2 + 2 + ((i + 8) % 5 < 3 ? 0 : 1),
          ink,
        );
      }
      return;
    }
    arrowOn(a, x, y, w, h);
  }

  void scribbleOn(_BoxArt a, String kind, int x, int y, int w, int h) {
    if (kind == 'word') {
      wordOn(a, x, y, w, h);
    } else if (kind == 'arrow') {
      arrowOn(a, x, y, w, h);
    }
  }

  /// A four-point sparkle round ([cx], [cy]).
  void sparkleOn(_BoxArt a, int cx, int cy, int size) {
    for (var y = -size; y <= size; y++) {
      for (var x = -size; x <= size; x++) {
        if (x.abs() * y.abs() <= size ~/ 2 && x.abs() + y.abs() <= size) {
          a.set(cx + x, cy + y, accent);
        }
      }
    }
    a.set(cx, cy, mix(accent, 0xFFFFFFFF, 0.5));
  }

  /// The printed band's rows on a wall [h] texels tall (null: none).
  (int, int)? bandRows(int h) {
    if (plan.print == 'none' || h < 8) return null;
    final bw = math.max(2, (0.04 * k).round());
    return (h - 2 - bw, bw);
  }

  void bandOn(_BoxArt a) {
    final b = bandRows(a.h);
    if (b == null) return;
    for (var x = 0; x < a.w; x++) {
      for (var j = 0; j < b.$2; j++) {
        a.set(x, b.$1 + j, shade(accent, x == 0 ? 0.9 : 1));
      }
      if (b.$1 - 2 > 1) a.set(x, b.$1 - 2, accent);
    }
  }

  /// Scuffs and rubbed patches: [n] of them, where [r] puts them (never
  /// the same all over).
  void scuffsOn(_BoxArt a, math.Random r, int n) {
    for (var i = 0; i < n; i++) {
      final x = r.nextInt(math.max(1, a.w - 3));
      final y = a.h ~/ 3 + r.nextInt(math.max(1, a.h - a.h ~/ 3));
      final len = 2 + r.nextInt(4);
      if (i.isEven) {
        // A pale scrape, a dark nick at its end.
        for (var q = 0; q < len; q++) {
          a.light(x + q, y - (q > len ~/ 2 ? 1 : 0), 1.22);
        }
        a.light(x + len, y, 0.74);
      } else {
        // A rubbed, dirty patch.
        for (var j = 0; j < 2; j++) {
          for (var q = j; q < len + 1 - j; q++) {
            a.tint(x + q, y + j, 0xFF2A2420, 0.13);
          }
        }
      }
    }
  }

  /// Creases running in from a crushed corner at ([cx], [cy]), toward
  /// ([sx], [sy]) (each -1 or 1).
  void crushOn(_BoxArt a, int cx, int cy, int sx, int sy) {
    final n = math.max(4, (0.05 * k).round());
    for (var i = 1; i <= n; i++) {
      a.light(cx + sx * i, cy + sy * i, 0.72);
      a.light(cx + sx * (i + 1), cy + sy * i, 1.16);
      if (i.isEven) a.light(cx + sx * i, cy + sy * (i ~/ 2), 0.8);
      if (i % 3 == 0) a.light(cx + sx * (i ~/ 2), cy + sy * i, 0.8);
    }
    for (var j = 0; j < 3; j++) {
      for (var i = 0; i < 3 - j; i++) {
        a.light(cx + sx * i, cy + sy * j, 1.2);
      }
    }
  }

  /// An old strip of tape gone yellow, torn at one end, and the pale
  /// patch where another pulled the paper off.
  void oldTapeOn(_BoxArt a, int x, int y) {
    final w = math.max(5, (0.1 * k).round()),
        h = math.max(3, (0.045 * k).round());
    tapeOn(
      a,
      x,
      y,
      w,
      h,
      across: true,
      ragged: 1,
      colour: 0xFFD9C080,
      cover: 0.55,
    );
    final px = x - h - 2, py = y + h + 1;
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w - 1; i++) {
        final edge = i == 0 || j == 0 || i == w - 2 || j == h - 1;
        if (edge && _dither(px + i, py + j, 0.5)) continue;
        a.light(px + i, py + j, 1.24);
      }
    }
    for (var i = 1; i < w - 1; i++) {
      a.light(px + i, py + h, 0.88);
    }
  }

  // ---------------------------------------------------------- units

  void unit(BoxUnit u) {
    final r = math.Random(plan.seed * 7 + u.index * 131 + 5);
    final faces = [
      for (var i = 0; i < u.faces.length; i++) _BoxArt(p, boxFaceTex(u, i)),
    ];
    final top = u.kind == 'lidBase' ? null : _BoxArt(p, boxTopTex(u));
    if (u.kind == 'pile') {
      _pile(u, faces, top!);
      return;
    }
    for (final a in faces) {
      wallGround(a);
      bandOn(a);
    }
    if (top != null) topGround(top);
    final rect = faces.length == 4;
    if (rect) {
      // The maker's joint: a glued lap down the back, by the left corner.
      final b = faces[2];
      for (var y = 1; y < b.h - 1; y++) {
        b.light(b.w - 3, y, 0.88);
        b.light(b.w - 2, y, 1.06);
      }
    }
    final taped = u.state == 'taped';
    switch (u.kind) {
      case 'ship':
        _shipTop(u, faces, top!, taped);
      case 'mailer' || 'carry':
        _tuckTop(u, faces, top!, taped);
      case 'lid':
        if (taped) _lidTape(u, faces, top!);
      case 'lidBase':
        if (taped) _lidTape(u, faces, null);
      case 'pizza':
        _pizza(u, faces, top!);
    }
    // Label, icons and marker: on the walls of a tall box, on the top of
    // a low one.
    final tall = rect && u.hT >= 13 && u.kind != 'lid';
    final band = bandRows(u.hT);
    if (tall) {
      final f = faces[0];
      if (plan.print == 'sparkle' && f.w >= 18) {
        final s = (f.h / 7).round().clamp(3, 5);
        sparkleOn(f, (f.w * 0.72).round(), (f.h * 0.34).round(), s);
      }
      if (u.label) {
        final lw = (0.11 * k).round().clamp(8, math.max(8, f.w - 4)).toInt();
        final lh = (0.075 * k).round().clamp(6, math.max(6, f.h - 5)).toInt();
        labelOn(f, 2, 2, math.min(lw, f.w - 3), math.min(lh, f.h - 3), r);
      }
      if (u.icons) {
        final side = faces[1].w >= 26 ? faces[1] : f;
        final y1 = (band == null ? side.h - 1 : band.$1 - 2) - 1;
        if (y1 >= 10) iconsOn(side, side.w - 2, y1, side.w - 3);
      }
      final l = faces[3];
      scribbleOn(l, u.scribble, 1, 1, l.w - 2, (band?.$1 ?? l.h) - 3);
    } else if (top != null) {
      var lw = 0;
      if (u.label && top.w >= 12 && top.h >= 9) {
        lw = (0.11 * k).round().clamp(8, top.w ~/ 2).toInt();
        final lh = (0.075 * k)
            .round()
            .clamp(6, math.max(6, top.h ~/ 2 - 1))
            .toInt();
        labelOn(top, 2, 2, lw, lh, r);
      }
      if (u.icons && top.h >= 12) {
        iconsOn(top, top.w - 2, top.h - 2, top.w ~/ 2);
      }
      final sx = lw == 0 ? 2 : lw + 4;
      scribbleOn(
        top,
        u.scribble,
        sx,
        2,
        top.w - sx - 2,
        (u.icons ? top.h - 13 : top.h - 4).clamp(0, top.h),
      );
      if (plan.print == 'sparkle' && u.kind != 'pizza' && top.w >= 20) {
        sparkleOn(top, (top.w * 0.3).round(), (top.h * 0.72).round(), 3);
      }
    }
    // Wear: scuffs low on the walls, an old tape and a torn patch, a ring
    // left by a cup, the crushed corner's creases.
    final n = (wear * 5).round();
    for (final a in faces) {
      if (a.h >= 6) scuffsOn(a, r, n);
      if (wear > 0.3) {
        // (Dirt creeping up from the floor in runs, not all along.)
        var x = r.nextInt(4);
        while (x < a.w) {
          final run = 2 + r.nextInt(5);
          for (var q = 0; q < run; q++) {
            a.tint(x + q, a.h - 2, 0xFF2A2420, 0.15);
          }
          x += run + 3 + r.nextInt((9 - wear * 6).round().clamp(2, 9));
        }
      }
    }
    if (wear >= 0.35 && rect && faces[0].h >= 12) {
      final f = faces[u.label ? 2 : 0];
      oldTapeOn(f, (f.w * 0.5).round(), (f.h * 0.45).round());
    }
    if (top != null && wear >= 0.7 && top.w >= 14 && top.h >= 14) {
      final cx = (top.w * 0.7).round(), cy = (top.h * 0.26).round();
      final rad = math.min(4.0, 0.05 * k);
      for (var y = -5; y <= 5; y++) {
        for (var x = -5; x <= 5; x++) {
          final q = math.sqrt(x * x + y * y);
          if ((q - rad).abs() < 0.55 && (x + 2 * y) % 5 != 0) {
            top.light(cx + x, cy + y, 0.84);
          }
        }
      }
    }
    if (top != null && u.dent && !u.open && rect && u.kind != 'lid') {
      crushOn(faces[0], faces[0].w - 1, 0, -1, 1);
      crushOn(faces[1], 0, 0, 1, 1);
      crushOn(top, top.w - 1, top.h - 1, -1, -1);
    }
  }

  /// A flap box's top: the seam where the long flaps meet, the tape
  /// along it and down both sides.
  void _shipTop(BoxUnit u, List<_BoxArt> faces, _BoxArt top, bool taped) {
    final sy = top.h ~/ 2;
    for (var x = 0; x < top.w; x++) {
      top.light(x, sy, 0.62);
      top.light(x, sy - 1, 1.08);
    }
    if (!taped) return;
    final tw = tapeWide;
    tapeOn(top, 0, sy - tw ~/ 2, top.w, tw, across: true);
    for (final i in const [1, 3]) {
      final a = faces[i];
      tapeOn(
        a,
        a.w ~/ 2 - tw ~/ 2,
        0,
        tw,
        math.min(tapeDown, a.h - 2),
        across: false,
        ragged: 1,
      );
    }
  }

  /// A tuck-front box's lid: the fold at its front, a thumb notch, the
  /// tuck's line on the front wall and its locks; a carry box's handle
  /// slots; a flat mailer's tear strip; the tape over the front edge.
  void _tuckTop(BoxUnit u, List<_BoxArt> faces, _BoxArt top, bool taped) {
    final f = faces[0], cx = top.w ~/ 2;
    for (var x = 0; x < top.w; x++) {
      top.light(x, top.h - 1, 0.84);
    }
    for (var x = 0; x < f.w; x++) {
      f.light(x, 1, 0.8);
    }
    if (u.kind == 'carry') {
      final a = math.min(0.28 * u.w, 0.09);
      for (final s in [-1, 1]) {
        final x = ((u.w / 2 + s * a) * k).round();
        top.rect(
          x - 1,
          top.h ~/ 2 - 1,
          3,
          math.max(2, top.h ~/ 5),
          shade(out, 0.4),
        );
      }
    } else {
      top.rect(cx - 1, top.h - 2, 3, 2, shade(out, 0.5));
      if (f.h >= 8) {
        for (final x in [1, f.w - 2]) {
          f.rect(x, f.h - 5, 1, 3, shade(out, 0.55));
        }
      }
      if (plan.spec.id == 'flat') {
        // A tear strip across the lid.
        final y = (top.h * 0.24).round();
        for (var x = 1; x < top.w - 1; x++) {
          if (x % 3 != 2) top.light(x, y, 0.74);
        }
        top.rect(1, y - 1, 2, 3, shade(out, 0.6));
      }
    }
    if (!taped) return;
    final tw = tapeWide, down = math.min(tapeDown, f.h - 2);
    tapeOn(
      top,
      cx - tw ~/ 2,
      math.max(0, top.h - tapeDown),
      tw,
      math.min(tapeDown, top.h),
      across: false,
      ragged: -1,
    );
    tapeOn(f, f.w ~/ 2 - tw ~/ 2, 0, tw, down, across: false, ragged: 1);
  }

  /// Two pieces of tape holding a lid on: over the lid's front edge,
  /// down its skirt and onto the base ([top] null: the base's part).
  void _lidTape(BoxUnit u, List<_BoxArt> faces, _BoxArt? top) {
    final lid = plan.units[1], base = plan.units[0];
    final tw = tapeWide, f = faces[0];
    for (final part in const [0.28, 0.72]) {
      final xm = (part - 0.5) * lid.w;
      final x = ((xm + u.w / 2) * k).round() - tw ~/ 2;
      if (top != null) {
        tapeOn(
          top,
          x,
          top.h - math.min(tapeDown, top.h),
          tw,
          math.min(tapeDown, top.h),
          across: false,
          ragged: -1,
        );
        tapeOn(f, x, 0, tw, f.h, across: false);
      } else {
        final r0 = ((base.h - lid.y) * k).round();
        tapeOn(
          f,
          x,
          r0,
          tw,
          math.min(tapeDown, f.h - r0 - 1),
          across: false,
          ragged: 1,
        );
      }
    }
  }

  /// A slice box: vents in its sides, its print on the lid.
  void _pizza(BoxUnit u, List<_BoxArt> faces, _BoxArt top) {
    for (final a in [faces[0], faces[2]]) {
      if (a.h < 4) continue;
      for (final part in const [0.32, 0.64]) {
        a.rect(
          (a.w * part).round(),
          a.h ~/ 2 - 1,
          3,
          math.max(2, a.h ~/ 3),
          shade(out, 0.32),
        );
      }
    }
    if (plan.print == 'none') return;
    // A band by the crust and a slice drawn in line.
    top.rect(0, 2, top.w, 2, accent);
    final cx = top.w / 2;
    final y0 = (top.h * 0.2).round(), y1 = (top.h * 0.62).round();
    for (var y = y0; y <= y1; y++) {
      final half = (top.w * 0.2) * (1 - (y - y0) / (y1 - y0 + 1));
      top.set((cx - half).round(), y, accent);
      top.set((cx + half).round(), y, accent);
      if (y == y0 || y == y0 + 2) {
        for (var x = (cx - half).round(); x <= (cx + half).round(); x++) {
          top.set(x, y, accent);
        }
      }
    }
    if (plan.print == 'sparkle') {
      top.rect(cx.round() - 1, y0 + 5, 2, 2, accent);
      top.rect(cx.round() + 2, y0 + 8, 2, 2, accent);
      sparkleOn(top, (top.w * 0.5).round(), (top.h * 0.36).round() + 8, 2);
    }
  }

  /// Flat-packed sheets: their cut edges in layers, a folded sheet's
  /// slots and joint on top.
  void _pile(BoxUnit u, List<_BoxArt> faces, _BoxArt top) {
    const kraft = boxKraftInside;
    final liner = mix(out, 0xFFFFFFFF, 0.16);
    for (final a in faces) {
      for (var y = 0; y < a.h; y++) {
        for (var x = 0; x < a.w; x++) {
          a.set(
            x,
            y,
            !plan.fluted
                ? shade(out, y.isEven ? 0.9 : 0.72)
                : y.isEven
                ? liner
                : shade(kraft, (x + y ~/ 2).isEven ? 0.55 : 0.9),
          );
        }
      }
      for (var y = 0; y < a.h; y++) {
        a.light(0, y, 0.9);
      }
    }
    topGround(top);
    for (final part in const [0.24, 0.76]) {
      final y = (top.h * part).round();
      for (var x = 0; x < top.w; x++) {
        if ((x - top.w ~/ 2).abs() > 1) top.light(x, y, 0.72);
      }
    }
    for (var y = (top.h * 0.24).round(); y <= (top.h * 0.76).round(); y++) {
      top.light(top.w ~/ 2, y, 0.8);
    }
  }
}

/// A box item's page.
Uint32List paintBoxPage(GameItemDesign d, int scale) {
  final p = _blank();
  final plan = BoxPlan(d);
  final paint = _BoxPaint(p, plan)..common();
  for (final u in plan.units) {
    paint.unit(u);
  }
  return _scaled(p, scale);
}
