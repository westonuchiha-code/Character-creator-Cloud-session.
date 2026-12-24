/// The show truck's pictures, painted in code: the art panels' murals
/// (our own: no words, no marks), the ivy's leaf, and the sign board's
/// tile on the interior parts' page.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:room_kit/room_kit.dart' show RoomTexture, roomTextures;

import '../paint/cabin_page.dart';
import '../geometry.dart' show Tex;
import '../paint/tiles.dart' show mix;
import '../paint/stickers.dart';
import 'theatre.dart';

/// A mural's size in texels (two wide to one tall).
const muralW = 128, muralH = 64;

/// The sign board's tile on the interior parts' page.
const signTile = Tex(48, 112, 80, 16);

/// The ivy leaf's texture.
const ivyTexture = 'car_ivy';

/// Makes the textures [s] draws with known to the room textures (once):
/// the viewer and the .glb find them there by id.
void registerTheatreTextures(TheatreSpec s) {
  if (s.art != ArtPanel.none) {
    roomTextures.putIfAbsent(
      s.art.texture,
      () =>
          RoomTexture.made(s.art.texture, muralW, muralW, () => _mural(s.art)),
    );
  }
  if (s.decor.hasIvy) {
    roomTextures.putIfAbsent(
      ivyTexture,
      () => RoomTexture.made(ivyTexture, 16, 16, _leaf),
    );
  }
}

int _rgb(int r, int g, int b) =>
    0xFF000000 | r.clamp(0, 255) << 16 | g.clamp(0, 255) << 8 | b.clamp(0, 255);

/// A little brush grain: each texel a touch lighter or darker, by rows
/// (the hand's strokes), never even.
int _brush(int c, int x, int y) {
  var h = (x * 73856093) ^ (y * 19349663) ^ ((y ~/ 3) * 83492791);
  h = (h ^ (h >> 13)) * 1274126177;
  final d = ((h >> 16) & 15) - 7;
  final row = ((y ~/ 3) * 2654435761 >> 28 & 7) - 3;
  final k = d ~/ 2 + row;
  return _rgb((c >> 16 & 255) + k, (c >> 8 & 255) + k, (c & 255) + k);
}

/// [id]'s mural: square (the page's shape), its picture in the top half
/// ([muralW] x [muralH]), the rest a copy (never shown).
Uint32List _mural(ArtPanel id) {
  final px = Uint32List(muralW * muralW);
  final at = switch (id) {
    ArtPanel.waves => _waves,
    ArtPanel.skyline => _skyline,
    ArtPanel.desert => _desert,
    ArtPanel.flames => _flames,
    _ => _gears,
  };
  for (var y = 0; y < muralH; y++) {
    for (var x = 0; x < muralW; x++) {
      final c = _brush(at(x + 0.5, y + 0.5), x, y);
      px[y * muralW + x] = c;
      px[(y + muralH) * muralW + x] = c;
    }
  }
  return px;
}

double _d(double x, double y, double cx, double cy) =>
    math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));

// --- Great waves: a striped sun going down, rows of scalloped waves ------
int _waves(double x, double y) {
  const sky = [0xFFF2C14E, 0xFFF08A4B, 0xFFD95D5D, 0xFF8E4A7A];
  var c = sky[(y / 9).floor().clamp(0, 3)];
  // The sun, cut by bands low down.
  final ds = _d(x, y, 64, 30);
  if (ds < 21 && !(y > 24 && (y.floor() % 5) < 2)) c = 0xFFFFF1C9;
  // Rows of scallops, nearer rows lower, bigger and darker.
  const seas = [0xFF3E8FB0, 0xFF2A6F97, 0xFF1F4E79, 0xFF16365C];
  for (var r = 0; r < 4; r++) {
    final rad = 9.0 + r * 3, base = 34.0 + r * 9;
    final off = r.isOdd ? rad : 0.0;
    final cx = ((x + off) / (2 * rad)).floor() * 2 * rad + rad - off;
    final d = _d(x, y, cx, base + rad * 0.55);
    if (d < rad || y > base + rad * 0.55) {
      c = seas[r];
      // The crest's foam, and a curl under it.
      if (d > rad - 1.6 && d < rad && y < base + rad * 0.3) c = 0xFFF4F1E4;
      if (d > rad * 0.55 && d < rad * 0.55 + 1.1 && y < base + rad * 0.5) {
        c = 0xFF9FD3E0;
      }
    }
  }
  return c;
}

// --- City at dusk -------------------------------------------------------
int _skyline(double x, double y) {
  const sky = [0xFF2B2D6E, 0xFF5B3A8C, 0xFFA04A8C, 0xFFE06C75, 0xFFF4A261];
  var c = sky[(y / 9).floor().clamp(0, 4)];
  if (_d(x, y, 96, 15) < 9 && _d(x, y, 100, 13) >= 8) c = 0xFFFFF3D0;
  // Stars, a few.
  final xi = x.floor(), yi = y.floor();
  if (yi < 22 && (xi * 31 + yi * 57) % 97 == 0) c = 0xFFFFF3D0;
  // Far blocks, then near ones with lit windows.
  int h(int i, int salt) => ((i * 2654435761 + salt * 40503) >> 7) & 0xFFFF;
  final fi = xi ~/ 9;
  final fh = 20 + h(fi, 3) % 16;
  if (y > muralH - fh - 8) c = 0xFF4A3F7A;
  final ni = (xi + 4) ~/ 13;
  final nh = 14 + h(ni, 9) % 22;
  final nx = (xi + 4) % 13;
  if (y > muralH - nh && nx < 11) {
    c = 0xFF1D1B38;
    final wy = (muralH - yi) % 5, wx = nx % 3;
    if (wy >= 2 &&
        wy <= 3 &&
        wx == 1 &&
        h(ni * 131 + yi ~/ 5 * 7 + nx, 5) % 3 != 0) {
      c = h(ni + yi, 2).isEven ? 0xFFFFD36E : 0xFF6FE3E1;
    }
    // (A mast on the tall ones.)
  } else if (nh > 30 && nx == 5 && y > muralH - nh - 7) {
    c = 0xFF1D1B38;
  }
  if (y > muralH - 5) c = 0xFF12112A;
  return c;
}

// --- Mesa desert --------------------------------------------------------
int _desert(double x, double y) {
  var c = y < 14 ? 0xFF5EC4D6 : (y < 28 ? 0xFF8ED8DC : 0xFFC9ECD9);
  // Round clouds.
  for (final (cx, cy, r) in const [
    (22.0, 12.0, 6.0),
    (30.0, 13.0, 5.0),
    (104.0, 9.0, 5.0),
    (111.0, 10.0, 4.0),
  ]) {
    if (_d(x, y, cx, cy) < r && y < cy + 2) c = 0xFFFDFBF0;
  }
  // Mesas: flat tops, stepped sides, strata.
  void mesa(double x0, double x1, double top, int rock, int shade) {
    final lean = (y - top) * 0.22;
    if (y > top && x > x0 - lean && x < x1 + lean) {
      c = x > (x0 + x1) / 2 + 2 ? shade : rock;
      if ((y - top).floor() % 7 == 3) c = shade;
    }
  }

  mesa(6, 34, 22, 0xFFE07A3E, 0xFFB5532E);
  mesa(84, 122, 17, 0xFFE8894A, 0xFFBC5A30);
  mesa(48, 62, 30, 0xFFD0693A, 0xFFA84A2C);
  // The ground, a road's pale line.
  if (y > 48) c = y > 56 ? 0xFFE9B872 : 0xFFF2CE8E;
  // A long-necked dinosaur walking, in one colour.
  bool dino() {
    final bx = x - 66, by = y - 43;
    if (bx * bx / 100 + by * by / 30 < 1) return true; // body
    if (x > 72 && x < 80 && (y - (43 - (x - 72) * 2.1)).abs() < 2.2) {
      return true; // neck
    }
    if (_d(x, y, 81.5, 25.5) < 2.6) return true; // head
    if (x < 58 && x > 44 && (y - (44 + (58 - x) * 0.45)).abs() < 1.6) {
      return true; // tail
    }
    for (final lx in const [60.0, 64.5, 69.0, 73.0]) {
      if ((x - lx).abs() < 1.5 && y > 44 && y < 54) return true;
    }
    return false;
  }

  if (dino()) c = 0xFF3F8F6B;
  if (_d(x, y, 82.3, 25) < 0.8) c = 0xFFFDFBF0;
  // Cactus.
  for (final cx in const [18.0, 108.0]) {
    if ((x - cx).abs() < 1.6 && y > 38 && y < 56) c = 0xFF2F6B4F;
    if ((x - cx).abs() < 5 && (y - 46).abs() < 1.2) c = 0xFF2F6B4F;
    if (((x - cx).abs() - 4.5).abs() < 1.2 && y > 41 && y < 47) {
      c = 0xFF2F6B4F;
    }
  }
  return c;
}

// --- Flames ---------------------------------------------------------------
int _flames(double x, double y) {
  var c = 0xFF1B1B26;
  // Three coats, each a row of tongues licking back (to the right), the
  // inner ones shorter.
  const coats = [(1.0, 0xFFD7263D), (0.78, 0xFFF46036), (0.52, 0xFFFFC857)];
  for (final (reach, col) in coats) {
    for (var i = 0; i < 5; i++) {
      final cy = 6.0 + i * 13;
      final len = (70 + 34 * math.sin(i * 2.4 + 1)) * reach;
      if (x < len) {
        final t = x / len;
        final half = 7.5 * reach * (1 - t) * (1 - t * 0.3) + 0.4;
        final mid = cy + 5 * math.sin(t * 5 + i * 1.7) * t;
        if ((y - mid).abs() < half) c = col;
      }
    }
    if (x < 14 * reach) c = col;
  }
  // A pinstripe along the foot.
  if (y > 58 && y < 60) c = 0xFFFFC857;
  return c;
}

// --- Clockwork ------------------------------------------------------------
int _gears(double x, double y) {
  var c = ((x + y) / 6).floor().isEven ? 0xFF3E8E7E : 0xFF3A8576;
  void gear(double cx, double cy, double r, int teeth, int brass, int dark) {
    final d = _d(x, y, cx, cy);
    final a = math.atan2(y - cy, x - cx);
    final tooth = math.sin(a * teeth) > 0 ? 2.6 : 0.0;
    if (d < r + tooth) {
      c = brass;
      if (d > r - 1.2 && d < r) c = dark;
      // Spokes' windows.
      if (d < r * 0.72 && d > r * 0.34 && math.sin(a * 5).abs() > 0.45) {
        c = dark;
      }
      if (d < r * 0.16) c = dark;
    }
  }

  gear(40, 34, 21, 14, 0xFFD9A441, 0xFF7A5520);
  gear(79, 24, 13, 10, 0xFFE8C36A, 0xFF8A6428);
  gear(100, 44, 15, 11, 0xFFC98B3A, 0xFF6E4A1C);
  gear(14, 12, 8, 8, 0xFFE8C36A, 0xFF8A6428);
  // Rivets along the top and foot.
  final xi = x.floor(), yi = y.floor();
  if ((yi == 2 || yi == muralH - 3) && xi % 8 == 4) c = 0xFFE8C36A;
  return c;
}

/// A leaf: mid green, a pale vein, darker toward its edge (the mesh
/// cuts its shape; the corners never show).
Uint32List _leaf() {
  final px = Uint32List(256);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      final d = _d(x + 0.5, y + 0.5, 8, 8) / 8;
      var c = d > 0.75 ? 0xFFB4B4B4 : 0xFFE6E6E6;
      if ((x - y).abs() < 1) c = 0xFFFFFFFF;
      if ((x + y - 15).abs() < 1 && d < 0.6) c = 0xFFF4F4F4;
      px[y * 16 + x] = _brush(c, x, y);
    }
  }
  return px;
}

/// Paints the sign board's tile: [text] in cream on a board of [board],
/// a gilt line round it.
void paintSign(CabinPage page, String text, int board) {
  final w = signTile.w.toInt(), h = signTile.h.toInt();
  final d = Decal(w, h);
  const gilt = 0xFFE8C36A, cream = 0xFFFFF3D0;
  final deep = mix(board, 0xFF000000, 0.25);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final edge = x == 0 || y == 0 || x == w - 1 || y == h - 1;
      final line = x == 2 || y == 2 || x == w - 3 || y == h - 3;
      d.set(x, y, edge ? deep : (line ? gilt : board));
    }
  }
  final tw = typedWidth(text);
  // (A shadow under the letters, then the letters.)
  typeOn(d, text, (w - tw) ~/ 2 + 1, 5, deep);
  typeOn(d, text, (w - tw) ~/ 2, 4, cream);
  page.fill(signTile, (_, _, tx, ty) => d.at(tx, ty));
}
