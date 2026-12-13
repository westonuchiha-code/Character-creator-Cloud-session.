part of 'paint.dart';

// The Cover Studio: a book's covers and spine painted from layers, at
// the size the game shows them (coverTexels: about 64 by 96 texels in the
// PS1 look, twice that each way in the finer looks; never drawn bigger
// and shrunk):
//   1. the cover's material: the owner's photo tiles (cloth, leather,
//      paper, board; glossy card on the plastic tile), one tile texel a
//      cover texel, in the cover's colour;
//   2. a layout (cover_layouts.dart): fields, bands, a pattern, panels;
//   3. the title and author in a font_kit font, whole dots only, with a
//      lettering finish: printed ink, blind embossed or debossed, gilt
//      stamped (the metal's photo tile, a shade edge) or on a pasted
//      paper label;
//   4. decoration: frames, rules, corner marks, bands (the finish's too);
//      and a picture slot, which holds plain placeholder shapes (or the
//      design's emblem) until the art library is drawn;
//   5. wear where hands touch (fore corners, the foot, the spine's head
//      and foot, rubbed gilt), through the photo tiles as masks;
// then every texel is put to the cover's small palette (at most 12
// colours). The same design always paints the same cover.

/// A painted cover, [w] by [h] texels (opaque ARGB, row by row).
class CoverImage {
  const CoverImage(this.w, this.h, this.px);
  final int w, h;
  final Uint32List px;

  int at(int x, int y) => px[y * w + x];

  /// The colours it uses.
  Set<int> get colours => px.toSet();
}

/// Which of a book's pictures.
enum CoverSide { front, back, spine }

/// [d]'s [side] as the Cover Studio paints it ([clean]: the finer looks'
/// size, twice the PS1's each way).
CoverImage paintCover(
  GameItemDesign d, {
  CoverSide side = CoverSide.front,
  bool clean = false,
}) => _Studio(d, clean ? 2 : 1).paint(side);

/// The owner's board photo tile (bare pressed card).
final PhotoTile _boardTile = photoTile('board')!;

/// Texels marked while painting: gilt (and what is under it, for when it
/// rubs off) and pasted paper.
class _Marks {
  _Marks(this.w, this.h) : gilt = Uint32List(w * h), paper = Uint8List(w * h);
  final int w, h;

  /// Gilt texels hold what shows when the gold rubs off (0: no gilt).
  final Uint32List gilt;
  final Uint8List paper;
}

/// Whole-dot text: a font's picture and how many texels a dot is.
class _Words {
  _Words(this.buf, this.s);
  final PixelBuffer buf;
  final int s;
  int get w => buf.width * s;
  int get h => buf.height * s;
}

class _Studio {
  _Studio(this.d, this.q) : k = BookDims(d) {
    final (cw0, ch0, sw0) = coverTexels(k);
    cw = cw0 * q;
    ch = ch0 * q;
    sw = sw0 * q;
    cover = _col(d, 'bookCover');
    accent = _col(d, 'bookAccent');
    ink = _col(d, 'bookInk');
    pages = _col(d, 'bookPages');
    metal = _col(d, 'bookMetal');
    material = d.part('bookMaterial', 'cloth');
    finish = d.part('bookLetters', 'ink');
    layoutId = d.part('bookLayout', 'band');
    layout = coverLayoutOf(layoutId);
    wear = ItemKit.slider('bookWear')!.valueIn(d);
    seed = bookSeedOf(d);
    title = bookTitleOf(d);
    author = bookAuthorOf(d);
    font = bookFontOf(d.part('bookFont', 'dialog'));
    paper = mix(pages, 0xFFFFFFFF, 0.3);
  }
  final GameItemDesign d;
  final int q;
  final BookDims k;
  late final int cw, ch, sw;
  late final int cover, accent, ink, pages, metal, paper;
  late final String material, finish, layoutId, title, author;
  late final CoverLayout? layout;
  late final double wear;
  late final int seed;
  late final PixelFont font;
  final PixelFont small = bookFontOf('small');

  bool get gilt => finish == 'foil';
  bool get blind => finish == 'raised' || finish == 'pressed';
  BookSpec get spec => k.spec;

  /// How frames and rules are put on: as the lettering, except that a
  /// paper label's book has them pressed in.
  String get decoFinish => finish == 'label' ? 'pressed' : finish;

  late _Page _p;
  late _Face _fc;
  late _Marks _m;
  int _w = 0, _h = 0;

  CoverImage paint(CoverSide side) {
    final (w, h, wm) = switch (side) {
      CoverSide.spine => (sw, ch, 2 * k.pz),
      _ => (cw, ch, k.w),
    };
    _w = w;
    _h = h;
    _p = _Page(math.max(w, h));
    _fc = _Face(_p, Tex(0, 0, w.toDouble(), h.toDouble()), wm / w, k.h / h);
    _m = _Marks(w, h);
    _materialFill(0, 0, w, h, cover);
    switch (side) {
      case CoverSide.front:
        _front();
      case CoverSide.back:
        _back();
      case CoverSide.spine:
        _spine();
    }
    _wearOn(side);
    final out = Uint32List(w * h);
    final pal = _palette();
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        out[y * w + x] = _nearest(pal, _p.get(x, y));
      }
    }
    return CoverImage(w, h, out);
  }

  // ---------------------------------------------------------- material

  /// The cover material in [base] at texel ([x], [y]): the owner's photo
  /// tiles, one tile texel a cover texel.
  int _mat(int base, int x, int y) {
    final n = _noise(x, y, seed, cell: 12 * q);
    return switch (material) {
      'cloth' => () {
        final g = clothAt(_bookCloth, x, y)! * 0.5;
        final c = g < 0
            ? mix(base, shade(base, 0.6), -g)
            : mix(base, mix(base, 0xFFFFFFFF, 0.3), g);
        return shade(c, 0.97 + 0.05 * n);
      }(),
      'leather' => shade(
        _leatherTile.texel(base, x, y, gain: 0.85),
        0.93 + 0.1 * n,
      ),
      'paper' => shade(_paperTile.texel(base, x, y), 0.98 + 0.03 * n),
      'board' => shade(
        _boardTile.texel(base, x, y, gain: 1.2),
        0.95 + 0.08 * n,
      ),
      _ => () {
        var c = materialTexel(JewelMaterial.plastic, base, x, y);
        // The glaze: a slanting band of light.
        final s = ((x + y * 0.5) * 2 ~/ q) % 90;
        if (s < 8) c = mix(c, mix(base, 0xFFFFFFFF, 0.5), 0.3 - s * 0.03);
        return c;
      }(),
    };
  }

  void _materialFill(int x0, int y0, int w, int h, int base) {
    for (var y = math.max(0, y0); y < math.min(_h, y0 + h); y++) {
      for (var x = math.max(0, x0); x < math.min(_w, x0 + w); x++) {
        _p.set(x, y, _mat(base, x, y));
      }
    }
  }

  /// A paper texel (a pasted label).
  int _paperAt(int c, int x, int y) => _paperTile.texel(c, x + 7, y + 3);

  // ---------------------------------------------------------- boxes

  /// [b] in texels on a face [w] by [h] (mirrored across on a book read
  /// right to left when [spineSide]).
  (int, int, int, int) _box(CoverBox b, {bool mirror = false}) {
    final x = mirror ? 1 - b.x - b.w : b.x;
    final x0 = (x * _w).round(), y0 = (b.y * _h).round();
    return (
      x0,
      y0,
      math.max(1, ((x + b.w) * _w).round() - x0),
      math.max(1, ((b.y + b.h) * _h).round() - y0),
    );
  }

  int _under(int x, int y) => _p.get(x.clamp(0, _w - 1), y.clamp(0, _h - 1));

  // ---------------------------------------------------------- words

  /// [text] at the biggest whole number of texels a dot that fits [w] by
  /// [h] texels in [lines] lines, in the book's font or else the small
  /// one (null if neither fits).
  _Words? _fit(
    String text,
    int w,
    int h, {
    int lines = 3,
    bool smallFirst = false,
  }) {
    if (text.isEmpty || w < 3 || h < 3) return null;
    for (final f in _fontsFor(text, smallFirst)) {
      for (var s = math.max(1, h ~/ 6); s >= 1; s--) {
        final lay = f.layout(
          text,
          style: const PixelTextStyle(
            align: PixelAlign.center,
            color: 0xFFFFFFFF,
          ),
          maxWidth: math.max(4, w ~/ s),
        );
        if (lay.lines.isEmpty || lay.lines.length > lines) continue;
        if (lay.textWidth * s > w) continue;
        final buf = _trim(_render(f, lay));
        if (buf.height * s > h || buf.width * s > w) continue;
        return _Words(buf, s);
      }
    }
    return null;
  }

  /// [text] fitted into [w] by [h], or (none fits) into up to [grow]
  /// times the height.
  _Words? _fitGrow(
    String text,
    int w,
    int h, {
    int lines = 3,
    bool smallFirst = false,
    double grow = 1.8,
  }) =>
      _fit(text, w, h, lines: lines, smallFirst: smallFirst) ??
      _fit(
        text,
        w,
        (h * grow).round(),
        lines: lines + 1,
        smallFirst: smallFirst,
      );

  /// The book's font then the small one (small first if asked), only
  /// those that have every letter of [text] (Dialog if none has).
  List<PixelFont> _fontsFor(String text, bool smallFirst) {
    final all = smallFirst ? [small, font] : [font, small];
    final ok = [
      for (final f in all)
        if (_canWrite(f, text)) f,
    ];
    return ok.isEmpty ? [bookFontOf('dialog')] : ok;
  }

  /// The coverage of [wd] put with its corner at ([x0], [y0]).
  (int, int, int, int, List<double>) _cov(_Words wd, int x0, int y0) {
    final w = wd.w, h = wd.h;
    final m = List<double>.filled(w * h, 0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final a =
            (wd.buf.pixels[(y ~/ wd.s) * wd.buf.width + x ~/ wd.s] >> 24) & 255;
        m[y * w + x] = a > 127 ? 1 : 0;
      }
    }
    return (x0, y0, w, h, m);
  }

  /// [text] fitted into the box ([bx], [by], [bw], [bh]) and put on with
  /// [style] (a paper label pasted behind it first for 'label').
  void _words(
    String text,
    int bx,
    int by,
    int bw,
    int bh, {
    int lines = 3,
    String? style,
    bool smallFirst = false,
  }) {
    final st = style ?? finish;
    final pad = st == 'label' ? 2 * q + 1 : 0;
    final wd = _fitGrow(
      text,
      bw - 2 * pad,
      bh - 2 * pad,
      lines: lines,
      smallFirst: smallFirst,
    );
    if (wd == null) return;
    final x0 = bx + (bw - wd.w) ~/ 2;
    final y0 = math.max(pad, by + (bh - wd.h) ~/ 2);
    if (st == 'label') {
      _pasteLabel(x0 - pad, y0 - pad, wd.w + 2 * pad, wd.h + 2 * pad);
    }
    _put(_cov(wd, x0, y0), st == 'label' ? 'ink' : st, onPaper: st == 'label');
  }

  /// The author's name in [w] by [h] (the surname alone if the whole
  /// name does not fit).
  _Words? _authorFit(int w, int h) =>
      _fit(author, w, h, lines: 1, smallFirst: true) ??
      _fit(author.split(' ').last, w, h, lines: 1, smallFirst: true);

  /// A pasted label of [box]'s width holding the title and the author,
  /// as tall as they need; its words printed (gilt on a gilt book).
  void _labelBlock(CoverBox box, int lines) {
    final (x, y, w, _) = _box(box);
    final pad = 2 * q + 2;
    final t = _fitGrow(title, w - 2 * pad, (_h * 0.2).round(), lines: lines);
    final a = _authorFit(w - 2 * pad, (_h * 0.09).round());
    if (t == null) return;
    final gap = a == null ? 0 : 2 * q;
    final h = pad * 2 + t.h + gap + (a?.h ?? 0);
    _pasteLabel(x, y, w, h);
    final style = _labelInk;
    _put(_cov(t, x + (w - t.w) ~/ 2, y + pad), style, onPaper: true);
    if (a != null) {
      _put(
        _cov(a, x + (w - a.w) ~/ 2, y + pad + t.h + gap),
        style,
        onPaper: true,
      );
    }
  }

  /// A coverage put on as [style].
  void _put(
    (int, int, int, int, List<double>) c,
    String style, {
    bool onPaper = false,
    int? colour,
  }) {
    final (xa, ya, w, h, m) = c;
    if (style == 'ink') {
      final bg = _under(xa + w ~/ 2, ya + h ~/ 2);
      final col =
          colour ??
          (onPaper
              ? _pick(paper, [ink, cover, 0xFF1E1B26])
              : _pick(bg, [ink, accent]));
      for (var j = 0; j < h; j++) {
        for (var i = 0; i < w; i++) {
          if (m[j * w + i] < 0.5) continue;
          final x = xa + i, y = ya + j;
          if (x < 0 || y < 0 || x >= _w || y >= _h) continue;
          _p.set(x, y, col);
        }
      }
      return;
    }
    _stampCov(_fc, c, style, metal, _m, thin: true);
  }

  /// A pasted paper label: the paper tile, a thin rule inside, a shadow
  /// a texel down and right.
  void _pasteLabel(int x0, int y0, int w, int h) {
    for (var y = y0 + 1; y <= y0 + h; y++) {
      for (var x = x0 + 1; x <= x0 + w; x++) {
        if (x < 0 || y < 0 || x >= _w || y >= _h) continue;
        if (x < x0 + w && y < y0 + h) continue;
        _p.set(x, y, shade(_p.get(x, y), 0.55));
      }
    }
    final rule = _pick(paper, [cover, ink, 0xFF1E1B26]);
    for (var y = y0; y < y0 + h; y++) {
      for (var x = x0; x < x0 + w; x++) {
        if (x < 0 || y < 0 || x >= _w || y >= _h) continue;
        final edge =
            x == x0 + q ||
            y == y0 + q ||
            x == x0 + w - 1 - q ||
            y == y0 + h - 1 - q;
        _p.set(
          x,
          y,
          edge && w > 6 * q && h > 6 * q ? rule : _paperAt(paper, x, y),
        );
        _m.paper[y * _w + x] = 1;
      }
    }
  }

  // ---------------------------------------------------------- marks

  /// A rectangle's coverage ([x0], [y0], [w], [h] texels), filled or
  /// only its outline [t] texels thick.
  (int, int, int, int, List<double>) _rectCov(
    int x0,
    int y0,
    int w,
    int h, {
    int? t,
  }) {
    final m = List<double>.filled(math.max(0, w * h), 0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final on = t == null || x < t || y < t || x >= w - t || y >= h - t;
        if (on) m[y * w + x] = 1;
      }
    }
    return (x0, y0, w, h, m);
  }

  /// A frame [inset] texels in, a texel (two in the finer looks) thick;
  /// double: a second inside it and squares on its corners.
  void _frame(int inset, bool dbl, String style) {
    final t = q;
    if (_w - 2 * inset < 6 || _h - 2 * inset < 6) return;
    _put(
      _rectCov(inset, inset, _w - 2 * inset, _h - 2 * inset, t: t),
      style,
      colour: _decoInk,
    );
    if (!dbl) return;
    final i2 = inset + 2 * q + 1;
    _put(
      _rectCov(i2, i2, _w - 2 * i2, _h - 2 * i2, t: t),
      style,
      colour: _decoInk,
    );
    final s = 2 * q + 1;
    for (final (x, y) in [
      (inset, inset), (_w - inset - s, inset), //
      (inset, _h - inset - s), (_w - inset - s, _h - inset - s),
    ]) {
      _put(_rectCov(x, y, s, s), style, colour: _decoInk);
    }
  }

  /// Ink for printed decoration: the accent where it reads, else the
  /// lettering's colour.
  int get _decoInk => _pick(cover, [accent, ink]);

  /// A rule across at height [y] (fraction), [half] of the width each
  /// way from the middle.
  void _rule(double y, double half, String style) {
    final yy = (y * _h).round(), x0 = ((0.5 - half) * _w).round();
    final w = math.max(2, ((0.5 + half) * _w).round() - x0);
    _put(_rectCov(x0, yy, w, q), style, colour: _decoInk);
  }

  // ---------------------------------------------------------- picture

  /// The picture slot ([bx], [by], [bw], [bh] texels). The art library
  /// (pictures and ornaments drawn at their real size) is to come: until
  /// then the slot holds the design's emblem, or a plain placeholder: a
  /// horizon and a disc for a big picture, a diamond for an ornament.
  void _picture(int bx, int by, int bw, int bh, CoverPicture kind) {
    final emblem = d.part('bookEmblem', 'none');
    if (kind == CoverPicture.scene) {
      // Placeholder scene: two flat fields and a disc.
      final sky = mix(accent, 0xFFFFFFFF, 0.25);
      final ground = mix(cover, 0xFF000000, 0.3);
      final horizon = by + (bh * 0.64).round();
      for (var y = by; y < by + bh; y++) {
        for (var x = bx; x < bx + bw; x++) {
          if (x < 0 || y < 0 || x >= _w || y >= _h) continue;
          _p.set(
            x,
            y,
            mix(
              _mat(y < horizon ? sky : ground, x, y),
              y < horizon ? sky : ground,
              0.55,
            ),
          );
        }
      }
      final r = math.max(2.0, bw * 0.11);
      // (Below the title when the picture is the whole cover.)
      final cx = bx + bw * 0.7, cy = by + bh * (by == 0 ? 0.47 : 0.3);
      final disc = _pick(sky, [ink, 0xFFFFE36E, cover]);
      for (var y = (cy - r).floor(); y <= (cy + r).ceil(); y++) {
        for (var x = (cx - r).floor(); x <= (cx + r).ceil(); x++) {
          if ((x + 0.5 - cx) * (x + 0.5 - cx) +
                  (y + 0.5 - cy) * (y + 0.5 - cy) <=
              r * r) {
            _fc.set(x, y, disc);
          }
        }
      }
      if (emblem != 'none') {
        final s = math.min(bw, bh) * 0.34;
        _emblem(
          _fc,
          emblem,
          (bx + bw * 0.32) * _fc.tw,
          (by + bh * 0.62) * _fc.th,
          s * _fc.tw,
          accent,
          shade(cover, 0.35),
          ink,
        );
      }
      return;
    }
    final size = math.min(bw * _fc.tw, bh * _fc.th);
    final cxm = (bx + bw / 2) * _fc.tw, cym = (by + bh / 2) * _fc.th;
    if (emblem != 'none' && finish == 'ink') {
      final main = _pick(cover, [accent, ink]);
      final other = main == accent ? ink : accent;
      _emblem(
        _fc,
        emblem,
        cxm,
        cym,
        size * 0.95,
        main,
        shade(cover, 0.35),
        other,
      );
      return;
    }
    // A shape's coverage, put on as the lettering is (gilt, blind, ink).
    final layers = emblem == 'none'
        ? <_Layer>[((u, v) => (u.abs() + v.abs()) - 0.8, 1, 1)]
        : _emblemLayers(emblem);
    final half = size * (emblem == 'none' ? 0.4 : 0.48);
    final xa = ((cxm - half) / _fc.tw).floor(),
        xb = ((cxm + half) / _fc.tw).ceil();
    final ya = ((cym - half) / _fc.th).floor(),
        yb = ((cym + half) / _fc.th).ceil();
    final w = xb - xa + 1, h = yb - ya + 1;
    final m = List<double>.filled(w * h, 0);
    for (var y = ya; y <= yb; y++) {
      for (var x = xa; x <= xb; x++) {
        final u = ((x + 0.5) * _fc.tw - cxm) / half;
        final v = ((y + 0.5) * _fc.th - cym) / half;
        var on = false;
        for (final (f, fill, _) in layers) {
          // (Details cut back into the shape: an eye's pupil, a skull's
          // sockets.)
          if (f(u, v) < 0) on = fill != 2;
        }
        if (on) m[(y - ya) * w + (x - xa)] = 1;
      }
    }
    _put((xa, ya, w, h, m), decoFinish, colour: _decoInk);
  }

  // ---------------------------------------------------------- front

  void _front() {
    final l = layout;
    if (l == null) {
      // The first covers' layouts ('band', 'plain', the comics' panels).
      _frontArt(_fc, _Art(d, font, title, k.h, k.w, cover, accent, ink, seed));
      return;
    }
    final spineLeft = !spec.rtl;
    // Fields and bands.
    if (l.pattern) _pattern();
    if (l.field case final f?) {
      final (x, y, w, h) = _box(f);
      _materialFill(x, y, w, h, accent);
      _put(
        _rectCov(0, y, _w, q),
        decoFinish,
        colour: _pick(accent, [ink, cover]),
      );
    }
    if (l.stripes > 0) {
      for (var i = 0; i < l.stripes; i++) {
        final b = CoverBox(0.04 + 0.075 * i, 0, 0.045, 1);
        final (x, y, w, h) = _box(b, mirror: !spineLeft);
        _materialFill(x, y, w, h, i.isEven ? accent : ink);
      }
    }
    if (l.band case final b?) {
      final (x, y, w, h) = _box(b);
      if (b.x > 0) {
        // A band set on the cover: a shadow under it, a rim round it.
        _put(_rectCov(x + q, y + q, w, h), 'ink', colour: shade(cover, 0.4));
        _materialFill(x, y, w, h, accent);
        _put(_rectCov(x, y, w, h, t: q), 'ink', colour: shade(accent, 0.62));
      } else {
        _materialFill(x, y, w, h, accent);
        final edgeY = b.y == 0 ? y + h - q : y;
        _put(_rectCov(0, edgeY, _w, q), 'ink', colour: shade(accent, 0.55));
      }
    }
    final emblem = d.part('bookEmblem', 'none');
    final showPicture = l.placeholder || emblem != 'none';
    if (l.picture case final pic? when showPicture) {
      final (x, y, w, h) = _box(pic);
      _picture(x, y, w, h, l.pictureKind);
    }
    if (l.panel case final pn?) {
      final (x, y, w, h) = _box(pn);
      if (!l.pasted) {
        _materialFill(x, y, w, h, mix(cover, accent, 0.3));
        _put(_rectCov(x, y, w, h, t: q), decoFinish, colour: _decoInk);
        // (The picture inside the panel goes over its fill.)
        if (l.picture case final pic?) {
          final (px, py, pw, ph) = _box(pic);
          _picture(px, py, pw, ph, l.pictureKind);
        }
      }
    }
    // Frames: the layout's own, or the design's border.
    final border = d.part('bookBorder', 'none');
    final fr = l.frame > 0
        ? l.frame
        : border == 'none'
        ? 0.0
        : 0.05;
    if (fr > 0) {
      _frame(
        (fr * _w).round(),
        l.doubleFrame || border == 'double',
        decoFinish,
      );
    }
    for (final (y, half) in l.rules) {
      _rule(y, half, decoFinish);
    }
    if (l.badge case final b?) {
      final (x, y, w, h) = _box(b);
      _materialFill(x, y, w, h, ink);
      _put(_rectCov(x, y, w, h, t: 1), 'ink', colour: shade(ink, 0.5));
      _words(
        '#1',
        x + 1,
        y + 1,
        w - 2,
        h - 2,
        lines: 1,
        style: 'ink',
        smallFirst: true,
      );
    }
    // The title and author: on a pasted label, in a cartouche over a
    // pattern, or straight on.
    if (l.pasted) {
      _labelBlock(l.panel!, l.titleLines);
      return;
    }
    final (tx, ty, tw, th) = _box(l.title);
    if (l.cartouche) {
      final t = _fitGrow(title, tw - 4 * q, th - 4 * q, lines: l.titleLines);
      if (t == null) return;
      final pad = 2 * q + 1;
      final cx0 = (_w - t.w) ~/ 2 - pad, cy0 = ty + (th - t.h) ~/ 2 - pad;
      final cwid = t.w + 2 * pad, chgt = t.h + 2 * pad;
      _materialFill(cx0, cy0, cwid, chgt, cover);
      _put(_rectCov(cx0, cy0, cwid, chgt, t: q), decoFinish, colour: _decoInk);
      _put(_cov(t, cx0 + pad, cy0 + pad), finish == 'label' ? 'ink' : finish);
      return;
    }
    _words(title, tx, ty, tw, th, lines: l.titleLines);
    if (l.author case final a?) {
      final (ax, ay, aw, ah) = _box(a);
      final wd = _authorFit(aw, ah);
      if (wd != null) {
        _put(
          _cov(wd, ax + (aw - wd.w) ~/ 2, ay + (ah - wd.h) ~/ 2),
          finish == 'label' ? 'ink' : finish,
        );
      }
    }
  }

  /// How words go on a pasted label: gilt stays gilt, the rest is ink.
  String get _labelInk => gilt ? 'foil' : 'ink';

  /// A repeating pattern over the whole cover, printed in the accent:
  /// diamonds, dots, stripes or checks (the design's seed picks).
  void _pattern() {
    final per = math.max(4, (0.014 / _fc.tw).round());
    final kind = seed % 4;
    final col = accent;
    for (var y = 0; y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        final u = x % per, v = y % per;
        final on = switch (kind) {
          0 => (u - v).abs() <= q ~/ 2 || (u + v - per).abs() <= q ~/ 2,
          1 => (u - per ~/ 2).abs() <= q && (v - per ~/ 2).abs() <= q,
          2 => ((x + y) % per) < math.max(1, per ~/ 3),
          _ => ((x ~/ per) + (y ~/ per)).isEven,
        };
        if (on) _p.set(x, y, _mat(col, x, y));
      }
    }
  }

  // ---------------------------------------------------------- spine

  void _spine() {
    final spine = d.part('bookSpine', 'flat');
    final thin = _w < 5 * q;
    if (thin) {
      // A strip that shows from the side: the accent, edged dark.
      _materialFill(0, 0, _w, _h, accent);
      if (_w >= 3) {
        for (var y = 0; y < _h; y++) {
          _p.set(0, y, shade(_p.get(0, y), 0.62));
          _p.set(_w - 1, y, shade(_p.get(_w - 1, y), 0.62));
        }
      }
    } else {
      final l = layout;
      // Head and foot: a band of the accent (when the front has fields)
      // or pairs of rules.
      final banded =
          l != null &&
          (l.band != null || l.field != null || l.stripes > 0 || l.pattern);
      if (banded) {
        final y0 = (0.04 * _h).round(), y1 = (0.13 * _h).round();
        _materialFill(0, y0, _w, y1 - y0, accent);
        _materialFill(0, _h - y1, _w, y1 - y0, accent);
      } else {
        for (final f in [0.05, 0.075, 0.925, 0.95]) {
          final y = (f * _h).round();
          _put(_rectCov(0, y, _w, q), decoFinish, colour: _decoInk);
        }
      }
      // The title down the spine.
      final across = _w - 2 * q;
      final along = (_h * (banded ? 0.62 : 0.7)).round();
      final kana = _hasKana(title);
      final pad = finish == 'label' ? 2 * q + 1 : 0;
      _Words? wd;
      for (final text in [title, ...title.split(' ').take(1)]) {
        wd = _spineWords(text, across - 2 * pad, along - 2 * pad, kana);
        if (wd != null) break;
      }
      if (wd != null) {
        final x0 = (_w - wd.w) ~/ 2,
            y0 = (_h - wd.h) ~/ 2 - (_h * 0.02).round();
        if (finish == 'label') {
          _pasteLabel(x0 - pad, y0 - pad, wd.w + 2 * pad, wd.h + 2 * pad);
        }
        _put(
          _cov(wd, x0, y0),
          finish == 'label' ? 'ink' : finish,
          onPaper: finish == 'label',
        );
      }
      // The author's name across the foot, if it fits; a mark if not.
      final surname = author.split(' ').last;
      final fy0 = (_h * 0.8).round(), fh = (_h * 0.1).round();
      final a = _fit(surname, _w - 2 * q, fh, lines: 1, smallFirst: true);
      if (a != null) {
        _put(
          _cov(a, (_w - a.w) ~/ 2, fy0 + (fh - a.h) ~/ 2),
          decoFinish == 'pressed' && finish == 'label' ? 'ink' : finish,
        );
      } else {
        final s = math.max(1, _w ~/ 4);
        _put(
          _rectCov((_w - s) ~/ 2, fy0 + (fh - s) ~/ 2, s, s),
          decoFinish,
          colour: _decoInk,
        );
      }
    }
    final tw = _fc.tw, th = _fc.th;
    final wm = _w * tw, hm = _h * th;
    if (spine == 'stapled') {
      final s = math.min(wm * 0.5, 0.0016);
      for (final y in [hm * 0.2, hm * 0.8]) {
        _fc.rectBy(
          wm / 2 - s / 2,
          y,
          s,
          0.012,
          (x, yy) => _metalTexel(metal, x, yy),
        );
      }
    } else if (spine == 'stitched') {
      for (var y = hm * 0.1; y < hm * 0.9; y += 0.012) {
        _fc.rect(
          wm / 2 - 0.0007,
          y,
          0.0014,
          0.0045,
          mix(cover, 0xFFF4EFE2, 0.8),
        );
      }
    }
  }

  /// [text] down the spine: Latin turned to read top to bottom, kana one
  /// under another; whole dots.
  _Words? _spineWords(String text, int across, int along, bool kana) {
    if (across < 3) return null;
    final t = kana
        ? [for (final c in text.runes) String.fromCharCode(c)]
              .where((c) => c.trim().isNotEmpty)
              .join('\n')
        : text;
    for (final f in _fontsFor(text, false)) {
      for (var s = math.max(1, across ~/ 7); s >= 1; s--) {
        final lay = f.layout(
          t,
          style: PixelTextStyle(
            align: PixelAlign.center,
            color: 0xFFFFFFFF,
            lineSpacing: kana ? 1 : 0,
          ),
        );
        if (lay.lines.isEmpty) continue;
        var buf = _trim(_render(f, lay));
        if (!kana) buf = _rotCw(buf);
        if (buf.width * s > across || buf.height * s > along) continue;
        return _Words(buf, s);
      }
    }
    return null;
  }

  // ---------------------------------------------------------- back

  void _back() {
    final soft = spec.wrapped || material == 'glossy';
    final l = layout;
    if (!soft) {
      // A hardcover's back: the front's frame, pressed in blind.
      final border = d.part('bookBorder', 'none');
      final fr = (l?.frame ?? 0) > 0
          ? l!.frame
          : border == 'none'
          ? 0.0
          : 0.05;
      if (fr > 0) {
        _frame(
          (fr * _w).round(),
          border == 'double' || (l?.doubleFrame ?? false),
          'pressed',
        );
      }
      return;
    }
    // A soft cover's back: the title, a few lines of blurb (only where
    // they can be read) and a bar code.
    final (tx, ty, tw, th) = _box(const CoverBox(0.1, 0.05, 0.8, 0.08));
    _words(title, tx, ty, tw, th, lines: 1, style: 'ink');
    final blurb = _blurbs[seed.abs() % _blurbs.length];
    final (bx, by, bw, bh) = _box(const CoverBox(0.1, 0.17, 0.8, 0.5));
    final lay = small.layout(
      blurb,
      style: const PixelTextStyle(align: PixelAlign.left, color: 0xFFFFFFFF),
      maxWidth: bw,
    );
    if (lay.height <= bh && lay.textWidth <= bw) {
      _put(_cov(_Words(_render(small, lay), 1), bx, by), 'ink');
    }
    final (cx, cy, cw2, ch2) = _box(const CoverBox(0.52, 0.8, 0.36, 0.13));
    for (var y = cy; y < cy + ch2; y++) {
      for (var x = cx; x < cx + cw2; x++) {
        final inner =
            x > cx + q &&
            x < cx + cw2 - 1 - q &&
            y > cy + q &&
            y < cy + ch2 - 1 - q;
        _fc.set(
          x,
          y,
          inner && _hash(x ~/ q, 5, seed) < 0.55 ? 0xFF1E1B26 : 0xFFF4EFE2,
        );
      }
    }
  }

  // ---------------------------------------------------------- wear

  /// Where hands wear [side] (0..1): the fore corners most, the foot,
  /// the hinge by the spine, the fore-edge; a spine at its head and foot
  /// and along its edges. Nothing much in the middle.
  double _zone(CoverSide side, int x, int y) {
    final xm = (x + 0.5) * _fc.tw, ym = (y + 0.5) * _fc.th;
    final wm = _w * _fc.tw, hm = _h * _fc.th;
    if (side == CoverSide.spine) {
      return math.min(
        1.0,
        math.exp(-ym / 0.007) +
            math.exp(-(hm - ym) / 0.008) +
            0.35 * math.exp(-math.min(xm, wm - xm) / 0.002),
      );
    }
    final spineLeft = (side == CoverSide.front) != spec.rtl;
    final dSpine = spineLeft ? xm : wm - xm, dFore = wm - dSpine;
    double dist(double a, double b) => math.sqrt(a * a + b * b);
    final z =
        0.9 * math.exp(-dist(dFore, ym) / 0.011) +
        1.0 * math.exp(-dist(dFore, hm - ym) / 0.012) +
        0.55 * math.exp(-(hm - ym) / 0.0035) +
        0.4 *
            math.exp(-dSpine / 0.0035) *
            (0.5 + math.exp(-ym / 0.02) + math.exp(-(hm - ym) / 0.02)) +
        0.25 * math.exp(-dFore / 0.0025) +
        0.2 * math.exp(-ym / 0.003);
    return math.min(1.0, z);
  }

  /// What a rubbed texel of [c] shows: the cloth worn to its threads, the
  /// leather scuffed, paper's fibres, the board grimy, the card white
  /// under the gloss.
  int _worn(int c) => switch (material) {
    'cloth' => mix(c, 0xFFCFC6B4, 0.5),
    'leather' => mix(c, 0xFFB08F6A, 0.45),
    'paper' => mix(c, 0xFFE8DFC8, 0.55),
    'board' => shade(c, 0.7),
    _ => mix(c, 0xFFFFFFFF, 0.55),
  };

  void _wearOn(CoverSide side) {
    if (wear <= 0) return;
    for (var y = 0; y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        final z = _zone(side, x, y);
        final i = y * _w + x;
        // The photo tiles as masks: the leather's pores for rubbing, the
        // paper's fibres for where gilt comes away.
        final m = (_leatherTile.at(x + 11, y + 5) + 1) / 2;
        if (_m.gilt[i] != 0) {
          final m2 = (_paperTile.at(x * 2 + 3, y + 9) + 1) / 2;
          if (wear * (0.3 + 0.7 * z) > 0.3 + 0.6 * m2) {
            _p.set(x, y, _m.gilt[i]);
          }
        }
        if (z * wear * 1.5 > 0.32 + 0.68 * m) {
          final c = _p.get(x, y);
          _p.set(x, y, _m.paper[i] != 0 ? shade(c, 0.78) : _worn(c));
        }
      }
    }
  }

  // ---------------------------------------------------------- palette

  /// The cover's few colours (at most 12): its material's light and
  /// shade, the accent, the lettering, the metal and paper where used,
  /// the worn colour.
  List<int> _palette() {
    final out = <int>[];
    void add(int c) {
      if (out.length >= 12) return;
      for (final o in out) {
        if (_rgbDist(o, c) < 18) return;
      }
      out.add(c);
    }

    final used = <int>{};
    for (var y = 0; y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        used.add(_p.get(x, y));
      }
    }
    bool has(int c) => used.contains(c);
    final mid = _mat(cover, 3, 3);
    add(cover);
    add(shade(cover, 0.62));
    add(mix(cover, 0xFFFFFFFF, 0.22));
    if (has(ink) || layout == null) add(ink);
    add(accent);
    if (gilt) {
      add(metal);
      add(shade(metal, 0.55));
      add(mix(metal, 0xFFFFFFFF, 0.45));
    }
    if (_m.paper.contains(1)) {
      add(paper);
      add(shade(paper, 0.8));
    }
    if (wear > 0) add(_worn(cover));
    add(shade(cover, 0.82));
    add(shade(accent, 0.7));
    add(shade(cover, 0.4));
    if (has(0xFF1E1B26)) add(0xFF1E1B26);
    if (has(0xFFF4EFE2)) add(0xFFF4EFE2);
    add(mix(accent, 0xFFFFFFFF, 0.3));
    add(mid);
    return out;
  }
}

int _rgbDist(int a, int b) {
  final dr = ((a >> 16) & 255) - ((b >> 16) & 255);
  final dg = ((a >> 8) & 255) - ((b >> 8) & 255);
  final db = (a & 255) - (b & 255);
  return math.sqrt(2 * dr * dr + 4 * dg * dg + 3 * db * db) ~/ 3;
}

int _nearest(List<int> pal, int c) {
  var best = pal.first;
  var bd = 1 << 30;
  for (final p in pal) {
    final d = _rgbDist(p, c);
    if (d < bd) {
      bd = d;
      best = p;
    }
  }
  return best;
}

/// A coverage stamped into [fc] lit from the top left: embossed ('raised':
/// lighter, a lit lip above-left, a shadow below-right), debossed
/// ('pressed': darker, the hollow's upper-left wall in shadow, its
/// lower-right lip lit) or gilt ('foil': pressed in and filled with the
/// metal's photo tile, [metal] its colour, glinting on the lit side, a
/// shade edge below-right). Blind stamping only shades what is there.
/// Gilt texels are marked in [marks] with what shows if they rub off.
void _stampCov(
  _Face fc,
  (int, int, int, int, List<double>) cov,
  String style,
  int metal,
  _Marks? marks, {
  bool thin = false,
}) {
  final (xa, ya, w, h, m) = cov;
  double at(int i, int j) =>
      i < 0 || j < 0 || i >= w || j >= h ? 0 : m[j * w + i];
  final out = <(int, int, int)>[];
  for (var j = -1; j <= h; j++) {
    for (var i = -1; i <= w; i++) {
      final x = xa + i, y = ya + j;
      if (x < 0 || y < 0 || x >= fc.w || y >= fc.h) continue;
      final base = fc.get(x, y);
      final me = at(i, j);
      final ul = math.max(
        at(i - 1, j - 1),
        math.max(at(i - 1, j), at(i, j - 1)),
      );
      final dr = math.max(
        at(i + 1, j + 1),
        math.max(at(i + 1, j), at(i, j + 1)),
      );
      int? c;
      if (me > 0.5) {
        c = switch (style) {
          'raised' => mix(shade(base, 1.12), 0xFFFFFFFF, 0.2),
          'pressed' => shade(base, 0.6),
          _ => () {
            final g = _metalTexel(metal, fc.x0 + x, fc.y0 + y);
            if (marks != null && x < marks.w && y < marks.h) {
              marks.gilt[y * marks.w + x] = shade(base, 0.6);
            }
            return ul < 0.5 ? mix(g, 0xFFFFFFFF, 0.4) : g;
          }(),
        };
        c = mix(base, c, ((me - 0.5) * 2.5).clamp(0.0, 1.0));
      } else if (dr > 0.5 && !thin) {
        c = style == 'raised' ? mix(base, 0xFFFFFFFF, 0.45) : shade(base, 0.42);
      } else if (ul > 0.5) {
        c = style == 'raised'
            ? shade(base, 0.45)
            : style == 'foil'
            ? shade(base, 0.5)
            : mix(base, 0xFFFFFFFF, 0.38);
      }
      if (c != null) out.add((x, y, c));
    }
  }
  for (final (x, y, c) in out) {
    fc.set(x, y, c);
  }
}

// ------------------------------------------------------------ extras' art

/// The obi band's paper, [w] by [h] texels (its length round the book
/// across): the obi's colour on the paper tile, a stripe of the accent,
/// a line of words where they can be read.
void _obiArt(_Page p, int w, int h, int q, GameItemDesign d) {
  final c = _col(d, 'bookObi');
  final accent = _col(d, 'bookAccent');
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      p.set(x, y, _paperTile.texel(c, x, y));
    }
  }
  final sy = (h * 0.72).round();
  for (var y = sy; y < sy + math.max(1, h ~/ 8); y++) {
    for (var x = 0; x < w; x++) {
      p.set(x, y, accent);
    }
  }
  final kana = _hasKana(bookTitleOf(d));
  final words = kana ? 'しんかん' : 'NEW EDITION';
  final f = bookFontOf(kana ? 'dialog' : 'small');
  final ink = _pick(c, [0xFF1E1B26, accent, 0xFFF4EFE2]);
  final lay = f.layout(words, style: PixelTextStyle(color: ink));
  final s = math.max(1, (h * 0.45 / f.cellHeight).floor());
  if (lay.height * s > h * 0.6) return;
  final buf = _render(f, lay);
  // In the middle of the front (the strip runs round the book from the
  // back's fore-edge: the front is its end, its start on a manga).
  final k = BookDims(d);
  final total = 2 * k.w + k.t * (k.spine == 'rounded' ? 1.2 : 1.0);
  final half = (k.w / 2) / total;
  final u = k.spec.rtl ? half : 1 - half;
  final x0 = (w * u - buf.width * s / 2).round(), y0 = (h * 0.12).round();
  for (var y = 0; y < buf.height * s; y++) {
    for (var x = 0; x < buf.width * s; x++) {
      if ((buf.pixels[(y ~/ s) * buf.width + x ~/ s] >> 24) & 255 > 127) {
        p.set(x0 + x, y0 + y, ink);
      }
    }
  }
}

/// A sticker or label's words, whole dots, centred in ([x0], [y0], [w],
/// [h]); nothing if they would not fit.
void _smallWords(_Page p, String text, int x0, int y0, int w, int h, int ink) {
  final f = bookFontOf('small');
  final lay = f.layout(
    text,
    style: PixelTextStyle(color: ink, align: PixelAlign.center),
  );
  if (lay.textWidth > w || lay.height > h) return;
  final buf = _render(f, lay);
  final xa = x0 + (w - buf.width) ~/ 2, ya = y0 + (h - buf.height) ~/ 2;
  for (var y = 0; y < buf.height; y++) {
    for (var x = 0; x < buf.width; x++) {
      if ((buf.pixels[y * buf.width + x] >> 24) & 255 > 127) {
        p.set(xa + x, ya + y, ink);
      }
    }
  }
}

/// The price sticker: its colour on the paper tile, a darker rim, the
/// price.
void _stickerArt(_Page p, int w, int h, GameItemDesign d) {
  final c = _col(d, 'bookSticker');
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final rim = x == 0 || y == 0 || x == w - 1 || y == h - 1;
      p.set(x, y, rim ? shade(c, 0.7) : _paperTile.texel(c, x, y, gain: 0.6));
    }
  }
  _smallWords(
    p,
    bookPriceOf(d),
    1,
    1,
    w - 2,
    h - 2,
    _pick(c, [0xFF1E1B26, 0xFFF4EFE2]),
  );
}

/// A library label: white paper, a rule under the class number, the
/// number and the title's letters.
void _labelArt(_Page p, int w, int h, int q, GameItemDesign d) {
  const white = 0xFFF2EEE4;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      p.set(x, y, _paperTile.texel(white, x, y, gain: 0.6));
    }
  }
  final (n, tag) = libraryNumberOf(d);
  const ink = 0xFF1E1B26;
  _smallWords(p, n, 0, 0, w, h ~/ 2, ink);
  _smallWords(p, tag, 0, h ~/ 2, w, h - h ~/ 2, ink);
  for (var x = q; x < w - q; x++) {
    p.set(x, h ~/ 2, mix(white, ink, 0.5));
  }
}

/// Tab [i]: its colour on the paper tile and its letter (A, B, C...).
void _tabArt(_Page p, int w, int h, int i, int colour) {
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      p.set(x, y, _paperTile.texel(colour, x, y, gain: 0.5));
    }
  }
  final ink = _pick(colour, [0xFF1E1B26, 0xFFF4EFE2]);
  final f = bookFontOf('dialog');
  final lay = f.layout(
    String.fromCharCode(65 + i),
    style: PixelTextStyle(color: ink),
  );
  final buf = _render(f, lay);
  if (buf.width > w || buf.height > h) return;
  final xa = (w - buf.width) ~/ 2 + w ~/ 6, ya = (h - buf.height) ~/ 2;
  for (var y = 0; y < buf.height; y++) {
    for (var x = 0; x < buf.width; x++) {
      if ((buf.pixels[y * buf.width + x] >> 24) & 255 > 127) {
        p.set(xa + x, ya + y, ink);
      }
    }
  }
}

/// The colours of the index tabs, in order: the tabs' own, the book's
/// accent, then lighter and darker turns of them.
List<int> bookTabColours(GameItemDesign d) {
  final t = _col(d, 'bookTabs'), a = _col(d, 'bookAccent');
  return [
    t,
    a,
    mix(t, 0xFFFFFFFF, 0.45),
    mix(a, 0xFFFFFFFF, 0.4),
    shade(t, 0.7),
  ];
}

/// Whether [f] has every letter of [text].
bool _canWrite(PixelFont f, String text) =>
    text.runes.every((c) => c == 0x20 || c == 0x0A || f.has(c));

/// [b] cut down to its inked texels.
PixelBuffer _trim(PixelBuffer b) {
  var x0 = b.width, y0 = b.height, x1 = -1, y1 = -1;
  for (var y = 0; y < b.height; y++) {
    for (var x = 0; x < b.width; x++) {
      if ((b.pixels[y * b.width + x] >> 24) & 255 == 0) continue;
      if (x < x0) x0 = x;
      if (x > x1) x1 = x;
      if (y < y0) y0 = y;
      if (y > y1) y1 = y;
    }
  }
  if (x1 < 0) return b;
  final o = PixelBuffer(x1 - x0 + 1, y1 - y0 + 1);
  for (var y = 0; y < o.height; y++) {
    for (var x = 0; x < o.width; x++) {
      o.pixels[y * o.width + x] = b.pixels[(y + y0) * b.width + x + x0];
    }
  }
  return o;
}
