/// The textures objects are painted with ([roomTextures]): the skater
/// bedroom's six surface tiles (the owner's concept pack, reduced to
/// 15-bit colour and small palettes by tool/skater_art.py), the pictures
/// drawn in code (skater_graphics.dart: decks, posters, stickers,
/// graffiti, the rug, clothes; 64 texels a metre) and a few painted
/// surfaces (wood grain, worn paint, scuffed plastic, a CRT's picture).
/// Also the skater room finishes.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'art_files.dart';
import 'art_files.g.dart';
import 'finishes.dart';
import 'realistic_look.dart';
import 'kg_graphics.dart';
import 'mural_texture.dart';
import 'ride_graphics.dart';
import 'arcade_objects.dart' show arcadeTextures;
import 'beanbag_art.dart' show beanbagTextures;
import 'handheld_art.dart' show handheldTextures;
import 'audio_art.dart' show audioTextures;
import 'money_art.dart' show moneyTextures;
import 'cookie_art.dart' show cookieTextures;
import 'cheese_art.dart' show cheeseTextures;
import 'food_art.dart' show foodTextures;
import 'candy_art.dart' show candyTextures;
import 'vape_pack_art.dart' show vapePackTextures;
import 'vape_wands.dart' show vapeWandTextures;
import 'bakery_art.dart' show bakeryTextures;
import 'nature_art.dart' show natureTextures;
import 'school_art.dart' show schoolTextures;
import 'night_art.dart' show nightTextures;
import 'shop_signs.dart' show shopSignTextures;
import 'window_looks.dart' show windowLookTextures;
import 'shadow_art.dart' show shadowTextures;
import 'tobacco_art.dart' show tobaccoTextures;
import 'soda_art.dart' show sodaTextures;
import 'tape_art.dart' show tapeTextures;
import 'lighter_art.dart' show lighterTextures;
import 'ashtray_art.dart' show ashtrayTextures;
import 'storage_art.dart' show storageTextures;
import 'vinyl_art.dart' show vinylTextures;
import 'cleartech_art.dart' show cleartechTextures;
import 'vintage_art.dart' show vintageTextures;
import 'home_art.dart' show homeTextures;
import 'office_art.dart' show officeTextures;
import 'ob_boombox_object.dart' show obTextures;
import 'road_signs.dart' show roadSignTextures;
import 'photo_tiles.dart' show photoTextures;
import 'dungeon_finishes.dart' show dungeonTextures;
import 'pond_objects.dart' show pondTextures;
import 'real_art.dart' show realTextures;
import 'snow_ground.dart' show icePixels, snowCapPixels;
import 'skater_graphics.dart';
import 'street_objects.dart' show scrapTextures;
import 'surface_art.dart';
import 'windows.dart' show windowGlassTexture;

part 'kg_art.dart';
part 'ride_art.dart';
part 'skater_art.g.dart';

/// A texture of [w]×[h] texels (ARGB; every texel opaque: a clear one of
/// the source takes a neighbour's colour) and which texels the source
/// left clear ([clear]: cut-outs build their shape from it).
class RoomTexture {
  RoomTexture._(this.id, this.w, this.h, this._make);

  /// A picture drawn in code by [draw] ([w]×[h] ARGB, 0 clear).
  factory RoomTexture.drawn(
    String id,
    int w,
    int h,
    Uint32List Function() draw,
  ) => _drawn(id, w, h, draw);

  /// A texture made in code by [make] ([w]×[h] ARGB, opaque), with no
  /// editable file (a photo tile's grain).
  factory RoomTexture.made(
    String id,
    int w,
    int h,
    Uint32List Function() make,
  ) => RoomTexture._(id, w, h, () => (make(), Uint8List(w * h)));

  /// [from] with its texels changed by [paint] (its clear ones kept).
  factory RoomTexture.derived(
    String id,
    RoomTexture from,
    Uint32List Function(Uint32List px) paint,
  ) => RoomTexture._(
    id,
    from.w,
    from.h,
    () => (paint(Uint32List.fromList(from.pixels)), from.clear),
  );

  /// A picture made in code by [make]: its texels, and 1 where it is
  /// clear.
  factory RoomTexture.printed(
    String id,
    int w,
    int h,
    (Uint32List, Uint8List) Function() make,
  ) => RoomTexture._(id, w, h, make);
  final String id;
  final int w, h;
  final (Uint32List, Uint8List) Function() _make;
  late final (Uint32List, Uint8List) _data = _make();

  Uint32List get pixels => _data.$1;

  /// 1 where the source is clear.
  Uint8List get clear => _data.$2;

  bool isClear(int x, int y) => clear[y * w + x] == 1;
}

(Uint32List, Uint8List) _decode(String id) {
  final (w, h, pal, b64) = _art[id]!;
  final idx = base64Decode(b64);
  final px = Uint32List(w * h);
  for (var i = 0; i < idx.length; i++) {
    if (idx[i] != 255) px[i] = pal[idx[i]];
  }
  return _filled(px, w, h);
}

/// [px] (0: clear) with its clear texels marked and given a neighbour's
/// colour.
(Uint32List, Uint8List) _filled(Uint32List px, int w, int h) {
  final clear = Uint8List(w * h);
  for (var i = 0; i < px.length; i++) {
    if (px[i] == 0) clear[i] = 1;
  }
  if (!px.any((c) => c != 0)) return (px, clear);
  // (Clear texels take a neighbour's colour: nearest sampling at a
  // cut-out's edge never picks up black.)
  var left = true;
  while (left) {
    left = false;
    final next = Uint32List.fromList(px);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (px[i] != 0) continue;
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final nx = x + dx, ny = y + dy;
          if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
          if (px[ny * w + nx] != 0) {
            next[i] = px[ny * w + nx];
            break;
          }
        }
        if (next[i] == 0) left = true;
      }
    }
    px.setAll(0, next);
  }
  return (px, clear);
}

/// The code-drawn version of every picture that has an editable file
/// (filled in as [roomTextures] is built): the generator behind
/// `assets/art/` and what the loaded files are tested against.
final Map<String, ({int w, int h, Uint32List Function() draw})>
roomArtGenerators = {};

/// A picture: read from its Pixel Forge file (assets/art, baked into
/// art_files.g.dart) when there is one, else drawn in code by [draw]
/// (skater_graphics.dart).
RoomTexture _drawn(String id, int w, int h, Uint32List Function() draw) {
  roomArtGenerators[id] = (w: w, h: h, draw: draw);
  return RoomTexture._(id, w, h, () {
    final file = roomArtFiles[id];
    return _filled(file == null ? draw() : decodeArtFile(id, file, w, h), w, h);
  });
}

/// A painted texture: [paint] fills [w]×[h] texels.
RoomTexture _painted(String id, int w, int h, void Function(_Paint p) paint) =>
    RoomTexture._(id, w, h, () {
      final p = _Paint(w, h, id.hashCode);
      paint(p);
      return (p.px, Uint8List(w * h));
    });

class _Paint {
  _Paint(this.w, this.h, int seed) : _seed = seed & 0x7FFFFFFF;
  final int w, h;
  int _seed;
  late final px = Uint32List(w * h);

  /// The same numbers every run (no dart:math Random: its sequence is
  /// not promised across platforms).
  int next(int n) {
    _seed = (_seed * 1103515245 + 12345) & 0x7FFFFFFF;
    return (_seed >> 8) % n;
  }

  void set(int x, int y, int c) => px[(y % h) * w + (x % w)] = c;
  void rect(int x, int y, int rw, int rh, int c) {
    for (var j = y; j < y + rh; j++) {
      for (var i = x; i < x + rw; i++) {
        set(i, j, c);
      }
    }
  }

  void fill(int c) => px.fillRange(0, px.length, c);

  /// A highlight cluster: a few texels round ([x], [y]).
  void cluster(int x, int y, int c) {
    set(x, y, c);
    set(x + 1, y, c);
    set(x, y + 1, c);
    if (next(2) == 0) set(x + 2, y, c);
  }
}

/// A CRT's picture: banded sky, a sun, a purple skyline, scanlines.
Uint32List _crtScreenArt() {
  final p = _Paint(24, 18, 0);

  const skies = [0xFF5AB8F0, 0xFF7ACCF4, 0xFFA8DCF0, 0xFFF4C8D8];
  for (var y = 0; y < 18; y++) {
    p.rect(0, y, 24, 1, skies[(y * 4 ~/ 12).clamp(0, 3)]);
  }
  p.rect(16, 4, 3, 3, 0xFFFFD84A);
  for (final (x, w, top) in const [
    (0, 4, 9),
    (4, 3, 11),
    (7, 5, 7),
    (12, 3, 10),
    (15, 4, 8),
    (19, 5, 11),
  ]) {
    p.rect(x, top, w, 18 - top, 0xFF5A3E9A);
    p.rect(x, top, 1, 18 - top, 0xFF7A5CC0);
    for (var y = top + 2; y < 16; y += 3) {
      p.set(x + 2, y, 0xFFFFD84A);
    }
  }
  for (var y = 1; y < 18; y += 2) {
    for (var x = 0; x < 24; x++) {
      final c = p.px[y * 24 + x];
      p.px[y * 24 + x] = shade(c, 0.86);
    }
  }
  return p.px;
}

int _grey(int v) => 0xFF000000 | v << 16 | v << 8 | v;

/// Every object texture by id.
final Map<String, RoomTexture> roomTextures = {
  for (final id in _art.keys)
    id: RoomTexture._(id, _art[id]!.$1, _art[id]!.$2, () => _decode(id)),
  // The pictures (drawn in code: skater_graphics.dart).
  for (final k in ['alien', 'star', 'wave'])
    'deck_$k': _drawn('deck_$k', 14, 42, () => deckArt(k)),
  for (final (k, w, h) in posterSizes)
    'poster_$k': _drawn('poster_$k', w, h, () => posterArt(k, w, h)),
  for (final (k, w, h) in stickerSizes)
    'sticker_$k': _drawn('sticker_$k', w, h, () => stickerArt(k, w, h)),
  'graffiti': _drawn('graffiti', 84, 46, graffitiArt),
  // The door and window styles' and the decals' pictures (surface_art.dart).
  ...surfaceTextures,
  'rug': _drawn('rug', 118, 118, rugArt),
  'tee': _drawn('tee', 30, 28, teeArt),
  'socks': _drawn('socks', 27, 22, socksArt),
  'jacket': _drawn('jacket', 51, 39, jacketArt),
  // Warm wood: planks of grain along u, knots, lit edge clusters (0.5 m
  // a repeat at 64 texels a metre).
  'wood': _painted('wood', 32, 32, (p) {
    const base = 0xFFA8744A, dark = 0xFF7E5232, light = 0xFFC48E5C;
    p.fill(base);
    for (var row = 0; row < 32; row += 8) {
      p.rect(0, row, 32, 1, dark);
      for (var k = 0; k < 3; k++) {
        p.rect(p.next(28), row + 2 + p.next(5), 3 + p.next(5), 1, 0xFF94633E);
      }
      p.cluster(p.next(30), row + 1, light);
    }
    p.rect(9, 19, 2, 2, dark);
    p.set(10, 19, 0xFF5E3A22);
  }),
  // Worn paint (grey: the part's colour tints it): flat, chipped to
  // primer here and there, painted highlight clusters.
  'worn': _painted('worn', 32, 32, (p) {
    p.fill(_grey(0xE2));
    for (var k = 0; k < 5; k++) {
      final x = p.next(30), y = p.next(30);
      p.rect(x, y, 2 + p.next(2), 1 + p.next(2), _grey(0x9C));
      p.set(x + 1, y + 2, _grey(0xB4));
    }
    for (var k = 0; k < 4; k++) {
      p.cluster(p.next(30), p.next(30), _grey(0xFF));
    }
    for (var k = 0; k < 6; k++) {
      p.set(p.next(32), p.next(32), _grey(0xCC));
    }
  }),
  // Scuffed plastic (grey, tinted): a few scuffs, highlight clusters.
  'plastic': _painted('plastic', 32, 32, (p) {
    p.fill(_grey(0xE6));
    for (var k = 0; k < 4; k++) {
      p.rect(p.next(28), p.next(31), 3 + p.next(3), 1, _grey(0xC6));
    }
    for (var k = 0; k < 3; k++) {
      p.cluster(p.next(30), p.next(30), _grey(0xFF));
    }
  }),
  // A CRT's picture: banded sky, a sun, a purple skyline, scanlines.
  'crt_screen': _drawn('crt_screen', 24, 18, _crtScreenArt),
  // A beanbag panel's canvas with its seam down the left edge (stitches).
  'beanbag_panel': RoomTexture._('beanbag_panel', 128, 128, () {
    final (src, _) = _decode('beanbag_canvas');
    final px = Uint32List.fromList(src);
    for (var y = 0; y < 128; y++) {
      px[y * 128] = shade(px[y * 128], 0.62);
      px[y * 128 + 1] = shade(px[y * 128 + 1], 0.78);
      if (y % 6 < 3) px[y * 128 + 3] = shade(px[y * 128 + 3], 1.12);
    }
    return (px, Uint8List(128 * 128));
  }),
  // The panels inside the seat: the same canvas and seam, twice across
  // (two different panels), with soft creases running down into the dip:
  // a dark fold, deeper as it goes in, with a lit edge beside it.
  'beanbag_crease': RoomTexture._('beanbag_crease', 128, 128, () {
    final (src, _) = _decode('beanbag_canvas');
    final px = Uint32List.fromList(src);
    void dab(int x, int y, double k) =>
        px[y * 128 + x] = shade(src[y * 128 + x], k);

    for (final x0 in [0, 64]) {
      for (var y = 0; y < 128; y++) {
        dab(x0, y, 0.62);
        dab(x0 + 1, y, 0.78);
        if (y % 6 < 3) dab(x0 + 3, y, 1.12);
      }
    }
    // The dip's own shade, deeper toward its middle, in dithered steps.
    for (var y = 0; y < 128; y++) {
      for (var x = 0; x < 128; x++) {
        if (x % 64 < 2) continue;
        final d = y / 60 + ((x + y) % 2) * 0.12;
        final k = d < 0.3 ? 1.0 : (d < 0.6 ? 0.94 : (d < 0.9 ? 0.88 : 0.82));
        if (k < 1) px[y * 128 + x] = shade(px[y * 128 + x], k);
      }
    }
    // (column at the rim, row it starts, row it ends, drift in texels,
    // lit edge on the right?)
    for (final (x0, y0, y1, drift, right) in const [
      (12, 4, 70, 4, true),
      (27, 20, 62, -5, false),
      (64 + 18, 10, 66, -3, false),
    ]) {
      for (var y = y0; y <= y1; y++) {
        final f = (y - y0) / (y1 - y0);
        // A slight wander, a texel either way.
        final x = x0 + (drift * f + math.sin(y * 0.23 + x0) * 0.8).round();
        final ends = f < 0.15 || f > 0.94;
        final at = y * 128 + x;
        px[at] = shade(px[at], ends ? 0.90 : 0.84 - 0.10 * f);
        final lit = at + (right ? 1 : -1);
        if (!ends) px[lit] = shade(src[lit], 1.06);
      }
    }
    return (px, Uint8List(128 * 128));
  }),
  // The beanbag family's skins (beanbag_art.dart).
  ...beanbagTextures,
  // The handheld games' pictures (handheld_art.dart).
  ...handheldTextures,
  // The audio gear's pictures (audio_art.dart).
  ...audioTextures,
  // The money's pictures (money_art.dart).
  ...moneyTextures,
  // The cookies' pictures (cookie_art.dart).
  ...cookieTextures,
  // The cheeses' pictures (cheese_art.dart).
  ...cheeseTextures,
  // The candy's and ice cream's pictures (candy_art.dart).
  ...candyTextures,
  // The vape packaging's pictures (vape_pack_art.dart) and the Weapon
  // Creator wands they hold (vape_wands.dart).
  ...vapePackTextures,
  ...vapeWandTextures,
  // The bakery's pictures (bakery_art.dart).
  ...bakeryTextures,
  // The food's pictures (food_art.dart).
  ...foodTextures,
  // The tobacco's pictures (tobacco_art.dart).
  ...tobaccoTextures,
  // The soda's pictures (soda_art.dart).
  ...sodaTextures,
  // The tapes' and CDs' pictures (tape_art.dart).
  ...tapeTextures,
  // The lighters' pictures (lighter_art.dart).
  ...lighterTextures,
  // The ashtrays' pictures (ashtray_art.dart).
  ...ashtrayTextures,
  // The storage media's and old tech's (storage_art.dart).
  ...storageTextures,
  // The vinyl records' and turntables' (vinyl_art.dart).
  ...vinylTextures,
  // The transparent tech's (cleartech_art.dart).
  ...cleartechTextures,
  // The vintage tech's (vintage_art.dart).
  ...vintageTextures,
  // The home objects' (home_art.dart).
  ...homeTextures,
  // The office objects' (office_art.dart).
  ...officeTextures,
  // The outdoor plants' and rocks' (nature_art.dart).
  ...natureTextures,
  ...schoolTextures,
  // (The scrapyard's heaps: street_objects.dart.)
  ...scrapTextures,
  // The lit windows' rooms (night_art.dart).
  ...nightTextures,
  // The shops' ready sign pictures (shop_signs.dart).
  ...shopSignTextures,
  // The windows' looks (window_looks.dart).
  ...windowLookTextures,
  ...shadowTextures,
  // The kitchen's and the garage's (kg_art.dart).
  ..._kgTextures,
  ...obTextures,
  // The arcade cabinets' and the boat pond's (arcade_objects.dart,
  // pond_objects.dart).
  ...arcadeTextures,
  ...pondTextures,
  // The fun park's rides (ride_art.dart).
  ..._rideTextures,
  // The owner's photo tiles, grey, tinted by the part (photo_tiles.dart).
  ...photoTextures,
  // The dungeon dressing's photo materials (dungeon_finishes.dart).
  ...dungeonTextures,
  // The road signs' (road_signs.dart).
  ...roadSignTextures,
  // The realistic style's own things' (real_art.dart).
  ...realTextures,
  // Snow lying on things and icicles (snow_ground.dart, snow_build.dart).
  'snow': RoomTexture.made('snow', 64, 64, snowCapPixels),
  'ice': RoomTexture.made('ice', 16, 16, icePixels),
};

/// The posters' and stickers' pictures: (kind, texels across, down).
const posterSizes = [
  ('skater', 40, 50),
  ('flame', 27, 36),
  ('cat', 28, 32),
  ('bridge', 32, 32),
  ('bolt', 22, 22),
  ('star', 20, 20),
];
const stickerSizes = [
  ('alien', 14, 16),
  ('bolt', 11, 17),
  ('star', 15, 14),
  ('sun', 16, 16),
  ('wave', 15, 13),
];

/// The texture with [id] (null: none).
RoomTexture? roomTexture(String id) =>
    roomTextures[id] ??
    muralTexture(id) ??
    windowGlassTexture(id) ??
    realisticTexture(id);

final _images = <String, ui.Image>{};

/// [id]'s texture as an image, made once and kept (synchronous: a
/// picture drawn texel by texel, so a lone object can be shown at once).
ui.Image? roomTextureImage(String id) {
  final cached = _images[id];
  if (cached != null) return cached;
  final t = roomTexture(id);
  if (t == null) return null;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  final paint = ui.Paint()..isAntiAlias = false;
  final px = t.pixels;
  for (var y = 0; y < t.h; y++) {
    var x = 0;
    while (x < t.w) {
      final c = px[y * t.w + x];
      var e = x + 1;
      while (e < t.w && px[y * t.w + e] == c) {
        e++;
      }
      paint.color = ui.Color(c);
      canvas.drawRect(
        ui.Rect.fromLTWH(x.toDouble(), y.toDouble(), (e - x).toDouble(), 1),
        paint,
      );
      x = e;
    }
  }
  final img = rec.endRecording().toImageSync(t.w, t.h);
  return _images[id] = img;
}

/// The skater room finishes: the pack's tiles, 2 m a wall or ceiling
/// repeat, 1.6 m a floor repeat (eight boards).
final skaterFinishes = <RoomFinish>[
  RoomFinish(
    'skaterTeal',
    'Teal plaster, worn',
    {FinishUse.walls},
    0xFF3E8C8E,
    (_) {},
    metres: 2,
    size: 128,
    source: () => roomTextures['wall_teal']!.pixels,
  ),
  RoomFinish(
    'skaterOak',
    'Worn oak boards',
    {FinishUse.floor},
    0xFF9A5E34,
    (_) {},
    metres: 1.6,
    size: 128,
    source: () => roomTextures['floor_oak']!.pixels,
  ),
  RoomFinish(
    'skaterPlaster',
    'Peeling plaster',
    {FinishUse.ceiling, FinishUse.walls},
    0xFFE8C4AC,
    (_) {},
    metres: 2,
    size: 128,
    source: () => roomTextures['ceiling_plaster']!.pixels,
  ),
];
