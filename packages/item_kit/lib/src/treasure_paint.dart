part of 'paint.dart';

/// The page's regions for keys, coins and gems.
abstract final class KAtlas {
  static const metal = Tex(0, 0, 64, 64);
  static const metal2 = Tex(64, 0, 64, 64);
  static const face = Tex(128, 0, 128, 128);
  static const bowArt = Tex(0, 64, 64, 64);
  static const tag = Tex(64, 64, 64, 32);
  static const card = Tex(64, 96, 64, 32);
  static const back = Tex(128, 128, 128, 128);
  static const token = Tex(0, 128, 64, 64);
  static const ticket = Tex(64, 128, 64, 32);
  static const edge = Tex(64, 160, 64, 16);
  static const stackSide = Tex(64, 176, 64, 16);

  static Tex _sw(int i) => Tex(i % 8 * 16.0, 192 + (i ~/ 8) * 16.0, 16, 16);
  static final plastic = _sw(0),
      clear = _sw(1),
      glow = _sw(2),
      charm = _sw(3),
      gemLight = _sw(4),
      gemMid = _sw(5),
      gemDark = _sw(6),
      gemTable = _sw(7),
      gemCore = _sw(8),
      setMetal = _sw(9),
      setDark = _sw(10),
      ring = _sw(11),
      black = _sw(12),
      white = _sw(13),
      ink = _sw(14),
      ink2 = _sw(15),
      charmDark = _sw(16),
      rock = _sw(17),
      rockDark = _sw(18),
      tokenEdge = _sw(19);
}

/// A metal's colour by finish id.
int metalColor(String finish) => switch (finish) {
  'brass' => 0xFFD9A93A,
  'bronze' => 0xFFB0702E,
  'rusty' => 0xFF6A5A50,
  'chrome' => 0xFFD3D9E2,
  'worn' => 0xFFB08A3A,
  'gold' => 0xFFF0C030,
  'silver' => 0xFFC9CED8,
  'copper' => 0xFFC56A38,
  'iron' => 0xFF4A4D57,
  'rose' => 0xFFE8A088,
  'black' => 0xFF34343C,
  'bimetal' => 0xFFF0C030,
  _ => 0xFFC9CED8,
};

double _hash(int x, int y, int seed) {
  var h = x * 374761393 + y * 668265263 + seed * 1442695041;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 0xFFFF;
}

/// Smooth noise 0..1 at texel ([x], [y]), cells [cell] texels big.
double _noise(int x, int y, int seed, {int cell = 8}) {
  final gx = x ~/ cell, gy = y ~/ cell;
  final fx = (x % cell) / cell, fy = (y % cell) / cell;
  final sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
  final a = _hash(gx, gy, seed), b = _hash(gx + 1, gy, seed);
  final c = _hash(gx, gy + 1, seed), e = _hash(gx + 1, gy + 1, seed);
  return (a + (b - a) * sx) + ((c + (e - c) * sx) - (a + (b - a) * sx)) * sy;
}

/// Region [t] painted as [finish] metal (rust, patina, a chrome band).
void _metal(_Page p, Tex t, String finish, int seed) {
  final base = metalColor(finish);
  for (var y = t.y.toInt(); y < t.y + t.h; y++) {
    for (var x = t.x.toInt(); x < t.x + t.w; x++) {
      final n = _noise(x, y, seed);
      var c = shade(base, 0.9 + 0.16 * n);
      if (_dither(x, y, 0.12) && n > 0.7) c = mix(c, 0xFFFFFFFF, 0.08);
      switch (finish) {
        case 'rusty':
          final r = _noise(x, y, seed + 5, cell: 6);
          if (r > 0.56)
            c = mix(c, 0xFFB8532A, ((r - 0.56) * 4).clamp(0.3, 0.8));
          if (r > 0.8 && _dither(x, y, 0.5)) c = 0xFF7A3418;
        case 'worn':
          final r = _noise(x, y, seed + 9, cell: 7);
          if (r > 0.58)
            c = mix(c, 0xFF5FB89A, ((r - 0.58) * 4).clamp(0.3, 0.8));
        case 'chrome' || 'silver':
          final band = (x - t.x + y - t.y) % 24;
          if (band < 3) c = mix(c, 0xFFFFFFFF, 0.55);
        default:
      }
      p.set(x, y, c);
    }
  }
}

// ------------------------------------------------------------ icons

/// Our own 12 by 12 pixel icons ('#' on, 'o' the accent colour).
const coinIconArt = <String, List<String>>{
  'star': [
    '.....##.....',
    '.....##.....',
    '....####....',
    '....####....',
    '############',
    '.##########.',
    '..########..',
    '...######...',
    '...######...',
    '..###..###..',
    '..##....##..',
    '.#........#.',
  ],
  'heart': [
    '............',
    '.###....###.',
    '#####..#####',
    '############',
    '############',
    '############',
    '.##########.',
    '..########..',
    '...######...',
    '....####....',
    '.....##.....',
    '............',
  ],
  'crown': [
    '............',
    '#....##....#',
    '##..####..##',
    '###.####.###',
    '############',
    '############',
    '#o##o##o##o#',
    '############',
    '############',
    '............',
    '............',
    '............',
  ],
  'moon': [
    '...#####....',
    '..####......',
    '.####.......',
    '.###........',
    '####........',
    '####........',
    '####........',
    '####........',
    '.###........',
    '.####.......',
    '..####......',
    '...#####....',
  ],
  'bolt': [
    '.......###..',
    '......###...',
    '.....###....',
    '....###.....',
    '...########.',
    '..########..',
    '.....###....',
    '....###.....',
    '...###......',
    '..###.......',
    '.###........',
    '.##.........',
  ],
  'skull': [
    '...######...',
    '..########..',
    '.##########.',
    '.##########.',
    '.##..##..##.',
    '.##..##..##.',
    '.##########.',
    '..###..###..',
    '...######...',
    '...#.##.#...',
    '...######...',
    '............',
  ],
  'cat': [
    '.#........#.',
    '.##......##.',
    '.###....###.',
    '.##########.',
    '############',
    '###..##..###',
    '###..##..###',
    '############',
    '#####..#####',
    '.####oo####.',
    '..########..',
    '...######...',
  ],
  'ghost': [
    '....####....',
    '..########..',
    '.##########.',
    '.##..##..###',
    '.##..##..###',
    '############',
    '############',
    '############',
    '############',
    '############',
    '##.##..##.##',
    '#...#..#...#',
  ],
  'flame': [
    '.....#......',
    '....##......',
    '....###.....',
    '...####..#..',
    '...#####.##.',
    '..#########.',
    '.###oo#####.',
    '.##oooo####.',
    '.##oooo###..',
    '..##oo####..',
    '...######...',
    '....####....',
  ],
  'gem': [
    '............',
    '..########..',
    '.##o#..#o##.',
    '############',
    '.##########.',
    '..########..',
    '...######...',
    '....####....',
    '.....##.....',
    '............',
    '............',
    '............',
  ],
  'key': [
    '............',
    '............',
    '.####.......',
    '##..##......',
    '#....#######',
    '#....#######',
    '##..##..#.##',
    '.####...#.#.',
    '............',
    '............',
    '............',
    '............',
  ],
  'sun': [
    '.....##.....',
    '.#...##...#.',
    '..#......#..',
    '....####....',
    '...######...',
    '##.######.##',
    '##.######.##',
    '...######...',
    '....####....',
    '..#......#..',
    '.#...##...#.',
    '.....##.....',
  ],
};

/// A mask (0 off, 1 on, 2 accent) [w] by [h] texels: [art] (an icon id,
/// "value" or "plain") [size] texels tall centred at ([cx], [cy]).
Uint8List _artMask(
  String art,
  String value,
  int w,
  int h,
  double size,
  double cx,
  double cy,
) {
  final m = Uint8List(w * h);
  if (art == 'plain') return m;
  if (art == 'value' || art == 'text') {
    final pw = math.max(1, (size / 6).floor());
    final n = value.length;
    final tw = (n * 4 - 1) * pw, th = 5 * pw;
    final x0 = (cx - tw / 2).round(), y0 = (cy - th / 2).round();
    for (var y = 0; y < th; y++) {
      for (var x = 0; x < tw; x++) {
        final gx = x ~/ pw, gy = y ~/ pw;
        final i = gx ~/ 4, k = gx % 4;
        if (i >= n || k == 3) continue;
        final g = _font[value[i]] ?? _font[' ']!;
        if (g.codeUnitAt(gy * 3 + k) != 0x31) continue;
        final xx = x0 + x, yy = y0 + y;
        if (xx >= 0 && yy >= 0 && xx < w && yy < h) m[yy * w + xx] = 1;
      }
    }
    return m;
  }
  final rows = coinIconArt[art] ?? coinIconArt['star']!;
  final cell = size / 12;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final gx = ((x - cx) / cell + 6).floor(),
          gy = ((y - cy) / cell + 6).floor();
      if (gx < 0 || gy < 0 || gx >= 12 || gy >= 12) continue;
      final ch = rows[gy][gx];
      if (ch == '#') m[y * w + x] = 1;
      if (ch == 'o') m[y * w + x] = 2;
    }
  }
  return m;
}

int _rainbow(double t) {
  final h = (t % 1) * 6;
  final i = h.floor(), f = h - i;
  final q = (255 * (1 - f)).round(), u = (255 * f).round();
  final (r, g, b) = switch (i) {
    0 => (255, u, 0),
    1 => (q, 255, 0),
    2 => (0, 255, u),
    3 => (0, q, 255),
    4 => (u, 0, 255),
    _ => (255, 0, q),
  };
  return 0xFF000000 | (r << 16) | (g << 8) | b;
}

/// A printed background's colour at unit point ([x], [y]).
int _printBg(String bg, double x, double y, int ground, int ink, int ink2) {
  final a = math.atan2(y, x), r = math.sqrt(x * x + y * y);
  return switch (bg) {
    'burst' =>
      ((a / (2 * math.pi) * 16).floor()).isEven
          ? ground
          : mix(ground, ink2, 0.35),
    'spiral' =>
      (((a / (2 * math.pi)) + r * 2.2) * 6).floor().isEven
          ? ground
          : mix(ground, ink, 0.45),
    'checker' =>
      (((x + 1) * 4).floor() + ((y + 1) * 4).floor()).isEven ? ground : ink2,
    'rings' => ((r * 7).floor()).isEven ? ground : mix(ground, ink2, 0.4),
    'stars' =>
      _hash((x * 40).floor(), (y * 40).floor(), 17) > 0.93
          ? 0xFFF4EFE2
          : mix(ink2, ground, 0.15),
    _ => ground,
  };
}

/// What the coin painter needs from the builder: the outline's radius
/// by angle (unit), the rim's width, the hole's radius.
class CoinFacePlan {
  const CoinFacePlan(this.shapeR, this.rim, this.hole);
  final double Function(double) shapeR;
  final double rim, hole;
}

void _coinFace(
  _Page p,
  Tex t,
  GameItemDesign d,
  String art,
  CoinFacePlan plan, {
  required int base,
  required int rimC,
  String? finish,
}) {
  final style = d.part('faceStyle', 'stamped');
  final bg = d.part('faceBg', 'plain');
  final ink = _col(d, 'coinInk'), ink2 = _col(d, 'coinInk2');
  final rimStyle = d.part('rim', 'plain');
  final w = t.w.toInt(), h = t.h.toInt();
  final holed = plan.hole > 0;
  final size = holed ? w * 0.2 : w * 0.5;
  final cy = holed ? h * 0.2 : h / 2;
  final mask = _artMask(art, d.part('coinValue', '1'), w, h, size, w / 2, cy);
  bool on(int x, int y) =>
      x >= 0 && y >= 0 && x < w && y < h && mask[y * w + x] != 0;
  final printed = style != 'stamped';
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final ux = (x + 0.5) / w * 2 - 1, uy = 1 - (y + 0.5) / h * 2;
      final a = math.atan2(uy, ux);
      final rr = math.sqrt(ux * ux + uy * uy) / plan.shapeR(a);
      final rim = rr > 1 - plan.rim;
      int c;
      if (rim) {
        c = rimC;
        if (rimStyle == 'beaded') {
          final mid = 1 - plan.rim / 2;
          final ang = (a / (2 * math.pi) * 36) % 1;
          final dist = math.sqrt(
            math.pow((ang - 0.5) * 0.17, 2) + math.pow(rr - mid, 2),
          );
          if (dist < plan.rim * 0.33)
            c = printed ? ink : mix(rimC, 0xFFFFFFFF, 0.3);
        }
      } else if (printed) {
        c = _printBg(bg, ux, uy, base, ink, ink2);
      } else {
        c = base;
        if (finish == 'bimetal' && rr > 0.62) c = 0xFFC9CED8;
        if (bg != 'plain')
          c = mix(
            c,
            _printBg(bg, ux, uy, c, shade(c, 0.8), shade(c, 0.8)),
            0.5,
          );
      }
      final m = on(x, y) ? mask[y * w + x] : 0;
      if (!rim) {
        if (printed) {
          if (m == 1) {
            c = ink;
          } else if (m == 2) {
            c = ink2;
          } else if (on(x - 1, y) ||
              on(x + 1, y) ||
              on(x, y - 1) ||
              on(x, y + 1) ||
              on(x - 2, y) ||
              on(x + 2, y) ||
              on(x, y - 2) ||
              on(x, y + 2)) {
            c = ink2;
          }
        } else {
          // Stamped relief: raised, lit from the top left.
          final ul = on(x - 1, y - 1), dr = on(x + 1, y + 1);
          if (m != 0) {
            c = mix(c, 0xFFFFFFFF, m == 2 ? 0.1 : 0.22);
            if (!ul) c = mix(c, 0xFFFFFFFF, 0.45);
            if (!dr) c = shade(c, 0.78);
          } else if (on(x - 1, y - 1) || on(x - 2, y - 2)) {
            c = shade(c, 0.62);
          }
        }
      }
      if (style == 'holo') {
        final tt = (ux * 0.7 + uy * 0.45) * 1.4 + rr * 0.3;
        final sparkle = ((x + y) % 11 == 0) ? 0.25 : 0.0;
        c = mix(c, _rainbow(tt), (m != 0 ? 0.12 : 0.3) + sparkle * 0.6);
      }
      p.set(t.x.toInt() + x, t.y.toInt() + y, c);
    }
  }
}

Uint32List _scaled(_Page p, int scale) {
  final out = Uint32List(pageTexels * pageTexels * scale * scale);
  final side = pageTexels * scale;
  for (var y = 0; y < pageTexels; y++) {
    for (var x = 0; x < pageTexels; x++) {
      final c = p.px[y * pageTexels + x];
      for (var j = 0; j < scale; j++) {
        final row = (y * scale + j) * side + x * scale;
        for (var i = 0; i < scale; i++) {
          out[row + i] = c;
        }
      }
    }
  }
  return out;
}

_Page _blank() {
  final p = _Page(pageTexels);
  p.fill(const Tex(0, 0, 256, 256), 0xFF808080);
  return p;
}

// ------------------------------------------------------------ keys

/// A key's page: its metal (and a second for other keys on its ring),
/// the bow's face (plastic, a stamped coin disc), tag, keycard, charm.
Uint32List paintKeyPage(GameItemDesign d, int scale) {
  final p = _blank();
  final finish = d.part('keyFinish', 'brass');
  final alt = finish == 'chrome' ? 'brass' : 'chrome';
  _metal(p, KAtlas.metal, finish, 3);
  _metal(p, KAtlas.metal2, alt, 7);
  final cover = d.part('bowCover', 'metal');
  final cap = _col(d, 'keyCap');
  final bow = d.part('bow', 'ring');
  final b = KAtlas.bowArt;
  final ground = switch (cover) {
    'glow' => mix(cap, 0xFFFFFFFF, 0.35),
    _ => cap,
  };
  if (cover == 'metal') {
    _metal(p, b, finish, 3);
  } else {
    p.fill(b, ground);
  }
  final bx = b.x.toInt(), by = b.y.toInt();
  if (bow == 'coin' || bow == 'plastic' || modernBows.contains(bow)) {
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        final ux = (x + 0.5) / 32 - 1, uy = 1 - (y + 0.5) / 32;
        final r = math.sqrt(ux * ux + uy * uy);
        final c = p.get(bx + x, by + y);
        if (bow == 'coin') {
          // A stamped ring of dots round the hole.
          final a = math.atan2(uy, ux);
          if (r > 0.66 && r < 0.72) p.set(bx + x, by + y, shade(c, 0.7));
          final dot = ((a / (2 * math.pi) * 10) % 1 - 0.5).abs() < 0.12;
          if (dot && r > 0.45 && r < 0.56)
            p.set(bx + x, by + y, mix(c, 0xFFFFFFFF, 0.35));
        } else if (bow == 'plastic') {
          // Grip dots.
          if ((x % 8 == 3 || x % 8 == 4) &&
              (y % 8 == 3 || y % 8 == 4) &&
              r > 0.5) {
            p.set(bx + x, by + y, shade(c, 0.72));
          }
        } else if (r > 0.82 && r < 0.88) {
          p.set(bx + x, by + y, shade(c, 0.8));
        }
      }
    }
  }
  p.fill(KAtlas.plastic, cap);
  p.fill(KAtlas.clear, cap);
  p.fill(KAtlas.glow, mix(cap, 0xFFFFFFFF, 0.35));
  final charm = _col(d, 'keyCharm');
  p.fill(KAtlas.charm, charm);
  p.fill(KAtlas.charmDark, shade(charm, 0.7));
  p.fill(KAtlas.ring, 0xFFB9BEC8);
  p.fill(KAtlas.black, 0xFF26262B);
  p.fill(KAtlas.white, 0xFFF4EFE2);
  // A paper tag and a keycard, our own words.
  final tg = KAtlas.tag;
  p.fill(tg, mix(charm, 0xFFF4EFE2, 0.5));
  for (var x = 0; x < tg.w; x++) {
    p.set(tg.x.toInt() + x, tg.y.toInt() + 3, shade(charm, 0.7));
    p.set(tg.x.toInt() + x, tg.y.toInt() + tg.h.toInt() - 4, shade(charm, 0.7));
  }
  p.text(tg, 'HOME', tg.w / 2, tg.h / 2, 3, 3, 0xFF2E3A6E, null);
  final cd = KAtlas.card;
  p.fill(cd, charm);
  p.fill(Tex(cd.x, cd.y + 6, cd.w, 6), 0xFF26262B);
  p.fill(Tex(cd.x + 6, cd.y + 17, 9, 8), 0xFFD4A21F);
  p.text(
    cd,
    'PASS',
    cd.w * 0.62,
    cd.h * 0.68,
    2,
    2,
    0xFFF4EFE2,
    shade(charm, 0.6),
  );
  return _scaled(p, scale);
}

// ------------------------------------------------------------ coins

int _coinBase(GameItemDesign d) {
  final f = d.part('coinFinish', 'gold');
  return f == 'plastic' || f == 'card' ? _col(d, 'coinColor') : metalColor(f);
}

/// A coin's page: both faces (stamped or printed art), its edge, the
/// side of a stack, an arcade token and tickets.
Uint32List paintCoinPage(
  GameItemDesign d,
  int scale,
  CoinFacePlan plan, {
  int stack = 0,
}) {
  final p = _blank();
  final finish = d.part('coinFinish', 'gold');
  final base = _coinBase(d);
  final metalLike = finish != 'plastic' && finish != 'card';
  final rimC = metalLike ? mix(base, 0xFFFFFFFF, 0.12) : shade(base, 0.85);
  _coinFace(
    p,
    KAtlas.face,
    d,
    d.part('faceFront', 'star'),
    plan,
    base: metalLike ? shade(base, 0.94) : base,
    rimC: rimC,
    finish: finish,
  );
  _coinFace(
    p,
    KAtlas.back,
    d,
    d.part('faceBack', 'value'),
    plan,
    base: metalLike ? shade(base, 0.94) : base,
    rimC: rimC,
    finish: finish,
  );
  // The edge: reeds when milled.
  final e = KAtlas.edge;
  final milled = d.part('rim', 'plain') == 'milled';
  for (var y = e.y.toInt(); y < e.y + e.h; y++) {
    for (var x = e.x.toInt(); x < e.x + e.w; x++) {
      final c = finish == 'bimetal' ? metalColor('gold') : base;
      p.set(x, y, milled && x.isOdd ? shade(c, 0.7) : shade(c, 0.88));
    }
  }
  if (metalLike && !milled)
    _metal(
      p,
      Tex(e.x, e.y, e.w, e.h),
      finish == 'bimetal' ? 'gold' : finish,
      4,
    );
  // A stack's side: a groove between each coin.
  final s = KAtlas.stackSide;
  for (var y = s.y.toInt(); y < s.y + s.h; y++) {
    for (var x = s.x.toInt(); x < s.x + s.w; x++) {
      p.set(x, y, milled && x.isOdd ? shade(base, 0.72) : shade(base, 0.9));
    }
  }
  // An arcade token: brass with a star and our word.
  final tk = KAtlas.token;
  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 64; x++) {
      final ux = (x + 0.5) / 32 - 1, uy = 1 - (y + 0.5) / 32;
      final r = math.sqrt(ux * ux + uy * uy);
      var c = r > 0.8 ? 0xFFE0B848 : 0xFFC9962E;
      if (r > 0.6 && r < 0.66) c = 0xFF8A6418;
      p.set(tk.x.toInt() + x, tk.y.toInt() + y, c);
    }
  }
  final star = _artMask('star', '', 64, 64, 26, 32, 26);
  for (var i = 0; i < star.length; i++) {
    if (star[i] != 0)
      p.set(tk.x.toInt() + i % 64, tk.y.toInt() + i ~/ 64, 0xFFF4D870);
  }
  p.text(Tex(tk.x, tk.y, 64, 64), 'TOKEN', 32, 46, 1, 2, 0xFF5A3E10, null);
  p.fill(KAtlas.tokenEdge, 0xFFB0822A);
  // Tickets.
  final ti = KAtlas.ticket;
  p.fill(ti, 0xFFF58BB4);
  for (var y = 0; y < ti.h; y++) {
    for (var x = 0; x < ti.w; x++) {
      if (x % 21 == 0 && y % 3 == 0)
        p.set(ti.x.toInt() + x, ti.y.toInt() + y, 0xFFB8532A);
      if (y == 3 || y == ti.h - 4)
        p.set(ti.x.toInt() + x, ti.y.toInt() + y, 0xFFF4EFE2);
    }
  }
  p.text(Tex(ti.x, ti.y, 21, ti.h), 'TIX', 10.5, 16, 1, 2, 0xFF7A1F33, null);
  p.text(
    Tex(ti.x + 21, ti.y, 21, ti.h),
    'TIX',
    10.5,
    16,
    1,
    2,
    0xFF7A1F33,
    null,
  );
  p.text(Tex(ti.x + 42, ti.y, 22, ti.h), 'TIX', 11, 16, 1, 2, 0xFF7A1F33, null);
  p.fill(KAtlas.ink, _col(d, 'coinInk'));
  p.fill(KAtlas.ink2, _col(d, 'coinInk2'));
  p.fill(KAtlas.white, 0xFFF4EFE2);
  return _scaled(p, scale);
}

// ------------------------------------------------------------ gems

/// A gem's page: its colour lit and shadowed by facet, the table, an
/// inner glow, the setting's metal, a crystal's rock.
Uint32List paintGemPage(GameItemDesign d, int scale) {
  final p = _blank();
  final g = _col(d, 'gem');
  final cloudy = d.part('gemClarity', 'clear') == 'cloudy';
  final base = cloudy ? mix(g, 0xFFF4EFE2, 0.3) : g;
  p.fill(KAtlas.gemLight, mix(base, 0xFFFFFFFF, 0.38));
  p.fill(KAtlas.gemMid, base);
  p.fill(KAtlas.gemDark, shade(base, 0.62));
  p.fill(KAtlas.gemTable, mix(base, 0xFFFFFFFF, 0.55));
  p.fill(KAtlas.gemCore, mix(base, 0xFFFFFFFF, 0.6));
  final m = metalColor(d.part('setFinish', 'gold'));
  p.fill(KAtlas.setMetal, m);
  p.fill(KAtlas.setDark, shade(m, 0.72));
  p.fill(KAtlas.rock, 0xFF6C6878);
  p.fill(KAtlas.rockDark, 0xFF4A4655);
  return _scaled(p, scale);
}
