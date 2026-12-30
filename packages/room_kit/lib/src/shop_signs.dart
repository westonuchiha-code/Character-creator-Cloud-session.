/// Ready pictures for the shops' sign boards (AreaBuilding.signPicture):
/// what the shop sells in bold flat shapes, no words, drawn in code with
/// the road signs' painter. All of them are on one sheet,
/// [shopSignsTexture], so a town of shops shares one picture.
///
/// A sign is five cells side by side on a ground of level bands, so a
/// board of any length is filled with whole shapes ([shopSignRun]): a
/// short one shows fewer cells, a long one goes round again, and what is
/// left over at its ends is plain ground. A sign is a row (each cell a
/// whole thing) or has one picture in the middle, one or three cells
/// long, with small shapes either side.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'road_sign_paint.dart';
import 'skater_art.dart' show RoomTexture;

const shopSignsTexture = 'shop_signs';

/// One cell's texels, how many a sign has, the plain ground either side
/// of them, and the rows' spacing on the sheet.
const signCellW = 66, signCellH = 48, signCells = 5;
const _margin = 5, _rowH = 56, _columns = 3;
const _signW = signCellW * signCells + _margin * 2;
const shopSheetW = 1024;
final int shopSheetH = (shopSigns.length / _columns).ceil() * _rowH;

/// How a sign lies on its board: any number of its cells in a row, or a
/// middle picture [middle] cells long that is always whole and centred.
class ShopSign {
  const ShopSign(
    this.id,
    this.label,
    this.ground,
    this.draw, {
    this.middle = 0,
    this.band,
    this.ink = 0xFF1C1830,
  });
  final String id, label;

  /// Its ground's colour, and that of the bands along its top and foot
  /// (null: none).
  final int ground;
  final int? band;
  final int ink;

  /// 0: a row; 1 or 3: how many cells its middle picture is long.
  final int middle;

  /// Paints cell [i] (0..4) with the painter at the cell's middle: 1 is
  /// half the board's height, the cell 2.75 wide.
  final void Function(RsPaint p, int i) draw;
}

/// The sign [id], or null.
ShopSign? shopSign(String? id) => id == null ? null : _byId[id];
final Map<String, ShopSign> _byId = {for (final s in shopSigns) s.id: s};

/// A stretch of a board, [x0] to [x1] (0 to 1 along it), and the part of
/// the sheet it shows ([u0], [v0] its top left, [u1], [v1] its foot).
typedef SignStretch = ({
  double x0,
  double x1,
  double u0,
  double v0,
  double u1,
  double v1,
});

/// How [s] fills a board [width] by [height] metres: its stretches from
/// left to right.
List<SignStretch> shopSignRun(ShopSign s, double width, double height) {
  final n = shopSigns.indexOf(s);
  final sx = (n % _columns) * 341.0 + _margin;
  final sy = (n ~/ _columns) * _rowH + (_rowH - signCellH) / 2;
  final v0 = (sy + 0.5) / shopSheetH, v1 = (sy + signCellH - 0.5) / shopSheetH;
  final cell = height * signCellW / signCellH;
  var k = (width / cell + 0.04).floor();
  // (Where the first cell is on the sheet. A middle picture is never cut:
  // the board has one or more of them, the same few small shapes past the
  // outermost on each side.)
  var first = signCells ~/ 2 - (k - 1) ~/ 2;
  if (s.middle > 0) {
    first = signCells ~/ 2 - s.middle ~/ 2;
    var best = s.middle;
    for (var past = 0; past <= signCells - s.middle; past++) {
      final one = s.middle + past * 2;
      if (one > k) break;
      final all = one + (k - one) ~/ signCells * signCells;
      if (all < best) continue;
      best = all;
      first = signCells ~/ 2 - s.middle ~/ 2 - past;
    }
    k = best;
  } else if (k < 1) {
    k = 1;
    first = signCells ~/ 2;
  }
  // (A board too short for its picture: the picture narrower.)
  final w = math.min(cell, width / k);
  final from = (width - w * k) / 2;
  final out = <SignStretch>[];
  void add(double a, double b, double t0, double t1) {
    if (b - a < 1e-6) return;
    out.add((
      x0: a / width,
      x1: b / width,
      u0: t0 / shopSheetW,
      v0: v0,
      u1: t1 / shopSheetW,
      v1: v1,
    ));
  }

  // (Plain ground: a texel of the margin beside the cells.)
  add(0, from, sx - 3, sx - 2);
  // (Cells next to each other on the sheet are one stretch.)
  for (var i = 0; i < k;) {
    final c = (first + i) % signCells;
    final run = math.min(k - i, signCells - c);
    add(
      from + i * w,
      from + (i + run) * w,
      sx + c * signCellW,
      sx + (c + run) * signCellW,
    );
    i += run;
  }
  add(width - from, width, sx - 3, sx - 2);
  return out;
}

/// The sheet, spread into roomTextures.
final Map<String, RoomTexture> shopSignTextures = {
  shopSignsTexture: RoomTexture.made(
    shopSignsTexture,
    shopSheetW,
    shopSheetH,
    _sheet,
  ),
};

/// [s] as its picture, five cells long ([_signW] by [signCellH]).
Uint32List _picture(ShopSign s) {
  final p = RsPaint(_signW, signCellH);
  for (var i = 0; i < signCells; i++) {
    p.at((i - 2) * signCellW / (signCellH / 2), 0, 1, () => s.draw(p, i));
  }
  p.outline(0.085, s.ink);
  p.behind((y) => s.band != null && y.abs() > 0.86 ? s.band! : s.ground);
  return p.pixels();
}

Uint32List _sheet() {
  final px = Uint32List(shopSheetW * shopSheetH);
  for (final (n, s) in shopSigns.indexed) {
    final pic = _picture(s);
    final ox = (n % _columns) * 341, oy = (n ~/ _columns) * _rowH;
    for (var y = 0; y < _rowH; y++) {
      // (Its edge rows run on into the space between, so no other sign
      // shows at its edges from far off.)
      final v = (y - (_rowH - signCellH) ~/ 2).clamp(0, signCellH - 1);
      for (var x = 0; x < 341; x++) {
        px[(oy + y) * shopSheetW + ox + x] =
            pic[v * _signW + math.min(x, _signW - 1)];
      }
    }
  }
  // (The last column, and any place with no sign: the texel before it.)
  for (var i = 1; i < px.length; i++) {
    if (px[i] == 0) px[i] = px[i - 1];
  }
  return px;
}

// ------------------------------------------------------------ colours

const _white = 0xFFFBF6E9, _cream = 0xFFF6E3B4, _ink = 0xFF1C1830;
const _red = 0xFFE23B3B, _orange = 0xFFF58A2A, _yellow = 0xFFFFCB2E;
const _lime = 0xFFA6D93A, _green = 0xFF2FA85C, _teal = 0xFF1FB5A8;
const _sky = 0xFF58C4F0, _blue = 0xFF2B62D9, _navy = 0xFF22307A;
const _violet = 0xFF7A48D0, _pink = 0xFFFF6FAE, _brown = 0xFF8A4B2A;
const _tan = 0xFFD9964E, _grey = 0xFFB9C3CC, _steel = 0xFF76828E;
const _plum = 0xFF5A2463;

T _of<T>(List<T> l, int i) => l[i % l.length];

// ------------------------------------------------------- small shapes

void _star(RsPaint p, double x, double y, double r, int c) => p.poly([
  for (var i = 0; i < 10; i++)
    (
      x + (i.isEven ? r : r * 0.45) * math.sin(i * math.pi / 5),
      y + (i.isEven ? r : r * 0.45) * math.cos(i * math.pi / 5),
    ),
], c);

void _spark(RsPaint p, double x, double y, double r, int c) => p.poly([
  for (var i = 0; i < 8; i++)
    (
      x + (i.isEven ? r : r * 0.3) * math.sin(i * math.pi / 4),
      y + (i.isEven ? r : r * 0.3) * math.cos(i * math.pi / 4),
    ),
], c);

void _drop(RsPaint p, double x, double y, double r, int c) => p.poly(
  RsPaint.curve([
    (x, y + r * 1.5),
    (x + r * 0.8, y + r * 0.1),
    (x + r * 0.7, y - r * 0.7),
    (x, y - r),
    (x - r * 0.7, y - r * 0.7),
    (x - r * 0.8, y + r * 0.1),
    (x, y + r * 1.5),
  ]),
  c,
);

void _note(RsPaint p, double x, double y, double s, int c) {
  p.disc(x - 0.3 * s, y - 0.5 * s, 0.24 * s, c, ry: 0.19 * s);
  p.disc(x + 0.36 * s, y - 0.36 * s, 0.24 * s, c, ry: 0.19 * s);
  p.line(
    [
      (x - 0.12 * s, y - 0.5 * s),
      (x - 0.12 * s, y + 0.5 * s),
      (x + 0.54 * s, y + 0.64 * s),
      (x + 0.54 * s, y - 0.36 * s),
    ],
    0.14 * s,
    c,
  );
}

void _paw(RsPaint p, double x, double y, double s, int c) {
  p.disc(x, y - 0.2 * s, 0.36 * s, c, ry: 0.3 * s);
  for (final (a, b) in const [
    (-0.46, 0.1),
    (-0.18, 0.4),
    (0.18, 0.4),
    (0.46, 0.1),
  ]) {
    p.disc(x + a * s, y + b * s, 0.15 * s, c, ry: 0.19 * s);
  }
}

void _nut(RsPaint p, double x, double y, double r, int c, int hole) {
  p.poly([
    for (var i = 0; i < 6; i++)
      (x + r * math.cos(i * math.pi / 3), y + r * math.sin(i * math.pi / 3)),
  ], c);
  p.disc(x, y, r * 0.5, hole);
}

void _bubble(RsPaint p, double x, double y, double r, int c) {
  p.disc(x, y, r, c);
  p.disc(x - r * 0.35, y + r * 0.35, r * 0.25, _white);
}

void _leaf(RsPaint p, double x, double y, double s, double turn, int c) =>
    p.at(x, y, s, () {
      p.poly(
        RsPaint.curve(const [
          (0, 0),
          (0.3, 0.24),
          (0.7, 0.2),
          (1, 0),
          (0.7, -0.2),
          (0.3, -0.24),
          (0, 0),
        ]),
        c,
      );
    }, turn: turn);

// ------------------------------------------------------------ signs

/// Every ready sign, in the order the Buildings page shows them (a new
/// one goes at the end: a sign's place on the sheet is its place here).
const List<ShopSign> shopSigns = [
  ShopSign('fish', 'Fish', _teal, _fish, band: _navy),
  ShopSign('noodles', 'Noodle bowl', _red, _noodles, middle: 1, band: _yellow),
  ShopSign('burger', 'Burger', _yellow, _burger, middle: 1, band: _red),
  ShopSign('pizza', 'Pizza slices', _green, _pizza, band: _red),
  ShopSign('bread', 'Bread', _brown, _bread, band: _cream),
  ShopSign('doughnuts', 'Doughnuts', _sky, _doughnuts, band: _pink),
  ShopSign('ices', 'Ice creams', _pink, _ices, band: _white),
  ShopSign('coffee', 'Coffee cup', _plum, _coffee, middle: 1, band: _orange),
  ShopSign('fruit', 'Fruit', _violet, _fruit, band: _lime),
  ShopSign('chilli', 'Chilli', _navy, _chilli, middle: 3, band: _orange),
  ShopSign('flowers', 'Flowers', _navy, _flowers, band: _pink),
  ShopSign('cactus', 'Plants', _orange, _cactus, band: _brown),
  ShopSign('tyres', 'Tyres', _yellow, _tyres, band: _ink),
  ShopSign('spanner', 'Spanner', _orange, _spanner, middle: 3, band: _navy),
  ShopSign('hammer', 'Hammers', _teal, _hammers, band: _yellow),
  ShopSign('key', 'Key', _red, _key, middle: 3, band: _navy),
  ShopSign('bicycle', 'Bicycle', _lime, _bicycle, middle: 1, band: _green),
  ShopSign('skateboard', 'Skateboard', _violet, _board, middle: 3, band: _lime),
  ShopSign('guitar', 'Guitar', _navy, _guitar, middle: 3, band: _red),
  ShopSign('records', 'Records', _orange, _records, band: _plum),
  ShopSign('tapes', 'Cassettes', _teal, _tapes, band: _pink),
  ShopSign('gamepad', 'Game pad', _navy, _gamepad, middle: 1, band: _teal),
  ShopSign('televisions', 'Televisions', _plum, _tvs, band: _sky),
  ShopSign('cameras', 'Cameras', _yellow, _cameras, band: _blue),
  ShopSign('dice', 'Dice', _green, _dice, band: _yellow),
  ShopSign('bowling', 'Bowling', _blue, _bowling, band: _red),
  ShopSign('scissors', 'Scissors', _teal, _scissors, middle: 3, band: _red),
  ShopSign('boots', 'Boots', _sky, _boots, band: _brown),
  ShopSign('shirts', 'T-shirts', _navy, _shirts, band: _yellow),
  ShopSign('glasses', 'Glasses', _lime, _glasses, middle: 3, band: _violet),
  ShopSign('washing', 'Washing', _blue, _washing, band: _white),
  ShopSign('tooth', 'Tooth', _teal, _tooth, middle: 1, band: _white),
  ShopSign('paws', 'Cat and paws', _orange, _cat, middle: 1, band: _plum),
  ShopSign('books', 'Books', _green, _books, band: _brown),
  ShopSign('paint', 'Spray cans', _ink, _sprays, band: _pink),
  ShopSign('bed', 'Bed and moon', _navy, _bed, middle: 3, band: _violet),
];

void _fish(RsPaint p, int i) {
  final c = _of(const [_orange, _white, _yellow, _pink, _white], i);
  p.poly(const [(0.55, 0.0), (1.15, 0.5), (1.0, 0.0), (1.15, -0.5)], c);
  p.poly(const [(-0.1, 0.4), (0.25, 0.72), (0.4, 0.3)], c);
  p.disc(-0.15, 0, 0.88, c, ry: 0.5);
  p.line(
    RsPaint.curve(const [(-0.45, 0.42), (-0.3, 0.0), (-0.45, -0.42)]),
    0.09,
    _navy,
  );
  for (final (x, y) in const [(0.05, 0.16), (0.05, -0.18), (0.36, 0.0)]) {
    p.line(
      RsPaint.curve([
        (x - 0.08, y + 0.13),
        (x + 0.04, y),
        (x - 0.08, y - 0.13),
      ]),
      0.07,
      _navy,
    );
  }
  p.disc(-0.7, 0.12, 0.1, _ink);
}

void _noodles(RsPaint p, int i) {
  if (i != 2) {
    // (A slice of naruto and a spring onion ring, by turns.)
    if (i.isEven) {
      p.disc(0, 0, 0.55, _white);
      p.line(
        RsPaint.curve([
          for (var k = 0; k <= 12; k++)
            (0.034 * k * math.cos(k * 0.9), 0.034 * k * math.sin(k * 0.9)),
        ], steps: 3),
        0.12,
        _pink,
      );
    } else {
      p.disc(-0.5, 0.25, 0.32, _lime);
      p.disc(-0.5, 0.25, 0.14, _white);
      p.disc(0.4, -0.25, 0.4, _yellow);
      p.disc(0.4, -0.25, 0.2, _orange);
    }
    return;
  }
  p.line(const [(0.25, 0.25), (1.3, 0.56)], 0.1, _tan);
  p.line(const [(0.1, 0.3), (1.2, 0.74)], 0.1, _tan);
  for (var k = 0; k < 5; k++) {
    p.disc(-0.72 + k * 0.36, 0.2, 0.24, _yellow);
  }
  p.disc(-0.45, 0.3, 0.22, _white);
  p.disc(-0.45, 0.3, 0.1, _orange);
  p.poly(
    RsPaint.curve(const [
      (-1.1, 0.14),
      (-0.9, -0.42),
      (-0.45, -0.72),
      (0.45, -0.72),
      (0.9, -0.42),
      (1.1, 0.14),
    ]),
    _blue,
  );
  p.rect(0, 0.08, 2.3, 0.16, _white);
  p.line(const [(-0.72, -0.28), (0.72, -0.28)], 0.1, _sky);
}

void _burger(RsPaint p, int i) {
  if (i != 2) {
    // (Chips in a box.)
    for (var k = 0; k < 4; k++) {
      p.rect(-0.36 + k * 0.24, 0.24 + (k.isEven ? 0.12 : 0), 0.18, 0.8, _cream);
    }
    p.poly(const [
      (-0.56, 0.12),
      (0.56, 0.12),
      (0.42, -0.74),
      (-0.42, -0.74),
    ], i.isEven ? _teal : _red);
    p.disc(0, -0.3, 0.2, _white);
    return;
  }
  p.poly(
    RsPaint.curve(const [
      (-1.0, 0.2),
      (-0.85, 0.58),
      (-0.4, 0.78),
      (0.4, 0.78),
      (0.85, 0.58),
      (1.0, 0.2),
    ]),
    _tan,
  );
  for (final (x, y) in const [
    (-0.5, 0.5),
    (0.0, 0.6),
    (0.5, 0.5),
    (0.22, 0.38),
  ]) {
    p.disc(x, y, 0.07, _cream);
  }
  p.rect(0, 0.12, 2.2, 0.2, _green, r: 0.1);
  p.rect(0, -0.06, 2.0, 0.16, _red);
  p.poly(const [
    (-0.95, -0.12),
    (0.95, -0.12),
    (0.5, -0.36),
    (0.1, -0.12),
    (-0.4, -0.4),
  ], _yellow);
  p.rect(0, -0.3, 2.1, 0.24, _brown, r: 0.1);
  p.poly(const [
    (-0.95, -0.12),
    (0.95, -0.12),
    (0.62, -0.32),
    (0.3, -0.12),
    (-0.3, -0.36),
  ], _yellow);
  p.rect(0, -0.58, 2.0, 0.3, _tan, r: 0.14);
}

void _pizza(RsPaint p, int i) {
  final up = i.isEven;
  p.at(0, 0, up ? 1 : -1, () {
    p.poly(const [(-0.92, 0.46), (0.92, 0.46), (0.0, -0.76)], _yellow);
    p.rect(0, 0.56, 2.0, 0.3, _tan, r: 0.15);
    for (final (x, y) in const [(-0.38, 0.22), (0.36, 0.14), (-0.02, -0.24)]) {
      p.disc(x, y, 0.17, _red);
    }
    p.disc(0.02, 0.26, 0.09, _green);
    p.disc(0.2, -0.1, 0.07, _green);
  });
}

void _bread(RsPaint p, int i) {
  switch (i % 3) {
    case 0: // (A tin loaf.)
      p.rect(0, -0.2, 1.5, 0.9, _tan, r: 0.1);
      for (final x in const [-0.5, 0.0, 0.5]) {
        p.disc(x, 0.26, 0.36, _tan, ry: 0.4);
      }
      for (final x in const [-0.25, 0.25]) {
        p.line([(x, 0.4), (x, -0.1)], 0.08, _brown);
      }
    case 1: // (A croissant.)
      for (var k = 0; k < 7; k++) {
        final a = math.pi * (0.06 + 0.88 * k / 6);
        final r = 0.22 + 0.17 * math.sin(math.pi * k / 6);
        p.disc(
          0.8 * math.cos(a),
          -0.42 + 0.72 * math.sin(a),
          r,
          k.isEven ? _orange : _yellow,
        );
      }
    default: // (Baguettes crossed.)
      for (final f in const [1.0, -1.0]) {
        p.line(
          [(-0.85, -0.5 * f), (0.85, 0.5 * f)],
          0.34,
          f > 0 ? _tan : _yellow,
          round: true,
        );
        for (final t in const [-0.6, -0.3, 0.3, 0.6]) {
          p.line(
            [(t - 0.07, t * 0.59 * f + 0.1), (t + 0.07, t * 0.59 * f - 0.1)],
            0.07,
            _brown,
          );
        }
      }
  }
}

void _doughnuts(RsPaint p, int i) {
  p.disc(0, 0, 0.76, _tan);
  p.disc(
    0,
    0.03,
    0.66,
    _of(const [_pink, _brown, _white, _yellow, _violet], i),
  );
  for (var k = 0; k < 9; k++) {
    final a = k * 2 * math.pi / 9 + i;
    final x = 0.47 * math.cos(a), y = 0.47 * math.sin(a) + 0.03;
    p.line(
      [
        (x - 0.07 * math.cos(a * 2), y - 0.07 * math.sin(a * 2)),
        (x + 0.07 * math.cos(a * 2), y + 0.07 * math.sin(a * 2)),
      ],
      0.08,
      _of(
        i == 2 ? const [_red, _blue, _green] : const [_white, _yellow, _teal],
        k,
      ),
    );
  }
  p.disc(0, 0, 0.24, _ink);
  p.disc(0, 0, 0.17, _sky);
}

void _ices(RsPaint p, int i) {
  if (i.isOdd) {
    // (An ice lolly.)
    p.rect(0, -0.6, 0.18, 0.5, _tan);
    p.rect(0, 0.18, 0.86, 1.2, i == 1 ? _teal : _orange, r: 0.36);
    p.rect(-0.18, 0.2, 0.12, 0.8, _white, r: 0.05);
    return;
  }
  p.poly(const [(-0.42, 0.02), (0.42, 0.02), (0.0, -0.84)], _tan);
  p.line(const [(-0.22, -0.02), (0.14, -0.56)], 0.06, _brown);
  p.line(const [(0.22, -0.02), (-0.14, -0.56)], 0.06, _brown);
  final c = _of(const [_yellow, _lime, _white, _teal, _violet], i);
  p.disc(-0.3, 0.14, 0.34, c);
  p.disc(0.3, 0.14, 0.34, c);
  p.disc(0, 0.42, 0.38, i == 2 ? _brown : _white);
  p.disc(0.12, 0.76, 0.1, _red);
}

void _coffee(RsPaint p, int i) {
  if (i != 2) {
    p.at(0, 0, 1, () {
      p.disc(0, 0, 0.34, _tan, ry: 0.54);
      p.line(
        RsPaint.curve(const [
          (0.06, 0.52),
          (-0.1, 0.16),
          (0.1, -0.16),
          (-0.06, -0.52),
        ]),
        0.1,
        _plum,
      );
    }, turn: i.isEven ? 0.6 : -0.6);
    return;
  }
  for (final x in const [-0.4, 0.0, 0.4]) {
    p.line(
      RsPaint.curve([
        (x - 0.18, 0.34),
        (x - 0.02, 0.5),
        (x - 0.24, 0.66),
        (x - 0.1, 0.84),
      ]),
      0.1,
      _cream,
    );
  }
  p.ring(0.72, -0.12, 0.36, 0.15, _white);
  p.poly(
    RsPaint.curve(const [
      (-0.8, 0.22),
      (-0.72, -0.3),
      (-0.4, -0.6),
      (0.2, -0.6),
      (0.52, -0.3),
      (0.6, 0.22),
    ]),
    _white,
  );
  p.rect(-0.1, 0.18, 1.42, 0.14, _brown);
  p.rect(-0.1, -0.7, 1.9, 0.16, _orange, r: 0.08);
  p.disc(-0.1, -0.2, 0.18, _red);
}

void _fruit(RsPaint p, int i) {
  switch (i) {
    case 0: // (An apple.)
      p.disc(-0.24, -0.1, 0.5, _red, ry: 0.56);
      p.disc(0.24, -0.1, 0.5, _red, ry: 0.56);
      p.line(const [(0.0, 0.36), (0.08, 0.74)], 0.1, _brown);
      _leaf(p, 0.08, 0.6, 0.55, 0.3, _lime);
      p.disc(-0.38, 0.1, 0.12, _white);
    case 1: // (Bananas.)
      for (final (dy, c) in const [(0.0, _orange), (0.16, _yellow)]) {
        p.poly(
          RsPaint.curve([
            (-0.95, 0.36 + dy),
            (-0.5, -0.28 + dy),
            (0.2, -0.5 + dy),
            (0.95, -0.14 + dy),
            (0.9, 0.06 + dy),
            (0.25, -0.04 + dy),
            (-0.35, 0.12 + dy),
            (-0.75, 0.52 + dy),
            (-0.95, 0.36 + dy),
          ]),
          c,
        );
      }
    case 2: // (A melon slice.)
      p.poly([
        for (var k = 0; k <= 16; k++)
          (
            0.98 * math.cos(-math.pi * k / 16),
            0.42 + 1.05 * math.sin(-math.pi * k / 16),
          ),
      ], _green);
      p.poly([
        for (var k = 0; k <= 16; k++)
          (
            0.84 * math.cos(-math.pi * k / 16),
            0.42 + 0.9 * math.sin(-math.pi * k / 16),
          ),
      ], _white);
      p.poly([
        for (var k = 0; k <= 16; k++)
          (
            0.76 * math.cos(-math.pi * k / 16),
            0.42 + 0.82 * math.sin(-math.pi * k / 16),
          ),
      ], _red);
      for (final (x, y) in const [
        (-0.4, 0.16),
        (0.0, 0.16),
        (0.4, 0.16),
        (-0.2, -0.12),
        (0.2, -0.12),
      ]) {
        p.disc(x, y, 0.06, _ink, ry: 0.09);
      }
    case 3: // (An orange, cut.)
      p.disc(0, 0, 0.7, _orange);
      p.disc(0, 0, 0.58, _cream);
      for (var k = 0; k < 8; k++) {
        final a = k * math.pi / 4;
        p.poly([
          (0.08 * math.cos(a), 0.08 * math.sin(a)),
          (0.52 * math.cos(a - 0.3), 0.52 * math.sin(a - 0.3)),
          (0.52 * math.cos(a + 0.3), 0.52 * math.sin(a + 0.3)),
        ], _orange);
      }
    default: // (Cherries.)
      p.line(
        RsPaint.curve(const [(-0.4, -0.2), (-0.2, 0.3), (0.2, 0.72)]),
        0.09,
        _lime,
      );
      p.line(
        RsPaint.curve(const [(0.42, -0.3), (0.4, 0.2), (0.2, 0.72)]),
        0.09,
        _lime,
      );
      p.disc(-0.42, -0.3, 0.38, _red);
      p.disc(0.44, -0.38, 0.38, _pink);
      _leaf(p, 0.2, 0.68, 0.7, -0.1, _lime);
  }
}

void _chilli(RsPaint p, int i) {
  if (i != 2) {
    if (i.isEven) {
      // (A flame.)
      _drop(p, 0, -0.16, 0.6, _orange);
      _drop(p, 0.02, -0.34, 0.34, _yellow);
    }
    return;
  }
  p.poly(
    RsPaint.curve(const [
      (2.5, 0.2),
      (2.3, 0.56),
      (1.6, 0.56),
      (0.4, 0.3),
      (-1.0, 0.1),
      (-2.2, 0.3),
      (-3.1, 0.72),
      (-2.6, -0.1),
      (-1.4, -0.62),
      (0.3, -0.62),
      (1.8, -0.4),
      (2.5, 0.2),
    ]),
    _red,
  );
  p.line(
    RsPaint.curve(const [(1.7, 0.3), (0.3, 0.06), (-1.1, -0.12)]),
    0.13,
    _pink,
  );
  p.poly(const [
    (2.1, 0.66),
    (2.75, 0.5),
    (2.75, -0.1),
    (2.2, -0.32),
    (2.36, 0.16),
  ], _green);
  p.line(
    RsPaint.curve(const [(2.6, 0.22), (3.0, 0.3), (3.3, 0.64)]),
    0.2,
    _green,
  );
}

void _flowers(RsPaint p, int i) {
  final (a, b) = _of(const [
    (_pink, _yellow),
    (_white, _orange),
    (_red, _yellow),
    (_sky, _white),
    (_orange, _plum),
  ], i);
  _leaf(p, 0.5, -0.5, 0.7, 0.35, _green);
  _leaf(p, -0.5, -0.5, 0.7, math.pi - 0.35, _green);
  final n = i.isEven ? 6 : 8;
  for (var k = 0; k < n; k++) {
    final t = k * 2 * math.pi / n;
    p.disc(
      0.44 * math.cos(t),
      0.44 * math.sin(t) + 0.02,
      i.isEven ? 0.3 : 0.23,
      a,
    );
  }
  p.disc(0, 0.02, 0.27, b);
}

void _cactus(RsPaint p, int i) {
  p.poly(const [
    (-0.46, -0.34),
    (0.46, -0.34),
    (0.34, -0.84),
    (-0.34, -0.84),
  ], _of(const [_red, _blue, _violet, _teal, _pink], i));
  if (i.isEven) {
    p.line(const [(0.0, -0.3), (0.0, 0.44)], 0.46, _green, round: true);
    p.line(
      const [(-0.02, 0.0), (-0.52, 0.0), (-0.52, 0.3)],
      0.24,
      _green,
      round: true,
    );
    p.line(
      const [(0.02, -0.1), (0.54, -0.1), (0.54, 0.42)],
      0.24,
      _green,
      round: true,
    );
    p.line(const [(0.0, -0.3), (0.0, 0.44)], 0.07, _lime);
    p.disc(0, 0.7, 0.15, _pink);
  } else {
    for (final t in const [0.35, 0.9, 1.57, 2.24, 2.79]) {
      _leaf(p, 0, -0.34, 1.12, t, t == 1.57 ? _lime : _green);
    }
  }
}

void _tyres(RsPaint p, int i) {
  for (var k = 0; k < 16; k++) {
    final a = k * math.pi / 8;
    p.disc(0.74 * math.cos(a), 0.74 * math.sin(a), 0.09, _ink);
  }
  p.disc(0, 0, 0.76, _ink);
  p.ring(0, 0, 0.62, 0.05, _steel);
  p.disc(0, 0, 0.46, i.isEven ? _white : _red);
  for (var k = 0; k < 5; k++) {
    final a = k * 2 * math.pi / 5 + 0.3;
    p.disc(0.28 * math.cos(a), 0.28 * math.sin(a), 0.1, _ink);
  }
  p.disc(0, 0, 0.1, i.isEven ? _red : _white);
}

void _spanner(RsPaint p, int i) {
  if (i != 2) {
    if (i.isEven) _nut(p, 0, 0, 0.56, _white, _orange);
    return;
  }
  p.rect(0, 0, 4.2, 0.4, _grey);
  p.rect(0, 0, 3.0, 0.12, _steel);
  p.disc(-2.3, 0, 0.68, _grey);
  p.poly(const [
    (-2.25, 0.27),
    (-3.2, 0.36),
    (-3.2, -0.36),
    (-2.25, -0.27),
    (-2.1, 0.0),
  ], 0);
  p.disc(2.35, 0, 0.62, _grey);
  _nut(p, 2.35, 0, 0.36, _orange, _orange);
}

void _hammers(RsPaint p, int i) {
  p.at(0, 0, 1, () {
    p.line(const [(0.0, -0.72), (0.0, 0.4)], 0.22, i.isEven ? _orange : _white);
    p.rect(
      0,
      0.42,
      0.9,
      0.36,
      _of(const [_red, _navy, _violet, _navy, _red], i),
    );
    p.rect(-0.56, 0.42, 0.24, 0.46, _grey);
    p.poly(const [(0.42, 0.6), (0.42, 0.26), (0.86, 0.14), (0.7, 0.44)], _grey);
  }, turn: i.isEven ? 0.4 : -0.4);
}

void _key(RsPaint p, int i) {
  if (i != 2) {
    if (i.isEven) _star(p, 0, 0, 0.5, _yellow);
    return;
  }
  p.rect(0.6, 0, 4.4, 0.26, _yellow);
  for (final x in const [1.6, 2.1, 2.6]) {
    p.rect(x, -0.3, 0.26, x == 2.1 ? 0.4 : 0.6, _yellow);
  }
  for (final (x, y) in const [(-2.6, 0.0), (-2.05, 0.36), (-2.05, -0.36)]) {
    p.disc(x, y, 0.42, _yellow);
  }
  p.disc(-2.2, 0, 0.3, _yellow);
  for (final (x, y) in const [(-2.62, 0.0), (-2.03, 0.38), (-2.03, -0.38)]) {
    p.disc(x, y, 0.17, _red);
  }
  p.rect(-1.3, 0, 0.16, 0.5, _orange);
}

void _bicycle(RsPaint p, int i) {
  if (i != 2) {
    // (A chain ring.)
    if (i.isEven) {
      for (var k = 0; k < 10; k++) {
        final a = k * math.pi / 5;
        p.disc(0.5 * math.cos(a), 0.5 * math.sin(a), 0.1, _violet);
      }
      p.ring(0, 0, 0.52, 0.17, _violet);
      p.disc(0, 0, 0.14, _violet);
    }
    return;
  }
  for (final x in const [-0.82, 0.82]) {
    p.ring(x, -0.24, 0.52, 0.12, _ink);
    p.disc(x, -0.24, 0.08, _ink);
  }
  const b = (-0.82, -0.24),
      c = (-0.1, -0.24),
      s = (-0.36, 0.36),
      h = (0.52, 0.36);
  p.line(const [b, c, h, s, b], 0.13, _red);
  p.line(const [c, s, (-0.42, 0.56)], 0.13, _red);
  p.line(const [(0.82, -0.24), h, (0.44, 0.68), (0.76, 0.76)], 0.12, _red);
  p.rect(-0.42, 0.62, 0.5, 0.14, _ink, r: 0.06);
  p.disc(-0.1, -0.24, 0.16, _yellow);
}

void _board(RsPaint p, int i) {
  if (i != 2) {
    if (i.isEven) _star(p, 0, 0, 0.5, _yellow);
    return;
  }
  for (final x in const [-1.6, 1.6]) {
    p.rect(x, -0.22, 0.5, 0.24, _grey);
    p.disc(x - 0.26, -0.46, 0.28, _white);
    p.disc(x + 0.26, -0.46, 0.28, _white);
    p.disc(x - 0.26, -0.46, 0.1, _red);
    p.disc(x + 0.26, -0.46, 0.1, _red);
  }
  p.line(
    RsPaint.curve(const [
      (-3.0, 0.5),
      (-2.5, 0.12),
      (-1.6, 0.04),
      (0.0, 0.04),
      (1.6, 0.04),
      (2.5, 0.12),
      (3.0, 0.5),
    ]),
    0.28,
    _orange,
    round: true,
  );
  p.line(
    RsPaint.curve(const [
      (-2.9, 0.62),
      (-2.45, 0.24),
      (-1.6, 0.16),
      (0.0, 0.16),
      (1.6, 0.16),
      (2.45, 0.24),
      (2.9, 0.62),
    ]),
    0.1,
    _ink,
  );
}

void _guitar(RsPaint p, int i) {
  if (i != 2) {
    if (i.isEven) _note(p, 0, 0, 1, _yellow);
    return;
  }
  p.rect(1.1, 0, 3.6, 0.2, _tan);
  for (var k = 0; k < 7; k++) {
    p.rect(0.1 + k * 0.36, 0, 0.05, 0.2, _brown);
  }
  p.poly(const [
    (2.8, 0.16),
    (3.6, 0.32),
    (3.75, 0.0),
    (3.6, -0.32),
    (2.8, -0.16),
  ], _red);
  for (final (x, y) in const [
    (3.0, 0.36),
    (3.3, 0.42),
    (3.0, -0.36),
    (3.3, -0.42),
  ]) {
    p.disc(x, y, 0.09, _white);
  }
  // (Its body: two bouts and two horns.)
  p.poly(
    RsPaint.curve(const [
      (-2.7, 0.0),
      (-2.6, 0.5),
      (-2.0, 0.78),
      (-1.35, 0.52),
      (-0.8, 0.6),
      (-0.1, 0.76),
      (-0.35, 0.3),
      (-0.5, 0.0),
      (-0.35, -0.3),
      (-0.3, -0.7),
      (-0.85, -0.56),
      (-1.35, -0.5),
      (-2.0, -0.78),
      (-2.6, -0.5),
      (-2.7, 0.0),
    ]),
    _red,
  );
  p.poly(
    RsPaint.curve(const [
      (-1.9, 0.1),
      (-1.5, 0.36),
      (-0.75, 0.36),
      (-0.5, 0.0),
      (-0.75, -0.4),
      (-1.6, -0.5),
      (-1.9, 0.1),
    ]),
    _white,
  );
  p.rect(-1.0, 0, 0.16, 0.42, _ink);
  p.rect(-1.42, 0, 0.16, 0.42, _ink);
  p.rect(-2.0, 0, 0.2, 0.44, _grey);
  p.line(const [(-2.0, 0.05), (2.8, 0.05)], 0.035, _white);
  p.line(const [(-2.0, -0.06), (2.8, -0.06)], 0.035, _white);
}

void _records(RsPaint p, int i) {
  p.disc(0, 0, 0.76, _ink);
  p.ring(0, 0, 0.64, 0.035, _steel);
  p.ring(0, 0, 0.5, 0.035, _steel);
  p.poly(const [(0.05, 0.1), (0.36, 0.62), (0.56, 0.44)], _grey);
  p.poly(const [(-0.05, -0.1), (-0.36, -0.62), (-0.56, -0.44)], _grey);
  p.disc(0, 0, 0.32, _of(const [_teal, _yellow, _red, _lime, _pink], i));
  p.disc(0, 0, 0.07, _ink);
}

void _tapes(RsPaint p, int i) {
  final c = _of(const [_white, _yellow, _violet, _orange, _sky], i);
  p.rect(0, 0, 2.05, 1.3, c, r: 0.12);
  p.rect(
    0,
    0.14,
    1.66,
    0.76,
    _of(const [_red, _navy, _yellow, _white, _pink], i),
    r: 0.08,
  );
  p.rect(0, 0.06, 1.2, 0.42, _ink, r: 0.2);
  for (final x in const [-0.36, 0.36]) {
    p.disc(x, 0.06, 0.15, _white);
    p.disc(x, 0.06, 0.06, _ink);
  }
  p.poly(const [
    (-0.56, -0.65),
    (0.56, -0.65),
    (0.46, -0.38),
    (-0.46, -0.38),
  ], _ink);
}

void _gamepad(RsPaint p, int i) {
  if (i != 2) {
    // (The four buttons' shapes of its own: a dot, a cross, a bolt, a gem.)
    switch (i) {
      case 0:
        p.disc(0, 0, 0.5, _red);
        p.disc(-0.16, 0.16, 0.13, _white);
      case 1:
        p.rect(0, 0, 1.0, 0.34, _yellow);
        p.rect(0, 0, 0.34, 1.0, _yellow);
      case 3:
        p.poly(const [
          (0.2, 0.72),
          (-0.44, -0.08),
          (-0.04, -0.08),
          (-0.2, -0.72),
          (0.44, 0.12),
          (0.04, 0.12),
        ], _yellow);
      default:
        p.poly(const [
          (0.0, 0.62),
          (0.5, 0.0),
          (0.0, -0.62),
          (-0.5, 0.0),
        ], _pink);
        p.poly(const [(0.0, 0.62), (0.0, -0.62), (-0.5, 0.0)], _violet);
    }
    return;
  }
  p.poly(
    RsPaint.curve(const [
      (-0.6, 0.56),
      (0.6, 0.56),
      (1.05, 0.4),
      (1.28, -0.4),
      (1.05, -0.72),
      (0.72, -0.5),
      (0.4, -0.2),
      (-0.4, -0.2),
      (-0.72, -0.5),
      (-1.05, -0.72),
      (-1.28, -0.4),
      (-1.05, 0.4),
      (-0.6, 0.56),
    ]),
    _white,
  );
  p.rect(-0.68, 0.14, 0.46, 0.15, _ink);
  p.rect(-0.68, 0.14, 0.15, 0.46, _ink);
  p.disc(0.52, 0.02, 0.13, _red);
  p.disc(0.84, 0.24, 0.13, _teal);
  p.rect(0, 0.24, 0.34, 0.1, _steel);
}

void _tvs(RsPaint p, int i) {
  p.line(const [(-0.02, 0.4), (-0.4, 0.84)], 0.07, _grey);
  p.line(const [(0.02, 0.4), (0.4, 0.84)], 0.07, _grey);
  p.rect(-0.5, -0.7, 0.16, 0.24, _brown);
  p.rect(0.5, -0.7, 0.16, 0.24, _brown);
  p.rect(
    0,
    -0.06,
    1.9,
    1.14,
    _of(const [_orange, _white, _red, _yellow, _teal], i),
    r: 0.14,
  );
  p.rect(-0.2, -0.06, 1.22, 0.86, _ink, r: 0.16);
  // (What is on.)
  for (final (k, c) in const [
    _white,
    _yellow,
    _sky,
    _lime,
    _pink,
    _red,
  ].indexed) {
    p.rect(
      -0.65 + k * 0.18,
      -0.06,
      0.18,
      0.66,
      i.isEven ? c : (k.isEven ? _teal : _sky),
    );
  }
  if (i.isOdd) _star(p, -0.2, -0.08, 0.3, _yellow);
  p.disc(0.7, 0.2, 0.1, _ink);
  p.disc(0.7, -0.1, 0.1, _ink);
}

void _cameras(RsPaint p, int i) {
  final c = _of(const [_red, _navy, _teal, _navy, _violet], i);
  p.rect(-0.1, 0.46, 0.7, 0.36, c, r: 0.06);
  p.rect(-0.76, 0.42, 0.3, 0.2, _red);
  p.rect(0, -0.12, 2.0, 1.06, c, r: 0.12);
  p.rect(0, 0.2, 2.0, 0.14, _white);
  p.disc(0, -0.14, 0.48, _white);
  p.disc(0, -0.14, 0.38, _ink);
  p.disc(0, -0.14, 0.24, _sky);
  p.disc(-0.1, -0.04, 0.09, _white);
  p.rect(0.74, 0.24, 0.3, 0.2, _yellow);
}

void _dice(RsPaint p, int i) {
  p.at(0, 0, 1, () {
    final red = i.isOdd;
    p.rect(0, 0, 1.12, 1.12, red ? _red : _white, r: 0.18);
    final dots = switch (i) {
      0 => const [(0, 0), (-1, 1), (1, -1)],
      1 => const [(-1, 1), (1, -1), (-1, -1), (1, 1)],
      2 => const [(0, 0), (-1, 1), (1, -1), (-1, -1), (1, 1)],
      3 => const [(-1, 1), (1, -1)],
      _ => const [(-1, 1), (1, -1), (-1, -1), (1, 1), (-1, 0), (1, 0)],
    };
    for (final (x, y) in dots) {
      p.disc(x * 0.29, y * 0.29, 0.11, red ? _white : _ink);
    }
  }, turn: i.isEven ? 0.28 : -0.2);
}

void _bowling(RsPaint p, int i) {
  if (i.isOdd) {
    p.disc(0, -0.04, 0.68, i == 1 ? _orange : _violet);
    for (final (x, y) in const [(0.08, 0.3), (0.3, 0.2), (0.14, 0.06)]) {
      p.disc(x, y, 0.09, _ink);
    }
    p.disc(-0.34, 0.2, 0.11, _white);
    return;
  }
  for (final x in i == 2 ? const [-0.62, 0.62, 0.0] : const [-0.32, 0.32]) {
    p.poly(
      RsPaint.curve([
        (x, 0.8),
        (x + 0.17, 0.62),
        (x + 0.1, 0.3),
        (x + 0.27, -0.2),
        (x + 0.17, -0.78),
        (x - 0.17, -0.78),
        (x - 0.27, -0.2),
        (x - 0.1, 0.3),
        (x - 0.17, 0.62),
        (x, 0.8),
      ]),
      _white,
    );
    p.rect(x, 0.36, 0.22, 0.08, _red);
    p.rect(x, 0.22, 0.24, 0.07, _red);
  }
}

void _scissors(RsPaint p, int i) {
  if (i != 2) {
    // (A barber's pole.)
    if (i.isOdd) return;
    for (var k = -2; k <= 2; k++) {
      p.poly([
        (k * 0.36 - 0.33, -0.3),
        (k * 0.36 + 0.03, -0.3),
        (k * 0.36 + 0.33, 0.3),
        (k * 0.36 - 0.03, 0.3),
      ], [_white, _red, _blue][(k + 3) % 3]);
    }
    for (final x in const [-1.0, 1.0]) {
      p.rect(x, 0, 0.26, 0.84, _yellow, r: 0.1);
    }
    return;
  }
  for (final f in const [1.0, -1.0]) {
    p.poly([
      (-0.4, -0.16 * f),
      (-0.2, 0.2 * f),
      (3.4, 0.62 * f),
      (3.2, 0.36 * f),
    ], f > 0 ? _grey : _steel);
    p.line(
      RsPaint.curve([
        (0.1, 0.06 * f),
        (-0.8, -0.16 * f),
        (-1.5, -0.24 * f),
        (-2.0, -0.2 * f),
      ]),
      0.2,
      _orange,
    );
    p.at(-2.35, -0.42 * f, 1, () {
      p.line(
        [
          for (var k = 0; k <= 24; k++)
            (
              0.6 * math.cos(k * math.pi / 12),
              0.28 * math.sin(k * math.pi / 12),
            ),
        ],
        0.19,
        _orange,
      );
    });
  }
  p.disc(0.0, 0.0, 0.13, _yellow);
}

void _boots(RsPaint p, int i) {
  final c = _of(const [_yellow, _red, _brown, _violet, _orange], i);
  p.poly(
    RsPaint.curve(const [
      (-0.62, 0.8),
      (0.1, 0.8),
      (0.1, 0.2),
      (0.5, 0.0),
      (0.86, -0.2),
      (0.9, -0.52),
      (-0.62, -0.52),
      (-0.56, 0.1),
      (-0.62, 0.8),
    ], steps: 3),
    c,
  );
  p.rect(0.14, -0.6, 1.62, 0.2, _ink);
  p.rect(-0.5, -0.72, 0.36, 0.2, _ink);
  p.rect(-0.26, 0.74, 0.84, 0.18, _white, r: 0.06);
  for (final y in const [0.42, 0.18, -0.04]) {
    p.line([(-0.18, y), (0.16, y + 0.06)], 0.08, _white);
  }
}

void _shirts(RsPaint p, int i) {
  final (a, b) = _of(const [
    (_red, _white),
    (_yellow, _violet),
    (_white, _red),
    (_teal, _yellow),
    (_pink, _navy),
  ], i);
  p.poly(const [
    (-0.3, 0.72),
    (-0.58, 0.68),
    (-1.08, 0.26),
    (-0.82, -0.06),
    (-0.54, 0.14),
    (-0.54, -0.76),
    (0.54, -0.76),
    (0.54, 0.14),
    (0.82, -0.06),
    (1.08, 0.26),
    (0.58, 0.68),
    (0.3, 0.72),
    (0.14, 0.56),
    (-0.14, 0.56),
  ], a);
  switch (i) {
    case 0:
      p.rect(0, 0.08, 1.08, 0.16, b);
      p.rect(0, -0.24, 1.08, 0.16, b);
    case 1:
      _star(p, 0, 0, 0.36, b);
    case 2:
      p.disc(0, 0, 0.3, b);
    case 3:
      p.poly(const [
        (0.12, 0.36),
        (-0.26, -0.06),
        (-0.02, -0.06),
        (-0.12, -0.42),
        (0.26, 0.06),
        (0.02, 0.06),
      ], b);
    default:
      p.disc(-0.13, 0.06, 0.17, b);
      p.disc(0.13, 0.06, 0.17, b);
      p.poly(const [(-0.29, 0.01), (0.29, 0.01), (0.0, -0.36)], b);
  }
}

void _glasses(RsPaint p, int i) {
  if (i != 2) {
    if (i.isEven) _spark(p, 0, 0, 0.62, _white);
    return;
  }
  for (final x in const [-1.35, 1.35]) {
    p.rect(x, -0.02, 1.9, 1.3, _violet, r: 0.42);
    p.rect(x, -0.02, 1.56, 0.96, _sky, r: 0.3);
    p.poly([
      (x - 0.4, 0.46),
      (x - 0.12, 0.46),
      (x - 0.46, -0.46),
      (x - 0.66, -0.3),
    ], _white);
  }
  p.line(
    RsPaint.curve(const [(-0.44, 0.1), (0.0, 0.32), (0.44, 0.1)]),
    0.2,
    _violet,
  );
  p.line(const [(-2.2, 0.36), (-3.1, 0.36), (-3.3, 0.1)], 0.18, _violet);
  p.line(const [(2.2, 0.36), (3.1, 0.36), (3.3, 0.1)], 0.18, _violet);
}

void _washing(RsPaint p, int i) {
  if (i.isOdd) {
    _bubble(p, -0.35, -0.2, 0.42, _sky);
    _bubble(p, 0.42, 0.28, 0.32, _pink);
    _bubble(p, 0.4, -0.5, 0.2, _teal);
    _bubble(p, -0.3, 0.5, 0.18, _yellow);
    return;
  }
  p.rect(0, 0, 1.42, 1.56, _white, r: 0.1);
  p.rect(0, 0.56, 1.42, 0.1, _steel);
  p.disc(-0.46, 0.67, 0.07, _red);
  p.disc(-0.24, 0.67, 0.07, _green);
  p.disc(0, -0.12, 0.54, _steel);
  p.disc(0, -0.12, 0.43, _sky);
  p.poly(
    RsPaint.curve(const [
      (-0.42, -0.2),
      (-0.2, 0.0),
      (0.05, -0.2),
      (0.25, 0.0),
      (0.42, -0.16),
      (0.24, -0.46),
      (0.0, -0.54),
      (-0.24, -0.46),
      (-0.42, -0.2),
    ]),
    _of(const [_red, _red, _violet, _orange, _orange], i),
  );
}

void _tooth(RsPaint p, int i) {
  if (i != 2) {
    // (A toothbrush, a spark by turns.)
    if (i.isEven) {
      _spark(p, 0, 0, 0.62, _yellow);
    } else {
      p.line(
        const [(-1.0, -0.1), (1.0, -0.1)],
        0.2,
        i == 1 ? _red : _violet,
        round: true,
      );
      for (var k = 0; k < 4; k++) {
        p.rect(0.36 + k * 0.2, 0.16, 0.14, 0.34, _white);
      }
    }
    return;
  }
  p.poly(
    RsPaint.curve(const [
      (0.0, 0.6),
      (0.45, 0.78),
      (0.86, 0.5),
      (0.76, -0.05),
      (0.52, -0.76),
      (0.28, -0.7),
      (0.14, -0.2),
      (-0.14, -0.2),
      (-0.28, -0.7),
      (-0.52, -0.76),
      (-0.76, -0.05),
      (-0.86, 0.5),
      (-0.45, 0.78),
      (0.0, 0.6),
    ]),
    _white,
  );
  p.disc(-0.28, 0.22, 0.08, _ink);
  p.disc(0.28, 0.22, 0.08, _ink);
  p.line(
    RsPaint.curve(const [(-0.22, 0.02), (0.0, -0.1), (0.22, 0.02)]),
    0.08,
    _ink,
  );
}

void _cat(RsPaint p, int i) {
  if (i != 2) {
    _paw(p, 0, 0, 0.95, i.isEven ? _white : _yellow);
    return;
  }
  p.poly(const [(-0.76, 0.1), (-0.72, 0.84), (-0.2, 0.5)], _ink);
  p.poly(const [(0.76, 0.1), (0.72, 0.84), (0.2, 0.5)], _ink);
  p.disc(0, -0.06, 0.84, _ink, ry: 0.68);
  p.poly(const [(-0.6, 0.36), (-0.6, 0.64), (-0.38, 0.48)], _pink);
  p.poly(const [(0.6, 0.36), (0.6, 0.64), (0.38, 0.48)], _pink);
  for (final x in const [-0.36, 0.36]) {
    p.disc(x, 0.04, 0.2, _lime);
    p.disc(x, 0.04, 0.06, _ink, ry: 0.17);
  }
  p.poly(const [(-0.1, -0.22), (0.1, -0.22), (0.0, -0.34)], _pink);
  for (final f in const [1.0, -1.0]) {
    p.line([(0.34 * f, -0.28), (1.1 * f, -0.16)], 0.05, _white);
    p.line([(0.34 * f, -0.38), (1.08 * f, -0.46)], 0.05, _white);
  }
}

void _books(RsPaint p, int i) {
  // (A shelf: spines standing, one leaning.)
  const cs = [_red, _yellow, _white, _violet, _orange, _sky, _pink];
  var x = -1.18;
  for (var k = 0; k < 5; k++) {
    final wide = _of(const [0.4, 0.3, 0.46, 0.34, 0.4], k + i);
    final high = _of(const [1.4, 1.2, 1.5, 1.1, 1.34], k + i * 2);
    final c = _of(cs, k + i * 3);
    p.rect(x + wide / 2, -0.76 + high / 2, wide - 0.05, high, c);
    final band = c == _white || c == _yellow ? _navy : _cream;
    p.rect(x + wide / 2, -0.76 + high * 0.78, wide - 0.05, 0.1, band);
    p.rect(x + wide / 2, -0.76 + high * 0.2, wide - 0.05, 0.1, band);
    x += wide + 0.04;
  }
  p.line([(x + 0.12, -0.72), (x + 0.12, -0.72)], 0.1, _red);
}

void _sprays(RsPaint p, int i) {
  final c = _of(const [_pink, _yellow, _teal, _orange, _lime], i);
  for (final (dx, dy, r) in const [
    (0.62, 0.66, 0.16),
    (0.86, 0.44, 0.22),
    (1.06, 0.74, 0.14),
    (0.9, 0.12, 0.1),
  ]) {
    p.disc(dx, dy, r, c);
  }
  p.rect(-0.2, -0.24, 0.84, 1.1, _white, r: 0.08);
  p.rect(-0.2, -0.24, 0.84, 0.6, c);
  _drop(p, -0.2, -0.3, 0.17, _white);
  p.poly(const [(-0.6, 0.32), (0.2, 0.32), (0.02, 0.52), (-0.42, 0.52)], _grey);
  p.rect(-0.2, 0.64, 0.34, 0.24, c, r: 0.05);
}

void _bed(RsPaint p, int i) {
  if (i != 2) {
    if (i == 0 || i == 4) {
      p.disc(0, 0, 0.6, _yellow);
      p.disc(0.28, 0.16, 0.5, 0);
      _star(p, 0.42, 0.2, 0.24, _white);
    } else {
      _star(p, i == 1 ? -0.5 : 0.5, 0.36, 0.24, _white);
      _star(p, i == 1 ? -0.8 : 0.8, -0.36, 0.17, _yellow);
    }
    return;
  }
  p.rect(-2.5, -0.04, 0.24, 1.44, _tan, r: 0.1);
  p.rect(2.5, -0.24, 0.24, 1.02, _tan, r: 0.1);
  p.rect(0, -0.44, 4.9, 0.26, _tan);
  p.rect(0, -0.18, 4.76, 0.34, _white);
  p.rect(-1.8, 0.12, 0.96, 0.4, _sky, r: 0.18);
  p.poly(
    RsPaint.curve(const [
      (-1.2, -0.3),
      (-1.2, 0.22),
      (-0.6, 0.5),
      (0.6, 0.44),
      (1.8, 0.28),
      (2.36, 0.1),
      (2.36, -0.3),
    ], steps: 4),
    _red,
  );
  for (final x in const [-0.6, 0.3, 1.2]) {
    p.disc(x, 0.08, 0.12, _yellow);
  }
}
