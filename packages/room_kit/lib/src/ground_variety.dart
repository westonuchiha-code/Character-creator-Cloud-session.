/// Outdoor ground that does not show its repeat ([groundFinish]): one
/// small tile (a photo ground's or a painted one's) laid over a big
/// sheet in several versions of itself, mixed in soft-edged patches:
///
/// * Loose ground (grass, meadow, dirt, sand, gravel, asphalt,
///   concrete): eight versions of the tile, turned and flipped and
///   shifted, each covering wandering patches a few metres across, their
///   edges broken up texel by texel (no blur: the ground stays banded
///   pixel art).
/// * Laid ground (paving): the slabs stay in line; whole slabs take a
///   slab from elsewhere in the tile, so the tones fall differently.
/// * Both: a gentle, slow change of tone in broad drifts: more and more
///   texels a palette step lighter (or darker), slab by slab on laid
///   ground.
///
/// The sheet wraps round its edges like the tile, so ground of any size
/// still joins up; it repeats only every [groundSheetMetres] or so, and
/// nothing in it lines up with the tile's own grid. Each sheet is made
/// once and kept.
library;

import 'dart:typed_data';

import 'finishes.dart';
import 'pack_art.dart' show to15;

/// Whether outdoor ground uses the varied sheets (the review sheets turn
/// it off to show the plain tile beside them).
bool groundVariety = true;

/// About how far a varied ground sheet runs before it repeats (metres).
const groundSheetMetres = 16.0;

/// The ground finishes that get varied sheets, and how: 0 loose ground
/// (turned, flipped and shifted versions), else laid ground whose slabs
/// are that many texels square.
const _variety = <String, int>{
  'grass': 0,
  'phMeadow': 0,
  'phDirt': 0,
  'phSand': 0,
  'phSandWhite': 0,
  'phSandCoral': 0,
  'phSandRipple': 0,
  'phSandWet': 0,
  'phGravel': 0,
  'phGrass': 0,
  'phEarth': 0,
  'phMud': 0,
  'phLitter': 0,
  'phStones': 0,
  'phSlabs': 32,
  'phAsphalt': 0,
  'phAsphaltGrey': 0,
  'phPavement': 32,
  'phConcrete': 32,
  'phKerb': 0,
  'phPoolAqua': 0,
  'phPoolCream': 0,
  'phPoolCoral': 0,
  'asphalt': 0,
  'concrete': 0,
  'paving': 16,
  'snowFresh': 0,
  'snowPacked': 0,
  'snowSlush': 0,
  'snowIce': 0,
  'snowIcyBrick': 16,
  'snowCobbles': 8,
  // Dry country (wasteland_ground.dart).
  'wlHardpan': 0,
  'wlPebbleSand': 0,
  'wlCracked': 0,
  'wlDryRock': 0,
  'wlCobbles': 8,
};

/// Grounds whose tone drift scatters few single texels: on a wide road
/// or a concrete wall the scatter's grit reads as TV static in the PS1
/// look, so only a little is kept.
const _quiet = {'phAsphalt', 'phAsphaltGrey', 'phConcrete'};

final _sheets = <String, RoomFinish>{};

/// Finish [id] as outdoor ground: its varied sheet ([groundVariety];
/// finishes without one, as they are).
RoomFinish groundFinish(String id) {
  final f = roomFinish(id, FinishUse.floor);
  final slab = _variety[f.id];
  if (!groundVariety || slab == null) return f;
  return _sheets[f.id] ??= _sheet(f, slab);
}

RoomFinish _sheet(RoomFinish f, int slab) {
  final n = f.size;
  final k = (groundSheetMetres / f.metres).round().clamp(2, 16);
  final big = n * k;
  final base = f.pixels();
  return RoomFinish(
    f.id,
    f.label,
    f.uses,
    f.colour,
    (_) {},
    metres: f.metres * k,
    size: big,
    bends: f.bends,
    // (Made once: a terrain's rebuilds read it again and again.)
    source: () => Uint32List.fromList(
      _texels[f.id] ??= _vary(
        base,
        n,
        k,
        slab,
        f.id.hashCode & 0xFFFF,
        quiet: _quiet.contains(f.id),
      ),
    ),
  );
}

final _texels = <String, Uint32List>{};

/// A whole number from ([a], [b], [c]), the same each time.
int _hash(int a, int b, int c) {
  var h = (a * 374761393 + b * 668265263 + c * 1274126177) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1103515245) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

/// 0..1 from ([a], [b], [c]).
double _unit(int a, int b, int c) => (_hash(a, b, c) & 0xFFFF) / 65536;

/// Smooth noise 0..1 over a [size]-texel square that wraps, [cells]
/// lattice cells across it.
class _Noise {
  _Noise(this.size, this.cells, int seed)
    : _v = Float64List.fromList([
        for (var j = 0; j < cells; j++)
          for (var i = 0; i < cells; i++) _unit(i, j, seed),
      ]);
  final int size, cells;
  final Float64List _v;

  double at(int x, int y) {
    final fx = x * cells / size, fy = y * cells / size;
    final i = fx.floor(), j = fy.floor();
    var tx = fx - i, ty = fy - j;
    tx = tx * tx * (3 - 2 * tx);
    ty = ty * ty * (3 - 2 * ty);
    double v(int a, int b) => _v[(b % cells) * cells + a % cells];
    final top = v(i, j) + (v(i + 1, j) - v(i, j)) * tx;
    final bottom = v(i, j + 1) + (v(i + 1, j + 1) - v(i, j + 1)) * tx;
    return top + (bottom - top) * ty;
  }
}

/// [c] one step of the 15-bit palette lighter ([up]) or darker, every
/// channel alike (its hue kept).
int _step(int c, bool up) {
  int ch(int s) => ((c >> s & 255) + (up ? 8 : -8)).clamp(0, 255);
  return to15(0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0));
}

Uint32List _vary(
  Uint32List base,
  int n,
  int k,
  int slab,
  int seed, {
  bool quiet = false,
}) {
  final big = n * k;
  final out = Uint32List(big * big);
  // (Which version: three wandering fields, each split at its middle,
  // make eight; a finer one roughens the patches' edges.)
  final fields = [
    for (var i = 0; i < 3; i++) _Noise(big, k + i, seed + 11 * i),
  ];
  final rough = _Noise(big, k * 4, seed + 97);
  // (The tone's drift: broad, slower than the patches.)
  final tone = _Noise(big, (k / 2).ceil(), seed + 51);
  final toneFine = _Noise(big, k * 2, seed + 53);
  // (Each version's turn, flip and shift.)
  final shiftX = [for (var v = 0; v < 8; v++) _hash(v, 1, seed) % n];
  final shiftY = [for (var v = 0; v < 8; v++) _hash(v, 2, seed) % n];
  // (A dark ground shows a palette step more: it drifts less.)
  var lum = 0.0;
  for (final c in base) {
    lum += 0.3 * (c >> 16 & 255) + 0.59 * (c >> 8 & 255) + 0.11 * (c & 255);
  }
  final reach = quiet ? 0.12 : (lum / base.length < 100 ? 0.45 : 0.7);
  int sample(int v, int x, int y) {
    if (slab > 0) {
      // (Laid ground: whole slabs moved, the joints kept in line.)
      final sx = shiftX[v] ~/ slab * slab, sy = shiftY[v] ~/ slab * slab;
      return base[((y + sy) % n) * n + (x + sx) % n];
    }
    var u = (x + shiftX[v]) % n, w = (y + shiftY[v]) % n;
    if (v & 1 == 1) u = n - 1 - u;
    if (v & 2 == 2) w = n - 1 - w;
    if (v & 4 == 4) (u, w) = (w, u);
    return base[w * n + u];
  }

  for (var y = 0; y < big; y++) {
    for (var x = 0; x < big; x++) {
      // (Laid ground decides by the slab's middle: a slab is all one.)
      final px = slab > 0 ? (x ~/ slab) * slab + slab ~/ 2 : x;
      final py = slab > 0 ? (y ~/ slab) * slab + slab ~/ 2 : y;
      // (A patch's edge: each texel's own small nudge, so it frays.)
      final jitter = slab > 0
          ? 0.0
          : (rough.at(x, y) - 0.5) * 0.16 + (_unit(x, y, seed) - 0.5) * 0.1;
      var v = 0;
      for (var i = 0; i < 3; i++) {
        if (fields[i].at(px, py) + jitter > 0.5) v |= 1 << i;
      }
      final c = sample(v, x, y);
      // (Tone: where the drift runs high or low, a share of the texels
      // one palette step lighter or darker, the share growing with it:
      // from afar a soft change, close up a scatter like grit; a slab
      // all one way or the other.)
      final t = tone.at(px, py) * 0.8 + toneFine.at(px, py) * 0.2;
      final share = ((t - 0.5) / 0.14).clamp(-1.0, 1.0) * reach;
      final pick = slab > 0 ? _unit(px, py, seed + 7) : _unit(x, y, seed + 7);
      out[y * big + x] = pick < share.abs() ? _step(c, share > 0) : c;
    }
  }
  return out;
}
