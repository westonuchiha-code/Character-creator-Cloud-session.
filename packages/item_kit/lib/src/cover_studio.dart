part of 'paint.dart';

// The Cover Studio: a book's covers and spine painted from layers, at
// the size the game shows them (coverTexels: about 64 by 96 texels in the
// PS1 look, twice that each way in the finer looks; never drawn bigger
// and shrunk):
//   1. the cover's material in a few flat tones of its colour: cloth's
//      ribs and slubs, leather's pores and sheen, paper's fibres, board's
//      streaks (the owner's photo tiles give the grain), glossy card's
//      band of light; lit from the head corner by the spine, a groove at
//      a hard cover's hinge;
//   2. a layout (cover_layouts.dart): fields, bands, a pattern, panels;
//   3. the title and author in a font_kit font, whole dots only, with a
//      lettering finish: printed ink, blind embossed or debossed (read by
//      a lit edge and a shadow), gilt stamped (catching the light in
//      bands, a dark edge under it) or on a pasted paper label;
//   4. decoration from the ornament library (cover_ornaments.dart): rules,
//      frames, corner pieces, fleurons, emblems; a picture from the picture
//      library (cover_pictures.dart: small prints in up to three inks,
//      bolder in a big slot), or a two-colour print of roofs or a sea
//      under a slatted sun;
//   5. wear where hands touch: rubbed then bare fore corners and foot,
//      the spine's head and foot, rubbed gilt, scratches, a paperback's
//      creases by the spine;
// then every texel is put to the cover's small palette (at most 16
// colours, a PS1 4-bit CLUT). The same design always paints the same
// cover.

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

/// The most colours a cover is painted in (a 4-bit CLUT's).
const coverPaletteSize = 16;

/// [d]'s [side] as the Cover Studio paints it ([clean]: the finer looks'
/// size, twice the PS1's each way).
CoverImage paintCover(
  GameItemDesign d, {
  CoverSide side = CoverSide.front,
  bool clean = false,
}) => _Studio(d, clean ? 2 : 1).paint(side);

/// Whether the lettering picked is on [d]'s cover, back or spine: a title
/// too long for it there is in the small letters.
bool bookFontShows(GameItemDesign d) {
  if (d.part('bookFont', 'dialog') == 'small') return true;
  final small = d.copyWith(parts: {...d.parts, 'bookFont': 'small'});
  return CoverSide.values.any((side) {
    final a = paintCover(d, side: side).px;
    final b = paintCover(small, side: side).px;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return true;
    }
    return false;
  });
}

/// The owner's board photo tile (bare pressed card).
final PhotoTile _boardTile = photoTile('board')!;

/// Texels marked while painting: gilt (and what is under it, for when it
/// rubs off), pasted paper, and the flat colour of the field each is on.
class _Marks {
  _Marks(this.w, this.h)
    : gilt = Uint32List(w * h),
      paper = Uint8List(w * h),
      base = Uint32List(w * h);
  final int w, h;

  /// Gilt texels hold what shows when the gold rubs off (0: no gilt).
  final Uint32List gilt;
  final Uint8List paper;
  final Uint32List base;
}

/// Whole-dot text: a font's picture and how many texels a dot is.
class _Words {
  _Words(this.buf, this.s);
  final PixelBuffer buf;
  final int s;
  int get w => buf.width * s;
  int get h => buf.height * s;
}

typedef _Cov = (int, int, int, int, List<double>);

const _dark = 0xFF1E1B26, _cream = 0xFFF4EFE2;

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
    paperShade = shade(paper, 0.86);
    metalLight = mix(metal, 0xFFFFFFFF, 0.55);
    metalDark = shade(metal, 0.6);
  }
  final GameItemDesign d;
  final int q;
  final BookDims k;
  late final int cw, ch, sw;
  late final int cover, accent, ink, pages, metal, paper, paperShade;
  late final int metalLight, metalDark;
  late final String material, finish, layoutId, title, author;
  late final CoverLayout? layout;
  late final double wear;
  late final int seed;
  late final PixelFont font;
  final PixelFont small = bookFontOf('small');

  bool get gilt => finish == 'foil';
  bool get blind => finish == 'raised' || finish == 'pressed';
  BookSpec get spec => k.spec;

  /// A hard cover (boards): a hinge groove, board under its corners.
  bool get hard => !spec.wrapped;

  /// How frames and rules are put on: as the lettering, except that a
  /// paper label's book has them pressed in.
  String get decoFinish => finish == 'label' ? 'pressed' : finish;

  late _Page _p;
  late _Face _fc;
  late _Marks _m;
  CoverSide _side = CoverSide.front;
  int _w = 0, _h = 0;

  CoverImage paint(CoverSide side) {
    final (w, h, wm) = switch (side) {
      CoverSide.spine => (sw, ch, 2 * k.pz),
      _ => (cw, ch, k.w),
    };
    _w = w;
    _h = h;
    _side = side;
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
    _hinge(side);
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

  /// A field of [base] in one of five flat tones: 0 its deep shade, 1
  /// and 2 in shadow, 3 itself, 4 lit.
  int _tone(int base, int level) => switch (level) {
    0 => shade(base, 0.5),
    1 => shade(base, 0.72),
    2 => shade(base, 0.87),
    3 => base,
    _ => mix(base, 0xFFFFFFFF, 0.18),
  };

  int _level(double t) => t < -0.62
      ? 0
      : t < -0.33
      ? 1
      : t < -0.12
      ? 2
      : t < 0.3
      ? 3
      : 4;

  /// The light on texel ([x], [y]): from the head corner on the left,
  /// falling off down and across; the foot and far edge turn away from
  /// it, the head and near edge catch it. A spine is lit along its
  /// middle.
  double _light(int x, int y) {
    final u = (x + 0.5) / _w, v = (y + 0.5) / _h;
    if (_side == CoverSide.spine) {
      return 0.12 - 0.5 * (u - 0.5).abs() - 0.1 * v;
    }
    var l = 0.15 - 0.3 * (0.4 * u + 0.6 * v);
    final e = math.min(_w - 1 - x, _h - 1 - y);
    if (e < q) {
      l -= 0.3;
    } else if (e < 2 * q) {
      l -= 0.08;
    }
    if (math.min(x, y) < q) l += 0.12;
    return l;
  }

  /// The cover material in [base] at texel ([x], [y]): a tone of [base]
  /// by the light and the material's grain (the owner's photo tiles).
  int _mat(int base, int x, int y) {
    final l = _light(x, y);
    double t;
    switch (material) {
      case 'cloth':
        // Ribs across (every other row in shade) and slubs: the cloth
        // tile read three texels a thread.
        final slub = clothAt(_bookCloth, x ~/ 3 + y * 5, y)!;
        t = l + (y.isOdd ? -0.09 : 0.05) + 0.24 * slub;
      case 'leather':
        // Hide: even, single dark pores, a soft sheen slanting across
        // the board.
        final g = _leatherTile.at(x, y);
        final u = (x + 0.5) / _w, v = (y + 0.5) / _h;
        final s = (u + 0.5 * v - 0.42) / 0.14;
        t =
            l +
            (_noise(x, y, seed, cell: 9 * q) - 0.5) * 0.05 +
            (g < -0.72 && _hash(x, y, seed + 5) < 0.6 ? -0.24 : 0) +
            (_side == CoverSide.spine ? 0 : 0.14 * math.exp(-s * s));
      case 'paper':
        final f = _paperTile.at(x, y);
        t =
            0.7 * l +
            (f > 0.6
                ? 0.3
                : f < -0.62
                ? -0.22
                : 0);
      case 'board':
        // Pressed card: fibres lying across, dark flecks.
        t =
            l +
            0.3 * _boardTile.at(x ~/ 4 + y * 3, y) +
            (_hash(x, y, seed) < 0.02 ? -0.3 : 0);
      default:
        // Glossy card: flat, two slanting bands of light.
        final s = ((x + y * 0.5) / q).floor() % 72;
        t = 0.6 * l + (s < 4 || (s >= 7 && s < 9) ? 0.6 : 0);
    }
    return _tone(base, _level(t));
  }

  void _materialFill(int x0, int y0, int w, int h, int base) {
    for (var y = math.max(0, y0); y < math.min(_h, y0 + h); y++) {
      for (var x = math.max(0, x0); x < math.min(_w, x0 + w); x++) {
        _p.set(x, y, _mat(base, x, y));
        _m.base[y * _w + x] = base;
      }
    }
  }

  /// The flat colour of the field at ([x], [y]).
  int _baseAt(int x, int y) =>
      _m.base[y.clamp(0, _h - 1) * _w + x.clamp(0, _w - 1)];

  /// A hard cover's hinge: a groove down the cover by the spine.
  void _hinge(CoverSide side) {
    if (!hard || side == CoverSide.spine || _w < 16 * q) return;
    final spineLeft = (side == CoverSide.front) != spec.rtl;
    for (var i = 0; i < q; i++) {
      final gx = spineLeft ? 2 * q + i : _w - 1 - 2 * q - i;
      for (var y = 0; y < _h; y++) {
        if (_m.paper[y * _w + gx] != 0) continue;
        _p.set(gx, y, shade(_p.get(gx, y), 0.7));
      }
    }
  }

  // ---------------------------------------------------------- boxes

  /// [b] in texels on a face [w] by [h] (mirrored across on a book read
  /// right to left when [mirror]).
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
  /// one (null if neither fits). [caps]: in capitals, a dot more between
  /// letters where that still fits.
  _Words? _fit(
    String text,
    int w,
    int h, {
    int lines = 3,
    bool smallFirst = false,
    bool caps = false,
  }) {
    if (text.isEmpty || w < 3 || h < 3) return null;
    final upper = text.toUpperCase();
    for (final f in _fontsFor(text, smallFirst)) {
      final up = caps && !_hasKana(text) && _canWrite(f, upper);
      final t = up ? upper : text;
      // (Whole dots of the look's own size: the finer looks' cover is
      // the PS1's, twice as fine.)
      for (var s = math.max(1, h ~/ (6 * q)) * q; s >= q; s -= q) {
        for (final space in up ? const [1, 0] : const [0]) {
          final lay = f.layout(
            t,
            style: PixelTextStyle(
              align: PixelAlign.center,
              color: 0xFFFFFFFF,
              letterSpacing: space,
              lineSpacing: 1,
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
    bool caps = false,
    double grow = 1.8,
  }) =>
      _fit(text, w, h, lines: lines, smallFirst: smallFirst, caps: caps) ??
      _fit(
        text,
        w,
        (h * grow).round(),
        lines: lines + 1,
        smallFirst: smallFirst,
        caps: caps,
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
  _Cov _cov(_Words wd, int x0, int y0) {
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
    bool caps = false,
  }) {
    final st = style ?? finish;
    final pad = st == 'label' ? 4 * q : 0;
    final wd = _fitGrow(
      text,
      bw - 2 * pad,
      bh - 2 * pad,
      lines: lines,
      smallFirst: smallFirst,
      caps: caps,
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

  /// A pasted label of [box]'s width holding the title, a short rule and
  /// the author, as tall as they need; its words printed (gilt on a gilt
  /// book).
  void _labelBlock(CoverBox box, int lines) {
    final (x, y, w, _) = _box(box);
    final pad = 4 * q;
    final t = _fitGrow(title, w - 2 * pad, (_h * 0.2).round(), lines: lines);
    final a = _authorFit(w - 2 * pad, (_h * 0.09).round());
    if (t == null) return;
    final gap = a == null ? 0 : 5 * q;
    final h = pad * 2 + t.h + gap + (a?.h ?? 0);
    _pasteLabel(x, y, w, h);
    final style = _labelInk;
    _put(_cov(t, x + (w - t.w) ~/ 2, y + pad), style, onPaper: true);
    if (a != null) {
      final rw = math.min(w - 2 * pad, 10 * q);
      _put(
        _ruleCov('plain', x + (w - rw) ~/ 2, y + pad + t.h + 2 * q, rw, q),
        style,
        onPaper: true,
      );
      _put(
        _cov(a, x + (w - a.w) ~/ 2, y + pad + t.h + gap),
        style,
        onPaper: true,
      );
    }
  }

  /// A coverage put on as [style]: printed flat, or stamped.
  void _put(_Cov c, String style, {bool onPaper = false, int? colour}) {
    final (xa, ya, w, h, m) = c;
    if (style != 'ink') {
      _stampOn(c, style);
      return;
    }
    final bg = _under(xa + w ~/ 2, ya + h ~/ 2);
    final col =
        colour ??
        (onPaper
            ? _inkOn(paper, ink, [cover, _dark])
            : _inkOn(bg, ink, [accent]));
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        if (m[j * w + i] < 0.5) continue;
        final x = xa + i, y = ya + j;
        if (x < 0 || y < 0 || x >= _w || y >= _h) continue;
        _p.set(x, y, col);
      }
    }
  }

  /// A coverage stamped into the cover, lit from the head corner on the
  /// left, in flat tones of the field it is on (the grain pressed out):
  /// embossed ('raised': lit, its shadow thrown down and right),
  /// debossed ('pressed': in shade, the hollow's far lip lit) or gilt
  /// ('foil': the metal, bright where a band of light crosses it and on
  /// the strokes' leading corners, dark along the foot of thick strokes,
  /// the impression's shadow under it). Gilt texels are marked with what
  /// shows when the gold rubs off.
  void _stampOn(_Cov cov, String style) {
    final (xa, ya, w, h, m) = cov;
    bool on(int i, int j) =>
        i >= 0 && j >= 0 && i < w && j < h && m[j * w + i] > 0.5;
    // Thick strokes (two texels or more) have edges of their own to
    // light and shade; hairlines are one tone and throw a thin shadow.
    var thick = false;
    for (var j = 0; j < h - 1 && !thick; j++) {
      for (var i = 0; i < w - 1; i++) {
        if (on(i, j) && on(i + 1, j) && on(i, j + 1) && on(i + 1, j + 1)) {
          thick = true;
          break;
        }
      }
    }
    final out = <(int, int, int)>[];
    final phase = seed % 29;
    if (style != 'foil') {
      // The grain pressed out round a blind stamp: flat for two texels.
      bool near(int i, int j) {
        for (var b = -2; b <= 2; b++) {
          for (var a = -2; a <= 2; a++) {
            if (on(i + a, j + b)) return true;
          }
        }
        return false;
      }

      for (var j = -2; j < h + 2; j++) {
        for (var i = -2; i < w + 2; i++) {
          final x = xa + i, y = ya + j;
          if (x < 0 || y < 0 || x >= _w || y >= _h) continue;
          if (_m.paper[y * _w + x] != 0 || _m.gilt[y * _w + x] != 0) continue;
          if (near(i, j)) _p.set(x, y, _baseAt(x, y));
        }
      }
    }
    for (var j = -1; j <= h; j++) {
      for (var i = -1; i <= w; i++) {
        final x = xa + i, y = ya + j;
        if (x < 0 || y < 0 || x >= _w || y >= _h) continue;
        final b = _m.paper[y * _w + x] != 0 ? paper : _baseAt(x, y);
        if (on(i, j)) {
          final lead = thick && (!on(i - 1, j) || !on(i, j - 1));
          switch (style) {
            case 'raised':
              out.add((x, y, !thick || lead ? _blindHi(b) : b));
            case 'pressed':
              out.add((x, y, !thick || lead ? _blindLo(b) : _tone(b, 1)));
            default:
              _m.gilt[y * _w + x] = _tone(b, 0);
              final band = ((x + 0.55 * y) / q + phase).floor() % 44 < 10;
              final foot = thick && !on(i, j + 1) && on(i, j - 1);
              out.add((
                x,
                y,
                band || (lead && !on(i - 1, j) && !on(i, j - 1))
                    ? metalLight
                    : foot
                    ? metalDark
                    : metal,
              ));
          }
        } else if (on(i - 1, j - 1) ||
            (thick && style != 'foil' && (on(i - 1, j) || on(i, j - 1)))) {
          out.add((
            x,
            y,
            style == 'pressed'
                ? _blindHi(b)
                : style == 'raised'
                ? _blindLo(b)
                : _tone(b, 0),
          ));
        }
      }
    }
    for (final (x, y, c) in out) {
      _p.set(x, y, c);
    }
  }

  /// A blind stamp's lit and shaded tones of the field [b]: further
  /// from it than the material's own tones, and furthest the way the
  /// field has room to go (a light board reads by its shadows, a dark
  /// leather by its lit edges).
  int _blindHi(int b) => mix(b, 0xFFFFFFFF, _lum(b) > 0.45 ? 0.5 : 0.45);
  int _blindLo(int b) => shade(b, _lum(b) > 0.45 ? 0.52 : 0.4);

  /// A paper texel (a pasted label): flat, a darker fibre here and
  /// there.
  int _paperAt(int x, int y) =>
      _paperTile.at(x + 7, y + 3) < -0.62 ? paperShade : paper;

  /// A pasted paper label: toned at its cut edge, a thin rule inside
  /// (where there is room), its shadow on the cover down and right.
  void _pasteLabel(int x0, int y0, int w, int h) {
    if (gilt) {
      _pastePiece(x0, y0, w, h);
      return;
    }
    for (var y = y0 + 1; y <= y0 + h; y++) {
      for (var x = x0 + 1; x <= x0 + w; x++) {
        if (x < 0 || y < 0 || x >= _w || y >= _h) continue;
        if (x < x0 + w && y < y0 + h) continue;
        _p.set(x, y, _tone(_baseAt(x, y), 0));
      }
    }
    final rule = _pick(paper, [cover, ink, _dark]);
    final ruled = w > 12 * q && h > 10 * q;
    final r = 2 * q;
    for (var y = y0; y < y0 + h; y++) {
      for (var x = x0; x < x0 + w; x++) {
        if (x < 0 || y < 0 || x >= _w || y >= _h) continue;
        final i = x - x0, j = y - y0;
        final e = math.min(math.min(i, j), math.min(w - 1 - i, h - 1 - j));
        _p.set(
          x,
          y,
          e == 0
              ? paperShade
              : ruled && e >= r && e < r + q
              ? rule
              : _paperAt(x, y),
        );
        _m.paper[y * _w + x] = 1;
        _m.gilt[y * _w + x] = 0;
      }
    }
  }

  /// The colour of a gilt book's title piece: the accent where gold
  /// reads on it, else the cover's deep shade.
  int get _pieceColour =>
      (_lum(accent) - _lum(metal)).abs() > 0.28 ? accent : _tone(cover, 0);

  /// A gilt book's label: a piece of the title colour let into the
  /// cover, a gilt hairline round it (where there is room).
  void _pastePiece(int x0, int y0, int w, int h) {
    _materialFill(x0, y0, w, h, _pieceColour);
    _put(_rectCov(x0, y0, w, h, t: 1), 'ink', colour: _tone(_pieceColour, 0));
    if (w > 12 * q && h > 10 * q) {
      _put(
        _rectCov(x0 + 2 * q, y0 + 2 * q, w - 4 * q, h - 4 * q, t: q),
        'foil',
      );
    }
  }

  // ---------------------------------------------------------- marks

  /// A rectangle's coverage ([x0], [y0], [w], [h] texels), filled or
  /// only its outline [t] texels thick.
  _Cov _rectCov(int x0, int y0, int w, int h, {int? t}) {
    final m = List<double>.filled(math.max(0, w * h), 0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final on = t == null || x < t || y < t || x >= w - t || y >= h - t;
        if (on) m[y * w + x] = 1;
      }
    }
    return (x0, y0, w, h, m);
  }

  /// A hairline frame [inset] texels in; double: a second a dot inside
  /// it. [corner]: a corner piece set inside its corners (a double
  /// frame has a small lozenge there if none is named).
  void _frame(int inset, bool dbl, String style, {String? corner}) {
    if (_w - 2 * inset < 6 || _h - 2 * inset < 6) return;
    _put(
      _rectCov(inset, inset, _w - 2 * inset, _h - 2 * inset, t: q),
      style,
      colour: _decoInk,
    );
    var inner = inset;
    if (dbl) {
      inner = inset + 2 * q;
      _put(
        _rectCov(inner, inner, _w - 2 * inner, _h - 2 * inner, t: q),
        style,
        colour: _decoInk,
      );
    }
    final c = corner ?? (dbl ? 'dot' : null);
    if (c != null) _corners(inner + 2 * q, c, style);
  }

  /// Corner piece [id] in the cover's four corners, [inset] texels in.
  void _corners(int inset, String id, String style) {
    final o = _ornaments['corner_$id'];
    if (o == null) return;
    final w = o.w * q, h = o.h * q;
    if (_w < 2 * (inset + w) + 4 * q || _h < 2 * (inset + h) + 4 * q) return;
    for (final (fx, fy) in [
      (false, false),
      (true, false),
      (false, true),
      (true, true),
    ]) {
      _put(
        _ornCov(
          o,
          fx ? _w - inset - w : inset,
          fy ? _h - inset - h : inset,
          q,
          flipX: fx,
          flipY: fy,
        ),
        style,
        colour: _decoInk,
      );
    }
  }

  /// Ink for printed decoration: the accent where it reads, else the
  /// lettering's colour.
  int get _decoInk => _pick(cover, [accent, ink]);

  /// A rule across at height [y] (fraction), [half] of the width each
  /// way from the middle, in the rule style [kind].
  void _rule(double y, double half, String style, String kind) {
    final x0 = ((0.5 - half) * _w).round();
    final w = math.max(2, ((0.5 + half) * _w).round() - x0);
    final c = _ruleCov(kind, x0, 0, w, q);
    final yy = (y * _h).round() - c.$4 ~/ 2;
    _put((x0, yy, w, c.$4, c.$5), style, colour: _decoInk);
  }

  // ---------------------------------------------------------- picture

  /// The picture slot ([bx], [by], [bw], [bh] texels): the design's
  /// picture (a print from the picture library, cover_pictures.dart, or
  /// an emblem from the ornament library), or one the studio picks (an
  /// emblem, or a fleuron in a fleuron's slot); a big slot with no
  /// picture chosen holds a two-colour print of roofs or sea.
  void _picture(int bx, int by, int bw, int bh, CoverPicture kind) {
    if (kind == CoverPicture.scene) {
      _scene(bx, by, bw, bh);
      return;
    }
    final emblem = d.part('bookEmblem', 'none');
    if (coverPrintOf(emblem) case final pr?
        when pr.w * q <= bw && pr.h * q <= bh) {
      _printSmall(pr, bx, by, bw, bh);
      return;
    }
    var o = _ornaments[emblem];
    if (o == null && kind == CoverPicture.ornament) {
      o = _ornaments[coverEmblemIds[(seed >> 2) % coverEmblemIds.length]];
    }
    // (An emblem too big for the slot: a fleuron instead.)
    if (o == null || o.w * q > bw || o.h * q > bh) {
      o = _ornaments[_fleurons[(seed >> 2) % _fleurons.length]]!;
      if (o.w * q > bw || o.h * q > bh) return;
    }
    final int s = q * math.max(1, math.min(bw ~/ (o.w * q), bh ~/ (o.h * q)));
    _put(
      _ornCov(o, bx + (bw - o.w * s) ~/ 2, by + (bh - o.h * s) ~/ 2, s),
      decoFinish,
      colour: _decoInk,
    );
  }

  /// [p]'s dots of ink [k] with its corner at ([x0], [y0]), [s] texels a
  /// dot.
  _Cov _printCov(CoverPrint p, int k, int x0, int y0, int s) {
    final w = p.w * s, h = p.h * s;
    final m = List<double>.filled(w * h, 0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (p.at(x ~/ s, y ~/ s) == k) m[y * w + x] = 1;
      }
    }
    return (x0, y0, w, h, m);
  }

  /// A second colour that is neither [bg] nor [key]: the accent, else
  /// the lettering's ink, else a tone of [bg].
  int _secondInk(int bg, int key) {
    for (final c in [accent, ink, metal]) {
      if (_rgbDist(c, bg) > 34 && _rgbDist(c, key) > 34) return c;
    }
    return _tone(bg, _lum(bg) > 0.5 ? 1 : 4);
  }

  /// A library picture in a small slot, put on like the book's
  /// decoration. Printed: the key block in the lettering's ink, the
  /// second colour, the light one. Gilt: the key block stamped in gold,
  /// the second colour printed beside it (black and gold work on cloth).
  /// Blind: the key block alone.
  void _printSmall(CoverPrint p, int bx, int by, int bw, int bh) {
    final int s = q * math.max(1, math.min(bw ~/ (p.w * q), bh ~/ (p.h * q)));
    final x0 = bx + (bw - p.w * s) ~/ 2, y0 = by + (bh - p.h * s) ~/ 2;
    final bg = _baseAt(bx + bw ~/ 2, by + bh ~/ 2);
    final style = decoFinish;
    if (style != 'ink') {
      _put(_printCov(p, 1, x0, y0, s), style);
      if (style == 'foil') {
        final second = _secondInk(bg, metal);
        _put(_printCov(p, 2, x0, y0, s), 'ink', colour: second);
      }
      return;
    }
    final key = _pick(bg, [ink]);
    final light = _lum(key) > 0.55
        ? _tone(bg, 0)
        : _lum(bg) > 0.7
        ? mix(bg, 0xFFFFFFFF, 0.7)
        : _cream;
    _put(_printCov(p, 3, x0, y0, s), 'ink', colour: light);
    _put(_printCov(p, 2, x0, y0, s), 'ink', colour: _secondInk(bg, key));
    _put(_printCov(p, 1, x0, y0, s), 'ink', colour: key);
  }

  /// A library picture in a big slot, bold as a pulp or a comic cover:
  /// its dots two or three texels each, a black key block, a pale disc
  /// behind it (unless it has a moon or sun of its own), the ground run
  /// across the slot under a picture that stands on it.
  void _printBig(CoverPrint p, int bx, int by, int bw, int bh) {
    final whole = by == 0 && bh >= _h;
    // (A whole cover keeps its head for the title, its foot for the
    // author.)
    final ay = whole ? by + (bh * 0.3).round() : by;
    final ah = whole ? (bh * 0.56).round() : bh;
    _materialFill(bx, by, bw, bh, cover);
    final room = p.ground ? ah * 0.86 : ah - 4.0 * q;
    final int s =
        q *
        math.max(
          1,
          math.min(3, math.min((bw - 2 * q) ~/ (p.w * q), room ~/ (p.h * q))),
        );
    final pw = p.w * s, ph = p.h * s;
    final x0 = bx + (bw - pw) ~/ 2;
    final horizon = ay + (ah * 0.9).round();
    final y0 = p.ground ? horizon - ph : ay + (ah - ph) ~/ 2;
    final dark = _lum(cover) < 0.45;
    final key = dark ? shade(cover, 0.38) : _dark;
    void set(int x, int y, int c) {
      if (x < bx || y < by || x >= bx + bw || y >= by + bh) return;
      if (x < 0 || y < 0 || x >= _w || y >= _h) return;
      _p.set(x, y, c);
    }

    var own = 0;
    for (var y = 0; y < p.h; y++) {
      for (var x = 0; x < p.w; x++) {
        if (p.at(x, y) == 2) own++;
      }
    }
    if (own < p.w * p.h * 0.14) {
      // The disc: slats of the cover cut across its foot, as the prints'
      // sun has.
      final disc = dark
          ? mix(cover, 0xFFFFFFFF, 0.3)
          : _lum(cover) > 0.7
          ? _tone(cover, 2)
          : mix(cover, 0xFFFFFFFF, 0.36);
      final r =
          (math.min(
                    math.min(bw / 2 - 2 * q, math.max(pw, ph) * 0.62),
                    ah * 0.5,
                  ) /
                  q)
              .floor() *
          q.toDouble();
      final cx = x0 + pw / 2;
      final cy = p.ground
          ? math.min(y0 + ph * 0.45, horizon - r * 0.5)
          : y0 + ph / 2;
      for (var y = (cy - r).floor(); y <= (cy + r).ceil(); y++) {
        if (p.ground && y >= horizon) break;
        final dy = y + 0.5 - cy;
        if (dy > r * 0.35 && ((dy - r * 0.35) / q).floor() % 3 == 2) continue;
        for (var x = (cx - r).floor(); x <= (cx + r).ceil(); x++) {
          final dx = x + 0.5 - cx;
          if (dx * dx + dy * dy <= r * r) set(x, y, disc);
        }
      }
    }
    if (p.ground) {
      for (var y = horizon; y < by + bh; y++) {
        for (var x = bx; x < bx + bw; x++) {
          set(x, y, key);
        }
      }
    }
    final second = _secondInk(cover, key);
    final inks = [0, key, second, _cream];
    for (var y = 0; y < ph; y++) {
      for (var x = 0; x < pw; x++) {
        final k = p.at(x ~/ s, y ~/ s);
        if (k != 0) set(x0 + x, y0 + y, inks[k]);
      }
    }
  }

  /// A printed picture in the cover's own colours, flat as a poster: the
  /// city's roofs (their windows lit) or a sea, under a slatted sun (or
  /// the design's emblem) in the accent.
  void _scene(int bx, int by, int bw, int bh) {
    if (coverPrintOf(d.part('bookEmblem', 'none')) case final pr?) {
      _printBig(pr, bx, by, bw, bh);
      return;
    }
    final sea = (seed >> 3).isOdd;
    final dusk = _lum(cover) < 0.3 ? shade(cover, 0.5) : _tone(cover, 0);
    final whole = by == 0 && bh >= _h;
    final horizon = by + (bh * (sea ? 0.64 : 0.74)).round();
    void set(int x, int y, int c) {
      if (x < bx || y < by || x >= bx + bw || y >= by + bh) return;
      if (x < 0 || y < 0 || x >= _w || y >= _h) return;
      _p.set(x, y, c);
    }

    _materialFill(bx, by, bw, bh, cover);
    // The sun, slats of sky cut across its lower half; or the emblem.
    final r = (math.min(bw, bh) * (sea ? 0.24 : 0.2)).roundToDouble();
    final cx = bx + bw * (sea ? 0.5 : 0.4);
    final cy = sea ? horizon - r * 0.15 : by + bh * (whole ? 0.5 : 0.36);
    final emblem = _ornaments[d.part('bookEmblem', 'none')];
    if (emblem != null) {
      final c = _ornCov(
        emblem,
        (cx - emblem.w * q / 2).round(),
        (cy - emblem.h * q / 2).round(),
        q,
      );
      _put(c, 'ink', colour: accent);
    } else {
      for (var y = (cy - r).floor(); y <= (cy + r).ceil(); y++) {
        final dy = y + 0.5 - cy;
        if (dy > 0) {
          // (Wider slats lower down.)
          final band = (dy / q).floor();
          if (band % 3 == 2 || (band > 5 && band % 3 == 1)) continue;
        }
        for (var x = (cx - r).floor(); x <= (cx + r).ceil(); x++) {
          final dx = x + 0.5 - cx;
          if (dx * dx + dy * dy <= r * r) set(x, y, accent);
        }
      }
    }
    if (sea) {
      // The sea: in shade, the sun's path on it in broken strokes.
      for (var y = horizon; y < by + bh; y++) {
        final row = (y - horizon) ~/ q;
        for (var x = bx; x < bx + bw; x++) {
          final dx = ((x + 0.5 - cx) / q).abs();
          final path =
              row.isOdd &&
              dx < r / q * (0.9 - 0.05 * row) &&
              _hash(x ~/ (3 * q), row, seed) > 0.3;
          final crest =
              row % 4 == 2 && _hash(x ~/ (4 * q), row, seed + 2) > 0.62;
          set(
            x,
            y,
            path
                ? accent
                : crest
                ? _tone(cover, 2)
                : dusk,
          );
        }
      }
      return;
    }
    // The roofs: blocks of different widths and heights, a mast or a
    // step on some, a few windows lit.
    var x = bx - (seed % 3) * q;
    var n = 0;
    while (x < bx + bw) {
      final bwid = (3 + (_hash(n, 1, seed) * 5).floor()) * q;
      var hgt = bh * (0.08 + 0.2 * _hash(n, 2, seed));
      if (n % 3 == 1) hgt += bh * 0.12;
      final top = horizon - (hgt / q).round() * q;
      final roof = _hash(n, 3, seed);
      for (var xx = x; xx < x + bwid; xx++) {
        // (A stepped top on some.)
        final edge = xx - x < q || xx - x >= bwid - q;
        final step = roof > 0.6 && edge ? q : 0;
        for (var y = top + step; y < by + bh; y++) {
          set(xx, y, dusk);
        }
      }
      if (roof < 0.28 && bwid >= 4 * q) {
        for (var y = top - 3 * q; y < top; y++) {
          for (var i = 0; i < q; i++) {
            set(x + bwid ~/ 2 + i, y, dusk);
          }
        }
      }
      for (var wy = top + 2 * q; wy < horizon - q; wy += 3 * q) {
        for (var wx = x + q; wx < x + bwid - q; wx += 2 * q) {
          if (_hash(wx ~/ q, wy ~/ q, seed + 7) > 0.3) continue;
          for (var j = 0; j < q; j++) {
            for (var i = 0; i < q; i++) {
              set(wx + i, wy + j, accent);
            }
          }
        }
      }
      x += bwid + (roof > 0.8 ? q : 0);
      n++;
    }
  }

  // ---------------------------------------------------------- front

  void _front() {
    final l = layout;
    if (l == null) {
      // The comics' panels (the first covers' art).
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
      // Bands up the spine side: a broad one, then hairlines.
      var at = 0.05;
      for (var i = 0; i < l.stripes; i++) {
        final wide = i == 0 ? 0.075 : 0.022;
        final b = CoverBox(at, 0, wide, 1);
        final (x, y, w, h) = _box(b, mirror: !spineLeft);
        _materialFill(x, y, math.max(q, w), h, accent);
        at += wide + 0.03;
      }
    }
    if (l.band case final b?) {
      final (x, y, w, h) = _box(b);
      if (b.x > 0) {
        // A band set on the cover: a shadow under it, a rim round it.
        _put(_rectCov(x + q, y + q, w, h), 'ink', colour: _tone(cover, 0));
        _materialFill(x, y, w, h, accent);
        _put(_rectCov(x, y, w, h, t: q), 'ink', colour: _tone(accent, 1));
      } else {
        _materialFill(x, y, w, h, accent);
        final edgeY = b.y == 0 ? y + h - q : y;
        _put(_rectCov(0, edgeY, _w, q), 'ink', colour: _tone(accent, 0));
      }
    }
    final emblem = d.part('bookEmblem', 'none');
    final showPicture = l.placeholder || emblem != 'none';
    if (l.picture case final pic? when showPicture && l.panel == null) {
      final (x, y, w, h) = _box(pic);
      _picture(x, y, w, h, l.pictureKind);
      if (l.pictureKind == CoverPicture.scene && l.band != null && w < _w) {
        // (A picture set in the cover: a keyline round it.)
        _put(
          _rectCov(x - q, y - q, w + 2 * q, h + 2 * q, t: q),
          'ink',
          colour: _pick(cover, [_dark, _cream]),
        );
      }
    }
    if (l.panel case final pn? when !l.pasted) {
      final (x, y, w, h) = _box(pn);
      _put(_rectCov(x, y, w, h, t: q), decoFinish, colour: _decoInk);
      _put(
        _rectCov(x + 2 * q, y + 2 * q, w - 4 * q, h - 4 * q, t: q),
        decoFinish,
        colour: _decoInk,
      );
      if (l.picture case final pic? when showPicture) {
        final (px, py, pw, ph) = _box(pic);
        _picture(px, py, pw, ph, l.pictureKind);
      }
    }
    // Frames: the layout's own, or the design's border.
    final border = d.part('bookBorder', 'none');
    final fr = l.frame > 0
        ? l.frame
        : border == 'none'
        ? 0.0
        : 0.06;
    if (fr > 0) {
      _frame(
        (fr * _w).round(),
        l.doubleFrame || border == 'double',
        decoFinish,
        corner: l.corner,
      );
    } else if (l.corner case final c?) {
      _corners(3 * q, c, decoFinish);
    }
    for (final (i, (y, half)) in l.rules.indexed) {
      final kind = l.ruleStyle == 'thick_thin' && i.isOdd
          ? 'thin_thick'
          : l.ruleStyle;
      _rule(y, half, decoFinish, kind);
    }
    if (l.badge case final b?) {
      final (x, y, w, h) = _box(b);
      final (bg, fg) = _lum(ink) > 0.5 ? (_dark, ink) : (ink, _cream);
      _put(_rectCov(x, y, w, h), 'ink', colour: bg);
      _put(
        _rectCov(x + q, y + q, w - 2 * q, h - 2 * q, t: q),
        'ink',
        colour: fg,
      );
      final wd = _fit('#1', w - 4 * q, h - 4 * q, lines: 1, smallFirst: true);
      if (wd != null) {
        _put(
          _cov(wd, x + (w - wd.w) ~/ 2, y + (h - wd.h) ~/ 2),
          'ink',
          colour: fg,
        );
      }
    }
    // The title and author: on a pasted label, in a cartouche over a
    // pattern, or straight on.
    if (l.pasted) {
      _labelBlock(l.panel!, l.titleLines);
      return;
    }
    final (tx, ty, tw, th) = _box(l.title);
    if (l.cartouche) {
      final t = _fitGrow(title, tw - 6 * q, th - 6 * q, lines: l.titleLines);
      if (t == null) return;
      final pad = 3 * q;
      final cx0 = (_w - t.w) ~/ 2 - pad, cy0 = ty + (th - t.h) ~/ 2 - pad;
      final cwid = t.w + 2 * pad, chgt = t.h + 2 * pad;
      if (finish == 'label') {
        _pasteLabel(cx0, cy0, cwid, chgt);
        _put(_cov(t, cx0 + pad, cy0 + pad), 'ink', onPaper: true);
        return;
      }
      _materialFill(cx0 - q, cy0 - q, cwid + 2 * q, chgt + 2 * q, cover);
      _put(
        _rectCov(cx0 - q, cy0 - q, cwid + 2 * q, chgt + 2 * q, t: q),
        decoFinish,
        colour: _decoInk,
      );
      _put(_cov(t, cx0 + pad, cy0 + pad), finish);
      return;
    }
    _words(title, tx, ty, tw, th, lines: l.titleLines, caps: l.caps);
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

  /// A small repeating motif over the whole cover, printed quietly (the
  /// cover's colour turned a little way to the accent), ten dots apart
  /// and staggered row to row: lozenges, little four-petal flowers,
  /// scallops or pairs of pinstripes (the design's seed picks).
  void _pattern() {
    const per = 10;
    final tint = mix(cover, accent, 0.4);
    final kind = seed % 4;
    for (var y = 0; y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        final i = x ~/ q, j = y ~/ q;
        final row = j ~/ (per ~/ 2);
        final u = (i + (row.isOdd ? per ~/ 2 : 0)) % per - per ~/ 2;
        final v = j % (per ~/ 2) - per ~/ 4;
        final on = switch (kind) {
          0 => u.abs() + v.abs() <= 1,
          1 => u.abs() + v.abs() == 1 || (u.abs() == 2 && v == 0),
          2 => () {
            // (Scallops: the upper arc of a ring on every stagger.)
            final a = (i + (row.isOdd ? per ~/ 2 : 0)) % per - per / 2 + 0.5;
            final b = j % (per ~/ 2) - per / 2 + 0.5;
            final r = math.sqrt(a * a + b * b);
            return (r - 4.6).abs() < 0.55;
          }(),
          _ => i % per == 0 || i % per == 2,
        };
        if (on) _p.set(x, y, tint);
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
          _p.set(0, y, _tone(accent, 1));
          _p.set(_w - 1, y, _tone(accent, 1));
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
        for (final f in [0.055, 0.945]) {
          final c = _ruleCov('double', 0, 0, _w, q);
          _put(
            (0, (f * _h).round() - c.$4 ~/ 2, _w, c.$4, c.$5),
            decoFinish,
            colour: _decoInk,
          );
        }
      }
      // The title down the spine.
      final across = _w - 2 * q;
      final along = (_h * (banded ? 0.62 : 0.68)).round();
      final kana = _hasKana(title);
      final pad = finish == 'label' ? 2 * q : 0;
      // (A gilt leather spine: the title on a piece of the accent,
      // between rules.)
      final piece = gilt && material == 'leather' && !banded && hard;
      _Words? wd;
      for (final text in [title, ...title.split(' ').take(1)]) {
        wd = _spineWords(
          text,
          across - 2 * pad - (piece ? 2 * q : 0),
          along - 2 * pad,
          kana,
        );
        if (wd != null) break;
      }
      if (wd != null) {
        final x0 = (_w - wd.w) ~/ 2,
            y0 = (_h - wd.h) ~/ 2 - (_h * 0.03).round();
        if (finish == 'label') {
          _pasteLabel(x0 - pad, y0 - pad, wd.w + 2 * pad, wd.h + 2 * pad);
        } else if (piece) {
          final py = y0 - 3 * q, ph = wd.h + 6 * q;
          _materialFill(0, py, _w, ph, _pieceColour);
          for (final yy in [py, py + ph - q]) {
            _put(_rectCov(0, yy, _w, q), 'foil');
          }
        }
        _put(
          _cov(wd, x0, y0),
          finish == 'label' ? 'ink' : finish,
          onPaper: finish == 'label',
        );
      }
      // The author's name across the foot, if it fits; a lozenge if not.
      final surname = author.split(' ').last;
      final fy0 = (_h * 0.83).round(), fh = (_h * 0.08).round();
      final a = _fit(surname, _w - 2 * q, fh, lines: 1, smallFirst: true);
      final st = finish == 'label' ? 'pressed' : finish;
      if (a != null) {
        _put(_cov(a, (_w - a.w) ~/ 2, fy0 + (fh - a.h) ~/ 2), st);
      } else if (_w >= 5 * q) {
        final o = _ornaments['lozenge']!;
        _put(
          _ornCov(o, (_w - o.w * q) ~/ 2, fy0 + (fh - o.h * q) ~/ 2, q),
          st,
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
        _fc.rect(wm / 2 - 0.0007, y, 0.0014, 0.0045, mix(cover, _cream, 0.8));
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
      for (var s = math.max(1, across ~/ (7 * q)) * q; s >= q; s -= q) {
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
          : 0.06;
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
      maxWidth: bw ~/ q,
    );
    if (lay.height * q <= bh && lay.textWidth * q <= bw) {
      _put(_cov(_Words(_render(small, lay), q), bx, by), 'ink');
    }
    final (cx, cy, cw2, ch2) = _box(const CoverBox(0.52, 0.8, 0.36, 0.13));
    for (var y = cy; y < cy + ch2; y++) {
      for (var x = cx; x < cx + cw2; x++) {
        final inner =
            x > cx + q &&
            x < cx + cw2 - 1 - q &&
            y > cy + q &&
            y < cy + ch2 - 1 - q;
        _fc.set(x, y, inner && _hash(x ~/ q, 5, seed) < 0.55 ? _dark : _cream);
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
        math.exp(-ym / 0.008) +
            math.exp(-(hm - ym) / 0.009) +
            0.4 * math.exp(-math.min(xm, wm - xm) / 0.0018),
      );
    }
    final spineLeft = (side == CoverSide.front) != spec.rtl;
    final dSpine = spineLeft ? xm : wm - xm, dFore = wm - dSpine;
    double dist(double a, double b) => math.sqrt(a * a + b * b);
    final z =
        0.95 * math.exp(-dist(dFore, ym) / 0.012) +
        1.0 * math.exp(-dist(dFore, hm - ym) / 0.013) +
        0.55 * math.exp(-(hm - ym) / 0.003) +
        0.45 *
            math.exp(-dSpine / 0.003) *
            (0.4 + math.exp(-ym / 0.02) + math.exp(-(hm - ym) / 0.02)) +
        0.45 * math.exp(-dFore / 0.0025) +
        0.3 * math.exp(-ym / 0.0025);
    return math.min(1.0, z);
  }

  /// A rubbed field of [c]: the cloth worn to its pale threads, the
  /// leather scuffed to suede, paper and card gone chalky.
  int _rubbed(int c) => switch (material) {
    'cloth' => mix(c, 0xFFD8CFBC, 0.42),
    'leather' => mix(c, 0xFFB89670, 0.5),
    'paper' => mix(c, 0xFFEFE6D0, 0.5),
    'board' => mix(c, 0xFFF0E8D8, 0.35),
    _ => mix(c, 0xFFFFFFFF, 0.5),
  };

  /// What is under the cover where it is worn through: grey board under
  /// a hard cover, white card under a soft one's print.
  int get _bare => hard ? 0xFFB3A383 : 0xFFEDE7D9;

  void _wearOn(CoverSide side) {
    if (wear <= 0) return;
    final face = side != CoverSide.spine;
    for (var y = 0; y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        final z = _zone(side, x, y);
        final i = y * _w + x;
        // Soft patches, a little broken up at their edges.
        final m =
            0.65 * _noise(x, y, seed + 9, cell: 3 * q) +
            0.35 * _hash(x ~/ q, y ~/ q, seed + 4);
        if (_m.gilt[i] != 0) {
          final m2 = _noise(x, y, seed + 21, cell: 4 * q);
          if (wear * (0.38 + 0.62 * z) * 1.3 > 0.4 + 0.6 * m2) {
            _p.set(x, y, _m.gilt[i]);
          }
        }
        final v = z * wear * 2 - (0.34 + 0.66 * m);
        if (v <= 0) continue;
        final b = _baseAt(x, y);
        if (_m.paper[i] != 0) {
          _p.set(x, y, v > 0.5 ? _tone(b, 2) : paperShade);
        } else {
          _p.set(x, y, v > 0.42 ? _bare : _rubbed(b));
        }
      }
    }
    if (!face) {
      // A soft spine's reading creases: pale lines down its length.
      if (!hard && wear > 0.45 && _w >= 5 * q) {
        final r = math.Random(seed + 31);
        for (var n = 0; n < (wear * 3).floor(); n++) {
          final x = q + r.nextInt(math.max(1, _w - 2 * q));
          for (var y = 0; y < _h; y++) {
            if (_hash(x, y ~/ (2 * q), seed + n) < 0.25) continue;
            if (_m.paper[y * _w + x] != 0) continue;
            _p.set(x, y, _rubbed(_baseAt(x, y)));
          }
        }
      }
      return;
    }
    final spineLeft = (side == CoverSide.front) != spec.rtl;
    if (!hard && wear > 0.3) {
      // A soft cover's crease where it folds open by the spine.
      for (var n = 0; n < (wear > 0.7 ? 2 : 1); n++) {
        final dx = (3 + 3 * n) * q;
        final x = spineLeft ? dx : _w - 1 - dx;
        for (var y = 0; y < _h; y++) {
          if (_hash(n, y ~/ (2 * q), seed + 13) > wear) continue;
          _p.set(x, y, _rubbed(_baseAt(x, y)));
        }
      }
    }
    if (wear > 0.4) {
      // Scratches: a few short pale strokes across the open cover.
      final r = math.Random(seed + 17 + side.index);
      for (var n = 0; n < (wear * 4).floor(); n++) {
        var x = _w * (0.2 + 0.6 * r.nextDouble());
        var y = _h * (0.2 + 0.65 * r.nextDouble());
        final a = (r.nextBool() ? 0.5 : 2.4) + 0.7 * r.nextDouble();
        final len = (4 + r.nextInt(7)) * q;
        for (var s = 0; s < len; s++) {
          final xi = x.round(), yi = y.round();
          if (xi >= 0 && yi >= 0 && xi < _w && yi < _h) {
            final i = yi * _w + xi;
            if (_m.gilt[i] != 0) {
              _p.set(xi, yi, _m.gilt[i]);
            } else if (_m.paper[i] != 0) {
              _p.set(xi, yi, paperShade);
            } else {
              _p.set(xi, yi, _rubbed(_baseAt(xi, yi)));
            }
          }
          x += math.cos(a);
          y += math.sin(a);
        }
      }
    }
  }

  // ---------------------------------------------------------- palette

  /// The cover's few colours (at most [coverPaletteSize]): its
  /// material's tones, the lettering, the accent's tones, the metal and
  /// paper where used, the worn colours; then whatever else is painted
  /// most.
  List<int> _palette() {
    final out = <int>[];
    void add(int c, [int near = 14]) {
      if (out.length >= coverPaletteSize) return;
      for (final o in out) {
        if (_rgbDist(o, c) < near) return;
      }
      out.add(c);
    }

    final count = <int, int>{};
    for (var y = 0; y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        final c = _p.get(x, y);
        count[c] = (count[c] ?? 0) + 1;
      }
    }
    bool has(int c) => count.containsKey(c);
    void want(int c) {
      if (has(c)) add(c);
    }

    for (final lv in [3, 1, 4, 0]) {
      want(_tone(cover, lv));
    }
    want(ink);
    want(_blindHi(cover));
    want(_blindLo(cover));
    want(accent);
    want(metal);
    want(metalLight);
    want(metalDark);
    want(paper);
    want(paperShade);
    want(_rubbed(cover));
    want(_bare);
    want(_tone(cover, 2));
    for (final lv in [1, 4, 0, 2]) {
      want(_tone(accent, lv));
    }
    want(_dark);
    want(_cream);
    final rest = count.keys.toList()
      ..sort((a, b) {
        final byCount = count[b]!.compareTo(count[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    for (final c in rest) {
      add(c, 24);
    }
    if (out.isEmpty) out.add(cover);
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
